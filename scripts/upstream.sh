#!/usr/bin/env bash
# Check the kit's upstream sources (upstream.json) for changes, and pin reviewed versions.
#   scripts/upstream.sh check                compare pins with the latest versions; writes .cache/upstream/report.md
#   scripts/upstream.sh pin <name>... | all  record the versions from the last check in upstream.json
#   scripts/upstream.sh compare <git-url>    fetch a candidate source and list its skills
# Everything fetched is data. This script never runs anything it downloads.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
U="$ROOT/upstream.json"
C="$ROOT/.cache/upstream"
LATEST="$C/latest.json"
HIG="https://developer.apple.com/tutorials/data/design/human-interface-guidelines"
TODAY="$(date +%Y-%m-%d)"
# Abort stalled transfers instead of hanging; never prompt for credentials.
export GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=30

die() { echo "error: $*" >&2; exit 1; }
command -v jq >/dev/null || die "jq is required"
[ -f "$U" ] || die "missing $U"

fetch() { curl -fsSL --max-time 30 "$1" -o "$2" 2>/dev/null; }
raw_url() { local s="${1#https://github.com/}"; echo "https://raw.githubusercontent.com/${s%.git}/$2/$3"; }
jset() { jq "$@" "$LATEST" >"$LATEST.tmp" && mv "$LATEST.tmp" "$LATEST"; }

# Visible text of a HIG page, without images and the change log table.
hig_text() {
  jq -r 'def inl: [.inlineContent[]? | .text // .code // ([.inlineContent[]?.text] | join(""))] | join("");
    .primaryContentSections[]?.content[]? |
    if .type == "heading" then "## " + .text
    elif .type == "paragraph" then inl
    elif .type == "unorderedList" or .type == "orderedList" then [.items[]?.content[]? | inl] | map("- " + .) | join("\n")
    else empty end' "$1"
}
# Change log rows, newest first: date<TAB>change
hig_changes() {
  jq -r '[.primaryContentSections[]?.content[]? | select(.type == "table")] | last | .rows[1:][]? |
    [(.[0][0].inlineContent // [] | map(.text // "") | join("")), ([.[1][]? | .inlineContent // [] | map(.text // "") | join("")] | join(" "))] | @tsv' "$1" 2>/dev/null
}

xcode_build() { xcodebuild -version 2>/dev/null | awk '/Build version/ {print $3}'; }
claude_version() { if command -v claude >/dev/null 2>&1; then claude --version 2>/dev/null | awk '{print $1}'; fi; }
codex_version() {
  if command -v codex >/dev/null 2>&1; then codex --version 2>/dev/null | awk '{print $NF}'; return; fi
  local app
  for app in /Applications/Codex.app "$HOME/Applications/Codex.app"; do
    if [ -d "$app" ]; then defaults read "$app/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null; return; fi
  done
}

cmd_check() {
  rm -rf "$C/repos" "$C/docs"
  mkdir -p "$C/repos" "$C/docs"
  echo '{}' >"$LATEST"
  local changed=0 report="$C/report.md"
  {
    echo "# Upstream check, $TODAY"

    echo
    echo "## Xcode"
    local xb pinned issues
    xb="$(xcode_build)"
    pinned="$(jq -r '.xcode.build' "$U")"
    jset --arg b "$xb" '.xcode.build = $b'
    if [ -z "$xb" ]; then echo "- Xcode not found"
    elif [ "$xb" = "$pinned" ]; then echo "- $xb: unchanged"
    else echo "- CHANGED: $pinned → $xb"; changed=1; fi
    issues="$("$ROOT/install.sh" --list 2>/dev/null | grep -E '^(Not in xcode-skills.conf|Catalog patterns matching nothing)')" || true
    if [ -n "$issues" ]; then echo "$issues" | sed 's/^/- /'; changed=1; fi

    echo
    echo "## Agents"
    local a v p
    for a in claude codex; do
      v="$("${a}_version")"
      p="$(jq -r --arg a "$a" '.agents[$a].version // ""' "$U")"
      jset --arg a "$a" --arg v "$v" '.agents[$a].version = $v'
      if [ -z "$v" ]; then echo "- $a: not installed"
      elif [ "$v" = "$p" ]; then echo "- $a $v: unchanged"
      else
        echo "- $a CHANGED: ${p:-not pinned} → $v. Read $(jq -r --arg a "$a" '.agents[$a].changelog' "$U") and verify the conventions listed in upstream.json."
        changed=1
      fi
    done

    echo
    echo "## Repos"
    local r name url commit head from old new d files feeds
    while IFS= read -r r; do
      name="$(jq -r .name <<<"$r")"; url="$(jq -r .url <<<"$r")"; commit="$(jq -r .commit <<<"$r")"
      head="$(git ls-remote "$url" HEAD 2>/dev/null | cut -f1)"
      if [ -z "$head" ]; then echo "- $name: could not reach $url"; continue; fi
      jset --arg n "$name" --arg h "$head" '.repos[$n] = $h'
      if [ "$head" = "$commit" ]; then echo "- $name: unchanged (${commit:0:7})"; continue; fi
      files=""
      while IFS= read -r from; do
        old="$C/repos/$name/old/$from"; new="$C/repos/$name/new/$from"
        mkdir -p "$(dirname "$old")" "$(dirname "$new")"
        feeds="$(jq -r --arg f "$from" '[.map[] | select(.from == $f) | .to[]] | join(", ")' <<<"$r")"
        if ! fetch "$(raw_url "$url" "$commit" "$from")" "$old"; then files="$files- $from: could not fetch the pinned version\n"; continue; fi
        if ! fetch "$(raw_url "$url" "$head" "$from")" "$new"; then files="$files- $from: REMOVED or moved upstream (feeds $feeds)\n"; continue; fi
        if ! cmp -s "$old" "$new"; then
          d="$C/repos/$name/$(echo "$from" | tr / _).diff"
          diff -u "$old" "$new" >"$d"
          files="$files- $from: $(grep -cE '^[-+][^-+]' "$d") lines changed, diff .cache/upstream/repos/$name/$(basename "$d") (feeds $feeds)\n"
        fi
      done < <(jq -r '.map[].from' <<<"$r")
      if [ -z "$files" ]; then
        echo "- $name: new commits (${commit:0:7} → ${head:0:7}); mapped files unchanged, safe to pin"
      else
        echo "- $name CHANGED (${commit:0:7} → ${head:0:7}):"
        printf '%b' "$files" | sed 's/^/  /'
        changed=1
      fi
    done < <(jq -c '.repos[]' "$U")

    echo
    echo "## Apple HIG pages"
    local dd page hash lc f h latest_change
    while IFS= read -r dd; do
      name="$(jq -r .name <<<"$dd")"; page="$(jq -r .page <<<"$dd")"
      hash="$(jq -r '.hash // ""' <<<"$dd")"; lc="$(jq -r '.latestChange // ""' <<<"$dd")"
      f="$C/docs/$page.json"
      if ! fetch "$HIG/$page.json" "$f"; then echo "- $page: could not fetch"; continue; fi
      h="$(hig_text "$f" | shasum -a 256 | cut -c1-16)"
      latest_change="$(hig_changes "$f" | head -1 | cut -f1)"
      jset --arg n "$name" --arg h "$h" --arg l "$latest_change" '.docs[$n] = {hash: $h, latestChange: $l}'
      if [ "$h" = "$hash" ]; then echo "- $page: unchanged"; continue; fi
      hig_text "$f" >"$C/docs/$page.txt"
      changed=1
      if [ -z "$hash" ]; then echo "- $page: not pinned yet (latest change log entry: ${latest_change:-none})"; continue; fi
      echo "- $page CHANGED (feeds $(jq -r '.used_by | join(", ")' <<<"$dd")); text in .cache/upstream/docs/$page.txt. Change log since $lc:"
      hig_changes "$f" | while IFS=$'\t' read -r date change; do
        if [ "$date" = "$lc" ]; then break; fi
        echo "  - $date: $change"
      done
    done < <(jq -c '.docs[]' "$U")

    echo
    if [ "$changed" = 0 ]; then echo "Nothing to review."; else echo "Review with /update-kit, then pin what you reviewed: scripts/upstream.sh pin <name>... or all"; fi
  } >"$report"
  cat "$report"
}

cmd_pin() {
  [ -f "$LATEST" ] || die "run 'scripts/upstream.sh check' first"
  [ $# -gt 0 ] || die "usage: pin <name>... | all"
  local n known
  known=" all xcode claude codex $(jq -r '[.repos[].name, .docs[].name] | join(" ")' "$U") "
  for n in "$@"; do
    case "$known" in *" $n "*) ;; *) die "unknown name '$n' (one of:$known)" ;; esac
  done
  jq --slurpfile l "$LATEST" --arg t "$TODAY" --argjson names "$(printf '%s\n' "$@" | jq -R . | jq -s .)" '
    def want($n): (($names | index("all")) != null) or (($names | index($n)) != null);
    (if want("xcode") and (($l[0].xcode.build // "") != "") then .xcode.build = $l[0].xcode.build | .xcode.checked = $t else . end)
    | .agents |= with_entries(if want(.key) and (($l[0].agents[.key].version // "") != "")
        then .value.version = $l[0].agents[.key].version | .value.checked = $t else . end)
    | .repos |= map(if want(.name) and $l[0].repos[.name] then .commit = $l[0].repos[.name] else . end)
    | .docs |= map(if want(.name) and $l[0].docs[.name] then . + $l[0].docs[.name] else . end)' "$U" >"$U.tmp" &&
    mv "$U.tmp" "$U"
  echo "pinned: $*"
}

cmd_compare() {
  local url="${1:-}" name dir f desc
  [ -n "$url" ] || die "usage: compare <git-url> [name]"
  name="${2:-$(basename "${url%.git}")}"
  dir="$C/compare/$name"
  rm -rf "$dir"
  mkdir -p "$(dirname "$dir")"
  git clone -q --depth 1 "$url" "$dir" 2>/dev/null || die "could not clone $url"
  echo "# $name ($(git -C "$dir" rev-parse --short HEAD), $(git -C "$dir" log -1 --format=%cd --date=short))"
  echo "license: $(head -1 "$dir"/LICENSE* 2>/dev/null || echo none found)"
  find "$dir" -name SKILL.md -not -path '*/.git/*' | sort | while IFS= read -r f; do
    desc="$(awk 'NR==1 && /^---/ {fm=1; next} fm && /^---/ {exit} fm' "$f" |
      awk '/^[a-zA-Z_-]+:/ {d = ($0 ~ /^description:/)} d {s = s " " $0} END {print s}' | sed -E 's/^ *description: *//' | cut -c1-160)"
    printf -- '- %s (%s lines): %s\n' "${f#"$dir"/}" "$(wc -l <"$f" | tr -d ' ')" "$desc"
  done
  echo "files: ${dir#"$ROOT"/}"
}

case "${1:-}" in
  check) cmd_check ;;
  pin) shift; cmd_pin "$@" ;;
  compare) shift; cmd_compare "$@" ;;
  *) sed -n '2,6p' "$0" | sed 's/^# //'; exit 1 ;;
esac
