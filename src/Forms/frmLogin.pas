unit frmLogin;

interface

uses
  System.Classes, System.SysUtils, System.UITypes,
  Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.Dialogs, Vcl.Graphics,
  Data.DB, FireDAC.Comp.Client,
  DieVix.ConnectionManager;

type
  TfrmLogin = class(TForm)
  private
    FUserName: TEdit;
    FPassword: TEdit;
    FStatus: TLabel;
    procedure LoginClick(Sender: TObject);
    procedure SetupClick(Sender: TObject);
    procedure ReloadDefaults;
  public
    constructor Create(AOwner: TComponent); override;
    class function Execute: Boolean;
  end;

implementation

uses frmConnectionSetup;

constructor TfrmLogin.Create(AOwner: TComponent);
var
  L: TLabel;
  B: TButton;
begin
  inherited CreateNew(AOwner);
  Caption := 'DieVix Sign In';
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := 430;
  ClientHeight := 300;
  Font.Name := 'Segoe UI';
  Font.Size := 10;

  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(24, 20, 380, 25);
  L.Caption := 'Sign in with your Firebird account';
  L.Font.Size := 14;
  L.Font.Style := [fsBold];

  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(24, 65, 110, 22);
  L.Caption := 'Username';
  FUserName := TEdit.Create(Self);
  FUserName.Parent := Self;
  FUserName.SetBounds(145, 62, 255, 26);
  FUserName.TabOrder := 0;

  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(24, 105, 110, 22);
  L.Caption := 'Password';
  FPassword := TEdit.Create(Self);
  FPassword.Parent := Self;
  FPassword.SetBounds(145, 102, 255, 26);
  FPassword.PasswordChar := '*';
  FPassword.TabOrder := 1;

  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.SetBounds(24, 145, 376, 45);
  FStatus.WordWrap := True;
  FStatus.Font.Color := clWindowText;
  FStatus.Caption := 'Your account''s assigned application role will be used automatically.';

  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(145, 205, 120, 32);
  B.Caption := 'Sign In';
  B.Default := True;
  B.OnClick := LoginClick;
  B.TabOrder := 2;

  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(275, 205, 125, 32);
  B.Caption := 'Connection Setup';
  B.OnClick := SetupClick;
  B.TabOrder := 3;

  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(275, 245, 125, 30);
  B.Caption := 'Exit';
  B.Cancel := True;
  B.ModalResult := mrCancel;
  B.TabOrder := 4;

  ReloadDefaults;
end;

procedure TfrmLogin.ReloadDefaults;
var
  Cfg: TDatabaseConfig;
begin
  Cfg := TDieVixConnectionManager.Instance.Config;
  FUserName.Text := Cfg.UserName;
  FPassword.Clear;
end;

procedure TfrmLogin.LoginClick(Sender: TObject);
var
  Manager: TDieVixConnectionManager;
  Cfg, RuntimeCfg: TDatabaseConfig;
  Conn: TFDConnection;
  Q: TFDQuery;
  AssignedRole: string;
  ErrorMessage: string;
begin
  FStatus.Caption := '';
  try
    Manager := TDieVixConnectionManager.Instance;
    Cfg := Manager.Config;
    Cfg.UserName := Trim(FUserName.Text);
    Cfg.Password := FPassword.Text;
    Cfg.RoleName := '';
    Cfg.Validate;
    Manager.Config := Cfg;
    if not Manager.TestConnection(ErrorMessage) then
      raise Exception.Create(ErrorMessage);

    // Authenticate without an application role, then resolve the role Firebird
    // granted directly to this account. The login form never lets users choose
    // a stronger role than the administrator assigned.
    AssignedRole := '';
    Conn := Manager.GetConnection;
    Q := TFDQuery.Create(nil);
    try
      Q.Connection := Conn;
      Q.SQL.Text :=
        'SELECT TRIM(RDB$RELATION_NAME) AS ROLE_NAME ' +
        'FROM RDB$USER_PRIVILEGES ' +
        'WHERE RDB$PRIVILEGE = ''M'' AND RDB$OBJECT_TYPE = 13 ' +
        'AND RDB$USER_TYPE = 8 AND UPPER(RDB$USER) = UPPER(CURRENT_USER) ' +
        'AND RDB$RELATION_NAME IN ' +
        '(''DIEVIX_MANAGER'', ''DIEVIX_OPERATOR'', ''DIEVIX_READONLY'') ' +
        'ORDER BY RDB$RELATION_NAME';
      Q.Open;
      if not Q.Eof then
      begin
        AssignedRole := Trim(Q.FieldByName('ROLE_NAME').AsString);
        Q.Next;
        if not Q.Eof then
          raise Exception.Create('This account has multiple DieVix roles. Ask an administrator to assign exactly one role.');
      end;
      if AssignedRole = '' then
      begin
        Q.Close;
        Q.SQL.Text :=
          'SELECT 1 FROM RDB$USER_PRIVILEGES ' +
          'WHERE RDB$PRIVILEGE = ''M'' AND RDB$OBJECT_TYPE = 13 ' +
          'AND RDB$USER_TYPE = 8 AND UPPER(RDB$USER) = UPPER(CURRENT_USER) ' +
          'AND RDB$RELATION_NAME = ''RDB$ADMIN''';
        Q.Open;
        if not Q.IsEmpty then
          AssignedRole := 'RDB$ADMIN';
      end;
    finally
      Q.Free;
    end;

    Cfg.RoleName := AssignedRole;
    Manager.Config := Cfg;
    if not Manager.TestConnection(ErrorMessage) then
      raise Exception.Create(ErrorMessage);

    // Keep the username and selected role as a convenience, but never persist
    // the credential used for this login. Restore it in memory so the actual
    // application connection can authenticate after the login dialog closes.
    RuntimeCfg := Cfg;
    Cfg.Password := '';
    Manager.Config := Cfg;
    try
      Manager.SaveToIni;
    except
      on E: Exception do
        FStatus.Caption := 'Signed in, but connection preferences could not be saved: ' + E.Message;
    end;
    Manager.Config := RuntimeCfg;
    ModalResult := mrOk;
  except
    on E: Exception do
    begin
      FStatus.Font.Color := clMaroon;
      FStatus.Caption := 'Sign in failed: ' + E.Message;
    end;
  end;
end;

procedure TfrmLogin.SetupClick(Sender: TObject);
begin
  if TfrmConnectionSetup.Execute(Self) then
  begin
    TDieVixConnectionManager.Instance.LoadFromIni;
    ReloadDefaults;
    FStatus.Caption := 'Connection settings loaded. Your assigned role is detected at sign-in.';
  end;
end;

class function TfrmLogin.Execute: Boolean;
var
  Form: TfrmLogin;
begin
  Form := TfrmLogin.Create(nil);
  try
    Result := Form.ShowModal = mrOk;
  finally
    Form.Free;
  end;
end;

end.
