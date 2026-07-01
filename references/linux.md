# Linux Client LiveHotspot

Use this when a Linux laptop connects to a phone hotspot and drops during idle work. Assumes NetworkManager is present. If another network stack is used, inspect first and adapt.

## Inspect

```bash
nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev
nmcli -t -f NAME,TYPE,AUTOCONNECT con show
ip route
systemd-inhibit --list 2>/dev/null || true
```

Identify the active hotspot connection name:

```bash
nmcli -t -f NAME,DEVICE,TYPE con show --active
```

## Decision Notes

Linux has several possible failure layers:

- Desktop/session sleep can suspend long-running work; use `systemd-inhibit` narrowly.
- NetworkManager Wi-Fi powersave can contribute to idle drops; inspect before changing global config.
- `nmcli con up` can reconnect a known profile, but it cannot force the phone to keep broadcasting.
- If Wi-Fi hotspot policy remains unstable, prefer USB tethering over broad `/etc` changes.
- If an agent already makes real network calls every few minutes and the laptop does not sleep, a systemd user service may be unnecessary.

## Script Pattern

Store as `~/.local/share/livehotspot/keepalive.sh`:

```bash
#!/usr/bin/env bash
set -u

CONNECTION="${MOBILE_HOTSPOT_CONNECTION:-}"
INTERVAL="${MOBILE_HOTSPOT_INTERVAL:-60}"
PROBE_URL="${MOBILE_HOTSPOT_PROBE_URL:-https://connectivitycheck.gstatic.com/generate_204}"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/livehotspot"
LOG_FILE="$LOG_DIR/keepalive.log"
mkdir -p "$LOG_DIR"

log() {
  printf '%s livehotspot: %s\n' "$(date --iso-8601=seconds)" "$*" | tee -a "$LOG_FILE"
}

gateway() {
  ip route | awk '/^default/ {print $3; exit}'
}

touch_network() {
  local gw
  gw="$(gateway)"
  [[ -n "$gw" ]] && ping -c 1 -W 1 "$gw" >/dev/null 2>&1 || true
  curl -fsS --connect-timeout 3 --max-time 5 -A livehotspot/1.0 \
    -H 'Cache-Control: no-cache' -o /dev/null "$PROBE_URL?keepalive=$(date +%s)" >/dev/null 2>&1
}

reconnect() {
  [[ -z "$CONNECTION" ]] && return
  log "trying reconnect connection=$CONNECTION"
  nmcli con up "$CONNECTION" >/dev/null 2>&1 || true
}

log "started"
while true; do
  if ! touch_network; then
    log "probe failed"
    reconnect
  fi
  sleep "$INTERVAL"
done
```

Use `systemd-inhibit` in the service ExecStart so the laptop stays awake while the loop runs.

## User systemd service

Create `~/.config/systemd/user/livehotspot.service`:

```ini
[Unit]
Description=Mobile hotspot keepalive
After=network-online.target

[Service]
Type=simple
Environment=MOBILE_HOTSPOT_CONNECTION=YOUR_CONNECTION_NAME
ExecStart=/usr/bin/systemd-inhibit --what=sleep:idle --why=livehotspot %h/.local/share/livehotspot/keepalive.sh
Restart=always
RestartSec=5

[Install]
WantedBy=default.target
```

Enable:

```bash
systemctl --user daemon-reload
systemctl --user enable --now livehotspot.service
```

If the user service must run after logout, do not enable linger without user approval:

```bash
loginctl enable-linger "$USER"
```

## Verify

```bash
systemctl --user status livehotspot.service --no-pager
systemd-inhibit --list | sed -n '1,80p'
tail -80 "${XDG_STATE_HOME:-$HOME/.local/state}/livehotspot/keepalive.log"
ip route
nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev
```

## Uninstall

```bash
systemctl --user disable --now livehotspot.service
rm -f "$HOME/.config/systemd/user/livehotspot.service"
rm -rf "$HOME/.local/share/livehotspot" "${XDG_STATE_HOME:-$HOME/.local/state}/livehotspot"
systemctl --user daemon-reload
```

## Notes

Some desktop environments also have Wi-Fi power saving settings. Inspect before changing global config files. Do not edit `/etc/NetworkManager/conf.d/*` or system sleep policy without explicit approval.
