# Tests scripts\add-obs-docks.ps1 against a made-up OBS settings file (OBS is never touched).
#   powershell -File tests\obs-docks.test.ps1      (Windows PowerShell 5.1 and PowerShell 7)
if ($PSVersionTable.PSEdition -eq 'Core' -and -not $IsWindows) { 'skipped: Windows only (the script uses Windows paths)'; exit 0 }
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot
$script = Join-Path $repo 'scripts/add-obs-docks.ps1'
$pass = 0; $fail = 0
function Check($name, $block) { try { if (& $block) { $script:pass++; Write-Host "  ok  $name" } else { $script:fail++; Write-Host "  FAIL $name" } } catch { $script:fail++; Write-Host "  FAIL $name : $($_.Exception.Message)" } }
function Get-Process { @() }   # the script refuses to run while OBS is open; this makes the test independent of the machine
$t = Join-Path ([IO.Path]::GetTempPath()) ('ixc-docktest-' + [guid]::NewGuid().ToString('N'))
$oldApp = $env:APPDATA; $oldLocal = $env:LOCALAPPDATA
New-Item -ItemType Directory -Force "$t/appdata/obs-studio", "$t/local" | Out-Null
$env:APPDATA = "$t/appdata"; $env:LOCALAPPDATA = "$t/local"
$ini = "$t/appdata/obs-studio/user.ini"
function Docks { $l = @([IO.File]::ReadAllText($ini) -split "`r?`n" | ? { $_ -like 'ExtraBrowserDocks=*' })[0]; @($l.Substring($l.IndexOf('=') + 1) | ConvertFrom-Json | ForEach-Object { $_ }) }
try {
  $old = '[{"title":"Chat (All)","url":"http://localhost:8767/chat/chat.html?dock=1","uuid":"aaa111"},{"title":"IXC","url":"http://localhost:8767/app/?dock=1","uuid":"bbb222"},{"title":"IXC ChatBox","url":"http://localhost:8767/chat/chat.html?dock=1&viewers=1","uuid":"ccc333"},{"title":"IXC Music","url":"http://localhost:8767/music/dock.html","uuid":"ddd444"}]'
  [IO.File]::WriteAllText($ini, "[General]`r`nX=1`r`n[BasicWindow]`r`nExtraBrowserDocks=$old`r`nDockState=abc`r`n")
  & $script | Out-Null
  $d = @(Docks)
  Check 'one IXC panel; the old ChatBox / Music panels are gone; your own panel stays' { $d.Count -eq 2 -and @($d | ? { $_.title -eq 'IXC' }).Count -eq 1 -and @($d | ? { $_.title -eq 'Chat (All)' }).Count -eq 1 }
  Check 'the IXC panel keeps its id (OBS remembers where it sits)' { (@($d | ? { $_.title -eq 'IXC' })[0]).uuid -eq 'bbb222' }
  Check 'the settings list is a plain list, not a list inside a list' { [IO.File]::ReadAllText($ini) -match 'ExtraBrowserDocks=\[\{"title"' -and [IO.File]::ReadAllText($ini) -notmatch 'ExtraBrowserDocks=\[\[' -and [IO.File]::ReadAllText($ini) -notmatch '"value"' }
  Check 'other settings are untouched' { $x = [IO.File]::ReadAllText($ini); $x -match 'DockState=abc' -and $x -match 'X=1' }
  $before = [IO.File]::ReadAllText($ini); & $script | Out-Null
  Check 'running again changes nothing' { [IO.File]::ReadAllText($ini) -eq $before }
  Check 'a backup of the settings file was made' { @(Get-ChildItem "$t/appdata/obs-studio" -Filter 'user.ini.before-ixc-*.bak').Count -ge 1 }
  & $script -Remove | Out-Null
  $d = @(Docks)
  Check 'Remove takes the IXC panel away and keeps your own' { $d.Count -eq 1 -and $d[0].title -eq 'Chat (All)' }
  [IO.File]::WriteAllText($ini, "[BasicWindow]`r`nDockState=abc`r`n"); & $script | Out-Null
  Check 'a settings file without docks gets the IXC panel' { @(Docks).Count -eq 1 -and @(Docks)[0].title -eq 'IXC' }
}
finally { $env:APPDATA = $oldApp; $env:LOCALAPPDATA = $oldLocal; Remove-Item -LiteralPath $t -Recurse -Force -EA SilentlyContinue }
"$pass passed, $fail failed"
if ($fail) { exit 1 }
