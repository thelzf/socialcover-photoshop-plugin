; Social-Cover - instalador Windows (.exe) gerado com Inno Setup 6.3+
; Compilar:  iscc /DAppVersion=1.0.0 /DSourceDir=..\..\dist\SocialCover-1.0.0 SocialCover.iss
; O .exe copia os arquivos e roda install.ps1, que detecta as versões do
; Photoshop (CS6 ... 2026) e instala o plugin na pasta certa de cada uma.

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\dist\SocialCover-" + AppVersion
#endif

[Setup]
AppId={{6C1E4B2A-5D7F-4B8E-9A31-50C1A1C0FE11}
AppName=Social-Cover para Photoshop
AppVersion={#AppVersion}
AppPublisher=Social-Cover
DefaultDirName={autopf}\Social-Cover
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x86compatible x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\dist
OutputBaseFilename=SocialCover-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName=Social-Cover para Photoshop
CloseApplications=no

[Languages]
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Messages]
ptbr.WelcomeLabel2=Este assistente vai instalar o Social-Cover em todas as versões do Photoshop encontradas neste computador (CS6 até as versões mais recentes).%n%nFeche o Photoshop antes de continuar.

[Files]
Source: "{#SourceDir}\install.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\payload\*"; DestDir: "{app}\payload"; Flags: ignoreversion recursesubdirs createallsubdirs

[UninstallRun]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\install.ps1"" -Uninstall -Quiet"; Flags: runhidden waituntilterminated; RunOnceId: "RemoveSocialCover"

[UninstallDelete]
Type: files; Name: "{app}\install-log.txt"

[Code]
function ReadLog(Path: String): String;
var
  Raw: AnsiString;
begin
  Result := '';
  if LoadStringFromFile(Path, Raw) then begin
    Result := String(Raw);
    if Copy(Result, 1, 3) = #$EF#$BB#$BF then
      Delete(Result, 1, 3);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  LogPath, Params, Msg: String;
begin
  if CurStep = ssPostInstall then begin
    LogPath := ExpandConstant('{app}\install-log.txt');
    DeleteFile(LogPath);
    Params := '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\install.ps1') +
              '" -Payload "' + ExpandConstant('{app}\payload') + '" -Quiet -LogFile "' + LogPath + '"';
    if not Exec('powershell.exe', Params, '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      ResultCode := -1;
    Msg := ReadLog(LogPath);
    if ResultCode = 0 then
      MsgBox(Msg, mbInformation, MB_OK)
    else if ResultCode = 3 then
      MsgBox('Nenhuma versão do Photoshop foi encontrada neste computador.' + #13#10 +
             'Instale o Photoshop (CS6 ou mais recente) e rode o instalador novamente.', mbError, MB_OK)
    else
      MsgBox('A instalação terminou com problemas (código ' + IntToStr(ResultCode) + '):' + #13#10#13#10 + Msg, mbError, MB_OK);
  end;
end;
