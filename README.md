# DOW4 DX12 Fix

Runs **Warhammer 40,000: Dawn of War IV** on **DirectX 12** on Windows and on Linux/Steam Deck (Proton).

Out of the box, launching the game with `-force-d3d12` gives a black screen with only music. The game ships its compute shaders for DirectX 11 only. This fix adds one file, `version.dll`, which lets DirectX 12 use those same shaders. No game files are changed, and you can remove it at any time.

## Download

Get the latest version from the **[Releases](../../releases)** page:

- **Windows:** `DOW4-DX12-Fix-v1.0-Windows.zip`. Extract it, double-click `install.bat`, and add `-force-d3d12` to the launch options.
- **Linux / Steam Deck / Bazzite:** `DOW4-DX12-Fix-v1.0-Linux.tar.gz`. Extract it, run `./install.sh`, and set the launch options it prints.

Each download has a full README with install, uninstall and troubleshooting steps. They are also here: [Windows](windows/README.md) | [Linux](linux/README.md).

## Results

Tested on a Ryzen 7 5700X and RX 9070 XT at 3440x1440 under Proton (GE-Proton 11), with FSR max quality and no frame cap:

| | Avg FPS | 1% low | GPU load |
|---|---|---|---|
| DirectX 11 (stock) | 73 | 50.5 | ~72% |
| DirectX 12 + this fix | 87 | 56.7 | 85% |

These figures come from one DX12 test and two DX11 tests on one PC. Treat them as a guide, not a promise. The first minute of the first few matches can stutter while the shader cache builds.

## Status

| | |
|---|---|
| Linux / Proton | Tested and working |
| Steam Deck | Should work (same Proton path), untested |
| Windows | **Untested on real Windows.** It is the same file. Reports are welcome in [Issues](../../issues). |
| Online multiplayer | Untested. The game has no anti-cheat, but use it online at your own risk. |
| Game version | Builds of 2026-12-04 and 2026-12-10 (December patch 1), Unity 6000.3.23f1 |

**After a game update:** the fix checks the engine file before it does anything. If a patch changes the engine, it switches itself off, logs `SKIP ... bytes differ` in `dow4-dx12fix.log`, and the game behaves as if the fix isn't there. Remove `-force-d3d12` until an updated release is out.

## How it works

`version.dll` sits in front of the system `version.dll` and passes every call through. When the game starts with `-force-d3d12`, it hooks Unity's `ComputeShaderPlatformVariant::Transfer` (both the streamed and safe readers) and relabels DirectX 11 compute shader entries as DirectX 12. DirectX 12 runs the same DXBC bytecode, so no shader is changed or recompiled. Before patching, the hook checks the exact bytes at each address. On any other Unity build it does nothing.

## Build from source

You need a mingw-w64 cross compiler, such as [llvm-mingw](https://github.com/mstorsjo/llvm-mingw):

```bash
cd source
CXX=/path/to/x86_64-w64-mingw32-g++ ./build.sh
```

The build is reproducible: release `version.dll` has sha256 `af66108ed61d91eb16263a9b01c9e31b97805dba42b8a3fa55eb578d343a2589`.

## Licence

MIT, see [LICENSE](LICENSE). Not affiliated with Games Workshop, KING Art or the game's publisher. Warhammer 40,000 and Dawn of War are trademarks of their owners.
