#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — common.sh  (shared library)
# No files written to $HOME — all output via journald + notify
# ============================================================
set -uo pipefail

CONFIG_FILE="$HOME/.config/asl-guard/config.conf"

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "ERROR: config not found at $CONFIG_FILE" >&2
  exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

# ── Quarantine directory (runtime only, inside XDG_RUNTIME_DIR) ──────────────
QUAR_DIR="${XDG_RUNTIME_DIR:-/tmp}/asl-guard/quarantine"
mkdir -p "$QUAR_DIR"

# ── Logging: journald only (systemd-cat writes to journal, no files) ──────────
log_message() {
  local msg="$1"
  echo "[ASL Guard] $msg" | systemd-cat -t asl-guard -p info
}

# ── Desktop notification — supports GNOME, KDE, XFCE ─────────────────────────
notify_summary() {
  local title="$1"
  local body="$2"

  [[ "${ENABLE_NOTIFICATIONS}" == "yes" ]] || return 0

  # Make sure DISPLAY and D-Bus are available (needed when launched by systemd)
  export DISPLAY="${DISPLAY:-:0}"
  export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"

  if command -v notify-send >/dev/null 2>&1; then
    # GNOME / XFCE / most DE — libnotify
    notify-send \
      --app-name="ASL Guard" \
      --urgency=normal \
      -t "$NOTIFY_TIMEOUT_MS" \
      "$title" "$body" 2>/dev/null || true

  elif command -v kdialog >/dev/null 2>&1; then
    # KDE Plasma fallback
    kdialog --title "$title" --passivepopup "$body" \
      "$(( NOTIFY_TIMEOUT_MS / 1000 ))" 2>/dev/null || true
  fi
}

# ── Extension checks ──────────────────────────────────────────────────────────
is_suspicious_extension() {
  local file="$1"
  local lower

  lower="$(basename "$file" | tr '[:upper:]' '[:lower:]')"

  for ext in "${SUSPICIOUS_EXTENSIONS[@]}"; do
    [[ "$lower" == *."$ext" ]] && return 0
  done

  for ext in "${DOUBLE_FAKE_EXTENSIONS[@]}"; do
    [[ "$lower" == *."$ext" ]] && return 0
  done

  return 1
}

has_never_move_extension() {
  local file="$1"
  local lower

  lower="$(basename "$file" | tr '[:upper:]' '[:lower:]')"

  for ext in "${NEVER_MOVE_EXTENSIONS[@]}"; do
    [[ "$lower" == *."$ext" ]] && return 0
  done

  return 1
}

# ── File stability ────────────────────────────────────────────────────────────
is_too_recent() {
  local file="$1"
  local modified current age

  modified=$(stat -c %Y "$file" 2>/dev/null || echo 0)
  current=$(date +%s)
  age=$(( current - modified ))

  [[ "$age" -lt $(( MIN_FILE_AGE_MINUTES * 60 )) ]]
}

is_size_stable() {
  local file="$1"
  local size1 size2

  size1=$(stat -c %s "$file" 2>/dev/null || echo -1)
  sleep "$SIZE_CHECK_DELAY_SECONDS"
  size2=$(stat -c %s "$file" 2>/dev/null || echo -1)

  [[ "$size1" -eq "$size2" ]] && [[ "$size1" -ge 0 ]]
}

# ── MIME-based destination ────────────────────────────────────────────────────
classify_target() {
  local file="$1"
  local mime

  mime=$(file --mime-type -b "$file" 2>/dev/null)

  case "$mime" in
    image/*)
      echo "$PICS_DIR"
      ;;
    video/*)
      echo "$VIDS_DIR"
      ;;
    audio/*)
      echo "$MUSIC_DIR"
      ;;
    text/* | application/pdf | application/msword | \
    application/vnd.openxmlformats-officedocument.*)
      echo "$DOCS_DIR"
      ;;
    *)
      echo ""
      ;;
  esac
}

# ── Quarantine (moves to XDG_RUNTIME_DIR — cleared on logout) ─────────────────
quarantine_file() {
  local file="$1"
  local dest

  [[ -f "$file" ]] || return 1

  dest="$QUAR_DIR/$(basename "$file").$(date +%s)"

  if mv -n "$file" "$dest" 2>/dev/null; then
    log_message "Quarantined: $file → $dest"
    return 0
  fi

  return 1
}
