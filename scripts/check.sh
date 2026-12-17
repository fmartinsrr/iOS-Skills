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
for f in "$ROOT"/kit/skills/*/SKILL.md "$ROOT"/.agents/skills/*/SKILL.md; do
  d="$(dirname "$f")"
  dir="$(basename "$d")"
  where="${d#"$ROOT"/}"
  name="$(frontmatter "$f" | sed -nE 's/^name:[[:space:]]*"?([^"]*)"?$/\1/p')"
  len="$(desc_len "$f")"
  lines="$(wc -l <"$f" | tr -d ' ')"
  [ "$name" = "$dir" ] || err "$where: frontmatter name '$name' doesn't match folder"
  [ "$len" -gt 0 ] || err "$where: missing description"
  [ "$len" -le 300 ] || err "$where: description is $len chars (max 300)"
  [ "$lines" -le 150 ] || err "$where: $lines lines (max 150; move detail to references/)"
  if model_invocable "$f"; then
    cost="$len"
  else
    cost=0
    grep -q 'allow_implicit_invocation: false' "$d/agents/openai.yaml" 2>/dev/null ||
      err "$where: user-invoked but agents/openai.yaml lacks allow_implicit_invocation: false"
  fi
  if frontmatter "$f" | grep -q '^  source:' && [ ! -f "$d/LICENSE.md" ]; then err "$where: adapted skill (metadata.source) without LICENSE.md"; fi
  case "$where" in kit/*) note "$where: $lines lines, $cost description chars in context" ;; esac
done
for f in "$ROOT"/kit/rules/*.md; do
  lines="$(wc -l <"$f" | tr -d ' ')"
  [ "$lines" -le 25 ] || err "rules/$(basename "$f"): $lines lines (max 25)"
  if frontmatter "$f" | grep -q '^paths:'; then scope="path-scoped"; else scope="ALWAYS loaded"; fi
  note "kit/rules/$(basename "$f"): $lines lines, $scope"
done
for l in "$ROOT"/.claude/skills/*; do
  [ -L "$l" ] && [ -f "$l/SKILL.md" ] || err ".claude/skills/$(basename "$l") should be a symlink into .agents/skills/"
done
jq -e . "$ROOT/kit/settings.json" >/dev/null || err "kit/settings.json isn't valid JSON"
bash -n "$ROOT/install.sh" || err "install.sh has syntax errors"
bash -n "$ROOT/scripts/upstream.sh" || err "upstream.sh has syntax errors"

# upstream.json: valid, every mapped file exists, every adapted skill is mapped
U="$ROOT/upstream.json"
if jq -e '.xcode and .agents and .repos and .docs' "$U" >/dev/null 2>&1; then
  for t in $(jq -r '.repos[].map[].to[], .docs[].used_by[]' "$U" | sort -u); do
    [ -e "$ROOT/$t" ] || err "upstream.json maps to a missing file: $t"
  done
  for f in "$ROOT"/kit/skills/*/SKILL.md; do
    dir="$(basename "$(dirname "$f")")"
    if frontmatter "$f" | grep -q '^  source:' && ! jq -r '.repos[].map[].to[]' "$U" | grep -q "^kit/skills/$dir/"; then
      err "kit/skills/$dir has metadata.source but no upstream.json entry"
    fi
  done
  note "upstream.json: $(jq '.repos | length' "$U") repos, $(jq '.docs | length' "$U") HIG pages, Xcode $(jq -r .xcode.build "$U")"
else
  err "upstream.json is missing or invalid"
fi

echo "== smoke test"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
R="$T/App"
mkdir -p "$R/App.xcodeproj" "$R/App" "$R/.claude/skills/mine" "$R/.agents/skills/forge"
printf 'SDKROOT = iphoneos;\nTARGETED_DEVICE_FAMILY = "1,2";\n' >"$R/App.xcodeproj/project.pbxproj"
printf 'import SwiftUI\n' >"$R/App/App.swift"
printf -- '---\nname: mine\ndescription: user skill\n---\n' >"$R/.claude/skills/mine/SKILL.md"
printf -- '---\nname: forge\ndescription: the team already has a forge skill\n---\n' >"$R/.agents/skills/forge/SKILL.md"
jq -n '{permissions: {allow: ["Bash(git status)", "Bash(swift build *)"]}}' >"$R/.claude/settings.json"
git -C "$R" init -q
git -C "$R" add -A
git -C "$R" -c user.name=check -c user.email=check@example.com commit -qm init
snapshot() {
  (cd "$R" && find . -path ./.git -prune -o \( -type f -o -type l \) -print | sort | while IFS= read -r f; do
    if [ -L "$f" ]; then echo "link $f -> $(readlink "$f")"; else shasum "$f"; fi
  done)
}
BEFORE="$(snapshot)"
HAS_XCODE=0
if xcrun agent plugin path --plugin-format claude >/dev/null 2>&1; then HAS_XCODE=1; fi

run() { "$ROOT/install.sh" "$@" >"$T/out" 2>&1 || { err "install.sh $* failed:"; cat "$T/out"; }; }
expect() { [ -e "$R/$1" ] || err "missing after install: $1"; }
expect_not() { [ ! -e "$R/$1" ] || err "should not exist: $1"; }
expect_link() { [ -L "$R/$1" ] && [ -e "$R/$1" ] || err "not a working symlink: $1"; }

# team mode
run "$R"
for s in xcode-build setup-repo spec implement design-to-screen diagnose handoff retro audit cleanup stop-slop explain; do
  expect ".agents/skills/$s/SKILL.md"
  expect_link ".claude/skills/$s"
done
expect .agents/rules/swift.md
expect_link .claude/rules/swift.md
expect .agents/apple-kit.json
grep -q 'team already has' "$R/.agents/skills/forge/SKILL.md" || err "user's own .agents/skills/forge was overwritten"
expect_not .claude/skills/forge
grep -q 'skipped.*forge' "$T/out" || err "skipped forge not reported"
expect .claude/skills/mine/SKILL.md
if [ "$HAS_XCODE" = 1 ]; then
  for p in modernize-tests swiftui-specialist app-resizability; do expect ".agents/skills/$p"; expect_link ".claude/skills/$p"; done
  expect_not .agents/skills/macos-touch-gestures
fi
jq -e '.permissions.allow | index("Bash(git status)") and index("Bash(xcodebuild *)")' "$R/.claude/settings.json" >/dev/null ||
  err "settings.json merge lost or missed rules"
jq -e '.owned.allow | index("Bash(swift build *)") == null' "$R/.agents/apple-kit.json" >/dev/null ||
  err "user's pre-existing rule recorded as kit-owned"
[ "$(jq -r .outputStyle "$R/.claude/settings.local.json")" = Concise ] || err "outputStyle not set"
grep -q '^/.claude/settings.local.json$' "$R/.git/info/exclude" || err "settings.local.json not excluded"
[ "$(jq -r .kitPath "$R/.agents/apple-kit.local.json")" = "$ROOT" ] || err "kit path not recorded"
grep -q '^/.agents/apple-kit.local.json$' "$R/.git/info/exclude" || err "apple-kit.local.json not excluded"
jq -e '.groups | index("default") and index("ipad")' "$R/.agents/apple-kit.json" >/dev/null || err "manifest groups missing"

total=0
for f in "$R"/.agents/skills/*/SKILL.md; do
  if model_invocable "$f"; then total=$((total + $(desc_len "$f"))); fi
done
note "iPad SwiftUI app: $(ls "$R/.agents/skills" | wc -l | tr -d ' ') skills, ~$total description chars in context"

AFTER="$(snapshot)"
run "$R"
[ "$(snapshot)" = "$AFTER" ] || err "re-running install changed files"

# sticky --with / --without
if [ "$HAS_XCODE" = 1 ]; then
  # the way /setup-repo applies groups: recorded installer path, run from the app repo
  (cd "$R" && "$(jq -r .install .agents/apple-kit.local.json)" . --with a11y >"$T/out" 2>&1) || err "recorded installer path failed"
  expect .agents/skills/accessibility-voiceover-specialist
  run "$R"
  expect .agents/skills/accessibility-voiceover-specialist
  run "$R" --without a11y,swiftui
  expect_not .agents/skills/accessibility-voiceover-specialist
  expect_not .claude/skills/swiftui-specialist
fi
run "$R" --with xcode-mcp
jq -e '.mcpServers.xcode' "$R/.mcp.json" >/dev/null 2>&1 || err "xcode-mcp didn't add .mcp.json"

run --uninstall "$R"
[ "$(snapshot)" = "$BEFORE" ] || { err "uninstall didn't restore the repo"; diff <(echo "$BEFORE") <(snapshot) || true; }
grep -q apple-kit "$R/.git/info/exclude" && err "exclude block left behind"

# private mode, including files /setup-repo would write
run "$R" --private
mkdir -p "$R/docs/agents"
echo "# App" >"$R/AGENTS.md"
echo "@AGENTS.md" >"$R/CLAUDE.md"
echo "x" >"$R/docs/agents/ui.md"
mkdir -p "$R/docs/audits" && echo "x" >"$R/docs/audits/2026-01-01-all.md"
[ -z "$(git -C "$R" status --porcelain)" ] || { err "private mode shows in git status:"; git -C "$R" status --porcelain; }
rm -rf "$R/docs" "$R/AGENTS.md" "$R/CLAUDE.md"
run --uninstall "$R"
[ "$(snapshot)" = "$BEFORE" ] || err "private uninstall didn't restore the repo"

# v1 install (manifest in .claude/) migrates
run "$R"
mv "$R/.agents/apple-kit.json" "$R/.claude/apple-kit.json"
run "$R"
expect .agents/apple-kit.json
expect_not .claude/apple-kit.json
run --uninstall "$R"
[ "$(snapshot)" = "$BEFORE" ] || err "uninstall after migration didn't restore the repo"

# cleanup inventory: flags clashes and broken servers, never prints secrets
I="$T/Inv"
mkdir -p "$I/.agents/skills/spec" "$I/.claude"
printf -- '---\nname: spec\ndescription: a different spec skill\n---\n' >"$I/.agents/skills/spec/SKILL.md"
jq -n '{mcpServers: {db: {command: "postgres-mcp --password pw_SECRET_1", env: {TOKEN: "tok_SECRET_2"}},
  web: {type: "http", url: "https://api.example.com/mcp?key=SECRET_3"}}}' >"$I/.mcp.json"
jq -n '{hooks: {PreToolUse: [{matcher: "Bash", hooks: [{type: "command", command: "/opt/x/xcodebuild-guard.sh --token SECRET_4"}]}]}}' \
  >"$I/.claude/settings.json"
git -C "$I" init -q
"$ROOT/install.sh" "$I" >"$T/out" 2>&1 || err "install into inventory repo failed"
grep -q 'Run /cleanup' "$T/out" || err "skip message doesn't point to /cleanup"
INV="$(bash "$I/.agents/skills/cleanup/scripts/inventory.sh" "$I" 2>&1)"
if echo "$INV" | grep -q SECRET; then err "inventory printed a secret"; fi
echo "$INV" | grep -qE '[[:space:]]spec[[:space:]].*SAME NAME AS KIT SKILL' || err "inventory missed the spec name clash"
echo "$INV" | grep -q 'blocked by an existing skill of the same name: spec' || err "skipped kit skill not reported"
echo "$INV" | grep -qE 'db .*postgres-mcp +MISSING' || err "missing MCP command not flagged"
echo "$INV" | grep -q 'https://api.example.com$' || err "http MCP server should show its host only"
echo "$INV" | grep -qE 'PreToolUse\[Bash\] +xcodebuild-guard.sh' || err "project hook not listed"
grep -q '^/.agents/backup/$' "$I/.git/info/exclude" || err ".agents/backup not excluded"

# implement gate, duplicate tests, codex-hooks, notify
GR="$T/Gate"
mkdir -p "$GR/App" "$GR/AppTests"
printf 'struct A {}\n' >"$GR/App/A.swift"
git -C "$GR" init -q
git -C "$GR" add -A
git -C "$GR" -c user.name=check -c user.email=check@example.com commit -qm init
"$ROOT/install.sh" "$GR" --with codex-hooks --notify >"$T/out" 2>&1 || { err "install with codex-hooks failed"; cat "$T/out"; }
GATE="$GR/.agents/skills/implement/scripts/gate.sh"
jq -e '.hooks.Stop[0].hooks[0].command | (contains("implement/scripts/gate.sh") and endswith("--hook"))' "$GR/.codex/hooks.json" >/dev/null 2>&1 || err "codex-hooks entry missing"
[ -f "$GR/.git/apple-kit-notify" ] || err "--notify not recorded"
(cd "$GR" && bash "$GATE" </dev/null >/dev/null) || err "gate reported issues on an unchanged repo"
printf 'struct A { func f() { print("[DEBUG-x1]") } }\n' >"$GR/App/A.swift"
printf 'import Testing\nstruct T {\n  @Test func a() { #expect(f(1) == 2 && true) }\n  @Test func b() { #expect(f(5) == 6 && true) }\n}\n' >"$GR/AppTests/T.swift"
if out="$(cd "$GR" && bash "$GATE" </dev/null)"; then err "gate passed despite issues"; fi
echo "$out" | grep -q 'App/A.swift:1: leftover \[DEBUG-\]' || err "gate missed DEBUG logging"
echo "$out" | grep -q 'a, b: tests differ only in values' || err "gate missed duplicate tests"
hook="$(cd "$GR" && echo '{"session_id":"c","stop_hook_active":false}' | bash "$GATE" --hook)"
[ "$(jq -r .decision <<<"$hook")" = block ] || err "gate hook didn't block"
rm "$GR/AppTests/T.swift"
printf 'struct A { let x = 1 }\n' >"$GR/App/A.swift"
[ -z "$(cd "$GR" && echo '{"session_id":"c","stop_hook_active":true}' | bash "$GATE" --hook)" ] || err "gate not silent after the fix"
"$ROOT/install.sh" "$GR" >/dev/null 2>&1
[ "$(jq '.hooks.Stop | length' "$GR/.codex/hooks.json")" = 1 ] || err "re-install duplicated the codex hook"
"$ROOT/install.sh" "$GR" --without codex-hooks >/dev/null 2>&1
[ ! -f "$GR/.codex/hooks.json" ] || err "--without codex-hooks left .codex/hooks.json"
"$ROOT/install.sh" --uninstall "$GR" >/dev/null 2>&1
[ ! -f "$GR/.git/apple-kit-notify" ] && [ ! -f "$GR/.git/apple-kit-gate" ] || err "uninstall left gate or notify state"
python3 -I -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$ROOT/kit/skills/implement/scripts/dup_tests.py" 2>/dev/null || err "dup_tests.py doesn't compile"
bash -n "$ROOT/kit/skills/implement/scripts/gate.sh" || err "gate.sh has syntax errors"

if [ "$FAIL" = 0 ]; then echo "OK"; else exit 1; fi
