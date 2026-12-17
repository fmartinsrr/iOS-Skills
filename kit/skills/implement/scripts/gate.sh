#!/usr/bin/env bash
# Implement gate: fast checks on changed Swift files after /implement or /design-to-screen.
# Hook mode (`gate.sh --hook`, JSON on stdin; Claude and Codex Stop hooks): silent when clean; otherwise
# sends the agent back with a short list, at most 2 rounds per turn, then lets it finish.
# Manual mode (no flag; never reads stdin): prints the issues and exits 1 if there are any.
# Reads files only. Never edits code, never uses the network.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MAX_ROUNDS=2
HOOK=0 ACTIVE=false SESSION="-"
if [ "${1:-}" = --hook ]; then
  HOOK=1
  INPUT="$(cat)"
  ACTIVE="$(jq -r '.stop_hook_active // false' <<<"$INPUT")"
  SESSION="$(jq -r '.session_id // "-"' <<<"$INPUT")"
fi

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$ROOT" || exit 0
GITDIR="$(git rev-parse --absolute-git-dir)"
STATE="$GITDIR/apple-kit-gate"

FILES="$({ git diff --name-only HEAD -- '*.swift' 2>/dev/null; git ls-files --others --exclude-standard -- '*.swift'; } |
  sort -u | while IFS= read -r f; do if [ -f "$f" ]; then echo "$f"; fi; done)"
[ -n "$FILES" ] || exit 0
UNTRACKED="$(git ls-files --others --exclude-standard -- '*.swift')"
HASH="$({ git diff HEAD -- '*.swift' 2>/dev/null; printf '%s\n' "$UNTRACKED" | tr '\n' '\0' | xargs -0 cat 2>/dev/null; } | shasum | cut -c1-16)"

S_HASH="" S_RESULT="" S_ROUNDS=0 S_SESSION=""
if [ -f "$STATE" ]; then read -r S_HASH S_RESULT S_ROUNDS S_SESSION <"$STATE" || true; fi
# Nothing changed since the last pass, or since it last gave up: stay silent.
if [ "$HASH" = "$S_HASH" ] && { [ "$S_RESULT" = pass ] || [ "$S_RESULT" = gaveup ]; }; then exit 0; fi
ROUNDS=0
if [ "$HOOK" = 1 ] && [ "$ACTIVE" = true ] && [ "$SESSION" = "$S_SESSION" ]; then ROUNDS="${S_ROUNDS:-0}"; fi

ISSUES=""
add() { ISSUES="$ISSUES$1"$'\n'; }
each() { printf '%s\n' "$FILES" | tr '\n' '\0' | xargs -0 "$@" 2>/dev/null; }
each_all() { printf '%s\n' "$FILES" | tr '\n' '\0' | xargs -0 "$@" 2>&1; } # linters report on stderr

while IFS= read -r hit; do add "$hit: leftover [DEBUG-] logging"; done < <(each grep -Hn '\[DEBUG-' | cut -d: -f1,2 | head -3)
while IFS= read -r hit; do add "$hit: merge conflict marker"; done < <(each grep -HnE '^(<<<<<<<|>>>>>>>)( |$)' | cut -d: -f1,2 | head -3)

SECRET='(api[_-]?key|secret|token|password)[[:space:]]*[:=][[:space:]]*"[^"][^"][^"][^"][^"][^"][^"][^"]'
while IFS= read -r f; do add "$f: possible hard-coded secret in added code"; done < <(
  { git diff HEAD -U0 -- '*.swift' 2>/dev/null |
      awk -v re="$SECRET" '/^\+\+\+ b\// {f = substr($0, 7)} /^\+[^+]/ {if (tolower($0) ~ re) print f}'
    printf '%s\n' "$UNTRACKED" | tr '\n' '\0' | xargs -0 grep -liE "$SECRET" 2>/dev/null; } | sort -u | head -3)

if [ -f .swift-format ]; then
  out="$(each_all xcrun swift-format lint --strict | grep -E 'warning|error')" || true
  if [ -n "$out" ]; then add "swift-format: $(grep -c . <<<"$out") findings, first: $(head -1 <<<"$out" | cut -c1-150)"; fi
fi
if [ -f .swiftlint.yml ] && command -v swiftlint >/dev/null 2>&1; then
  out="$(each_all swiftlint lint --quiet)" || true
  if [ -n "$out" ]; then add "SwiftLint: $(grep -c . <<<"$out") findings, first: $(head -1 <<<"$out" | cut -c1-150)"; fi
fi

TESTS="$(printf '%s\n' "$FILES" | grep 'Test')" || true
if [ -n "$TESTS" ] && command -v python3 >/dev/null 2>&1; then
  while IFS= read -r g; do add "$g: tests differ only in values; merge into one @Test(arguments:)"; done < <(
    printf '%s\n' "$TESTS" | tr '\n' '\0' | xargs -0 python3 -I "$DIR/dup_tests.py" 2>/dev/null | head -3)
fi

# Optional compile check: {"build": "<command>"} in .agents/gate.json
if [ -f .agents/gate.json ]; then
  cmd="$(jq -r '.build // empty' .agents/gate.json 2>/dev/null)"
  if [ -n "$cmd" ]; then
    out="$(bash -c "$cmd" 2>&1)" || add "build failed: $(grep -m1 'error:' <<<"$out" | cut -c1-150)"
  fi
fi

notify() {
  if [ "$HOOK" = 1 ] && [ -f "$GITDIR/apple-kit-notify" ]; then
    osascript -e "display notification \"$1\" with title \"$(basename "$ROOT")\"" >/dev/null 2>&1 &
  fi
}

N="$(printf '%s' "$ISSUES" | grep -c .)"
if [ "$N" = 0 ]; then
  echo "$HASH pass 0 $SESSION" >"$STATE"
  notify "Done. Gate passed."
  exit 0
fi
MSG="Gate: $N issue(s) in changed files. Fix them, then finish:"$'\n'"$(printf '%s' "$ISSUES" | head -8)"
if [ "$HOOK" = 0 ]; then printf '%s\n' "$MSG"; exit 1; fi
if [ "$ROUNDS" -ge "$MAX_ROUNDS" ]; then
  echo "$HASH gaveup $ROUNDS $SESSION" >"$STATE"
  notify "Done with $N gate issue(s) left."
  jq -n --arg m "$MSG" '{systemMessage: ("Still open after 2 fix rounds. " + $m)}'
  exit 0
fi
echo "$HASH fail $((ROUNDS + 1)) $SESSION" >"$STATE"
jq -n --arg r "$MSG" '{decision: "block", reason: $r}'
