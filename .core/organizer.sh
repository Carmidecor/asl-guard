#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — organizer.sh
# Moves files from AUTO_MOVE_DIRS to their correct destination
# No files written to disk — output via journald + notify
# ============================================================
set -uo pipefail

source "$HOME/.config/asl-guard/core/common.sh"

moved=0
ignored=0
errors=0

for dir in "${AUTO_MOVE_DIRS[@]}"; do

  [[ -d "$dir" ]] || continue

  while IFS= read -r -d '' file; do

    [[ -f "$file" ]] || continue

    # Skip files modified too recently
    if is_too_recent "$file"; then
      (( ignored += 1 ))
      continue
    fi

    # Skip files still being written (size not stable)
    if ! is_size_stable "$file"; then
      (( ignored += 1 ))
      continue
    fi

    # Skip archives / installers
    if has_never_move_extension "$file"; then
      (( ignored += 1 ))
      continue
    fi

    target=$(classify_target "$file")

    # No recognized MIME type → skip
    [[ -z "$target" ]] && (( ignored += 1 )) && continue

    # Target dir must exist
    [[ -d "$target" ]] || continue

    if mv -n "$file" "$target/" 2>/dev/null; then
      (( moved += 1 ))
      log_message "Moved: $(basename "$file") → $target"
    else
      (( errors += 1 ))
      log_message "WARN: could not move $file"
    fi

  done < <(find "$dir" -maxdepth 1 -type f -print0 2>/dev/null)

done

log_message "Organizer done | moved=$moved ignored=$ignored errors=$errors"

notify_summary \
  "ASL Guard — Organizer" \
  "✅ Moved: $moved   ⏭ Skipped: $ignored   ❌ Errors: $errors"
