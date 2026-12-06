# Writes the SHAPE of Streamer.bot's OBS and WebSocket settings to a text file, so support can add automatic OBS connection for it.
# Reads only. No passwords, tokens or account names are written: every text value is replaced, except local addresses.
#   powershell -ExecutionPolicy Bypass -File scripts\sb-capture.ps1 -Folder "C:\Stream Files\Streamer.bot"
# Copyright (c) 2026 Ishan (InFerNoxC) - MIT License
param([Parameter(Mandatory = $true)][string]$Folder, [string]$Out = '', [string]$ObsConfig = '')
$ErrorActionPreference = 'Stop'
if (-not $Out) { $Out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'streamerbot-structure.txt' }
if (-not $ObsConfig -and $env:APPDATA) { $ObsConfig = Join-Path $env:APPDATA 'obs-studio/plugin_config/obs-websocket/config.json' }
$obsPassword = ''; if ($ObsConfig -and (Test-Path -LiteralPath $ObsConfig)) { try { $obsPassword = "$((Get-Content -Raw -LiteralPath $ObsConfig | ConvertFrom-Json).server_password)" } catch { } }
$lines = New-Object System.Collections.ArrayList
function Show($value, [string]$path, [bool]$wanted) {
  if ($value -is [System.Management.Automation.PSCustomObject]) {
    foreach ($p in $value.PSObject.Properties) { Show $p.Value "$path.$($p.Name)" ($wanted -or $p.Name -match 'obs|websocket') }
    return }
  if ($value -is [array]) { if ($wanted) { [void]$lines.Add("$path = list of $($value.Count)") }; $i = 0; foreach ($v in $value) { Show $v "$path[$i]" $wanted; $i++ }; return }
  if (-not $wanted) { return }
  if ($null -eq $value) { $t = 'null' }
  elseif ($value -is [bool]) { $t = "$value".ToLower() }
  elseif ($value -is [string] -or $value -is [datetime]) {
    $s = "$value"
    if ($obsPassword -and $s -ceq $obsPassword) { $t = '<text: same as the OBS WebSocket password>' }
    elseif (@('127.0.0.1', 'localhost', '/', '') -contains $s) { $t = "`"$s`"" }
    else { $t = "<text, $($s.Length) characters>" } }
  elseif ($path -match '(port|version|type|interval|delay)$') { $t = "$value" }
  else { $t = '<number>' }
  [void]$lines.Add("$path = $t") }
$data = Join-Path $Folder 'data'
if (-not (Test-Path -LiteralPath $data)) { throw "no data folder in $Folder" }
foreach ($f in Get-ChildItem -LiteralPath $data -Filter '*.json' -File) {
  try { $j = Get-Content -Raw -LiteralPath $f.FullName | ConvertFrom-Json } catch { [void]$lines.Add("## $($f.Name): could not be read"); continue }
  [void]$lines.Add("## $($f.Name)")
  if ($j -is [System.Management.Automation.PSCustomObject]) { [void]$lines.Add('top-level keys: ' + (($j.PSObject.Properties | ForEach-Object { $_.Name }) -join ', ')) }
  Show $j '$' ($f.Name -match 'obs|websocket') }
[IO.File]::WriteAllLines($Out, [string[]]$lines)
Write-Host "Written: $Out"
