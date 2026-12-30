#!/usr/bin/env bash
# BytwX smoke test (Alpha criterion 6) — run INSIDE a logged-in BytwX session.
#
# SCOPE (caution #1): a PASS here only proves what this script checks. It is
# necessary but NOT sufficient for Alpha — full validation requires the manual
# groups in Phase-6/INTEGRATION-VALIDATION.md (window management with real
# windows, display/audio/hardware behavior, uninstall/restore).
#
# Every check prints PASS/FAIL/SKIP with the reason. Exit 0 only if nothing
# critical failed. Run: ./smoke-test.sh [--json]
set -u

PASS=0; FAIL=0; SKIP=0

check() { # name command
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "PASS  $name"; PASS=$((PASS+1)); return 0
  fi
  echo "FAIL  $name"; FAIL=$((FAIL+1)); return 1
}

check_output() { # name expected-substring command...
  local name="$1"; local want="$2"; shift 2
  local out
  out=$("$@" 2>/dev/null) || { echo "FAIL  $name (command error)"; FAIL=$((FAIL+1)); return 1; }
  case "$out" in
    *"$want"*) echo "PASS  $name"; PASS=$((PASS+1));;
    *) echo "FAIL  $name (got: $(echo "$out" | head -1))"; FAIL=$((FAIL+1));;
  esac
}

skip() { echo "SKIP  $1 ($2)"; SKIP=$((SKIP+1)); }

echo "== Session environment =="
# shellcheck disable=SC2016  # quotes are intentional: evaluated in the child shell
check "XDG_CURRENT_DESKTOP set" sh -c '[ -n "${XDG_CURRENT_DESKTOP:-}" ]'
# shellcheck disable=SC2016
check_output "compositor is labwc" "labwc" sh -c 'echo "${XDG_CURRENT_DESKTOP:-} ${DESKTOP_SESSION:-}"'
# shellcheck disable=SC2016
check "WAYLAND_DISPLAY set" sh -c '[ -n "${WAYLAND_DISPLAY:-}" ]'

echo "== Platform daemons on the session bus =="
for svc in Settings Events Power Display Network Bluetooth Storage Audio SysInfo; do
  if busctl --user list 2>/dev/null | grep -q "org.bytwx.$svc"; then
    echo "PASS  org.bytwx.$svc on bus"; PASS=$((PASS+1))
  else
    echo "FAIL  org.bytwx.$svc on bus"; FAIL=$((FAIL+1))
  fi
done

echo "== Daemon liveness (unit states) =="
for unit in settingsd eventsd powerd displayd networkd bluetoothd storaged audiod sysinfod; do
  state=$(systemctl --user is-active "bytwx-$unit.service" 2>/dev/null || echo unknown)
  case "$state" in
    active)   echo "PASS  bytwx-$unit.service active"; PASS=$((PASS+1));;
    inactive) skip "bytwx-$unit.service" "not enabled — run session entry or enable manually";;
    *)        echo "FAIL  bytwx-$unit.service: $state"; FAIL=$((FAIL+1));;
  esac
done

echo "== Shell =="
check "bytwx-shell process" sh -c 'pgrep -x bytwx-shell >/dev/null'
check_output "notification service owned" "org.freedesktop.Notifications" \
  busctl --user list
check_output "shell service owned" "org.bytwx.Shell" busctl --user list

echo "== Foreign-toplevel (window management) =="
# Capability can only be verified from inside the shell process; here we check
# the session is a labwc one (which implements the protocol since 0.7).
labwc_ver=$(labwc --version 2>/dev/null | head -1 || echo "")
case "$labwc_ver" in
  labwc*) echo "PASS  labwc present ($labwc_ver)"; PASS=$((PASS+1));;
  *)      echo "SKIP  labwc version unknown — foreign-toplevel checks need the live session"; SKIP=$((SKIP+1));;
esac

echo "== Security =="
check "polkit authority reachable" sh -c 'busctl --system list | grep -q org.freedesktop.PolicyKit1'
if [ -d /usr/share/polkit-1/actions ]; then
  echo "PASS  polkit actions directory exists"; PASS=$((PASS+1))
else
  echo "FAIL  polkit actions directory missing"; FAIL=$((FAIL+1))
fi

echo "== Packaging artifacts =="
check "session entry installed" test -f /usr/share/wayland-sessions/bytwx.desktop
check "labwc config installed" test -f /etc/xdg/labwc/bytwx-rc.xml
check "user units installed" sh -c 'ls /usr/lib/systemd/user/bytwx-*.service >/dev/null 2>&1'

echo
echo "== Summary: PASS=$PASS FAIL=$FAIL SKIP=$SKIP =="
if [ "${1:-}" = "--json" ]; then
  echo "{\"pass\":$PASS,\"fail\":$FAIL,\"skip\":$SKIP}"
fi
if [ "$FAIL" -gt 0 ]; then
  echo "SMOKE TEST: FAILED (see lines above)"
  exit 1
fi
echo "SMOKE TEST: PASSED"
exit 0
