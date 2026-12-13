# DOW4 DX12 Fix installer (Windows). Copies version.dll next to DawnOfWar4.exe.
# Run with install.bat, or: Unblock-File .\install.ps1; .\install.ps1 [-GamePath "D:\...\DawnOfWar4\DawnOfWar4"]
param([string]$GamePath)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$dll = Join-Path $here 'version.dll'
$act = 'DOW4 DX12 Fix: install'

function Find-Game {
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if (-not $steam) { return $null }
    $libs = @($steam)
    $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
    if (Test-Path $vdf) {
        $libs += Select-String -Path $vdf -Pattern '"path"\s+"([^"]+)"' | ForEach-Object { $_.Matches[0].Groups[1].Value -replace '\\\\', '\' }
    }
    foreach ($lib in $libs | Select-Object -Unique) {
        $dir = Join-Path $lib 'steamapps\common\DawnOfWar4\DawnOfWar4'
        if (Test-Path (Join-Path $dir 'DawnOfWar4.exe')) { return $dir }
    }
    return $null
}

Write-Progress -Activity $act -Status 'Checking package' -PercentComplete 10
if (-not (Test-Path $dll)) { throw "version.dll is missing from $here. Extract the whole zip first." }

Write-Progress -Activity $act -Status 'Finding Dawn of War IV' -PercentComplete 30
if (-not $GamePath) { $GamePath = Find-Game }
if (-not $GamePath -or -not (Test-Path (Join-Path $GamePath 'DawnOfWar4.exe'))) {
    throw "Dawn of War IV not found. Run again with: .\install.ps1 -GamePath 'X:\SteamLibrary\steamapps\common\DawnOfWar4\DawnOfWar4'"
}
Write-Host "Game folder: $GamePath"

Write-Progress -Activity $act -Status 'Checking game version' -PercentComplete 50
if (-not (Select-String -Path (Join-Path $GamePath 'UnityPlayer.dll') -Pattern '6000.3.23f1' -SimpleMatch -Encoding ascii -Quiet)) {
    Write-Warning "This game build is not on Unity 6000.3.23f1. The fix will install, but it will switch itself off (see dow4-dx12fix.log)."
}

Write-Progress -Activity $act -Status 'Checking for other mods' -PercentComplete 70
$target = Join-Path $GamePath 'version.dll'
if ((Test-Path $target) -and -not (Select-String -Path $target -Pattern 'DOW4 DX12 fix' -Encoding ascii -Quiet)) {
    throw "$target belongs to another mod. Not overwriting it. Remove that mod first."
}

Write-Progress -Activity $act -Status 'Copying version.dll' -PercentComplete 90
Copy-Item $dll $target -Force
Write-Progress -Activity $act -Completed

$opts = '-force-d3d12'
try { Set-Clipboard $opts; $clip = ' (already copied to your clipboard)' } catch { $clip = '' }
Write-Host ''
Write-Host 'Installed. One step left:' -ForegroundColor Green
Write-Host "  Steam > Library > right-click Dawn of War IV > Properties > General > Launch Options"
Write-Host "  Paste this$clip :  $opts"
Write-Host ''
Write-Host "After the first launch, $GamePath\dow4-dx12fix.log should say: fix is active"
