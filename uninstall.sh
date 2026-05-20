#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — uninstall.sh
# Cleanly removes all timers, services and config
# ============================================================
set -uo pipefail

echo "▶ Uninstalling ASL Guard V3..."

# Stop and disable timers
for timer in asl-organizer asl-security asl-audit; do
  systemctl --user disable --now "$timer.timer" 2>/dev/null || true
  systemctl --user disable --now "$timer.service" 2>/dev/null || true
done

# Remove systemd units
SERVICE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
rm -f "$SERVICE_DIR"/asl-organizer.{service,timer}
rm -f "$SERVICE_DIR"/asl-security.{service,timer}
rm -f "$SERVICE_DIR"/asl-audit.{service,timer}

systemctl --user daemon-reload

# Remove install dir
rm -rf "$HOME/.config/asl-guard"

echo "  ✔ ASL Guard fully removed. Home directory is clean."
