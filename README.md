# ASL Guard V3

Automated file organizer, security scanner and duplicate auditor for Linux — powered by **systemd user timers**.

No background daemons. No dot-folders cluttering `$HOME`. All output goes to the **desktop top bar** and **journald**.

---

## Features

| Module | What it does | Frequency |
|---|---|---|
| **Organizer** | Moves files from `~/Downloads` to the right folder by MIME type | Every 20 min |
| **Security** | Detects suspicious extensions, double-fake extensions, quarantines threats | Every 3 h |
| **Audit** | Finds duplicate files via SHA-256 hashing | Every 24 h |

---

## Requirements

- Linux with **systemd** (user session)
- Bash 4+
- One of:
  - `libnotify-bin` → GNOME / XFCE top-bar notifications
  - `kdialog` → KDE Plasma notifications
- Optional: `clamav` for deep antivirus scans

---

## Install

```bash
git clone https://github.com/youruser/asl-guard.git
cd asl-guard
bash install.sh
```

Config is written to `~/.config/asl-guard/config.conf` — edit it to customise directories, extensions, etc.

---

## Check logs

All output goes to **journald** — no files on disk:

```bash
# Live feed
journalctl --user -t asl-guard -f

# Last 50 entries
journalctl --user -t asl-guard -n 50

# Audit detail
journalctl --user -t asl-guard-audit -n 100
```

---

## Manual run

```bash
bash ~/.config/asl-guard/core/launcher.sh organizer
bash ~/.config/asl-guard/core/launcher.sh security
bash ~/.config/asl-guard/core/launcher.sh audit
bash ~/.config/asl-guard/core/launcher.sh all
```

---

## Timer status

```bash
systemctl --user list-timers asl-*
```

---

## Uninstall

```bash
bash uninstall.sh
```

Removes all timers, services and `~/.config/asl-guard`. Your home stays clean.

---

## Project structure

```
asl-guard/
├── install.sh            ← Main installer
├── uninstall.sh          ← Clean removal
├── .gitignore
├── README.md
├── config/
│   └── config.conf       ← Default configuration
├── .core/
│   ├── common.sh         ← Shared library (logging, notify, helpers)
│   ├── organizer.sh      ← File organizer
│   ├── security_scan.sh  ← Security scanner + ClamAV
│   ├── system_audit.sh   ← Duplicate finder
│   └── launcher.sh       ← Manual CLI entry point
└── systemd/
    ├── asl-organizer.service / .timer
    ├── asl-security.service  / .timer
    └── asl-audit.service     / .timer
```

---

## Notifications

Notifications appear on the **desktop top bar** automatically:

- **GNOME** → via `notify-send` (libnotify)
- **KDE Plasma** → via `kdialog --passivepopup`
- **XFCE** → via `notify-send` (libnotify)

To disable: set `ENABLE_NOTIFICATIONS="no"` in `config.conf`.

---

## Security notes

- Runs entirely as **user** (no sudo, no root)
- Files are moved with `mv -n` (never overwritten)
- Quarantine goes to `$XDG_RUNTIME_DIR/asl-guard/quarantine` (cleared on logout)
- Auto-delete of empty suspicious files is **disabled** by default
