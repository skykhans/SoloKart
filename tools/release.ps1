param(
    [string]$Godot = "Godot_v4.7.2-stable_win64_console.exe",
    [string]$Iscc = "ISCC.exe"
)
$ErrorActionPreference = "Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$version = & $Godot --version
if ($version -notlike '4.7.2.stable*') { throw "Godot 4.7.2 required" }
$null = Get-Command $Iscc
$tag = (Select-String -LiteralPath 'project.godot' -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value
$out = "releases/$tag"
New-Item -ItemType Directory -Force -Path '.godot',"$out/windows" | Out-Null
if (-not (Test-Path -LiteralPath 'releases/.gdignore')) { New-Item -ItemType File -Path 'releases/.gdignore' | Out-Null }
if (-not (Test-Path -LiteralPath '.godot/windows_release_x86_64.exe')) {
    Copy-Item -LiteralPath "$env:APPDATA/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe" -Destination '.godot'
}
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
node tests/accounts.mjs $Godot
if ($LASTEXITCODE) { throw 'Account integration failed' }
Invoke-KartCheck 'controls' @('--script','tests/controls.gd','--quit-after','60') 'CONTROLS PASS'
Invoke-KartCheck 'latency' @('--script','tests/latency.gd','--quit-after','60') 'LATENCY PASS'
Invoke-KartCheck 'physics' @('--script','tests/physics.gd') 'PHYSICS PASS'
foreach ($direction in 'forward','reverse') {
    Invoke-KartCheck "rivals_$direction" @('--script','tests/rivals.gd','--quit-after','20','--',"--$direction") 'RIVALS PASS'
}
Invoke-KartCheck 'profile' @('--script','tests/profile.gd','--quit-after','60') 'PROFILE PASS'
Invoke-KartCheck 'replay' @('--script','tests/replay.gd','--quit-after','60') 'REPLAY PASS'
Invoke-KartCheck 'flow' @('--script','tests/flow.gd','--quit-after','120') 'FLOW PASS'
Invoke-KartCheck 'academy' @('--script','tests/academy.gd','--quit-after','60') 'ACADEMY PASS'
Invoke-KartCheck 'visual' @('--script','tests/visual.gd','--quit-after','30') 'VISUAL PASS'
Invoke-KartCheck 'driver_rig' @('--script','tests/driver_rig.gd','--quit-after','30') 'DRIVER RIG PASS'
Invoke-KartCheck 'online' @('--script','tests/online.gd','--quit-after','10') 'ONLINE PASS'
Invoke-KartCheck 'lobby' @('--script','tests/lobby.gd','--quit-after','60') 'LOBBY PASS'
Invoke-KartCheck 'performance' @('--script','tests/performance.gd','--quit-after','60') 'PERFORMANCE PASS'
# Independent processes keep each route's simulation and log isolated.
$checks = 0..5 | ForEach-Object -Parallel {
    $route = $_
    foreach ($direction in 'forward','reverse') {
        $log = ".godot/grid_${route}_$direction.log"
        & $using:Godot --headless --path . --log-file $log --script tests/grid.gd -- $route "--$direction" | Out-Null
        $output = Get-Content -LiteralPath $log -Raw
        if ($LASTEXITCODE -ne 0 -or $output -match 'ERROR:' -or $output -notmatch 'DNFs: 0') { throw "Grid failed. See $log" }
        $log
    }
} -ThrottleLimit 6
if ($checks.Count -ne 12) { throw 'Incomplete grid tests' }
Compress-Archive -LiteralPath 'tools/accounts.mjs','tools/服务端部署.md' -DestinationPath "$out/SoloKart-$tag-accounts.zip" -Force
Invoke-KartCheck 'license' @('--script','tools/licenses.gd') 'Godot Engine'
Copy-Item -LiteralPath '.godot/licenses.txt' -Destination "$out/windows/第三方许可.txt"
python tools/windows_icon.py
if ($LASTEXITCODE) { throw 'Template branding failed' }
Invoke-KartCheck 'export' @('--export-release','Windows Desktop',"$out/windows/SoloKart.exe") 'savepack'
Copy-Item -LiteralPath 'tools/游玩说明.txt' -Destination "$out/windows/游玩说明.txt" -Force
$exe = (Resolve-Path -LiteralPath "$out/windows/SoloKart.exe").Path
python tools/windows_icon.py $exe
if ($LASTEXITCODE) { throw 'Release icon or version verification failed' }
$log = Join-Path $PWD '.godot/smoke.log'
$check = Start-Process -FilePath $exe -ArgumentList "--headless --quit-after 12 --verbose --log-file `"$log`" -- --offline" -WindowStyle Hidden -Wait -PassThru
if ($check.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|SCRIPT ERROR')) { throw 'Release smoke test failed' }
$serverLog = Join-Path $PWD '.godot/dedicated.log'
$server = Start-Process -FilePath $exe -ArgumentList "--headless --quit-after 12 --log-file `"$serverLog`" -- --server" -WindowStyle Hidden -Wait -PassThru
if ($server.ExitCode -ne 0 -or (Select-String -LiteralPath $serverLog -Pattern 'ERROR:|SCRIPT ERROR|leaked') -or -not (Select-String -LiteralPath $serverLog -Pattern 'SOLOKART SERVER READY')) { throw 'Server smoke test failed' }
$zip = "$out/SoloKart-$tag-win64.zip"
$files = $exe,"$out/windows/第三方许可.txt","$out/windows/游玩说明.txt"
Compress-Archive -LiteralPath $files -DestinationPath $zip -Force
$archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $zip).Path)
try {
    if (Compare-Object ($files | Split-Path -Leaf) $archive.Entries.Name) { throw "Incorrect ZIP contents" }
    foreach ($entry in $archive.Entries) {
        $stream = $entry.Open()
        try { $packed = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
        finally { $stream.Dispose() }
        if ($packed -ne (Get-FileHash -LiteralPath (Join-Path "$out/windows" $entry.Name)).Hash) {
            throw "Packed file mismatch: $($entry.Name)"
        }
    }
} finally { $archive.Dispose() }
& $Iscc /Qp "/DGameVersion=$tag" tools/SoloKart.iss
if ($LASTEXITCODE) { throw 'Windows installer build failed' }
Get-FileHash -LiteralPath $zip,"$out/SoloKart-$tag-win64-Setup.exe","$out/SoloKart-$tag-accounts.zip",$exe -Algorithm SHA256
