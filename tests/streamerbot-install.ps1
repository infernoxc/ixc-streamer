# The real setup program with Streamer.bot ticked, on a THROW-AWAY Windows (CI runner, VM, Windows Sandbox). It installs, closes
# Streamer.bot by force and uninstalls, so it refuses to run on a PC that already has IXC or a "Stream Files" folder.
#   powershell -ExecutionPolicy Bypass -File tests\streamerbot-install.ps1 -Setup <IXC-Setup.exe> -DisposablePc [-Out <folder>]
# Copyright (c) 2026 Ishan (InFerNoxC) - MIT License
param([Parameter(Mandatory = $true)][string]$Setup, [switch]$DisposablePc, [string]$Out = '')
$ErrorActionPreference = 'Stop'
if (-not $DisposablePc) { throw 'only for a throw-away Windows: add -DisposablePc' }
$repo = Split-Path (Split-Path $MyInvocation.MyCommand.Path)
$classic = Join-Path $env:LOCALAPPDATA 'IXC-OBS'; $root = "$env:SystemDrive\Stream Files"; $ixc = "$root\IXC Streamer"; $sbDir = "$root\Streamer.bot"
if ((Test-Path "$classic\app") -or (Test-Path "$classic\home.txt") -or (Test-Path $root)) { throw 'this PC already has IXC or a Stream Files folder - nothing was done' }
if (-not $Out) { $Out = Join-Path $env:TEMP 'ixc-sb-install' }; New-Item -ItemType Directory -Force $Out | Out-Null
$script:fail = 0; $script:pass = 0
function Check($name, [scriptblock]$test) {
  try { if ((& $test) -eq $false) { throw 'returned false' }; Write-Host "  PASS  $name" -ForegroundColor Green; $script:pass++ }
  catch { Write-Host "  FAIL  $name : $($_.Exception.Message)" -ForegroundColor Red; $script:fail++ } }
function Up { try { (Invoke-WebRequest -UseBasicParsing 'http://127.0.0.1:8767/api/ping' -TimeoutSec 5).StatusCode -eq 200 } catch { $false } }
function WaitFor([scriptblock]$c, $sec) { for ($i = 0; $i -lt $sec; $i++) { if (& $c) { return $true }; Start-Sleep -Seconds 1 }; $false }
function RunSetup($exe, $argList) { $p = Start-Process $exe -ArgumentList $argList -PassThru; if (-not $p.WaitForExit(600000)) { $p.Kill(); throw 'setup did not finish within 10 minutes' }; $p.ExitCode }
function StopSb { Get-Process -Name 'Streamer.bot' -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 3 }
# IXC keeps Streamer.bot running ("start with IXC"), so IXC has to be stopped while the test works on Streamer.bot's own files
function StopIxc { Get-CimInstance Win32_Process -Filter "Name='ixc-core.exe'" | ? { $_.ExecutablePath -and $_.ExecutablePath.StartsWith("$ixc\", [StringComparison]::OrdinalIgnoreCase) } | % { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep -Seconds 2 }

Check 'IXC-Setup.exe /streamerbot=1 installs' { $code = RunSetup $Setup ('/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /streamerbot=1 /LOG="' + "$Out\setup.log" + '"'); if ($code) { throw "setup exit $code" }; $true }
Check 'IXC is in Stream Files and answers' { (Test-Path "$ixc\app\core\ixc-core.exe") -and (Test-Path "$ixc\ixc.home") -and (WaitFor { Up } 90) }
Check 'settings live in Stream Files' { (Test-Path "$ixc\config.json") -and ((Get-Content -Raw "$classic\home.txt").Trim() -eq $ixc) }
Check 'Streamer.bot is next to it' { (Test-Path "$sbDir\Streamer.bot.exe") -and (Test-Path "$sbDir\installed-by-ixc.txt") }
Check 'IXC knows where Streamer.bot is' { (Invoke-RestMethod 'http://127.0.0.1:8767/api/settings').values.'platforms.streamerbot.exePath' -eq "$sbDir\Streamer.bot.exe" }

# what the real Streamer.bot does with a fresh copy on this machine
StopIxc; StopSb
if (-not (Test-Path "$sbDir\data\settings.json")) {
  $p = Start-Process "$sbDir\Streamer.bot.exe" -WorkingDirectory $sbDir -PassThru; [void](WaitFor { Test-Path "$sbDir\data\settings.json" } 90); Start-Sleep 10
  if (-not $p.HasExited) { [void]$p.CloseMainWindow(); [void]$p.WaitForExit(30000) }; StopSb }
Check 'the real Streamer.bot created its settings' { Test-Path "$sbDir\data\settings.json" }
Check 'its WebSocket settings are switched on by the setup script' { $r = & "$ixc\app\scripts\setup-streamerbot.ps1" -Target $sbDir -NoLaunch; Write-Host "    result: $($r.websocket)"; $r.websocket -eq 'ready' }
try { & "$repo\scripts\sb-capture.ps1" -Folder $sbDir -Out "$Out\streamerbot-structure.txt"; Get-Content "$Out\streamerbot-structure.txt" | Select-Object -First 80 } catch { Write-Host "    capture: $($_.Exception.Message)" }
Start-Process "$ixc\app\core\ixc-core.exe" | Out-Null; [void](WaitFor { Up } 90)   # IXC is back (and starts Streamer.bot itself)
if (-not (Get-Process -Name 'Streamer.bot' -ErrorAction SilentlyContinue)) { $sbProc = Start-Process "$sbDir\Streamer.bot.exe" -WorkingDirectory $sbDir -PassThru }
Check 'Streamer.bot keeps the settings and IXC connects to its WebSocket server' {
  $script:last = $null; $ok = WaitFor { try { $script:last = Invoke-RestMethod -Method Post 'http://127.0.0.1:8767/api/streamerbot/test' -Body '{}' -ContentType 'application/json' -TimeoutSec 15 } catch { }; $script:last -and $script:last.ok } 90
  if (-not $ok) { throw "step $($script:last.step): $($script:last.error)" }; $true }
StopSb

Check 'uninstall removes IXC and leaves Streamer.bot' { $u = Get-ChildItem "$ixc\setup", "$classic\setup" -Filter 'unins*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1; if (-not $u) { throw 'no uninstaller found' }
  [void](RunSetup $u.FullName '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'); [void](WaitFor { -not (Test-Path "$ixc\app") } 90); Start-Sleep 3; -not (Test-Path "$ixc\app") -and (Test-Path "$sbDir\Streamer.bot.exe") }
Get-ChildItem "$ixc\logs" -Filter *.log -ErrorAction SilentlyContinue | Copy-Item -Destination $Out -Force
Write-Host "  $script:pass passed, $script:fail failed"
exit $script:fail
