; Silksong Greek Language Pack - transactional Inno Setup installer
; Build after scripts/Prepare-Release.ps1 has produced build\payload.
; No Hollow Knight game binaries are bundled.

#define AppName "Silksong Greek Language Pack"
#define AppVersion "0.1.0"
#define GameExe "Hollow Knight Silksong.exe"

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
SetupLogging=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
; The payload is staged to the installer's temporary directory. The deploy
; script alone writes into the selected game folder after making backups.
Source: "..\..\build\payload\*"; DestDir: "{tmp}\SilksongGreekPayload"; Flags: recursesubdirs createallsubdirs
Source: "..\..\scripts\Deploy-Payload.ps1"; DestDir: "{app}\.SilksongGreek"; Flags: ignoreversion
Source: "..\..\build\metadata\THIRD-PARTY-MANIFEST.json"; DestDir: "{app}\.SilksongGreek"; Flags: ignoreversion
Source: "..\..\build\metadata\THIRD-PARTY-STAGING.json"; DestDir: "{app}\.SilksongGreek"; Flags: ignoreversion
Source: "..\..\docs\THIRD-PARTY-NOTICES.md"; DestDir: "{app}\.SilksongGreek"; DestName: "THIRD-PARTY-NOTICES.md"; Flags: ignoreversion
Source: "..\..\licenses\*"; DestDir: "{app}\.SilksongGreek\licenses"; Flags: recursesubdirs createallsubdirs ignoreversion

[Code]
var
  ValidationError: string;

function NormalizeSteamPath(Value: string): string;
begin
  StringChangeEx(Value, '/', '\', True);
  Result := Value;
end;

function IsValidGameDir(Path: string): Boolean; forward;

function GetGameDir(Param: string): string;
var
  SteamPath, LibraryFile, LineText, LibraryPath, Candidate: string;
  Lines: TArrayOfString;
  I, P, P2: Integer;
begin
  Result := '';
  if RegQueryStringValue(HKCU, 'Software\Valve\Steam', 'SteamPath', SteamPath) then
  begin
    SteamPath := NormalizeSteamPath(SteamPath);
    Candidate := AddBackslash(SteamPath) + 'steamapps\common\Hollow Knight Silksong';
    if IsValidGameDir(Candidate) then
    begin
      Result := Candidate;
      exit;
    end;
    LibraryFile := AddBackslash(SteamPath) + 'steamapps\libraryfolders.vdf';
    if LoadStringsFromFile(LibraryFile, Lines) then
    begin
      for I := 0 to GetArrayLength(Lines) - 1 do
      begin
        LineText := Trim(Lines[I]);
        P := Pos('"path"', LineText);
        if P > 0 then
        begin
          LineText := Copy(LineText, P + 6, MaxInt);
          P := Pos('"', LineText);
          if P > 0 then
          begin
            LineText := Copy(LineText, P + 1, MaxInt);
            P2 := Pos('"', LineText);
            if P2 > 0 then
            begin
              LibraryPath := Copy(LineText, 1, P2 - 1);
              StringChangeEx(LibraryPath, '\\', '\', True);
              Candidate := AddBackslash(NormalizeSteamPath(LibraryPath)) + 'steamapps\common\Hollow Knight Silksong';
              if IsValidGameDir(Candidate) then
              begin
                Result := Candidate;
                exit;
              end;
            end;
          end;
        end;
      end;
    end;
  end;
  Result := ExpandConstant('{autopf}\Steam\steamapps\common\Hollow Knight Silksong');
end;

function IsValidGameDir(Path: string): Boolean;
begin
  Result := FileExists(AddBackslash(Path) + '{#GameExe}');
end;

function InitializeSetup(): Boolean;
begin
  ValidationError := '';
  Result := True;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = wpSelectDir then
  begin
    if not IsValidGameDir(WizardDirValue) then
    begin
      MsgBox('The selected folder does not contain Hollow Knight Silksong.exe.' + #13#10 +
        'Select the actual game installation folder, not the Steam library root.', mbError, MB_OK);
      Result := False;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  Params: string;
  PowerShell, ExistingScript, ExistingManifest: string;
begin
  PowerShell := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
  ExistingScript := ExpandConstant('{app}\.SilksongGreek\Deploy-Payload.ps1');
  ExistingManifest := ExpandConstant('{app}\.SilksongGreek\state\manifest.json');

  if CurStep = ssInstall then
  begin
    if FileExists(ExistingManifest) then
    begin
      if not FileExists(ExistingScript) then
        RaiseException('An earlier installation backup was found but its restore script is missing. Restore it manually before continuing.');
      Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + ExistingScript +
        '" -Mode Uninstall -GameDir "' + ExpandConstant('{app}') + '" -StateDir "' +
        ExpandConstant('{app}\.SilksongGreek\state') + '"';
      if not Exec(PowerShell, Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
        RaiseException('Could not restore the previous version. Upgrade has been stopped.');
      if ResultCode <> 0 then
        RaiseException('Previous version could not be restored. Upgrade has been stopped to protect the game files.');
    end;
  end;

  if CurStep = ssPostInstall then
  begin
    Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' +
      ExpandConstant('{app}\.SilksongGreek\Deploy-Payload.ps1') + '" -Mode Install -GameDir "' +
      ExpandConstant('{app}') + '" -PayloadDir "' + ExpandConstant('{tmp}\SilksongGreekPayload') +
      '" -StateDir "' + ExpandConstant('{app}\.SilksongGreek\state') + '"';
    if not Exec(PowerShell, Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      RaiseException('Could not start the deployment script. No payload was installed.');
    if ResultCode <> 0 then
      RaiseException('Installation failed. The deployment script attempted to restore the previous files. Check the installer log for details.');
    if FileExists(ExpandConstant('{app}\\.SilksongGreek\\state\\language-selection-pending.txt')) then
      MsgBox('The installer could not identify an existing Silksong save profile or active Steam account. Start Steam and run this installer again to set Greek automatically, or select EL once from the in-game language menu.', mbInformation, MB_OK);
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
  Params: string;
  PowerShell: string;
begin
  if CurUninstallStep = usUninstall then
  begin
    PowerShell := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
    Params := '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' +
      ExpandConstant('{app}\.SilksongGreek\Deploy-Payload.ps1') + '" -Mode Uninstall -GameDir "' +
      ExpandConstant('{app}') + '" -StateDir "' + ExpandConstant('{app}\.SilksongGreek\state') + '"';
    if not Exec(PowerShell, Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      RaiseException('Could not start restore. Uninstallation has been stopped to protect the existing game files.');
    if ResultCode <> 0 then
      RaiseException('Restore failed. Uninstallation has been stopped; your backup files remain in .SilksongGreek\\state.');
  end;
end;
