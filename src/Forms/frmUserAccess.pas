unit frmUserAccess;

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections, System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Dialogs,
  DieVix.ConnectionManager, DieVix.Domain, DieVix.UserAccessService;

type
  TfrmUserAccess = class(TForm)
  private
    FUsers: TListView;
    FNewUser, FPassword: TEdit;
    FRole: TComboBox;
    FStatus: TLabel;
    FCreateButton, FAssignButton, FResetButton, FToggleButton,
      FDeleteButton, FRefreshButton: TButton;
    FService: TDieVixUserAccessService;
    procedure BuildInterface;
    procedure FormShown(Sender: TObject);
    procedure RefreshUsers;
    procedure SelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure CreateUserClick(Sender: TObject);
    procedure AssignRoleClick(Sender: TObject);
    procedure ResetPasswordClick(Sender: TObject);
    procedure ToggleUserClick(Sender: TObject);
    procedure DeleteUserClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    function SelectedUserName: string;
    function SelectedRole(const AAllowNone: Boolean): string;
    procedure ShowError(const E: Exception);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

constructor TfrmUserAccess.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'DieVix - User Access Management';
  Position := poOwnerFormCenter;
  BorderStyle := bsSizeable;
  Constraints.MinWidth := 780;
  Constraints.MinHeight := 500;
  Width := 960;
  Height := 610;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  OnShow := FormShown;
  BuildInterface;
end;

destructor TfrmUserAccess.Destroy;
begin
  FService.Free;
  inherited Destroy;
end;

procedure TfrmUserAccess.BuildInterface;
var
  Header, NewGroup, ActionGroup, Footer: TPanel;
  L: TLabel;
  B: TButton;
begin
  Header := TPanel.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.Height := 58;
  Header.BevelOuter := bvNone;
  L := TLabel.Create(Header);
  L.Parent := Header;
  L.SetBounds(16, 8, 800, 22);
  L.Font.Style := [fsBold];
  L.Font.Size := 13;
  L.Caption := 'Firebird Accounts and DieVix Roles';
  L := TLabel.Create(Header);
  L.Parent := Header;
  L.SetBounds(16, 33, 900, 18);
  L.Caption := 'Manager: masters and settings   |   Operator: tooling   |   Read-only: view access';

  Footer := TPanel.Create(Self);
  Footer.Parent := Self;
  Footer.Align := alBottom;
  Footer.Height := 36;
  Footer.BevelOuter := bvNone;
  FStatus := TLabel.Create(Footer);
  FStatus.Parent := Footer;
  FStatus.SetBounds(12, 8, 920, 20);
  FStatus.Caption := 'Access changes apply to new connections. Update the workstation RoleName after assigning a role.';

  ActionGroup := TPanel.Create(Self);
  ActionGroup.Parent := Self;
  ActionGroup.Align := alBottom;
  ActionGroup.Height := 112;
  ActionGroup.BevelOuter := bvNone;
  ActionGroup.Caption := '';

  NewGroup := TPanel.Create(Self);
  NewGroup.Parent := Self;
  NewGroup.Align := alBottom;
  NewGroup.Height := 100;
  NewGroup.BevelOuter := bvNone;
  NewGroup.Caption := '';
  L := TLabel.Create(NewGroup);
  L.Parent := NewGroup;
  L.SetBounds(16, 4, 320, 18);
  L.Font.Style := [fsBold];
  L.Caption := 'Create account';
  L := TLabel.Create(NewGroup);
  L.Parent := NewGroup;
  L.SetBounds(16, 32, 80, 20);
  L.Caption := 'User name';
  FNewUser := TEdit.Create(NewGroup);
  FNewUser.Parent := NewGroup;
  FNewUser.SetBounds(96, 28, 170, 26);
  L := TLabel.Create(NewGroup);
  L.Parent := NewGroup;
  L.SetBounds(280, 32, 65, 20);
  L.Caption := 'Password';
  FPassword := TEdit.Create(NewGroup);
  FPassword.Parent := NewGroup;
  FPassword.SetBounds(345, 28, 190, 26);
  FPassword.PasswordChar := '*';
  L := TLabel.Create(NewGroup);
  L.Parent := NewGroup;
  L.SetBounds(548, 32, 40, 20);
  L.Caption := 'Role';
  FRole := TComboBox.Create(NewGroup);
  FRole.Parent := NewGroup;
  FRole.SetBounds(588, 28, 190, 26);
  FRole.Style := csDropDownList;
  FRole.Items.Add('DIEVIX_MANAGER');
  FRole.Items.Add('DIEVIX_OPERATOR');
  FRole.Items.Add('DIEVIX_READONLY');
  FRole.Items.Add('No application access');
  FRole.ItemIndex := 1;
  FCreateButton := TButton.Create(NewGroup);
  FCreateButton.Parent := NewGroup;
  FCreateButton.SetBounds(790, 27, 145, 28);
  FCreateButton.Caption := 'Create User';
  FCreateButton.OnClick := CreateUserClick;

  FUsers := TListView.Create(Self);
  FUsers.Parent := Self;
  FUsers.Align := alClient;
  FUsers.ReadOnly := True;
  FUsers.RowSelect := True;
  FUsers.ViewStyle := vsReport;
  FUsers.HideSelection := False;
  FUsers.Columns.Add.Caption := 'Firebird User';
  FUsers.Columns[0].Width := 220;
  FUsers.Columns.Add.Caption := 'Status';
  FUsers.Columns[1].Width := 100;
  FUsers.Columns.Add.Caption := 'Application Role';
  FUsers.Columns[2].Width := 240;
  FUsers.Columns.Add.Caption := 'Authentication Plugin';
  FUsers.Columns[3].Width := 160;
  FUsers.OnSelectItem := SelectionChanged;
  L := TLabel.Create(ActionGroup);
  L.Parent := ActionGroup;
  L.SetBounds(16, 4, 320, 18);
  L.Font.Style := [fsBold];
  L.Caption := 'Selected account';
  L := TLabel.Create(ActionGroup);
  L.Parent := ActionGroup;
  L.SetBounds(16, 36, 100, 20);
  L.Caption := 'New password';
  FPassword.Parent := ActionGroup;
  FPassword.SetBounds(116, 32, 190, 26);
  FPassword.Clear;
  FPassword.Hint := 'Used by Reset Password for the selected account.';
  FPassword.ShowHint := True;

  FAssignButton := TButton.Create(ActionGroup);
  FAssignButton.Parent := ActionGroup;
  FAssignButton.SetBounds(320, 30, 126, 30);
  FAssignButton.Caption := 'Assign Role';
  FAssignButton.OnClick := AssignRoleClick;
  FResetButton := TButton.Create(ActionGroup);
  FResetButton.Parent := ActionGroup;
  FResetButton.SetBounds(452, 30, 132, 30);
  FResetButton.Caption := 'Reset Password';
  FResetButton.OnClick := ResetPasswordClick;
  FToggleButton := TButton.Create(ActionGroup);
  FToggleButton.Parent := ActionGroup;
  FToggleButton.SetBounds(590, 30, 116, 30);
  FToggleButton.Caption := 'Disable User';
  FToggleButton.OnClick := ToggleUserClick;
  FDeleteButton := TButton.Create(ActionGroup);
  FDeleteButton.Parent := ActionGroup;
  FDeleteButton.SetBounds(712, 30, 105, 30);
  FDeleteButton.Caption := 'Delete User';
  FDeleteButton.OnClick := DeleteUserClick;
  FRefreshButton := TButton.Create(ActionGroup);
  FRefreshButton.Parent := ActionGroup;
  FRefreshButton.SetBounds(823, 30, 112, 30);
  FRefreshButton.Caption := 'Refresh List';
  FRefreshButton.OnClick := RefreshClick;

  FAssignButton.Enabled := False;
  FResetButton.Enabled := False;
  FToggleButton.Enabled := False;
  FDeleteButton.Enabled := False;
end;

procedure TfrmUserAccess.FormShown(Sender: TObject);
begin
  if not Assigned(FService) then
    FService := TDieVixUserAccessService.Create;
  RefreshUsers;
end;

function TfrmUserAccess.SelectedUserName: string;
begin
  Result := '';
  if Assigned(FUsers.Selected) then
    Result := FUsers.Selected.Caption;
end;

function TfrmUserAccess.SelectedRole(const AAllowNone: Boolean): string;
begin
  if (FRole.ItemIndex = 3) and AAllowNone then
    Exit('');
  if (FRole.ItemIndex < 0) or (FRole.ItemIndex > 2) then
    raise EDieVixValidationException.Create('Select a role.');
  Result := FRole.Text;
end;

procedure TfrmUserAccess.SelectionChanged(Sender: TObject; Item: TListItem;
  Selected: Boolean);
var
  CanManage: Boolean;
begin
  if not Selected or not Assigned(Item) then Exit;
  CanManage := (Item.SubItems.Count >= 3) and
    SameText(Item.SubItems[2], 'Srp') and
    not SameText(Item.SubItems[1], 'SECURITY ADMIN') and
    not SameText(Item.Caption, TDieVixConnectionManager.Instance.Config.UserName);
  FAssignButton.Enabled := CanManage;
  FResetButton.Enabled := CanManage;
  FToggleButton.Enabled := CanManage;
  FDeleteButton.Enabled := CanManage;
  if SameText(Item.SubItems[0], 'ACTIVE') then
    FToggleButton.Caption := 'Disable User'
  else
    FToggleButton.Caption := 'Activate User';
  FPassword.Clear;
  if SameText(Item.SubItems[1], 'SECURITY ADMIN') then
  begin
    FAssignButton.Enabled := False;
    FResetButton.Enabled := False;
    FToggleButton.Enabled := False;
    FDeleteButton.Enabled := False;
  end;
end;

procedure TfrmUserAccess.RefreshUsers;
var
  Users: TList<TDieVixUserInfo>;
  I: Integer;
  Item: TListItem;
begin
  Users := FService.ListUsers;
  try
    FUsers.Items.BeginUpdate;
    try
      FUsers.Items.Clear;
      for I := 0 to Users.Count - 1 do
      begin
        Item := FUsers.Items.Add;
        Item.Caption := Users[I].UserName;
        if Users[I].Active then Item.SubItems.Add('ACTIVE') else Item.SubItems.Add('INACTIVE');
        if Users[I].IsSecurityAdministrator then
          Item.SubItems.Add('SECURITY ADMIN')
        else if Users[I].ApplicationRoles = '' then
          Item.SubItems.Add('No application role')
        else
          Item.SubItems.Add(Users[I].ApplicationRoles);
        Item.SubItems.Add(Users[I].Plugin);
      end;
    finally
      FUsers.Items.EndUpdate;
    end;
  finally
    Users.Free;
  end;
  FStatus.Caption := Format('%d Firebird account(s). Role changes apply to new connections.', [FUsers.Items.Count]);
end;

procedure TfrmUserAccess.ShowError(const E: Exception);
begin
  MessageDlg(E.Message, mtError, [mbOK], 0);
end;

procedure TfrmUserAccess.CreateUserClick(Sender: TObject);
var
  UserName, Password: string;
begin
  UserName := Trim(FNewUser.Text);
  Password := FPassword.Text;
  try
    if FRole.ItemIndex = 3 then
      raise EDieVixValidationException.Create('New users require an application role.');
    FService.CreateUser(UserName, Password, SelectedRole(False));
    FNewUser.Clear;
    FPassword.Clear;
    RefreshUsers;
    FStatus.Caption := Format('Created %s. Set RoleName=%s in that workstation connection.', [UserName, FRole.Text]);
  except
    on E: Exception do ShowError(E);
  end;
  Password := '';
end;

procedure TfrmUserAccess.AssignRoleClick(Sender: TObject);
var
  UserName, RoleName: string;
begin
  UserName := SelectedUserName;
  try
    RoleName := SelectedRole(True);
    if RoleName = '' then
      if MessageDlg('Remove all DieVix application roles from ' + UserName + '? This account will no longer access DieVix data.',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    FService.SetUserRole(UserName, RoleName);
    RefreshUsers;
    FStatus.Caption := Format('Updated %s. The new role takes effect after reconnecting.', [UserName]);
  except
    on E: Exception do ShowError(E);
  end;
end;

procedure TfrmUserAccess.ResetPasswordClick(Sender: TObject);
var
  UserName, Password: string;
begin
  UserName := SelectedUserName;
  Password := FPassword.Text;
  try
    FService.ResetPassword(UserName, Password);
    FPassword.Clear;
    FStatus.Caption := 'Password updated for ' + UserName + '.';
  except
    on E: Exception do ShowError(E);
  end;
  Password := '';
end;

procedure TfrmUserAccess.ToggleUserClick(Sender: TObject);
var
  Active: Boolean;
  UserName: string;
begin
  UserName := SelectedUserName;
  if not Assigned(FUsers.Selected) then Exit;
  Active := not SameText(FUsers.Selected.SubItems[0], 'ACTIVE');
  try
    FService.SetUserActive(UserName, Active);
    RefreshUsers;
    if Active then FStatus.Caption := UserName + ' is active.'
    else FStatus.Caption := UserName + ' is disabled.';
  except
    on E: Exception do ShowError(E);
  end;
end;

procedure TfrmUserAccess.DeleteUserClick(Sender: TObject);
var
  UserName: string;
begin
  UserName := SelectedUserName;
  if UserName = '' then Exit;
  if MessageDlg('Permanently remove the Firebird account ' + UserName + '?',
    mtWarning, [mbYes, mbNo], 0) <> mrYes then Exit;
  try
    FService.DeleteUser(UserName);
    RefreshUsers;
    FStatus.Caption := 'Deleted account ' + UserName + '.';
  except
    on E: Exception do ShowError(E);
  end;
end;

procedure TfrmUserAccess.RefreshClick(Sender: TObject);
begin
  try
    RefreshUsers;
  except
    on E: Exception do ShowError(E);
  end;
end;

end.
