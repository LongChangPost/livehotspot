# macOS Client LiveHotspot

Use this when a Mac laptop connects to an iPhone or Android phone hotspot and disconnects during idle work.

## Inspect

```bash
route -n get default 2>/dev/null | sed -n '/interface:/p;/gateway:/p'
ipconfig getifaddr en0 2>/dev/null || true
networksetup -getairportpower en0
networksetup -getairportnetwork en0 2>&1 || true
pmset -g assertions | sed -n '1,120p'
```

iPhone Personal Hotspot often routes through `172.20.10.1` and assigns `172.20.10.x`. Instant Hotspot may still say "not associated with an AirPort network"; trust route/IP evidence over SSID display.

## Minimal Heartbeat First

If the laptop already stays awake and the agent already performs real network work every few minutes, a full LaunchAgent may be unnecessary. For pure idle-timeout cases, the useful primitive is a small heartbeat to the current gateway or a tiny connectivity-check URL.

The bundled script defaults to:

- `LEO_HOTSPOT_INTERVAL=60` while on the configured hotspot.
- `LEO_HOTSPOT_IDLE_INTERVAL=30` while looking for/reconnecting to the configured hotspot.
- `LEO_HOTSPOT_RECONNECT_MIN_INTERVAL=60` to avoid reconnect spam.

Use `LEO_HOTSPOT_INTERVAL=10` only as aggressive mode after the 60-second default still drops.

## Install Pattern

Use an ASCII path for launchd targets. Non-ASCII workspace paths can be mangled by launchd on some systems.

```bash
INSTALL_DIR="$HOME/.local/share/livehotspot"
mkdir -p "$INSTALL_DIR" "$HOME/Library/LaunchAgents"
cp /path/to/macos-livehotspot.sh "$INSTALL_DIR/macos-livehotspot.sh"
chmod +x "$INSTALL_DIR/macos-livehotspot.sh"
```

Create `~/Library/LaunchAgents/com.user.livehotspot.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.user.livehotspot</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/zsh</string>
    <string>/Users/USER/.local/share/livehotspot/macos-livehotspot.sh</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>/Users/USER/Library/Logs/livehotspot.launchd.out.log</string>
  <key>StandardErrorPath</key>
  <string>/Users/USER/Library/Logs/livehotspot.launchd.err.log</string>
</dict>
</plist>
```

Replace `USER` with the real short username and validate:

```bash
plutil -lint "$HOME/Library/LaunchAgents/com.user.livehotspot.plist"
launchctl bootout "gui/$(id -u)/com.user.livehotspot" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.user.livehotspot.plist"
launchctl enable "gui/$(id -u)/com.user.livehotspot"
launchctl kickstart -k "gui/$(id -u)/com.user.livehotspot"
```

For Android/custom hotspots, set environment variables in the plist:

```xml
<key>EnvironmentVariables</key>
<dict>
  <key>LEO_HOTSPOT_GATEWAYS</key>
  <string>192.168.43.1|192.168.42.129</string>
  <key>LEO_HOTSPOT_ADDRESS_PREFIXES</key>
  <string>192.168.43.|192.168.42.</string>
  <key>LEO_HOTSPOT_SSIDS</key>
  <string>Pixel Hotspot|Galaxy A55</string>
</dict>
```

Optional sleep behavior:

```xml
<key>LEO_LIVEHOTSPOT_PREVENT_SLEEP</key>
<string>auto</string>
<key>LEO_LIVEHOTSPOT_GRACE_SECONDS</key>
<string>300</string>
```

Modes:

- `auto` (default): prevent sleep while on the configured hotspot and for a short reconnect grace period after it drops.
- `hotspot`: prevent sleep only while route/IP match the configured hotspot.
- `always`: prevent sleep for as long as the service runs.
- `never`: do not use `caffeinate`; only send probes and reconnect.

Prefer `auto` for laptops on battery. Use `always` only when the user explicitly wants aggressive long-running work protection.

## Verify

```bash
launchctl print "gui/$(id -u)/com.user.livehotspot" | sed -n '/state =/p;/pid =/p;/last exit code/p;/runs =/p'
pgrep -fl 'macos-livehotspot|caffeinate' || true
pmset -g assertions | rg -n 'caffeinate|PreventUserIdleSystemSleep|PreventSystemSleep|PreventDiskIdle' -C 1 || true
tail -80 "$HOME/Library/Logs/livehotspot.log" 2>/dev/null || true
tail -40 "$HOME/Library/Logs/livehotspot.launchd.err.log" 2>/dev/null || true
```

Run a short stability watch:

```bash
for i in {1..18}; do
  ts=$(date '+%H:%M:%S')
  gw=$(route -n get default 2>/dev/null | awk '$1 == "gateway:" {print $2; exit}')
  iface=$(route -n get default 2>/dev/null | awk '$1 == "interface:" {print $2; exit}')
  ip=$(ipconfig getifaddr en0 2>/dev/null || true)
  printf '%s gw=%s iface=%s ip=%s\n' "$ts" "${gw:-none}" "${iface:-none}" "${ip:-none}"
  sleep 10
done
```

## Uninstall

```bash
launchctl bootout "gui/$(id -u)/com.user.livehotspot" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/com.user.livehotspot.plist"
rm -rf "$HOME/.local/share/livehotspot"
```
