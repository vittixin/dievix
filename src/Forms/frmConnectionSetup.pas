unit frmConnectionSetup;

interface

uses
  System.Classes, System.SysUtils, System.IOUtils, System.UITypes,
  Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.Dialogs,
  DieVix.ConnectionManager;

type
  TfrmConnectionSetup = class(TForm)
  private
    FMode: TComboBox;
    FServer, FPort, FDatabase, FUser, FPassword, FLibrary, FTimeout: TEdit;
    FStatus: TLabel;
    function AddEdit(const ACaption: string; const ATop: Integer): TEdit;
    function ReadConfig: TDatabaseConfig;
    procedure TestClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    class function Execute(AOwner: TComponent): Boolean;
  end;

implementation

uses DieVix.Domain;

function TfrmConnectionSetup.AddEdit(const ACaption: string; const ATop: Integer): TEdit;
var L: TLabel;
begin
  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(20, ATop + 4, 150, 20);
  L.Caption := ACaption;
  Result := TEdit.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(180, ATop, 380, 25);
end;

constructor TfrmConnectionSetup.Create(AOwner: TComponent);
var
  Cfg: TDatabaseConfig;
  L: TLabel;
  B: TButton;
begin
  inherited CreateNew(AOwner);
  Caption := 'DieVix - Database Connection';
  Position := poScreenCenter;
  BorderStyle := bsDialog;
  ClientWidth := 590;
  ClientHeight := 490;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(20, 16, 550, 38);
  L.WordWrap := True;
  L.Caption := 'Connect to your shared Firebird server, or select Embedded for a standalone workstation.';
  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(20, 65, 150, 20);
  L.Caption := 'Connection mode';
  FMode := TComboBox.Create(Self);
  FMode.Parent := Self;
  FMode.SetBounds(180, 60, 380, 25);
  FMode.Style := csDropDownList;
  FMode.Items.Add('Server (LAN / localhost)');
  FMode.Items.Add('Embedded (standalone)');
  FServer := AddEdit('Server hostname / IP', 96);
  FPort := AddEdit('Port', 132);
  FDatabase := AddEdit('Database alias / path', 168);
  FUser := AddEdit('Firebird username', 204);
  FPassword := AddEdit('Password', 240);
  FPassword.PasswordChar := '*';
  FLibrary := AddEdit('Firebird client DLL', 276);
  FLibrary.Width := 290;
  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(478, 275, 82, 27);
  B.Caption := 'Browse...';
  B.OnClick := BrowseClick;
  FTimeout := AddEdit('Timeout (seconds)', 312);
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.SetBounds(20, 350, 550, 58);
  FStatus.WordWrap := True;
  FStatus.Caption := 'Sign in with your Firebird account after saving. DieVix automatically uses the application role assigned to that account.';
  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(180, 440, 120, 32);
  B.Caption := 'Test Connection';
  B.OnClick := TestClick;
  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(310, 440, 120, 32);
  B.Caption := 'Save';
  B.Default := True;
  B.OnClick := SaveClick;
  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(440, 440, 120, 32);
  B.Caption := 'Cancel';
  B.Cancel := True;
  B.ModalResult := mrCancel;
  Cfg := TDieVixConnectionManager.Instance.Config;
  FMode.ItemIndex := Ord(Cfg.Mode);
  FServer.Text := Cfg.Server;
  FPort.Text := IntToStr(Cfg.Port);
  FDatabase.Text := Cfg.Database;
  FUser.Text := Cfg.UserName;
  FPassword.Text := Cfg.Password;
  FLibrary.Text := Cfg.VendorLib;
  FTimeout.Text := IntToStr(Cfg.ConnectionTimeoutSec);
end;

function TfrmConnectionSetup.ReadConfig: TDatabaseConfig;
begin
  Result := TDieVixConnectionManager.Instance.Config;
  Result.Mode := TConnectionMode(FMode.ItemIndex);
  Result.Server := Trim(FServer.Text);
  Result.Port := StrToInt(Trim(FPort.Text));
  Result.Database := Trim(FDatabase.Text);
  Result.UserName := Trim(FUser.Text);
  Result.Password := FPassword.Text;
  Result.RoleName := '';
  Result.VendorLib := Trim(FLibrary.Text);
  Result.ConnectionTimeoutSec := StrToInt(Trim(FTimeout.Text));
  Result.Database := Result.ResolveDatabase(ExtractFilePath(TDieVixConnectionManager.Instance.IniPath));
  Result.Validate;
end;

procedure TfrmConnectionSetup.TestClick(Sender: TObject);
var M: TDieVixConnectionManager; Error: string;
begin
  M := nil;
  try
    M := TDieVixConnectionManager.Create;
    M.Config := ReadConfig;
    if not M.TestConnection(Error) then
      raise EDieVixValidationException.Create(Error);
    FStatus.Caption := 'Connection successful. Your settings have not been saved yet.';
  except
    on E: Exception do FStatus.Caption := 'Connection failed: ' + E.Message;
  end;
  M.Free;
end;

procedure TfrmConnectionSetup.SaveClick(Sender: TObject);
var M: TDieVixConnectionManager; Error: string;
begin
  M := nil;
  try
    M := TDieVixConnectionManager.Create;
    M.Config := ReadConfig;
    if not M.TestConnection(Error) then
      raise EDieVixValidationException.Create(Error);
    M.SaveToIni(TDieVixConnectionManager.Instance.IniPath);
    ModalResult := mrOk;
  except
    on E: Exception do FStatus.Caption := 'Settings were not saved: ' + E.Message;
  end;
  M.Free;
end;

procedure TfrmConnectionSetup.BrowseClick(Sender: TObject);
var D: TOpenDialog;
begin
  D := TOpenDialog.Create(Self);
  try
    D.Filter := 'Firebird client library (fbclient.dll)|fbclient.dll';
    D.Options := D.Options + [ofFileMustExist];
    if D.Execute then FLibrary.Text := D.FileName;
  finally D.Free; end;
end;

class function TfrmConnectionSetup.Execute(AOwner: TComponent): Boolean;
var F: TfrmConnectionSetup;
begin
  F := TfrmConnectionSetup.Create(AOwner);
  try Result := F.ShowModal = mrOk; finally F.Free; end;
end;

end.
