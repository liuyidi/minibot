#!/usr/bin/env bash
# Route emulator auth + gateway through host (adb reverse) when QEMU NAT is broken.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ANDROID_HOME="${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}"
export PATH="$ANDROID_HOME/platform-tools:$PATH"

AUTH_PORT=18767
GW_PORT=18768
PKG=me.liuyidi.minibot

if ! adb devices | grep -qE 'emulator-[0-9]+\s+device'; then
  echo "No online emulator. Start AVD first." >&2
  exit 1
fi

# Clear ambient broken proxy for the host-side forwarder.
unset ALL_PROXY all_proxy HTTP_PROXY HTTPS_PROXY http_proxy https_proxy GRADLE_OPTS || true

pkill -f "emu-net-proxy.py" 2>/dev/null || true
sleep 0.3

# nohup so the forwarder survives the launching shell exiting.
nohup python3 "$ROOT/scripts/emu-net-proxy.py" \
  --auth-port "$AUTH_PORT" \
  --gateway-port "$GW_PORT" \
  >>/tmp/minibot-emu-proxy.log 2>&1 &
PROXY_PID=$!
disown "$PROXY_PID" 2>/dev/null || true
sleep 0.6
if ! kill -0 "$PROXY_PID" 2>/dev/null; then
  echo "proxy failed to start:" >&2
  tail -40 /tmp/minibot-emu-proxy.log >&2 || true
  exit 1
fi
echo "$PROXY_PID" >/tmp/minibot-emu-proxy.pid

adb reverse --remove-all >/dev/null 2>&1 || true
adb reverse "tcp:$AUTH_PORT" "tcp:$AUTH_PORT" >/dev/null
adb reverse "tcp:$GW_PORT" "tcp:$GW_PORT" >/dev/null

# Patch base URLs without wiping other prefs / encrypted tokens.
adb shell "run-as $PKG mkdir -p shared_prefs"
adb shell "run-as $PKG cat shared_prefs/minibot_prefs.xml" >/tmp/minibot-prefs-before.xml 2>/dev/null || true
AUTH_URL="http://127.0.0.1:${AUTH_PORT}" GW_URL="http://127.0.0.1:${GW_PORT}" python3 - <<'PY'
from pathlib import Path
import os, re
path = Path("/tmp/minibot-prefs-before.xml")
auth = os.environ["AUTH_URL"]
gw = os.environ["GW_URL"]
if path.exists() and path.stat().st_size > 0:
    text = path.read_text()
    def upsert(xml, key, value):
        pat = rf'(<string name="{re.escape(key)}">)[^<]*(</string>)'
        if re.search(pat, xml):
            return re.sub(pat, rf"\1{value}\2", xml)
        return xml.replace("</map>", f'    <string name="{key}">{value}</string>\n</map>')
    text = upsert(text, "minibot.baseUrl", gw)
    text = upsert(text, "minibot.authBaseUrl", auth)
else:
    text = (
        "<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n"
        "<map>\n"
        f'    <string name="minibot.baseUrl">{gw}</string>\n'
        f'    <string name="minibot.authBaseUrl">{auth}</string>\n'
        '    <string name="minibot.language">zh</string>\n'
        '    <string name="minibot.appearance">system</string>\n'
        '    <string name="minibot.themePack">brand</string>\n'
        "</map>\n"
    )
Path("/tmp/minibot-prefs-patched.xml").write_text(text)
print(text)
PY
cat /tmp/minibot-prefs-patched.xml | adb shell "run-as $PKG sh -c 'cat > shared_prefs/minibot_prefs.xml'"

adb shell am force-stop "$PKG"
adb shell am start -n "$PKG/.app.MainActivity" >/dev/null

echo "OK"
echo "  proxy pid: $PROXY_PID  (log: /tmp/minibot-emu-proxy.log)"
echo "  auth:      http://127.0.0.1:$AUTH_PORT  -> https://auth.liuyidi.me"
echo "  gateway:   http://127.0.0.1:$GW_PORT  -> https://bot.liuyidi.me"
echo "  tip: host VPN/TUN (v2rayN) breaks emulator NAT; this bypass uses adb reverse."
echo "  re-run this script after emulator reboot (reverse ports reset)."
