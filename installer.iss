#define MyAppName "Focus Planner"
#define MyAppVersion "2.4.0-beta.1"
#ifndef StageDir
#define StageDir "dist\stage"
#endif
[Setup]
AppId={{1A6F9E5A-70AB-4B64-B57F-841C4E882DA1}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={localappdata}\Programs\FocusPlanner
DefaultGroupName={#MyAppName}
PrivilegesRequired=lowest
#if VER >= EncodeVer(6, 3, 0)
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#else
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
#endif
OutputDir=dist
OutputBaseFilename=FocusPlanner-Setup-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\FocusPlanner.exe
[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"
Name: "startup"; Description: "Start Focus Planner with Windows"; GroupDescription: "Startup:"; Flags: unchecked
[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{group}\Focus Planner"; Filename: "{app}\FocusPlanner.exe"
Name: "{autodesktop}\Focus Planner"; Filename: "{app}\FocusPlanner.exe"; Tasks: desktopicon
[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "FocusPlanner"; ValueData: """{app}\FocusPlanner.exe"""; Tasks: startup; Flags: uninsdeletevalue
[UninstallDelete]
Type: files; Name: "{app}\FocusPlanner.exe"
[Run]
Filename: "{app}\FocusPlanner.exe"; Description: "Launch Focus Planner"; Flags: nowait postinstall skipifsilent
[Code]
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'FocusPlanner');
end;
