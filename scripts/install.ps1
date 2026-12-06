# IXC Streamer installer (IXC Music + IXC ChatBox). Per user - NO admin rights needed. Used by IXC-Setup.exe and Install.bat.
#   detect system -> stop old IXC -> back up your settings -> install the new version next to the old one -> switch over ->
#   start IXC -> turn on OBS's WebSocket + add IXC's panels (when OBS is closed) -> health check -> roll back if IXC won't start.
# Copyright (c) 2026 Ishan (InFerNoxC) - MIT License
#   .\scripts\install.ps1                 install / update / repair
#   .\scripts\install.ps1 -NoObs          don't touch OBS's settings          -NoStartup   don't start IXC with Windows
#   .\scripts\install.ps1 -StreamerBot    optional: install into "C:\Stream Files" and also set up Streamer.bot
#   .\scripts\install.ps1 -Plugins all    optional: also install OBS plugins (or a list of ids, see install-obs-plugins.ps1)
#   .\scripts\install.ps1 -NoStart        install only                         -Report <file>  write the result as JSON (for the setup program)
param([switch]$NoObs, [switch]$NoStartup, [switch]$NoStart, [switch]$Desktop, [switch]$StreamerBot, [string]$StreamRoot = '', [string]$Plugins = '', [string]$Report = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path (Split-Path $MyInvocation.MyCommand.Path)
. (Join-Path $repo 'scripts\ixc-home.ps1')
$classic = Get-IxcClassicHome; $old = Get-IxcHome; $dest = $old
if ($StreamerBot -and $old -eq $classic) { if (-not $StreamRoot) { $StreamRoot = "$env:SystemDrive\Stream Files" }; $dest = Join-Path $StreamRoot 'IXC Streamer' }
$moving = $dest -ne $old
$app = Join-Path $dest 'app'; $new = "$app.new"; $prev = "$app.prev"
$version = if (Test-Path "$repo\VERSION") { (Get-Content "$repo\VERSION" -TotalCount 1).Trim() } else { '0.0.0' }
$steps = New-Object System.Collections.ArrayList; $warnings = New-Object System.Collections.ArrayList
function Step($t) { [void]$steps.Add($t); Write-Host "  $t" }
function Warn($t) { [void]$warnings.Add($t); Write-Host "  ! $t" -ForegroundColor Yellow }
function Finish($ok, $msg) {
  if ($Report) { [IO.File]::WriteAllText($Report, (@{ ok = $ok; message = $msg; version = $version; steps = @($steps); warnings = @($warnings) } | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding $false)) }
  if ($ok) { Write-Host "`n  $msg" -ForegroundColor Green; exit 0 } else { Write-Host "`n  $msg" -ForegroundColor Red; exit 1 } }
trap { Finish $false ("Installation failed: " + $_.Exception.Message) }
Write-Host "Installing IXC $version into $dest" -ForegroundColor Red

# 1. this PC
if ($PSVersionTable.PSVersion.Major -lt 5) { throw 'Windows PowerShell 5.1 is required (built into Windows 10 and 11).' }
$net = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' -EA SilentlyContinue).Release
if (-not $net -or $net -lt 528040) { throw '.NET Framework 4.8 is missing. Run Windows Update (it is part of Windows 10 version 1903 and newer, and Windows 11), then install again.' }
Step ("Windows " + [Environment]::OSVersion.Version + ", .NET Framework 4.8 ok")
$obsRunning = [bool](Get-Process obs64, obs -EA SilentlyContinue)
$obsUsed = Test-Path (Join-Path $env:APPDATA 'obs-studio')
Step ("OBS Studio: " + $(if ($obsRunning) { 'open' } elseif ($obsUsed) { 'found' } else { 'not found (install it from obsproject.com - IXC sets itself up when OBS is there)' }))
if (Get-Process 'Streamer.bot' -EA SilentlyContinue) { Step 'Streamer.bot: running (optional - IXC uses it when it is there)' }

# 2. stop the running IXC (it saves your settings and queue first) and older versions' helpers
function Stop-IxcIn($folder) {
  if (Test-Path "$folder\app\stop.ps1") { & powershell -NoProfile -ExecutionPolicy Bypass -File "$folder\app\stop.ps1" | Out-Null }
  Get-CimInstance Win32_Process -Filter "Name='ixc-core.exe' OR Name='cloudflared.exe'" | ? { $_.ExecutablePath -and $_.ExecutablePath.StartsWith("$folder\", [StringComparison]::OrdinalIgnoreCase) } | % { Stop-Process -Id $_.ProcessId -Force -EA SilentlyContinue } }
if ($moving) {
  if ((Test-Path -LiteralPath $dest) -and @(Get-ChildItem -LiteralPath $dest -Force).Count -and -not (Test-Path -LiteralPath "$dest\ixc.home")) { throw "$dest already has other files in it - move them away, then install again." }
  $newRoot = -not (Test-Path -LiteralPath $StreamRoot); $newDest = -not (Test-Path -LiteralPath $dest)
  New-Item -ItemType Directory -Force $dest | Out-Null
  if ($newRoot) { Protect-IxcFolder $StreamRoot }
  if ($newDest) { Protect-IxcFolder $dest }
  [IO.File]::WriteAllText("$dest\ixc.home", "IXC keeps its settings in this folder.`r`n")
  Stop-IxcIn $old }
New-Item -ItemType Directory -Force $dest | Out-Null
Stop-IxcIn $dest
Start-Sleep -Milliseconds 500
# moving to the new folder: copy settings, sign-ins, queue and backups. The old copies stay where they are.
if ($moving -and (Test-Path "$old\config.json") -and -not (Test-Path "$dest\config.json")) {
  Get-ChildItem -LiteralPath $old -Force | ? { @('app', 'app.prev', 'app.new', 'app.failed', 'setup', 'bin', 'updates', 'home.txt', 'ixc.home') -notcontains $_.Name } | % { Copy-Item -LiteralPath $_.FullName -Destination $dest -Recurse -Force }
  Step "copied your settings into $dest" }

# 3. back up your settings, sign-ins, phones and queue
$bk = Join-Path $dest 'backups'; New-Item -ItemType Directory -Force $bk | Out-Null
$have = @('config.json', 'secrets.dat', 'music.json') | % { Join-Path $dest $_ } | ? { Test-Path $_ }
if ($have) { Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip = Join-Path $bk ("{0}_before-install-{1}.zip" -f (Get-Date -f 'yyyy-MM-dd_HH-mm-ss'), $version)
  $z = [IO.Compression.ZipFile]::Open($zip, 'Create'); foreach ($f in $have) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $f, (Split-Path $f -Leaf)) }; $z.Dispose(); Step "backed up your settings ($(Split-Path $zip -Leaf))" }

# 4. install the new files next to the old ones, then switch over (the old version stays until the new one starts)
if (Test-Path $new) { Remove-Item -LiteralPath $new -Recurse -Force }
New-Item -ItemType Directory -Force "$new\core", "$new\scripts" | Out-Null
foreach ($d in 'chat', 'music', 'app', 'overlay') { if (Test-Path "$repo\src\$d") { Copy-Item "$repo\src\$d" "$new\$d" -Recurse } }
Copy-Item "$repo\src\core\*" "$new\core\" -Recurse
Set-Content "$new\core\VERSION" $version
Copy-Item "$repo\src\start.ps1", "$repo\src\stop.ps1" $new
Get-ChildItem "$repo\scripts" -Filter *.ps1 | Copy-Item -Destination "$new\scripts\"
if ($dest -ne $classic -and -not (Test-Path -LiteralPath "$dest\ixc.home")) { [IO.File]::WriteAllText("$dest\ixc.home", "IXC keeps its settings in this folder.`r`n") }
Get-ChildItem $new -Recurse -File | Unblock-File -EA SilentlyContinue   # files from a downloaded zip are marked "from the internet"
if (-not (Test-Path "$new\core\ixc-core.exe")) {   # installing from source: build it with the compiler that ships with Windows
  & powershell -NoProfile -ExecutionPolicy Bypass -File "$new\core\build-core.ps1" -Out "$new\core\ixc-core.exe" | Out-Null
  if ($LASTEXITCODE -or -not (Test-Path "$new\core\ixc-core.exe")) { throw 'IXC could not be built on this PC - see docs/TROUBLESHOOTING.md' } }
Get-ChildItem "$new\core" -Filter *.cs | Remove-Item -Force -EA SilentlyContinue   # sources are not needed to run
if (Test-Path $prev) { Remove-Item -LiteralPath $prev -Recurse -Force -EA SilentlyContinue }
if (Test-Path $app) { for ($i = 0; $i -lt 20; $i++) { try { Rename-Item -LiteralPath $app -NewName (Split-Path $prev -Leaf) -ErrorAction Stop; break } catch { Start-Sleep -Milliseconds 500 } }; if (Test-Path $app) { throw 'the old IXC is still running and could not be replaced. Restart the PC and install again.' } }
Rename-Item -LiteralPath $new -NewName (Split-Path $app -Leaf)
foreach ($old in "$dest\bin") { if (Test-Path $old) { Remove-Item -LiteralPath $old -Recurse -Force -EA SilentlyContinue } }   # v2's downloaded cloudflared is no longer used
Step "installed IXC $version"

# 5. start with Windows (Task Scheduler, this user only; no PowerShell window) + Start menu
$exe = Join-Path $app 'core\ixc-core.exe'
function Register-Startup($exe) {
  Unregister-ScheduledTask -TaskName 'IXC for OBS' -Confirm:$false -EA SilentlyContinue
  $startupLnk = "$([Environment]::GetFolderPath('Startup'))\IXC for OBS.lnk"; if (Test-Path $startupLnk) { Remove-Item -LiteralPath $startupLnk -Force }
  if (-not $NoStartup) {
    # --background: at sign-in only the tray starts; IXC itself starts when OBS opens (unless 'Start and stop with OBS' is off)
    $act = New-ScheduledTaskAction -Execute $exe -Argument '--background' -WorkingDirectory (Split-Path $exe)
    $trg = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"; $trg.Delay = 'PT10S'
    $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
    try { Register-ScheduledTask -TaskName 'IXC for OBS' -Action $act -Trigger $trg -Settings $set -Principal (New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited) -Force | Out-Null; Step 'starts with Windows' }
    catch { $sc = $ws.CreateShortcut($startupLnk); $sc.TargetPath = $exe; $sc.Arguments = '--background'; $sc.WorkingDirectory = (Split-Path $exe); $sc.Save(); Step 'starts with Windows (Startup folder)' } }
}
$ws = New-Object -ComObject WScript.Shell
Register-Startup $exe
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'IXC for OBS'
if (Test-Path $menu) { Remove-Item -LiteralPath $menu -Recurse -Force }
New-Item -ItemType Directory -Force $menu | Out-Null
function Link($path, $target, $arguments, $icon) { $s = $ws.CreateShortcut($path); $s.TargetPath = $target; if ($arguments) { $s.Arguments = $arguments }; $s.WorkingDirectory = (Split-Path $exe); $s.IconLocation = $(if ($icon) { $icon } else { "$exe,0" }); $s.Save() }
Link "$menu\IXC.lnk" $exe '' ''
Link "$menu\Uninstall IXC.lnk" 'powershell.exe' "-NoProfile -ExecutionPolicy Bypass -File `"$app\scripts\uninstall.ps1`"" 'imageres.dll,89'
if ($Desktop) { Link "$([Environment]::GetFolderPath('Desktop'))\IXC.lnk" $exe '' '' }
Step 'Start menu: IXC'

# 6. start IXC and check that it answers; if it doesn't, go back to the previous version
$cfgFile = Join-Path $dest 'config.json'
$port = try { (Get-Content -Raw $cfgFile | ConvertFrom-Json).helper.port } catch { $null }; if (-not $port) { $port = 8767 }
function Ping { try { $r = Invoke-RestMethod "http://127.0.0.1:$port/api/ping" -TimeoutSec 2; return $r.app -eq 'ixc-core' } catch { return $false } }
if (-not $NoStart) {
  Start-Process $exe -WorkingDirectory (Split-Path $exe)
  # The first start of a new ixc-core.exe can take a while (antivirus scans it), so wait as long as IXC is still running (up to 90 s),
  # and give up early only when it has exited. Otherwise a slow first start would count as failed - and an update would be rolled back.
  function Alive { @(Get-CimInstance Win32_Process -Filter "Name='ixc-core.exe'" | ? { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($dest, [StringComparison]::OrdinalIgnoreCase) }).Count -gt 0 }
  $ok = $false; $since = Get-Date; $gone = 0
  while (-not $ok -and ((Get-Date) - $since).TotalSeconds -lt 90) {
    Start-Sleep -Milliseconds 500; $ok = Ping
    if (-not $ok) { try { $port = (Get-Content -Raw $cfgFile | ConvertFrom-Json).helper.port } catch { }; if (-not $port) { $port = 8767 }
      if (Alive) { $gone = 0 } elseif (++$gone -ge 10) { break } } }   # not running for 5 s: it stopped, don't wait any longer
  if (-not $ok) {
    $log = Join-Path $dest 'logs\app.log'; if (Test-Path $log) { Write-Host '  last lines of the IXC log:'; Get-Content $log -Tail 15 | % { Write-Host "    $_" } }
    if ($moving -and (Test-Path "$old\app\core\ixc-core.exe")) {
      Stop-IxcIn $dest; Register-Startup "$old\app\core\ixc-core.exe"; Start-Process "$old\app\core\ixc-core.exe"
      throw "IXC didn't start in $dest, so your previous copy was started again. See $log" }
    if (Test-Path $prev) {
      Get-CimInstance Win32_Process -Filter "Name='ixc-core.exe'" | ? { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($dest, [StringComparison]::OrdinalIgnoreCase) } | % { Stop-Process -Id $_.ProcessId -Force -EA SilentlyContinue }
      Start-Sleep -Milliseconds 800; Rename-Item -LiteralPath $app -NewName 'app.failed'; Rename-Item -LiteralPath $prev -NewName (Split-Path $app -Leaf); Start-Process (Join-Path $app 'core\ixc-core.exe')
      Remove-Item -LiteralPath "$dest\app.failed" -Recurse -Force -EA SilentlyContinue
      throw "the new version didn't start, so the previous version was put back. Please send IXC > System check > Export diagnostics to support." }
    throw "IXC didn't start. See $dest\logs\app.log" }
  Step "IXC is running (http://localhost:$port)"
  # 7. OBS: turn on its WebSocket server and add IXC's panels - only while OBS is closed (OBS rewrites its settings when it exits)
  if (-not $NoObs) {
    if ($obsRunning) { Warn 'OBS is open: IXC finishes the OBS setup by itself - or close OBS and run IXC > System check.' }
    elseif (-not $obsUsed) { Warn 'Open OBS once after installing it - IXC then sets itself up (IXC > System check).' }
    else { foreach ($a in 'obs.websocket', 'obs.docks') { try { $r = Invoke-RestMethod -Method Post "http://127.0.0.1:$port/api/repair" -Body (@{ action = $a } | ConvertTo-Json) -ContentType 'application/json' -TimeoutSec 15; if ($r.ok) { Step $r.message } else { Warn $r.error } } catch { Warn "OBS step ${a}: $($_.Exception.Message)" } } } }
}
if ($dest -ne $classic) { New-Item -ItemType Directory -Force $classic | Out-Null; [IO.File]::WriteAllText("$classic\home.txt", $dest) }
if ($moving -and (Test-Path "$old\app")) { Remove-Item -LiteralPath "$old\app" -Recurse -Force -EA SilentlyContinue }   # old program files only; old settings stay
# 8. optional: Streamer.bot, next to IXC. A problem here never undoes the IXC installation.
if ($StreamerBot) {
  try {
    $sbTarget = Join-Path (Split-Path $dest) 'Streamer.bot'; $newSb = -not (Test-Path -LiteralPath $sbTarget)
    $known = ''; try { $known = "$((Get-Content -Raw -LiteralPath "$dest\config.json" | ConvertFrom-Json).platforms.streamerbot.exePath)" } catch { }
    $sb = & "$app\scripts\setup-streamerbot.ps1" -Target $sbTarget -Known $known
    if ($newSb -and (Test-Path -LiteralPath $sbTarget)) { Protect-IxcFolder $sbTarget }
    foreach ($n in $sb.notes) { [void]$steps.Add($n) }
    switch ($sb.websocket) {
      'close-it-first'  { Warn 'Streamer.bot is open: close it (File > Exit), then run this setup again with Streamer.bot ticked.' }
      'needs-first-run' { Warn 'Streamer.bot has not saved its settings yet: open it once, close it (File > Exit), then run this setup again.' }
      'unknown-format'  { Warn "Streamer.bot's settings look different from what IXC knows, so they were not changed. Follow docs\FIRST-TIME-SETUP.md part 3.6." } }
    if ($NoStart) { Warn 'IXC was not started, so it is not linked to Streamer.bot yet.' }
    else {
      $body = @{ exePath = $sb.exe; launch = 'withIxc'; mode = 'auto' } | ConvertTo-Json
      [void](Invoke-RestMethod -Method Post "http://127.0.0.1:$port/api/streamerbot/config" -Body $body -ContentType 'application/json' -TimeoutSec 15)
      if ($sb.websocket -eq 'ready') {
        try { [void](Invoke-RestMethod -Method Post "http://127.0.0.1:$port/api/streamerbot/start" -Body '{}' -ContentType 'application/json' -TimeoutSec 20) } catch { }
        $t = $null; for ($i = 0; $i -lt 15; $i++) { Start-Sleep -Seconds 2; try { $t = Invoke-RestMethod -Method Post "http://127.0.0.1:$port/api/streamerbot/test" -Body '{}' -ContentType 'application/json' -TimeoutSec 15 } catch { }; if ($t -and $t.ok) { break } }
        if ($t -and $t.ok) { Step 'IXC is connected to Streamer.bot (tested)' } else { Warn "IXC could not confirm the Streamer.bot connection yet: $(if ($t) { $t.error }) Check IXC > Streamer.bot > Test connection." } } }
    switch ($sb.obs) {
      'added'       { Step 'OBS is added to Streamer.bot (it connects when both are open)' }
      'already-set' { Step 'Streamer.bot already has an OBS connection - left as it is' }
      default       { Warn 'Add OBS inside Streamer.bot yourself: Stream Apps > OBS (docs\FIRST-TIME-SETUP.md part 3.5).' } }
    Warn 'Still to do by hand in Streamer.bot: sign in on Platforms (docs\FIRST-TIME-SETUP.md part 3.2).'
  } catch { Warn "Streamer.bot setup did not finish: $($_.Exception.Message) IXC itself is installed and works without it." } }
# 9. optional: OBS plugins from their authors. A problem here never undoes the IXC installation.
if ($Plugins) {
  try {
    $pl = & "$app\scripts\install-obs-plugins.ps1" -Plugins $Plugins
    foreach ($n in $pl.notes) { if ($n -match 'was not installed|were not installed|unknown plugin') { Warn $n } else { [void]$steps.Add($n) } }
    if ($pl.installed.Count) { Step $(if ($obsRunning) { 'Close and reopen OBS to load the new plugins' } else { 'The new plugins load the next time OBS starts' }) }
  } catch { Warn "OBS plugin setup did not finish: $($_.Exception.Message) IXC itself is installed and works without them." } }
if (Test-Path $prev) { Remove-Item -LiteralPath $prev -Recurse -Force -EA SilentlyContinue }
Finish $true "IXC $version is installed. Open it from the tray (bottom right) or the Start menu."
