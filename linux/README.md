# DOW4 DX12 Fix for Linux / Steam Deck / Bazzite (v1.0)

Runs Warhammer 40,000: Dawn of War IV on **DirectX 12** (VKD3D-Proton) instead of DirectX 11 (DXVK), under Proton.

Without this fix, the game's `-force-d3d12` option gives a black screen with only music. The game ships its compute shaders for DX11 only. This fix lets DX12 use them. No game files are changed: it adds one file, `version.dll`, and you can remove it at any time.

## Install (2 minutes)

1. Extract the archive anywhere.
2. Open a terminal in that folder and run:

   ```bash
   ./install.sh
   ```

   It finds the game in any Steam library: native Steam, `~/.steam` and Flatpak Steam. On Steam Deck, switch to Desktop Mode first.
3. In Steam: **Library**, right-click **Dawn of War IV**, then **Properties**, **General**, **Launch Options**.
   Paste this. The installer copies it to your clipboard when it can:

   ```
   WINEDLLOVERRIDES="version=n,b" %command% -force-d3d12
   ```

   **Already have launch options?** Keep them and merge:
   - Add `,version` to an existing override: `WINEDLLOVERRIDES="dxgi,version=n,b"`
   - Put `-force-d3d12` at the very end, after `%command%`

   Example with OptiScaler, FSR 4 and MangoHud:
   ```
   PROTON_FSR4_UPGRADE=1 WINEDLLOVERRIDES="dxgi,version=n,b" MANGOHUD=1 %command% -force-d3d12
   ```
4. Play.

The `WINEDLLOVERRIDES` part matters. Without it, Proton uses its own built-in `version.dll`, and the fix never loads.

### Check it works

After the first launch:

```bash
cat "<game folder>/dow4-dx12fix.log"
```

The installer prints the exact folder. The log should end with:

```
first compute variant relabelled D3D11 -> D3D12: fix is active
```

Game folder somewhere unusual? Pass it in:

```bash
./install.sh "/path/to/steamapps/common/DawnOfWar4/DawnOfWar4"
```

## Uninstall

1. Run `./uninstall.sh`.
2. Remove `-force-d3d12` and the `version` override from the launch options.

Steam's "Verify integrity of game files" does **not** remove `version.dll`. Use the uninstaller.

## What to expect

Tested on Bazzite, Ryzen 7 5700X, RX 9070 XT (RADV), GE-Proton11-16, 3440x1440, FSR max quality, frame cap off:

| | Avg FPS | 1% low | GPU load |
|---|---|---|---|
| DX11 via DXVK (stock) | 73 | 50.5 | ~72% |
| DX12 via VKD3D-Proton + this fix | 87 | 56.7 | 85% |

These figures come from one DX12 test and two DX11 tests on one PC. Treat them as a guide, not a promise.

- **The first few sessions hitch** for about a minute after a match starts, with stalls up to about 0.2 s. VKD3D-Proton builds each new pipeline the first time it appears. This fades as its cache (`vkd3d-proton.cache` in the game folder) fills.
- **Higher GPU load means less CPU bottleneck.** That's the point of DX12 here. Your results depend on your CPU, GPU and the size of the battle.

## Troubleshooting

| Problem | Fix |
|---|---|
| "Dawn of War IV not found" | Run `./install.sh "<folder that holds DawnOfWar4.exe>"` |
| "belongs to another mod" | Another mod already uses `version.dll`. Remove it first, or skip this fix. |
| Black screen, music only, no log file | Proton is not loading the fix: add `version=n,b` to `WINEDLLOVERRIDES` (see step 3) |
| Log says `SKIP ... bytes differ` | A game patch changed the engine. The fix switched itself off, and the game runs as without it. Remove `-force-d3d12` until an updated fix is out. |
| `Permission denied` running the script | `chmod +x install.sh uninstall.sh`, or run `bash install.sh` |

## Good to know

- **Works with:** game builds of 2026-12-04 and 2026-12-10 (December patch 1), Unity 6000.3.23f1. On any other build the fix detects the mismatch and does nothing.
- **Does nothing without `-force-d3d12`.** You can leave it installed and switch between DX11 and DX12 by changing the launch option alone.
- **No anti-cheat in this game.** Online multiplayer with this fix has not been tested.
- **Tested with GE-Proton 11.** Valve Proton and Proton Experimental should work the same, but are untested.
- **OptiScaler works alongside it.** It was tested with OptiScaler installed.

## How it works

`version.dll` sits in front of the system `version.dll` and passes every call straight through to it. When the game starts with `-force-d3d12`, it hooks the Unity function that loads compute shader data, and relabels DX11 entries as DX12. DX12 runs the same DXBC bytecode, so no shader is changed or recompiled.

Source code is in `source/`.
