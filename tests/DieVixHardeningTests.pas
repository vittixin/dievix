unit DieVixHardeningTests;
interface
uses System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections,
  System.Hash, System.Zip, DUnitX.TestFramework, FireDAC.Comp.Client,
  DieVix.Domain, DieVix.ConnectionManager, DieVix.CalculationEngine,
  DieVix.Repositories, DieVix.ReportRepository, DieVix.ReportService, DieVix.MasterDataService;
type
  [TestFixture]
  TDieVixHardeningTests = class
  private
    FRoot: string;
    function MigrationDir(const AName: string; const AMax: Integer): string;
    function NewDatabase(const AName: string): TDieVixConnectionManager;
    function Rows(const AConn: TFDConnection): string;
  public
    [SetupFixture] procedure Setup;
    [TearDownFixture] procedure Cleanup;
    [Test] procedure UpgradeV011PreservesRowsAndPolicy;
    [Test] procedure HistoricalChecksumsAcceptOnlyNewlineChanges;
    [Test] procedure TransactionalFailureCanRetry;
    [Test] procedure DisabledGapNoticeIsPersistentAndDoesNotChangePolicy;
    [Test] procedure UpgradePreservesDisabledAndCustomThresholds;
  end;
implementation
procedure TDieVixHardeningTests.Setup;
var G: TGUID;
begin
  CreateGUID(G);
  FRoot := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\tmp\hardening_test_' + GUIDToString(G)));
  ForceDirectories(FRoot);
end;
procedure TDieVixHardeningTests.Cleanup;
begin
  TDirectory.Delete(FRoot, True);
end;
function TDieVixHardeningTests.MigrationDir(const AName: string; const AMax: Integer): string;
var F: string;
begin
  Result := TPath.Combine(FRoot, AName);
  ForceDirectories(Result);
  for F in TDirectory.GetFiles(TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\migrations')), 'V*.sql') do
    if StrToInt(Copy(ExtractFileName(F), 2, 3)) <= AMax then
      TFile.Copy(F, TPath.Combine(Result, ExtractFileName(F)), True);
end;
function TDieVixHardeningTests.NewDatabase(const AName: string): TDieVixConnectionManager;
var Cfg: TDatabaseConfig;
begin
  Result := TDieVixConnectionManager.Create;
  Cfg := TDieVixConnectionManager.Instance.Config;
  Cfg.Database := TPath.Combine(FRoot, AName + '_disposable_test.fdb');
  Result.Config := Cfg;
  Result.CreateDatabaseIfMissing;
end;
function TDieVixHardeningTests.Rows(const AConn: TFDConnection): string;
var Q: TFDQuery; I: Integer;
begin
  Result := '';
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.Open('SELECT * FROM DIE ORDER BY ID');
    while not Q.Eof do
    begin
      for I := 0 to Q.FieldCount - 1 do
        Result := Result + Q.Fields[I].FieldName + '=' + BoolToStr(Q.Fields[I].IsNull, True) + ':' + Q.Fields[I].AsString + #9;
      Result := Result + #10;
      Q.Next;
    end;
  finally Q.Free; end;
end;
procedure TDieVixHardeningTests.UpgradeV011PreservesRowsAndPolicy;
const Labels: array[0..5] of Int64 = (301800,301801,302400,302401,304801,115533);
var M: TDieVixConnectionManager; C: TFDConnection; Q: TFDQuery;
  Count, I, Teeth, Ups, ID: Integer; Log, BeforeRows, Expected, Dir: string;
  Gap: TGapResult; Filter: TDieSearchFilter; Repo: IDieRepository; Dies: TList<TDie>;
  Reports: TDieVixReportService; Z: TZipFile; Bytes: TBytes; Found: Boolean;
begin
  M := NewDatabase('upgrade');
  try
    Dir := MigrationDir('v011',11);
    Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log);
    C := M.GetConnection;
    C.ExecSQL('UPDATE APP_SETTING SET SETTING_VALUE = ''2400'' WHERE SETTING_KEY = ''HARD_BLOCK_GAP_UM''');
    C.ExecSQL('UPDATE APP_SETTING SET SETTING_VALUE = ''3000'' WHERE SETTING_KEY = ''MIN_AROUND_GAP_UM''');
    for I := 0 to High(Labels) do
    begin
      Teeth := 96; Ups := 1;
      if I = High(Labels) then begin Teeth := 112; Ups := 3; end;
      Gap := CalculateAroundGap(Teeth,Labels[I],Ups,3000,2400);
      C.ExecSQL('INSERT INTO DIE (SERIAL_NO,TEETH,PITCH_UM,AROUND_SIZE_MM,ACROSS_SIZE_MM,AROUND_UPS,ACROSS_UPS,AROUND_GAP_UM,GAP_STATUS) '+
        'VALUES (:S,:T,:P,:A,40,:U,1,:G,''WARNING_SUB3MM'')',
        ['ZZTEST-UPGRADE-'+IntToStr(I),Teeth,STANDARD_PITCH_UM,UmToMm(Labels[I]),Ups,Gap.AroundGapUm]);
    end;
    BeforeRows := Rows(C);
    Assert.IsTrue(M.ApplyMigrations(MigrationDir('current',999),Count,Log),Log);
    Assert.AreEqual(BeforeRows,Rows(C),'Upgrade must not rewrite any die column');
    Q := TFDQuery.Create(nil);
    try
      Q.Connection := C;
      Q.Open('SELECT SETTING_VALUE FROM APP_SETTING WHERE SETTING_KEY = ''HARD_BLOCK_GAP_UM''');
      Assert.AreEqual('2400',Q.Fields[0].AsString); Q.Close;
      Q.Open('SELECT SETTING_VALUE FROM APP_SETTING WHERE SETTING_KEY = ''MIN_AROUND_GAP_UM''');
      Assert.AreEqual('3000',Q.Fields[0].AsString); Q.Close;
      for I := 0 to High(Labels) do
      begin
        Teeth := 96; Ups := 1;
        if I = High(Labels) then begin Teeth := 112; Ups := 3; end;
        Gap := CalculateAroundGap(Teeth,Labels[I],Ups,3000,2400);
        case Gap.Status of
          gsMechanicallyRejected: Expected := 'REJECTED_MECHANICAL';
          gsSubStandardWarning: Expected := 'WARNING_SUB3MM';
        else Expected := 'APPROVED'; end;
        Q.Open('SELECT GAP_POLICY_STATUS FROM V_DIE_CATALOG WHERE SERIAL_NO = ''ZZTEST-UPGRADE-'+IntToStr(I)+'''');
        Assert.AreEqual(Expected,Q.Fields[0].AsString,'Boundary '+IntToStr(I)); Q.Close;
      end;
      Repo := TDieRepository.Create(C);
      Filter := TDieSearchFilter.Default; Filter.SearchText := 'ZZTEST-UPGRADE-1'; Filter.OnlySub3mm := True;
      Dies := Repo.Search(Filter); try Assert.AreEqual<Integer>(1,Dies.Count); finally Dies.Free; end;
      TReportRepository.OpenCatalog(Q,Filter); Assert.AreEqual(1,Q.RecordCount); Q.Close;
      C.ExecSQL('UPDATE APP_SETTING SET SETTING_VALUE = ''2800'' WHERE SETTING_KEY = ''MIN_AROUND_GAP_UM''');
      Dies := Repo.Search(Filter); try Assert.AreEqual<Integer>(0,Dies.Count); finally Dies.Free; end;
      TReportRepository.OpenCatalog(Q,Filter); Assert.IsTrue(Q.IsEmpty); Q.Close;
      Q.Open('SELECT ID, GAP_POLICY_STATUS FROM V_DIE_CATALOG WHERE SERIAL_NO = ''ZZTEST-UPGRADE-1''');
      ID := Q.Fields[0].AsInteger; Assert.AreEqual('APPROVED',Q.Fields[1].AsString); Q.Close;
      TReportRepository.OpenToolingCard(Q,ID); Assert.AreEqual('APPROVED',Q.FieldByName('GAP_POLICY_STATUS').AsString); Q.Close;
      // Exercise actual rendering with a template that displays the policy column.
      Dir := TPath.Combine(FRoot,'reports'); ForceDirectories(Dir);
      TFile.WriteAllText(TPath.Combine(Dir,'die_register_catalog.vrt'),
        TFile.ReadAllText(TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\reports\die_register_catalog.vrt'))).Replace('[STATUS_NAME]','[GAP_POLICY_STATUS]'));
      Reports := TDieVixReportService.Create(C,Dir);
      try
        Filter.OnlySub3mm := False;
        Assert.IsTrue(Reports.ExportRegisterCatalogXlsx(Filter,TPath.Combine(FRoot,'live.xlsx')));
      finally Reports.Free; end;
      Z := TZipFile.Create;
      try
        Z.Open(TPath.Combine(FRoot,'live.xlsx'),zmRead); Found := False;
        for I := 0 to Z.FileCount-1 do if ExtractFileExt(Z.FileNames[I]) = '.xml' then
        begin Z.Read(Z.FileNames[I],Bytes); Found := Found or TEncoding.UTF8.GetString(Bytes).Contains('APPROVED'); end;
        Assert.IsTrue(Found,'Exported report must contain live status');
      finally Z.Free; end;
    finally Q.Free; end;
    Repo := nil;
  finally M.Free; end;
end;
procedure TDieVixHardeningTests.HistoricalChecksumsAcceptOnlyNewlineChanges;
var M: TDieVixConnectionManager; Dir,F,Text,Log,Stored: string; Count: Integer; Q: TFDQuery;
begin
  M := NewDatabase('checksums');
  try
    Dir := MigrationDir('old-checksums',11);
    Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log);
    Q := TFDQuery.Create(nil);
    try
      Q.Connection := M.GetConnection;
      Q.Open('SELECT CHECKSUM FROM SCHEMA_VERSION WHERE VERSION_NUM = 11'); Stored := Q.Fields[0].AsString; Q.Close;
      for F in TDirectory.GetFiles(Dir,'*.sql') do
      begin
        Text := TEncoding.UTF8.GetString(TFile.ReadAllBytes(F)).Replace(#13#10,#10);
        TFile.WriteAllBytes(F,TEncoding.UTF8.GetBytes(Text));
      end;
      Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log); Assert.AreEqual(0,Count);
      for F in TDirectory.GetFiles(Dir,'*.sql') do
      begin
        Text := TEncoding.UTF8.GetString(TFile.ReadAllBytes(F)).Replace(#13#10,#10).Replace(#10,#13#10);
        TFile.WriteAllBytes(F,TEncoding.UTF8.GetBytes(Text));
      end;
      Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log);
      Q.Open('SELECT CHECKSUM FROM SCHEMA_VERSION WHERE VERSION_NUM = 11'); Assert.AreEqual(Stored,Q.Fields[0].AsString); Q.Close;
      F := TDirectory.GetFiles(Dir,'V011*.sql')[0]; TFile.AppendAllText(F,'-- real change');
      Assert.IsFalse(M.ApplyMigrations(Dir,Count,Log)); Assert.IsTrue(Log.Contains('CHECKSUM MISMATCH'));
    finally Q.Free; end;
  finally M.Free; end;
end;
procedure TDieVixHardeningTests.TransactionalFailureCanRetry;
var M: TDieVixConnectionManager; Dir,Log,F: string; Count: Integer; Q: TFDQuery;
begin
  M := NewDatabase('retry');
  try
    Assert.IsTrue(M.ApplyMigrations(MigrationDir('retry-base',999),Count,Log),Log);
    Dir := TPath.Combine(FRoot,'retry-script'); ForceDirectories(Dir); F := TPath.Combine(Dir,'V099__retry.sql');
    TFile.WriteAllText(F,'CREATE TABLE ZZTEST_RETRY (ID INTEGER);'+sLineBreak+'INSERT INTO ZZTEST_MISSING_TABLE VALUES (1);');
    Assert.IsFalse(M.ApplyMigrations(Dir,Count,Log)); Assert.IsTrue(Log.Contains('V099__retry.sql'),Log);
    Q := TFDQuery.Create(nil);
    try
      Q.Connection := M.GetConnection;
      Q.Open('SELECT COUNT(*) FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = ''ZZTEST_RETRY''');
      Assert.AreEqual(0,Q.Fields[0].AsInteger); Q.Close;
      TFile.WriteAllText(F,'CREATE TABLE ZZTEST_RETRY (ID INTEGER);');
      Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log); Assert.AreEqual(1,Count);
      Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log); Assert.AreEqual(0,Count);
    finally Q.Free; end;
  finally M.Free; end;
end;
procedure TDieVixHardeningTests.DisabledGapNoticeIsPersistentAndDoesNotChangePolicy;
var M: TDieVixConnectionManager; S: TMasterDataService; R: IAppSettingRepository; Count: Integer; Log: string;
begin
  M := NewDatabase('notice');
  try
    Assert.IsTrue(M.ApplyMigrations(MigrationDir('notice-base',999),Count,Log),Log);
    R := TAppSettingRepository.Create(M.GetConnection);
    Assert.AreEqual(Int64(DEFAULT_HARD_BLOCK_GAP_UM),R.GetInt('HARD_BLOCK_GAP_UM'));
    S := TMasterDataService.Create(nil,nil,nil,nil,nil,nil,R);
    try
      Assert.IsFalse(S.ShouldShowDisabledGapNotice);
      R.SetValue('HARD_BLOCK_GAP_UM','0'); Assert.IsTrue(S.ShouldShowDisabledGapNotice);
      S.DismissDisabledGapNotice; Assert.IsFalse(S.ShouldShowDisabledGapNotice);
      Assert.AreEqual('0',R.GetValue('HARD_BLOCK_GAP_UM'));
      Assert.IsTrue(M.ApplyMigrations(MigrationDir('notice-current',999),Count,Log),Log);
      Assert.AreEqual('0',R.GetValue('HARD_BLOCK_GAP_UM'));
    finally S.Free; end;
    R := nil;
  finally M.Free; end;
end;
procedure TDieVixHardeningTests.UpgradePreservesDisabledAndCustomThresholds;
const HardValues: array[0..1] of string = ('0','2500');
var M: TDieVixConnectionManager; I,Count: Integer; Log,Dir: string; R: IAppSettingRepository;
begin
  for I := 0 to High(HardValues) do
  begin
    M := NewDatabase('preserve'+IntToStr(I));
    try
      Dir := MigrationDir('preserve-old'+IntToStr(I),11);
      Assert.IsTrue(M.ApplyMigrations(Dir,Count,Log),Log);
      R := TAppSettingRepository.Create(M.GetConnection);
      R.SetValue('HARD_BLOCK_GAP_UM',HardValues[I]); R.SetValue('MIN_AROUND_GAP_UM','2900');
      Assert.IsTrue(M.ApplyMigrations(MigrationDir('preserve-new'+IntToStr(I),999),Count,Log),Log);
      Assert.AreEqual(HardValues[I],R.GetValue('HARD_BLOCK_GAP_UM'));
      Assert.AreEqual('2900',R.GetValue('MIN_AROUND_GAP_UM'));
      R := nil;
    finally M.Free; end;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDieVixHardeningTests);
end.
