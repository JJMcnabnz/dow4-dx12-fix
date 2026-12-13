#!/usr/bin/env bash
# DOW4 DX12 Fix uninstaller (Linux). Removes version.dll and its log, only if they belong to this fix.
# Usage: ./uninstall.sh [path/to/steamapps/common/DawnOfWar4/DawnOfWar4]
set -euo pipefail
GAME="${1:-}"
# Prints every Steam library folder (native, ~/.steam and Flatpak Steam).
steam_libraries() {
    local root vdf
    for root in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
        vdf="$root/steamapps/libraryfolders.vdf"
        [ -d "$root/steamapps" ] && echo "$root"
        [ -f "$vdf" ] && sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$vdf"
    done | awk '!seen[$0]++'
}

echo "[1/2] finding Dawn of War IV"
if [ -z "$GAME" ]; then
    while IFS= read -r lib; do
        if [ -f "$lib/steamapps/common/DawnOfWar4/DawnOfWar4/DawnOfWar4.exe" ]; then GAME="$lib/steamapps/common/DawnOfWar4/DawnOfWar4"; break; fi
    done < <(steam_libraries)
fi
[ -n "$GAME" ] || { echo "Dawn of War IV not found. Run again with the game folder as the first argument."; exit 1; }
echo "[2/2] removing files from $GAME"
if [ -f "$GAME/version.dll" ]; then
    grep -qa 'DOW4 DX12 fix' "$GAME/version.dll" || { echo "version.dll belongs to another mod. Left in place."; exit 1; }
    rm -v "$GAME/version.dll"
else
    echo "version.dll was not installed."
fi
rm -f "$GAME/dow4-dx12fix.log"
echo
echo "Uninstalled. Last step: Steam > Dawn of War IV > Properties > Launch Options: remove -force-d3d12 and ,version / version=n,b"
