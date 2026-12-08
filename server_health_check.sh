#!/usr/bin/env bash
set -euo pipefail

# Thresholds (override via environment variables if needed)
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
INODE_THRESHOLD="${INODE_THRESHOLD:-80}"
MEM_THRESHOLD="${MEM_THRESHOLD:-85}"

STATUS=0
TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S %Z')"

echo "============================================================"
echo " HOST HEALTH REPORT | $(hostname) | ${TIMESTAMP}"
echo "============================================================"

# 1. Uptime & CPU Load vs Core Count
CORES="$(nproc)"
LOAD_1M="$(awk '{print $1}' /proc/loadavg)"
echo -e "\n[1] CPU & Load Average"
echo "    Cores: ${CORES} | Load (1m 5m 15m): $(awk '{print $1, $2, $3}' /proc/loadavg)"
if awk -v l="$LOAD_1M" -v c="$CORES" 'BEGIN { exit !(l > c) }'; then
  echo "    [WARN] 1-minute load (${LOAD_1M}) exceeds core count (${CORES})"
  STATUS=1
else
  echo "    [OK] CPU load within core capacity"
fi

# 2. Memory Utilization (based on Available RAM, not Free)
echo -e "\n[2] Memory Usage"
MEM_USED_PCT="$(free | awk '/^Mem:/ { printf "%.0f", (($2 - $7) / $2) * 100 }')"
free -h | awk 'NR==1 || /^Mem:/ || /^Swap:/ { printf "    %s\n", $0 }'
if [ "${MEM_USED_PCT}" -ge "${MEM_THRESHOLD}" ]; then
  echo "    [WARN] Effective memory usage at ${MEM_USED_PCT}% (threshold: ${MEM_THRESHOLD}%)"
  STATUS=1
else
  echo "    [OK] Effective memory usage at ${MEM_USED_PCT}%"
fi

# 3. Disk Space Utilization (exclude tmpfs/overlay/squashfs)
echo -e "\n[3] Disk Space Usage (threshold: ${DISK_THRESHOLD}%)"
while read -r fs size used avail pct mount; do
  usage="${pct%\%}"
  printf "    %-22s %-6s %-6s %-6s %-5s %s\n" "$fs" "$size" "$used" "$avail" "$pct" "$mount"
  if [ "${usage}" -ge "${DISK_THRESHOLD}" ]; then
    echo "    [WARN] High disk usage on ${mount}: ${pct}"
    STATUS=1
  fi
done < <(df -hP -x tmpfs -x devtmpfs -x squashfs -x overlay | awk 'NR>1')

# 4. Inode Utilization
echo -e "\n[4] Inode Usage (threshold: ${INODE_THRESHOLD}%)"
while read -r fs inodes iused ifree ipct mount; do
  [[ "$ipct" == "-" ]] && continue
  iusage="${ipct%\%}"
  printf "    %-22s %-10s %-10s %-5s %s\n" "$fs" "$iused" "$inodes" "$ipct" "$mount"
  if [ "${iusage}" -ge "${INODE_THRESHOLD}" ]; then
    echo "    [WARN] High inode usage on ${mount}: ${ipct}"
    STATUS=1
  fi
done < <(df -iP -x tmpfs -x devtmpfs -x squashfs -x overlay | awk 'NR>1')

# 5. Failed systemd Services
echo -e "\n[5] Failed systemd Units"
FAILED_UNITS="$(systemctl --failed --no-legend --plain || true)"
if [ -n "${FAILED_UNITS}" ]; then
  echo "${FAILED_UNITS}" | sed 's/^/    /'
  echo "    [WARN] One or more systemd units are in a failed state"
  STATUS=1
else
  echo "    [OK] Zero failed systemd units"
fi

# 6. Listening TCP/UDP Ports
echo -e "\n[6] Listening Network Ports"
ss -tuln | awk 'NR==1 || /LISTEN/ { printf "    %s\n", $0 }'

echo -e "\n============================================================"
if [ "${STATUS}" -eq 0 ]; then
  echo " RESULT: HEALTHY (exit 0)"
else
  echo " RESULT: ATTENTION REQUIRED (exit 1)"
fi
echo "============================================================"
exit "${STATUS}"