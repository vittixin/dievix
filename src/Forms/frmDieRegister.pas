unit frmDieRegister;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  Die Master Register Form
  Comprehensive searchable & filterable rotary tooling register with
  gap validation indicators and physical inventory tracking.
==============================================================================}

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.Win.ComObj,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.Grids,
  Vcl.ExtCtrls, System.Generics.Collections, System.UITypes,
  DieVix.Domain, DieVix.CalculationEngine, DieVix.DieService, DieVix.ReportService,
  DieVix.ConnectionManager, frmDieEditor, DieVix.VittixGridAdapter;

type
  TfrmDieRegister = class(TForm)
    pnlTop: TPanel;
    lblTitle: TLabel;
    lblSearch: TLabel;
    lblCustomerFilter: TLabel;
    lblTeethFilter: TLabel;
    lblStatusFilter: TLabel;
    lblMediaFilter: TLabel;
    edtSearch: TEdit;
    cmbCustomerFilter: TComboBox;
    cmbTeethFilter: TComboBox;
    cmbStatusFilter: TComboBox;
    cmbMediaFilter: TComboBox;
    chkOnlySub3mm: TCheckBox;
    chkIncludeArchived: TCheckBox;
    btnClearFilters: TButton;
    pnlSmartFinder: TPanel;
    lblSmartTitle: TLabel;
    lblTargetAround: TLabel;
    lblTargetAcross: TLabel;
    lblTolerance: TLabel;
    lblMachine: TLabel;
    lblShape: TLabel;
    lblCutType: TLabel;
    lblRadius: TLabel;
    edtTargetAround: TEdit;
    edtTargetAcross: TEdit;
    edtTolerance: TEdit;
    chkIncludeSlitting: TCheckBox;
    cmbMachineFilter: TComboBox;
    cmbShapeFilter: TComboBox;
    cmbCutTypeFilter: TComboBox;
    edtRadiusFilter: TEdit;
    btnSmartSearch: TButton;
    btnClearSmartSearch: TButton;
    pnlActions: TPanel;
    btnNew: TButton;
    btnEdit: TButton;
    btnView: TButton;
    btnChangeStatus: TButton;
    btnRelocate: TButton;
    btnArchive: TButton;
    btnRestore: TButton;
    btnPermanentDelete: TButton;
    btnRefresh: TButton;
    btnClose: TButton;
    btnPrintCard: TButton;
    btnPrintCatalog: TButton;
    btnExportXlsx: TButton;
    btnImportCsv: TButton;
    btnCsvTemplate: TButton;
    btnFleetMatrix: TButton;
    gridDies: TStringGrid;
    pnlStatus: TPanel;
    lblCount: TLabel;
    lblSub3mmNotice: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure SearchKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btnClearFiltersClick(Sender: TObject);
    procedure btnSmartSearchClick(Sender: TObject);
    procedure btnClearSmartSearchClick(Sender: TObject);
    procedure btnNewClick(Sender: TObject);
    procedure btnEditClick(Sender: TObject);
    procedure btnViewClick(Sender: TObject);
    procedure btnChangeStatusClick(Sender: TObject);
    procedure btnRelocateClick(Sender: TObject);
    procedure btnArchiveClick(Sender: TObject);
    procedure btnRestoreClick(Sender: TObject);
    procedure btnPermanentDeleteClick(Sender: TObject);
    procedure btnRefreshClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
    procedure btnPrintCardClick(Sender: TObject);
    procedure btnPrintCatalogClick(Sender: TObject);
    procedure btnExportXlsxClick(Sender: TObject);
    procedure btnImportCsvClick(Sender: TObject);
    procedure btnCsvTemplateClick(Sender: TObject);
    procedure btnFleetMatrixClick(Sender: TObject);
    procedure gridDiesDblClick(Sender: TObject);
  private
    FDieService: TDieService;
    FDieList: TList<TDie>;
    FSmartList: TList<TSmartDieSearchResult>;
    FCustomerIDs: TList<Integer>;
    FMediaIDs: TList<Integer>;
    FMachineIDs: TList<Integer>;
    FEnhancedGrid: TVittixGridAdapter;
    FIsSmartSearch: Boolean;
    function GetCurrentFilter: TDieSearchFilter;
    procedure InitGrid;
    procedure InitGridForSmartSearch;
    procedure LoadFilterLookups;
    procedure LoadData;
    procedure PerformSmartSearch;
    procedure DisplaySmartResults;
    function GetSelectedDieID: Integer;
    function GetSelectedDie: TDie;
  public
    property DieService: TDieService read FDieService write FDieService;
  end;

var
  FormDieRegister: TfrmDieRegister;

implementation

{$R *.dfm}

{ TfrmDieRegister }

procedure TfrmDieRegister.FormCreate(Sender: TObject);
begin
  FDieList := TList<TDie>.Create;
  FSmartList := TList<TSmartDieSearchResult>.Create;
  FCustomerIDs := TList<Integer>.Create;
  FMediaIDs := TList<Integer>.Create;
  FMachineIDs := TList<Integer>.Create;
  FIsSmartSearch := False;

  if not Assigned(FDieService) then
    FDieService := TDieService.Create;

  if TDieVixConnectionManager.Instance.IsReadOnlyClient then
  begin
    btnNew.Enabled := False;
    btnEdit.Enabled := False;
    btnChangeStatus.Enabled := False;
    btnRelocate.Enabled := False;
    btnArchive.Enabled := False;
    btnRestore.Enabled := False;
    btnPermanentDelete.Enabled := False;
    btnImportCsv.Enabled := False;
  end;

  InitGrid;
  FEnhancedGrid := TVittixGridAdapter.CreateForGrid(gridDies);
  LoadFilterLookups;
  LoadData;
end;

procedure TfrmDieRegister.FormDestroy(Sender: TObject);
begin
  FDieList.Free;
  FSmartList.Free;
  FCustomerIDs.Free;
  FMediaIDs.Free;
  FMachineIDs.Free;
end;

procedure TfrmDieRegister.InitGrid;
begin
  gridDies.ColCount := 12;
  gridDies.RowCount := 2;
  gridDies.FixedRows := 1;
  gridDies.FixedCols := 0;

  gridDies.Cells[0, 0] := 'Die Serial';
  gridDies.Cells[1, 0] := 'Customer';
  gridDies.Cells[2, 0] := 'Description';
  gridDies.Cells[3, 0] := 'Teeth';
  gridDies.Cells[4, 0] := 'Around (mm)';
  gridDies.Cells[5, 0] := 'Across (mm)';
  gridDies.Cells[6, 0] := 'Ups (Ar x Ac)';
  gridDies.Cells[7, 0] := 'Around Gap (mm)';
  gridDies.Cells[8, 0] := 'Media Substrate';
  gridDies.Cells[9, 0] := 'Status';
  gridDies.Cells[10, 0] := 'Storage Location';
  gridDies.Cells[11, 0] := 'Last Modified';

  gridDies.ColWidths[0] := 110;
  gridDies.ColWidths[1] := 140;
  gridDies.ColWidths[2] := 180;
  gridDies.ColWidths[3] := 55;
  gridDies.ColWidths[4] := 80;
  gridDies.ColWidths[5] := 80;
  gridDies.ColWidths[6] := 80;
  gridDies.ColWidths[7] := 105;
  gridDies.ColWidths[8] := 140;
  gridDies.ColWidths[9] := 90;
  gridDies.ColWidths[10] := 130;
  gridDies.ColWidths[11] := 115;
end;

procedure TfrmDieRegister.InitGridForSmartSearch;
begin
  gridDies.ColCount := 12;
  gridDies.RowCount := 2;
  gridDies.FixedRows := 1;
  gridDies.FixedCols := 0;

  gridDies.Cells[0, 0] := 'Match Classification';
  gridDies.Cells[1, 0] := 'Die Serial';
  gridDies.Cells[2, 0] := 'Label Size (mm)';
  gridDies.Cells[3, 0] := #916' Around (mm)';
  gridDies.Cells[4, 0] := #916' Across (mm)';
  gridDies.Cells[5, 0] := 'Ups (Ar x Ac)';
  gridDies.Cells[6, 0] := 'Teeth';
  gridDies.Cells[7, 0] := 'Shape / Radius';
  gridDies.Cells[8, 0] := 'Status';
  gridDies.Cells[9, 0] := 'Reusability Assessment & Engineering Note';
  gridDies.Cells[10, 0] := 'Location';
  gridDies.Cells[11, 0] := 'Customer';

  gridDies.ColWidths[0] := 160;
  gridDies.ColWidths[1] := 100;
  gridDies.ColWidths[2] := 115;
  gridDies.ColWidths[3] := 85;
  gridDies.ColWidths[4] := 85;
  gridDies.ColWidths[5] := 80;
  gridDies.ColWidths[6] := 55;
  gridDies.ColWidths[7] := 110;
  gridDies.ColWidths[8] := 85;
  gridDies.ColWidths[9] := 320;
  gridDies.ColWidths[10] := 100;
  gridDies.ColWidths[11] := 120;
end;

procedure TfrmDieRegister.LoadFilterLookups;
var
  Custs: TList<TCustomer>;
  MediaList: TList<TMedia>;
  Cyls: TList<TCylinder>;
  Statuses: TList<TDieStatus>;
  Machs: TList<TMachine>;
  I: Integer;
begin
  // Customers
  cmbCustomerFilter.Clear;
  FCustomerIDs.Clear;
  cmbCustomerFilter.Items.Add('All Customers');
  FCustomerIDs.Add(0);

  Custs := FDieService.GetActiveCustomers;
  try
    for I := 0 to Custs.Count - 1 do
    begin
      cmbCustomerFilter.Items.Add(Custs[I].Name);
      FCustomerIDs.Add(Custs[I].ID);
    end;
  finally
    Custs.Free;
  end;
  cmbCustomerFilter.ItemIndex := 0;

  // Media
  cmbMediaFilter.Clear;
  FMediaIDs.Clear;
  cmbMediaFilter.Items.Add('All Media');
  FMediaIDs.Add(0);

  MediaList := FDieService.GetActiveMedia;
  try
    for I := 0 to MediaList.Count - 1 do
    begin
      cmbMediaFilter.Items.Add(MediaList[I].Name);
      FMediaIDs.Add(MediaList[I].ID);
    end;
  finally
    MediaList.Free;
  end;
  cmbMediaFilter.ItemIndex := 0;

  // Teeth
  cmbTeethFilter.Clear;
  cmbTeethFilter.Items.Add('All Teeth');
  Cyls := FDieService.GetActiveCylinders;
  try
    for I := 0 to Cyls.Count - 1 do
      cmbTeethFilter.Items.Add(IntToStr(Cyls[I].Teeth));
  finally
    Cyls.Free;
  end;
  cmbTeethFilter.ItemIndex := 0;

  // Statuses
  cmbStatusFilter.Clear;
  cmbStatusFilter.Items.Add('All Statuses');
  Statuses := FDieService.GetAllStatuses;
  try
    for I := 0 to Statuses.Count - 1 do
      cmbStatusFilter.Items.Add(Statuses[I].Code);
  finally
    Statuses.Free;
  end;
  cmbStatusFilter.ItemIndex := 0;

  // Machines
  cmbMachineFilter.Clear;
  FMachineIDs.Clear;
  cmbMachineFilter.Items.Add('All Machines');
  FMachineIDs.Add(0);

  Machs := FDieService.GetActiveMachines;
  try
    for I := 0 to Machs.Count - 1 do
    begin
      cmbMachineFilter.Items.Add(Machs[I].Name);
      FMachineIDs.Add(Machs[I].ID);
    end;
  finally
    Machs.Free;
  end;
  cmbMachineFilter.ItemIndex := 0;

  // Shapes
  cmbShapeFilter.Clear;
  cmbShapeFilter.Items.Add('All Shapes');
  cmbShapeFilter.Items.Add('RECTANGLE');
  cmbShapeFilter.Items.Add('OVAL');
  cmbShapeFilter.Items.Add('CIRCLE');
  cmbShapeFilter.Items.Add('SPECIAL');
  cmbShapeFilter.ItemIndex := 0;

  // Cut Types
  cmbCutTypeFilter.Clear;
  cmbCutTypeFilter.Items.Add('All Cut Types');
  cmbCutTypeFilter.Items.Add('METAL_TO_METAL');
  cmbCutTypeFilter.Items.Add('METAL_TO_BACKING');
  cmbCutTypeFilter.ItemIndex := 0;
end;

function TfrmDieRegister.GetCurrentFilter: TDieSearchFilter;
begin
  Result := TDieSearchFilter.Default;
  Result.SearchText := Trim(edtSearch.Text);

  if cmbCustomerFilter.ItemIndex > 0 then
    Result.CustomerID := FCustomerIDs[cmbCustomerFilter.ItemIndex];

  if (cmbTeethFilter.ItemIndex > 0) and (cmbTeethFilter.Text <> 'All Teeth') then
    Result.Teeth := StrToIntDef(cmbTeethFilter.Text, 0);

  if cmbMediaFilter.ItemIndex > 0 then
    Result.MediaID := FMediaIDs[cmbMediaFilter.ItemIndex];

  if (cmbStatusFilter.ItemIndex > 0) and (cmbStatusFilter.Text <> 'All Statuses') then
    Result.StatusCode := cmbStatusFilter.Text;

  Result.OnlySub3mm := chkOnlySub3mm.Checked;
  Result.IncludeArchived := chkIncludeArchived.Checked;
end;

procedure TfrmDieRegister.LoadData;
var
  Filter: TDieSearchFilter;
  I: Integer;
  ExactRow: Integer;
  Die: TDie;
  GapStr, LocStr: string;
begin
  Filter := GetCurrentFilter;
  FDieList.Free;
  FDieList := FDieService.SearchDies(Filter);

  gridDies.RowCount := 2;
  gridDies.Rows[1].Clear;

  if FDieList.Count > 0 then
  begin
    gridDies.RowCount := FDieList.Count + 1;
    ExactRow := -1;
    for I := 0 to FDieList.Count - 1 do
    begin
      Die := FDieList[I];
      if SameText(Trim(Filter.SearchText), Trim(Die.SerialNo)) then
        ExactRow := I + 1;
      gridDies.Cells[0, I + 1] := Die.SerialNo;
      gridDies.Cells[1, I + 1] := Die.CustomerName;
      gridDies.Cells[2, I + 1] := Die.Description;
      gridDies.Cells[3, I + 1] := IntToStr(Die.Teeth);
      gridDies.Cells[4, I + 1] := FormatFloat('0.000', Die.AroundSizeMm);
      gridDies.Cells[5, I + 1] := FormatFloat('0.000', Die.AcrossSizeMm);
      gridDies.Cells[6, I + 1] := Format('%d x %d', [Die.AroundUps, Die.AcrossUps]);

      // Format gap with sub-minimum indicator
      if Die.AroundGapMm < UmToMm(FDieService.GetMinAroundGapUm) then
        GapStr := FormatFloat('0.000', Die.AroundGapMm) + ' *'
      else
        GapStr := FormatFloat('0.000', Die.AroundGapMm);
      gridDies.Cells[7, I + 1] := GapStr;

      gridDies.Cells[8, I + 1] := Die.MediaName;
      gridDies.Cells[9, I + 1] := Die.StatusCode;

      if (Die.StorageRack <> '') or (Die.StorageShelf <> '') or (Die.StorageBin <> '') then
        LocStr := Format('%s/%s/%s', [Die.StorageRack, Die.StorageShelf, Die.StorageBin])
      else
        LocStr := Die.StorageLocation;
      gridDies.Cells[10, I + 1] := LocStr;

      gridDies.Cells[11, I + 1] := FormatDateTime('yyyy-mm-dd hh:nn', Die.UpdatedAt);
    end;
    { Barcode and QR labels encode the tooling serial. Selecting an exact match
      makes keyboard-wedge scanners usable without mouse interaction. }
    if ExactRow >= 1 then
      gridDies.Row := ExactRow;
  end;

  lblCount.Caption := Format('Showing %d tooling records', [FDieList.Count]);
  lblSub3mmNotice.Caption := Format('* Dies with around gap < %0.3f mm require production management override.', [UmToMm(FDieService.GetMinAroundGapUm)]);
  FEnhancedGrid.SyncFromLegacy;
end;

procedure TfrmDieRegister.SearchKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Die: TDie;
begin
  if (Key = VK_RETURN) and (not FIsSmartSearch) then
  begin
    Die := GetSelectedDie;
    if (Die.ID > 0) and SameText(Trim(edtSearch.Text), Trim(Die.SerialNo)) then
    begin
      Key := 0;
      btnViewClick(Sender);
    end;
  end;
end;

procedure TfrmDieRegister.PerformSmartSearch;
var
  Filter: TSmartDieSizeFilter;
  AroundVal, AcrossVal, TolVal: Double;
  TotalCount: Integer;
  FS: TFormatSettings;
begin
  FS := TFormatSettings.Create('en-US');

  if not TryStrToFloat(Trim(edtTargetAround.Text), AroundVal, FS) or (AroundVal <= 0.0) then
  begin
    ShowMessage('Please enter a valid positive Target Around dimension in mm.');
    if Showing and edtTargetAround.CanFocus then
      edtTargetAround.SetFocus;
    Exit;
  end;

  if not TryStrToFloat(Trim(edtTargetAcross.Text), AcrossVal, FS) or (AcrossVal <= 0.0) then
  begin
    ShowMessage('Please enter a valid positive Target Across dimension in mm.');
    if Showing and edtTargetAcross.CanFocus then
      edtTargetAcross.SetFocus;
    Exit;
  end;

  if not TryStrToFloat(Trim(edtTolerance.Text), TolVal, FS) or (TolVal < 0.0) then
    TolVal := 2.0;

  Filter := TSmartDieSizeFilter.CreateDefault(AroundVal, AcrossVal, TolVal);
  Filter.IncludeSlitting := chkIncludeSlitting.Checked;
  Filter.IncludeArchived := chkIncludeArchived.Checked;

  // Optional Teeth filter
  if (cmbTeethFilter.ItemIndex > 0) and (cmbTeethFilter.Text <> 'All Teeth') then
    Filter.Teeth := StrToIntDef(cmbTeethFilter.Text, 0);

  // Optional Status filter
  if (cmbStatusFilter.ItemIndex > 0) and (cmbStatusFilter.Text <> 'All Statuses') then
    Filter.StatusCode := cmbStatusFilter.Text;

  // Machine filter
  if (cmbMachineFilter.ItemIndex > 0) and (cmbMachineFilter.ItemIndex < FMachineIDs.Count) then
    Filter.MachineID := FMachineIDs[cmbMachineFilter.ItemIndex];

  // Shape filter
  if (cmbShapeFilter.ItemIndex > 0) and (cmbShapeFilter.Text <> 'All Shapes') then
    Filter.Shape := cmbShapeFilter.Text;

  // Cut Type filter
  if (cmbCutTypeFilter.ItemIndex > 0) and (cmbCutTypeFilter.Text <> 'All Cut Types') then
    Filter.CutType := cmbCutTypeFilter.Text;

  // Corner Radius
  if Trim(edtRadiusFilter.Text) <> '' then
  begin
    Filter.CornerRadiusMm := StrToFloatDef(Trim(edtRadiusFilter.Text), 0.0);
    Filter.CornerRadiusTolMm := 0.5;
  end;

  FSmartList.Free;
  FSmartList := FDieService.SmartSearchDies(Filter, TotalCount);
  FIsSmartSearch := True;

  DisplaySmartResults;
end;

procedure TfrmDieRegister.DisplaySmartResults;
var
  I: Integer;
  Item: TSmartDieSearchResult;
  LocStr, ShapeCutStr, DiffArStr, DiffAcStr: string;
  ExactCnt, Near1Cnt, Near2Cnt, SlitCnt: Integer;
begin
  InitGridForSmartSearch;
  gridDies.RowCount := 2;
  gridDies.Rows[1].Clear;

  ExactCnt := 0;
  Near1Cnt := 0;
  Near2Cnt := 0;
  SlitCnt := 0;

  if FSmartList.Count > 0 then
  begin
    gridDies.RowCount := FSmartList.Count + 1;
    for I := 0 to FSmartList.Count - 1 do
    begin
      Item := FSmartList[I];

      case Item.MatchClass of
        sdmExactMatch: Inc(ExactCnt);
        sdmNearMatchTier1: Inc(Near1Cnt);
        sdmNearMatchTier2: Inc(Near2Cnt);
        sdmSlittingCandidate: Inc(SlitCnt);
      end;

      gridDies.Cells[0, I + 1] := Item.MatchClassName;
      gridDies.Cells[1, I + 1] := Item.Die.SerialNo;
      gridDies.Cells[2, I + 1] := FormatFloat('0.000', Item.Die.AroundSizeMm) + ' x ' + FormatFloat('0.000', Item.Die.AcrossSizeMm);

      if Item.AroundDiffMm >= 0.0 then
        DiffArStr := '+' + FormatFloat('0.000', Item.AroundDiffMm)
      else
        DiffArStr := FormatFloat('0.000', Item.AroundDiffMm);
      gridDies.Cells[3, I + 1] := DiffArStr;

      if Item.AcrossDiffMm >= 0.0 then
        DiffAcStr := '+' + FormatFloat('0.000', Item.AcrossDiffMm)
      else
        DiffAcStr := FormatFloat('0.000', Item.AcrossDiffMm);
      gridDies.Cells[4, I + 1] := DiffAcStr;

      gridDies.Cells[5, I + 1] := Format('%d x %d', [Item.Die.AroundUps, Item.Die.AcrossUps]);
      gridDies.Cells[6, I + 1] := IntToStr(Item.Die.Teeth);

      ShapeCutStr := Item.Die.Shape;
      if Item.Die.CornerRadiusMm > 0 then
        ShapeCutStr := ShapeCutStr + Format(' (R%0.1f)', [Item.Die.CornerRadiusMm]);
      gridDies.Cells[7, I + 1] := ShapeCutStr;

      gridDies.Cells[8, I + 1] := Item.Die.StatusCode;
      gridDies.Cells[9, I + 1] := Item.ReusabilityNote;

      if (Item.Die.StorageRack <> '') or (Item.Die.StorageShelf <> '') or (Item.Die.StorageBin <> '') then
        LocStr := Format('%s/%s/%s', [Item.Die.StorageRack, Item.Die.StorageShelf, Item.Die.StorageBin])
      else
        LocStr := Item.Die.StorageLocation;
      gridDies.Cells[10, I + 1] := LocStr;

      gridDies.Cells[11, I + 1] := Item.Die.CustomerName;
    end;
  end;

  lblCount.Caption := Format(
    'Smart Search: %d candidate(s) (%d exact, %d near-1mm, %d near-tol, %d slitting)',
    [FSmartList.Count, ExactCnt, Near1Cnt, Near2Cnt, SlitCnt]
  );
  lblSub3mmNotice.Caption := 'CAUTION: Geometrical size match is NOT proof of physical tooling reusability. Detailed review required.';
  FEnhancedGrid.SyncFromLegacy;
end;

procedure TfrmDieRegister.btnSmartSearchClick(Sender: TObject);
begin
  PerformSmartSearch;
end;

procedure TfrmDieRegister.btnClearSmartSearchClick(Sender: TObject);
begin
  FIsSmartSearch := False;
  FSmartList.Clear;
  InitGrid;
  LoadData;
  lblSub3mmNotice.Caption := Format('* Dies with around gap < %0.3f mm require production management override.', [UmToMm(FDieService.GetMinAroundGapUm)]);
end;

function TfrmDieRegister.GetSelectedDieID: Integer;
var
  Idx: Integer;
begin
  Result := 0;
  Idx := gridDies.Row - 1;
  if FIsSmartSearch then
  begin
    if (Idx >= 0) and (Idx < FSmartList.Count) then
      Result := FSmartList[Idx].Die.ID;
  end
  else
  begin
    if (Idx >= 0) and (Idx < FDieList.Count) then
      Result := FDieList[Idx].ID;
  end;
end;

function TfrmDieRegister.GetSelectedDie: TDie;
var
  Idx: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  Idx := gridDies.Row - 1;
  if FIsSmartSearch then
  begin
    if (Idx >= 0) and (Idx < FSmartList.Count) then
      Result := FSmartList[Idx].Die;
  end
  else
  begin
    if (Idx >= 0) and (Idx < FDieList.Count) then
      Result := FDieList[Idx];
  end;
end;

procedure TfrmDieRegister.FilterChange(Sender: TObject);
begin
  if FIsSmartSearch then
  begin
    if Sender = edtSearch then
    begin
      FIsSmartSearch := False;
      InitGrid;
      LoadData;
    end
    else
      PerformSmartSearch;
  end
  else
    LoadData;
end;

procedure TfrmDieRegister.btnClearFiltersClick(Sender: TObject);
begin
  edtSearch.Text := '';
  cmbCustomerFilter.ItemIndex := 0;
  cmbTeethFilter.ItemIndex := 0;
  cmbStatusFilter.ItemIndex := 0;
  cmbMediaFilter.ItemIndex := 0;
  chkOnlySub3mm.Checked := False;
  chkIncludeArchived.Checked := False;

  if FIsSmartSearch then
  begin
    FIsSmartSearch := False;
    InitGrid;
  end;

  LoadData;
end;

procedure TfrmDieRegister.btnNewClick(Sender: TObject);
var
  Editor: TfrmDieEditor;
begin
  Editor := TfrmDieEditor.Create(Self);
  try
    Editor.DieService := FDieService;
    Editor.DieID := 0;
    if Editor.ShowModal = mrOk then
    begin
      if FIsSmartSearch then
        PerformSmartSearch
      else
        LoadData;
    end;
  finally
    Editor.Free;
  end;
end;

procedure TfrmDieRegister.btnEditClick(Sender: TObject);
var
  SelectedID: Integer;
  Editor: TfrmDieEditor;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record to edit.');
    Exit;
  end;

  Editor := TfrmDieEditor.Create(Self);
  try
    Editor.DieService := FDieService;
    Editor.DieID := SelectedID;
    if Editor.ShowModal = mrOk then
    begin
      if FIsSmartSearch then
        PerformSmartSearch
      else
        LoadData;
    end;
  finally
    Editor.Free;
  end;
end;

procedure TfrmDieRegister.btnViewClick(Sender: TObject);
var
  SelectedID: Integer;
  Editor: TfrmDieEditor;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record to view.');
    Exit;
  end;

  Editor := TfrmDieEditor.Create(Self);
  try
    Editor.DieService := FDieService;
    Editor.DieID := SelectedID;
    Editor.ReadOnlyMode := True;
    Editor.ShowModal;
  finally
    Editor.Free;
  end;
end;

procedure TfrmDieRegister.gridDiesDblClick(Sender: TObject);
begin
  btnEditClick(Sender);
end;

procedure TfrmDieRegister.btnChangeStatusClick(Sender: TObject);
var
  SelectedID: Integer;
  SelectedDie: TDie;
  NewStatus, Reason: string;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record to change status.');
    Exit;
  end;

  SelectedDie := GetSelectedDie;
  NewStatus := InputBox('Change Die Status', 'Enter new status code (e.g. AVAILABLE, IN_USE, REPAIR, SCRAPPED):', SelectedDie.StatusCode);
  if (Trim(NewStatus) = '') or (SameText(Trim(NewStatus), SelectedDie.StatusCode)) then
    Exit;

  Reason := InputBox('Status Change Reason', 'Enter reason for status change:', '');

  try
    FDieService.ChangeDieStatus(SelectedID, UpperCase(Trim(NewStatus)), Reason, '', SelectedDie.Version);
    if FIsSmartSearch then
      PerformSmartSearch
    else
      LoadData;
  except
    on E: Exception do
      ShowMessage('Error changing status: ' + E.Message);
  end;
end;

procedure TfrmDieRegister.btnRelocateClick(Sender: TObject);
var
  SelectedID: Integer;
  SelectedDie: TDie;
  Rack, Shelf, Bin, Notes: string;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record to relocate.');
    Exit;
  end;

  SelectedDie := GetSelectedDie;
  Rack := InputBox('Move Tooling Location', 'Enter Storage Rack:', SelectedDie.StorageRack);
  Shelf := InputBox('Move Tooling Location', 'Enter Storage Shelf:', SelectedDie.StorageShelf);
  Bin := InputBox('Move Tooling Location', 'Enter Storage Bin:', SelectedDie.StorageBin);
  Notes := InputBox('Relocation Notes', 'Enter relocation notes / movement reason:', '');

  try
    FDieService.UpdateDieLocation(SelectedID, Rack, Shelf, Bin, Notes, '', SelectedDie.Version);
    if FIsSmartSearch then
      PerformSmartSearch
    else
      LoadData;
  except
    on E: Exception do
      ShowMessage('Error updating tooling location: ' + E.Message);
  end;
end;

procedure TfrmDieRegister.btnArchiveClick(Sender: TObject);
var
  SelectedID: Integer;
  SelectedDie: TDie;
  Reason: string;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record to archive.');
    Exit;
  end;

  SelectedDie := GetSelectedDie;
  if SameText(SelectedDie.StatusCode, 'ARCHIVED') then
  begin
    ShowMessage(Format('Die tooling "%s" is already archived.', [SelectedDie.SerialNo]));
    Exit;
  end;

  if MessageDlg(Format('Archive die tooling "%s" (%s)?'#13#10#13#10 +
                       'It will be excluded from normal tooling searches and recommendations, ' +
                       'but its history, audit log, and legacy import links will be preserved.',
                       [SelectedDie.SerialNo, SelectedDie.Description]),
                mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  Reason := InputBox('Archive Tooling Reason',
                     'Enter mandatory archive reason (e.g. Artwork discontinued, Obsolete geometry):', '');
  if Trim(Reason) = '' then
  begin
    ShowMessage('Archive operation cancelled: An archive reason is required.');
    Exit;
  end;

  try
    FDieService.ArchiveDie(SelectedID, Trim(Reason), '', SelectedDie.Version);
    ShowMessage(Format('Die tooling "%s" has been successfully archived.', [SelectedDie.SerialNo]));
    if FIsSmartSearch then
      PerformSmartSearch
    else
      LoadData;
  except
    on E: Exception do
      ShowMessage('Error archiving die tooling: ' + E.Message);
  end;
end;

procedure TfrmDieRegister.btnRestoreClick(Sender: TObject);
var
  SelectedID: Integer;
  SelectedDie: TDie;
  Reason: string;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record to restore.');
    Exit;
  end;

  SelectedDie := GetSelectedDie;
  if not SameText(SelectedDie.StatusCode, 'ARCHIVED') then
  begin
    ShowMessage(Format('Die tooling "%s" is currently "%s".'#13#10 +
                       'Only archived tooling records can be restored.',
                       [SelectedDie.SerialNo, SelectedDie.StatusCode]));
    Exit;
  end;

  if MessageDlg(Format('Restore die tooling "%s" (%s) to active tooling status?'#13#10#13#10 +
                       'It will become available again in active tooling searches and calculator recommendations.',
                       [SelectedDie.SerialNo, SelectedDie.Description]),
                mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  Reason := InputBox('Restore Tooling Reason',
                     'Enter restore reason (optional, press OK to accept default):',
                     'Reactivated for production');
  if Trim(Reason) = '' then
    Reason := 'Reactivated for production';

  try
    FDieService.RestoreDie(SelectedID, Trim(Reason), '', SelectedDie.Version);
    ShowMessage(Format('Die tooling "%s" has been successfully restored to ACTIVE status.', [SelectedDie.SerialNo]));
    if FIsSmartSearch then
      PerformSmartSearch
    else
      LoadData;
  except
    on E: Exception do
      ShowMessage('Error restoring die tooling: ' + E.Message);
  end;
end;

procedure TfrmDieRegister.btnPermanentDeleteClick(Sender: TObject);
var
  SelectedID: Integer;
  SelectedDie: TDie;
  RefusalReason, ConfirmPhrase: string;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    ShowMessage('Please select a die tooling record.');
    Exit;
  end;

  SelectedDie := GetSelectedDie;

  // Pre-flight check: Can this record be permanently deleted?
  if not FDieService.CanPermanentlyDeleteDie(SelectedID, RefusalReason) then
  begin
    MessageDlg(Format('Cannot permanently delete die tooling "%s" (%s):'#13#10#13#10 +
                      '%s'#13#10#13#10 +
                      'To retire this die safely while preserving historical integrity, ' +
                      'please use "Archive Tooling..." instead.',
                      [SelectedDie.SerialNo, SelectedDie.Description, RefusalReason]),
               mtWarning, [mbOK], 0);
    Exit;
  end;

  // Strict double confirmation for permanent deletion
  if MessageDlg(Format('PERMANENT DELETION WARNING:'#13#10#13#10 +
                       'Die tooling "%s" (%s) and all its specifications will be permanently and irreversibly removed from the database.'#13#10#13#10 +
                       'Are you absolutely sure you want to proceed?',
                       [SelectedDie.SerialNo, SelectedDie.Description]),
                mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  ConfirmPhrase := InputBox('Confirm Permanent Deletion',
                            'Type DELETE in uppercase to authorize permanent removal:', '');
  if ConfirmPhrase <> 'DELETE' then
  begin
    ShowMessage('Permanent deletion cancelled. Confirmation phrase did not match.');
    Exit;
  end;

  try
    FDieService.PermanentlyDeleteDie(SelectedID, True);
    ShowMessage(Format('Die tooling "%s" has been permanently removed.', [SelectedDie.SerialNo]));
    if FIsSmartSearch then
      PerformSmartSearch
    else
      LoadData;
  except
    on E: Exception do
      ShowMessage('Error deleting die tooling: ' + E.Message);
  end;
end;

procedure TfrmDieRegister.btnRefreshClick(Sender: TObject);
begin
  if FIsSmartSearch then
    PerformSmartSearch
  else
    LoadData;
end;

procedure TfrmDieRegister.btnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmDieRegister.btnPrintCardClick(Sender: TObject);
var
  SelectedID: Integer;
  RepSvc: TDieVixReportService;
begin
  SelectedID := GetSelectedDieID;
  if SelectedID <= 0 then
  begin
    MessageDlg('Please select a rotary die from the list to print its Job Bag Card.', mtInformation, [mbOK], 0);
    Exit;
  end;

  RepSvc := TDieVixReportService.Create;
  try
    RepSvc.PreviewToolingCard(SelectedID);
  finally
    RepSvc.Free;
  end;
end;

procedure TfrmDieRegister.btnPrintCatalogClick(Sender: TObject);
var
  RepSvc: TDieVixReportService;
begin
  RepSvc := TDieVixReportService.Create;
  try
    RepSvc.PreviewRegisterCatalog(GetCurrentFilter);
  finally
    RepSvc.Free;
  end;
end;

procedure TfrmDieRegister.btnExportXlsxClick(Sender: TObject);
var
  SaveDlg: TSaveDialog;
  RepSvc: TDieVixReportService;
begin
  SaveDlg := TSaveDialog.Create(nil);
  try
    SaveDlg.Title := 'Export Die Register Catalog to Excel';
    SaveDlg.Filter := 'Excel Workbook (*.xlsx)|*.xlsx|All Files (*.*)|*.*';
    SaveDlg.DefaultExt := 'xlsx';
    SaveDlg.FileName := 'DieVix_Register_Catalog_' + FormatDateTime('yyyymmdd', Now) + '.xlsx';
    if SaveDlg.Execute then
    begin
      RepSvc := TDieVixReportService.Create;
      try
        if RepSvc.ExportRegisterCatalogXlsx(GetCurrentFilter, SaveDlg.FileName) then
          MessageDlg('Die register catalog successfully exported to:' + #13#10 + SaveDlg.FileName, mtInformation, [mbOK], 0)
        else
          MessageDlg('Failed to export catalog to Excel.', mtError, [mbOK], 0);
      finally
        RepSvc.Free;
      end;
    end;
  finally
    SaveDlg.Free;
  end;
end;

procedure TfrmDieRegister.btnImportCsvClick(Sender: TObject);
const
  EXPECTED_HEADER = 'SERIAL_NO,CUSTOMER_NAME,MEDIA_NAME,TEETH,AROUND_SIZE_MM,ACROSS_SIZE_MM,AROUND_UPS,ACROSS_UPS,DESCRIPTION,INTERNAL_REF,CUSTOMER_REF,SHAPE,CUT_TYPE,STORAGE_LOCATION,NOTES';
var
  OpenDlg: TOpenDialog;
  Lines, Fields, Errors: TStringList;
  Customers: TList<TCustomer>;
  MediaList: TList<TMedia>;
  Cylinders: TList<TCylinder>;
  FS: TFormatSettings;
  Die: TDie;
  RowIndex, I, CustomerID, MediaID, PitchUm, Teeth, AroundUps, AcrossUps: Integer;
  AroundMm, AcrossMm: Double;
  Imported, Skipped: Integer;
  ErrorText, CustomerName, MediaName, ShapeName, CutTypeName: string;

  procedure LoadFromExcel(const AFileName: string; ADestination: TStrings);
  var
    ExcelApp, Workbook, Worksheet, UsedRange, CellValue: OleVariant;
    ExcelRow, ExcelCol, RowCount, ColumnCount: Integer;
    ValueText, RowText: string;
  begin
    ExcelApp := Unassigned;
    Workbook := Unassigned;
    Worksheet := Unassigned;
    UsedRange := Unassigned;
    CellValue := Unassigned;
    try
      ExcelApp := CreateOleObject('Excel.Application');
      ExcelApp.Visible := False;
      ExcelApp.DisplayAlerts := False;
      ExcelApp.AutomationSecurity := 3; { msoAutomationSecurityForceDisable }
      Workbook := ExcelApp.Workbooks.Open(AFileName, 0, True);
      Worksheet := Workbook.Worksheets.Item[1];
      UsedRange := Worksheet.UsedRange;
      RowCount := UsedRange.Rows.Count;
      ColumnCount := UsedRange.Columns.Count;
      for ExcelRow := 1 to RowCount do
      begin
        RowText := '';
        for ExcelCol := 1 to ColumnCount do
        begin
          CellValue := UsedRange.Cells[ExcelRow, ExcelCol].Value2;
          if VarIsNull(CellValue) or VarIsEmpty(CellValue) then
            ValueText := ''
          else if VarIsNumeric(CellValue) then
            ValueText := FloatToStr(VarAsType(CellValue, varDouble), FS)
          else
            ValueText := VarToStr(CellValue);
          ValueText := StringReplace(ValueText, '"', '""', [rfReplaceAll]);
          if (Pos(',', ValueText) > 0) or (Pos('"', ValueText) > 0) or
             (Pos(#10, ValueText) > 0) or (Pos(#13, ValueText) > 0) then
            ValueText := '"' + ValueText + '"';
          if ExcelCol > 1 then RowText := RowText + ',';
          RowText := RowText + ValueText;
        end;
        if Trim(RowText) <> '' then
          ADestination.Add(RowText);
      end;
    finally
      VarClear(CellValue);
      VarClear(UsedRange);
      VarClear(Worksheet);
      if not VarIsEmpty(Workbook) and not VarIsNull(Workbook) then
      begin
        try Workbook.Close(False); except end;
      end;
      if not VarIsEmpty(ExcelApp) and not VarIsNull(ExcelApp) then
      begin
        try ExcelApp.Quit; except end;
      end;
      VarClear(Workbook);
      VarClear(ExcelApp);
    end;
  end;

  function FindCustomerID(const AName: string): Integer;
  var J: Integer;
  begin
    Result := 0;
    for J := 0 to Customers.Count - 1 do
      if SameText(Trim(Customers[J].Name), Trim(AName)) then
        Exit(Customers[J].ID);
  end;

  function FindMediaID(const AName: string): Integer;
  var J: Integer;
  begin
    Result := 0;
    for J := 0 to MediaList.Count - 1 do
      if SameText(Trim(MediaList[J].Name), Trim(AName)) then
        Exit(MediaList[J].ID);
  end;

  function FindPitch(const ATeeth: Integer): Integer;
  var J: Integer;
  begin
    Result := 0;
    for J := 0 to Cylinders.Count - 1 do
      if Cylinders[J].Teeth = ATeeth then
        Exit(Cylinders[J].PitchUm);
  end;

begin
  OpenDlg := TOpenDialog.Create(Self);
  try
    OpenDlg.Title := 'Import Rotary Tooling from CSV';
    OpenDlg.Filter := 'Excel or CSV files (*.xlsx;*.xls;*.csv)|*.xlsx;*.xls;*.csv|All files (*.*)|*.*';
    OpenDlg.Options := OpenDlg.Options + [ofFileMustExist, ofPathMustExist];
    if not OpenDlg.Execute then Exit;

    Lines := nil;
    Fields := nil;
    Errors := nil;
    Customers := nil;
    MediaList := nil;
    Cylinders := nil;
    try
      Lines := TStringList.Create;
      Fields := TStringList.Create;
      Errors := TStringList.Create;
      Customers := FDieService.GetActiveCustomers;
      MediaList := FDieService.GetActiveMedia;
      Cylinders := FDieService.GetActiveCylinders;
      FS := TFormatSettings.Create('en-US');
      if SameText(ExtractFileExt(OpenDlg.FileName), '.csv') then
        Lines.LoadFromFile(OpenDlg.FileName, TEncoding.UTF8)
      else
        LoadFromExcel(OpenDlg.FileName, Lines);
      if Lines.Count < 2 then
        raise EDieVixValidationException.Create('CSV must contain the header and at least one data row.');
      Fields.StrictDelimiter := True;
      Fields.Delimiter := ',';
      Fields.QuoteChar := '"';
      Fields.DelimitedText := Lines[0];
      if Fields.Count <> 15 then
        raise EDieVixValidationException.Create('CSV header does not match the DieVix import template.');
      if not SameText(Trim(Lines[0]), EXPECTED_HEADER) then
        raise EDieVixValidationException.Create('CSV header must exactly match the DieVix import template.');
      if MessageDlg(Format('Import %d CSV data row(s)? Existing records with duplicate serial numbers will be skipped.',
        [Lines.Count - 1]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;

      Imported := 0;
      Skipped := 0;
      for RowIndex := 1 to Lines.Count - 1 do
      begin
        if Trim(Lines[RowIndex]) = '' then Continue;
        Fields.DelimitedText := Lines[RowIndex];
        try
          if Fields.Count <> 15 then
            raise EDieVixValidationException.Create('Expected 15 columns.');
          if not TryStrToInt(Trim(Fields[3]), Teeth) or
             not TryStrToFloat(Trim(Fields[4]), AroundMm, FS) or
             not TryStrToFloat(Trim(Fields[5]), AcrossMm, FS) or
             not TryStrToInt(Trim(Fields[6]), AroundUps) or
             not TryStrToInt(Trim(Fields[7]), AcrossUps) then
            raise EDieVixValidationException.Create('Invalid teeth, dimensions, or ups value. Use a dot for decimal dimensions.');
          if Trim(Fields[0]) = '' then
            raise EDieVixValidationException.Create('Serial number is required.');
          PitchUm := FindPitch(Teeth);
          if PitchUm <= 0 then
            raise EDieVixValidationException.CreateFmt('No active cylinder is configured for %d teeth.', [Teeth]);
          CustomerName := Trim(Fields[1]);
          MediaName := Trim(Fields[2]);
          CustomerID := FindCustomerID(CustomerName);
          MediaID := FindMediaID(MediaName);
          if (CustomerName <> '') and (CustomerID <= 0) then
            raise EDieVixValidationException.Create('Customer not found or inactive: ' + CustomerName);
          if (MediaName <> '') and (MediaID <= 0) then
            raise EDieVixValidationException.Create('Media not found or inactive: ' + MediaName);

          ShapeName := UpperCase(Trim(Fields[11]));
          if (ShapeName <> '') and not (SameText(ShapeName, 'RECTANGLE') or
             SameText(ShapeName, 'CIRCLE') or SameText(ShapeName, 'OVAL') or
             SameText(ShapeName, 'SPECIAL')) then
            raise EDieVixValidationException.Create('Shape must be RECTANGLE, CIRCLE, OVAL, or SPECIAL.');
          CutTypeName := UpperCase(Trim(Fields[12]));
          if (CutTypeName <> '') and not (SameText(CutTypeName, 'ROTARY') or
             SameText(CutTypeName, 'FLEXIBLE') or SameText(CutTypeName, 'SEMI-ROTARY')) then
            raise EDieVixValidationException.Create('Cut type must be ROTARY, FLEXIBLE, or SEMI-ROTARY.');

          Die := TDie.CreateNew(Trim(Fields[0]), Teeth, AroundMm, AcrossMm, AroundUps, AcrossUps);
          Die.PitchUm := PitchUm;
          Die.CustomerID := CustomerID;
          Die.MediaID := MediaID;
          Die.Description := Fields[8];
          Die.InternalRef := Fields[9];
          Die.CustomerRef := Fields[10];
          if ShapeName <> '' then Die.Shape := ShapeName;
          if CutTypeName <> '' then Die.CutType := CutTypeName;
          Die.StorageLocation := Fields[13];
          Die.Notes := Fields[14];
          FDieService.SaveDie(Die);
          Inc(Imported);
        except
          on E: Exception do
          begin
            Inc(Skipped);
            Errors.Add(Format('Row %d: %s', [RowIndex + 1, E.Message]));
          end;
        end;
      end;

      LoadData;
      ErrorText := Format('Imported %d record(s); skipped %d row(s).', [Imported, Skipped]);
      if Errors.Count > 0 then
      begin
        for I := 0 to Errors.Count - 1 do
        begin
          if I >= 20 then Break;
          ErrorText := ErrorText + sLineBreak + Errors[I];
        end;
        if Errors.Count > 20 then
          ErrorText := ErrorText + sLineBreak + Format('...and %d more row error(s).', [Errors.Count - 20]);
      end;
      if Skipped = 0 then
        MessageDlg(ErrorText, mtInformation, [mbOK], 0)
      else
        MessageDlg(ErrorText, mtWarning, [mbOK], 0);
    finally
      if Assigned(Cylinders) then Cylinders.Free;
      if Assigned(MediaList) then MediaList.Free;
      if Assigned(Customers) then Customers.Free;
      if Assigned(Errors) then Errors.Free;
      if Assigned(Fields) then Fields.Free;
      if Assigned(Lines) then Lines.Free;
    end;
  finally
    OpenDlg.Free;
  end;
end;

procedure TfrmDieRegister.btnCsvTemplateClick(Sender: TObject);
const
  HEADER = 'SERIAL_NO,CUSTOMER_NAME,MEDIA_NAME,TEETH,AROUND_SIZE_MM,ACROSS_SIZE_MM,AROUND_UPS,ACROSS_UPS,DESCRIPTION,INTERNAL_REF,CUSTOMER_REF,SHAPE,CUT_TYPE,STORAGE_LOCATION,NOTES';
var
  SaveDlg: TSaveDialog;
  Content: TStringList;
begin
  SaveDlg := TSaveDialog.Create(Self);
  try
    SaveDlg.Title := 'Save DieVix CSV Import Template';
    SaveDlg.Filter := 'CSV files (*.csv)|*.csv';
    SaveDlg.DefaultExt := 'csv';
    SaveDlg.FileName := 'DieVix_Rotary_Import_Template.csv';
    if not SaveDlg.Execute then Exit;
    Content := TStringList.Create;
    try
      Content.Add(HEADER);
      Content.SaveToFile(SaveDlg.FileName, TEncoding.UTF8);
    finally
      Content.Free;
    end;
    MessageDlg('CSV template saved. Use dot decimal separators, existing customer/media names, and active cylinder tooth counts.', mtInformation, [mbOK], 0);
  finally
    SaveDlg.Free;
  end;
end;

procedure TfrmDieRegister.btnFleetMatrixClick(Sender: TObject);
var
  RepSvc: TDieVixReportService;
begin
  RepSvc := TDieVixReportService.Create;
  try
    RepSvc.PreviewFleetMatrix;
  finally
    RepSvc.Free;
  end;
end;

end.
