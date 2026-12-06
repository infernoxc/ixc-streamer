# Tests for scripts\setup-streamerbot.ps1 and scripts\sb-capture.ps1 with made-up Streamer.bot folders. Nothing is started or downloaded.
#   powershell -ExecutionPolicy Bypass -File tests\streamerbot-setup.test.ps1 [-RealZip <official Streamer.bot ZIP>]
param([string]$RealZip = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path (Split-Path $MyInvocation.MyCommand.Path)
$setup = Join-Path (Join-Path $repo 'scripts') 'setup-streamerbot.ps1'; $capture = Join-Path (Join-Path $repo 'scripts') 'sb-capture.ps1'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('ixc-sbt-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); New-Item -ItemType Directory $tmp | Out-Null
$script:pass = 0; $script:fail = 0
function Check($name, [scriptblock]$test) { try { if (& $test) { $script:pass++; Write-Host "  ok   $name" } else { $script:fail++; Write-Host "  FAIL $name" } } catch { $script:fail++; Write-Host "  FAIL $name : $($_.Exception.Message)" } }
Add-Type -AssemblyName System.IO.Compression.FileSystem
# Windows PowerShell has no JSON library of its own: the fake folders below borrow the one inside the official ZIP
if (-not ('Newtonsoft.Json.Linq.JObject' -as [type])) {
  if (-not $RealZip) { throw 'on Windows PowerShell run this with -RealZip <official Streamer.bot ZIP>' }
  $za = [IO.Compression.ZipFile]::OpenRead($RealZip)
  try { $ms = New-Object IO.MemoryStream; $s0 = ($za.Entries | Where-Object { $_.FullName -eq 'Newtonsoft.Json.dll' } | Select-Object -First 1).Open(); $s0.CopyTo($ms); $s0.Dispose(); [void][Reflection.Assembly]::Load($ms.ToArray()) } finally { $za.Dispose() } }
function New-FakeZip($name) { $d = Join-Path $tmp "$name-src"; New-Item -ItemType Directory $d | Out-Null; [IO.File]::WriteAllText((Join-Path $d 'Streamer.bot.exe'), 'fake')
  $z = Join-Path $tmp "$name.zip"; [IO.Compression.ZipFile]::CreateFromDirectory($d, $z); return $z }
function Run($target, $zip, $sha, $roots = @()) { & $setup -Target $target -Zip $zip -Sha256 $sha -SearchRoots $roots -NoLaunch }
function Write-Settings($dir, $text) { $d = Join-Path $dir 'data'; New-Item -ItemType Directory -Force $d | Out-Null; [IO.File]::WriteAllText((Join-Path $d 'settings.json'), $text); return (Join-Path $d 'settings.json') }
try {
  $zip = New-FakeZip 'sb'; $sha = (Get-FileHash $zip -Algorithm SHA256).Hash
  Check 'a wrong checksum installs nothing' { $t = Join-Path $tmp 'bad'; try { Run $t $zip ('0' * 64) | Out-Null; $false } catch { $_.Exception.Message -match 'checksum' -and -not (Test-Path $t) } }
  $t = Join-Path $tmp 'fresh'
  Check 'a new copy is unpacked and waits for its first run' { $r = Run $t $zip $sha; (Test-Path (Join-Path $t 'Streamer.bot.exe')) -and -not $r.reused -and $r.websocket -eq 'needs-first-run' }
  $json = '{"version":3,"big":9007199254740993,"when":"2026-10-01T10:00:00.1234567+05:30","other":{"keep":[1,2,{"x":1.50}]},"websockets":{"autoStart":false,"address":"0.0.0.0","port":8080,"endpoint":"/","enableAuth":false,"authPassword":""}}'
  $s = Write-Settings $t $json
  Check 'new copy: server on, this PC only, password added, everything else untouched, backup made' {
    $r = Run $t $zip $sha; $raw = [IO.File]::ReadAllText($s); $j = $raw | ConvertFrom-Json
    $r.websocket -eq 'ready' -and $j.websockets.autoStart -and $j.websockets.address -eq '127.0.0.1' -and $j.websockets.enableAuth -and $j.websockets.authPassword.Length -ge 20 -and
    $raw -match '9007199254740993' -and $raw -match '2026-10-01T10:00:00\.1234567\+05:30' -and $raw -match '1\.50' -and
    @(Get-ChildItem (Join-Path $t 'data') -Filter '*.bak').Count -eq 1 -and [IO.File]::ReadAllText((Get-ChildItem (Join-Path $t 'data') -Filter '*.bak')[0].FullName) -eq $json }
  Check 'running it again changes nothing' { $before = [IO.File]::ReadAllText($s); $r = Run $t $zip $sha; $r.reused -and $r.websocket -eq 'ready' -and [IO.File]::ReadAllText($s) -ceq $before -and @(Get-ChildItem (Join-Path $t 'data') -Filter '*.bak').Count -eq 1 }
  $root = Join-Path $tmp 'home'; $mine = Join-Path $root 'Streamer.bot-x64'; New-Item -ItemType Directory -Force $mine | Out-Null; [IO.File]::WriteAllText((Join-Path $mine 'Streamer.bot.exe'), 'theirs')
  $s2 = Write-Settings $mine '{"websockets":{"autoStart":false,"address":"127.0.0.1","port":9090,"endpoint":"/","enableAuth":false,"authPassword":"their-own"}}'
  Check 'an existing copy is reused: no second copy, port and password settings kept' {
    $t2 = Join-Path $tmp 'second'; $r = Run $t2 $zip $sha @($root); $j = Get-Content -Raw $s2 | ConvertFrom-Json
    $r.reused -and -not (Test-Path $t2) -and $j.websockets.autoStart -and $j.websockets.port -eq 9090 -and -not $j.websockets.enableAuth -and $j.websockets.authPassword -ceq 'their-own' }
  Check 'the copy IXC already uses is chosen, wherever it is' { $far = Join-Path $tmp 'far/OBS/Streamer.bot'; New-Item -ItemType Directory -Force $far | Out-Null; [IO.File]::WriteAllText((Join-Path $far 'Streamer.bot.exe'), 'known')
    $t5 = Join-Path $tmp 'fourth'; $r = & $setup -Target $t5 -Zip $zip -Sha256 $sha -SearchRoots @() -Known (Join-Path $far 'Streamer.bot.exe') -NoLaunch; $r.reused -and $r.exe -eq (Join-Path $far 'Streamer.bot.exe') -and -not (Test-Path $t5) }
  [IO.File]::WriteAllText($s2, '{"somethingElse":true}')
  Check 'unknown settings layout: nothing is changed' { $r = Run (Join-Path $tmp 'third') $zip $sha @($root); $r.websocket -eq 'unknown-format' -and [IO.File]::ReadAllText($s2) -ceq '{"somethingElse":true}' }
  Check 'a folder with other files is never overwritten' { $t3 = Join-Path $tmp 'occupied'; New-Item -ItemType Directory $t3 | Out-Null; [IO.File]::WriteAllText((Join-Path $t3 'notes.txt'), 'mine')
    try { Run $t3 $zip $sha | Out-Null; $false } catch { (Get-Content -Raw (Join-Path $t3 'notes.txt')) -eq 'mine' } }
  $obs = Join-Path $tmp 'obs.json'; [IO.File]::WriteAllText($obs, '{"server_password":"OBS-secret-123"}')
  [IO.File]::WriteAllText($s2, '{"token":"TOP-SECRET-TOKEN","user":"someone","obs":{"connections":[{"name":"My OBS","host":"127.0.0.1","port":4455,"password":"OBS-secret-123","autoConnect":true}]},"websockets":{"authPassword":"WS-secret-9","port":8080}}')
  Check 'capture shows the shape of the OBS settings and no secrets or names' { $out = Join-Path $tmp 'shape.txt'; & $capture -Folder $mine -Out $out -ObsConfig $obs; $x = Get-Content -Raw $out
    $x -match 'obs\.connections\[0\]\.port = 4455' -and $x -match 'password = <text: same as the OBS WebSocket password>' -and $x -match 'host = "127.0.0.1"' -and $x -notmatch 'OBS-secret|WS-secret|TOP-SECRET|someone|My OBS' }
  Check 'OBS is added only when Streamer.bot has no OBS connection' {
    $t6 = Join-Path $tmp 'withobs'; Run $t6 $zip $sha | Out-Null; Write-Settings $t6 $json | Out-Null; $of = Join-Path $t6 'data/obs.json'
    [IO.File]::WriteAllText($of, '{"version":1,"t":"2026-12-06T05:15:34.7714019+05:30","connections":[]}')
    [IO.File]::WriteAllText($obs, '{"server_enabled":true,"auth_required":true,"server_port":4460,"server_password":"OBS-secret-123"}')
    $r = & $setup -Target $t6 -SearchRoots @() -ObsConfig $obs -NoLaunch; $j = Get-Content -Raw $of | ConvertFrom-Json; $c = @($j.connections)[0]
    $first = $r.obs -eq 'added' -and @($j.connections).Count -eq 1 -and $c.host -eq '127.0.0.1' -and $c.port -eq 4460 -and $c.password -ceq 'OBS-secret-123' -and $c.autoConnect -and $c.default -and [IO.File]::ReadAllText($of) -match '2026-12-06T05:15:34\.7714019'
    $before = [IO.File]::ReadAllText($of); $r2 = & $setup -Target $t6 -SearchRoots @() -ObsConfig $obs -NoLaunch
    [IO.File]::WriteAllText($of, '{"version":9,"connections":[]}'); $r3 = & $setup -Target $t6 -SearchRoots @() -ObsConfig $obs -NoLaunch
    [IO.File]::WriteAllText($of, '{"version":1,"connections":[]}'); $r4 = & $setup -Target $t6 -SearchRoots @() -ObsConfig (Join-Path $tmp 'nothing.json') -NoLaunch
    $first -and $r2.obs -eq 'already-set' -and $r3.obs -eq 'unknown-format' -and $r4.obs -eq 'no-obs-websocket' -and [IO.File]::ReadAllText($of) -ceq '{"version":1,"connections":[]}' }
  if ($RealZip) {
    Check 'the official ZIP matches the pinned checksum and unpacks' { $t4 = Join-Path $tmp 'real'; $r = & $setup -Target $t4 -Zip $RealZip -SearchRoots @() -NoLaunch; (Test-Path (Join-Path $t4 'Streamer.bot.exe')) -and (Test-Path (Join-Path $t4 'Newtonsoft.Json.dll')) -and $r.websocket -eq 'needs-first-run' } }
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host "  $script:pass passed, $script:fail failed"
if ($script:fail) { exit 1 }
