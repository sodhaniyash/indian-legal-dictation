; Builds Indian-Legal-Dictation-Setup.exe with Inno Setup 6.5 or later:
;   ISCC windows\installer.iss
; Installs for the current user only, so no administrator password is needed.
#define HandyVersion "0.10.3"
#define HandyFile "Handy_" + HandyVersion + "_x64-setup.exe"
#define HandySha "aefe94ed92b2caa89813827fbc08e230b2809edda9c381a0f7e576353d7d437a"
#define HandySize 17215632
#define ModelFile "cohere-transcribe-2.0-nano-Q8_0.gguf"
#define ModelSha "2afb16bce03e75f2c25aefc3dbc0eaba8734a98a6ddb3bba50147d6b6fcbcd89"

[Setup]
AppId={{7B0C6C0E-6C1B-4B7E-9C55-1D1A5B1E8F31}
AppName=Indian Legal Dictation
AppVersion=0.3.0
AppPublisher=sodhaniyash
AppPublisherURL=https://github.com/sodhaniyash/indian-legal-dictation
DefaultDirName={localappdata}\Programs\Indian Legal Dictation
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
DisableWelcomePage=no
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
WizardStyle=modern
SetupIconFile=icon.ico
OutputBaseFilename=Indian-Legal-Dictation-Setup
OutputDir=..\dist
Compression=lzma2
SetupLogging=yes
UninstallDisplayName=Indian Legal Dictation
UninstallDisplayIcon={app}\Dictation.exe

[Messages]
WelcomeLabel1=Dictation for Indian lawyers
WelcomeLabel2=You speak, and your words are typed in Word, email or any other program.%n%nThis is free. It downloads about 600 MB once, so please stay connected to the internet. After that it works without internet, and your voice stays on this computer.%n%nClick Next to begin.
FinishedHeadingLabel=Dictation is ready
FinishedLabelNoIcons=Press Ctrl + Space, speak, then press it again.%n%nClick Finish to practise.
FinishedLabel=Press Ctrl + Space, speak, then press it again.%n%nClick Finish to practise.

[Files]
Source: "..\dist\Dictation.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\transcription.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\legal-words.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\legal-fixes.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
; Downloaded while installing, and checked against a fixed SHA-256.
Source: "https://github.com/cjpais/Handy/releases/download/v{#HandyVersion}/{#HandyFile}"; DestName: "handy-setup.exe"; DestDir: "{tmp}"; \
  Hash: "{#HandySha}"; ExternalSize: {#HandySize}; Flags: external download ignoreversion deleteafterinstall; Check: NeedHandy
Source: "https://huggingface.co/handy-computer/cohere-transcribe-2.0-nano-gguf/resolve/e964315c3683c5c767418452ccce0819f455ac11/{#ModelFile}"; DestName: "{#ModelFile}"; \
  DestDir: "{userappdata}\com.pais.handy\models"; Hash: "{#ModelSha}"; ExternalSize: 527797280; \
  Flags: external download ignoreversion uninsneveruninstall; Check: NeedModel

[Icons]
Name: "{autoprograms}\Indian Legal Dictation"; Filename: "{app}\Dictation.exe"
Name: "{autodesktop}\Indian Legal Dictation"; Filename: "{app}\Dictation.exe"

[Run]
Filename: "{tmp}\handy-setup.exe"; Parameters: "/S"; StatusMsg: "Installing Handy, the free app that listens and types..."; Check: NeedHandy
Filename: "{app}\Dictation.exe"; Parameters: "/setup"; StatusMsg: "Adding legal words..."
Filename: "{app}\Dictation.exe"; Description: "Practise now"; Flags: postinstall nowait skipifsilent

[UninstallRun]
Filename: "{app}\Dictation.exe"; Parameters: "/remove"; RunOnceId: "remove"

[Code]
var
  Checked, Need: Boolean;

function HandyVersionAt(Dir: String): Int64;
begin
  if not GetPackedVersion(AddBackslash(Dir) + 'handy.exe', Result) then
    Result := 0;
end;

{ Install Handy if it is missing, or older than the version this was tested with. }
function NeedHandy: Boolean;
var
  Wanted, Found: Int64;
begin
  if not Checked then
  begin
    StrToVersion('{#HandyVersion}', Wanted);
    Found := HandyVersionAt(ExpandConstant('{localappdata}\Handy'));
    if Found = 0 then Found := HandyVersionAt(ExpandConstant('{localappdata}\Programs\Handy'));
    if Found = 0 then Found := HandyVersionAt(ExpandConstant('{commonpf64}\Handy'));
    Need := ComparePackedVersion(Found, Wanted) < 0;
    Checked := True;
  end;
  Result := Need;
end;

function NeedModel: Boolean;
begin
  Result := not FileExists(ExpandConstant('{userappdata}\com.pais.handy\models\{#ModelFile}'));
end;
