# Optional: the OBS plugins IXC's author streams with. Each one is downloaded from its author's own release, checked against a fixed
# SHA-256, and put into "%ProgramData%\obs-studio\plugins". A plugin that is already installed (anywhere OBS looks) is left alone:
# nothing is ever overwritten or updated. Plugin settings, accounts, stream keys and macros are not touched.
#   .\install-obs-plugins.ps1 -Plugins all            or -Plugins "aitum-multistream,move-transition"
# Copyright (c) 2026 Ishan (InFerNoxC) - MIT License. The plugins belong to their authors and keep their own licences.
param([Parameter(Mandatory = $true)][string]$Plugins, [string]$ObsDir = '', [string]$ProgramDataDir = $env:ProgramData, [string]$AppDataDir = $env:APPDATA,
  [string]$Manifest = '', [int]$MinObs = 32, [switch]$List)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads many times slower in Windows PowerShell
$all = @(
  @{ id='scene-switcher'; name='Advanced Scene Switcher'; version='1.37.2'; folder='advanced-scene-switcher'; dll='advanced-scene-switcher.dll'; kind='zip'; entry=''
     url='https://github.com/WarmUpTill/SceneSwitcher/releases/download/1.37.2/advanced-scene-switcher-1.37.2-windows-x64-obs32.zip'
     sha256='04F7637265EF0966025BCD2A97A20F328DAFC7773568B05EC74F77B6D86BC692' }
  @{ id='aitum-multistream'; name='Aitum Multistream'; version='1.0.10'; folder='aitum-multistream'; dll='aitum-multistream.dll'; kind='zip'; entry=''
     url='https://github.com/Aitum/obs-aitum-multistream/releases/download/1.0.10/aitum-multistream-windows-programdata.zip'
     sha256='079D9E8EDCCDCB224A7EEE7358A156218399671ED7B0C94623678DB0B7E976F0' }
  @{ id='aitum-vertical'; name='Aitum Vertical'; version='1.6.8'; folder='vertical-canvas'; dll='vertical-canvas.dll'; kind='zip'; entry=''
     url='https://github.com/Aitum/obs-vertical-canvas/releases/download/1.6.8/vertical-canvas-windows-programdata.zip'
     sha256='99D09889E1FD2A2418DFE81140567B73EFE8D032561603593DE1597F8D7C46F6' }
  @{ id='move-transition'; name='Move Transition'; version='3.2.2'; folder='move-transition'; dll='move-transition.dll'; kind='zip'; entry=''
     url='https://github.com/exeldro/obs-move-transition/releases/download/3.2.2/move-transition-3.2.2-windows-programdata.zip'
     sha256='7BCB01784EE568A6D94F5687A641DCCD2A1553476446BB19A3F76FAB1A55292A' }
  @{ id='autostarter'; name='Autostarter'; version='2.1.0'; folder='autostarter'; dll='autostarter.dll'; kind='dll'; entry=''
     url='https://github.com/DaviBe92/Autostarter/releases/download/v2.1.0/autostarter.dll'
     sha256='6CF556F54DC817F575A1C9CD313C64353573E12B77A1DF0012192212D208C82A' }
  @{ id='jrdockie'; name='JrDockie (dock layouts)'; version='2025-09-30'; folder='jrdockie'; dll='jrdockie.dll'; kind='zipdll'; entry='obs-plugins/64bit/jrdockie.dll'
     url='https://obsproject.com/forum/resources/jrdockie-save-and-load-window-and-dock-layouts.1955/download'
     sha256='CD06ED92D571143E698DDB403D4ABC9A5D3C7247D2E8A4711FBEBA5C15015B17' }
)
if ($Manifest) { $all = @(Get-Content -Raw -LiteralPath $Manifest | ConvertFrom-Json | ForEach-Object { $_ }) }   # tests only (Windows PowerShell 5.1 returns a JSON array as one object unless it is enumerated)
if ($List) { return $all }
$notes = New-Object System.Collections.ArrayList
$result = @{ installed = @(); present = @(); failed = @(); skipped = @() }
function Note($t) { [void]$notes.Add($t); Write-Host "  $t" }
function Done { [pscustomobject]@{ installed = @($result.installed); present = @($result.present); failed = @($result.failed); skipped = @($result.skipped); notes = @($notes) } }

$wanted = @("$Plugins" -split '[,; ]+' | ? { $_ })
if ($wanted -contains 'all') { $wanted = @($all | % { $_.id }) }
foreach ($w in $wanted) { if (-not (@($all | % { $_.id }) -contains $w)) { $result.failed += $w; Note "unknown plugin: $w" } }
$chosen = @($all | ? { $wanted -contains $_.id })
if (-not $chosen.Count) { return Done }

if (-not $ObsDir) {
  foreach ($k in 'HKLM:\SOFTWARE\OBS Studio', 'HKLM:\SOFTWARE\WOW6432Node\OBS Studio') { $v = (Get-ItemProperty -LiteralPath $k -EA SilentlyContinue).'(default)'; if ($v -and (Test-Path -LiteralPath (Join-Path $v 'bin\64bit\obs64.exe'))) { $ObsDir = $v; break } }
  if (-not $ObsDir -and $env:ProgramFiles) { $ObsDir = Join-Path $env:ProgramFiles 'obs-studio' } }
$obsExe = Join-Path $ObsDir 'bin\64bit\obs64.exe'
if (-not (Test-Path -LiteralPath $obsExe)) { $result.skipped = @($chosen | % { $_.id }); Note 'OBS plugins were not installed: OBS Studio was not found. Install OBS from obsproject.com, then run this setup again.'; return Done }
$ver = "$((Get-Item -LiteralPath $obsExe).VersionInfo.ProductVersion)"
$major = 0; if ($ver -match '^(\d+)') { $major = [int]$Matches[1] }
if ($major -and $major -lt $MinObs) { $result.skipped = @($chosen | % { $_.id }); Note "OBS plugins were not installed: they need OBS $MinObs or newer and this PC has OBS $ver. Update OBS, then run this setup again."; return Done }

$root = Join-Path (Join-Path $ProgramDataDir 'obs-studio') 'plugins'
function Find-Installed($p) {
  $places = @((Join-Path $ObsDir "obs-plugins\64bit\$($p.dll)"), (Join-Path $root "$($p.folder)\bin\64bit\$($p.dll)"), (Join-Path $root "$($p.folder)\$($p.dll)"),
    (Join-Path $AppDataDir "obs-studio\plugins\$($p.folder)\bin\64bit\$($p.dll)"))
  foreach ($f in $places) { if (Test-Path -LiteralPath $f) { return $f } }
  return $null }
function Get-Checked($p, $file) {
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
  for ($i = 1; ; $i++) {
    try { Invoke-WebRequest -Uri $p.url -OutFile $file -UseBasicParsing -TimeoutSec 600 -UserAgent 'Mozilla/5.0 IXC-Setup'; break }
    catch { if ($i -ge 3) { throw "the download failed ($($_.Exception.Message))" }; Start-Sleep -Seconds (3 * $i) } }
  $h = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
  if ($h -ne $p.sha256) { throw 'the download is not the file IXC knows (checksum differs), so it was not installed. The author may have published a new file.' } }
# copies only files that are not there yet
function Add-File($source, $target) {
  if (Test-Path -LiteralPath $target) { return }
  New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
  Copy-Item -LiteralPath $source -Destination $target
  try { Unblock-File -LiteralPath $target -EA SilentlyContinue } catch { } }
function Expand-Safe($zip, $to) {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $z = [IO.Compression.ZipFile]::OpenRead($zip)
  try { foreach ($e in $z.Entries) {
      if (-not $e.Name -or $e.Name -like '*.pdb') { continue }
      $rel = $e.FullName.Replace('\', '/')
      if ($rel.StartsWith('/') -or $rel.Contains(':') -or @($rel -split '/') -contains '..') { throw "unsafe path in the download: $rel" }
      $out = Join-Path $to $rel; New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
      [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $out, $true) } }
  finally { $z.Dispose() } }

foreach ($p in $chosen) {
  $have = Find-Installed $p
  if ($have) { $result.present += $p.id; Note "$($p.name) is already installed - left as it is"; continue }
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ('ixc-plugin-' + [guid]::NewGuid().ToString('N'))
  try {
    New-Item -ItemType Directory $tmp | Out-Null
    $file = Join-Path $tmp 'download.bin'
    Write-Host "  downloading $($p.name) $($p.version)..."
    Get-Checked $p $file
    $dll = Join-Path $root "$($p.folder)\bin\64bit\$($p.dll)"
    if ($p.kind -eq 'dll') { Add-File $file $dll }
    else {
      $x = Join-Path $tmp 'x'; Expand-Safe $file $x
      if ($p.kind -eq 'zipdll') { Add-File (Join-Path $x $p.entry) $dll }
      else {
        $top = Join-Path $x $p.folder
        if (-not (Test-Path -LiteralPath (Join-Path $top "bin\64bit\$($p.dll)"))) { throw 'the download does not have the expected files' }
        # the DLL OBS loads goes in last: a copy that stops half way is not taken for an installed plugin next time
        $files = @(Get-ChildItem -LiteralPath $top -Recurse -File | Sort-Object { $_.Name -eq $p.dll })
        foreach ($f in $files) { Add-File $f.FullName (Join-Path (Join-Path $root $p.folder) $f.FullName.Substring($top.Length + 1)) } } }
    $result.installed += $p.id; Note "installed $($p.name) $($p.version)" }
  catch { $result.failed += $p.id; Note "$($p.name) was not installed: $($_.Exception.Message)" }
  finally { Remove-Item -LiteralPath $tmp -Recurse -Force -EA SilentlyContinue } }
return Done
