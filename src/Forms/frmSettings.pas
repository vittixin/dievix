unit frmSettings;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  Application Settings Form
==============================================================================}

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  DieVix.CalculationEngine,
  DieVix.MasterDataService,
  frmBackup;

type
  TfrmSettings = class(TForm)
    pnlTop: TPanel;
    lblTitle: TLabel;
    pnlBody: TPanel;
    grpGapPolicy: TGroupBox;
    lblMinGap: TLabel;
    edtMinGapMm: TEdit;
    lblMinGapHelp: TLabel;
    lblHardBlock: TLabel;
    edtHardBlockMm: TEdit;
    lblHardBlockHelp: TLabel;
    grpToolingDefaults: TGroupBox;
    lblAcrossGap: TLabel;
    edtAcrossGapMm: TEdit;
    lblCornerRadius: TLabel;
    edtCornerRadiusMm: TEdit;
    lblMargin: TLabel;
    edtMarginMm: TEdit;
    grpPitch: TGroupBox;
    lblPitch: TLabel;
    edtPitchUm: TEdit;
    lblPitchHelp: TLabel;
    grpBackup: TGroupBox;
    lblBackupHelp: TLabel;
    btnOpenBackupManager: TButton;
    pnlButtons: TPanel;
    btnSave: TButton;
    btnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure btnOpenBackupManagerClick(Sender: TObject);
  private
    FService: TMasterDataService;
    procedure LoadSettings;
    procedure DismissGapNotice(Sender: TObject);
  public
    property Service: TMasterDataService read FService write FService;
  end;

var
  FormSettings: TfrmSettings;

implementation

{$R *.dfm}

procedure TfrmSettings.FormCreate(Sender: TObject);
begin
  if not Assigned(FService) then
    FService := TMasterDataService.Create;
  LoadSettings;
end;

procedure TfrmSettings.DismissGapNotice(Sender: TObject);
begin
  FService.DismissDisabledGapNotice;
  ClientHeight := ClientHeight - TControl(Sender).Parent.Height;
  TControl(Sender).Parent.Free;
end;

procedure TfrmSettings.LoadSettings;
var
  MinGapUm, HardBlockUm: Int64;
  AcrossGap, Radius, Margin: Double;
  Pitch: Integer;
  Notice: TPanel;
  NoticeText: TLabel;
  Dismiss: TButton;
begin
  MinGapUm := FService.GetMinAroundGapUm;
  HardBlockUm := FService.GetHardBlockGapUm;
  AcrossGap := FService.GetDefaultAcrossGapMm;
  Radius := FService.GetDefaultCornerRadiusMm;
  Margin := FService.SettingRepo.GetFloat('DEFAULT_EDGE_MARGIN_MM', 5.0);
  Pitch := FService.SettingRepo.GetInt('STANDARD_PITCH_UM', STANDARD_PITCH_UM);

  edtMinGapMm.Text := FormatFloat('0.000', MinGapUm / 1000.0);
  edtHardBlockMm.Text := FormatFloat('0.000', HardBlockUm / 1000.0);
  edtAcrossGapMm.Text := FormatFloat('0.000', AcrossGap);
  edtCornerRadiusMm.Text := FormatFloat('0.000', Radius);
  edtMarginMm.Text := FormatFloat('0.000', Margin);
  edtPitchUm.Text := IntToStr(Pitch);
  if FService.ShouldShowDisabledGapNotice then
  begin
    Notice := TPanel.Create(Self);
    Notice.Name := 'GapPolicyNotice';
    Notice.Parent := Self;
    Notice.Align := alTop;
    Notice.Height := 72;
    ClientHeight := ClientHeight + Notice.Height;
    NoticeText := TLabel.Create(Notice);
    NoticeText.Parent := Notice;
    NoticeText.SetBounds(8, 6, ClientWidth - 120, 60);
    NoticeText.WordWrap := True;
    NoticeText.Caption := Format('Hard-block protection is disabled in this installation. You can set the hard-block gap to %s mm in Settings. Your current value has been preserved.',
      [FormatFloat('0.000', UmToMm(DEFAULT_HARD_BLOCK_GAP_UM))]);
    Dismiss := TButton.Create(Notice);
    Dismiss.Parent := Notice;
    Dismiss.Caption := 'Dismiss';
    Dismiss.SetBounds(ClientWidth - 104, 20, 88, 28);
    Dismiss.OnClick := DismissGapNotice;
  end;

end;

procedure TfrmSettings.btnSaveClick(Sender: TObject);
var
  MinGapUm, HardBlockUm: Int64;
  AcrossGap, Radius, Margin: Double;
  Pitch: Integer;
begin
  MinGapUm := MmToUm(StrToFloatDef(Trim(edtMinGapMm.Text), DEFAULT_MIN_GAP_MM));
  HardBlockUm := MmToUm(StrToFloatDef(Trim(edtHardBlockMm.Text), 0.0));
  AcrossGap := StrToFloatDef(Trim(edtAcrossGapMm.Text), DEFAULT_MIN_GAP_MM);
  Radius := StrToFloatDef(Trim(edtCornerRadiusMm.Text), 2.0);
  Margin := StrToFloatDef(Trim(edtMarginMm.Text), 5.0);
  Pitch := StrToIntDef(Trim(edtPitchUm.Text), STANDARD_PITCH_UM);

  try
    FService.SaveSettings(MinGapUm, HardBlockUm, AcrossGap, Radius);
    FService.SettingRepo.SetValue('DEFAULT_EDGE_MARGIN_MM', FormatFloat('0.000', Margin), 'Default web edge margin (mm)');
    FService.SettingRepo.SetValue('STANDARD_PITCH_UM', IntToStr(Pitch), 'Standard 1/8" circular pitch in um');

    ShowMessage('Application settings updated successfully.');
    Close;
  except
    on E: Exception do
      ShowMessage('Error saving settings: ' + E.Message);
  end;
end;

procedure TfrmSettings.btnCancelClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmSettings.btnOpenBackupManagerClick(Sender: TObject);
var
  Dlg: TfrmBackup;
begin
  Dlg := TfrmBackup.Create(Self);
  try
    Dlg.ShowModal;
  finally
    Dlg.Free;
  end;
end;

end.
