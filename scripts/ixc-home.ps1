# Where IXC lives. Normally %LOCALAPPDATA%\IXC-OBS. With the optional Streamer.bot setup it is "<system drive>\Stream Files\IXC Streamer";
# %LOCALAPPDATA%\IXC-OBS\home.txt then points there, and the file ixc.home inside that folder tells ixc-core.exe that its data is there.
# Dot-sourced by install.ps1, uninstall.ps1 and add-obs-docks.ps1.   Copyright (c) 2026 Ishan (InFerNoxC) - MIT License
function Get-IxcClassicHome { Join-Path $env:LOCALAPPDATA 'IXC-OBS' }
function Get-IxcHome {
  $classic = Get-IxcClassicHome; $pointer = Join-Path $classic 'home.txt'
  if (Test-Path -LiteralPath $pointer) {
    $h = "$(Get-Content -LiteralPath $pointer -TotalCount 1)".Trim()
    if ($h -and (Test-Path -LiteralPath (Join-Path $h 'ixc.home'))) { return $h } }
  return $classic }
# A new folder directly on C:\ is writable by every account on the PC. Programs that start at sign-in must not be: keep it to this user,
# Windows itself and administrators. Only used on folders IXC has just created.
function Protect-IxcFolder([string]$path) {
  $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  & icacls.exe "$path" /inheritance:r /grant:r "*${me}:(OI)(CI)F" "*S-1-5-18:(OI)(CI)F" "*S-1-5-32-544:(OI)(CI)F" | Out-Null
  if ($LASTEXITCODE) { throw "couldn't set the permissions of $path" } }
