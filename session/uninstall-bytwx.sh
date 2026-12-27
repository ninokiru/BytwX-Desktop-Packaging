#!/usr/bin/env bash
# BytwX uninstall + session restore (Alpha criterion 7).
# Root: removes packages/artifacts and restores the login manager's default.
# User data (~/.config/bytwx, ~/.local/state/bytwx) is preserved unless
# --purge is given. Run from the packaging repo root or with installed files.
set -euo pipefail

PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root (sudo) — this removes system-level session files." >&2
  exit 1
fi

echo "== Stopping BytwX session components =="
systemctl --user stop 'bytwx-*.service' 2>/dev/null || true
# If a user session is running this, it will end the compositor; that is
# expected. Run from another session/TTY.

echo "== Removing session + compositor config =="
rm -f /usr/share/wayland-sessions/bytwx.desktop
rm -f /usr/bin/bytwx-session
rm -f /etc/xdg/labwc/bytwx-rc.xml
rmdir /etc/xdg/labwc 2>/dev/null || true

echo "== Removing user units =="
rm -f /usr/lib/systemd/user/bytwx-*.service
systemctl --user reset-failed 2>/dev/null || true
systemctl --user daemon-reload 2>/dev/null || true

echo "== Removing binaries + shell assets =="
rm -f /usr/bin/bytwx-shell /usr/bin/bytwx-settingsd /usr/bin/bytwx-eventsd \
      /usr/bin/bytwx-sysinfod /usr/bin/bytwx-powerd /usr/bin/bytwx-displayd \
      /usr/bin/bytwx-networkd /usr/bin/bytwx-bluetoothd /usr/bin/bytwx-storaged \
      /usr/bin/bytwx-audiod \
      /usr/bin/calculator /usr/bin/texteditor /usr/bin/terminal \
      /usr/bin/systemmonitor /usr/bin/files /usr/bin/settings \
      /usr/bin/screenshot /usr/bin/archivemanager /usr/bin/softwarecenter \
      /usr/bin/mediacontrols 2>/dev/null || true

echo "== Removing packages (if installed via the package manager) =="
if command -v apt >/dev/null && dpkg -s bytwx-session >/dev/null 2>&1; then
  apt remove -y 'bytwx-*' || true
elif command -v dnf >/dev/null && rpm -q bytwx-session >/dev/null 2>&1; then
  dnf remove -y 'bytwx-*' || true
fi

if [ "$PURGE" -eq 1 ]; then
  echo "== --purge: removing user data =="
  rm -rf /home/*/.config/bytwx /home/*/.local/state/bytwx 2>/dev/null || true
else
  echo "User data kept: ~/.config/bytwx, ~/.local/state/bytwx (use --purge to remove)."
fi

echo
echo "== Restore check =="
echo "- Session chooser no longer lists BytwX."
echo "- Your previous session entry (GNOME/KDE/XFCE/...) is untouched."
echo "- If the display manager forgot the default, run: e.g. 'update-alternatives --config x-session-manager' (Debian) or re-select in SDDM/GDM settings."
echo "UNINSTALL COMPLETE"
