#!/usr/bin/env bash
# Tests for scripts/manage-kwin.sh (composite KWin manager).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
fails=0
ok(){ printf 'ok   %s\n' "$1"; }
no(){ printf 'FAIL %s\n       %s\n' "$1" "${2:-}"; fails=$((fails + 1)); }

# Empty HOME: sub-managers warn-and-skip (no kwinrc), composite must still exit 0.
run(){ PATH="$PATH" HOME="$WORK" DRY_RUN="${DRY_RUN:-0}" bash "$ROOT/scripts/manage-kwin.sh" "$@"; }

echo "=== test-manage-kwin: default is status ==="
OUT="$(run 2>&1)"
case "$OUT" in *"KWin Edges"*) ok "no-args runs status" ;; *) no "no-args should run status: $OUT" ;; esac
case "$OUT" in *"KWin Effects"*) ok "status shows effects section" ;; *) no "status missing effects: $OUT" ;; esac

echo "=== test-manage-kwin: apply (empty HOME warns-and-skips) ==="
OUT="$(run apply 2>&1)"
case "$OUT" in *"KWin baseline applied"*) ok "apply reports completion" ;; *) no "apply missing completion: $OUT" ;; esac
if run apply >/dev/null 2>&1; then ok "apply exits 0 on empty HOME"; else no "apply failed on empty HOME"; fi

echo "=== test-manage-kwin: check (empty HOME) ==="
if run check >/dev/null 2>&1; then ok "check passes when sub-managers skip"; else no "check failed on empty HOME"; fi

echo "=== test-manage-kwin: dry run changes nothing ==="
mkdir -p "$WORK/.config"
: > "$WORK/.config/kwinrc"
BEFORE="$(cksum < "$WORK/.config/kwinrc" 2>/dev/null || echo 0)"
DRY_RUN=1 run apply >/dev/null 2>&1 || true
AFTER="$(cksum < "$WORK/.config/kwinrc" 2>/dev/null || echo 0)"
[ "$BEFORE" = "$AFTER" ] && ok "dry run left kwinrc untouched" || no "dry run mutated kwinrc"

echo "=== test-manage-kwin: help ==="
OUT="$(run help 2>&1)"
case "$OUT" in *"composite"*) ok "help runs" ;; *) no "help missing output: $OUT" ;; esac

echo "--- result ---"
if [ "$fails" -eq 0 ]; then echo "test-manage-kwin: ALL PASS"; exit 0; fi
echo "test-manage-kwin: $fails FAILURE(S)"; exit 1
