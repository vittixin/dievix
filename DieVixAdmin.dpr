program DieVixAdmin;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.IOUtils, FireDAC.ConsoleUI.Wait, FireDAC.Comp.Client,
  DieVix.ConnectionManager in 'src\Database\DieVix.ConnectionManager.pas',
  DieVix.Domain in 'src\Domain\DieVix.Domain.pas',
  DieVix.CalculationEngine in 'src\Engine\DieVix.CalculationEngine.pas',
  DieVix.BackupService in 'src\Services\DieVix.BackupService.pas';

function ValueAfter(const AName: string): string;
var I: Integer;
begin
  Result := '';
  for I := 1 to ParamCount - 1 do
    if SameText(ParamStr(I), '--' + AName) then Exit(ParamStr(I + 1));
end;

function HasOption(const AName: string): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if SameText(ParamStr(I), '--' + AName) then Exit(True);
end;

var
  M: TDieVixConnectionManager;
  Service: TDieVixBackupService;
  Backup: TBackupResult;
  Restored: TRestoreResult;
  ConfigFile, Migrations, Error, Log, Target, VerificationDb: string;
  Count, Actions: Integer;
  Cfg: TDatabaseConfig;
  VerifyConnection: TFDConnection;
begin
  try
    ConfigFile := ValueAfter('config');
    if (ConfigFile = '') or not FileExists(ConfigFile) then
      raise Exception.Create('Specify an existing administrator INI: DieVixAdmin --config <file> --create | --migrate | --backup | --verify-backup <fbk>. Optional: --output <file>, --migrations <directory>.');
    Actions := Ord(HasOption('create')) + Ord(HasOption('migrate')) +
      Ord(HasOption('backup')) + Ord(ValueAfter('verify-backup') <> '');
    if Actions <> 1 then raise Exception.Create('Specify exactly one administrator action.');
    TDieVixConnectionManager.SetDefaultIniFileName(TPath.GetFullPath(ConfigFile));
    M := TDieVixConnectionManager.Instance;
    if HasOption('create') then
    begin
      M.Config.Validate;
      M.CreateDatabaseIfMissing;
      M.RequireAdministrator;
      Writeln('Database is available. Run --migrate before connecting clients.');
      Exit;
    end;
    if not M.TestConnection(Error) then raise Exception.Create(Error);
    M.RequireAdministrator;
    Service := TDieVixBackupService.Create;
    try
      if HasOption('migrate') then
      begin
        Migrations := ValueAfter('migrations');
        if Migrations = '' then Migrations := TPath.Combine(ExtractFilePath(ParamStr(0)), 'migrations');
        M.GetHighestAvailableMigrationVersion(Migrations);
        Backup := Service.BackupDatabase;
        if not Backup.Success then raise Exception.Create('Pre-migration backup failed: ' + Backup.ErrorMessage);
        Writeln('Pre-migration backup: ', Backup.TargetFilePath);
        if not M.ApplyMigrations(Migrations, Count, Log) then raise Exception.Create(Log);
        // Backfill checksums for newly introduced checksum columns before clients verify.
        if not M.ApplyMigrations(Migrations, Count, Log) then raise Exception.Create(Log);
        if not M.VerifySchema(Migrations, Error) then raise Exception.Create(Error);
        Writeln('Schema verified. Clients may now connect.');
      end
      else if HasOption('backup') then
      begin
        Backup := Service.BackupDatabase(ValueAfter('output'));
        if not Backup.Success then raise Exception.Create(Backup.ErrorMessage);
        Writeln('Server backup completed: ', Backup.TargetFilePath);
      end
      else
      begin
        if not M.Config.IsLocal then raise Exception.Create('Backup verification must run on the Firebird server.');
        Target := TPath.GetFullPath(ValueAfter('verify-backup'));
        VerificationDb := TPath.Combine(ExtractFilePath(Target), 'dievix_verify_test_' + TGUID.NewGuid.ToString + '.fdb');
        Restored := Service.RestoreDatabase(Target, VerificationDb);
        if not Restored.Success then raise Exception.Create(Restored.ErrorMessage);
        VerifyConnection := TFDConnection.Create(nil);
        try
          Cfg := M.Config;
          Cfg.Database := VerificationDb;
          TDieVixConnectionManager.ConfigureConnection(VerifyConnection, Cfg);
          VerifyConnection.Open;
          Writeln('Restored schema version: ', string(VerifyConnection.ExecSQLScalar('SELECT MAX(VERSION_NUM) FROM SCHEMA_VERSION')));
          Writeln('Restored die records: ', string(VerifyConnection.ExecSQLScalar('SELECT COUNT(*) FROM DIE')));
          VerifyConnection.Close;
        finally VerifyConnection.Free; end;
        TFile.Delete(VerificationDb);
        Writeln('Backup restoration verified.');
      end;
    finally Service.Free; end;
  except
    on E: Exception do
    begin
      Writeln('ERROR: ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
