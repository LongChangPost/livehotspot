#!/bin/zsh
set -u

LABEL="${LEO_HOTSPOT_LABEL:-livehotspot}"
LOG_DIR="${LEO_HOTSPOT_LOG_DIR:-${HOME}/Library/Logs}"
LOG_FILE="${LOG_DIR}/${LABEL}.log"

# Defaults target iPhone Personal Hotspot. For Android or custom phones, set:
#   LEO_HOTSPOT_GATEWAYS="192.168.43.1|192.168.42.129"
#   LEO_HOTSPOT_ADDRESS_PREFIXES="192.168.43.|192.168.42."
#   LEO_HOTSPOT_SSIDS="My iPhone|Pixel Hotspot"
HOTSPOT_GATEWAYS="${LEO_HOTSPOT_GATEWAYS:-172.20.10.1}"
HOTSPOT_ADDRESS_PREFIXES="${LEO_HOTSPOT_ADDRESS_PREFIXES:-172.20.10.}"
HOTSPOT_SSIDS="${LEO_HOTSPOT_SSIDS:-}"

INTERVAL_HOTSPOT="${LEO_HOTSPOT_INTERVAL:-10}"
INTERVAL_OTHER="${LEO_HOTSPOT_IDLE_INTERVAL:-10}"
RECONNECT_MIN_INTERVAL="${LEO_HOTSPOT_RECONNECT_MIN_INTERVAL:-30}"
PREVENT_SLEEP_MODE="${LEO_LIVEHOTSPOT_PREVENT_SLEEP:-auto}"
HOTSPOT_GRACE_SECONDS="${LEO_LIVEHOTSPOT_GRACE_SECONDS:-300}"
RUN_ONCE=0

if [[ "${1:-}" == "--once" ]]; then
  RUN_ONCE=1
fi

/bin/mkdir -p "${LOG_DIR}"

rotate_log() {
  if [[ -f "${LOG_FILE}" ]]; then
    local size
    size="$(/usr/bin/stat -f%z "${LOG_FILE}" 2>/dev/null || echo 0)"
    if [[ "${size}" -gt 1048576 ]]; then
      /bin/mv "${LOG_FILE}" "${LOG_FILE}.1" 2>/dev/null || true
    fi
  fi
}

log() {
  rotate_log
  local line
  line="$(/bin/date '+%Y-%m-%d %H:%M:%S %z') ${LABEL}: $*"
  /bin/echo "${line}" | /usr/bin/tee -a "${LOG_FILE}"
}

CAFFEINATE_PID=""
LAST_RECONNECT_TS=0
LAST_HOTSPOT_TS=0
PROBE_FAILS=0

cleanup() {
  if [[ -n "${CAFFEINATE_PID}" ]] && /bin/kill -0 "${CAFFEINATE_PID}" 2>/dev/null; then
    /bin/kill "${CAFFEINATE_PID}" 2>/dev/null || true
  fi
}

trap cleanup EXIT INT TERM

start_caffeinate() {
  if [[ -n "${CAFFEINATE_PID}" ]] && /bin/kill -0 "${CAFFEINATE_PID}" 2>/dev/null; then
    return
  fi

  /usr/bin/caffeinate -ims -w $$ &
  CAFFEINATE_PID="$!"
  log "started caffeinate pid=${CAFFEINATE_PID}"
}

stop_caffeinate() {
  if [[ -n "${CAFFEINATE_PID}" ]] && /bin/kill -0 "${CAFFEINATE_PID}" 2>/dev/null; then
    /bin/kill "${CAFFEINATE_PID}" 2>/dev/null || true
    log "stopped caffeinate pid=${CAFFEINATE_PID}"
  fi
  CAFFEINATE_PID=""
}

manage_sleep_assertion() {
  local on_hotspot="$1"
  local now

  now="$(/bin/date +%s)"
  if [[ "${on_hotspot}" -eq 1 ]]; then
    LAST_HOTSPOT_TS="${now}"
  fi

  case "${PREVENT_SLEEP_MODE}" in
    always)
      start_caffeinate
      ;;
    never)
      stop_caffeinate
      ;;
    hotspot)
      if [[ "${on_hotspot}" -eq 1 ]]; then
        start_caffeinate
      else
        stop_caffeinate
      fi
      ;;
    auto|*)
      if [[ "${on_hotspot}" -eq 1 ]] || \
        (( LAST_HOTSPOT_TS > 0 && now - LAST_HOTSPOT_TS <= HOTSPOT_GRACE_SECONDS )); then
        start_caffeinate
      else
        stop_caffeinate
      fi
      ;;
  esac
}

default_route_field() {
  local field="$1"
  /sbin/route -n get default 2>/dev/null | /usr/bin/awk -v key="${field}:" '$1 == key { print $2; exit }'
}

current_state() {
  local iface gateway address
  iface="$(default_route_field interface)"
  gateway="$(default_route_field gateway)"
  address=""

  if [[ -n "${iface}" ]]; then
    address="$(/usr/sbin/ipconfig getifaddr "${iface}" 2>/dev/null || true)"
  fi

  /bin/echo "${iface}|${gateway}|${address}"
}

pipe_list_contains() {
  local list="$1"
  local value="$2"
  local item

  while IFS= read -r item; do
    [[ "${item}" == "${value}" ]] && return 0
  done < <(/bin/echo "${list}" | /usr/bin/tr "|" "\n")

  return 1
}

address_matches_prefix() {
  local prefixes="$1"
  local address="$2"
  local prefix

  while IFS= read -r prefix; do
    [[ -z "${prefix}" ]] && continue
    [[ "${address}" == "${prefix}"* ]] && return 0
  done < <(/bin/echo "${prefixes}" | /usr/bin/tr "|" "\n")

  return 1
}

is_mobile_hotspot() {
  local gateway="$1"
  local address="$2"

  pipe_list_contains "${HOTSPOT_GATEWAYS}" "${gateway}" && \
    address_matches_prefix "${HOTSPOT_ADDRESS_PREFIXES}" "${address}"
}

touch_network() {
  local gateway="$1"
  local ts
  local ok=0

  ts="$(/bin/date +%s)"

  if /sbin/ping -n -c 1 -W 1000 "${gateway}" >/dev/null 2>&1; then
    ok=1
  fi

  if /usr/bin/curl -fsS --connect-timeout 3 --max-time 5 \
    -A "livehotspot/1.0" \
    -H "Cache-Control: no-cache" \
    -o /dev/null \
    "https://www.apple.com/library/test/success.html?livehotspot=${ts}" >/dev/null 2>&1; then
    ok=1
  elif /usr/bin/curl -fsS --connect-timeout 3 --max-time 5 \
    -A "livehotspot/1.0" \
    -H "Cache-Control: no-cache" \
    -o /dev/null \
    "http://captive.apple.com/hotspot-detect.html?livehotspot=${ts}" >/dev/null 2>&1; then
    ok=1
  fi

  return $((1 - ok))
}

candidate_hotspot_ssids() {
  if [[ -n "${HOTSPOT_SSIDS}" ]]; then
    /bin/echo "${HOTSPOT_SSIDS}" | /usr/bin/tr "|" "\n"
    return
  fi

  /usr/sbin/networksetup -listpreferredwirelessnetworks en0 2>/dev/null \
    | /usr/bin/sed '1d;s/^[[:space:]]*//' \
    | /usr/bin/awk '/iPhone|Pixel|Android|Galaxy|OnePlus|Xiaomi|Redmi|Mi / { print }'
}

attempt_reconnect() {
  local reason="$1"
  local now
  local ssid
  local tried=0

  now="$(/bin/date +%s)"
  if (( now - LAST_RECONNECT_TS < RECONNECT_MIN_INTERVAL )); then
    return
  fi

  LAST_RECONNECT_TS="${now}"
  log "reconnect attempt reason=${reason}"

  /usr/sbin/networksetup -setairportpower en0 on >/dev/null 2>&1 || true

  while IFS= read -r ssid; do
    [[ -z "${ssid}" ]] && continue
    tried=1
    log "trying saved hotspot ssid=${ssid}"
    if /usr/sbin/networksetup -setairportnetwork en0 "${ssid}" >/dev/null 2>&1; then
      log "reconnect command accepted ssid=${ssid}"
      return
    fi
  done < <(candidate_hotspot_ssids)

  if [[ "${tried}" -eq 0 ]]; then
    log "no candidate hotspot SSID found; set LEO_HOTSPOT_SSIDS or make the phone hotspot discoverable"
  fi
}

last_mode=""

log "started mode=${PREVENT_SLEEP_MODE} grace=${HOTSPOT_GRACE_SECONDS}s"

while true; do
  IFS="|" read -r iface gateway address <<< "$(current_state)"

  if is_mobile_hotspot "${gateway}" "${address}"; then
    manage_sleep_assertion 1

    if [[ "${last_mode}" != "hotspot" ]]; then
      log "mobile hotspot detected iface=${iface} gateway=${gateway} address=${address}"
      last_mode="hotspot"
    fi

    if ! touch_network "${gateway}"; then
      PROBE_FAILS=$((PROBE_FAILS + 1))
      log "keepalive probe failed iface=${iface} gateway=${gateway} address=${address}"
      if [[ "${PROBE_FAILS}" -ge 3 ]]; then
        attempt_reconnect "probe_failed"
      fi
    else
      PROBE_FAILS=0
    fi

    [[ "${RUN_ONCE}" -eq 1 ]] && break
    /bin/sleep "${INTERVAL_HOTSPOT}"
  else
    manage_sleep_assertion 0

    if [[ "${last_mode}" != "other" ]]; then
      log "not on configured hotspot iface=${iface:-none} gateway=${gateway:-none} address=${address:-none}"
      last_mode="other"
    fi

    [[ "${RUN_ONCE}" -eq 1 ]] && break

    attempt_reconnect "not_on_hotspot"

    /bin/sleep "${INTERVAL_OTHER}"
  fi
done

log "stopped"
