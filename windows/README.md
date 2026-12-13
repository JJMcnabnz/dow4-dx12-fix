# DOW4 DX12 Fix for Windows (v1.0)

Runs Warhammer 40,000: Dawn of War IV on **DirectX 12** instead of DirectX 11.

Without this fix, the game's `-force-d3d12` option gives a black screen with only music. The game ships its compute shaders for DX11 only. This fix lets DX12 use them. No game files are changed: it adds one file, `version.dll`, and you can remove it at any time.

## Install (2 minutes)

1. Extract the zip anywhere, for example your Downloads folder.
2. Double-click **`install.bat`**.
   - If Windows shows "Windows protected your PC", click **More info**, then **Run anyway**.
   - The installer finds the game in any Steam library and copies `version.dll` into it.
3. In Steam: **Library**, right-click **Dawn of War IV**, then **Properties**, **General**, **Launch Options**.
   Paste this. The installer already copied it to your clipboard:

   ```
   -force-d3d12
   ```

   If you already have launch options, add a space and `-force-d3d12` at the end.
4. Play.

### Check it works

After the first launch, open the game folder (Steam: right-click the game, **Manage**, **Browse local files**, then the `DawnOfWar4` folder). Then open `dow4-dx12fix.log`. It should end with:

```
first compute variant relabelled D3D11 -> D3D12: fix is active
```

### Prefer PowerShell?

```powershell
Unblock-File .\install.ps1
.\install.ps1
# game somewhere unusual:
.\install.ps1 -GamePath "D:\SteamLibrary\steamapps\common\DawnOfWar4\DawnOfWar4"
```

## Uninstall

1. Double-click **`uninstall.bat`** (PowerShell: `Unblock-File .\uninstall.ps1; .\uninstall.ps1`).
2. Remove `-force-d3d12` from the launch options.

Steam's "Verify integrity of game files" does **not** remove `version.dll`. Use the uninstaller.

## What to expect

Tested on Ryzen 7 5700X, RX 9070 XT, 3440x1440, FSR max quality, frame cap off:

| | Avg FPS | 1% low | GPU load |
|---|---|---|---|
| DX11 (stock) | 73 | 50.5 | ~72% |
| DX12 + this fix | 87 | 56.7 | 85% |

These figures come from one DX12 test and two DX11 tests on one PC. Treat them as a guide, not a promise.

- **The first few sessions hitch** for about a minute after a match starts, with stalls up to about 0.2 s. DX12 builds each new shader the first time it appears. This fades as the cache fills.
- **Higher GPU load means less CPU bottleneck.** That's the point of DX12 here. Your results depend on your CPU, GPU and the size of the battle.

## Troubleshooting

| Problem | Fix |
|---|---|
| Installer says the game was not found | Run `install.ps1 -GamePath "<folder that holds DawnOfWar4.exe>"` |
| "belongs to another mod" | Another mod already uses `version.dll`. Remove it first, or skip this fix. |
| Black screen, music only | The fix is not loading. Check `version.dll` is next to `DawnOfWar4.exe` and that `dow4-dx12fix.log` exists. |
| Log says `SKIP ... bytes differ` | A game patch changed the engine. The fix switched itself off, and the game runs as without it. Remove `-force-d3d12` until an updated fix is out. |
| No log file at all | `version.dll` is in the wrong folder. It goes in `...\DawnOfWar4\DawnOfWar4\`, next to the exe, not the top folder. |
| Crash or problems with another DX12 mod | Uninstall and report it, including your `dow4-dx12fix.log`. |

## Good to know

- **Works with:** game builds of 2026-12-04 and 2026-12-10 (December patch 1), Unity 6000.3.23f1. On any other build the fix detects the mismatch and does nothing.
- **Does nothing without `-force-d3d12`.** You can leave it installed and switch between DX11 and DX12 by changing the launch option alone.
- **No anti-cheat in this game.** Online multiplayer with this fix has not been tested.
- **Tested so far through Proton on Linux.** The Windows build is the same file but has not been tested on Windows yet.
- **OptiScaler and other `dxgi.dll` mods:** these can run alongside this fix. It was tested with OptiScaler installed.

## How it works

`version.dll` sits in front of Windows' own `version.dll` and passes every call straight through to it. When the game starts with `-force-d3d12`, it hooks the Unity function that loads compute shader data, and relabels DX11 entries as DX12. DX12 runs the same DXBC bytecode, so no shader is changed or recompiled.

Source code is in `source/`.
