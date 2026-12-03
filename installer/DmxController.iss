; Inno Setup script for DmxController.
; Built by .github/workflows/release.yml after "dotnet publish" has produced
; publish\win-x64\DmxController.exe. Local build (Inno Setup 6 installed):
;   ISCC.exe /DAppVersion=2.0.0 installer\DmxController.iss
; The installer goes to dist\DmxController-<version>-setup.exe.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

#define AppName "DmxController"
#define AppExe "DmxController.exe"
#define Publish "..\publish\win-x64"

[Setup]
; Fixed id: lets a new version upgrade the installed one. Never change it.
AppId={{8E4C2B17-5D3A-4F6E-9C21-7A0B3D5E9F42}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Techmelec
AppPublisherURL=https://github.com/Tom-Rfid/DmxCtrl
AppSupportURL=https://github.com/Tom-Rfid/DmxCtrl/issues
AppUpdatesURL=https://github.com/Tom-Rfid/DmxCtrl/releases
; Per-user install by default (no administrator rights needed); the user can
; choose an install for all users in the first page.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
LicenseFile=..\LICENSE
UninstallDisplayIcon={app}\{#AppExe}
OutputDir=..\dist
OutputBaseFilename={#AppName}-{#AppVersion}-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#Publish}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\examples\README.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\examples\*.json"; DestDir: "{app}\Examples"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{group}\Examples"; Filename: "{app}\Examples"
Name: "{group}\README"; Filename: "{app}\README.txt"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; The user's configurations live in %APPDATA%\DmxController and are kept on
; uninstall and upgrade.
