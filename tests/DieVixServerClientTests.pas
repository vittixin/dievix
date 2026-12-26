unit DieVixServerClientTests;

interface

uses
  System.SysUtils, System.IOUtils, System.Generics.Collections, System.Classes, System.SyncObjs,
  DUnitX.TestFramework, FireDAC.Comp.Client, FireDAC.Stan.Error,
  DieVix.Domain, DieVix.ConnectionManager, DieVix.Repositories, DieVix.BackupService,
  DieVix.PurgeService;

type
  [TestFixture]
  TDieVixServerClientTests = class
  private
    FM: TDieVixConnectionManager;
    FRoot, FUser, FPassword, FMigrations: string;
    FUserCreated: Boolean;
    function Client(const ARole: string): TDieVixConnectionManager;
  public
    [SetupFixture] procedure Setup;
    [TearDownFixture] procedure Cleanup;
    [Test] procedure RemotePathsAndAliasesStayOnServer;
    [Test] procedure ConnectionParametersUseRoleAndDoNotReplayWrites;
    [Test] procedure OperatorCanWorkButCannotAdminister;
    [Test] procedure ReadOnlyRoleCannotWrite;
    [Test] procedure SchemaVerificationDoesNotBackfillChecksums;
    [Test] procedure PurgeRestoresAndRetainsBuiltInStatuses;
    [Test] procedure MigrationLockExcludesAnotherAttachment;
    [Test] procedure StaleEditFromSecondConnectionIsRejected;
    [Test] procedure WrongRoleFailsConnectionTest;
    [Test] procedure TerminatedConnectionDoesNotReplayWrites;
    [Test] procedure RemoteBackupUsesServerPathsAndRejectsLocalFileOperations;
    [Test] procedure SimultaneousDuplicateInsertsPersistExactlyOnce;
    [Test] procedure ConnectionSetupBuildsWithoutOpeningDatabase;
  end;

implementation

uses frmConnectionSetup;

procedure TDieVixServerClientTests.Setup;
var Cfg: TDatabaseConfig; Count: Integer; Log: string;
begin
  FRoot := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)),
    '..\tmp\server_client_test_' + TGUID.NewGuid.ToString));
  ForceDirectories(FRoot);
  FMigrations := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\migrations'));
  FM := TDieVixConnectionManager.Create;
  Cfg := TDieVixConnectionManager.Instance.Config;
  Cfg.Database := TPath.Combine(FRoot, 'dievix_disposable_test.fdb');
  Cfg.RoleName := '';
  FM.Config := Cfg;
  FM.CreateDatabaseIfMissing;
  Assert.IsTrue(FM.ApplyMigrations(FMigrations, Count, Log), Log);
  Assert.IsTrue(FM.ApplyMigrations(FMigrations, Count, Log), Log);
  FUser := 'DVTEST_' + Copy(StringReplace(TGUID.NewGuid.ToString, '-', '', [rfReplaceAll]), 2, 16);
  FPassword := TGUID.NewGuid.ToString;
  FM.GetConnection.ExecSQL('CREATE USER ' + FUser + ' PASSWORD ''' + FPassword + ''' USING PLUGIN Srp');
  FUserCreated := True;
  FM.GetConnection.ExecSQL('GRANT DIEVIX_OPERATOR TO USER ' + FUser);
  FM.GetConnection.ExecSQL('GRANT DIEVIX_READONLY TO USER ' + FUser);
  if FM.GetConnection.InTransaction then FM.GetConnection.Commit;
end;

procedure TDieVixServerClientTests.Cleanup;
begin
  if Assigned(FM) then
  begin
    if FUserCreated then FM.GetConnection.ExecSQL('DROP USER ' + FUser);
    FreeAndNil(FM);
  end;
  if DirectoryExists(FRoot) then TDirectory.Delete(FRoot, True);
end;

function TDieVixServerClientTests.Client(const ARole: string): TDieVixConnectionManager;
var Cfg: TDatabaseConfig;
begin
  Result := TDieVixConnectionManager.Create;
  Cfg := FM.Config;
  Cfg.UserName := FUser;
  Cfg.Password := FPassword;
  Cfg.RoleName := ARole;
  Result.Config := Cfg;
end;

procedure TDieVixServerClientTests.RemotePathsAndAliasesStayOnServer;
var Cfg: TDatabaseConfig;
begin
  Cfg := FM.Config;
  Cfg.Server := '192.0.2.1';
  Cfg.Database := 'DIEVIX';
  Assert.AreEqual('DIEVIX', Cfg.ResolveDatabase(FRoot));
  Cfg.Database := 'D:\ServerData\DieVix.fdb';
  Assert.AreEqual(Cfg.Database, Cfg.ResolveDatabase(FRoot));
  Cfg.Database := '/srv/firebird/dievix.fdb';
  Assert.AreEqual(Cfg.Database, Cfg.ResolveDatabase(FRoot));
  Cfg.Server := 'localhost';
  Cfg.Database := 'DIEVIX';
  TFile.WriteAllText(TPath.Combine(FRoot, 'DIEVIX'), 'a local file is not a server alias');
  Assert.AreEqual('DIEVIX', Cfg.ResolveDatabase(FRoot));
  Cfg.Mode := cmEmbedded;
  Assert.AreEqual(TPath.Combine(FRoot, 'DIEVIX'), Cfg.ResolveDatabase(FRoot));
end;

procedure TDieVixServerClientTests.ConnectionParametersUseRoleAndDoNotReplayWrites;
var C: TFDConnection; Cfg: TDatabaseConfig;
begin
  C := TFDConnection.Create(nil);
  try
    Cfg := FM.Config;
    Cfg.RoleName := 'DIEVIX_OPERATOR';
    Cfg.Server := 'database-server';
    Cfg.Port := 3051;
    Cfg.Database := 'DIEVIX';
    TDieVixConnectionManager.ConfigureConnection(C, Cfg);
    Assert.AreEqual('DIEVIX', C.Params.Database);
    Assert.AreEqual('DIEVIX_OPERATOR', C.Params.Values['RoleName']);
    Assert.AreEqual('3051', C.Params.Values['Port']);
    Assert.IsFalse(C.ResourceOptions.AutoReconnect);
  finally C.Free; end;
end;

procedure TDieVixServerClientTests.OperatorCanWorkButCannotAdminister;
var M: TDieVixConnectionManager; Repo: TDieRepository; Die: TDie;
  Error, Log: string; Count: Integer;
begin
  M := Client('DIEVIX_OPERATOR');
  try
    Assert.IsTrue(M.TestConnection(Error), Error);
    Assert.IsFalse(M.IsDatabaseAdministrator);
    Assert.IsTrue(M.VerifySchema(FMigrations, Error), Error);
    Assert.IsFalse(M.ApplyMigrations(FMigrations, Count, Log));
    Assert.IsTrue(Log.Contains('administrator'), Log);
    Assert.WillRaiseAny(procedure begin
      M.GetConnection.ExecSQL('UPDATE APP_SETTING SET SETTING_VALUE = ''9999'' WHERE SETTING_KEY = ''MIN_AROUND_GAP_UM''');
    end);
    Assert.WillRaiseAny(procedure begin M.GetConnection.ExecSQL('CREATE TABLE ZZTEST_DENIED (ID INTEGER)'); end);
    Repo := TDieRepository.Create(M.GetConnection);
    try
      Die := Default(TDie);
      Die.SerialNo := 'ZZTEST-ROLE-OPERATOR';
      Die.Teeth := 96; Die.PitchUm := 3175;
      Die.AroundSizeMm := 50; Die.AcrossSizeMm := 40;
      Die.AroundUps := 1; Die.AcrossUps := 1;
      Die.Shape := 'RECTANGLE'; Die.CutType := 'ROTARY';
      Die.StatusCode := 'ACTIVE'; Die.GapStatus := 'APPROVED';
      Die.CreatedBy := 'spoofed actor'; Die.UpdatedBy := 'spoofed actor';
      Repo.Insert(Die);
      Die := Repo.GetByID(Die.ID);
      Assert.AreEqual(UpperCase(FUser), Die.CreatedBy);
      Assert.AreEqual(UpperCase(FUser), Die.UpdatedBy);
      Assert.AreEqual(UpperCase(FUser), Trim(string(M.GetConnection.ExecSQLScalar(
        'SELECT FIRST 1 CHANGED_BY FROM DIE_AUDIT_LOG WHERE DIE_ID = :D', [Die.ID]))));
    finally Repo.Free; end;
  finally M.Free; end;
end;

procedure TDieVixServerClientTests.ReadOnlyRoleCannotWrite;
var M: TDieVixConnectionManager; Error: string;
begin
  M := Client('DIEVIX_READONLY');
  try
    Assert.IsTrue(M.TestConnection(Error), Error);
    Assert.IsTrue(M.VerifySchema(FMigrations, Error), Error);
    M.GetConnection.ExecSQLScalar('SELECT COUNT(*) FROM V_DIE_CATALOG');
    Assert.WillRaiseAny(procedure begin
      M.GetConnection.ExecSQL('INSERT INTO CUSTOMER (CODE, NAME) VALUES (''ZZTEST_DENIED'', ''Denied'')');
    end);
    Assert.IsFalse(M.IsDatabaseAdministrator);
  finally M.Free; end;
end;

procedure TDieVixServerClientTests.SchemaVerificationDoesNotBackfillChecksums;
var Error, Checksum: string; M: TDieVixConnectionManager;
begin
  Checksum := string(FM.GetConnection.ExecSQLScalar('SELECT CHECKSUM FROM SCHEMA_VERSION WHERE VERSION_NUM = 1'));
  FM.GetConnection.ExecSQL('UPDATE SCHEMA_VERSION SET CHECKSUM = NULL WHERE VERSION_NUM = 1');
  if FM.GetConnection.InTransaction then FM.GetConnection.Commit;
  M := Client('DIEVIX_OPERATOR');
  try
    Assert.IsFalse(M.VerifySchema(FMigrations, Error));
    Assert.IsTrue(Error.Contains('checksum'), Error);
    Assert.IsTrue(Trim(string(FM.GetConnection.ExecSQLScalar('SELECT COALESCE(CHECKSUM, '''') FROM SCHEMA_VERSION WHERE VERSION_NUM = 1'))) = '');
  finally
    M.Free;
    FM.GetConnection.ExecSQL('UPDATE SCHEMA_VERSION SET CHECKSUM = :C WHERE VERSION_NUM = 1', [Checksum]);
    if FM.GetConnection.InTransaction then FM.GetConnection.Commit;
  end;
end;

procedure TDieVixServerClientTests.PurgeRestoresAndRetainsBuiltInStatuses;
var
  Manager: TDieVixConnectionManager;
  OriginalConfig, PurgeConfig: TDatabaseConfig;
  PurgePath: string;
  Applied: Integer;
  Log: string;
  PurgeService: TDieVixPurgeService;
  Rows, PreviewRows: TArray<TPurgeTableCount>;
  Row: TPurgeTableCount;
begin
  Manager := TDieVixConnectionManager.Instance;
  OriginalConfig := Manager.Config;
  PurgeConfig := FM.Config;
  PurgePath := TPath.Combine(FRoot, 'purge_status_disposable_test.fdb');
  PurgeConfig.Database := PurgePath;
  Manager.Config := PurgeConfig;
  try
    Manager.CreateDatabaseIfMissing;
    Assert.IsTrue(Manager.ApplyMigrations(FMigrations, Applied, Log), Log);

    Manager.GetConnection.ExecSQL('DELETE FROM DIE_STATUS WHERE CODE = ''ACTIVE''');
    Manager.GetConnection.ExecSQL('DELETE FROM SCHEMA_VERSION WHERE VERSION_NUM = 19');
    Assert.IsTrue(Manager.ApplyMigrations(FMigrations, Applied, Log), Log);
    Assert.AreEqual(1, Integer(Manager.GetConnection.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = ''ACTIVE''')));

    Manager.GetConnection.ExecSQL(
      'INSERT INTO DIE_STATUS (CODE, DESCRIPTION, IS_USABLE, BADGE_COLOR, SORT_ORDER) ' +
      'VALUES (''ZZTEST_CUSTOM'', ''Test custom status'', 1, ''Blue'', 999)');
    PurgeService := TDieVixPurgeService.Create;
    try
      PreviewRows := PurgeService.PreviewCounts(psAllData);
      Row := PreviewRows[High(PreviewRows)];
      Assert.AreEqual('DIE_STATUS', Row.TableName);
      Assert.AreEqual(1, Row.RowCount);
      Rows := PurgeService.Purge(psAllData);
    finally
      PurgeService.Free;
    end;

    Assert.AreEqual(0, Integer(Manager.GetConnection.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = ''ZZTEST_CUSTOM''')));
    Assert.AreEqual(1, Integer(Manager.GetConnection.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = ''ACTIVE''')));
    Assert.AreEqual(1, Integer(Manager.GetConnection.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = ''REPAIR''')));
    Assert.AreEqual(1, Integer(Manager.GetConnection.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = ''ARCHIVED''')));

    Manager.GetConnection.ExecSQL(
      'INSERT INTO CYLINDER_SIZE (TEETH, PITCH_UM, IS_ACTIVE) VALUES (96, 3175, 1)');
    Manager.GetConnection.ExecSQL(
      'INSERT INTO DIE (SERIAL_NO, TEETH, PITCH_UM, AROUND_SIZE_MM, ACROSS_SIZE_MM, ' +
      'AROUND_UPS, ACROSS_UPS) VALUES ' +
      '(''ZZTEST-PURGE-ACTIVE'', 96, 3175, 50, 40, 1, 1)');
    Assert.AreEqual(1, Integer(Manager.GetConnection.ExecSQLScalar(
      'SELECT COUNT(*) FROM DIE WHERE SERIAL_NO = ''ZZTEST-PURGE-ACTIVE''')));

    Row := Rows[High(Rows)];
    Assert.AreEqual('DIE_STATUS', Row.TableName);
    Assert.AreEqual(1, Row.RowCount);
  finally
    Manager.Config := OriginalConfig;
    if FileExists(PurgePath) then
      TFile.Delete(PurgePath);
  end;
end;

procedure TDieVixServerClientTests.MigrationLockExcludesAnotherAttachment;
var L1, L2: TFDConnection;
begin
  L1 := FM.AcquireMigrationLock;
  try
    Assert.WillRaise(procedure begin L2 := FM.AcquireMigrationLock; L2.Free; end, EDieVixValidationException);
  finally L1.Free; end;
  L2 := FM.AcquireMigrationLock;
  L2.Free;
end;

procedure TDieVixServerClientTests.StaleEditFromSecondConnectionIsRejected;
var C1, C2: TFDConnection; R1, R2: TDieRepository; D1, D2: TDie;
begin
  C1 := FM.CreateNewConnection; C2 := FM.CreateNewConnection;
  try
    C1.Open; C2.Open;
    R1 := TDieRepository.Create(C1); R2 := TDieRepository.Create(C2);
    try
      D1 := Default(TDie);
      D1.SerialNo := 'ZZTEST-TWO-CLIENTS'; D1.Teeth := 96; D1.PitchUm := 3175;
      D1.AroundSizeMm := 50; D1.AcrossSizeMm := 40; D1.AroundUps := 1; D1.AcrossUps := 1;
      D1.Shape := 'RECTANGLE'; D1.CutType := 'ROTARY'; D1.StatusCode := 'ACTIVE';
      D1.GapStatus := 'APPROVED'; R1.Insert(D1);
      D1 := R1.GetByID(D1.ID); D2 := R2.GetByID(D1.ID);
      D1.Description := 'first client'; Assert.IsTrue(R1.Update(D1));
      D2.Description := 'stale second client';
      Assert.WillRaise(procedure begin R2.Update(D2); end, EDieVixConcurrencyException);
      Assert.AreEqual('first client', R2.GetByID(D1.ID).Description);
      D1 := R1.GetByID(D1.ID); D2 := R2.GetByID(D1.ID);
      Assert.IsTrue(R1.ChangeStatus(D1.ID, 'REPAIR', 'first client status change', 'TEST', D1.Version));
      Assert.WillRaise(procedure begin
        R2.ChangeStatus(D2.ID, 'ACTIVE', 'stale status change', 'TEST', D2.Version);
      end, EDieVixConcurrencyException);
      Assert.AreEqual('REPAIR', R2.GetByID(D1.ID).StatusCode);
    finally R1.Free; R2.Free; end;
  finally C1.Free; C2.Free; end;
end;

procedure TDieVixServerClientTests.WrongRoleFailsConnectionTest;
var M: TDieVixConnectionManager; Error: string;
begin
  M := Client('RDB$ADMIN');
  try
    Assert.IsFalse(M.TestConnection(Error));
    Assert.IsTrue(Error.Contains('role'), Error);
  finally M.Free; end;
end;

procedure TDieVixServerClientTests.TerminatedConnectionDoesNotReplayWrites;
var C, Killer: TFDConnection; AttachmentID: Int64;
begin
  C := FM.CreateNewConnection;
  Killer := FM.CreateNewConnection;
  try
    C.Open;
    AttachmentID := C.ExecSQLScalar('SELECT CURRENT_CONNECTION FROM RDB$DATABASE');
    Killer.Open;
    Killer.ExecSQL('DELETE FROM MON$ATTACHMENTS WHERE MON$ATTACHMENT_ID = :ID', [AttachmentID]);
    if Killer.InTransaction then Killer.Commit;
    Killer.Close;
    Assert.IsFalse(C.ResourceOptions.AutoReconnect);
    Assert.WillRaiseAny(procedure begin
      C.ExecSQL('INSERT INTO CUSTOMER (CODE, NAME) VALUES (''ZZTEST_RETRY'', ''Retained form data'')');
    end);
    C.Close;
    C.Open;
    Assert.AreEqual(0, Integer(C.ExecSQLScalar('SELECT COUNT(*) FROM CUSTOMER WHERE CODE = ''ZZTEST_RETRY''')));
    // An explicit retry after reconnect writes exactly once.
    C.ExecSQL('INSERT INTO CUSTOMER (CODE, NAME) VALUES (''ZZTEST_RETRY'', ''Retained form data'')');
    Assert.AreEqual(1, Integer(C.ExecSQLScalar('SELECT COUNT(*) FROM CUSTOMER WHERE CODE = ''ZZTEST_RETRY''')));
  finally C.Free; Killer.Free; end;
end;

procedure TDieVixServerClientTests.RemoteBackupUsesServerPathsAndRejectsLocalFileOperations;
var Original, Cfg: TDatabaseConfig; S: TDieVixBackupService; B: TBackupResult; R: TRestoreResult;
begin
  Original := TDieVixConnectionManager.Instance.Config;
  Cfg := FM.Config;
  // A second loopback address exercises the remote-services path against the real server.
  Cfg.Server := '127.0.0.2';
  Cfg.ServerBackupDirectory := FRoot;
  S := TDieVixBackupService.Create;
  try
    TDieVixConnectionManager.Instance.Config := Cfg;
    B := S.BackupDatabase;
    Assert.IsTrue(B.Success, B.ErrorMessage);
    Assert.AreEqual(Int64(-1), B.FileSizeBytes, 'Remote file size must not be read from the client filesystem');
    Assert.IsTrue(FileExists(B.TargetFilePath), 'The actual Firebird server must have written the backup');
    B := S.BackupDatabasePhysical;
    Assert.IsFalse(B.Success);
    Assert.IsTrue(B.ErrorMessage.Contains('server'), B.ErrorMessage);
    R := S.RestoreDatabase('remote.fbk', TPath.Combine(FRoot, 'must_not_exist.fdb'));
    Assert.IsFalse(R.Success);
    Assert.IsFalse(FileExists(TPath.Combine(FRoot, 'must_not_exist.fdb')));
    B := S.BackupFullSystem(TPath.Combine(FRoot, 'must_not_exist.zip'));
    Assert.IsFalse(B.Success);
    Assert.IsFalse(FileExists(TPath.Combine(FRoot, 'must_not_exist.zip')));
  finally
    TDieVixConnectionManager.Instance.Config := Original;
    S.Free;
  end;
end;

procedure TDieVixServerClientTests.SimultaneousDuplicateInsertsPersistExactlyOnce;
var
  Gate: TEvent;
  T1, T2: TThread;
  Cfg: TDatabaseConfig;
  Successes, Duplicates: Integer;
  Errors: array[0..1] of string;
  function Worker(const AIndex: Integer): TThread;
  begin
    Result := TThread.CreateAnonymousThread(procedure
    var C: TFDConnection;
    begin
      C := TFDConnection.Create(nil);
      try
        try
          TDieVixConnectionManager.ConfigureConnection(C, Cfg);
          C.Open;
          if Gate.WaitFor(5000) <> wrSignaled then raise Exception.Create('Concurrent insert start timed out');
          C.StartTransaction;
          try
            C.ExecSQL('INSERT INTO DIE (SERIAL_NO, TEETH, PITCH_UM, AROUND_SIZE_MM, ACROSS_SIZE_MM, AROUND_UPS, ACROSS_UPS) ' +
              'VALUES (''ZZTEST-CONCURRENT-INSERT'', 96, 3175, 50, 40, 1, 1)');
            C.Commit;
            TInterlocked.Increment(Successes);
          except
            on E: EFDDBEngineException do
            begin
              if C.InTransaction then C.Rollback;
              if E.Kind = ekUKViolated then TInterlocked.Increment(Duplicates)
              else Errors[AIndex] := E.Message;
            end;
          end;
        except on E: Exception do Errors[AIndex] := E.Message; end;
      finally C.Free; end;
    end);
    Result.FreeOnTerminate := False;
  end;
begin
  Successes := 0; Duplicates := 0;
  Cfg := FM.Config;
  Gate := TEvent.Create(nil, True, False, '');
  T1 := Worker(0); T2 := Worker(1);
  try
    T1.Start; T2.Start; Gate.SetEvent;
    T1.WaitFor; T2.WaitFor;
    Assert.AreEqual('', Errors[0]); Assert.AreEqual('', Errors[1]);
    Assert.AreEqual(1, Successes);
    Assert.AreEqual(1, Duplicates);
    Assert.AreEqual(1, Integer(FM.GetConnection.ExecSQLScalar('SELECT COUNT(*) FROM DIE WHERE SERIAL_NO = ''ZZTEST-CONCURRENT-INSERT''')));
  finally T1.Free; T2.Free; Gate.Free; end;
end;

procedure TDieVixServerClientTests.ConnectionSetupBuildsWithoutOpeningDatabase;
var F: TfrmConnectionSetup;
begin
  F := TfrmConnectionSetup.Create(nil);
  try
    Assert.IsTrue(F.ControlCount > 15);
    Assert.AreEqual('DieVix - Database Connection', F.Caption);
  finally F.Free; end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDieVixServerClientTests);
end.
