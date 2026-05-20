#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — install.sh
# Installs ASL Guard into ~/.config/asl-guard (XDG compliant)
# No dot-folders in $HOME — zero clutter
# Notifications via top bar (GNOME / KDE / XFCE)
# Logs via journald only (no files on disk)
# ============================================================
set -uo pipefail

# ── Paths (XDG standard) ──────────────────────────────────────────────────────
INSTALL_DIR="$HOME/.config/asl-guard"
CORE_DIR="$INSTALL_DIR/core"
CONFIG_DIR="$INSTALL_DIR"
SERVICE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Create directories ────────────────────────────────────────────────────────
mkdir -p "$CORE_DIR" "$SERVICE_DIR"

echo "▶ Installing ASL Guard V3..."

# ── Copy core scripts ─────────────────────────────────────────────────────────
cp "$SCRIPT_DIR/.core/common.sh"       "$CORE_DIR/common.sh"
cp "$SCRIPT_DIR/.core/organizer.sh"    "$CORE_DIR/organizer.sh"
cp "$SCRIPT_DIR/.core/security_scan.sh" "$CORE_DIR/security_scan.sh"
cp "$SCRIPT_DIR/.core/system_audit.sh" "$CORE_DIR/system_audit.sh"
cp "$SCRIPT_DIR/.core/launcher.sh"     "$CORE_DIR/launcher.sh"

chmod +x "$CORE_DIR"/*.sh

# ── Copy config (only if not already present — preserve user edits) ───────────
if [[ ! -f "$CONFIG_DIR/config.conf" ]]; then
  cp "$SCRIPT_DIR/config/config.conf" "$CONFIG_DIR/config.conf"
  echo "  ✔ Default config installed at $CONFIG_DIR/config.conf"
else
  echo "  ℹ Config already exists — skipping (edit manually if needed)"
fi

# ── Copy systemd units ────────────────────────────────────────────────────────
for unit in \
  asl-organizer.service asl-organizer.timer \
  asl-security.service  asl-security.timer  \
  asl-audit.service     asl-audit.timer;
do
  cp "$SCRIPT_DIR/systemd/$unit" "$SERVICE_DIR/$unit"
done

echo "  ✔ Systemd units installed"

# ── Detect notification backend ───────────────────────────────────────────────
echo "  ▶ Detecting notification backend..."

if command -v notify-send >/dev/null 2>&1; then
  echo "  ✔ notify-send found (GNOME / XFCE)"
elif command -v kdialog >/dev/null 2>&1; then
  echo "  ✔ kdialog found (KDE Plasma)"
else
  echo "  ⚠ No notification tool found."
  echo "    Install libnotify-bin (GNOME/XFCE) or kdialog (KDE) for top-bar alerts."
fi

# ── Enable systemd timers ─────────────────────────────────────────────────────
systemctl --user daemon-reload

systemctl --user enable --now asl-organizer.timer
systemctl --user enable --now asl-security.timer
systemctl --user enable --now asl-audit.timer

echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║      ASL Guard V3 — Installed ✔              ║"
echo "╠══════════════════════════════════════════════╣"
echo "║  Timers active:                              ║"
echo "║   • asl-organizer  → every 20 min           ║"
echo "║   • asl-security   → every 3 h              ║"
echo "║   • asl-audit      → every 24 h             ║"
echo "╠══════════════════════════════════════════════╣"
echo "║  Notifications: top bar (GNOME/KDE/XFCE)    ║"
echo "║  Logs: journalctl -t asl-guard               ║"
echo "║  Config: ~/.config/asl-guard/config.conf     ║"
echo "╚══════════════════════════════════════════════╝"
echo ""
echo "  Manual run: bash ~/.config/asl-guard/core/launcher.sh all"
echo "  Check logs: journalctl --user -t asl-guard -f"
