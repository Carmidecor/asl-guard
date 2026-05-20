#!/usr/bin/env bash
# ============================================================
# ASL Guard V3 — system_audit.sh
# Finds duplicate files via SHA256 hash
# No files written to disk — output via journald + notify
# ============================================================
set -uo pipefail

source "$HOME/.config/asl-guard/core/common.sh"

log_message "Audit starting — hashing files in Documents and Downloads..."

# Hash all files, sort results, detect duplicates — entirely in memory/journal
dup_groups=0
dup_files=0

# Use process substitution to avoid subshell variable scoping issues
while IFS= read -r line; do
  echo "$line" | systemd-cat -t asl-guard-audit -p info
done < <(
  find "$HOME/Documents" "$HOME/Downloads" \
    -type f \
    2>/dev/null \
  | sort \
  | xargs -d '\n' sha256sum 2>/dev/null \
  | sort \
  | awk '
    {
      hash = $1
      file = $2
      files[hash] = files[hash] "\n  " file
      count[hash]++
    }
    END {
      for (h in count) {
        if (count[h] > 1) {
          dup_groups++
          print "Duplicate group (" count[h] " files):" files[h]
          print "────────────────────────────────"
        }
      }
      print "SUMMARY: duplicate_groups=" dup_groups
    }
  '
)

# Parse the summary line from journal output (we re-run the awk count only for notify)
dup_groups=$(
  find "$HOME/Documents" "$HOME/Downloads" \
    -type f 2>/dev/null \
  | sort \
  | xargs -d '\n' sha256sum 2>/dev/null \
  | sort \
  | awk '
    { count[$1]++ }
    END { g=0; for (h in count) if (count[h]>1) g++; print g }
  '
)

log_message "Audit done | duplicate_groups=$dup_groups"

notify_summary \
  "ASL Guard — Audit" \
  "🗂 Duplicate groups found: $dup_groups"
