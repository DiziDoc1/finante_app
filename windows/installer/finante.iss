; Inno Setup script for the Windows installer.
; Built by .github/workflows/release.yml:  ISCC /DAppVersion=1.2.3 finante.iss
#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#define AppName "Finanțe"
#define AppExe "finante_app.exe"
#define BuildDir "..\..\build\windows\x64\runner\Release"

[Setup]
AppId={{6E1C2F4A-8B3D-4E7A-9C51-0F2D7A9B3E11}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Finante
VersionInfoVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\Finante
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
OutputDir=..\..\build\installer
OutputBaseFilename=Finante-Setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes

[Languages]
Name: "ro"; MessagesFile: "Romanian.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; IconFilename: "{app}\{#AppExe}"
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{group}\Dezinstalează {#AppName}"; Filename: "{uninstallexe}"

[Run]
Filename: "{app}\{#AppExe}"; Description: "Pornește {#AppName}"; Flags: nowait postinstall skipifsilent
; In-app update: the app runs this installer with /SILENT /relaunch=1 and exits;
; start the new version once the files are in place.
Filename: "{app}\{#AppExe}"; Flags: nowait; Check: ShouldRelaunch

[Code]
function ShouldRelaunch: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:relaunch|0}') = '1');
end;
