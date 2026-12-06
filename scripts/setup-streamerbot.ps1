# Optional Streamer.bot setup: reuse the copy that is already on this PC, or download the official portable ZIP (version and checksum
# pinned below), switch on its WebSocket server so IXC can connect, and add OBS to it if it has no OBS connection yet. Settings are
# backed up before any change and only changed while Streamer.bot is closed. Platform sign-ins are NOT set up here.
# Returns one object: exe, reused, websocket (ready | needs-first-run | close-it-first | unknown-format),
# obs (added | already-set | no-obs-websocket | needs-first-run | close-it-first | unknown-format), notes.
# Copyright (c) 2026 Ishan (InFerNoxC) - MIT License
param(
  [Parameter(Mandatory = $true)][string]$Target,                     # folder for a new copy, e.g. C:\Stream Files\Streamer.bot
  [string]$Zip = '',                                                  # use this ZIP instead of downloading (still checksum-checked)
  [string]$Url = 'https://streamer.bot/api/releases/streamer.bot/1.0.7/download',
  [string]$Sha256 = '47A4E56F7A8A3E5F09EC16A5BA14C50E034DD98D67D2DC1EC89A671994C1F5C5',   # same value as the official winget manifest
  [string[]]$SearchRoots = $null,                                     # where to look for an existing copy
  [string]$Known = '',                                                 # the Streamer.bot.exe IXC is already set to use
  [string]$ObsConfig = 'auto',                                        # OBS's WebSocket settings (to add OBS to Streamer.bot)
  [switch]$NoLaunch, [int]$FirstRunSeconds = 45)
$ErrorActionPreference = 'Stop'
$notes = New-Object System.Collections.ArrayList
function Note($t) { [void]$notes.Add($t); Write-Host "  $t" }
$exeName = 'Streamer.bot.exe'
$ownMarker = 'installed-by-ixc.txt'

function Get-SbProcess($exe) { @(Get-Process -Name 'Streamer.bot' -ErrorAction SilentlyContinue | Where-Object { -not $exe -or $_.Path -eq $exe }) }

function Search-Folders($roots) {
  foreach ($r in $roots) { if ($r -and (Test-Path -LiteralPath $r -ErrorAction SilentlyContinue)) {
      Get-ChildItem -LiteralPath $r -Directory -Filter '*treamer*bot*' -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName $exeName } | Where-Object { Test-Path -LiteralPath $_ } } } }

function Find-Existing {
  foreach ($p in Get-SbProcess $null) { if ($p.Path -and (Test-Path -LiteralPath $p.Path)) { return $p.Path } }
  if ($Known -and (Split-Path $Known -Leaf) -eq $exeName -and (Test-Path -LiteralPath $Known)) { return $Known }
  $own = Join-Path $Target $exeName; if (Test-Path -LiteralPath $own) { return $own }
  $roots = $SearchRoots
  if ($null -eq $roots) {
    $userHome = [Environment]::GetFolderPath('UserProfile')
    $roots = @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments'), (Join-Path $userHome 'Downloads'), $userHome, "$env:SystemDrive\") }
  $found = Search-Folders $roots
  # not in the usual places: every internal drive, one folder deep too (D:\Streamer.bot, D:\OBS\Streamer.bot)
  if (-not $found -and $null -eq $SearchRoots) {
    $drives = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.Name })
    $found = Search-Folders ($drives + @($drives | ForEach-Object { Get-ChildItem -LiteralPath $_ -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName } })) }
  # several copies: the one whose settings were used last
  return $found | Sort-Object { $s = Join-Path (Split-Path $_) 'data/settings.json'; if (Test-Path -LiteralPath $s) { (Get-Item -LiteralPath $s).LastWriteTimeUtc } else { [datetime]::MinValue } } -Descending | Select-Object -First 1 }

function Install-Fresh {
  if ((Test-Path -LiteralPath $Target) -and @(Get-ChildItem -LiteralPath $Target -Force).Count) { throw "$Target already has files but no $exeName - nothing was changed" }
  $tmp = $Zip
  if (-not $tmp) {
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('streamerbot-' + [guid]::NewGuid().ToString('N') + '.zip')
    Note 'downloading Streamer.bot from streamer.bot (about 28 MB)'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $Url -OutFile $tmp -UseBasicParsing -TimeoutSec 600 }
  try {
    $hash = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash
    if ($hash -ne $Sha256) { throw 'the Streamer.bot download does not match its checksum - nothing was installed' }
    $new = "$Target.new"; if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($tmp, $new)
    if (-not (Test-Path -LiteralPath (Join-Path $new $exeName))) { throw "the ZIP has no $exeName" }
    [IO.File]::WriteAllText((Join-Path $new $ownMarker), "Installed by IXC Streamer setup.`r`n")
    if (Test-Path -LiteralPath $Target) { Remove-Item -LiteralPath $Target -Force }   # empty, checked above
    Move-Item -LiteralPath $new -Destination $Target
    try { Get-ChildItem -LiteralPath $Target -Recurse -File | Unblock-File -ErrorAction Stop } catch { }   # clears the "from the internet" mark
    Note "installed Streamer.bot into $Target"
  } finally { if (-not $Zip) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue } }
  return (Join-Path $Target $exeName) }

# Closing Streamer.bot asks "Are you sure?". It is answered only for the copy this setup installed and has just started itself.
function Confirm-Close($process) {
  try {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $A = [Windows.Automation.AutomationElement]
    $mine = New-Object Windows.Automation.PropertyCondition($A::ProcessIdProperty, [int]$process.Id)
    foreach ($w in $A::RootElement.FindAll([Windows.Automation.TreeScope]::Children, $mine)) {
      foreach ($d in $w.FindAll([Windows.Automation.TreeScope]::Subtree, (New-Object Windows.Automation.PropertyCondition($A::ControlTypeProperty, [Windows.Automation.ControlType]::Window)))) {
        if ($d.Current.Name -notlike 'Close Streamer.bot*') { continue }
        $yes = $d.FindFirst([Windows.Automation.TreeScope]::Descendants, (New-Object Windows.Automation.PropertyCondition($A::AutomationIdProperty, 'OkButton')))
        if ($yes) { $yes.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke() } } }
  } catch { } }

# A new copy has no settings yet: Streamer.bot writes them itself, completely only when it closes. It is asked to close normally
# and is never killed.
function Invoke-FirstRun($exe, $settings, [bool]$ours) {
  Note 'starting Streamer.bot once so it creates its settings (answer any window it shows)'
  $p = Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe) -PassThru
  for ($i = 0; $i -lt $FirstRunSeconds -and -not $p.HasExited -and -not ((Test-Path -LiteralPath $settings) -and $p.MainWindowHandle -ne [IntPtr]::Zero); $i++) { Start-Sleep -Seconds 1; $p.Refresh() }
  if (-not $p.HasExited) {
    Start-Sleep -Seconds 8; $p.Refresh(); [void]$p.CloseMainWindow()
    for ($i = 0; $i -lt 30 -and -not $p.WaitForExit(1000); $i++) { if ($ours) { Confirm-Close $p } } } }

function Import-Json($file) {
  if (-not ('Newtonsoft.Json.Linq.JObject' -as [type])) { [void][Reflection.Assembly]::Load([IO.File]::ReadAllBytes((Join-Path (Split-Path (Split-Path $file)) 'Newtonsoft.Json.dll'))) }   # from bytes: works for a "downloaded" file too, and doesn't lock it
  $reader = New-Object Newtonsoft.Json.JsonTextReader (New-Object IO.StringReader ([IO.File]::ReadAllText($file)))
  $reader.DateParseHandling = [Newtonsoft.Json.DateParseHandling]::None; $reader.FloatParseHandling = [Newtonsoft.Json.FloatParseHandling]::Decimal
  $doc = [Newtonsoft.Json.Linq.JObject]::Load($reader); $reader.Close()
  return , $doc }

# keeps a copy of the old file, and puts it back if the new one can't be read
function Export-Json($file, $doc) {
  $bytes = [IO.File]::ReadAllBytes($file); $bom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
  $backup = "$file.before-ixc-$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"; Copy-Item -LiteralPath $file -Destination $backup
  try {
    [IO.File]::WriteAllText($file, $doc.ToString(), (New-Object Text.UTF8Encoding $bom))
    [void][Newtonsoft.Json.Linq.JObject]::Parse([IO.File]::ReadAllText($file))
  } catch { Copy-Item -LiteralPath $backup -Destination $file -Force; throw }
  return (Split-Path $backup -Leaf) }

# Streamer.bot keeps its OBS connections in data\obs.json. One is added only when there is none, with OBS's own port and password.
function Add-ObsConnection($file) {
  $cfg = $ObsConfig
  if ($cfg -eq 'auto') { $cfg = if ($env:APPDATA) { Join-Path $env:APPDATA 'obs-studio/plugin_config/obs-websocket/config.json' } else { '' } }
  if (-not $cfg -or -not (Test-Path -LiteralPath $cfg)) { return 'no-obs-websocket' }
  try { $obs = Get-Content -Raw -LiteralPath $cfg | ConvertFrom-Json } catch { return 'no-obs-websocket' }
  if (-not $obs.server_enabled -or -not $obs.server_port) { return 'no-obs-websocket' }
  if (-not (Test-Path -LiteralPath $file)) { return 'needs-first-run' }
  $doc = Import-Json $file
  $version = $doc.Property('version'); $list = $doc['connections']
  if ($null -eq $version -or $version.Value.ToString() -ne '1' -or $null -eq $list -or $list.GetType().Name -ne 'JArray') { return 'unknown-format' }
  if ($list.Count) { return 'already-set' }
  $password = if ($obs.auth_required -eq $false) { '' } else { "$($obs.server_password)" }
  $c = New-Object Newtonsoft.Json.Linq.JObject
  foreach ($pair in @(@('id', [guid]::NewGuid().ToString()), @('name', 'OBS'), @('obsVersion', [long]1), @('host', '127.0.0.1'), @('port', [long]$obs.server_port),
      @('autoConnect', $true), @('reconnectOnDisconnect', $true), @('password', $password), @('retryInterval', [long]15), @('default', $true))) {
    $c[$pair[0]] = New-Object Newtonsoft.Json.Linq.JValue ($pair[1]) }
  $list.Add([Newtonsoft.Json.Linq.JToken]$c)
  $bak = Export-Json $file $doc
  Note "added OBS to Streamer.bot (Stream Apps > OBS; backup: $bak)"
  return 'added' }

function Set-WebSocketServer($settings, [bool]$ours) {
  $doc = Import-Json $settings
  $ws = $doc['websockets']
  if ($null -eq $ws -or $ws.GetType().Name -ne 'JObject') { return 'unknown-format' }
  # PowerShell treats a JSON value as an empty list inside "$( )", so the text is always taken with ToString()
  function Text($name) { $v = $ws.Property($name); if ($null -eq $v) { '' } else { $v.Value.ToString() } }
  $before = $ws.ToString()
  $ws['autoStart'] = New-Object Newtonsoft.Json.Linq.JValue ($true)
  if (-not (Text 'address')) { $ws['address'] = New-Object Newtonsoft.Json.Linq.JValue ('127.0.0.1') }
  if (-not (Text 'port')) { $ws['port'] = New-Object Newtonsoft.Json.Linq.JValue ([long]8080) }
  if (-not (Text 'endpoint')) { $ws['endpoint'] = New-Object Newtonsoft.Json.Linq.JValue ('/') }
  # a password is added only to a copy this setup installed: changing an existing one would break the user's other tools
  if ($ours) {
    $ws['address'] = New-Object Newtonsoft.Json.Linq.JValue ('127.0.0.1')
    $ws['enableAuth'] = New-Object Newtonsoft.Json.Linq.JValue ($true)
    if (-not (Text 'authPassword')) {
      $b = New-Object byte[] 18; $rng = [Security.Cryptography.RandomNumberGenerator]::Create(); $rng.GetBytes($b); $rng.Dispose()
      $ws['authPassword'] = New-Object Newtonsoft.Json.Linq.JValue ([Convert]::ToBase64String($b).Replace('+', '-').Replace('/', '_')) } }
  if ($ws.ToString() -eq $before) { return 'ready' }
  $bak = Export-Json $settings $doc
  Note "switched on Streamer.bot's WebSocket server (backup: $bak)"
  return 'ready' }

$exe = Find-Existing
$reused = [bool]$exe
if ($reused) { Note "Streamer.bot is already on this PC: $(Split-Path $exe) (used as it is, no second copy)" } else { $exe = Install-Fresh }
$dir = Split-Path $exe
$ours = Test-Path -LiteralPath (Join-Path $dir $ownMarker)
$settings = Join-Path (Join-Path $dir 'data') 'settings.json'
if (-not (Test-Path -LiteralPath $settings) -and -not $NoLaunch -and -not (Get-SbProcess $exe).Count) { Invoke-FirstRun $exe $settings $ours }
if ((Get-SbProcess $exe).Count) { $state = 'close-it-first'; $obsState = 'close-it-first' }
elseif (-not (Test-Path -LiteralPath $settings)) { $state = 'needs-first-run'; $obsState = 'needs-first-run' }
else { $state = Set-WebSocketServer $settings $ours
  try { $obsState = Add-ObsConnection (Join-Path (Split-Path $settings) 'obs.json') } catch { $obsState = 'unknown-format'; Note "the OBS connection could not be added: $($_.Exception.Message)" } }
[pscustomobject]@{ exe = $exe; reused = $reused; websocket = $state; obs = $obsState; notes = @($notes) }
