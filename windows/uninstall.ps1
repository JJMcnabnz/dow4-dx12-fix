# DOW4 DX12 Fix uninstaller (Windows). Removes version.dll and its log, only if they belong to this fix.
# Run with uninstall.bat, or: Unblock-File .\uninstall.ps1; .\uninstall.ps1 [-GamePath "..."]
param([string]$GamePath)
$ErrorActionPreference = 'Stop'
$act = 'DOW4 DX12 Fix: uninstall'

Write-Progress -Activity $act -Status 'Finding Dawn of War IV' -PercentComplete 30
if (-not $GamePath) {
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    $libs = @($steam)
    $vdf = Join-Path "$steam" 'steamapps\libraryfolders.vdf'
    if ($steam -and (Test-Path $vdf)) {
        $libs += Select-String -Path $vdf -Pattern '"path"\s+"([^"]+)"' | ForEach-Object { $_.Matches[0].Groups[1].Value -replace '\\\\', '\' }
    }
    $GamePath = $libs | Where-Object { $_ } | ForEach-Object { Join-Path $_ 'steamapps\common\DawnOfWar4\DawnOfWar4' } |
        Where-Object { Test-Path (Join-Path $_ 'DawnOfWar4.exe') } | Select-Object -First 1
}
if (-not $GamePath) { throw "Dawn of War IV not found. Run again with -GamePath." }

Write-Progress -Activity $act -Status 'Removing files' -PercentComplete 70
$target = Join-Path $GamePath 'version.dll'
if (Test-Path $target) {
    if (-not (Select-String -Path $target -Pattern 'DOW4 DX12 fix' -Encoding ascii -Quiet)) { throw "$target belongs to another mod. Left in place." }
    Remove-Item $target
    Write-Host "Removed $target"
} else { Write-Host 'version.dll was not installed.' }
Remove-Item (Join-Path $GamePath 'dow4-dx12fix.log') -ErrorAction SilentlyContinue
Write-Progress -Activity $act -Completed

Write-Host ''
Write-Host 'Uninstalled. Last step:' -ForegroundColor Green
Write-Host '  Steam > Dawn of War IV > Properties > Launch Options: remove -force-d3d12'
