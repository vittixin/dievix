unit DieVix.PurgeService;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  Data Purge Service

  Deletes application data in foreign-key-safe order inside ONE transaction, so
  a failure leaves the database untouched. Never touches schema history
  (SCHEMA_VERSION), application settings (APP_SETTING), the migration lock, or
  Firebird users/roles.
==============================================================================}

interface

uses
  System.SysUtils,
  FireDAC.Comp.Client,
  DieVix.ConnectionManager,
  DieVix.Domain;

type
  { psTransactionalData: dies, flatbed dies, audit logs, legacy staging rows.
    psAllData: the above plus customers, media, machines, cylinder sizes,
    machine/cylinder matrix and custom die status codes. Built-in statuses
    remain because new dies and inventory actions depend on them. }
  TPurgeScope = (psTransactionalData, psAllData);

  TPurgeTableCount = record
    TableName: string;
    RowCount: Integer;
  end;

  TDieVixPurgeService = class
  private
    function TablesFor(const AScope: TPurgeScope): TArray<string>;
  public
    constructor Create;
    { Row counts that a purge of this scope would delete. }
    function PreviewCounts(const AScope: TPurgeScope): TArray<TPurgeTableCount>;
    { Deletes the scope's tables in one transaction; returns rows deleted. }
    function Purge(const AScope: TPurgeScope): TArray<TPurgeTableCount>;
  end;

implementation

const
  BUILTIN_STATUS_CODES =
    '(''AVAILABLE'', ''IN_USE'', ''IN_REPAIR'', ''ON_ORDER'', ''SCRAPPED'', ' +
    '''ACTIVE'', ''REPAIR'', ''ARCHIVED'')';

constructor TDieVixPurgeService.Create;
begin
  inherited Create;
  TDieVixConnectionManager.Instance.RequireAdministrator;
end;

function TDieVixPurgeService.TablesFor(const AScope: TPurgeScope): TArray<string>;
begin
  { Child tables first. DIE and FLATBED_DIE reference the masters, so masters
    are only deleted after every die row is gone. }
  Result := TArray<string>.Create(
    'STAGING_LEGACY_KEYLINE', 'DIE_AUDIT_LOG', 'FLATBED_DIE_AUDIT_LOG',
    'FLATBED_DIE', 'DIE');
  if AScope = psAllData then
    Result := Result + TArray<string>.Create(
      'MACHINE_CYLINDER', 'MACHINE', 'CUSTOMER', 'MEDIA',
      'CYLINDER_SIZE');
end;

function TDieVixPurgeService.PreviewCounts(const AScope: TPurgeScope): TArray<TPurgeTableCount>;
var
  Tables: TArray<string>;
  Conn: TFDConnection;
  I, StatusIndex: Integer;
begin
  TDieVixConnectionManager.Instance.RequireAdministrator;
  Tables := TablesFor(AScope);
  Conn := TDieVixConnectionManager.Instance.GetConnection;
  SetLength(Result, Length(Tables) + Ord(AScope = psAllData));
  for I := 0 to High(Tables) do
  begin
    Result[I].TableName := Tables[I];
    Result[I].RowCount := Conn.ExecSQLScalar('SELECT COUNT(*) FROM ' + Tables[I]);
  end;
  if AScope = psAllData then
  begin
    StatusIndex := Length(Tables);
    Result[StatusIndex].TableName := 'DIE_STATUS';
    Result[StatusIndex].RowCount := Conn.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE NOT IN ' + BUILTIN_STATUS_CODES);
  end;
end;

function TDieVixPurgeService.Purge(const AScope: TPurgeScope): TArray<TPurgeTableCount>;
var
  Tables: TArray<string>;
  Conn: TFDConnection;
  I, StatusIndex: Integer;
begin
  TDieVixConnectionManager.Instance.RequireAdministrator;
  Tables := TablesFor(AScope);
  SetLength(Result, Length(Tables) + Ord(AScope = psAllData));
  Conn := TDieVixConnectionManager.Instance.CreateNewConnection;
  try
    Conn.Open;
    Conn.StartTransaction;
    try
      for I := 0 to High(Tables) do
      begin
        Result[I].TableName := Tables[I];
        Result[I].RowCount := Conn.ExecSQL('DELETE FROM ' + Tables[I]);
      end;
      if AScope = psAllData then
      begin
        StatusIndex := Length(Tables);
        Result[StatusIndex].TableName := 'DIE_STATUS';
        Result[StatusIndex].RowCount := Conn.ExecSQL(
          'DELETE FROM DIE_STATUS WHERE CODE NOT IN ' + BUILTIN_STATUS_CODES);
      end;
      Conn.Commit;
    except
      if Conn.InTransaction then
        Conn.Rollback;
      raise;
    end;
  finally
    Conn.Free;
  end;
end;

end.
