unit DieVix.UserAccessService;

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, Data.DB,
  FireDAC.Comp.Client, FireDAC.Stan.Param, DieVix.ConnectionManager, DieVix.Domain;

type
  TDieVixUserInfo = record
    UserName: string;
    Active: Boolean;
    Plugin: string;
    ApplicationRoles: string;
    IsSecurityAdministrator: Boolean;
  end;

  TDieVixUserAccessService = class
  private
    FConnection: TFDConnection;
    procedure RequireSecurityAdministrator;
    procedure ValidateAccountName(const AUserName: string);
    procedure ValidateApplicationRole(const ARoleName: string; const AAllowNone: Boolean = False);
    procedure ValidateManagedAccount(const AUserName: string);
    function RoleIsGranted(const AUserName, ARoleName: string): Boolean;
    procedure RevokeApplicationRoles(const AUserName: string);
    procedure ExecuteInTransaction(const AProc: TProc);
  public
    constructor Create;
    function ListUsers: TList<TDieVixUserInfo>;
    procedure CreateUser(const AUserName, APassword, ARoleName: string);
    procedure SetUserRole(const AUserName, ARoleName: string);
    procedure SetUserActive(const AUserName: string; const AActive: Boolean);
    procedure ResetPassword(const AUserName, APassword: string);
    procedure DeleteUser(const AUserName: string);
  end;

implementation

const
  APP_ROLE_MANAGER = 'DIEVIX_MANAGER';
  APP_ROLE_OPERATOR = 'DIEVIX_OPERATOR';
  APP_ROLE_READONLY = 'DIEVIX_READONLY';

constructor TDieVixUserAccessService.Create;
begin
  inherited Create;
  FConnection := TDieVixConnectionManager.Instance.GetConnection;
  RequireSecurityAdministrator;
end;

procedure TDieVixUserAccessService.RequireSecurityAdministrator;
begin
  if not TDieVixConnectionManager.Instance.IsSecurityAdministrator then
    raise EDieVixValidationException.Create('Only a Firebird security administrator can manage user accounts.');
end;

procedure TDieVixUserAccessService.ValidateAccountName(const AUserName: string);
var
  I: Integer;
  C: Char;
  UserName: string;
begin
  UserName := Trim(AUserName);
  if UserName = '' then
    raise EDieVixValidationException.Create('User name is required.');
  if (Length(UserName) > 31) or not CharInSet(UserName[1], ['A'..'Z', 'a'..'z']) then
    raise EDieVixValidationException.Create('User name must start with a letter and contain at most 31 letters, digits, or underscores.');
  for I := 1 to Length(UserName) do
  begin
    C := UserName[I];
    if not CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      raise EDieVixValidationException.Create('User name may contain only letters, digits, and underscores.');
  end;
  if SameText(UserName, 'SYSDBA') then
    raise EDieVixValidationException.Create('The SYSDBA account is protected.');
end;

procedure TDieVixUserAccessService.ValidateApplicationRole(const ARoleName: string;
  const AAllowNone: Boolean);
begin
  if AAllowNone and (Trim(ARoleName) = '') then
    Exit;
  if not (SameText(Trim(ARoleName), APP_ROLE_MANAGER) or
          SameText(Trim(ARoleName), APP_ROLE_OPERATOR) or
          SameText(Trim(ARoleName), APP_ROLE_READONLY)) then
    raise EDieVixValidationException.Create('Select DIEVIX_MANAGER, DIEVIX_OPERATOR, or DIEVIX_READONLY.');
end;

procedure TDieVixUserAccessService.ValidateManagedAccount(const AUserName: string);
var
  Q: TFDQuery;
begin
  ValidateAccountName(AUserName);
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FConnection;
    Q.SQL.Text := 'SELECT SEC$PLUGIN, SEC$ADMIN FROM SEC$USERS WHERE UPPER(SEC$USER_NAME) = :U';
    Q.ParamByName('U').AsString := UpperCase(Trim(AUserName));
    Q.Open;
    if Q.IsEmpty then
      raise EDieVixValidationException.Create('Firebird user account was not found.');
    if not SameText(Trim(Q.FieldByName('SEC$PLUGIN').AsString), 'Srp') then
      raise EDieVixValidationException.Create('Only SRP application accounts can be managed here.');
    if Q.FieldByName('SEC$ADMIN').AsBoolean then
      raise EDieVixValidationException.Create('Security administrator accounts are protected.');
    if SameText(Trim(AUserName), Trim(string(FConnection.ExecSQLScalar('SELECT CURRENT_USER FROM RDB$DATABASE')))) then
      raise EDieVixValidationException.Create('You cannot change or remove the account currently in use.');
  finally
    Q.Free;
  end;
end;

function TDieVixUserAccessService.RoleIsGranted(const AUserName, ARoleName: string): Boolean;
var
  Q: TFDQuery;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FConnection;
    Q.SQL.Text :=
      'SELECT 1 FROM RDB$USER_PRIVILEGES ' +
      'WHERE RDB$PRIVILEGE = ''M'' AND RDB$OBJECT_TYPE = 13 ' +
      'AND RDB$USER_TYPE = 8 AND UPPER(RDB$USER) = :U ' +
      'AND UPPER(RDB$RELATION_NAME) = :R';
    Q.ParamByName('U').AsString := UpperCase(Trim(AUserName));
    Q.ParamByName('R').AsString := UpperCase(Trim(ARoleName));
    Q.Open;
    Result := not Q.IsEmpty;
  finally
    Q.Free;
  end;
end;

procedure TDieVixUserAccessService.RevokeApplicationRoles(const AUserName: string);
const
  Roles: array[0..2] of string = (APP_ROLE_MANAGER, APP_ROLE_OPERATOR, APP_ROLE_READONLY);
var
  RoleName: string;
begin
  for RoleName in Roles do
    if RoleIsGranted(AUserName, RoleName) then
      FConnection.ExecSQL(Format('REVOKE %s FROM USER %s', [RoleName, UpperCase(Trim(AUserName))]));
end;

procedure TDieVixUserAccessService.ExecuteInTransaction(const AProc: TProc);
begin
  FConnection.StartTransaction;
  try
    AProc();
    FConnection.Commit;
  except
    if FConnection.InTransaction then
      FConnection.Rollback;
    raise;
  end;
end;

function TDieVixUserAccessService.ListUsers: TList<TDieVixUserInfo>;
var
  Q, RoleQuery: TFDQuery;
  Info: TDieVixUserInfo;
  I: Integer;
  UserName, RoleName: string;
begin
  RequireSecurityAdministrator;
  Result := TList<TDieVixUserInfo>.Create;
  Q := TFDQuery.Create(nil);
  RoleQuery := TFDQuery.Create(nil);
  try
    try
      Q.Connection := FConnection;
      Q.Open('SELECT SEC$USER_NAME, SEC$ACTIVE, SEC$PLUGIN, SEC$ADMIN FROM SEC$USERS ORDER BY SEC$USER_NAME');
      while not Q.Eof do
      begin
        Info.UserName := Trim(Q.FieldByName('SEC$USER_NAME').AsString);
        Info.Active := Q.FieldByName('SEC$ACTIVE').AsBoolean;
        Info.Plugin := Trim(Q.FieldByName('SEC$PLUGIN').AsString);
        Info.ApplicationRoles := '';
        Info.IsSecurityAdministrator := Q.FieldByName('SEC$ADMIN').AsBoolean;
        Result.Add(Info);
        Q.Next;
      end;

      RoleQuery.Connection := FConnection;
      RoleQuery.SQL.Text :=
      'SELECT TRIM(RDB$USER) AS USER_NAME, TRIM(RDB$RELATION_NAME) AS ROLE_NAME ' +
      'FROM RDB$USER_PRIVILEGES WHERE RDB$PRIVILEGE = ''M'' ' +
      'AND RDB$OBJECT_TYPE = 13 AND RDB$USER_TYPE = 8 ' +
      'AND RDB$RELATION_NAME IN (''DIEVIX_MANAGER'', ''DIEVIX_OPERATOR'', ''DIEVIX_READONLY'')';
      RoleQuery.Open;
      while not RoleQuery.Eof do
      begin
        UserName := Trim(RoleQuery.FieldByName('USER_NAME').AsString);
        RoleName := Trim(RoleQuery.FieldByName('ROLE_NAME').AsString);
        for I := 0 to Result.Count - 1 do
          if SameText(Result[I].UserName, UserName) then
          begin
            Info := Result[I];
            if Info.ApplicationRoles = '' then
              Info.ApplicationRoles := RoleName
            else
              Info.ApplicationRoles := Info.ApplicationRoles + ', ' + RoleName;
            Result[I] := Info;
            Break;
          end;
        RoleQuery.Next;
      end;
    except
      Result.Free;
      raise;
    end;
  finally
    RoleQuery.Free;
    Q.Free;
  end;
end;

procedure TDieVixUserAccessService.CreateUser(const AUserName, APassword,
  ARoleName: string);
var
  UserName, SafePassword: string;
  Q: TFDQuery;
begin
  RequireSecurityAdministrator;
  ValidateAccountName(AUserName);
  ValidateApplicationRole(ARoleName);
  UserName := UpperCase(Trim(AUserName));
  if (Length(APassword) < 12) or (Length(APassword) > 64) then
    raise EDieVixValidationException.Create('Password must be between 12 and 64 characters.');

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := FConnection;
    Q.SQL.Text := 'SELECT 1 FROM SEC$USERS WHERE UPPER(SEC$USER_NAME) = :U';
    Q.ParamByName('U').AsString := UserName;
    Q.Open;
    if not Q.IsEmpty then
      raise EDieVixValidationException.Create('A Firebird account with that user name already exists.');
  finally
    Q.Free;
  end;

  SafePassword := StringReplace(APassword, '''', '''''', [rfReplaceAll]);
  try
    ExecuteInTransaction(
      procedure
      begin
        FConnection.ExecSQL(Format('CREATE USER %s PASSWORD ''%s'' USING PLUGIN Srp', [UserName, SafePassword]));
        FConnection.ExecSQL(Format('GRANT %s TO USER %s', [UpperCase(Trim(ARoleName)), UserName]));
      end);
  finally
    SafePassword := '';
  end;
end;

procedure TDieVixUserAccessService.SetUserRole(const AUserName, ARoleName: string);
var
  UserName, NewRole: string;
begin
  RequireSecurityAdministrator;
  ValidateManagedAccount(AUserName);
  ValidateApplicationRole(ARoleName, True);
  UserName := UpperCase(Trim(AUserName));
  NewRole := UpperCase(Trim(ARoleName));
  ExecuteInTransaction(
    procedure
    begin
      RevokeApplicationRoles(UserName);
      if NewRole <> '' then
        FConnection.ExecSQL(Format('GRANT %s TO USER %s', [NewRole, UserName]));
    end);
end;

procedure TDieVixUserAccessService.SetUserActive(const AUserName: string;
  const AActive: Boolean);
var
  UserName, StateSql: string;
begin
  RequireSecurityAdministrator;
  ValidateManagedAccount(AUserName);
  UserName := UpperCase(Trim(AUserName));
  if AActive then StateSql := 'ACTIVE' else StateSql := 'INACTIVE';
  FConnection.ExecSQL(Format('ALTER USER %s SET %s USING PLUGIN Srp', [UserName, StateSql]));
end;

procedure TDieVixUserAccessService.ResetPassword(const AUserName, APassword: string);
var
  UserName, SafePassword: string;
begin
  RequireSecurityAdministrator;
  ValidateManagedAccount(AUserName);
  if (Length(APassword) < 12) or (Length(APassword) > 64) then
    raise EDieVixValidationException.Create('Password must be between 12 and 64 characters.');
  UserName := UpperCase(Trim(AUserName));
  SafePassword := StringReplace(APassword, '''', '''''', [rfReplaceAll]);
  try
    FConnection.ExecSQL(Format('ALTER USER %s SET PASSWORD ''%s'' USING PLUGIN Srp', [UserName, SafePassword]));
  finally
    SafePassword := '';
  end;
end;

procedure TDieVixUserAccessService.DeleteUser(const AUserName: string);
var
  UserName: string;
begin
  RequireSecurityAdministrator;
  ValidateManagedAccount(AUserName);
  UserName := UpperCase(Trim(AUserName));
  ExecuteInTransaction(
    procedure
    begin
      RevokeApplicationRoles(UserName);
      FConnection.ExecSQL(Format('DROP USER %s USING PLUGIN Srp', [UserName]));
    end);
end;

end.
