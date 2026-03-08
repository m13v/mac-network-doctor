#!/bin/bash
# mac-network-doctor: Diagnose macOS network issues
# Outputs structured findings for Claude to analyze

set -euo pipefail

section() { echo ""; echo "=== $1 ==="; }

section "ACTIVE_INTERFACES"
scutil --nwi 2>/dev/null | head -20

section "ROUTING"
netstat -rn 2>/dev/null | head -15

section "VPNS"
# Check VPN processes
echo "-- processes --"
ps aux 2>/dev/null | grep -i '[v]pn\|[w]arp\|[c]loudflare\|[n]ordvpn\|[e]xpressvpn\|[s]urfshark\|[p]rotonvpn\|[m]ullvad\|[t]ailscale\|[w]ireguard' || echo "none"
echo "-- system extensions --"
systemextensionsctl list 2>/dev/null | grep -i 'network_extension' -A 100 || echo "none"
echo "-- utun interfaces --"
ifconfig 2>/dev/null | grep -E '^utun' || echo "none"
echo "-- VPN configs --"
scutil --nc list 2>/dev/null || echo "none"

section "ICLOUD_SYNC"
echo "-- sync processes --"
ps aux 2>/dev/null | grep -i '[c]loudd\|[b]ird\|[c]loudphoto\|[i]tunescloudd' | awk '{printf "%s%% CPU  PID:%-6s %s\n", $3, $2, $11}' || echo "none"
echo "-- desktop icloud sync --"
xattr -l ~/Desktop 2>/dev/null | grep -i 'file-provider-domain-id' && echo "Desktop IS synced to iCloud" || echo "Desktop is NOT synced to iCloud"
echo "-- documents icloud sync --"
xattr -l ~/Documents 2>/dev/null | grep -i 'file-provider-domain-id' && echo "Documents IS synced to iCloud" || echo "Documents is NOT synced to iCloud"

section "ICLOUD_NODE_MODULES"
find ~/Library/Mobile\ Documents/ -maxdepth 5 -name "node_modules" -type d -not -path "*/node_modules/*/node_modules" 2>/dev/null | while read d; do
  du -sh "$d" 2>/dev/null
done | sort -rh | head -20
echo "-- count --"
find ~/Library/Mobile\ Documents/ -maxdepth 5 -name "node_modules" -type d -not -path "*/node_modules/*/node_modules" 2>/dev/null | wc -l | tr -d ' '

section "SPOTLIGHT"
echo "-- mds cpu --"
ps aux 2>/dev/null | grep '[m]ds ' | awk '{print $3"% CPU  PID:"$2"  uptime:"$10"  "$11}'
echo "-- mdworker count --"
ps aux 2>/dev/null | grep '[m]dworker' | wc -l | tr -d ' '
echo "-- indexing status --"
mdutil -sa 2>/dev/null | head -10

section "SOFTWARE_UPDATE"
ps aux 2>/dev/null | grep -i '[s]oftwareupdated' | awk '{print $3"% CPU  PID:"$2}' || echo "not running"

section "DEV_DIRS_WITHOUT_INDEX"
# Count node_modules missing .metadata_never_index
missing=0
total=0
for d in $(find ~ -maxdepth 3 -name "node_modules" -type d 2>/dev/null); do
  total=$((total + 1))
  [ ! -f "$d/.metadata_never_index" ] && missing=$((missing + 1))
done
echo "node_modules total: $total, missing .metadata_never_index: $missing"

section "NETWORK_TRAFFIC"
nettop -m tcp -J bytes_in,bytes_out -l 1 -t wifi 2>/dev/null | sort -t, -k2 -rn | head -20 || echo "nettop failed"

section "PING_TEST"
ping -c 5 -t 3 8.8.8.8 2>/dev/null | tail -3 || echo "ping failed"
