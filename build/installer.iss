; IXC Streamer installer (IXC Music + IXC ChatBox) - Inno Setup 6. Built by build\build.ps1 -Installer.
; Per user, no admin rights. Express setup by default; "Advanced" shows the options. The real work is done by
; scripts\install.ps1 (the same script Install.bat uses), so both ways install exactly the same thing.
; Copyright (c) 2026 Ishan (InFerNoxC) - MIT License

#ifndef AppVersion
  #define AppVersion "3.2.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\dist\stage"
#endif

[Setup]
AppId={{8D1F4C22-9E3A-4B7D-B5C6-2A8E0F9D3B02}
AppName=IXC
AppVersion={#AppVersion}
AppVerName=IXC Streamer {#AppVersion}
AppPublisher=Ishan (InFerNoxC)
AppPublisherURL=https://github.com/infernoxc/ixc-streamer
AppSupportURL=https://github.com/infernoxc/ixc-streamer/issues
DefaultDirName={localappdata}\IXC-OBS\setup
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputBaseFilename=IXC-Setup-v{#AppVersion}
SetupIconFile={#SourceDir}\src\core\ixc.ico
UninstallDisplayIcon={code:AppHome}\app\core\ixc-core.exe
UninstallDisplayName=IXC Streamer (Music + ChatBox for OBS)
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
LicenseFile={#SourceDir}\LICENSE
CloseApplications=no
MinVersion=10.0
Uninstallable=yes

[Tasks]
Name: "startup"; Description: "Start IXC with Windows (recommended - the chat voice, music and phone remote are always ready)"
Name: "obs"; Description: "Set up OBS automatically (turn on its WebSocket server and add the IXC panel)"
Name: "desktop"; Description: "Desktop icon"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[UninstallRun]
Filename: "{sysnative}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{code:AppHome}\app\scripts\uninstall.ps1"" -Quiet"; Flags: runhidden waituntilterminated; RunOnceId: "IXCUninstall"

[Run]
Filename: "{code:AppHome}\app\core\ixc-core.exe"; Description: "Open IXC and finish the setup"; Flags: postinstall nowait skipifsilent; Check: Installed

[Code]
var
  ModePage, SbPage, PluginPage: TInputOptionWizardPage; Ok: Boolean; ResultMsg: String;

function WantSb(): Boolean; begin Result := (SbPage <> nil) and SbPage.Values[0]; end;

// the OBS plugin boxes, in the order they are shown; /plugins=all or /plugins=id,id ticks them from the command line
function PluginId(I: Integer): String;
begin
  case I of
    0: Result := 'scene-switcher';
    1: Result := 'aitum-multistream';
    2: Result := 'aitum-vertical';
    3: Result := 'move-transition';
    4: Result := 'autostarter';
  else Result := 'jrdockie';
  end;
end;

function PluginParam(Id: String): Boolean;
var P: String;
begin
  P := ',' + Lowercase(ExpandConstant('{param:plugins|}')) + ',';
  Result := (P = ',all,') or (Pos(',' + Id + ',', P) > 0);
end;

function WantPlugins(): String;
var I: Integer;
begin
  Result := '';
  if PluginPage = nil then Exit;
  for I := 0 to 5 do
    if PluginPage.Values[I] then begin
      if Result <> '' then Result := Result + ',';
      Result := Result + PluginId(I);
    end;
end;

// the same rule as scripts\ixc-home.ps1: an earlier "Stream Files" install keeps its folder; ticking Streamer.bot chooses it
function AppHome(Param: String): String;
var S: AnsiString; H: String;
begin
  Result := ExpandConstant('{localappdata}\IXC-OBS');
  H := '';
  if LoadStringFromFile(Result + '\home.txt', S) then H := Trim(String(S));
  if (H <> '') and FileExists(H + '\ixc.home') then Result := H
  else if WantSb() then Result := ExpandConstant('{sd}\Stream Files\IXC Streamer');
end;

function Installed(): Boolean; begin Result := Ok; end;

function DotNet48(): Boolean;
var Release: Cardinal;
begin
  Result := RegQueryDWordValue(HKLM, 'SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full', 'Release', Release) and (Release >= 528040);
end;

function InitializeSetup(): Boolean;
begin
  Result := True;
  if not DotNet48() then begin
    if not WizardSilent() then MsgBox('IXC needs .NET Framework 4.8, which is part of Windows 10 (version 1903 or newer) and Windows 11.' + #13#10#13#10 + 'Please run Windows Update, then start this setup again.', mbError, MB_OK);
    Result := False;
  end;
end;

procedure InitializeWizard();
var I: Integer;
begin
  ModePage := CreateInputOptionPage(wpLicense, 'How do you want to install IXC?', 'Most people choose Express.',
    'Express sets everything up for you. Advanced lets you choose what IXC changes on this PC.', True, False);
  ModePage.Add('Express (recommended) - install, start IXC with Windows and set up OBS automatically');
  ModePage.Add('Advanced - choose the options yourself');
  ModePage.SelectedValueIndex := 0;
  SbPage := CreateInputOptionPage(ModePage.ID, 'Streamer.bot (optional)', 'IXC works without it. Tick it only if you want Streamer.bot too.',
    'Setup downloads Streamer.bot from streamer.bot (or uses the copy you already have), switches on its WebSocket server, adds OBS to it and links IXC to it. IXC and a new Streamer.bot go into "Stream Files" on your Windows drive. You still sign in to your platforms inside Streamer.bot yourself.', False, False);
  SbPage.Add('Also install and set up Streamer.bot');
  SbPage.Values[0] := ExpandConstant('{param:streamerbot|0}') = '1';
  PluginPage := CreateInputOptionPage(SbPage.ID, 'OBS plugins (optional)', 'Tick the ones you want. Plugins you already have are left as they are.',
    'Setup downloads each ticked plugin from its author and checks the file before installing it. Needs OBS 32 or newer. Your stream keys, scenes and macros are not touched: set those up inside OBS.', False, False);
  PluginPage.Add('Advanced Scene Switcher - automate scene changes (large download, about 155 MB)');
  PluginPage.Add('Aitum Multistream - stream to several platforms at once');
  PluginPage.Add('Aitum Vertical - a second, vertical canvas');
  PluginPage.Add('Move Transition - animated transitions');
  PluginPage.Add('Autostarter - start programs together with OBS');
  PluginPage.Add('JrDockie - save and load OBS dock layouts');
  for I := 0 to 5 do PluginPage.Values[I] := PluginParam(PluginId(I));
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = wpSelectTasks) and (ModePage.SelectedValueIndex = 0);
end;

function ObsRunning(): Boolean;
var Code: Integer;
begin
  Result := Exec(ExpandConstant('{sys}\cmd.exe'), '/c tasklist /FI "IMAGENAME eq obs64.exe" | find /I "obs64.exe" >nul', '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0);
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  // OBS rewrites its settings when it closes, so IXC can only add its panels while OBS is closed
  if (CurPageID = wpReady) and not WizardSilent() and (WizardIsTaskSelected('obs') or (ModePage.SelectedValueIndex = 0)) then
    while ObsRunning() do
      if MsgBox('Please close OBS Studio (File > Exit) so IXC can add its panels to OBS.' + #13#10#13#10 + 'Click Retry after closing OBS, or Cancel to continue without changing OBS now (IXC can do it later from System check).', mbInformation, MB_RETRYCANCEL) = IDCANCEL then Break;
end;

function ReadReport(F: String): String;
var S: AnsiString; P: Integer;
begin
  Result := '';
  if LoadStringFromFile(F, S) then begin
    P := Pos('"message":', S);
    if P > 0 then begin Result := Copy(S, P + 12, 400); P := Pos('"', Result); if P > 0 then Result := Copy(Result, 1, P - 1); end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var Args, Report: String; Code: Integer;
begin
  if CurStep <> ssPostInstall then Exit;
  Report := ExpandConstant('{tmp}\ixc-install.json');
  Args := '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\scripts\install.ps1') + '" -Report "' + Report + '"';
  if (ModePage.SelectedValueIndex = 1) then begin
    if not WizardIsTaskSelected('startup') then Args := Args + ' -NoStartup';
    if not WizardIsTaskSelected('obs') then Args := Args + ' -NoObs';
    if WizardIsTaskSelected('desktop') then Args := Args + ' -Desktop';
  end;
  if WantSb() then Args := Args + ' -StreamerBot';
  if WantPlugins() <> '' then Args := Args + ' -Plugins "' + WantPlugins() + '"';
  WizardForm.StatusLabel.Caption := 'Setting up IXC (stopping the old version, backing up your settings, starting IXC)...';
  if WantPlugins() <> '' then WizardForm.StatusLabel.Caption := 'Setting up IXC and downloading the OBS plugins (this can take a few minutes)...';
  Ok := Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'), Args, '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0);
  ResultMsg := ReadReport(Report);
  if not Ok then begin
    if ResultMsg = '' then ResultMsg := 'IXC could not be installed (error ' + IntToStr(Code) + ').';
    if not WizardSilent() then MsgBox(ResultMsg + #13#10#13#10 + 'Nothing was lost: your settings were backed up. You can run this setup again, or see docs\TROUBLESHOOTING.md.', mbError, MB_OK);
  end;
end;
