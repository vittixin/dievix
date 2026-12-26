unit frmPurgeData;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  Purge Data dialog (database administrators only)

  Safeguards: administrator check, row-count preview, optional automatic backup
  that must succeed first, typed confirmation of the database file name, and a
  final default-No prompt.
==============================================================================}

interface

uses
  System.Classes, System.SysUtils, System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls,
  Vcl.ExtCtrls, Vcl.Dialogs,
  DieVix.ConnectionManager, DieVix.PurgeService, DieVix.BackupService;

type
  TfrmPurgeData = class(TForm)
  private
    FScope: TRadioGroup;
    FCounts: TListView;
    FBackup: TCheckBox;
    FConfirm: TEdit;
    FPurgeButton: TButton;
    FStatus: TLabel;
    FService: TDieVixPurgeService;
    FExpected: string;
    procedure BuildInterface;
    procedure FormShown(Sender: TObject);
    procedure ScopeClick(Sender: TObject);
    procedure ConfirmChange(Sender: TObject);
    procedure PurgeClick(Sender: TObject);
    procedure LoadPreview;
    function CurrentScope: TPurgeScope;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

constructor TfrmPurgeData.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'DieVix - Purge All Data';
  Position := poOwnerFormCenter;
  BorderStyle := bsDialog;
  ClientWidth := 640;
  ClientHeight := 560;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  OnShow := FormShown;
  FService := TDieVixPurgeService.Create; // raises unless administrator
  FExpected := ExtractFileName(TDieVixConnectionManager.Instance.Config.Database);
  if FExpected = '' then
    FExpected := 'PURGE';
  BuildInterface;
end;

destructor TfrmPurgeData.Destroy;
begin
  FService.Free;
  inherited Destroy;
end;

procedure TfrmPurgeData.BuildInterface;
var
  L: TLabel;
  B: TButton;
  Col: TListColumn;
begin
  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(16, 12, 608, 22);
  L.Caption := 'Permanently delete data from this database';
  L.Font.Style := [fsBold];
  L.Font.Size := 12;
  L.Font.Color := clMaroon;

  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(16, 40, 608, 38);
  L.AutoSize := False;
  L.WordWrap := True;
  L.Caption := 'This cannot be undone. Schema history, application settings ' +
    '(gap policy etc.) and user accounts are kept.';

  FScope := TRadioGroup.Create(Self);
  FScope.Parent := Self;
  FScope.SetBounds(16, 84, 608, 82);
  FScope.Caption := ' What to purge ';
  FScope.Items.Add('Die data only  (rotary dies, flatbed dies, audit logs, legacy staging)');
  FScope.Items.Add('Everything  (all data; custom statuses deleted, built-in statuses kept)');
  FScope.ItemIndex := 0;
  FScope.OnClick := ScopeClick;

  FCounts := TListView.Create(Self);
  FCounts.Parent := Self;
  FCounts.SetBounds(16, 176, 608, 190);
  FCounts.ViewStyle := vsReport;
  FCounts.ReadOnly := True;
  FCounts.RowSelect := True;
  Col := FCounts.Columns.Add;
  Col.Caption := 'Table';
  Col.Width := 380;
  Col := FCounts.Columns.Add;
  Col.Caption := 'Rows to delete';
  Col.Width := 190;
  Col.Alignment := taRightJustify;

  FBackup := TCheckBox.Create(Self);
  FBackup.Parent := Self;
  FBackup.SetBounds(16, 376, 608, 22);
  FBackup.Caption := 'Create a database backup first (recommended; purge is cancelled if it fails)';
  FBackup.Checked := True;

  L := TLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(16, 412, 608, 22);
  L.Caption := 'To confirm, type the database file name:  ' + FExpected;

  FConfirm := TEdit.Create(Self);
  FConfirm.Parent := Self;
  FConfirm.SetBounds(16, 438, 608, 28);
  FConfirm.OnChange := ConfirmChange;

  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.SetBounds(16, 478, 608, 22);

  FPurgeButton := TButton.Create(Self);
  FPurgeButton.Parent := Self;
  FPurgeButton.SetBounds(384, 512, 140, 34);
  FPurgeButton.Caption := 'Purge Data';
  FPurgeButton.Enabled := False;
  FPurgeButton.OnClick := PurgeClick;

  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(534, 512, 90, 34);
  B.Caption := 'Cancel';
  B.Cancel := True;
  B.Default := True;
  B.ModalResult := mrCancel;
end;

function TfrmPurgeData.CurrentScope: TPurgeScope;
begin
  Result := TPurgeScope(FScope.ItemIndex);
end;

procedure TfrmPurgeData.FormShown(Sender: TObject);
begin
  LoadPreview;
end;

procedure TfrmPurgeData.ScopeClick(Sender: TObject);
begin
  LoadPreview;
end;

procedure TfrmPurgeData.ConfirmChange(Sender: TObject);
begin
  FPurgeButton.Enabled := SameText(Trim(FConfirm.Text), FExpected);
end;

procedure TfrmPurgeData.LoadPreview;
var
  Rows: TArray<TPurgeTableCount>;
  Row: TPurgeTableCount;
  Item: TListItem;
begin
  FCounts.Items.Clear;
  FStatus.Font.Color := clWindowText;
  try
    Rows := FService.PreviewCounts(CurrentScope);
    for Row in Rows do
    begin
      Item := FCounts.Items.Add;
      Item.Caption := Row.TableName;
      Item.SubItems.Add(FormatFloat('#,##0', Row.RowCount));
    end;
  except
    on E: Exception do
    begin
      FStatus.Font.Color := clMaroon;
      FStatus.Caption := 'Could not read row counts: ' + E.Message;
    end;
  end;
end;

procedure TfrmPurgeData.PurgeClick(Sender: TObject);
var
  Backup: TDieVixBackupService;
  BackupResult: TBackupResult;
  Rows: TArray<TPurgeTableCount>;
  Row: TPurgeTableCount;
  Summary, BackupNote: string;
  Total: Integer;
begin
  if MessageDlg('Permanently delete the data listed above from "' + FExpected +
    '"?' + sLineBreak + sLineBreak + 'This cannot be undone.',
    mtWarning, [mbYes, mbNo], 0, mbNo) <> mrYes then
    Exit;

  Screen.Cursor := crHourGlass;
  try
    try
      BackupNote := 'No backup was taken.';
      if FBackup.Checked then
      begin
        FStatus.Caption := 'Creating backup...';
        FStatus.Repaint;
        Backup := TDieVixBackupService.Create;
        try
          BackupResult := Backup.BackupDatabase;
        finally
          Backup.Free;
        end;
        if not BackupResult.Success then
          raise Exception.Create('Backup failed, nothing was deleted: ' +
            BackupResult.ErrorMessage);
        BackupNote := 'Backup saved to: ' + BackupResult.TargetFilePath;
      end;

      FStatus.Caption := 'Purging data...';
      FStatus.Repaint;
      Rows := FService.Purge(CurrentScope);
    except
      on E: Exception do
      begin
        FStatus.Font.Color := clMaroon;
        FStatus.Caption := 'Purge not completed.';
        Screen.Cursor := crDefault;
        MessageDlg(E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;
  finally
    Screen.Cursor := crDefault;
  end;

  Summary := '';
  Total := 0;
  for Row in Rows do
  begin
    Inc(Total, Row.RowCount);
    Summary := Summary + Row.TableName + ': ' + IntToStr(Row.RowCount) + sLineBreak;
  end;
  MessageDlg('Purge complete. ' + IntToStr(Total) + ' rows deleted.' +
    sLineBreak + sLineBreak + Summary + sLineBreak + BackupNote,
    mtInformation, [mbOK], 0);
  ModalResult := mrOk;
end;

end.
