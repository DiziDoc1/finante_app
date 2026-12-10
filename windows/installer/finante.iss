; Inno Setup script for the Windows installer.
; Built by .github/workflows/release.yml:  ISCC /DAppVersion=1.2.3 finante.iss
#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#define AppName "Finanțe"
#define AppExe "finante_app.exe"
#define BuildDir "..\..\build\windows\x64\runner\Release"
#define SyncPort "8787"
#define FwRule "Finante - sincronizare telefon"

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

[CustomMessages]
ro.FirewallTask=Permite sincronizarea cu telefonul doar în rețelele private (Windows cere o singură dată acordul de administrator)
en.FirewallTask=Allow phone sync on private networks only (Windows asks once for administrator approval)

[Tasks]
Name: "firewall"; Description: "{cm:FirewallTask}"

[Run]
; Firewall: one elevated cmd sets both rules, so Windows does not show its own
; "allow access" prompt on first start and the sync port is never open on
; public networks: allowed on private networks from the local subnet only,
; blocked on public and domain networks. Added only once (FirewallRuleMissing),
; so in-app updates don't ask for administrator approval again.
Filename: "{cmd}"; Parameters: "/c netsh advfirewall firewall delete rule name=""{#FwRule}"" & netsh advfirewall firewall add rule name=""{#FwRule}"" dir=in action=allow program=""{app}\{#AppExe}"" protocol=TCP localport={#SyncPort} profile=private remoteip=localsubnet & netsh advfirewall firewall add rule name=""{#FwRule}"" dir=in action=block program=""{app}\{#AppExe}"" profile=public,domain"; Verb: "runas"; Flags: shellexec runhidden waituntilterminated; Tasks: firewall; Check: FirewallRuleMissing; StatusMsg: "Firewall..."
Filename: "{app}\{#AppExe}"; Description: "Pornește {#AppName}"; Flags: nowait postinstall skipifsilent
; In-app update: the app runs this installer with /SILENT /relaunch=1 and exits;
; start the new version once the files are in place.
Filename: "{app}\{#AppExe}"; Flags: nowait; Check: ShouldRelaunch

[UninstallRun]
Filename: "{cmd}"; Parameters: "/c netsh advfirewall firewall delete rule name=""{#FwRule}"""; Verb: "runas"; Flags: shellexec runhidden waituntilterminated; Tasks: firewall; RunOnceId: "RemoveFirewallRule"

[Code]
function FirewallRuleMissing: Boolean;
var
  Code: Integer;
begin
  Result := (not Exec(ExpandConstant('{sys}\netsh.exe'),
    'advfirewall firewall show rule name="{#FwRule}"', '', SW_HIDE, ewWaitUntilTerminated, Code))
    or (Code <> 0);
end;

function ShouldRelaunch: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:relaunch|0}') = '1');
end;
