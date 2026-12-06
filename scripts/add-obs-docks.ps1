# Adds (or with -Remove, removes) the IXC panel in OBS Studio (Docks > Custom Browser Docks). OBS must be CLOSED.
# IXC normally does this by itself (System check > Add IXC panels); this script is used by the installer and uninstaller.
# Backs up the OBS settings file first.   Copyright (c) 2026 Ishan (InFerNoxC) - MIT License
param([switch]$Remove)
$ErrorActionPreference = 'Stop'
if (Get-Process obs64, obs -EA SilentlyContinue) { Write-Host 'Close OBS first (File > Exit), then run this again.' -ForegroundColor Yellow; exit 2 }
$obs = Join-Path $env:APPDATA 'obs-studio'
$ini = @("$obs\user.ini", "$obs\global.ini") | ? { (Test-Path $_) -and ([IO.File]::ReadAllText($_) -match '(?m)^\[BasicWindow\]') } | Select -First 1
if (-not $ini) { Write-Host 'OBS has not saved its window layout yet: open OBS once, close it, then run this again.' -ForegroundColor Yellow; exit 3 }
. (Join-Path (Split-Path $MyInvocation.MyCommand.Path) 'ixc-home.ps1')
$dataDir = Get-IxcHome
$port = try { (Get-Content -Raw "$dataDir\config.json" | ConvertFrom-Json).helper.port } catch { $null }; if (-not $port) { $port = 8767 }
$mine = @('IXC', 'IXC ChatBox', 'IXC Music')
Copy-Item $ini "$ini.before-ixc-$(Get-Date -f yyyyMMdd-HHmmss).bak"
$t = [IO.File]::ReadAllText($ini)
$line = [regex]::Match($t, '(?m)^ExtraBrowserDocks=(.*)$')
$docks = @(); if ($line.Success -and $line.Groups[1].Value.Trim()) { $docks = @($line.Groups[1].Value | ConvertFrom-Json | ForEach-Object { $_ }) }   # Windows PowerShell 5.1 returns a JSON list as ONE object unless it is enumerated
# one panel only: the old separate ChatBox / Music panels go, the IXC panel keeps its id (OBS remembers its place by it)
$id = @($docks | ? { $_.title -eq 'IXC' -and $_.uuid } | % { $_.uuid })[0]; if (-not $id) { $id = [guid]::NewGuid().ToString('N') }
$docks = @($docks | ? { $mine -notcontains $_.title })
if (-not $Remove) { $docks += [pscustomobject]@{ title = 'IXC'; url = "http://localhost:$port/app/?dock=1"; uuid = $id } }
$json = '[' + (($docks | % { ConvertTo-Json -InputObject $_ -Compress }) -join ', ') + ']'
if ($line.Success) { $t = $t.Remove($line.Index, $line.Length).Insert($line.Index, "ExtraBrowserDocks=$json") }
else { $t = $t -replace '(?m)^\[BasicWindow\]\r?$', "[BasicWindow]`r`nExtraBrowserDocks=$json" }
[IO.File]::WriteAllText($ini, $t, (New-Object Text.UTF8Encoding $false))
if ($Remove) { 'Removed the IXC panel from OBS.' } else { 'Added the IXC panel to OBS (Docks menu).' }
