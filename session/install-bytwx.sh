#!/usr/bin/env bash
# BytwX installer (M6.3) — installs from Debian packages or a build tree.
# Guided but transparent: prints every action. Root only for package installs.
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Running as root: installing packages."
  if command -v apt >/dev/null; then
    apt install -y ./bytwx-*.deb
  elif command -v dnf >/dev/null; then
    dnf install -y ./bytwx-*.rpm
  else
    echo "Unsupported package manager — install packages manually." >&2
    exit 1
  fi
  # Session + units + labwc config (compositor decision: labwc first)
  install -Dm644 labwc/bytwx-session.desktop /usr/share/wayland-sessions/bytwx.desktop
  install -Dm755 labwc/bytwx-session /usr/bin/bytwx-session
  install -Dm644 labwc/bytwx-rc.xml /etc/xdg/labwc/bytwx-rc.xml
  install -d /usr/lib/systemd/user
  cp systemd/user/*.service /usr/lib/systemd/user/
  systemctl --global enable bytwx-settingsd.service 2>/dev/null || true
  echo "BytwX installed. Log out and pick 'BytwX' in the session chooser."
else
  echo "Run as root to install (or use --user mode: local build tree install)."
  echo "--user mode: copies binaries to ~/.local/bin and units to ~/.config/systemd/user"
  case "${1:-}" in
    --user)
      mkdir -p ~/.local/bin ~/.config/systemd/user
      cp build-tree/* ~/.local/bin/ 2>/dev/null || true
      cp systemd/user/*.service ~/.config/systemd/user/
      systemctl --user daemon-reload
      echo "Installed for current user. Enable with: systemctl --user enable --now bytwx-settingsd"
      ;;
    *) exit 1 ;;
  esac
fi
