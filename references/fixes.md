# Mac Network Doctor — Fix Reference

## VPN Removal

### Cloudflare WARP
```bash
# Disconnect first
warp-cli disconnect
# Official uninstaller (requires sudo)
sudo /Applications/Cloudflare\ WARP.app/Contents/Resources/uninstall.sh -f
```
If no uninstall script:
```bash
sudo pkill -f "CloudflareWARP"
sudo launchctl bootout system/com.cloudflare.1dot1dot1dot1.macos.warp.daemon
sudo rm -f /Library/LaunchDaemons/com.cloudflare.1dot1dot1dot1.macos.warp.daemon.plist
sudo rm -rf "/Applications/Cloudflare WARP.app"
rm -rf ~/Library/Application\ Support/Cloudflare\ WARP
rm -rf ~/Library/Logs/Cloudflare
```

### VPN configs via System Settings
Use macOS automation (MCP macos-use) to navigate: System Settings > VPN > Show Detail > Remove Configuration > Remove.

### System extensions
`systemextensionsctl list` shows VPN network extensions. Removing the parent app or VPN config deactivates them. Direct removal requires SIP disabled.

## iCloud Desktop & Documents Sync

### Check if enabled
```bash
xattr -l ~/Desktop 2>/dev/null | grep 'file-provider-domain-id'
xattr -l ~/Documents 2>/dev/null | grep 'file-provider-domain-id'
```
If `com.apple.CloudDocs.iCloudDriveFileProvider` appears, the folder is synced.

### Disable via System Settings
Navigate: Apple Account > iCloud > Drive > Toggle off "Desktop & Documents Folders" > Turn Off > Done.

Use macOS automation (MCP macos-use) for this — the setting is not accessible via CLI.

## iCloud node_modules Cleanup
```bash
# Find top-level node_modules in iCloud Drive
find ~/Library/Mobile\ Documents/ -maxdepth 5 -name "node_modules" -type d \
  -not -path "*/node_modules/*/node_modules" 2>/dev/null | \
  while read d; do du -sh "$d" 2>/dev/null; done | sort -rh

# Delete them all
find ~/Library/Mobile\ Documents/ -name "node_modules" -type d \
  -not -path "*/node_modules/*/node_modules" 2>/dev/null | \
  while read d; do rm -rf "$d" && echo "Deleted: $d"; done
```

## Spotlight Exclusions

### Add .metadata_never_index to existing dev dirs
```bash
for pattern in node_modules .git .next build dist .cache __pycache__ .venv venv; do
  find ~ -maxdepth 4 -name "$pattern" -type d 2>/dev/null | while read dir; do
    touch "$dir/.metadata_never_index" 2>/dev/null
  done
  echo "Processed: $pattern"
done
```

### Persistent shell wrappers for .zshrc
Append to `~/.zshrc`:
```bash
_spotlight_exclude_node_modules() {
  if [ -d "node_modules" ]; then
    touch node_modules/.metadata_never_index 2>/dev/null
  fi
}
npm() { command npm "$@"; _spotlight_exclude_node_modules; }
bun() { command bun "$@"; _spotlight_exclude_node_modules; }
pnpm() { command pnpm "$@"; _spotlight_exclude_node_modules; }
yarn() { command yarn "$@"; _spotlight_exclude_node_modules; }
```

Detect which package managers are installed (`which npm bun pnpm yarn`) and only add wrappers for those present.

### Temporary Spotlight pause
```bash
sudo mdutil -i off /        # disable indexing
sudo mdutil -i on /         # re-enable
```

## Network Traffic Verification
```bash
# Real-time traffic by process
nettop -m tcp -J bytes_in,bytes_out -l 1 -t wifi | sort -t, -k2 -rn | head -20

# Quick ping test
ping -c 10 8.8.8.8

# Interface byte counters
netstat -I en0 -b
```
