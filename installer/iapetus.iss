; iapetus Inno Setup installer script
; Builds a self-contained installer for the iapetus demo GUI.
; No VC redistributable required -- built with MinGW, runtime bundled by windeployqt.

#define MyAppName "iapetus"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Bruker"
#define MyAppURL "https://www.bruker.com"
#define MyAppExeName "iapetus.exe"
#define MyAppDisplayName "Iapetus - Panthalassa Operator GUI"

; Path to the windeployqt output (build directory with exe + all DLLs)
; Override on command line: /DBuildDir=C:\path\to\build
#ifndef BuildDir
  #define BuildDir "..\build"
#endif

[Setup]
AppId={{7A3F8C2E-1D4B-4E6A-9F0C-2B8D5E7A1C3F}
AppName={#MyAppDisplayName}
AppVersion={#MyAppVersion}
VersionInfoVersion={#MyAppVersion}
AppVerName={#MyAppDisplayName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppDisplayName}
AppCopyright=Copyright (C) 2025-2026, Bruker Corporation.
LicenseFile=..\LICENSE
SetupLogging=yes

; No admin required -- installs per-user by default
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

; Icon from resources (will create an .ico from the SVG at build time,
; or use a placeholder if not available)
; SetupIconFile=..\resources\icons\iapetus.ico
; UninstallDisplayIcon={app}\{#MyAppExeName}

Compression=lzma2
SolidCompression=yes
OutputBaseFilename=iapetus-{#MyAppVersion}-setup
OutputDir=output

ArchitecturesInstallIn64BitMode=x64compatible

; Modern visual style
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "demomode"; Description: "Create shortcut for Demo Mode (no backend required)"; GroupDescription: "Shortcuts:"

[Files]
; Main executable
Source: "{#BuildDir}\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion

; All Qt DLLs deployed by windeployqt (top-level only, subdirs handled below)
Source: "{#BuildDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion

; Qt plugin and QML directories (skipifsourcedoesntexist for optional ones)
Source: "{#BuildDir}\iconengines\*"; DestDir: "{app}\iconengines"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\imageformats\*"; DestDir: "{app}\imageformats"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\platforms\*"; DestDir: "{app}\platforms"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\styles\*"; DestDir: "{app}\styles"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\tls\*"; DestDir: "{app}\tls"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\networkinformation\*"; DestDir: "{app}\networkinformation"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\multimedia\*"; DestDir: "{app}\multimedia"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\qml\*"; DestDir: "{app}\qml"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\translations\*"; DestDir: "{app}\translations"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist
Source: "{#BuildDir}\generic\*"; DestDir: "{app}\generic"; Flags: ignoreversion recursesubdirs createallsubdirs skipifsourcedoesntexist

; MinGW runtime DLLs (bundled by windeployqt, but be explicit)
Source: "{#BuildDir}\libgcc_s_seh-1.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#BuildDir}\libstdc++-6.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#BuildDir}\libwinpthread-1.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

; Example config
Source: "..\config.json.example"; DestDir: "{app}"; DestName: "config.json.example"; Flags: ignoreversion

[Icons]
; Start menu: normal launch (connects to backend)
Name: "{group}\{#MyAppDisplayName}"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"
; Start menu: demo mode
Name: "{group}\{#MyAppDisplayName} (Demo)"; Filename: "{app}\{#MyAppExeName}"; Parameters: "--demo"; WorkingDir: "{app}"; Tasks: demomode
; Start menu: uninstall
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"
; Desktop: demo mode shortcut
Name: "{autodesktop}\{#MyAppDisplayName} (Demo)"; Filename: "{app}\{#MyAppExeName}"; Parameters: "--demo"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
; Offer to launch after install
Filename: "{app}\{#MyAppExeName}"; Parameters: "--demo"; Description: "Launch {#MyAppDisplayName} in Demo Mode"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Clean up any runtime-generated files in the install directory
Type: filesandordirs; Name: "{app}\cache"
