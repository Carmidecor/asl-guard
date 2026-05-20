#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — security_scan.sh
# Scans for suspicious files and quarantines them
# No files written to disk — output via journald + notify
# ============================================================
set -uo pipefail

source "$HOME/.config/asl-guard/core/common.sh"

suspects=0
quarantined=0

# Build the find command excluding protected dirs
EXCLUDE_ARGS=()
for excluded in "${EXCLUDED_SCAN_DIRS[@]}"; do
  EXCLUDE_ARGS+=( -path "$excluded" -prune -o )
done

# Scan HOME/Desktop and all AUTO_MOVE_DIRS
SCAN_TARGETS=( "$HOME/Desktop" "${AUTO_MOVE_DIRS[@]}" "${CHECK_ONLY_DIRS[@]}" )

for scan_dir in "${SCAN_TARGETS[@]}"; do

  [[ -d "$scan_dir" ]] || continue

  while IFS= read -r -d '' file; do

    [[ -f "$file" ]] || continue

    if is_suspicious_extension "$file"; then
      (( suspects += 1 ))
      log_message "Suspicious file detected: $file"

      if [[ "${AUTO_QUARANTINE}" == "yes" ]]; then
        if quarantine_file "$file"; then
          (( quarantined += 1 ))
        fi
      fi
    fi

  done < <(find "$scan_dir" "${EXCLUDE_ARGS[@]}" -type f -print0 2>/dev/null)

done

# Optional ClamAV deep scan (if installed) — output goes to journal only
if command -v clamscan >/dev/null 2>&1; then
  log_message "ClamAV scan starting..."
  clamscan_out=$(timeout 1800 clamscan -r --infected \
    "$HOME/Desktop" "${AUTO_MOVE_DIRS[@]}" 2>/dev/null || true)

  if [[ -n "$clamscan_out" ]]; then
    echo "$clamscan_out" | systemd-cat -t asl-guard -p warning
    clamav_hits=$(echo "$clamscan_out" | grep -c "FOUND" || true)
    log_message "ClamAV found $clamav_hits infected file(s)"
  else
    log_message "ClamAV: no threats found"
  fi
fi

log_message "Security scan done | suspects=$suspects quarantined=$quarantined"

notify_summary \
  "ASL Guard — Security" \
  "🔍 Suspects: $suspects   🔒 Quarantined: $quarantined"
