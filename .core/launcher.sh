#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — launcher.sh
# Manual entry point: run any module on demand
# Usage: launcher.sh {organizer|security|audit|all}
# ============================================================

CORE="$HOME/.config/asl-guard/core"

case "${1:-}" in
  organizer)
    bash "$CORE/organizer.sh"
    ;;
  security)
    bash "$CORE/security_scan.sh"
    ;;
  audit)
    bash "$CORE/system_audit.sh"
    ;;
  all)
    bash "$CORE/organizer.sh"
    bash "$CORE/security_scan.sh"
    bash "$CORE/system_audit.sh"
    ;;
  *)
    echo "Usage: $0 {organizer|security|audit|all}"
    exit 1
    ;;
esac
