#!/usr/bin/env bash
# Install a lean, agent-agnostic setup into an Apple-platform repo. Re-run to update.
# Shared content goes in .agents/ (read by any agent); Claude gets symlinks in .claude/.
# Needs: macOS, Xcode 26.3+ (for Xcode skills), jq (ships with macOS).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
KIT="$ROOT/kit"
CATALOG="$ROOT/xcode-skills.conf"
MANIFEST_REL=".agents/apple-kit.json"
LEGACY_MANIFEST=".claude/apple-kit.json" # v1 location
LOCAL_REL=".agents/apple-kit.local.json" # per machine, never committed: where this kit lives
GATE_CMD='bash "$(git rev-parse --show-toplevel)/.agents/skills/implement/scripts/gate.sh" --hook'
STYLE="Concise" # built into Claude Code; ship kit/output-styles/<name>.md for a custom one
MARK_BEGIN="# >>> apple-kit (managed by install.sh)"
MARK_END="# <<< apple-kit"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

usage() {
  cat <<'EOF'
Usage:
  ./install.sh <repo> [--with g1,g2] [--without g1,g2] [--private] [--dry-run]
  ./install.sh --uninstall <repo>
  ./install.sh --list

Installs into <repo>/.claude: kit skills, rules, and output style; merges kit
permissions into settings; adds Xcode skills from the "default" group, groups
detected in the repo, and groups from --with. Choices are remembered on re-run.

  --with g1,g2     add Xcode skill groups (see --list). "all" = every skill.
                   "xcode-mcp" also adds Xcode's MCP server to .mcp.json.
                   "codex-hooks" adds the implement gate to .codex/hooks.json.
  --without g1,g2  drop groups, including detected ones
  --private        keep everything out of git (.git/info/exclude, settings.local.json)
  --notify         macOS notification when /implement or /design-to-screen finishes
                   (this machine only; --no-notify turns it off)
  --dry-run        print the plan, change nothing
EOF
}

die() { echo "error: $*" >&2; exit 1; }
warn() { echo "warning: $*" >&2; }

# ---------- word lists (space or comma separated) ----------

words() { echo "$*" | tr ',' ' ' | xargs; }
words_union() { echo "$1 $2" | tr ', ' '\n\n' | awk 'NF && !seen[$0]++' | xargs; }
words_minus() {
  local w out="" drop=" $(words "$2") "
  for w in $(words "$1"); do
    case "$drop" in *" $w "*) ;; *) out="$out $w" ;; esac
  done
  words "$out"
}

SEL=" default "
has_group() { case "$SEL" in *" $1 "*) return 0 ;; esac; return 1; }

# ---------- Xcode skills ----------

XCODE_SKILLS=""
XCODE_BUILD=""

# Prefers Xcode's packaged Claude plugin (a superset of `xcrun agent skills export`).
find_xcode_skills() {
  local p=""
  XCODE_BUILD="$(xcodebuild -version 2>/dev/null | awk '/Build version/ {print $3}')" || XCODE_BUILD=""
  p="$(xcrun agent plugin path --plugin-format claude 2>/dev/null)" || p=""
  if [ -n "$p" ] && [ -d "$p/skills" ]; then
    XCODE_SKILLS="$p/skills"
  else
    mkdir -p "$TMP/xcode"
    if xcrun agent skills export --output-dir "$TMP/xcode" >/dev/null 2>&1; then
      XCODE_SKILLS="$TMP/xcode"
    else
      warn "no Xcode skills found (needs Xcode 26.3+ via xcode-select); skipping them"
    fi
  fi
}

xcode_skill_names() {
  local d
  if [ -n "$XCODE_SKILLS" ]; then
    for d in "$XCODE_SKILLS"/*/; do basename "$d"; done
  fi
}

catalog() { grep -vE '^[[:space:]]*(#|$)' "$CATALOG" | awk '{print $1, $2}'; }
catalog_groups() { catalog | awk '!seen[$2]++ {print $2}'; }

group_of() {
  local pattern group
  while read -r pattern group; do
    case "$1" in $pattern) echo "$group"; return ;; esac
  done < <(catalog)
}

# ---------- repo detection ----------

detect_groups() {
  local r="$1" files="" facts="" imports="" fam="" any_swift="" out=""
  files="$(find "$r" \( -name .git -o -name .build -o -name Pods -o -name DerivedData -o -name node_modules \) -prune \
    -o \( -name project.pbxproj -o -name project.yml -o -name Package.swift \) -print 2>/dev/null)" || true
  if [ -n "$files" ]; then
    facts="$(echo "$files" | tr '\n' '\0' | xargs -0 grep -hoE \
      'SDKROOT = [a-z]+|TARGETED_DEVICE_FAMILY[:= ]+"?[0-9,]+|platform: [A-Za-z]+|\.iOS\(' 2>/dev/null | sort -u)" || true
  fi
  case "$facts" in *"SDKROOT = iphoneos"* | *"platform: iOS"* | *".iOS("*) out="$out ios" ;; esac
  case "$facts" in *"SDKROOT = macosx"* | *"platform: macOS"*) out="$out macos" ;; esac
  for fam in $(echo "$facts" | sed -nE 's/.*TARGETED_DEVICE_FAMILY[:= ]+"?([0-9,]+).*/\1/p'); do
    case ",$fam," in *,2,*) out="$out ipad" ;; esac
  done
  imports="$(grep -rhoE --include='*.swift' --exclude-dir=.git --exclude-dir=.build --exclude-dir=Pods \
    --exclude-dir=DerivedData 'import (SwiftUI|AppIntents|FoundationModels)' "$r" 2>/dev/null | sort -u)" || true
  case "$imports" in *SwiftUI*) out="$out swiftui" ;; esac
  case "$imports" in *AppIntents*) out="$out intents" ;; esac
  case "$imports" in *FoundationModels*) out="$out ai" ;; esac
  any_swift="$(find "$r" -name '*.swift' -not -path '*/.build/*' 2>/dev/null | head -1)" || true
  if [ -z "$any_swift" ]; then out="$out swiftui"; fi # new project: assume SwiftUI
  words_union "$out" ""
}

# ---------- file helpers ----------

kit_items() {
  local d x
  for d in skills rules output-styles; do
    for x in "$KIT/$d"/*; do
      if [ -e "$x" ]; then echo "$d/$(basename "$x")"; fi
    done
  done
}

# Only ever deletes paths this script installs.
safe_rm() {
  case "$1" in
    *..*) warn "refusing to remove $1"; return 0 ;;
    .agents/skills/?* | .agents/rules/?* | .claude/skills/?* | .claude/rules/?* | .claude/output-styles/?*) ;;
    *) warn "refusing to remove $1"; return 0 ;;
  esac
  if [ "$DRY" = 0 ]; then rm -rf "${REPO:?}/$1"; fi
}

# Rewrites a JSON file with jq; deletes it if the result is {}.
jq_edit() {
  local f="$1"
  shift
  if [ ! -s "$f" ]; then echo '{}' >"$f"; fi
  jq "$@" "$f" >"$TMP/edit.json"
  if [ "$(jq -c . "$TMP/edit.json")" = "{}" ]; then rm -f "$f"; else mv "$TMP/edit.json" "$f"; fi
}

exclude_file() {
  local p
  p="$(git -C "$REPO" rev-parse --git-path info/exclude 2>/dev/null)" || return 1
  case "$p" in /*) ;; *) p="$REPO/$p" ;; esac
  echo "$p"
}

# Replaces the apple-kit block in .git/info/exclude ("" removes it).
write_exclude() {
  local f
  f="$(exclude_file)" || return 0
  mkdir -p "$(dirname "$f")"
  touch "$f"
  awk -v b="$MARK_BEGIN" -v e="$MARK_END" '$0==b {skip=1; next} $0==e {skip=0; next} !skip' "$f" >"$TMP/exclude"
  if [ -n "$1" ]; then printf '%s\n%s\n%s\n' "$MARK_BEGIN" "$1" "$MARK_END" >>"$TMP/exclude"; fi
  cat "$TMP/exclude" >"$f"
}

remove_codex_hook() {
  [ -f "$REPO/.codex/hooks.json" ] || return 0
  jq_edit "$REPO/.codex/hooks.json" --arg c "$GATE_CMD" '
    .hooks.Stop = [.hooks.Stop[]? | .hooks = [.hooks[]? | select(.command != $c)] | select(.hooks != [])]
    | if .hooks.Stop == [] then del(.hooks.Stop) else . end
    | if .hooks == {} then del(.hooks) else . end'
}

is_tracked() { git -C "$REPO" ls-files --error-unmatch "$1" >/dev/null 2>&1; }

kit_version() { git -C "$ROOT" describe --tags --always --dirty 2>/dev/null || echo dev; }

# ---------- settings ----------

# Rules from kit/settings.json this kit owns in $1: ones it added now or earlier.
# Rules the user already had are not owned, so uninstall leaves them.
owned_rules() {
  jq -c --slurpfile k "$KIT/settings.json" --argjson prev "$2" '
    def own($kind):
      ($k[0].permissions[$kind] // []) as $want
      | (.permissions[$kind] // []) as $have
      | ($prev[$kind] // []) as $was
      | [$want[] | . as $x | select(($was | any(. == $x)) or ($have | any(. == $x) | not))];
    {allow: own("allow"), deny: own("deny")}' "$1"
}

# Adds kit permission rules; drops rules the kit owned but no longer ships.
merge_settings() {
  jq_edit "$1" --slurpfile k "$KIT/settings.json" --argjson prev "$2" '
    def merge($kind):
      ($k[0].permissions[$kind] // []) as $want
      | (($prev[$kind] // []) - $want) as $stale
      | .permissions[$kind] = reduce $want[] as $x
          (((.permissions[$kind] // []) - $stale); if any(.[]; . == $x) then . else . + [$x] end)
      | if .permissions[$kind] == [] then del(.permissions[$kind]) else . end;
    merge("allow") | merge("deny")'
}

unmerge_settings() {
  jq_edit "$1" --argjson o "$2" '
    def drop($kind):
      if .permissions[$kind] then
        .permissions[$kind] -= ($o[$kind] // [])
        | if .permissions[$kind] == [] then del(.permissions[$kind]) else . end
      else . end;
    drop("allow") | drop("deny") | if .permissions == {} then del(.permissions) else . end'
}

# ---------- commands ----------

cmd_list() {
  local g n names map="" stale="" extra pattern group hit
  find_xcode_skills
  for n in $(xcode_skill_names); do map="$map$n $(group_of "$n")"$'\n'; done
  echo "Xcode ${XCODE_BUILD:-?} skills by group (default is always installed):"
  for g in $(catalog_groups); do
    names="$(awk -v g="$g" '$2 == g {printf " %s", $1}' <<<"$map")"
    printf '  %-10s%s\n' "$g" "${names:- (none in this Xcode)}"
  done
  extra="$(awk 'NF == 1 {printf " %s", $1}' <<<"$map")"
  while read -r pattern group; do
    hit=""
    for n in $(xcode_skill_names); do
      case "$n" in $pattern) hit=1; break ;; esac
    done
    if [ -z "$hit" ]; then stale="$stale $pattern"; fi
  done < <(catalog)
  if [ -n "$extra" ]; then echo "Not in xcode-skills.conf (only with --with all):$extra"; fi
  if [ -n "$stale" ]; then echo "Catalog patterns matching nothing:$stale"; fi
  echo "Kit (always): $(kit_items | xargs)"
}

cmd_install() {
  [ -d "$1" ] || die "not a directory: $1"
  REPO="$(cd "$1" && pwd)"
  [ "$REPO" != "$ROOT" ] || die "that's the kit repo; pass an app repo"
  local manifest="$REPO/$MANIFEST_REL" old='{}' mode git_dir="" detected with without
  if [ -f "$manifest" ]; then
    old="$(cat "$manifest")"
  elif [ -f "$REPO/$LEGACY_MANIFEST" ]; then
    old="$(cat "$REPO/$LEGACY_MANIFEST")"
  fi

  mode="$(jq -r '.mode // "team"' <<<"$old")"
  if [ "$PRIVATE" = 1 ]; then
    if [ "$old" != "{}" ] && [ "$mode" = team ]; then die "installed in team mode; --uninstall first"; fi
    mode=private
  fi
  git_dir="$(git -C "$REPO" rev-parse --absolute-git-dir 2>/dev/null)" || git_dir=""
  if [ "$mode" = private ] && [ -z "$git_dir" ]; then die "--private needs a git repo"; fi

  # groups: (default + detected + with) - without; with/without are remembered
  detected="$(detect_groups "$REPO")"
  with="$(words_minus "$(words_union "$(jq -r '(.with // []) | join(" ")' <<<"$old")" "$WITH")" "$WITHOUT")"
  without="$(words_minus "$(words_union "$(jq -r '(.without // []) | join(" ")' <<<"$old")" "$WITHOUT")" "$WITH")"
  SEL=" $(words_minus "$(words_union "default $detected" "$with")" "$without") "
  local g known=" all codex-hooks $(catalog_groups | xargs) "
  for g in $(words "$WITH $WITHOUT"); do
    case "$known" in *" $g "*) ;; *) warn "unknown group '$g' (see --list)" ;; esac
  done

  find_xcode_skills
  # plan lines: source, destination, Claude symlink (empty for Claude-only items)
  local plan="" rel name picked=""
  for rel in $(kit_items); do
    case "$rel" in
      output-styles/*) plan="$plan$KIT/$rel	.claude/$rel"$'\n' ;;
      *) plan="$plan$KIT/$rel	.agents/$rel	.claude/$rel"$'\n' ;;
    esac
  done
  for name in $(xcode_skill_names); do
    if has_group all || has_group "$(group_of "$name")"; then
      plan="$plan$XCODE_SKILLS/$name	.agents/skills/$name	.claude/skills/$name"$'\n'
      picked="$picked $name"
    fi
  done

  # copy, never touching paths we don't manage
  local old_paths new_paths="" skipped="" removed="" src link p
  old_paths="$(jq -r '.paths[]?' <<<"$old")"
  foreign() { { [ -e "$REPO/$1" ] || [ -L "$REPO/$1" ]; } && ! grep -qxF "$1" <<<"$old_paths"; }
  while IFS=$'\t' read -r src rel link; do
    if [ -z "$rel" ]; then continue; fi
    if foreign "$rel" || { [ -n "$link" ] && foreign "$link"; }; then
      skipped="$skipped $rel"
      continue
    fi
    new_paths="$new_paths$rel"$'\n'
    if [ -n "$link" ]; then new_paths="$new_paths$link"$'\n'; fi
    if [ "$DRY" = 0 ]; then
      rm -rf "${REPO:?}/$rel"
      mkdir -p "$(dirname "$REPO/$rel")"
      cp -R "$src" "$REPO/$rel"
      chmod -R u+w "$REPO/$rel"
      # Xcode's plugin namespaces cross-skill references; project skills aren't namespaced.
      find "$REPO/$rel" -name '*.md' -exec sed -i '' 's/xcode-integration://g' {} +
      if [ -n "$link" ]; then
        rm -rf "${REPO:?}/$link"
        mkdir -p "$(dirname "$REPO/$link")"
        ln -s "../../$rel" "$REPO/$link"
      fi
    fi
  done <<<"$plan"
  for p in $old_paths; do
    if ! grep -qxF "$p" <<<"$new_paths"; then
      safe_rm "$p"
      removed="$removed $p"
    fi
  done

  local sfile=".claude/settings.json" owned='{}' mcp mcp_note="" chooks
  if [ "$mode" = private ]; then sfile=".claude/settings.local.json"; fi
  mcp="$(jq -r '.mcp // false' <<<"$old")"
  chooks="$(jq -r '.codexHooks // false' <<<"$old")"
  if [ "$DRY" = 0 ]; then
    mkdir -p "$REPO/.claude" "$REPO/.agents"
    if [ ! -s "$REPO/$sfile" ]; then echo '{}' >"$REPO/$sfile"; fi
    owned="$(owned_rules "$REPO/$sfile" "$(jq -c '.owned // {}' <<<"$old")")"
    merge_settings "$REPO/$sfile" "$(jq -c '.owned // {}' <<<"$old")"
    jq_edit "$REPO/.claude/settings.local.json" --arg s "$STYLE" 'if has("outputStyle") then . else .outputStyle = $s end'

    if has_group xcode-mcp; then
      if [ "$mode" = private ] && is_tracked .mcp.json; then
        warn ".mcp.json is tracked; skipping Xcode MCP in private mode (use: claude mcp add -s local xcode -- xcrun mcpbridge)"
      elif ! jq -e '.mcpServers.xcode' "$REPO/.mcp.json" >/dev/null 2>&1; then
        jq_edit "$REPO/.mcp.json" '.mcpServers.xcode = {type: "stdio", command: "xcrun", args: ["mcpbridge"]}'
        mcp=true
      fi
    elif [ "$mcp" = true ]; then
      jq_edit "$REPO/.mcp.json" 'del(.mcpServers.xcode) | if .mcpServers == {} then del(.mcpServers) else . end'
      mcp=false
    fi

    # Codex has no skill-scoped hooks: an opt-in project Stop hook runs the gate after every turn.
    if has_group codex-hooks; then
      if [ "$mode" = private ] && is_tracked .codex/hooks.json; then
        warn ".codex/hooks.json is tracked; skipping codex-hooks in private mode"
      elif ! jq -e --arg c "$GATE_CMD" '[.hooks.Stop[]?.hooks[]?.command] | index($c)' "$REPO/.codex/hooks.json" >/dev/null 2>&1; then
        mkdir -p "$REPO/.codex"
        jq_edit "$REPO/.codex/hooks.json" --arg c "$GATE_CMD" '.hooks.Stop = ((.hooks.Stop // []) + [{hooks: [{type: "command", command: $c, timeout: 120}]}])'
        chooks=true
      fi
    elif [ "$chooks" = true ]; then
      remove_codex_hook
      chooks=false
    fi
    if [ "$NOTIFY" = on ] && [ -n "$git_dir" ]; then touch "$git_dir/apple-kit-notify"; fi
    if [ "$NOTIFY" = off ] && [ -n "$git_dir" ]; then rm -f "$git_dir/apple-kit-notify"; fi

    if [ -n "$git_dir" ]; then
      local lines="/.claude/settings.local.json"$'\n'"/$LOCAL_REL"$'\n'"/.agents/backup/"
      if [ "$mode" = private ]; then
        for p in $new_paths; do lines="$lines"$'\n'"/$p"; done
        lines="$lines"$'\n'"/$MANIFEST_REL"
        # what /setup-repo and /spec write, unless the team already tracks it
        for p in AGENTS.md CLAUDE.md docs/agents docs/specs docs/audits; do
          if ! is_tracked "$p"; then lines="$lines"$'\n'"/$p"; fi
        done
        if [ "$mcp" = true ]; then lines="$lines"$'\n'"/.mcp.json"; fi
        if [ "$chooks" = true ]; then lines="$lines"$'\n'"/.codex/hooks.json"; fi
      fi
      write_exclude "$lines"
    fi

    jq -n --arg kit "$(kit_version)" --arg xcode "$XCODE_BUILD" --arg mode "$mode" --arg settings "$sfile" \
      --arg with "$with" --arg without "$without" --arg paths "$new_paths" --arg groups "$SEL" --arg skipped "$skipped" \
      --argjson owned "$owned" --argjson mcp "$mcp" --argjson chooks "$chooks" '
      def list: split("[ \n]"; null) | map(select(. != ""));
      {kit: $kit, xcode: $xcode, mode: $mode, groups: ($groups | list), with: ($with | list), without: ($without | list),
       paths: ($paths | list), skipped: ($skipped | list), settings: $settings, owned: $owned, mcp: $mcp, codexHooks: $chooks}' >"$manifest"
    rm -f "$REPO/$LEGACY_MANIFEST"
    jq -n --arg root "$ROOT" '{kitPath: $root, install: ($root + "/install.sh")}' >"$REPO/$LOCAL_REL"
  fi
  if [ "$mcp" = true ] || has_group xcode-mcp; then mcp_note=" + Xcode MCP in .mcp.json"; fi
  if [ "$chooks" = true ] || has_group codex-hooks; then mcp_note="$mcp_note + implement gate in .codex/hooks.json"; fi

  echo "apple-kit $(kit_version) → $REPO ($mode$([ "$DRY" = 1 ] && echo ', dry run, nothing changed'))"
  echo "groups: $(words "$SEL")"
  echo "xcode ${XCODE_BUILD:-?}:${picked:- none}"
  echo "kit: $(kit_items | xargs)"
  echo "layout: .agents/ (any agent), symlinked into .claude/"
  echo "settings: permissions → $sfile$mcp_note; outputStyle $STYLE → .claude/settings.local.json"
  if [ -n "$skipped" ]; then echo "skipped (exists, not managed by apple-kit):$skipped. Run /cleanup to resolve."; fi
  if [ -n "$removed" ]; then echo "removed:$removed"; fi
  if [ "$mode" = private ]; then
    echo "next: run /setup-repo in your agent. Nothing here shows up in git."
  else
    echo "next: run /setup-repo in your agent, then review and commit .agents/, .claude/, AGENTS.md, CLAUDE.md, docs/agents/."
  fi
}

cmd_uninstall() {
  [ -d "$1" ] || die "not a directory: $1"
  REPO="$(cd "$1" && pwd)"
  local manifest="$REPO/$MANIFEST_REL" m p sfile d
  if [ ! -f "$manifest" ] && [ -f "$REPO/$LEGACY_MANIFEST" ]; then manifest="$REPO/$LEGACY_MANIFEST"; fi
  [ -f "$manifest" ] || die "no $MANIFEST_REL in $REPO"
  m="$(cat "$manifest")"
  for p in $(jq -r '.paths[]?' <<<"$m"); do safe_rm "$p"; done
  sfile="$(jq -r '.settings' <<<"$m")"
  if [ -f "$REPO/$sfile" ]; then unmerge_settings "$REPO/$sfile" "$(jq -c '.owned // {}' <<<"$m")"; fi
  if [ -f "$REPO/.claude/settings.local.json" ]; then
    jq_edit "$REPO/.claude/settings.local.json" --arg s "$STYLE" 'if .outputStyle == $s then del(.outputStyle) else . end'
  fi
  if [ "$(jq -r '.mcp // false' <<<"$m")" = true ] && [ -f "$REPO/.mcp.json" ]; then
    jq_edit "$REPO/.mcp.json" 'del(.mcpServers.xcode) | if .mcpServers == {} then del(.mcpServers) else . end'
  fi
  if [ "$(jq -r '.codexHooks // false' <<<"$m")" = true ]; then remove_codex_hook; fi
  d="$(git -C "$REPO" rev-parse --absolute-git-dir 2>/dev/null)" || d=""
  if [ -n "$d" ]; then rm -f "$d/apple-kit-notify" "$d/apple-kit-gate"; fi
  write_exclude ""
  rm -f "$manifest" "$REPO/$LOCAL_REL"
  for d in .agents/skills .agents/rules .agents .claude/skills .claude/rules .claude/output-styles .claude .codex; do
    rmdir "$REPO/$d" 2>/dev/null || true
  done
  echo "apple-kit removed from $REPO (AGENTS.md, CLAUDE.md, docs/ left as is)"
}

# ---------- main ----------

CMD=install DRY=0 PRIVATE=0 WITH="" WITHOUT="" TARGET="" NOTIFY=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help) usage; exit 0 ;;
    --list) CMD=list ;;
    --uninstall) CMD=uninstall ;;
    --with) WITH="$WITH ${2:?--with needs groups}"; shift ;;
    --without) WITHOUT="$WITHOUT ${2:?--without needs groups}"; shift ;;
    --private) PRIVATE=1 ;;
    --notify) NOTIFY=on ;;
    --no-notify) NOTIFY=off ;;
    --dry-run) DRY=1 ;;
    -*) die "unknown option: $1" ;;
    *) [ -z "$TARGET" ] || die "one repo at a time"; TARGET="$1" ;;
  esac
  shift
done
WITH="$(words "$WITH")"
WITHOUT="$(words "$WITHOUT")"
command -v jq >/dev/null || die "jq is required"

case "$CMD" in
  list) cmd_list ;;
  install) [ -n "$TARGET" ] || { usage; exit 1; }; cmd_install "$TARGET" ;;
  uninstall) [ -n "$TARGET" ] || { usage; exit 1; }; cmd_uninstall "$TARGET" ;;
esac
