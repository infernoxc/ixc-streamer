# Tests scripts\install-obs-plugins.ps1 against a fake OBS folder and small made-up packages served from a local web server.
#   pwsh tests/obs-plugins.test.ps1
param([string]$Python = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$script = Join-Path $repo 'scripts/install-obs-plugins.ps1'
$pass = 0; $fail = 0
function Check($name, $block) { try { if (& $block) { $script:pass++; Write-Host "  ok  $name" } else { $script:fail++; Write-Host "  FAIL $name" } } catch { $script:fail++; Write-Host "  FAIL $name : $($_.Exception.Message)" } }
$t = Join-Path ([IO.Path]::GetTempPath()) ('ixc-plugtest-' + [guid]::NewGuid().ToString('N'))
$web = Join-Path $t 'web'; $obs = Join-Path $t 'obs'; $pd = Join-Path $t 'programdata'; $ad = Join-Path $t 'appdata'
New-Item -ItemType Directory -Force $web, (Join-Path $obs 'bin/64bit'), (Join-Path $obs 'obs-plugins/64bit'), $pd, $ad | Out-Null
Set-Content (Join-Path $obs 'bin/64bit/obs64.exe') 'fake'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
function Zip($file, $entries) { $z = [IO.Compression.ZipFile]::Open($file, 'Create'); foreach ($k in $entries.Keys) { $w = New-Object IO.StreamWriter ($z.CreateEntry($k).Open()); $w.Write($entries[$k]); $w.Dispose() }; $z.Dispose() }
Zip "$web/good.zip" @{ 'good/bin/64bit/good.dll' = 'dll'; 'good/data/locale/en-US.ini' = 'x'; 'good/bin/64bit/good.pdb' = 'symbols' }
Zip "$web/evil.zip" @{ 'evil/bin/64bit/evil.dll' = 'dll'; '../escaped.txt' = 'bad' }
Zip "$web/dock.zip" @{ 'obs-plugins/64bit/dock.dll' = 'dock'; 'README.txt' = 'x' }
Set-Content "$web/single.dll" 'single'
Zip "$web/old.zip" @{ 'old/bin/64bit/old.dll' = 'new' }
Zip "$web/legacy.zip" @{ 'legacy/bin/64bit/legacy.dll' = 'new' }
$port = Get-Random -Minimum 20000 -Maximum 40000
if (-not $Python) { $Python = @(Get-Command python3, python -EA SilentlyContinue)[0].Source }
$server = Start-Process $Python -ArgumentList '-m', 'http.server', "$port", '--bind', '127.0.0.1', '--directory', "`"$web`"" -PassThru
Start-Sleep 2
function P($id, $file, $kind, $entry = '', $sha = '') { if (-not $sha) { $sha = (Get-FileHash "$web/$file").Hash }
  @{ id = $id; name = $id; version = '1'; folder = $id; dll = "$id.dll"; kind = $kind; entry = $entry; url = "http://127.0.0.1:$port/$file"; sha256 = $sha } }
$man = Join-Path $t 'manifest.json'
ConvertTo-Json -InputObject @((P 'good' 'good.zip' 'zip'), (P 'evil' 'evil.zip' 'zip'), (P 'dock' 'dock.zip' 'zipdll' 'obs-plugins/64bit/dock.dll'), (P 'single' 'single.dll' 'dll'),
  (P 'tampered' 'good.zip' 'zip' '' ('0' * 64)), (P 'old' 'old.zip' 'zip'), (P 'legacy' 'legacy.zip' 'zip')) | Set-Content $man
# already installed in the two other places OBS looks
Set-Content (Join-Path $obs 'obs-plugins/64bit/old.dll') 'mine'
New-Item -ItemType Directory -Force "$pd/obs-studio/plugins/legacy" | Out-Null; Set-Content "$pd/obs-studio/plugins/legacy/legacy.dll" 'mine'
try {
  $r = & $script -Plugins all -ObsDir $obs -ProgramDataDir $pd -AppDataDir $ad -Manifest $man
  $root = "$pd/obs-studio/plugins"
  Check 'zip, single dll and dll-inside-zip plugins are installed where OBS looks' { (Test-Path "$root/good/bin/64bit/good.dll") -and (Test-Path "$root/good/data/locale/en-US.ini") -and (Test-Path "$root/dock/bin/64bit/dock.dll") -and (Test-Path "$root/single/bin/64bit/single.dll") }
  Check 'debug symbol files are left out' { -not (Test-Path "$root/good/bin/64bit/good.pdb") }
  Check 'a wrong checksum installs nothing' { ($r.failed -contains 'tampered') -and -not (Test-Path "$root/tampered") }
  Check 'a package that tries to write outside its folder is refused' { ($r.failed -contains 'evil') -and -not (Test-Path "$root/evil") -and -not (Get-ChildItem $t -Recurse -Filter escaped.txt) }
  Check 'installed plugins are left alone' { ($r.present -contains 'old') -and ($r.present -contains 'legacy') -and (Get-Content "$obs/obs-plugins/64bit/old.dll") -eq 'mine' -and -not (Test-Path "$root/old") -and -not (Test-Path "$root/legacy/bin") }
  $again = & $script -Plugins 'good, single' -ObsDir $obs -ProgramDataDir $pd -AppDataDir $ad -Manifest $man
  Check 'running again changes nothing' { $again.installed.Count -eq 0 -and $again.present.Count -eq 2 }
  $none = & $script -Plugins good -ObsDir (Join-Path $t 'no-obs') -ProgramDataDir "$t/pd2" -AppDataDir $ad -Manifest $man
  Check 'without OBS nothing is installed and it says why' { $none.skipped -contains 'good' -and -not (Test-Path "$t/pd2") -and ($none.notes -join ' ') -match 'not found' }
  $list = & $script -Plugins all -List
  Check 'the real list has the six plugins, https links and full checksums' { $list.Count -eq 6 -and @($list | ? { $_.url -like 'https://*' -and $_.sha256 -match '^[0-9A-F]{64}$' }).Count -eq 6 }
  $iss = Get-Content -Raw (Join-Path $repo 'build/installer.iss')
  Check 'the setup program offers exactly the same plugins' { @($list | ? { $iss -match "'$($_.id)'" }).Count -eq 6 }
}
finally { Stop-Process -Id $server.Id -Force -EA SilentlyContinue; Start-Sleep -Milliseconds 300; Remove-Item -LiteralPath $t -Recurse -Force -EA SilentlyContinue }
Write-Host "$pass passed, $fail failed"; if ($fail) { exit 1 }
