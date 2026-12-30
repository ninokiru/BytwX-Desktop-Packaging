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
  # Shell autostart: labwc launches the shell after the compositor is ready
  # (previously not installed — the shell never started from a deb install).
  install -Dm644 labwc/autostart /etc/xdg/labwc/autostart
  install -d /usr/lib/systemd/user
  # Units come from the assembled bundle (systemd/user/) or the release
  # checkout layout (src/core/systemd/user/). A bare glob under set -e
  # died with an unexplained error — report the real cause instead.
  UNIT_SRC=systemd/user
  [ -d "$UNIT_SRC" ] || UNIT_SRC=src/core/systemd/user
  if [ -d "$UNIT_SRC" ]; then
    cp "$UNIT_SRC"/*.service /usr/lib/systemd/user/
    cp "$UNIT_SRC"/bytwx-session.target /usr/lib/systemd/user/
  else
    echo "WARN: no systemd/user units found (assemble from BytwX-Platform-Core) — daemons will not be installed" >&2
  fi
  # Enable the daemon bundle (target: core Requires=, optional Wants=) —
  # not just settingsd (audit finding: single-unit enable left 8 daemons
  # unstarted). The target makes core-daemon failure visible at start.
  systemctl --global enable bytwx-session.target \
    || echo "WARN: could not enable bytwx-session.target (systemd missing?)" >&2
  echo "BytwX installed. Log out and pick 'BytwX' in the session chooser."
else
  echo "Run as root to install (or use --user mode: local build tree install)."
  echo "--user mode: copies binaries to ~/.local/bin and units to ~/.config/systemd/user"
  case "${1:-}" in
    --user)
      mkdir -p ~/.local/bin ~/.config/systemd/user
      cp build-tree/* ~/.local/bin/ 2>/dev/null || true
      UNIT_SRC=systemd/user
      [ -d "$UNIT_SRC" ] || UNIT_SRC=src/core/systemd/user
      if [ -d "$UNIT_SRC" ]; then
        cp "$UNIT_SRC"/*.service ~/.config/systemd/user/
        cp "$UNIT_SRC"/bytwx-session.target ~/.config/systemd/user/
      else
        echo "WARN: no systemd/user units found (assemble from BytwX-Platform-Core)" >&2
      fi
      systemctl --user daemon-reload
      echo "Installed for current user. Enable with: systemctl --user enable --now bytwx-settingsd"
      ;;
    *) exit 1 ;;
  esac
fi
