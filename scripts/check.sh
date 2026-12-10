#!/usr/bin/env bash
# Lint kit/ against the context budget, then smoke-test install.sh in throwaway repos.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FAIL=0
err() { echo "FAIL: $*"; FAIL=1; }
note() { echo "  $*"; }

frontmatter() { awk 'NR==1 && /^---/ {f=1; next} f && /^---/ {exit} f' "$1"; }
# Length of a skill's description as it appears in context (handles multi-line YAML).
desc_len() {
  frontmatter "$1" | awk '/^[a-zA-Z_-]+:/ {d = ($0 ~ /^description:/)} d {s = s $0} END {print length(s)}'
}
model_invocable() { ! frontmatter "$1" | grep -q '^disable-model-invocation: true'; }

echo "== kit lint"
for f in "$ROOT"/kit/skills/*/SKILL.md; do
  dir="$(basename "$(dirname "$f")")"
  name="$(frontmatter "$f" | sed -nE 's/^name:[[:space:]]*"?([^"]*)"?$/\1/p')"
  len="$(desc_len "$f")"
  lines="$(wc -l <"$f" | tr -d ' ')"
  [ "$name" = "$dir" ] || err "skills/$dir: frontmatter name '$name' doesn't match folder"
  [ "$len" -gt 0 ] || err "skills/$dir: missing description"
  [ "$len" -le 300 ] || err "skills/$dir: description is $len chars (max 300)"
  [ "$lines" -le 150 ] || err "skills/$dir: $lines lines (max 150; move detail to references/)"
  if model_invocable "$f"; then cost="$len"; else cost=0; fi
  note "skills/$dir: $lines lines, $cost description chars in context"
done
for f in "$ROOT"/kit/rules/*.md; do
  lines="$(wc -l <"$f" | tr -d ' ')"
  [ "$lines" -le 25 ] || err "rules/$(basename "$f"): $lines lines (max 25)"
  if frontmatter "$f" | grep -q '^paths:'; then scope="path-scoped"; else scope="ALWAYS loaded"; fi
  note "rules/$(basename "$f"): $lines lines, $scope"
done
jq -e . "$ROOT/kit/settings.json" >/dev/null || err "kit/settings.json isn't valid JSON"
bash -n "$ROOT/install.sh" || err "install.sh has syntax errors"

echo "== smoke test"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
R="$T/App"
mkdir -p "$R/App.xcodeproj" "$R/App" "$R/.claude/skills/mine"
printf 'SDKROOT = iphoneos;\nTARGETED_DEVICE_FAMILY = "1,2";\n' >"$R/App.xcodeproj/project.pbxproj"
printf 'import SwiftUI\n' >"$R/App/App.swift"
printf -- '---\nname: mine\ndescription: user skill\n---\n' >"$R/.claude/skills/mine/SKILL.md"
jq -n '{permissions: {allow: ["Bash(git status)", "Bash(swift build *)"]}}' >"$R/.claude/settings.json"
git -C "$R" init -q
git -C "$R" add -A
git -C "$R" -c user.name=check -c user.email=check@example.com commit -qm init
snapshot() { (cd "$R" && find . -path ./.git -prune -o -type f -print | sort | xargs shasum); }
BEFORE="$(snapshot)"
HAS_XCODE=0
if xcrun agent plugin path --plugin-format claude >/dev/null 2>&1; then HAS_XCODE=1; fi

run() { "$ROOT/install.sh" "$@" >"$T/out" 2>&1 || { err "install.sh $* failed:"; cat "$T/out"; }; }
expect() { [ -e "$R/$1" ] || err "missing after install: $1"; }
expect_not() { [ ! -e "$R/$1" ] || err "should not exist: $1"; }

# team mode
run "$R"
for p in .claude/skills/xcode-build/SKILL.md .claude/skills/init-claude-md/SKILL.md .claude/rules/swift.md \
  .claude/apple-kit.json .claude/skills/mine/SKILL.md; do expect "$p"; done
if [ "$HAS_XCODE" = 1 ]; then
  for p in modernize-tests swiftui-specialist app-resizability; do expect ".claude/skills/$p"; done
  expect_not .claude/skills/macos-touch-gestures
fi
jq -e '.permissions.allow | index("Bash(git status)") and index("Bash(xcodebuild *)")' "$R/.claude/settings.json" >/dev/null ||
  err "settings.json merge lost or missed rules"
[ "$(jq -r .outputStyle "$R/.claude/settings.local.json")" = Concise ] || err "outputStyle not set"
grep -q '^/.claude/settings.local.json$' "$R/.git/info/exclude" || err "settings.local.json not excluded"
jq -e '.owned.allow | index("Bash(swift build *)") == null' "$R/.claude/apple-kit.json" >/dev/null ||
  err "user's pre-existing rule recorded as kit-owned"

total=0
for f in "$R"/.claude/skills/*/SKILL.md; do
  case "$f" in */mine/*) continue ;; esac
  if model_invocable "$f"; then total=$((total + $(desc_len "$f"))); fi
done
note "iPad SwiftUI app: $(ls "$R/.claude/skills" | grep -vc '^mine$') skills, ~$total description chars in context"

AFTER="$(snapshot)"
run "$R"
[ "$(snapshot)" = "$AFTER" ] || err "re-running install changed files"

# sticky --with / --without
if [ "$HAS_XCODE" = 1 ]; then
  run "$R" --with a11y
  expect .claude/skills/accessibility-voiceover-specialist
  run "$R"
  expect .claude/skills/accessibility-voiceover-specialist
  run "$R" --without a11y,swiftui
  expect_not .claude/skills/accessibility-voiceover-specialist
  expect_not .claude/skills/swiftui-specialist
fi
run "$R" --with xcode-mcp
jq -e '.mcpServers.xcode' "$R/.mcp.json" >/dev/null 2>&1 || err "xcode-mcp didn't add .mcp.json"

run --uninstall "$R"
[ "$(snapshot)" = "$BEFORE" ] || { err "uninstall didn't restore the repo"; diff <(echo "$BEFORE") <(snapshot) || true; }
grep -q apple-kit "$R/.git/info/exclude" && err "exclude block left behind"

# private mode
run "$R" --private
[ -z "$(git -C "$R" status --porcelain)" ] || { err "private mode shows in git status:"; git -C "$R" status --porcelain; }
run --uninstall "$R"
[ "$(snapshot)" = "$BEFORE" ] || err "private uninstall didn't restore the repo"

if [ "$FAIL" = 0 ]; then echo "OK"; else exit 1; fi
