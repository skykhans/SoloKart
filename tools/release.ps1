param([string]$Godot = "Godot_v4.7.2-stable_win64_console.exe")
$ErrorActionPreference = "Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$version = & $Godot --version
if ($version -notlike '4.7.2.stable*') { throw "Godot 4.7.2 required" }
New-Item -ItemType Directory -Force -Path '.godot','dist/windows' | Out-Null
if (-not (Test-Path -LiteralPath 'dist/.gdignore')) { New-Item -ItemType File -Path 'dist/.gdignore' | Out-Null }
$template = '.godot/windows_release_x86_64.exe'
if (-not (Test-Path -LiteralPath $template)) {
    Copy-Item -LiteralPath "$env:APPDATA/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe" -Destination $template
}
function Invoke-KartCheck([string]$Name, [string[]]$Options, [string]$Marker) {
    $log = ".godot/$Name.log"
    & $Godot --headless --path . --log-file $log @Options
    $code = $LASTEXITCODE
    $output = Get-Content -LiteralPath $log -Raw
    if ($code -ne 0 -or $output -match 'SCRIPT ERROR|^ERROR:|\nERROR:' -or $output -notmatch $Marker) { throw "$Name failed. See $log" }
}
Invoke-KartCheck 'flow' @('--script','tests/flow.gd','--quit-after','120') 'FLOW PASS'
Invoke-KartCheck 'grid' @('--script','tests/grid.gd') 'DNFs: 0'
Invoke-KartCheck 'license' @('--script','tools/licenses.gd') 'Godot Engine'
Invoke-KartCheck 'export' @('--export-release','Windows Desktop','dist/windows/SoloKart.exe') 'savepack'
Copy-Item -LiteralPath 'docs/游玩说明.txt' -Destination 'dist/windows/游玩说明.txt' -Force
$exe = (Resolve-Path -LiteralPath 'dist/windows/SoloKart.exe').Path
$log = Join-Path $PWD '.godot/smoke.log'
$check = Start-Process -FilePath $exe -ArgumentList "--headless --quit-after 12 --verbose --log-file `"$log`"" -WindowStyle Hidden -Wait -PassThru
if ($check.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|SCRIPT ERROR')) { throw 'Release smoke test failed' }
$tag = (Select-String -LiteralPath 'project.godot' -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value
$zip = "dist/SoloKart-$tag-win64.zip"
Compress-Archive -LiteralPath $exe,'dist/windows/第三方许可.txt','dist/windows/游玩说明.txt' -DestinationPath $zip -Force
Get-FileHash -LiteralPath $zip -Algorithm SHA256
