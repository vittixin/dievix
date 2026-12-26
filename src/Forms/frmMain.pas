unit frmMain;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  Main Application Desktop Shell
==============================================================================}

interface

uses
  Winapi.Windows, Winapi.Messages, Winapi.ShellAPI, System.SysUtils, System.Variants,
  System.Classes, System.IOUtils,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  Vcl.ComCtrls, Vcl.Menus, System.Generics.Collections, System.UITypes,
  FireDAC.Comp.Client,
  DieVix.Domain, DieVix.ConnectionManager, DieVix.MasterDataService,
  frmCylinderMaster, frmMachineMaster, frmMachineCylinderMatrix,
  frmCustomerMaster, frmMediaMaster, frmDieStatusMaster, frmSettings,
  DieVix.DieService, frmDieRegister, frmKeylineCalculator, frmBackup,
  DieVix.FlatbedDieService, frmFlatbedDieRegister, DieVix.BackupService,
  frmConnectionSetup, frmUserAccess, frmAuditLog, frmPurgeData;

type
  TfrmMain = class(TForm)
    pnlHeader: TPanel;
    lblAppTitle: TLabel;
    lblTagline: TLabel;
    pnlSidebar: TPanel;
    btnDieRegister: TButton;
    btnFlatbedRegister: TButton;
    btnKeylineCalc: TButton;
    btnCylinders: TButton;
    btnMachines: TButton;
    btnMatrix: TButton;
    btnCustomers: TButton;
    btnMedia: TButton;
    btnStatuses: TButton;
    btnSettings: TButton;
    btnBackup: TButton;
    btnUserAccess: TButton;
    pnlContent: TPanel;
    pnlDashboardCards: TPanel;
    cardDies: TPanel;
    lblCountDies: TLabel;
    lblTitleDies: TLabel;
    cardCylinders: TPanel;
    lblCountCylinders: TLabel;
    lblTitleCylinders: TLabel;
    cardMachines: TPanel;
    lblCountMachines: TLabel;
    lblTitleMachines: TLabel;
    cardCustomers: TPanel;
    lblCountCustomers: TLabel;
    lblTitleCustomers: TLabel;
    cardMedia: TPanel;
    lblCountMedia: TLabel;
    lblTitleMedia: TLabel;
    pnlQuickActions: TPanel;
    lblQuickActions: TLabel;
    btnQuickDieRegister: TButton;
    btnQuickMatrix: TButton;
    btnQuickCylinder: TButton;
    btnQuickCustomer: TButton;
    btnQuickSettings: TButton;
    btnQuickKeylineCalc: TButton;
    btnQuickBackup: TButton;
    btnQuickFlatbed: TButton;
    statBar: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnDieRegisterClick(Sender: TObject);
    procedure btnFlatbedRegisterClick(Sender: TObject);
    procedure btnKeylineCalcClick(Sender: TObject);
    procedure btnCylindersClick(Sender: TObject);
    procedure btnMachinesClick(Sender: TObject);
    procedure btnMatrixClick(Sender: TObject);
    procedure btnCustomersClick(Sender: TObject);
    procedure btnMediaClick(Sender: TObject);
    procedure btnStatusesClick(Sender: TObject);
    procedure btnSettingsClick(Sender: TObject);
    procedure btnBackupClick(Sender: TObject);
    procedure btnUserAccessClick(Sender: TObject);
  private
    FService: TMasterDataService;
    FDieService: TDieService;
    FFlatbedService: TFlatbedDieService;
    FConnectionTimer: TTimer;
    FWasConnectionAvailable: Boolean;
    FMainMenu: TMainMenu;
    FAdminMenu: TMenuItem;
    FMenuMirrors: TDictionary<TMenuItem, TButton>;
    FMnuAuditLog: TMenuItem;
    FMnuConnectionSetup: TMenuItem;
    FMnuPurgeData: TMenuItem;
    procedure RefreshDashboard;
    procedure UpdateStatusBar;
    procedure CheckConnectionHealth(Sender: TObject);
    function ResolveMigrationsDir: string;
    function AddMenuItem(AParent: TMenuItem; const ACaption: string;
      AHandler: TNotifyEvent = nil; AShortCut: TShortCut = 0;
      AMirror: TButton = nil): TMenuItem;
    procedure BuildMenus;
    procedure SyncMenuAccess;
    procedure RestartApplication;
    procedure mnuSwitchUserClick(Sender: TObject);
    procedure mnuExitClick(Sender: TObject);
    procedure mnuRefreshClick(Sender: TObject);
    procedure mnuAuditLogClick(Sender: TObject);
    procedure mnuDatabaseInfoClick(Sender: TObject);
    procedure mnuCheckConnectionClick(Sender: TObject);
    procedure mnuConnectionSetupClick(Sender: TObject);
    procedure mnuPurgeDataClick(Sender: TObject);
    procedure mnuAboutClick(Sender: TObject);
  public
  end;

var
  FormMain: TfrmMain;

implementation

{$R *.dfm}

procedure TfrmMain.FormCreate(Sender: TObject);
var
  ConnErr, MigDir: string;
begin
  if not TDieVixConnectionManager.IsWaitCursorRegistered then
    raise Exception.Create('FireDAC UI wait cursor factory is not registered.');
  if not TDieVixConnectionManager.Instance.TestConnection(ConnErr) then
  begin
    if not TfrmConnectionSetup.Execute(Self) then
    begin
      Application.Terminate;
      Exit;
    end;
    TDieVixConnectionManager.Instance.LoadFromIni;
    if not TDieVixConnectionManager.Instance.TestConnection(ConnErr) then
    begin
      MessageDlg(ConnErr, mtError, [mbOK], 0);
      Application.Terminate;
      Exit;
    end;
  end;
  MigDir := ResolveMigrationsDir;
  // Every workstation only reads schema history. Upgrades use DieVixAdmin.
  if not TDieVixConnectionManager.Instance.VerifySchema(MigDir, ConnErr) then
  begin
    MessageDlg(ConnErr, mtError, [mbOK], 0);
    Application.Terminate;
    Exit;
  end;
  FService := TMasterDataService.Create;
  FDieService := TDieService.Create;
  FFlatbedService := TFlatbedDieService.Create;
  btnSettings.Enabled := TDieVixConnectionManager.Instance.IsDataManager;
  btnQuickSettings.Enabled := btnSettings.Enabled;
  btnUserAccess.Enabled := TDieVixConnectionManager.Instance.IsSecurityAdministrator;
  if TDieVixConnectionManager.Instance.IsReadOnlyClient or
    ((not TDieVixConnectionManager.Instance.IsDataManager) and
     SameText(TDieVixConnectionManager.Instance.Config.RoleName, 'DIEVIX_OPERATOR')) then
  begin
    btnCylinders.Enabled := False;
    btnMachines.Enabled := False;
    btnMatrix.Enabled := False;
    btnCustomers.Enabled := False;
    btnMedia.Enabled := False;
    btnStatuses.Enabled := False;
    btnQuickMatrix.Enabled := False;
    btnQuickCylinder.Enabled := False;
    btnQuickCustomer.Enabled := False;
  end;
  BuildMenus;
  UpdateStatusBar;
  if TDieVixConnectionManager.Instance.IsReadOnlyClient then
    statBar.Panels[3].Text := 'Read-only role'
  else if SameText(TDieVixConnectionManager.Instance.Config.RoleName, 'DIEVIX_OPERATOR') then
    statBar.Panels[3].Text := 'Operator role: tooling access';
  RefreshDashboard;
  FWasConnectionAvailable := True;
  FConnectionTimer := TTimer.Create(Self);
  FConnectionTimer.Enabled := False;
  FConnectionTimer.Interval := 30000;
  FConnectionTimer.OnTimer := CheckConnectionHealth;
  FConnectionTimer.Enabled := True;
end;

procedure TfrmMain.FormDestroy(Sender: TObject);
begin
  FMenuMirrors.Free;
  FFlatbedService.Free;
  FDieService.Free;
  FService.Free;
end;

function TfrmMain.ResolveMigrationsDir: string;
begin
  Result := TPath.Combine(ExtractFilePath(ParamStr(0)), 'migrations');
  if not DirectoryExists(Result) then
    Result := TPath.Combine(ExtractFilePath(ParamStr(0)), '..\migrations');
end;

function TfrmMain.AddMenuItem(AParent: TMenuItem; const ACaption: string;
  AHandler: TNotifyEvent; AShortCut: TShortCut; AMirror: TButton): TMenuItem;
begin
  Result := TMenuItem.Create(FMainMenu);
  Result.Caption := ACaption;
  Result.OnClick := AHandler;
  Result.ShortCut := AShortCut;
  AParent.Add(Result);
  if AMirror <> nil then
    FMenuMirrors.Add(Result, AMirror);
end;

procedure TfrmMain.BuildMenus;
var
  MnuFile, MnuRegisters, MnuMasters, MnuView, MnuHelp: TMenuItem;
begin
  FMenuMirrors := TDictionary<TMenuItem, TButton>.Create;
  FMainMenu := TMainMenu.Create(Self);

  { Application menu. Items that map to a sidebar button reuse its handler and
    follow that button's Enabled state, so role rules live in one place. }
  MnuFile := AddMenuItem(FMainMenu.Items, '&File');
  AddMenuItem(MnuFile, '&Switch User...', mnuSwitchUserClick);
  AddMenuItem(MnuFile, '-');
  AddMenuItem(MnuFile, 'E&xit', mnuExitClick, ShortCut(Ord('Q'), [ssCtrl]));

  MnuRegisters := AddMenuItem(FMainMenu.Items, '&Registers');
  AddMenuItem(MnuRegisters, '&Rotary Die Register', btnDieRegisterClick,
    ShortCut(Ord('D'), [ssCtrl]), btnDieRegister);
  AddMenuItem(MnuRegisters, '&Flatbed Die Register', btnFlatbedRegisterClick,
    ShortCut(Ord('F'), [ssCtrl]), btnFlatbedRegister);
  AddMenuItem(MnuRegisters, '-');
  AddMenuItem(MnuRegisters, '&Keyline Calculator', btnKeylineCalcClick,
    ShortCut(Ord('K'), [ssCtrl]), btnKeylineCalc);

  MnuMasters := AddMenuItem(FMainMenu.Items, '&Masters');
  AddMenuItem(MnuMasters, '&Cylinder Master', btnCylindersClick, 0, btnCylinders);
  AddMenuItem(MnuMasters, '&Machine Master', btnMachinesClick, 0, btnMachines);
  AddMenuItem(MnuMasters, 'Machine '#215' Cylinders', btnMatrixClick, 0, btnMatrix);
  AddMenuItem(MnuMasters, '-');
  AddMenuItem(MnuMasters, 'C&ustomer Master', btnCustomersClick, 0, btnCustomers);
  AddMenuItem(MnuMasters, 'Media &Substrates', btnMediaClick, 0, btnMedia);
  AddMenuItem(MnuMasters, 'Die &Status Codes', btnStatusesClick, 0, btnStatuses);

  MnuView := AddMenuItem(FMainMenu.Items, '&View');
  AddMenuItem(MnuView, '&Refresh Dashboard', mnuRefreshClick, ShortCut(VK_F5, []));

  { Admin menu: only shown to accounts that hold an administrative capability. }
  FAdminMenu := AddMenuItem(FMainMenu.Items, '&Admin');
  AddMenuItem(FAdminMenu, '&User Access Management...', btnUserAccessClick, 0, btnUserAccess);
  AddMenuItem(FAdminMenu, 'Settings && &Tolerances...', btnSettingsClick, 0, btnSettings);
  AddMenuItem(FAdminMenu, '-');
  AddMenuItem(FAdminMenu, '&Backup && Restore...', btnBackupClick, 0, btnBackup);
  FMnuAuditLog := AddMenuItem(FAdminMenu, '&Audit Log...', mnuAuditLogClick);
  AddMenuItem(FAdminMenu, '-');
  AddMenuItem(FAdminMenu, 'Database &Information...', mnuDatabaseInfoClick);
  AddMenuItem(FAdminMenu, 'Check Database &Connection', mnuCheckConnectionClick);
  FMnuConnectionSetup := AddMenuItem(FAdminMenu, 'Connection &Setup...', mnuConnectionSetupClick);
  AddMenuItem(FAdminMenu, '-');
  FMnuPurgeData := AddMenuItem(FAdminMenu, '&Purge All Data...', mnuPurgeDataClick);

  MnuHelp := AddMenuItem(FMainMenu.Items, '&Help');
  AddMenuItem(MnuHelp, '&About DieVix', mnuAboutClick);

  Menu := FMainMenu;
  SyncMenuAccess;
end;

procedure TfrmMain.SyncMenuAccess;
var
  Pair: TPair<TMenuItem, TButton>;
  Manager: TDieVixConnectionManager;
  IsManager: Boolean;
begin
  Manager := TDieVixConnectionManager.Instance;
  for Pair in FMenuMirrors do
    Pair.Key.Enabled := Pair.Value.Enabled;
  IsManager := Manager.IsDataManager;
  FAdminMenu.Visible := IsManager or Manager.IsSecurityAdministrator;
  FMnuAuditLog.Enabled := IsManager;
  FMnuConnectionSetup.Enabled := Manager.IsDatabaseAdministrator;
  FMnuPurgeData.Enabled := FMnuConnectionSetup.Enabled;
end;

procedure TfrmMain.RestartApplication;
var
  Params: string;
  I: Integer;
begin
  { Passwords are never persisted, so a fresh process shows the sign-in dialog. }
  Params := '';
  for I := 1 to ParamCount do
    Params := Params + '"' + ParamStr(I) + '" ';
  ShellExecute(0, 'open', PChar(ParamStr(0)), PChar(Trim(Params)), nil, SW_SHOWNORMAL);
  Application.Terminate;
end;

procedure TfrmMain.mnuSwitchUserClick(Sender: TObject);
begin
  if MessageDlg('Close DieVix and sign in again as a different user?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    RestartApplication;
end;

procedure TfrmMain.mnuExitClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmMain.mnuRefreshClick(Sender: TObject);
begin
  RefreshDashboard;
end;

procedure TfrmMain.mnuAuditLogClick(Sender: TObject);
var
  Form: TfrmAuditLog;
begin
  Form := TfrmAuditLog.Create(Self);
  try
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

procedure TfrmMain.mnuDatabaseInfoClick(Sender: TObject);
var
  Manager: TDieVixConnectionManager;
  Cfg: TDatabaseConfig;
  Conn: TFDConnection;
  Info, ModeStr, Level, EngineVer, ActiveRole: string;
  SchemaVer, LatestVer: Integer;
begin
  try
    Manager := TDieVixConnectionManager.Instance;
    Cfg := Manager.Config;
    Conn := Manager.GetConnection;
    EngineVer := VarToStr(Conn.ExecSQLScalar(
      'SELECT RDB$GET_CONTEXT(''SYSTEM'', ''ENGINE_VERSION'') FROM RDB$DATABASE'));
    ActiveRole := Trim(VarToStr(Conn.ExecSQLScalar('SELECT CURRENT_ROLE FROM RDB$DATABASE')));
    if ActiveRole = '' then
      ActiveRole := '(none)';
    SchemaVer := Manager.GetDatabaseSchemaVersion;
    LatestVer := Manager.GetHighestAvailableMigrationVersion(ResolveMigrationsDir);

    if Cfg.Mode = cmServer then
      ModeStr := Format('Server (%s:%d)', [Cfg.Server, Cfg.Port])
    else
      ModeStr := 'Embedded';

    if Manager.IsDatabaseAdministrator then
      Level := 'Database administrator'
    else if Manager.IsDataManager then
      Level := 'Data manager'
    else if Manager.IsReadOnlyClient then
      Level := 'Read-only'
    else
      Level := 'Operator';

    Info :=
      'Connection mode:  ' + ModeStr + sLineBreak +
      'Database:  ' + Cfg.Database + sLineBreak +
      'Firebird engine:  ' + EngineVer + sLineBreak +
      'Signed in as:  ' + Cfg.UserName + sLineBreak +
      'Active role:  ' + ActiveRole + sLineBreak +
      'Access level:  ' + Level + sLineBreak +
      'Schema version:  ' + IntToStr(SchemaVer) +
      ' (this client expects ' + IntToStr(LatestVer) + ')' + sLineBreak +
      'Configuration file:  ' + Manager.IniPath;
    if SchemaVer <> LatestVer then
      Info := Info + sLineBreak + sLineBreak +
        'Schema and client differ. Run DieVixAdmin --migrate or install the matching client.';
    MessageDlg(Info, mtInformation, [mbOK], 0);
  except
    on E: Exception do
      MessageDlg('Could not read database information: ' + E.Message, mtError, [mbOK], 0);
  end;
end;

procedure TfrmMain.mnuCheckConnectionClick(Sender: TObject);
begin
  CheckConnectionHealth(nil);
  if FWasConnectionAvailable then
    MessageDlg('Database connection is healthy.', mtInformation, [mbOK], 0)
  else
    MessageDlg(statBar.Panels[3].Text, mtError, [mbOK], 0);
end;

procedure TfrmMain.mnuConnectionSetupClick(Sender: TObject);
begin
  { Setup saves to the ini only; the running session keeps its credentials, so
    the new settings apply after a restart. }
  if TfrmConnectionSetup.Execute(Self) then
    if MessageDlg('Connection settings saved. Restart DieVix now to apply them?',
      mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      RestartApplication;
end;

procedure TfrmMain.mnuPurgeDataClick(Sender: TObject);
var
  Form: TfrmPurgeData;
begin
  if not TDieVixConnectionManager.Instance.IsDatabaseAdministrator then
  begin
    MessageDlg('Database administrator credentials are required to purge data.', mtWarning, [mbOK], 0);
    Exit;
  end;
  Form := TfrmPurgeData.Create(Self);
  try
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.mnuAboutClick(Sender: TObject);
var
  Ver: string;
begin
  try
    Ver := IntToStr(TDieVixConnectionManager.Instance.GetDatabaseSchemaVersion);
  except
    Ver := 'unknown';
  end;
  MessageDlg('DieVix - Rotary Die & Keyline Manager' + sLineBreak +
    'Precision in Every Repeat.' + sLineBreak + sLineBreak +
    'Delphi 12.2 VCL  |  Firebird 5.0' + sLineBreak +
    'Database schema version: ' + Ver, mtInformation, [mbOK], 0);
end;

procedure TfrmMain.UpdateStatusBar;
var
  Cfg: TDatabaseConfig;
  ModeStr: string;
begin
  Cfg := TDieVixConnectionManager.Instance.Config;
  if Cfg.Mode = cmServer then
    ModeStr := Format('Server: %s:%d [%s]', [Cfg.Server, Cfg.Port, ExtractFileName(Cfg.Database)])
  else
    ModeStr := Format('Embedded: [%s]', [ExtractFileName(Cfg.Database)]);

  statBar.Panels[0].Text := 'Connected: Firebird 5.0';
  statBar.Panels[1].Text := ModeStr;
  statBar.Panels[2].Text := 'Pitch: 3,175 um (1/8")';
  statBar.Panels[3].Text := 'Ready';
end;

procedure TfrmMain.CheckConnectionHealth(Sender: TObject);
var
  ConnErr: string;
  IsAvailable: Boolean;
begin
  { A fresh probe avoids trusting a stale pooled connection after a network
    interruption. Keep this lightweight and report recovery without interrupting
    the operator with modal dialogs. }
  FConnectionTimer.Enabled := False;
  try
    IsAvailable := TDieVixConnectionManager.Instance.CheckAndReconnect(ConnErr);
    if IsAvailable then
    begin
      statBar.Panels[0].Text := 'Connected: Firebird 5.0';
      if not FWasConnectionAvailable then
      begin
        statBar.Panels[3].Text := 'Database connection restored';
        FWasConnectionAvailable := True;
        RefreshDashboard;
      end;
    end
    else
    begin
      statBar.Panels[0].Text := 'OFFLINE: Firebird';
      statBar.Panels[3].Text := 'Database unavailable: ' + ConnErr;
      FWasConnectionAvailable := False;
    end;
  finally
    FConnectionTimer.Enabled := True;
  end;
end;

procedure TfrmMain.RefreshDashboard;
var
  Dies: TList<TDie>;
  Cyls: TList<TCylinder>;
  Machs: TList<TMachine>;
  Custs: TList<TCustomer>;
  Media: TList<TMedia>;
begin
  try
    Dies := FDieService.GetAllDies;
    try
      lblCountDies.Caption := IntToStr(Dies.Count);
    finally
      Dies.Free;
    end;

    Cyls := FService.GetAllCylinders(True);
    try
      lblCountCylinders.Caption := IntToStr(Cyls.Count);
    finally
      Cyls.Free;
    end;

    Machs := FService.GetAllMachines(True);
    try
      lblCountMachines.Caption := IntToStr(Machs.Count);
    finally
      Machs.Free;
    end;

    Custs := FService.GetAllCustomers(True);
    try
      lblCountCustomers.Caption := IntToStr(Custs.Count);
    finally
      Custs.Free;
    end;

    Media := FService.GetAllMedia(True);
    try
      lblCountMedia.Caption := IntToStr(Media.Count);
    finally
      Media.Free;
    end;
  except
    on E: Exception do
    begin
      statBar.Panels[3].Text := 'Dashboard refresh error: ' + E.Message;
    end;
  end;
end;

procedure TfrmMain.btnDieRegisterClick(Sender: TObject);
var
  Form: TfrmDieRegister;
begin
  Form := TfrmDieRegister.Create(Self);
  try
    Form.DieService := FDieService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnUserAccessClick(Sender: TObject);
var
  Form: TfrmUserAccess;
begin
  if not TDieVixConnectionManager.Instance.IsSecurityAdministrator then
  begin
    MessageDlg('Firebird security administrator credentials are required to manage user accounts.', mtWarning, [mbOK], 0);
    Exit;
  end;
  Form := TfrmUserAccess.Create(Self);
  try
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

procedure TfrmMain.btnFlatbedRegisterClick(Sender: TObject);
var
  Form: TfrmFlatbedDieRegister;
begin
  Form := TfrmFlatbedDieRegister.Create(Self);
  try
    Form.FlatbedService := FFlatbedService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnKeylineCalcClick(Sender: TObject);
var
  Form: TfrmKeylineCalculator;
begin
  Form := TfrmKeylineCalculator.CreateWithServices(Self, nil, FDieService);
  try
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnCylindersClick(Sender: TObject);
var
  Form: TfrmCylinderMaster;
begin
  Form := TfrmCylinderMaster.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnMachinesClick(Sender: TObject);
var
  Form: TfrmMachineMaster;
begin
  Form := TfrmMachineMaster.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnMatrixClick(Sender: TObject);
var
  Form: TfrmMachineCylinderMatrix;
begin
  Form := TfrmMachineCylinderMatrix.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

procedure TfrmMain.btnCustomersClick(Sender: TObject);
var
  Form: TfrmCustomerMaster;
begin
  Form := TfrmCustomerMaster.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnMediaClick(Sender: TObject);
var
  Form: TfrmMediaMaster;
begin
  Form := TfrmMediaMaster.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

procedure TfrmMain.btnStatusesClick(Sender: TObject);
var
  Form: TfrmDieStatusMaster;
begin
  Form := TfrmDieStatusMaster.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

procedure TfrmMain.btnSettingsClick(Sender: TObject);
var
  Form: TfrmSettings;
begin
  Form := TfrmSettings.Create(Self);
  try
    Form.Service := FService;
    Form.ShowModal;
  finally
    Form.Free;
  end;
  UpdateStatusBar;
end;

procedure TfrmMain.btnBackupClick(Sender: TObject);
var
  Form: TfrmBackup;
begin
  Form := TfrmBackup.Create(Self);
  try
    Form.ShowModal;
  finally
    Form.Free;
  end;
  RefreshDashboard;
end;

end.
