unit DieVixConfigurationTests;

interface

uses
  System.SysUtils, System.IOUtils, System.IniFiles,
  DUnitX.TestFramework, DieVix.ConnectionManager, DieVix.Domain;

type
  [TestFixture]
  TDieVixConfigurationTests = class
  private
    FRoot: string;
  public
    [Setup] procedure Setup;
    [TearDown] procedure Cleanup;
    [Test] procedure ProtectionFailureLeavesConfigurationUntouched;
    [Test] procedure ConfigurationSaveProtectsPasswordAndPreservesOtherSections;
    [Test] procedure ConfigurationWriteFailureIsReported;
    [Test] procedure MissingAndEmptyMigrationDirectoriesAreRejected;
    [Test] procedure MigrationDiscoveryValidatesFilesAndSortsNumerically;
  end;

implementation

type
  TFailingProtectionManager = class(TDieVixConnectionManager)
  protected
    function ProtectPassword(const APassword: string; const AMachineScope: Boolean): string; override;
  public
    FailProtection: Boolean;
  end;

function TFailingProtectionManager.ProtectPassword(const APassword: string;
  const AMachineScope: Boolean): string;
begin
  if FailProtection then
    raise EOSError.Create('Simulated Windows password protection failure');
  Result := inherited ProtectPassword(APassword, AMachineScope);
end;

procedure TDieVixConfigurationTests.Setup;
begin
  FRoot := TPath.Combine(TPath.GetTempPath, 'DieVix_configuration_test_' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FRoot);
end;

procedure TDieVixConfigurationTests.Cleanup;
begin
  TDirectory.Delete(FRoot, True);
end;

procedure TDieVixConfigurationTests.ProtectionFailureLeavesConfigurationUntouched;
var
  M: TFailingProtectionManager;
  Cfg: TDatabaseConfig;
  Target, Original, OldIni: string;
begin
  Target := TPath.Combine(FRoot, 'existing.ini');
  Original := '[Database]' + sLineBreak + 'Password=keep-existing-value' + sLineBreak;
  TFile.WriteAllText(Target, Original);
  M := TFailingProtectionManager.Create;
  try
    OldIni := M.IniPath;
    Cfg := M.Config;
    Cfg.Password := 'new-secret-must-not-be-written';
    M.Config := Cfg;
    M.FailProtection := True;
    Assert.WillRaise(procedure begin M.SaveToIni(Target); end, EOSError);
    Assert.AreEqual(Original, TFile.ReadAllText(Target));
    Assert.AreEqual(OldIni, M.IniPath);
    Target := TPath.Combine(FRoot, 'new.ini');
    Assert.WillRaise(procedure begin M.SaveToIni(Target); end, EOSError);
    Assert.IsFalse(FileExists(Target));
  finally
    M.Free;
  end;
end;

procedure TDieVixConfigurationTests.ConfigurationSaveProtectsPasswordAndPreservesOtherSections;
var
  M: TDieVixConnectionManager;
  Cfg: TDatabaseConfig;
  Target, Stored: string;
  Ini: TIniFile;
begin
  Target := TPath.Combine(FRoot, 'saved.ini');
  TFile.WriteAllText(Target, '[Other]' + sLineBreak + 'Keep=yes' + sLineBreak);
  M := TDieVixConnectionManager.Create;
  try
    Cfg := M.Config;
    Cfg.Password := 'temporary configuration test password';
    M.Config := Cfg;
    M.SaveToIni(Target);
    Ini := TIniFile.Create(Target);
    try
      Stored := Ini.ReadString('Database', 'Password', '');
      Assert.IsTrue(Stored.StartsWith('DPAPI:'));
      Assert.AreEqual(Cfg.Password, UnprotectSecret(Stored));
      Assert.AreEqual('yes', Ini.ReadString('Other', 'Keep', ''));
      Assert.AreEqual(Target, M.IniPath);
    finally
      Ini.Free;
    end;
  finally
    M.Free;
  end;
  Assert.AreEqual('', ProtectSecret(''));
end;

procedure TDieVixConfigurationTests.ConfigurationWriteFailureIsReported;
var
  M: TDieVixConnectionManager;
  OldIni, Blocker: string;
begin
  Blocker := TPath.Combine(FRoot, 'a-file');
  TFile.WriteAllText(Blocker, 'blocks directory creation');
  M := TDieVixConnectionManager.Create;
  try
    OldIni := M.IniPath;
    Assert.WillRaiseAny(procedure begin M.SaveToIni(TPath.Combine(Blocker, 'config.ini')); end);
    Assert.AreEqual(OldIni, M.IniPath);
  finally
    M.Free;
  end;
end;

procedure TDieVixConfigurationTests.MissingAndEmptyMigrationDirectoriesAreRejected;
var
  M: TDieVixConnectionManager;
begin
  M := TDieVixConnectionManager.Create;
  try
    Assert.WillRaise(procedure begin
      M.GetHighestAvailableMigrationVersion(TPath.Combine(FRoot, 'missing'));
    end, EDieVixValidationException);
    Assert.WillRaise(procedure begin
      M.GetHighestAvailableMigrationVersion(FRoot);
    end, EDieVixValidationException);
  finally
    M.Free;
  end;
end;

procedure TDieVixConfigurationTests.MigrationDiscoveryValidatesFilesAndSortsNumerically;
var
  M: TDieVixConnectionManager;
begin
  TFile.WriteAllText(TPath.Combine(FRoot, 'V2__second.sql'), '-- second');
  TFile.WriteAllText(TPath.Combine(FRoot, 'V10__tenth.sql'), '-- tenth');
  M := TDieVixConnectionManager.Create;
  try
    Assert.AreEqual(10, M.GetHighestAvailableMigrationVersion(FRoot));
    TFile.WriteAllText(TPath.Combine(FRoot, 'invalid.sql'), '-- invalid name');
    Assert.WillRaise(procedure begin
      M.GetHighestAvailableMigrationVersion(FRoot);
    end, EDieVixValidationException);
  finally
    M.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDieVixConfigurationTests);
end.
