#!/usr/bin/env bash
# spectre-desktop -- scripts/manage-kwin.sh
# Composite KWin manager: a single entry point that wraps the three focused
# KWin managers (edges, effects, rules). Each sub-manager keeps its own
# status/apply/check and warns-and-skips when kwinrc is absent.
#
# Usage:
#   ./scripts/manage-kwin.sh status   - show status for edges, effects, rules
#   ./scripts/manage-kwin.sh apply    - apply all three baselines
#   ./scripts/manage-kwin.sh check    - check all three; exit non-zero on drift
#
# Environment:
#   DRY_RUN=1   print actions without changing anything (forwarded to sub-managers)
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DRY_RUN="${DRY_RUN:-0}"
export DRY_RUN

RED='\033[0;32m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_ok()   { echo -e "${GREEN}[OK]${NC}   $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_err()  { echo -e "${RED}[ERR]${NC}  $*" >&2; }

run_sub() {
    # Run a sub-manager with the given command, capturing its exit status.
    # Usage: run_sub <script> <command>
    local script="$1" cmd="$2"
    if [ ! -f "$ROOT/scripts/$script" ]; then
        log_warn "$script not found; skipping"
        return 0
    fi
    bash "$ROOT/scripts/$script" "$cmd"
}

status_kwin() {
    echo -e "${BLUE}=== KWin Edges ===${NC}"
    run_sub manage-kwin-edges.sh status
    echo
    echo -e "${BLUE}=== KWin Effects ===${NC}"
    run_sub manage-kwin-effects.sh status
    echo
    echo -e "${BLUE}=== KWin Rules ===${NC}"
    run_sub manage-kwin-rules.sh list
}

apply_kwin() {
    run_sub manage-kwin-edges.sh apply
    run_sub manage-kwin-effects.sh apply
    run_sub manage-kwin-rules.sh apply
    log_ok "KWin baseline applied (edges + effects + rules)"
}

check_kwin() {
    local rc=0
    run_sub manage-kwin-edges.sh check || rc=1
    run_sub manage-kwin-effects.sh check || rc=1
    run_sub manage-kwin-rules.sh check || rc=1
    if [ "$rc" -eq 0 ]; then
        log_ok "KWin baseline matches"
    else
        log_err "KWin baseline drift detected"
    fi
    return "$rc"
}

usage() {
    echo -e "${BLUE}spectre-desktop KWin Manager (composite)${NC}"
    echo "========================================"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  status  - Show status for edges, effects, and rules"
    echo "  apply   - Apply all three KWin baselines"
    echo "  check   - Exit non-zero on drift in any sub-manager"
    echo ""
    echo "Environment:"
    echo "  DRY_RUN=1   Print actions without changing anything"
    echo ""
    echo "Sub-managers:"
    echo "  scripts/manage-kwin-edges.sh"
    echo "  scripts/manage-kwin-effects.sh"
    echo "  scripts/manage-kwin-rules.sh"
}

case "${1:-status}" in
    status) status_kwin ;;
    apply)  apply_kwin ;;
    check)  check_kwin ;;
    help|-h|--help) usage ;;
    *)      usage ;;
esac