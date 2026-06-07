#!/usr/bin/env bash

SHOW_API="https://api.xxx"
CHANGE_API="https://api.xxx"

LOG_FILE="/var/log/check_vps_ip.log"

PING_COUNT=4
PING_TIMEOUT=2
FAIL_LIMIT=3
SLEEP_AFTER_CHANGE=20

log() {
  echo "[$(date '+%F %T')] $*" | tee -a "$LOG_FILE"
}

get_ip() {
  curl -fsS "$SHOW_API" | grep -Eo '([0-9]{1,3}\.){3}[0-9]{1,3}' | head -n 1
}

change_ip() {
  log "开始调用更换 IP API..."
  RESP="$(curl -fsS "$CHANGE_API" 2>&1)"
  log "更换 IP API 返回: $RESP"
}

ping_ip() {
  local ip="$1"
  ping -c "$PING_COUNT" -W "$PING_TIMEOUT" "$ip" >/dev/null 2>&1
}

main() {
  IP="$(get_ip)"

  if [[ -z "$IP" ]]; then
    log "无法获取当前 IP"
    exit 1
  fi

  log "当前 IP: $IP"

  FAILS=0

  for i in $(seq 1 "$FAIL_LIMIT"); do
    if ping_ip "$IP"; then
      log "IP 可 ping 通，无需更换: $IP"
      exit 0
    else
      FAILS=$((FAILS + 1))
      log "第 $FAILS 次 ping 失败: $IP"
      sleep 3
    fi
  done

  log "连续 $FAIL_LIMIT 次 ping 失败，判断可能被墙，准备更换 IP"
  change_ip

  sleep "$SLEEP_AFTER_CHANGE"

  NEW_IP="$(get_ip)"
  log "更换后 IP: ${NEW_IP:-获取失败}"

  if [[ -n "$NEW_IP" ]] && ping_ip "$NEW_IP"; then
    log "新 IP 可 ping 通: $NEW_IP"
    exit 0
  else
    log "新 IP 仍不可 ping 通或获取失败"
    exit 2
  fi
}

main
