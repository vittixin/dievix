unit DieVixBackupTests;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  DUnitX Test Suite: Database & Report Backup Service
==============================================================================}

interface

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  System.Zip,
  System.JSON,
  FireDAC.Comp.Client,
  DUnitX.TestFramework,
  DieVix.Domain,
  DieVix.ConnectionManager,
  DieVix.BackupService;

type
  [TestFixture]
  TDieVixBackupTests = class
  private
    FBackupService: TDieVixBackupService;
    FTestWorkDir: string;
    FReportsDir: string;
  public
    [SetupFixture]
    procedure SetupFixture;

    [TearDownFixture]
    procedure TearDownFixture;

    [Setup]
    procedure Setup;

    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestAvailableReportTemplatesDiscovery;

    [Test]
    procedure TestBackupReportsToZip;

    [Test]
    procedure TestVerifyReportsArchive;

    [Test]
    procedure TestBackupReportsToFolder;

    [Test]
    procedure TestRestoreReportsFromZip;

    [Test]
    procedure TestRestoreReportsRejectsCorruptTemplate;

    [Test]
    procedure TestDatabaseBackupToFbk;

    [Test]
    procedure TestVerifyDatabaseBackup;

    [Test]
    procedure TestPhysicalHotBackup;

    [Test]
    procedure TestFullSystemBackupBundleAndManifest;

    [Test]
    procedure TestEnumerateBackupsCatalog;
    [Test]
    procedure RestoreRejectsMissingChecksumsAndConnectedDatabase;
    [Test] procedure ReportHashAndLegacyBundleVerification;
    [Test] procedure PreRestoreBackupContainsPreviousDatabase;
    [Test] procedure RestoreFullSystemRejectsZipSlip;
  end;

implementation

{ TDieVixBackupTests }

procedure TDieVixBackupTests.SetupFixture;
var
  ExeDir: string;
begin
  ExeDir := ExtractFilePath(ParamStr(0));
  FTestWorkDir := TPath.Combine(ExeDir, 'test_backup_sandbox');
  if DirectoryExists(FTestWorkDir) then
    TDirectory.Delete(FTestWorkDir, True);
  ForceDirectories(FTestWorkDir);

  // Discover reports directory
  FReportsDir := TPath.Combine(ExeDir, 'reports');
  if not DirectoryExists(FReportsDir) then
    FReportsDir := TPath.Combine(ExeDir, '..\reports');
  if not DirectoryExists(FReportsDir) then
    FReportsDir := TPath.Combine(ExeDir, '..\..\reports');

  FBackupService := TDieVixBackupService.Create(FReportsDir, FTestWorkDir);
end;

procedure TDieVixBackupTests.TearDownFixture;
begin
  FBackupService.Free;
  if DirectoryExists(FTestWorkDir) then
  begin
    try
      TDirectory.Delete(FTestWorkDir, True);
    except
      // Ignore cleanup lock
    end;
  end;
end;

procedure TDieVixBackupTests.Setup;
begin
  // Per-test setup
end;

procedure TDieVixBackupTests.TearDown;
begin
  // Per-test teardown
end;

procedure TDieVixBackupTests.TestAvailableReportTemplatesDiscovery;
var
  Templates: TArray<TReportTemplateInfo>;
  I: Integer;
  FoundCard, FoundCatalog, FoundMatrix: Boolean;
begin
  Templates := FBackupService.GetAvailableReportTemplates;
  Assert.IsTrue(Length(Templates) >= 3, 'Must discover at least 3 standard .vrt report templates');

  FoundCard := False;
  FoundCatalog := False;
  FoundMatrix := False;

  for I := 0 to High(Templates) do
  begin
    Assert.IsTrue(Templates[I].IsValid, 'Discovered template must be valid JSON: ' + Templates[I].FileName);
    Assert.IsTrue(Templates[I].FileSizeBytes > 0, 'Template file size must be non-zero');

    if SameText(Templates[I].FileName, 'die_tooling_card.vrt') then
      FoundCard := True
    else if SameText(Templates[I].FileName, 'die_register_catalog.vrt') then
      FoundCatalog := True
    else if SameText(Templates[I].FileName, 'cylinder_fleet_matrix.vrt') then
      FoundMatrix := True;
  end;

  Assert.IsTrue(FoundCard, 'die_tooling_card.vrt must be discovered');
  Assert.IsTrue(FoundCatalog, 'die_register_catalog.vrt must be discovered');
  Assert.IsTrue(FoundMatrix, 'cylinder_fleet_matrix.vrt must be discovered');
end;

procedure TDieVixBackupTests.TestBackupReportsToZip;
var
  TargetZip: string;
  Res: TBackupResult;
begin
  TargetZip := TPath.Combine(FTestWorkDir, 'test_reports_backup.zip');
  if FileExists(TargetZip) then
    TFile.Delete(TargetZip);

  Res := FBackupService.BackupReportsToZip(TargetZip);
  Assert.IsTrue(Res.Success, 'BackupReportsToZip must succeed: ' + Res.ErrorMessage);
  Assert.IsTrue(FileExists(TargetZip), 'Backup ZIP file must exist on disk');
  Assert.IsTrue(Res.ItemCount >= 3, 'Must have archived at least 3 report templates');
  Assert.IsTrue(Res.FileSizeBytes > 0, 'ZIP archive size must be greater than zero');
  Assert.AreEqual(TargetZip, Res.TargetFilePath, 'TargetFilePath must match requested destination');
end;

procedure TDieVixBackupTests.TestVerifyReportsArchive;
var
  TargetZip, Details: string;
  Count: Integer;
  Res: TBackupResult;
  Valid: Boolean;
begin
  TargetZip := TPath.Combine(FTestWorkDir, 'test_reports_verify.zip');
  Res := FBackupService.BackupReportsToZip(TargetZip);
  Assert.IsTrue(Res.Success, 'Prerequisite backup must succeed');

  Valid := FBackupService.VerifyReportsArchive(TargetZip, Count, Details);
  Assert.IsTrue(Valid, 'Reports archive verification must succeed');
  Assert.IsTrue(Count >= 3, 'Verified archive must report at least 3 templates');
  Assert.IsTrue(Pos('template', Details) > 0, 'Details message must describe verified contents');
end;

procedure TDieVixBackupTests.TestBackupReportsToFolder;
var
  TargetDir: string;
  Res: TBackupResult;
  Files: TArray<string>;
begin
  TargetDir := TPath.Combine(FTestWorkDir, 'folder_backup_test');
  Res := FBackupService.BackupReportsToFolder(TargetDir);
  Assert.IsTrue(Res.Success, 'BackupReportsToFolder must succeed: ' + Res.ErrorMessage);
  Assert.IsTrue(DirectoryExists(TargetDir), 'Target backup folder must exist');

  Files := TDirectory.GetFiles(TargetDir, '*.vrt');
  Assert.IsTrue(Length(Files) >= 3, 'Target folder must contain all .vrt template files');
end;

procedure TDieVixBackupTests.TestRestoreReportsFromZip;
var
  TargetZip, RestoreDir: string;
  BackupRes: TBackupResult;
  RestRes: TRestoreResult;
  Files: TArray<string>;
begin
  TargetZip := TPath.Combine(FTestWorkDir, 'reports_for_restore.zip');
  BackupRes := FBackupService.BackupReportsToZip(TargetZip);
  Assert.IsTrue(BackupRes.Success, 'Backup step must succeed');

  RestoreDir := TPath.Combine(FTestWorkDir, 'restore_from_zip_target');
  RestRes := FBackupService.RestoreReportsFromZip(TargetZip, RestoreDir, True);
  Assert.IsTrue(RestRes.Success, 'RestoreReportsFromZip must succeed: ' + RestRes.ErrorMessage);
  Assert.IsTrue(RestRes.RestoredCount >= 3, 'Must restore at least 3 templates');

  Files := TDirectory.GetFiles(RestoreDir, '*.vrt');
  Assert.IsTrue(Length(Files) >= 3, 'Restored directory must contain at least 3 .vrt files');
end;

procedure TDieVixBackupTests.TestRestoreReportsRejectsCorruptTemplate;
var
  ZipPath, RestoreDir: string;
  Zip: TZipFile;
  RestRes: TRestoreResult;
  ValidContent, CorruptContent: string;
begin
  ZipPath := TPath.Combine(FTestWorkDir, 'test_corrupt_template.zip');
  RestoreDir := TPath.Combine(FTestWorkDir, 'corrupt_test_target');
  if FileExists(ZipPath) then
    TFile.Delete(ZipPath);

  ValidContent := '{"Version":2,"Title":"Valid Test Report","Objects":[],"PageSettings":{}}';
  CorruptContent := '{"This is not valid json report: missing bracket';

  Zip := TZipFile.Create;
  try
    Zip.Open(ZipPath, zmWrite);
    Zip.Add(TEncoding.UTF8.GetBytes(ValidContent), 'valid_report.vrt');
    Zip.Add(TEncoding.UTF8.GetBytes(CorruptContent), 'corrupt_report.vrt');
    Zip.Close;
  finally
    Zip.Free;
  end;

  RestRes := FBackupService.RestoreReportsFromZip(ZipPath, RestoreDir, True);
  Assert.IsTrue(RestRes.Success, 'Restore must proceed and recover valid templates while rejecting corrupt ones');
  Assert.AreEqual(1, RestRes.RestoredCount, 'Exactly 1 valid template must be restored');
  Assert.IsTrue(FileExists(TPath.Combine(RestoreDir, 'valid_report.vrt')), 'valid_report.vrt must exist');
  Assert.IsFalse(FileExists(TPath.Combine(RestoreDir, 'corrupt_report.vrt')), 'corrupt_report.vrt must not be restored');
end;

procedure TDieVixBackupTests.TestDatabaseBackupToFbk;
var
  TargetFbk: string;
  Res: TBackupResult;
begin
  TargetFbk := TPath.Combine(FTestWorkDir, 'dievix_unit_test.fbk');
  if FileExists(TargetFbk) then
    TFile.Delete(TargetFbk);

  Res := FBackupService.BackupDatabase(TargetFbk, True, False);
  Assert.IsTrue(Res.Success, 'BackupDatabase must succeed: ' + Res.ErrorMessage);
  Assert.IsTrue(FileExists(TargetFbk), 'Target .fbk file must exist on disk');
  Assert.IsTrue(Res.FileSizeBytes > 1024, 'Backup archive must be greater than 1KB');
  Assert.AreEqual(btDatabaseFbk, Res.BackupType, 'BackupType must be btDatabaseFbk');
end;

procedure TDieVixBackupTests.TestVerifyDatabaseBackup;
var
  TargetFbk, Details: string;
  Res: TBackupResult;
  Valid: Boolean;
begin
  TargetFbk := TPath.Combine(FTestWorkDir, 'dievix_unit_test_verify.fbk');
  Res := FBackupService.BackupDatabase(TargetFbk, False, False);
  Assert.IsTrue(Res.Success, 'Prerequisite database backup must succeed');

  Valid := FBackupService.VerifyDatabaseBackup(TargetFbk, Details);
  Assert.IsTrue(Valid, 'VerifyDatabaseBackup must return True for valid .fbk file');
  Assert.IsTrue(Pos('Valid Firebird backup archive', Details) > 0, 'Verification details must confirm valid archive');
end;

procedure TDieVixBackupTests.TestPhysicalHotBackup;
var
  TargetBak: string;
  Res: TBackupResult;
begin
  TargetBak := TPath.Combine(FTestWorkDir, 'dievix_physical_test.fdb.bak');
  if FileExists(TargetBak) then
    TFile.Delete(TargetBak);

  Res := FBackupService.BackupDatabasePhysical(TargetBak);
  Assert.IsTrue(Res.Success, 'BackupDatabasePhysical must succeed: ' + Res.ErrorMessage);
  Assert.IsTrue(FileExists(TargetBak), 'Physical snapshot file must exist on disk');
  Assert.IsTrue(Res.FileSizeBytes > 1024, 'Physical snapshot must be non-trivial in size');
  Assert.AreEqual(btDatabasePhysical, Res.BackupType, 'BackupType must be btDatabasePhysical');
end;

procedure TDieVixBackupTests.TestFullSystemBackupBundleAndManifest;
var
  BundleZip: string;
  Res: TBackupResult;
  Zip: TZipFile;
  ManifestBytes: TBytes;
  ManifestStr: string;
  Val: TJSONValue;
  Obj: TJSONObject;
  RepArr: TJSONArray;
begin
  BundleZip := TPath.Combine(FTestWorkDir, 'dievix_full_system_test.zip');
  if FileExists(BundleZip) then
    TFile.Delete(BundleZip);

  Res := FBackupService.BackupFullSystem(BundleZip, 'QA_AUTOMATION');
  Assert.IsTrue(Res.Success, 'BackupFullSystem must succeed: ' + Res.ErrorMessage);
  Assert.IsTrue(FileExists(BundleZip), 'Full system bundle ZIP must exist');
  Assert.AreEqual(btFullSystemBundle, Res.BackupType);

  // Validate ZIP contents and manifest
  Zip := TZipFile.Create;
  try
    Zip.Open(BundleZip, zmRead);
    Assert.IsTrue(Zip.IndexOf('backup_manifest.json') >= 0, 'Bundle must contain backup_manifest.json');
    Assert.IsTrue(Zip.IndexOf('database/dievix.fbk') >= 0, 'Bundle must contain database/dievix.fbk');

    Zip.Read('backup_manifest.json', ManifestBytes);
    ManifestStr := TEncoding.UTF8.GetString(ManifestBytes);
    Val := TJSONObject.ParseJSONValue(ManifestStr);
    Assert.IsNotNull(Val, 'Manifest must be valid JSON');
    Obj := TJSONObject(Val);
    try
      Assert.AreEqual('DieVix Rotary Die & Keyline Manager', Obj.Values['Application'].Value);
      Assert.AreEqual('QA_AUTOMATION', Obj.Values['Operator'].Value);
      Assert.AreEqual('database/dievix.fbk', Obj.Values['DatabaseBackupFile'].Value);
      Assert.IsTrue(Obj.Values['Reports'] is TJSONArray, 'Manifest must include Reports array');
      RepArr := TJSONArray(Obj.Values['Reports']);
      Assert.IsTrue(RepArr.Count >= 3, 'Manifest must record at least 3 report templates');
    finally
      Obj.Free;
    end;
    Zip.Close;
  finally
    Zip.Free;
  end;
end;

procedure TDieVixBackupTests.TestEnumerateBackupsCatalog;
var
  CatDir: string;
  Items: TArray<TBackupItemInfo>;
  FoundFbk, FoundPhysical, FoundReportsZip: Boolean;
  I: Integer;
begin
  CatDir := TPath.Combine(FTestWorkDir, 'catalog_test_dir');
  ForceDirectories(CatDir);

  // Create representative mock backup files
  TFile.WriteAllText(TPath.Combine(CatDir, 'DieVix_DB_20261027_010000.fbk'), 'FBK_DUMMY_HEADER_BYTES');
  TFile.WriteAllText(TPath.Combine(CatDir, 'DieVix_DB_Physical_20261027_020000.fdb.bak'), 'FDB_BAK_BYTES');
  TFile.WriteAllText(TPath.Combine(CatDir, 'DieVix_Reports_20261027_030000.zip'), 'ZIP_BYTES');

  Items := FBackupService.EnumerateBackups(CatDir);
  Assert.IsTrue(Length(Items) >= 3, 'Must enumerate all 3 mock backup files');

  FoundFbk := False;
  FoundPhysical := False;
  FoundReportsZip := False;

  for I := 0 to High(Items) do
  begin
    if (Items[I].BackupType = btDatabaseFbk) then
      FoundFbk := True
    else if (Items[I].BackupType = btDatabasePhysical) then
      FoundPhysical := True
    else if (Items[I].BackupType = btReportsZip) then
      FoundReportsZip := True;
  end;

  Assert.IsTrue(FoundFbk, 'Must categorize .fbk as btDatabaseFbk');
  Assert.IsTrue(FoundPhysical, 'Must categorize .fdb.bak as btDatabasePhysical');
  Assert.IsTrue(FoundReportsZip, 'Must categorize reports zip as btReportsZip');
end;

procedure TDieVixBackupTests.RestoreRejectsMissingChecksumsAndConnectedDatabase;
var
  Zip: TZipFile;
  Bundle, FakeBackup, ManifestFile: string;
  R: TRestoreResult;
begin
  Bundle := TPath.Combine(FTestWorkDir, 'tampered.zip');
  FakeBackup := TPath.Combine(FTestWorkDir, 'fake.fbk');
  TFile.WriteAllText(FakeBackup, 'tampered');
  Zip := TZipFile.Create;
  try
    Zip.Open(Bundle, zmWrite);
    Zip.Add(FakeBackup, 'database/dievix.fbk');
    Zip.Close;
  finally
    Zip.Free;
  end;
  R := FBackupService.RestoreFullSystem(Bundle, '', TPath.Combine(FTestWorkDir, 'restore'));
  Assert.IsFalse(R.Success);
  Assert.IsTrue(R.ErrorMessage.Contains('manifest'), R.ErrorMessage);
  ManifestFile := TPath.Combine(FTestWorkDir, 'backup_manifest.json');
  TFile.WriteAllText(ManifestFile, '{"DatabaseSHA256":"wrong","Reports":[]}');
  Zip := TZipFile.Create;
  try
    Zip.Open(Bundle, zmWrite);
    Zip.Add(FakeBackup, 'database/dievix.fbk');
    Zip.Add(ManifestFile, 'backup_manifest.json');
    Zip.Close;
  finally
    Zip.Free;
  end;
  R := FBackupService.RestoreFullSystem(Bundle, '', TPath.Combine(FTestWorkDir, 'restore'));
  Assert.IsFalse(R.Success);
  Assert.IsTrue(R.ErrorMessage.Contains('checksum mismatch'), R.ErrorMessage);
  R := FBackupService.RestoreFullSystem(Bundle, '', TPath.Combine(FTestWorkDir, 'restore'), False, True);
  Assert.IsTrue(R.Success, R.ErrorMessage);
  R := FBackupService.RestoreDatabase(FakeBackup, TDieVixConnectionManager.Instance.Config.Database);
  Assert.IsFalse(R.Success);
  Assert.IsTrue(R.ErrorMessage.Contains('connected database'), R.ErrorMessage);
end;

procedure TDieVixBackupTests.ReportHashAndLegacyBundleVerification;
var
  Original, Changed, OutputDir, Name, Text, ReportName: string;
  R: TRestoreResult; B: TBackupResult; Src, Dest: TZipFile;
  Bytes: TBytes; Stream: TBytesStream; Manifest: TJSONObject;
  procedure Rewrite(const ALegacy: Boolean);
  var I: Integer; Entry: TJSONValue;
  begin
    Src := TZipFile.Create; Dest := TZipFile.Create;
    try
      Src.Open(Original,zmRead); Dest.Open(Changed,zmWrite);
      for I := 0 to Src.FileCount-1 do
      begin
        Name := Src.FileNames[I]; Src.Read(Name,Bytes);
        if ALegacy and (Name='backup_manifest.json') then
        begin
          Manifest := TJSONObject.ParseJSONValue(TEncoding.UTF8.GetString(Bytes)) as TJSONObject;
          try
            Manifest.RemovePair('DatabaseSHA256').Free;
            for Entry in Manifest.GetValue<TJSONArray>('Reports') do
              TJSONObject(Entry).RemovePair('SHA256').Free;
            Bytes := TEncoding.UTF8.GetBytes(Manifest.ToJSON);
          finally Manifest.Free; end;
        end
        else if not ALegacy and (Name=ReportName) then
        begin
          SetLength(Bytes,Length(Bytes)+1);
          Bytes[High(Bytes)] := 10;
        end;
        Stream := TBytesStream.Create(Bytes);
        try Dest.Add(Stream,Name); finally Stream.Free; end;
      end;
      Dest.Close; Src.Close;
    finally Dest.Free; Src.Free; end;
  end;
begin
  Original := TPath.Combine(FTestWorkDir,'hash-original.zip');
  Changed := TPath.Combine(FTestWorkDir,'hash-changed.zip');
  OutputDir := TPath.Combine(FTestWorkDir,'hash-restore');
  B := FBackupService.BackupFullSystem(Original,'Test'); Assert.IsTrue(B.Success,B.ErrorMessage);
  Src := TZipFile.Create;
  try
    Src.Open(Original,zmRead); Src.Read('backup_manifest.json',Bytes);
    Manifest := TJSONObject.ParseJSONValue(TEncoding.UTF8.GetString(Bytes)) as TJSONObject;
    try ReportName := 'reports/'+Manifest.GetValue<TJSONArray>('Reports').Items[0].GetValue<string>('FileName');
    finally Manifest.Free; end;
  finally Src.Free; end;
  Rewrite(False);
  R := FBackupService.RestoreFullSystem(Changed,'',OutputDir);
  Assert.IsFalse(R.Success); Assert.IsTrue(R.ErrorMessage.Contains('Report checksum mismatch'),R.ErrorMessage);
  for Text in R.LogMessages do Assert.IsFalse(Text.Contains('Verified SHA-256'));
  R := FBackupService.RestoreFullSystem(Changed,'',OutputDir,False,True);
  Assert.IsTrue(R.Success,R.ErrorMessage);
  ReportName := 'database/dievix.fbk';
  Rewrite(False);
  R := FBackupService.RestoreFullSystem(Changed,'',OutputDir,True);
  Assert.IsFalse(R.Success); Assert.IsTrue(R.ErrorMessage.Contains('Database checksum mismatch'),R.ErrorMessage);
  R := FBackupService.RestoreFullSystem(Changed,'',OutputDir,True,True);
  Assert.IsTrue(R.Success,R.ErrorMessage);
  Rewrite(True);
  R := FBackupService.RestoreFullSystem(Changed,'',OutputDir,True);
  Assert.IsFalse(R.Success); Assert.IsTrue(R.ErrorMessage.Contains('Legacy bundles require AIgnoreChecksums=True'),R.ErrorMessage);
  R := FBackupService.RestoreFullSystem(Changed,'',OutputDir,True,True);
  Assert.IsTrue(R.Success,R.ErrorMessage);
  // The untouched new bundle is the only path that may log verified hashes.
  R := FBackupService.RestoreFullSystem(Original,'',OutputDir,True);
  Assert.IsTrue(R.Success,R.ErrorMessage);
  Assert.IsTrue(string.Join(#10,R.LogMessages).Contains('Verified SHA-256'));
  // Connected database refusal happens before any report replacement.
  Name := TDirectory.GetFiles(OutputDir,'*.vrt')[0];
  Text := TFile.ReadAllText(Name);
  R := FBackupService.RestoreFullSystem(Original,TDieVixConnectionManager.Instance.Config.Database,OutputDir,True);
  Assert.IsFalse(R.Success); Assert.IsTrue(R.ErrorMessage.Contains('connected database'),R.ErrorMessage);
  Assert.AreEqual(Text,TFile.ReadAllText(Name));
  R := FBackupService.RestoreFullSystem(Original,TPath.Combine(FTestWorkDir,'must_not_create_test.fdb'),OutputDir);
  Assert.IsFalse(R.Success); Assert.IsTrue(R.ErrorMessage.Contains('overwrite is disabled'),R.ErrorMessage);
  Assert.IsFalse(TFile.Exists(TPath.Combine(FTestWorkDir,'must_not_create_test.fdb')));

end;

procedure TDieVixBackupTests.PreRestoreBackupContainsPreviousDatabase;
var
  M: TDieVixConnectionManager; Cfg: TDatabaseConfig; Q: TFDQuery;
  Target,Source,Recovery: string; Copies: TArray<string>;
  B: TBackupResult; R: TRestoreResult;
begin
  Target := TPath.Combine(FTestWorkDir,'restore_target_disposable_test.fdb');
  Recovery := TPath.Combine(FTestWorkDir,'restore_recovery_disposable_test.fdb');
  Source := TPath.Combine(FTestWorkDir,'restore_source.fbk');
  M := TDieVixConnectionManager.Create;
  try
    Cfg := TDieVixConnectionManager.Instance.Config; Cfg.Database := Target; M.Config := Cfg;
    M.CreateDatabaseIfMissing;
    M.GetConnection.ExecSQL('CREATE TABLE ZZTEST_RESTORE_SENTINEL (ID INTEGER)');
    M.GetConnection.ExecSQL('INSERT INTO ZZTEST_RESTORE_SENTINEL VALUES (42)');
    M.GetConnection.Connected := False;
    B := FBackupService.BackupDatabase(Source); Assert.IsTrue(B.Success,B.ErrorMessage);
    R := FBackupService.RestoreDatabase(Source,Target);
    Assert.IsFalse(R.Success); Assert.IsTrue(R.ErrorMessage.Contains('overwrite is disabled'),R.ErrorMessage);
    Assert.AreEqual(0,Integer(Length(TDirectory.GetFiles(FTestWorkDir,'*.pre_restore_*.fbk'))));
    R := FBackupService.RestoreDatabase(Source,Target,8192,True);
    Assert.IsTrue(R.Success,R.ErrorMessage);
    Copies := TDirectory.GetFiles(FTestWorkDir,'*.pre_restore_*.fbk'); Assert.AreEqual(1,Integer(Length(Copies)));
    Assert.IsTrue(string.Join(#10,R.LogMessages).IndexOf('Created pre-restore backup:') <
      string.Join(#10,R.LogMessages).IndexOf('initiating database restore'));
    R := FBackupService.RestoreDatabase(Copies[0],Recovery);
    Assert.IsTrue(R.Success,R.ErrorMessage);
    Cfg.Database := Recovery; M.Config := Cfg;
    Q := TFDQuery.Create(nil);
    try
      Q.Connection := M.GetConnection; Q.Open('SELECT ID FROM ZZTEST_RESTORE_SENTINEL'); Assert.AreEqual(42,Q.Fields[0].AsInteger);
    finally Q.Free; end;
  finally M.Free; end;
end;

procedure TDieVixBackupTests.RestoreFullSystemRejectsZipSlip;
var
  Bundle, OutDir, Escaped: string;
  Zip: TZipFile;
  R: TRestoreResult;
  Payload: TBytes;
begin
  Bundle := TPath.Combine(FTestWorkDir, 'zipslip_bundle.zip');
  OutDir := TPath.Combine(FTestWorkDir, 'zipslip_restore');
  Escaped := TPath.Combine(TPath.GetTempPath, 'evil.vrt');
  if FileExists(Bundle) then
    TFile.Delete(Bundle);
  if FileExists(Escaped) then
    TFile.Delete(Escaped);

  Payload := TEncoding.UTF8.GetBytes('{"Version":2,"Title":"Evil","Objects":[]}');
  Zip := TZipFile.Create;
  try
    Zip.Open(Bundle, zmWrite);
    Zip.Add(Payload, '..\evil.vrt');
    Zip.Close;
  finally
    Zip.Free;
  end;

  R := FBackupService.RestoreFullSystem(Bundle, '', OutDir, True, True);

  Assert.IsFalse(R.Success, 'RestoreFullSystem must reject archives containing Zip Slip entries');
  Assert.IsTrue(Pos('Unsafe archive entry', R.ErrorMessage) > 0,
    'Rejection must report the unsafe archive entry: ' + R.ErrorMessage);
  Assert.IsFalse(FileExists(Escaped), 'Zip Slip entry must not be extracted outside the temporary directory');
end;

initialization
  TDUnitX.RegisterTestFixture(TDieVixBackupTests);

end.
