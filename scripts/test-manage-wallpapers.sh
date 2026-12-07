#!/usr/bin/env bash
# Tests for scripts/manage-wallpapers.sh (per-monitor wallpaper manager).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
fails=0
ok(){ printf 'ok   %s\n' "$1"; }
no(){ printf 'FAIL %s\n       %s\n' "$1" "${2:-}"; fails=$((fails + 1)); }

# Point HOME and config at temp workspace so nothing touches the real config.
export HOME="$WORK"
mkdir -p "$WORK/.config" "$WORK/wallpapers" "$WORK/assets/wallpapers"
CFG="$WORK/wallpapers-config"
echo 'WALLPAPER_1="foo.png"' > "$CFG"
# Script computes CONFIG from ROOT; override via a symlinked copy? Instead run
# with a patched ROOT env by copying script into temp tree.
mkdir -p "$WORK/repo/scripts" "$WORK/repo/assets/wallpapers"
cp "$ROOT/scripts/manage-wallpapers.sh" "$WORK/repo/scripts/"
sed -i "s|^CONFIG=\"\$ROOT/scripts/wallpapers-config\"|CONFIG=\"$CFG\"|" "$WORK/repo/scripts/manage-wallpapers.sh"
sed -i "s|^WALLPAPER_DIR=\"\$HOME/.local/share/wallpapers/kde-setup-02\"|WALLPAPER_DIR=\"$WORK/wallpapers\"|" "$WORK/repo/scripts/manage-wallpapers.sh"
sed -i "s|^VENDORED_DIR=\"\$ROOT/assets/wallpapers\"|VENDORED_DIR=\"$WORK/assets/wallpapers\"|" "$WORK/repo/scripts/manage-wallpapers.sh"
SCRIPT="$WORK/repo/scripts/manage-wallpapers.sh"
chmod +x "$SCRIPT"

run(){ bash "$SCRIPT" "$@"; }

echo "=== test-manage-wallpapers: list ==="
OUT="$(run list 2>&1)"
case "$OUT" in *"Screen 1: foo.png"*) ok "list shows assigned wallpaper" ;; *) no "list missing assignment: $OUT" ;; esac

echo "=== test-manage-wallpapers: set (new key) ==="
run set 2 bar.png >/dev/null 2>&1 || true
grep -q '^WALLPAPER_2="bar.png"$' "$CFG" && ok "set added new key" || no "set did not add key: $(cat "$CFG")"

echo "=== test-manage-wallpapers: set (update existing) ==="
run set 1 baz.png >/dev/null 2>&1 || true
grep -q '^WALLPAPER_1="baz.png"$' "$CFG" && ok "set updated existing key" || no "set did not update key: $(cat "$CFG")"

echo "=== test-manage-wallpapers: clear ==="
run clear 1 >/dev/null 2>&1 || true
grep -q '^WALLPAPER_1=$' "$CFG" && ok "clear empties key" || no "clear did not empty key: $(cat "$CFG")"

echo "=== test-manage-wallpapers: set missing args fails ==="
if run set 3 >/dev/null 2>&1; then no "set with missing args should fail"; else ok "set with missing args exits non-zero" ; fi

echo "=== test-manage-wallpapers: apply (no plasma tools) ==="
# vendored wallpaper present
echo x > "$WORK/assets/wallpapers/foo.png"
echo 'WALLPAPER_1="foo.png"' > "$CFG"
MINBIN="$WORK/minbin"; mkdir -p "$MINBIN"
for t in bash grep sed realpath mkdir cp basename echo printf; do command -v "$t" >/dev/null 2>&1 && ln -sf "$(command -v "$t")" "$MINBIN/$t"; done
OUT="$(PATH="$MINBIN" run apply 2>&1)"
case "$OUT" in *"Applied wallpapers to 0 screen(s)"*) ok "apply runs without plasma tools" ;; *) no "apply unexpected: $OUT" ;; esac

echo "=== test-manage-wallpapers: default is list ==="
OUT="$(run 2>&1)"
case "$OUT" in *"Per-monitor wallpaper assignments"*) ok "no-args runs list" ;; *) no "no-args unexpected: $OUT" ;; esac

echo "--- result ---"
if [ "$fails" -eq 0 ]; then echo "test-manage-wallpapers: ALL PASS"; exit 0; fi
echo "test-manage-wallpapers: $fails FAILURE(S)"; exit 1
TEST
chmod +x scripts/test-manage-wallpapers.sh
echo created