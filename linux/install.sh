#!/usr/bin/env bash
# DOW4 DX12 Fix installer (Linux / Steam Deck / Bazzite, Proton). Copies version.dll next to DawnOfWar4.exe.
# Usage: ./install.sh [path/to/steamapps/common/DawnOfWar4/DawnOfWar4]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DLL="$HERE/version.dll"
OPTS='WINEDLLOVERRIDES="version=n,b" %command% -force-d3d12'

step() { echo "[$1/5] $2"; }

# Prints every Steam library folder (native, ~/.steam and Flatpak Steam).
steam_libraries() {
    local root vdf
    for root in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
        vdf="$root/steamapps/libraryfolders.vdf"
        [ -d "$root/steamapps" ] && echo "$root"
        [ -f "$vdf" ] && sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$vdf"
    done | awk '!seen[$0]++'
}

step 1 "checking package"
[ -f "$DLL" ] || { echo "version.dll is missing from $HERE. Extract the whole archive first."; exit 1; }

step 2 "finding Dawn of War IV"
GAME="${1:-}"
if [ -z "$GAME" ]; then
    while IFS= read -r lib; do
        if [ -f "$lib/steamapps/common/DawnOfWar4/DawnOfWar4/DawnOfWar4.exe" ]; then GAME="$lib/steamapps/common/DawnOfWar4/DawnOfWar4"; break; fi
    done < <(steam_libraries)
fi
[ -n "$GAME" ] && [ -f "$GAME/DawnOfWar4.exe" ] || { echo "Dawn of War IV not found. Run again with the folder that holds DawnOfWar4.exe:"; echo "  ./install.sh '/path/to/steamapps/common/DawnOfWar4/DawnOfWar4'"; exit 1; }
echo "      game folder: $GAME"

step 3 "checking game version"
if ! grep -qa '6000.3.23f1' "$GAME/UnityPlayer.dll"; then
    echo "      WARNING: this game build is not on Unity 6000.3.23f1. The fix will install but switch itself off (see dow4-dx12fix.log)."
fi

step 4 "checking for other mods"
if [ -f "$GAME/version.dll" ] && ! grep -qa 'DOW4 DX12 fix' "$GAME/version.dll"; then
    echo "$GAME/version.dll belongs to another mod. Not overwriting it. Remove that mod first."; exit 1
fi

step 5 "copying version.dll"
cp "$DLL" "$GAME/version.dll"

CLIP=""
if command -v wl-copy >/dev/null && [ -n "${WAYLAND_DISPLAY:-}" ]; then printf '%s' "$OPTS" | wl-copy && CLIP=" (already copied to your clipboard)"
elif command -v xclip >/dev/null && [ -n "${DISPLAY:-}" ]; then printf '%s' "$OPTS" | xclip -selection clipboard && CLIP=" (already copied to your clipboard)"; fi

cat <<EOF

Installed. One step left:
  Steam > Library > right-click Dawn of War IV > Properties > General > Launch Options
  Paste this$CLIP:

    $OPTS

  Already have launch options? Keep them and merge:
    - put ",version" into an existing WINEDLLOVERRIDES, e.g. WINEDLLOVERRIDES="dxgi,version=n,b"
    - add -force-d3d12 at the very end, after %command%

After the first launch, $GAME/dow4-dx12fix.log should say: fix is active
EOF
