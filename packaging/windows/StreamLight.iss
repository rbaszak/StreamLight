[Setup]
AppId={{08320834-878B-43C8-AF86-DF9858ACAD02}
AppName=StreamLight (Experimental Fork)
AppVersion={#AppVersion}
AppPublisher=StreamLight fork contributors
AppPublisherURL=https://github.com/rbaszak/StreamLight
DefaultDirName={autopf}\StreamLight Fork
DefaultGroupName=StreamLight Fork
UninstallDisplayIcon={app}\StreamLight.exe
OutputDir={#OutputDir}
OutputBaseFilename=StreamLight-{#ReleaseVersion}-windows-x64-setup
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile=..\..\app\streamlight.ico
LicenseFile=..\..\LICENSE
[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{group}\StreamLight"; Filename: "{app}\StreamLight.exe"
[Run]
Filename: "{app}\StreamLight.exe"; Description: "Launch StreamLight"; Flags: nowait postinstall skipifsilent

[Code]
// Service registration and ACLs retained from the upstream installer.
const
  TvServiceName = 'StreamLight';
  // Windows' default service permissions, plus RP (start) for the signed-in user.
  TvServiceSddl = 'D:(A;;CCLCSWRPWPDTLOCRRC;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)' +
                  '(A;;CCLCSWRPLOCRRC;;;IU)(A;;CCLCSWLOCRRC;;;SU)S:(AU;FA;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;WD)';
  ERROR_SERVICE_DOES_NOT_EXIST = 1060;

function RunHidden(const Exe, Params: String): Integer;
begin
  if not Exec(Exe, Params, '', SW_HIDE, ewWaitUntilTerminated, Result) then
    Result := -1;
  Log('TV service: ' + ExtractFileName(Exe) + ' ' + Params + ' -> ' + IntToStr(Result));
end;

// net stop waits until the service has stopped (sc stop would only ask).
procedure StopTvService;
begin
  RunHidden(ExpandConstant('{sys}\net.exe'), 'stop ' + TvServiceName);
end;

procedure RegisterTvService;
var
  Exe, DataDir, LogDir, Common, AppDir, Icacls: String;
begin
  Exe := ExpandConstant('{app}\StreamLightService.exe');
  Icacls := ExpandConstant('{sys}\icacls.exe');

  // ⚠️ 8.5.0 (security review): the service runs StreamLightService.exe and Qt6Core.dll from
  // {app}, as LOCAL SERVICE, from boot. Under Program Files only administrators can change them;
  // a folder chosen elsewhere (D:\…) inherits write access for every signed-in user from its
  // drive, and whoever replaced a DLL there would run as the service. Such a folder gets
  // Program Files' rights: SYSTEM and administrators full, users and app packages read.
  AppDir := ExpandConstant('{app}');
  if Pos(Lowercase(ExpandConstant('{commonpf}')) + '\', Lowercase(AppDir) + '\') <> 1 then begin
    RunHidden(Icacls, '"' + AppDir + '" /setowner *S-1-5-32-544 /T /C /Q');
    RunHidden(Icacls, '"' + AppDir + '" /inheritance:r /grant:r *S-1-5-18:(OI)(CI)F *S-1-5-32-544:(OI)(CI)F' +
                      ' *S-1-5-32-545:(OI)(CI)RX *S-1-15-2-1:(OI)(CI)RX /C /Q');
    RunHidden(Icacls, '"' + AppDir + '\*" /reset /T /C /Q');
  end;
  Common := 'binPath= "\"' + Exe + '\"" obj= "NT AUTHORITY\LocalService" start= auto';
  if RunHidden(ExpandConstant('{sys}\sc.exe'), 'query ' + TvServiceName) = ERROR_SERVICE_DOES_NOT_EXIST then
    RunHidden(ExpandConstant('{sys}\sc.exe'), 'create ' + TvServiceName + ' ' + Common + ' DisplayName= "StreamLight"')
  else
    RunHidden(ExpandConstant('{sys}\sc.exe'), 'config ' + TvServiceName + ' ' + Common);
  RunHidden(ExpandConstant('{sys}\sc.exe'), 'description ' + TvServiceName + ' "Turns an LG webOS TV on and off with this PC."');
  RunHidden(ExpandConstant('{sys}\sc.exe'), 'failure ' + TvServiceName + ' reset= 86400 actions= restart/5000/restart/5000//0');
  RunHidden(ExpandConstant('{sys}\sc.exe'), 'sdset ' + TvServiceName + ' "' + TvServiceSddl + '"');

  // Its pairing (tv.json). LOCAL SERVICE (S-1-5-19) must write there.
  // ⚠️ 8.5.0 (security review): its own rights, not ProgramData's. Inherited, every user could
  // read tv.json — the TV's client key — and create files in the folder; and a folder made
  // beforehand by a user stayed theirs. Now owned by administrators, with SYSTEM and
  // administrators full and LOCAL SERVICE modify, and nothing for anyone else: StreamLight
  // itself never reads here, it asks the service through its pipe.
  DataDir := ExpandConstant('{commonappdata}\FoggyBytes\StreamLight\service');
  ForceDirectories(DataDir);
  RunHidden(Icacls, '"' + DataDir + '" /setowner *S-1-5-32-544 /T /C /Q');
  RunHidden(Icacls, '"' + DataDir + '" /inheritance:r /grant:r *S-1-5-18:(OI)(CI)F *S-1-5-32-544:(OI)(CI)F' +
                    ' *S-1-5-19:(OI)(CI)M /C /Q');
  RunHidden(Icacls, '"' + DataDir + '\*" /reset /T /C /Q');

  // ⚠️ 8.5.0: its log, in a folder of its own (service/tvstore.cpp, TvStore::logFolder). In the
  // closed folder above, users could not open it any more; here they may read but not write, so
  // the app copies it next to its own logs (LogsAndCache::copyServiceLog). It never holds the
  // key or the certificate. Owned by administrators for the same reason as the folder above.
  // The log the 8.4.0 service left beside tv.json goes.
  LogDir := ExpandConstant('{commonappdata}\FoggyBytes\StreamLight\logs');
  ForceDirectories(LogDir);
  RunHidden(Icacls, '"' + LogDir + '" /setowner *S-1-5-32-544 /T /C /Q');
  RunHidden(Icacls, '"' + LogDir + '" /inheritance:r /grant:r *S-1-5-18:(OI)(CI)F *S-1-5-32-544:(OI)(CI)F' +
                    ' *S-1-5-19:(OI)(CI)M *S-1-5-32-545:(OI)(CI)RX /C /Q');
  RunHidden(Icacls, '"' + LogDir + '\*" /reset /T /C /Q');
  DeleteFile(DataDir + '\service.log');
  DeleteFile(DataDir + '\service.log.1');

  // Started now so a TV already paired is followed from this moment, not from the next boot.
  RunHidden(ExpandConstant('{sys}\sc.exe'), 'start ' + TvServiceName);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  StopTvService;
  Result := '';
end;
procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then RegisterTvService;
end;
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then begin
    StopTvService;
    RunHidden(ExpandConstant('{sys}\sc.exe'), 'delete ' + TvServiceName);
  end;
end;