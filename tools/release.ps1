param(
    [string]$Godot = "Godot_v4.7.2-stable_win64_console.exe",
    [ValidateSet('Windows','Web','All')][string]$Target = 'Windows'
)
$ErrorActionPreference = "Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$version = & $Godot --version
if ($version -notlike '4.7.2.stable*') { throw "Godot 4.7.2 required" }
New-Item -ItemType Directory -Force -Path '.godot','dist' | Out-Null
if (-not (Test-Path -LiteralPath 'dist/.gdignore')) { New-Item -ItemType File -Path 'dist/.gdignore' | Out-Null }
function Initialize-KartTarget([string]$Folder, [string]$Template) {
    New-Item -ItemType Directory -Force -Path "dist/$Folder" | Out-Null
    if (-not (Test-Path -LiteralPath ".godot/$Template")) {
        Copy-Item -LiteralPath "$env:APPDATA/Godot/export_templates/4.7.2.stable/$Template" -Destination ".godot/$Template"
    }
}
if ($Target -ne 'Web') { Initialize-KartTarget 'windows' 'windows_release_x86_64.exe' }
if ($Target -ne 'Windows') { Initialize-KartTarget 'web' 'web_nothreads_release.zip' }
function Invoke-KartCheck([string]$Name, [string[]]$Options, [string]$Marker) {
    $log = ".godot/$Name.log"
    & $Godot --headless --path . --log-file $log @Options
    $code = $LASTEXITCODE
    $output = Get-Content -LiteralPath $log -Raw
    if ($code -ne 0 -or $output -match 'SCRIPT ERROR|^ERROR:|\nERROR:' -or $output -notmatch $Marker) { throw "$Name failed. See $log" }
}
& $Godot --headless --script tools/branding.gd --quit-after 5
if ($LASTEXITCODE) { throw 'Brand artwork generation failed' }
& $Godot --headless --import
if ($LASTEXITCODE) { throw 'Asset import failed' }
Invoke-KartCheck 'controls' @('--script','tests/controls.gd','--quit-after','60') 'CONTROLS PASS'
Invoke-KartCheck 'latency' @('--script','tests/latency.gd','--quit-after','60') 'LATENCY PASS'
Invoke-KartCheck 'physics' @('--script','tests/physics.gd') 'PHYSICS PASS'
Invoke-KartCheck 'profile' @('--script','tests/profile.gd','--quit-after','60') 'PROFILE PASS'
Invoke-KartCheck 'replay' @('--script','tests/replay.gd','--quit-after','60') 'REPLAY PASS'
Invoke-KartCheck 'flow' @('--script','tests/flow.gd','--quit-after','120') 'FLOW PASS'
Invoke-KartCheck 'academy' @('--script','tests/academy.gd','--quit-after','60') 'ACADEMY PASS'
Invoke-KartCheck 'visual' @('--script','tests/visual.gd','--quit-after','30') 'VISUAL PASS'
Invoke-KartCheck 'driver_rig' @('--script','tests/driver_rig.gd','--quit-after','30') 'DRIVER RIG PASS'
Invoke-KartCheck 'online' @('--script','tests/online.gd','--quit-after','10') 'ONLINE PASS'
Invoke-KartCheck 'lobby' @('--script','tests/lobby.gd','--quit-after','60') 'LOBBY PASS'
Invoke-KartCheck 'lobby-ws' @('--script','tests/lobby.gd','--quit-after','60','--','--ws') 'WS LOBBY PASS'
Invoke-KartCheck 'performance' @('--script','tests/performance.gd','--quit-after','60') 'PERFORMANCE PASS'
Invoke-KartCheck 'grid' @('--script','tests/grid.gd') 'DNFs: 0'
$tag = (Select-String -LiteralPath 'project.godot' -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value
Invoke-KartCheck 'license' @('--script','tools/licenses.gd') 'Godot Engine'
if ($Target -ne 'Windows') {
    Invoke-KartCheck 'export-web' @('--export-release','Web','dist/web/index.html') 'savepack'
    Invoke-KartCheck 'dedicated-ws' @('--main-pack','dist/web/index.pck','--quit-after','12','--','--server','--ws') 'SOLOKART SERVER READY WS'
    Copy-Item -LiteralPath 'assets/fonts/OFL.txt','.godot/licenses.txt' -Destination 'dist/web'
    $webZip = "dist/SoloKart-$tag-web.zip"
    Compress-Archive -Path 'dist/web/index.*','dist/web/licenses.txt','dist/web/OFL.txt' -DestinationPath $webZip -Force
    Get-FileHash -LiteralPath $webZip -Algorithm SHA256
}
if ($Target -eq 'Web') { return }
Copy-Item -LiteralPath '.godot/licenses.txt' -Destination 'dist/windows/第三方许可.txt'
python tools/windows_icon.py
if ($LASTEXITCODE) { throw 'Template branding failed' }
Invoke-KartCheck 'export' @('--export-release','Windows Desktop','dist/windows/SoloKart.exe') 'savepack'
Copy-Item -LiteralPath 'docs/游玩说明.txt' -Destination 'dist/windows/游玩说明.txt' -Force
$exe = (Resolve-Path -LiteralPath 'dist/windows/SoloKart.exe').Path
python tools/windows_icon.py $exe
if ($LASTEXITCODE) { throw 'Release icon verification failed' }
$log = Join-Path $PWD '.godot/smoke.log'
$check = Start-Process -FilePath $exe -ArgumentList "--headless --quit-after 12 --verbose --log-file `"$log`"" -WindowStyle Hidden -Wait -PassThru
if ($check.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|SCRIPT ERROR')) { throw 'Release smoke test failed' }
$serverLog = Join-Path $PWD '.godot/dedicated.log'
$server = Start-Process -FilePath $exe -ArgumentList "--headless --quit-after 12 --log-file `"$serverLog`" -- --server" -WindowStyle Hidden -Wait -PassThru
if ($server.ExitCode -ne 0 -or (Select-String -LiteralPath $serverLog -Pattern 'ERROR:|SCRIPT ERROR|leaked') -or -not (Select-String -LiteralPath $serverLog -Pattern 'SOLOKART SERVER READY')) { throw 'Server smoke test failed' }
$zip = "dist/SoloKart-$tag-win64.zip"
Compress-Archive -LiteralPath $exe,'dist/windows/第三方许可.txt','dist/windows/游玩说明.txt' -DestinationPath $zip -Force
Get-FileHash -LiteralPath $zip -Algorithm SHA256
