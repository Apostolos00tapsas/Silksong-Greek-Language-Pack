; Silksong Greek Language Pack - Inno Setup scaffold
; Build only after the payload and dependency/license audit are complete.

#define AppName "Silksong Greek Language Pack"
#define AppVersion "0.1.0"

[Setup]
AppId={{8F9F76A2-51C7-4C3D-AB21-7B7B7A0A3E12}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Apostolos00tapsas
DefaultDirName={code:GetGameDir}
DisableDirPage=no
DefaultGroupName={#AppName}
UninstallDisplayName={#AppName}
OutputDir=..\..\dist
OutputBaseFilename=Silksong-Greek-Setup-{#AppVersion}
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=lowest
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
Uninstallable=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
; Payload will be populated only with verified, redistributable files.
; Never add Hollow Knight: Silksong game files here.
Source: "..\..\payload\*"; DestDir: "{code:GetGameDir}"; Flags: recursesubdirs createallsubdirs ignoreversion; Check: PayloadReady

[Code]
var
  GameDirPageValue: string;

function GetGameDir(Param: string): string;
begin
  Result := GameDirPageValue;
  if Result = '' then
    Result := ExpandConstant('{autopf}\Steam\steamapps\common\Hollow Knight Silksong');
end;

function PayloadReady: Boolean;
begin
  Result := DirExists(ExpandConstant('{src}\..\..\payload'));
end;

function InitializeSetup(): Boolean;
begin
  GameDirPageValue := ExpandConstant('{autopf}\Steam\steamapps\common\Hollow Knight Silksong');
  Result := True;
end;

; TODO before release:
; - Implement Steam library discovery via Steam registry + libraryfolders.vdf.
; - Validate game executable and supported build.
; - Back up existing files before copying.
; - Apply BepInEx console=false while preserving disk logging.
; - Configure CustomFont and Greek language selection.
; - Write an ownership manifest and restore backups on uninstall.
; - Do not claim a release-ready installer until clean-machine tests pass.
