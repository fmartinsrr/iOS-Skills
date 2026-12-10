#!/usr/bin/env bash
# Read-only inventory of the agent setup a repo sees: skills, plugins, MCP servers,
# hooks, overrides, instruction files. Prints names, sources, and sizes only:
# never env values, headers, arguments, or URL paths.
# Usage: bash .agents/skills/cleanup/scripts/inventory.sh [repo]
set -uo pipefail

REPO="$(cd "${1:-.}" && pwd)"
H="$HOME"
MANIFEST="$REPO/.agents/apple-kit.json"
KIT_PATHS=""
if [ -f "$MANIFEST" ]; then KIT_PATHS="$(jq -r '.paths[]?' "$MANIFEST")"; fi
KIT_NAMES="$(printf '%s\n' "$KIT_PATHS" | sed -n 's#^\.agents/skills/##p' | sort -u)"
KIT_SKIPPED=""
if [ -f "$MANIFEST" ]; then KIT_SKIPPED="$(jq -r '.skipped[]?' "$MANIFEST" | sed -n 's#^\.agents/skills/##p')"; fi
KIT_NAMES="$(printf '%s\n%s\n' "$KIT_NAMES" "$KIT_SKIPPED" | grep -v '^$' | sort -u)"
short() {
  case "$1" in "$REPO"/*) echo "${1#"$REPO"/}" ;; "$H"/*) echo "~/${1#"$H"/}" ;; *) echo "$1" ;; esac |
    sed -E 's#/synced/[0-9a-f_-]{30,}#/synced/…#'
}
fm() { awk 'NR==1 && /^---/ {f=1; next} f && /^---/ {exit} f' "$1"; }
fm_val() { fm "$1" | sed -nE "s/^$2:[[:space:]]*\"?([^\"]*)\"?[[:space:]]*$/\1/p" | head -1; }
desc_len() { fm "$1" | awk '/^[a-zA-Z_-]+:/ {d = ($0 ~ /^description:/)} d {s = s $0} END {print length(s)}'; }
cmd_name() { basename "${1%% *}" 2>/dev/null; }
cmd_status() { if command -v "${1%% *}" >/dev/null 2>&1; then echo found; else echo MISSING; fi; }

# TSV row: scope, location, name, invocation, description chars, note
skill_row() { # $1 scope, $2 SKILL.md, $3 location label (default: path), $4 name prefix
  local f="$2" dir name inv len note="" rel
  dir="$(dirname "$f")"
  name="$(fm_val "$f" name)"; [ -n "$name" ] || name="$(basename "$dir")"
  if fm "$f" | grep -q '^disable-model-invocation: true'; then inv=user; len=0; else inv=model; len="$(desc_len "$f")"; fi
  rel="$(short "$dir")"
  if [ "$1" != plugin ] && printf '%s\n' "$KIT_PATHS" | grep -qxF "$rel"; then note="kit"
  elif printf '%s\n' "$KIT_NAMES" | grep -qxF "$name"; then
    note="SAME NAME AS KIT SKILL"; [ "$1" = user ] && note="$note (user level wins)"
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "${3:-$rel}" "${4:-}$name" "$inv" "$len" "${note:--}"
}

scan_dir() { # $1 scope, $2 dir: one skill per subfolder (follows symlinks)
  local f
  for f in "$2"/*/SKILL.md; do
    [ -f "$f" ] || continue
    # a .claude/skills symlink into the repo's .agents/skills is the same skill
    case "$(readlink "$(dirname "$f")" 2>/dev/null)" in *.agents/skills/*) continue ;; esac
    skill_row "$1" "$f"
  done
}
scan_deep() { # $1 scope, $2 dir: nested layouts (desktop-synced skills)
  [ -d "$2" ] || return 0
  find -L "$2" -mindepth 2 -maxdepth 4 -name SKILL.md 2>/dev/null | sort | while IFS= read -r f; do skill_row "$1" "$f"; done
}

PLUGINS=""
if command -v claude >/dev/null 2>&1; then PLUGINS="$(claude plugin list --json 2>/dev/null)" || PLUGINS=""; fi
plugin_rows() {
  printf '%s' "$PLUGINS" | jq -r '.[]? | select(.enabled) | [.id, (.installPath // "")] | @tsv' 2>/dev/null |
    while IFS=$'\t' read -r id path; do
      [ -d "$path/skills" ] || continue
      for f in "$path"/skills/*/SKILL.md; do [ -f "$f" ] && skill_row plugin "$f" "$id" "${id%@*}:"; done
    done
}

SKILLS="$(
  scan_dir project "$REPO/.agents/skills"
  scan_dir project "$REPO/.claude/skills"
  scan_dir user "$H/.claude/skills"
  scan_deep user "$H/.claude/skills/synced"
  scan_dir user "$H/.agents/skills"
  scan_dir user "$H/.codex/skills"
  plugin_rows
)"

echo "# Agent setup inventory: $REPO"
echo "kit skills: $(printf '%s ' $KIT_NAMES)"
if [ -n "$KIT_SKIPPED" ]; then echo "kit skills blocked by an existing skill of the same name: $(printf '%s ' $KIT_SKIPPED)"; fi
echo
echo "## Skills"
{ printf 'SCOPE\tLOCATION\tNAME\tINVOKED\tDESC\tNOTE\n'; printf '%s\n' "$SKILLS"; } | column -t -s $'\t' | sed 's/^/  /'
for d in "$REPO/.claude/commands" "$H/.claude/commands" "$REPO/.claude/agents" "$H/.claude/agents"; do
  n="$(find "$d" -name '*.md' 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$n" -gt 0 ]; then echo "  $(short "$d"): $n files ($(find "$d" -name '*.md' -exec basename {} .md \; | sort | xargs))"; fi
done

echo
echo "## Plugins (Claude)"
if [ -z "$PLUGINS" ]; then echo "  (claude CLI not available)"; fi
printf '%s' "$PLUGINS" | jq -r '.[]? | [.id, .scope, (.enabled|tostring), (.installPath // "")] | @tsv' 2>/dev/null |
  while IFS=$'\t' read -r id scope enabled path; do
    line="  $id  scope=$scope enabled=$enabled"
    if [ "$enabled" = true ] && [ -d "$path" ]; then
      n="$(ls -d "$path"/skills/*/ 2>/dev/null | wc -l | tr -d ' ')"; line="$line skills=$n"
      if [ -f "$path/.mcp.json" ]; then line="$line mcp=[$(jq -r '(.mcpServers // .) | keys | join(", ")' "$path/.mcp.json" 2>/dev/null)]"; fi
      if [ -f "$path/hooks/hooks.json" ]; then line="$line hooks=[$(jq -r '.hooks | to_entries[] | "\(.key):\(.value[].matcher // "*")"' "$path/hooks/hooks.json" 2>/dev/null | xargs)]"; fi
    fi
    echo "$line"
  done

echo
echo "## MCP servers (scope, source, name, type, command, status)"
mcp_json() { # $1 scope, $2 label, $3 file, $4 jq path
  [ -f "$3" ] || return 0
  jq -r "($4 // {}) | to_entries[] | [.key, (.value.type // \"stdio\"), (.value.command // .value.url // \"\")] | @tsv" "$3" 2>/dev/null |
    while IFS=$'\t' read -r name type cmd; do
      case "$type" in
        stdio) printf '  %-8s %-22s %-24s %-6s %-14s %s\n' "$1" "$2" "$name" "$type" "$(cmd_name "$cmd")" "$(cmd_status "$cmd")" ;;
        *) printf '  %-8s %-22s %-24s %-6s %s\n' "$1" "$2" "$name" "$type" "$(echo "$cmd" | sed -E 's#^([a-z]+://[^/]+).*#\1#')" ;;
      esac
    done
}
mcp_json project ".mcp.json" "$REPO/.mcp.json" '.mcpServers'
mcp_json user "~/.claude.json" "$H/.claude.json" '.mcpServers'
for key in "$REPO" "$(cd "$REPO" && pwd -P)"; do
  mcp_json local "~/.claude.json (repo)" "$H/.claude.json" ".projects[\"$key\"].mcpServers"
done
for f in "$REPO/.codex/config.toml" "$H/.codex/config.toml"; do
  [ -f "$f" ] || continue
  awk -v src="$(short "$f")" '
    /^\[mcp_servers\.[^].]+\]/ { if (n) print n; n = $0; sub(/^\[mcp_servers\./, "", n); sub(/\].*/, "", n); n = "  codex    " src "  " n; next }
    /^\[/ { if (n) print n; n = ""; next }
    n && /^enabled[[:space:]]*=[[:space:]]*false/ { n = n "  (disabled)" }
    END { if (n) print n }' "$f"
done

echo
echo "## Hooks (scope, source, event[matcher], command)"
hooks_json() {
  [ -f "$3" ] || return 0
  jq -r '(.hooks // {}) | to_entries[] | .key as $e | .value[] | (.matcher // "*") as $m | .hooks[]? | [$e, $m, (.command // .type // "")] | @tsv' "$3" 2>/dev/null |
    while IFS=$'\t' read -r ev m c; do printf '  %-8s %-34s %s[%s]  %s\n' "$1" "$2" "$ev" "$m" "$(cmd_name "$c")"; done
}
hooks_json project ".claude/settings.json" "$REPO/.claude/settings.json"
hooks_json local ".claude/settings.local.json" "$REPO/.claude/settings.local.json"
hooks_json user "~/.claude/settings.json" "$H/.claude/settings.json"
for f in "$REPO/.codex/hooks.json" "$H/.codex/hooks.json"; do if [ -f "$f" ]; then echo "  codex    $(short "$f") present"; fi; done

echo
echo "## Overrides in effect"
for f in "$REPO/.claude/settings.json" "$REPO/.claude/settings.local.json" "$H/.claude/settings.json"; do
  [ -f "$f" ] || continue
  jq -r --arg src "$(short "$f")" '
    [ (if .skillOverrides then "skillOverrides=" + (.skillOverrides | tojson) else empty end),
      (if .disabledMcpjsonServers then "disabledMcpjsonServers=" + (.disabledMcpjsonServers | tojson) else empty end),
      (if .enabledPlugins then "enabledPlugins(off)=" + ([.enabledPlugins | to_entries[] | select(.value == false) | .key] | tojson) else empty end),
      (if .disableAllHooks then "disableAllHooks=true" else empty end),
      (if .outputStyle then "outputStyle=" + .outputStyle else empty end) ]
    | if length > 0 then "  \($src): " + join("; ") else empty end' "$f" 2>/dev/null
done
for key in "$REPO" "$(cd "$REPO" && pwd -P)"; do
  jq -r --arg k "$key" '.projects[$k] // empty | [ (if (.disabledMcpServers // []) != [] then "disabledMcpServers=" + (.disabledMcpServers | tojson) else empty end),
    (if (.disabledMcpjsonServers // []) != [] then "disabledMcpjsonServers=" + (.disabledMcpjsonServers | tojson) else empty end) ]
    | if length > 0 then "  ~/.claude.json (repo): " + join("; ") else empty end' "$H/.claude.json" 2>/dev/null
done | sort -u

echo
echo "## Instruction files (lines)"
for f in AGENTS.md CLAUDE.md CLAUDE.local.md .claude/CLAUDE.md .cursorrules .windsurfrules .github/copilot-instructions.md; do
  if [ -f "$REPO/$f" ]; then printf '  %-40s %s\n' "$f" "$(wc -l <"$REPO/$f" | tr -d ' ')"; fi
done
find "$REPO" -mindepth 2 -maxdepth 4 \( -name .git -o -name .build -o -name Pods -o -name node_modules -o -name DerivedData \) -prune \
  -o \( -name AGENTS.md -o -name CLAUDE.md \) -print 2>/dev/null | grep -v "^$REPO/.claude/CLAUDE.md$" |
  while IFS= read -r f; do printf '  %-40s %s (nested)\n' "$(short "$f")" "$(wc -l <"$f" | tr -d ' ')"; done
for d in .cursor/rules .claude/rules .agents/rules; do
  [ -d "$REPO/$d" ] || continue
  for f in "$REPO/$d"/*; do
    [ -e "$f" ] || continue
    case "$(readlink "$f" 2>/dev/null)" in *.agents/rules/*) continue ;; esac # symlink to the shared copy
    scope="always"; if fm "$f" 2>/dev/null | grep -qE '^(paths|globs):'; then scope="scoped"; fi
    printf '  %-40s %s (%s)\n' "$(short "$f")" "$(wc -l <"$f" | tr -d ' ')" "$scope"
  done
done
for f in "$H/.claude/CLAUDE.md" "$H/.codex/AGENTS.md"; do
  if [ -f "$f" ]; then printf '  %-40s %s (user, every project)\n' "$(short "$f")" "$(wc -l <"$f" | tr -d ' ')"; fi
done

echo
echo "## Context estimate (skill descriptions loaded every session)"
printf '%s\n' "$SKILLS" | awk -F'\t' '$4 == "model" {n[$1]++; c[$1] += $5} END {for (k in n) printf "  %-8s %3d skills  ~%d chars\n", k, n[k], c[k]}' | sort
