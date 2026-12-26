#!/usr/bin/env bash
# clock.sh move "<UTC date time>"  |  clock.sh back
# Moves the runner's clock and puts it back from the boot-time clock, which `date -s` does not change.
set -euo pipefail
state=${RUNNER_TEMP:-/tmp}/clock-state
case "$1" in
  move)
    if [ ! -f "$state" ]; then
      echo "$(date -u +%s) $(cut -d' ' -f1 /proc/uptime)" > "$state"
      sudo timedatectl set-ntp false || true
      sudo systemctl stop systemd-timesyncd chrony chronyd 2>/dev/null || true
    fi
    sudo date -u -s "$2" >/dev/null
    ;;
  back)
    [ -f "$state" ] || exit 0
    read -r real0 up0 < "$state"
    up1=$(cut -d' ' -f1 /proc/uptime)
    sudo date -u -s "@$(awk -v r="$real0" -v a="$up0" -v b="$up1" 'BEGIN{printf "%d", r + (b - a)}')" >/dev/null
    sudo systemctl start chrony 2>/dev/null || true
    sudo timedatectl set-ntp true || true
    rm -f "$state"
    ;;
esac
