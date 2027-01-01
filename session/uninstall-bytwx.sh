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
# ALL users with a user manager — not just the invoking session (caution #2:
# user services must be cleaned everywhere).
for mgr in /run/user/*/systemd/private; do
  [ -S "$mgr" ] || continue
  uid=${mgr#/run/user/}
  uid=${uid%%/*}
  echo "stopping bytwx units for uid $uid"
  # Root reaches another user's manager through its runtime socket.
  # (--machine is a machinectl option, not systemctl — the placeholder was a no-op.)
  XDG_RUNTIME_DIR="/run/user/$uid" systemctl --user stop 'bytwx-*.service' 2>/dev/null || true
  XDG_RUNTIME_DIR="/run/user/$uid" systemctl --user disable 'bytwx-*.service' 2>/dev/null || true
done
systemctl --global disable 'bytwx-*.service' 2>/dev/null || true
# The session target is globally enabled by install-bytwx.sh — disable it too,
# otherwise the target survives uninstall and re-launches nothing but still
# lingers in the global want chain (P1 review: leftover autostart/target).
systemctl --global disable 'bytwx-session.target' 2>/dev/null || true
# If a user session is running this, it will end the compositor; that is
# expected. Run from another session/TTY.

echo "== Removing session + compositor config =="
rm -f /usr/share/wayland-sessions/bytwx.desktop
rm -f /usr/bin/bytwx-session
# labwc autostart + rc were both installed by install-bytwx.sh (P1 review:
# uninstall must remove every file the installer created).
rm -f /etc/xdg/labwc/bytwx-rc.xml
rm -f /etc/xdg/labwc/autostart
rmdir /etc/xdg/labwc 2>/dev/null || true

echo "== Removing user units =="
rm -f /usr/lib/systemd/user/bytwx-*.service
rm -f /usr/lib/systemd/user/bytwx-session.target
# Skip user-level systemctl — we're root, user managers are separate.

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
echo "== Restore verification (caution #2) =="
fail=0

# Display manager still installed and enabled?
for dm in gdm sddm lightdm lxdm; do
  if systemctl list-unit-files | grep -q "^${dm}.service"; then
    state=$(systemctl is-enabled "$dm.service" 2>/dev/null || echo unknown)
    echo "  display-manager: $dm ($state)"
    [ "$state" = "enabled" ] || { echo "  WARNING: $dm not enabled — re-enable with: systemctl enable $dm"; fail=1; }
  fi
done

# Default session target intact?
remaining=0
for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
  [ -f "$f" ] || continue
  case "$f" in *bytwx*) ;; *) remaining=$((remaining + 1)) ;; esac
done
if [ "${remaining:-0}" -eq 0 ]; then
  echo "  WARNING: no other session entries remain — reinstall your DE or a DM session package."
  fail=1
else
  echo "  other sessions present: $remaining"
fi

# No bytwx user units left? (services AND the session target)
if ls /usr/lib/systemd/user/bytwx-*.service >/dev/null 2>&1; then
  echo "  WARNING: bytwx units still present in /usr/lib/systemd/user/"
  fail=1
fi
if [ -f /usr/lib/systemd/user/bytwx-session.target ]; then
  echo "  WARNING: bytwx-session.target still present in /usr/lib/systemd/user/"
  fail=1
fi
if [ -f /etc/xdg/labwc/autostart ]; then
  echo "  WARNING: labwc autostart still present in /etc/xdg/labwc/"
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo "UNINSTALL COMPLETE — WITH WARNINGS (fix lines above)"
  exit 1
fi
echo "UNINSTALL COMPLETE — session restore verified"
