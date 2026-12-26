unit DieVix.VittixGridAdapter;

interface

uses
  System.Classes, System.SysUtils, System.Types, System.Generics.Collections,
  Vcl.Controls, Vcl.Grids, Vcl.DBGrids,
  Data.DB, Datasnap.DBClient,
  Vittix.DBGrid;

type
  /// <summary>
  /// Presents legacy report/register TStringGrid data through VittixDBGrid.
  /// This bridge lets existing services and row actions migrate incrementally
  /// while the visible control is already a data-aware Vittix grid.
  /// </summary>
  TVittixGridAdapter = class(TComponent)
  private
    FLegacyGrid: TStringGrid;
    FGrid: TVittixDBGrid;
    FDataSet: TClientDataSet;
    FDataSource: TDataSource;
    FSyncing: Boolean;
    procedure DataChanged(Sender: TObject; Field: TField);
    procedure SelectLegacyRow(const ASourceRow: Integer);
  public
    constructor CreateForGrid(ALegacyGrid: TStringGrid); reintroduce;
    procedure SyncFromLegacy;
    property Grid: TVittixDBGrid read FGrid;
  end;

implementation

constructor TVittixGridAdapter.CreateForGrid(ALegacyGrid: TStringGrid);
var
  ParentControl: TWinControl;
  OldBounds: TRect;
  OldAlign: TAlign;
  OldAnchors: TAnchors;
  OldTabOrder: Integer;
  I: Integer;
begin
  if not Assigned(ALegacyGrid) then
    raise Exception.Create('A source grid is required.');
  inherited Create(ALegacyGrid.Owner);
  FLegacyGrid := ALegacyGrid;
  ParentControl := ALegacyGrid.Parent;
  OldBounds := ALegacyGrid.BoundsRect;
  OldAlign := ALegacyGrid.Align;
  OldAnchors := ALegacyGrid.Anchors;
  OldTabOrder := ALegacyGrid.TabOrder;

  FDataSet := TClientDataSet.Create(Self);
  FDataSource := TDataSource.Create(Self);
  FDataSource.DataSet := FDataSet;
  FDataSource.OnDataChange := DataChanged;

  FGrid := TVittixDBGrid.Create(Self);
  FGrid.Parent := ParentControl;
  FGrid.DataSource := FDataSource;
  FGrid.Align := OldAlign;
  FGrid.Anchors := OldAnchors;
  if OldAlign = alNone then
    FGrid.BoundsRect := OldBounds;
  FGrid.TabOrder := OldTabOrder;
  FGrid.Options := [dgTitles, dgIndicator, dgColumnResize, dgColLines,
    dgRowLines, dgRowSelect];
  FGrid.OnDblClick := FLegacyGrid.OnDblClick;
  FGrid.ShowSortArrows := True;
  FGrid.ShowFilterIndicators := True;
  FGrid.HeaderMenu := True;

  FLegacyGrid.Visible := False;
  FLegacyGrid.Align := alNone;
  FLegacyGrid.SetBounds(-4, -4, 1, 1);
  for I := 0 to ParentControl.ControlCount - 1 do
    if ParentControl.Controls[I] = FGrid then
    begin
      FGrid.BringToFront;
      Break;
    end;
end;

procedure TVittixGridAdapter.SyncFromLegacy;
var
  Col, Row, FieldIndex: Integer;
  FieldName, CellText: string;
  HasData: Boolean;
begin
  if not Assigned(FLegacyGrid) or not Assigned(FDataSet) then
    Exit;
  FSyncing := True;
  try
    FDataSet.DisableControls;
    try
      FDataSet.Close;
      FDataSet.FieldDefs.Clear;
      for Col := 0 to FLegacyGrid.ColCount - 1 do
        FDataSet.FieldDefs.Add(Format('C%.3d', [Col]), ftWideString, 2048);
      FDataSet.FieldDefs.Add('SOURCE_ROW', ftInteger);
      FDataSet.CreateDataSet;

      for Col := 0 to FLegacyGrid.ColCount - 1 do
      begin
        FieldName := Format('C%.3d', [Col]);
        FDataSet.FieldByName(FieldName).DisplayLabel :=
          FLegacyGrid.Cells[Col, FLegacyGrid.FixedRows - 1];
      end;

      for Row := FLegacyGrid.FixedRows to FLegacyGrid.RowCount - 1 do
      begin
        HasData := False;
        for Col := 0 to FLegacyGrid.ColCount - 1 do
          if FLegacyGrid.Cells[Col, Row] <> '' then
          begin
            HasData := True;
            Break;
          end;
        if not HasData then
          Continue;

        FDataSet.Append;
        for Col := 0 to FLegacyGrid.ColCount - 1 do
        begin
          FieldName := Format('C%.3d', [Col]);
          CellText := FLegacyGrid.Cells[Col, Row];
          FDataSet.FieldByName(FieldName).AsString := CellText;
        end;
        FDataSet.FieldByName('SOURCE_ROW').AsInteger := Row;
        FDataSet.Post;
      end;

      FGrid.Columns.BeginUpdate;
      try
        FGrid.Columns.Clear;
        for Col := 0 to FLegacyGrid.ColCount - 1 do
        begin
          FieldIndex := FGrid.Columns.Add.Index;
          FieldName := Format('C%.3d', [Col]);
          FGrid.Columns[FieldIndex].FieldName := FieldName;
          FGrid.Columns[FieldIndex].Title.Caption :=
            FLegacyGrid.Cells[Col, FLegacyGrid.FixedRows - 1];
          FGrid.Columns[FieldIndex].Width := FLegacyGrid.ColWidths[Col];
          FGrid.Columns[FieldIndex].ReadOnly := True;
        end;
      finally
        FGrid.Columns.EndUpdate;
      end;
      FGrid.Invalidate;

      if FDataSet.RecordCount > 0 then
      begin
        FDataSet.First;
        while not FDataSet.Eof do
        begin
          if FDataSet.FieldByName('SOURCE_ROW').AsInteger = FLegacyGrid.Row then
            Break;
          FDataSet.Next;
        end;
        if FDataSet.Eof then
          FDataSet.First;
      end;
    finally
      FDataSet.EnableControls;
    end;
  finally
    FSyncing := False;
  end;
end;

procedure TVittixGridAdapter.SelectLegacyRow(const ASourceRow: Integer);
begin
  if not Assigned(FLegacyGrid) or (ASourceRow < FLegacyGrid.FixedRows) or
    (ASourceRow >= FLegacyGrid.RowCount) then
    Exit;
  FLegacyGrid.Row := ASourceRow;
end;

procedure TVittixGridAdapter.DataChanged(Sender: TObject; Field: TField);
begin
  if FSyncing or not Assigned(FDataSet) or not FDataSet.Active or FDataSet.IsEmpty then
    Exit;
  FSyncing := True;
  try
    SelectLegacyRow(FDataSet.FieldByName('SOURCE_ROW').AsInteger);
  finally
    FSyncing := False;
  end;
end;

end.
