unit DieVix.ReportRepository;

interface

uses System.SysUtils, System.Classes, Data.DB, FireDAC.Comp.Client, FireDAC.Stan.Param, DieVix.Domain, DieVix.CalculationEngine;

type
  TReportRepository = class
  public
    class procedure OpenToolingCard(const Qry: TFDQuery; const ADieID: Integer); static;
    class procedure OpenCatalog(const Qry: TFDQuery; const AFilter: TDieSearchFilter); static;
    class procedure OpenFleet(const Qry: TFDQuery); static;
    class procedure OpenFlatbedCard(const Qry: TFDQuery; const AFlatbedDieID: Integer); static;
    class procedure OpenFlatbedCatalog(const AQry: TFDQuery; const AFilter: TFlatbedDieSearchFilter; const AParams: TStrings); static;
  end;

implementation

class procedure TReportRepository.OpenToolingCard(const Qry: TFDQuery; const ADieID: Integer);
begin
    Qry.SQL.Text :=
      'SELECT ' +
      '  D.ID, ' +
      '  D.SERIAL_NO, ' +
      '  COALESCE(C.CODE, '''') AS CUSTOMER_CODE, ' +
      '  COALESCE(D.CUSTOMER_NAME, '''') AS CUSTOMER_NAME, ' +
      '  COALESCE(D.CUSTOMER_REF, '''') AS CUSTOMER_REF, ' +
      '  D.TEETH, ' +
      '  D.PITCH_UM, ' +
      '  D.REPEAT_MM, ' +
      '  D.REPEAT_INCH, ' +
      '  D.AROUND_SIZE_MM, ' +
      '  D.ACROSS_SIZE_MM, ' +
      '  D.AROUND_UPS, ' +
      '  D.ACROSS_UPS, ' +
      '  (D.AROUND_UPS * D.ACROSS_UPS) AS TOTAL_UPS, ' +
      '  D.AROUND_GAP_MM, ' +
      '  D.ACROSS_GAP_MM, ' +
      '  D.CORNER_RADIUS_MM, ' +
      '  D.SHAPE, ' +
      '  COALESCE(D.CUT_TYPE, '''') AS CUT_TYPE, ' +
      '  D.STATUS_CODE, ' +
      '  COALESCE(D.STATUS_NAME, '''') AS STATUS_NAME, ' +
      '  D.GAP_POLICY_STATUS, ' +
      '  COALESCE(D.STORAGE_LOCATION, '''') AS STORAGE_LOCATION, ' +
      '  COALESCE(D.STORAGE_RACK, '''') AS STORAGE_RACK, ' +
      '  COALESCE(D.STORAGE_SHELF, '''') AS STORAGE_SHELF, ' +
      '  COALESCE(D.STORAGE_BIN, '''') AS STORAGE_BIN, ' +
      '  COALESCE(M.CODE, '''') AS MEDIA_CODE, ' +
      '  COALESCE(D.MEDIA_NAME, '''') AS MEDIA_NAME, ' +
      '  COALESCE(M.FACE_MATERIAL, '''') AS FACE_MATERIAL, ' +
      '  COALESCE(M.LINER_MATERIAL, '''') AS LINER_MATERIAL, ' +
      '  COALESCE(M.ADHESIVE_TYPE, '''') AS ADHESIVE_TYPE, ' +
      '  COALESCE(M.TOTAL_CALIPER_UM, 0) AS TOTAL_CALIPER_UM, ' +
      '  COALESCE(D.DIE_MAKER, '''') AS DIE_MAKER, ' +
      '  COALESCE(D.SUPPLIER_REF, '''') AS SUPPLIER_REF, ' +
      '  COALESCE(D.TOTAL_RUN_METRES, 0) AS TOTAL_RUN_METRES, ' +
      '  COALESCE(D.OVERRIDE_REASON, '''') AS OVERRIDE_REASON, ' +
      '  COALESCE(D.NOTES, '''') AS NOTES, ' +
      '  COALESCE(D.CREATED_BY, '''') AS CREATED_BY, ' +
      '  CAST(D.CREATED_AT AS VARCHAR(25)) AS CREATED_AT ' +
      'FROM V_DIE_CATALOG D ' +
      'LEFT JOIN CUSTOMER C ON D.CUSTOMER_ID = C.ID ' +
      'LEFT JOIN MEDIA M ON D.MEDIA_ID = M.ID ' +
      'WHERE D.ID = :ID';
    Qry.ParamByName('ID').AsInteger := ADieID;
    Qry.Open;
end;

class procedure TReportRepository.OpenCatalog(const Qry: TFDQuery; const AFilter: TDieSearchFilter);
var
  Sql: string;
begin
    Sql :=
      'SELECT ' +
      '  D.ID, ' +
      '  D.SERIAL_NO, ' +
      '  COALESCE(C.CODE, '''') AS CUSTOMER_CODE, ' +
      '  COALESCE(D.CUSTOMER_NAME, '''') AS CUSTOMER_NAME, ' +
      '  D.TEETH, ' +
      '  D.REPEAT_MM, ' +
      '  D.AROUND_SIZE_MM, ' +
      '  D.ACROSS_SIZE_MM, ' +
      '  CAST(D.AROUND_UPS AS VARCHAR(10)) || '' x '' || CAST(D.ACROSS_UPS AS VARCHAR(10)) AS UPS_TEXT, ' +
      '  D.AROUND_GAP_MM, ' +
      '  D.ACROSS_GAP_MM, ' +
      '  D.SHAPE, ' +
      '  COALESCE(D.STATUS_NAME, '''') AS STATUS_NAME, ' +
      '  D.GAP_POLICY_STATUS, ' +
      '  COALESCE(D.STORAGE_LOCATION, '''') AS STORAGE_LOCATION ' +
      'FROM V_DIE_CATALOG D ' +
      'LEFT JOIN CUSTOMER C ON D.CUSTOMER_ID = C.ID ' +
      'WHERE (1 = 1) ';

    if Trim(AFilter.SearchText) <> '' then
      Sql := Sql + ' AND (UPPER(D.SERIAL_NO) LIKE :ST OR UPPER(D.CUSTOMER_NAME) LIKE :ST) ';
    if AFilter.CustomerID > 0 then
      Sql := Sql + ' AND (D.CUSTOMER_ID = :CUSTID) ';
    if AFilter.Teeth > 0 then
      Sql := Sql + ' AND (D.TEETH = :TEETH) ';
    if AFilter.MediaID > 0 then
      Sql := Sql + ' AND (D.MEDIA_ID = :MEDIAID) ';
    if Trim(AFilter.StatusCode) <> '' then
      Sql := Sql + ' AND (D.STATUS_CODE = :STATUS) ';
    if Trim(AFilter.Shape) <> '' then
      Sql := Sql + ' AND (D.SHAPE = :SHAPE) ';
    if Trim(AFilter.StorageLocation) <> '' then
      Sql := Sql + ' AND (UPPER(D.STORAGE_LOCATION) LIKE :LOC) ';
    if AFilter.OnlySub3mm then
      Sql := Sql + ' AND (D.AROUND_GAP_UM < (SELECT CAST(SETTING_VALUE AS BIGINT) FROM APP_SETTING WHERE SETTING_KEY = ''MIN_AROUND_GAP_UM'')) ';

    if AFilter.ActiveOnly then
      Sql := Sql + ' AND (D.STATUS_CODE IN (SELECT CODE FROM DIE_STATUS WHERE IS_USABLE = 1)) '
    else if Trim(AFilter.StatusCode) <> '' then
      Sql := Sql + ' AND (D.STATUS_CODE = :STATUS) '
    else if not AFilter.IncludeArchived then
      Sql := Sql + ' AND (D.STATUS_CODE <> ''ARCHIVED'') ';

    Sql := Sql + ' ORDER BY D.SERIAL_NO ASC';

    Qry.SQL.Text := Sql;
    if Trim(AFilter.SearchText) <> '' then
      Qry.ParamByName('ST').AsString := '%' + UpperCase(Trim(AFilter.SearchText)) + '%';
    if AFilter.CustomerID > 0 then
      Qry.ParamByName('CUSTID').AsInteger := AFilter.CustomerID;
    if AFilter.Teeth > 0 then
      Qry.ParamByName('TEETH').AsInteger := AFilter.Teeth;
    if AFilter.MediaID > 0 then
      Qry.ParamByName('MEDIAID').AsInteger := AFilter.MediaID;
    if Trim(AFilter.StatusCode) <> '' then
      Qry.ParamByName('STATUS').AsString := AFilter.StatusCode;
    if Trim(AFilter.Shape) <> '' then
      Qry.ParamByName('SHAPE').AsString := AFilter.Shape;
    if Trim(AFilter.StorageLocation) <> '' then
      Qry.ParamByName('LOC').AsString := '%' + UpperCase(Trim(AFilter.StorageLocation)) + '%';

    Qry.Open;
end;

class procedure TReportRepository.OpenFleet(const Qry: TFDQuery);
begin
    Qry.SQL.Text :=
      'SELECT ' +
      '  M.CODE AS MACHINE_CODE, ' +
      '  M.NAME AS MACHINE_NAME, ' +
      '  COALESCE(M.PRINT_METHOD, ''Flexo'') AS PRINT_METHOD, ' +
      '  CAST(M.MIN_WEB_WIDTH_MM AS VARCHAR(10)) || '' - '' || CAST(M.MAX_WEB_WIDTH_MM AS VARCHAR(10)) || '' mm'' AS WEB_WIDTH_RANGE, ' +
      '  CS.TEETH, ' +
      '  CASE ' +
      '    WHEN CS.PITCH_UM = ' + IntToStr(STANDARD_PITCH_UM) + ' THEN ''' + FormatFloat('0.000', UmToMm(STANDARD_PITCH_UM), TFormatSettings.Invariant) + ' mm (1/8")'' ' +
      '    ELSE CAST(CAST(CS.PITCH_UM / 1000.0 AS NUMERIC(9,3)) AS VARCHAR(20)) || '' mm'' ' +
      '  END AS PITCH_DESC, ' +
      '  CS.REPEAT_MM, ' +
      '  CS.REPEAT_INCH, ' +
      '  CASE ' +
      '    WHEN MC.MACHINE_ID IS NOT NULL THEN ''ASSIGNED'' ' +
      '    ELSE ''AVAILABLE'' ' +
      '  END AS ASSIGNED_STATUS, ' +
      '  (SELECT COUNT(*) FROM DIE D WHERE D.TEETH = CS.TEETH AND D.STATUS_CODE <> ''ARCHIVED'') AS ACTIVE_DIES_COUNT, ' +
      '  COALESCE(CS.NOTES, M.NOTES, '''') AS NOTES ' +
      'FROM MACHINE M ' +
      'CROSS JOIN CYLINDER_SIZE CS ' +
      'LEFT JOIN MACHINE_CYLINDER MC ON (MC.MACHINE_ID = M.ID AND MC.TEETH = CS.TEETH) ' +
      'WHERE M.IS_ACTIVE = 1 AND CS.IS_ACTIVE = 1 ' +
      'ORDER BY M.CODE, CS.TEETH';
    Qry.Open;
end;

class procedure TReportRepository.OpenFlatbedCard(const Qry: TFDQuery; const AFlatbedDieID: Integer);
begin
    Qry.SQL.Text :=
      'SELECT ' +
      '  F.ID, ' +
      '  F.SERIAL_NO, ' +
      '  COALESCE(F.DESCRIPTION, '''') AS DESCRIPTION, ' +
      '  F.CATEGORY, ' +
      '  CASE ' +
      '    WHEN F.CATEGORY = ''ROLL_FORM'' THEN ''Rollform Cutting'' ' +
      '    WHEN F.CATEGORY = ''SHEET_FORM'' THEN ''Sheetform / Booklet Cutting'' ' +
      '    ELSE F.CATEGORY ' +
      '  END AS CATEGORY_DESC, ' +
      '  COALESCE(C.CODE, '''') AS CUSTOMER_CODE, ' +
      '  COALESCE(F.CUSTOMER_NAME, '''') AS CUSTOMER_NAME, ' +
      '  COALESCE(F.CUSTOMER_REF, '''') AS CUSTOMER_REF, ' +
      '  COALESCE(F.INTERNAL_REF, '''') AS INTERNAL_REF, ' +
      '  COALESCE(F.SUPPLIER_REF, '''') AS SUPPLIER_REF, ' +
      '  F.AROUND_SIZE_MM, ' +
      '  F.ACROSS_SIZE_MM, ' +
      '  F.AROUND_UPS, ' +
      '  F.ACROSS_UPS, ' +
      '  (F.AROUND_UPS * F.ACROSS_UPS) AS TOTAL_UPS, ' +
      '  F.AROUND_GAP_MM, ' +
      '  F.ACROSS_GAP_MM, ' +
      '  F.CORNER_RADIUS_MM, ' +
      '  F.SHAPE, ' +
      '  F.PLATE_WIDTH_MM, ' +
      '  F.PLATE_LENGTH_MM, ' +
      '  F.MAX_FEED_STROKE_MM, ' +
      '  F.TOTAL_CUT_AROUND_MM, ' +
      '  F.TOTAL_CUT_ACROSS_MM, ' +
      '  F.CAN_ROTATE, ' +
      '  F.ROTATION_SUPPORT, ' +
      '  CASE ' +
      '    WHEN F.CAN_ROTATE = 1 THEN ''BI-DIRECTIONAL (90'#176' Rotation Allowed)'' ' +
      '    ELSE ''FIXED DIRECTION (Single Orientation Only)'' ' +
      '  END AS ROTATION_BADGE, ' +
      '  COALESCE(F.STORAGE_LOCATION, '''') AS STORAGE_LOCATION, ' +
      '  COALESCE(F.STORAGE_RACK, '''') AS STORAGE_RACK, ' +
      '  COALESCE(F.STORAGE_SHELF, '''') AS STORAGE_SHELF, ' +
      '  COALESCE(F.STORAGE_BIN, '''') AS STORAGE_BIN, ' +
      '  F.STATUS_CODE, ' +
      '  COALESCE(F.STATUS_NAME, '''') AS STATUS_NAME, ' +
      '  COALESCE(M.CODE, '''') AS MEDIA_CODE, ' +
      '  COALESCE(F.MEDIA_NAME, '''') AS MEDIA_NAME, ' +
      '  COALESCE(M.FACE_MATERIAL, '''') AS FACE_MATERIAL, ' +
      '  COALESCE(M.LINER_MATERIAL, '''') AS LINER_MATERIAL, ' +
      '  COALESCE(M.ADHESIVE_TYPE, '''') AS ADHESIVE_TYPE, ' +
      '  COALESCE(M.TOTAL_CALIPER_UM, 0) AS TOTAL_CALIPER_UM, ' +
      '  COALESCE(F.DIE_MAKER, '''') AS DIE_MAKER, ' +
      '  COALESCE(F.TOTAL_IMPRESSIONS, 0) AS TOTAL_IMPRESSIONS, ' +
      '  COALESCE(F.NOTES, '''') AS NOTES, ' +
      '  COALESCE(F.CREATED_BY, '''') AS CREATED_BY, ' +
      '  CAST(F.CREATED_AT AS VARCHAR(25)) AS CREATED_AT ' +
      'FROM V_FLATBED_DIE_CATALOG F ' +
      'LEFT JOIN CUSTOMER C ON F.CUSTOMER_ID = C.ID ' +
      'LEFT JOIN MEDIA M ON F.MEDIA_ID = M.ID ' +
      'WHERE F.ID = :ID';
    Qry.ParamByName('ID').AsInteger := AFlatbedDieID;
    Qry.Open;
end;

class procedure TReportRepository.OpenFlatbedCatalog(
  const AQry: TFDQuery;
  const AFilter: TFlatbedDieSearchFilter;
  const AParams: TStrings
);
var
  Sql: string;
  TotDies, RollDies, SheetDies, BiDirDies: Integer;
begin
  Sql :=
    'SELECT ' +
    '  F.ID, ' +
    '  F.SERIAL_NO, ' +
    '  F.CATEGORY, ' +
    '  CASE ' +
    '    WHEN F.CATEGORY = ''ROLL_FORM'' THEN ''Rollform'' ' +
    '    WHEN F.CATEGORY = ''SHEET_FORM'' THEN ''Sheetform'' ' +
    '    ELSE F.CATEGORY ' +
    '  END AS CATEGORY_NAME, ' +
    '  COALESCE(C.CODE, '''') AS CUSTOMER_CODE, ' +
    '  COALESCE(F.CUSTOMER_NAME, '''') AS CUSTOMER_NAME, ' +
    '  F.AROUND_SIZE_MM, ' +
    '  F.ACROSS_SIZE_MM, ' +
    '  CAST(CAST(F.AROUND_SIZE_MM AS NUMERIC(9,2)) AS VARCHAR(10)) || '' x '' || CAST(CAST(F.ACROSS_SIZE_MM AS NUMERIC(9,2)) AS VARCHAR(10)) AS CAVITY_TEXT, ' +
    '  F.AROUND_UPS, ' +
    '  F.ACROSS_UPS, ' +
    '  (F.AROUND_UPS * F.ACROSS_UPS) AS TOTAL_UPS, ' +
    '  CAST(F.AROUND_UPS AS VARCHAR(10)) || '' x '' || CAST(F.ACROSS_UPS AS VARCHAR(10)) || '' ('' || CAST((F.AROUND_UPS * F.ACROSS_UPS) AS VARCHAR(10)) || '')'' AS UPS_TEXT, ' +
    '  F.TOTAL_CUT_AROUND_MM, ' +
    '  F.TOTAL_CUT_ACROSS_MM, ' +
    '  CAST(CAST(F.TOTAL_CUT_AROUND_MM AS NUMERIC(9,2)) AS VARCHAR(10)) || '' x '' || CAST(CAST(F.TOTAL_CUT_ACROSS_MM AS NUMERIC(9,2)) AS VARCHAR(10)) AS CUT_FOOTPRINT_TEXT, ' +
    '  F.PLATE_WIDTH_MM, ' +
    '  F.PLATE_LENGTH_MM, ' +
    '  CAST(CAST(F.PLATE_WIDTH_MM AS NUMERIC(9,2)) AS VARCHAR(10)) || '' x '' || CAST(CAST(F.PLATE_LENGTH_MM AS NUMERIC(9,2)) AS VARCHAR(10)) AS PLATE_SIZE_TEXT, ' +
    '  F.CAN_ROTATE, ' +
    '  CASE ' +
    '    WHEN F.CAN_ROTATE = 1 THEN ''Bi-Directional'' ' +
    '    ELSE ''Fixed'' ' +
    '  END AS ROTATION_TEXT, ' +
    '  F.ROTATION_SUPPORT, ' +
    '  COALESCE(F.STATUS_NAME, '''') AS STATUS_NAME, ' +
    '  F.STATUS_CODE, ' +
    '  COALESCE(F.STORAGE_LOCATION, '''') AS STORAGE_LOCATION ' +
    'FROM V_FLATBED_DIE_CATALOG F ' +
    'LEFT JOIN CUSTOMER C ON F.CUSTOMER_ID = C.ID ' +
    'WHERE (1 = 1) ';

  if Trim(AFilter.SearchText) <> '' then
  begin
    Sql := Sql +
      ' AND (UPPER(F.SERIAL_NO) LIKE :ST ' +
      '  OR UPPER(F.DESCRIPTION) LIKE :ST ' +
      '  OR UPPER(F.CUSTOMER_REF) LIKE :ST ' +
      '  OR UPPER(F.CUSTOMER_NAME) LIKE :ST ' +
      '  OR UPPER(F.INTERNAL_REF) LIKE :ST) ';
  end;

  if Trim(AFilter.Category) <> '' then
    Sql := Sql + ' AND (F.CATEGORY = :CAT) ';

  if AFilter.CustomerID > 0 then
    Sql := Sql + ' AND (F.CUSTOMER_ID = :CUSTID) ';

  if AFilter.MediaID > 0 then
    Sql := Sql + ' AND (F.MEDIA_ID = :MEDIAID) ';

  if Trim(AFilter.StatusCode) <> '' then
    Sql := Sql + ' AND (F.STATUS_CODE = :STATUS) ';

  if Trim(AFilter.Shape) <> '' then
    Sql := Sql + ' AND (F.SHAPE = :SHAPE) ';

  if Trim(AFilter.StorageLocation) <> '' then
  begin
    Sql := Sql +
      ' AND (UPPER(F.STORAGE_LOCATION) LIKE :LOC ' +
      '  OR UPPER(F.STORAGE_RACK) LIKE :LOC ' +
      '  OR UPPER(F.STORAGE_SHELF) LIKE :LOC ' +
      '  OR UPPER(F.STORAGE_BIN) LIKE :LOC) ';
  end;

  if AFilter.ActiveOnly then
    Sql := Sql + ' AND (F.STATUS_CODE IN (SELECT CODE FROM DIE_STATUS WHERE IS_USABLE = 1)) '
  else if Trim(AFilter.StatusCode) <> '' then
    Sql := Sql + ' AND (F.STATUS_CODE = :STATUS) '
  else if not AFilter.IncludeArchived then
    Sql := Sql + ' AND (F.STATUS_CODE <> ''ARCHIVED'') ';

  if AFilter.MatchDimensions and (AFilter.TargetAroundMm > 0) and (AFilter.TargetAcrossMm > 0) then
  begin
    if AFilter.AllowRotation then
    begin
      Sql := Sql +
        ' AND ((ABS(F.AROUND_SIZE_MM - :TAROUND) <= :TOL AND ABS(F.ACROSS_SIZE_MM - :TACROSS) <= :TOL) ' +
        '   OR (F.CAN_ROTATE = 1 AND ABS(F.AROUND_SIZE_MM - :TACROSS) <= :TOL AND ABS(F.ACROSS_SIZE_MM - :TAROUND) <= :TOL)) ';
    end
    else
    begin
      Sql := Sql +
        ' AND (ABS(F.AROUND_SIZE_MM - :TAROUND) <= :TOL AND ABS(F.ACROSS_SIZE_MM - :TACROSS) <= :TOL) ';
    end;
  end;

  Sql := Sql + ' ORDER BY F.SERIAL_NO ASC';

  AQry.SQL.Text := Sql;

  if Trim(AFilter.SearchText) <> '' then
    AQry.ParamByName('ST').AsString := '%' + UpperCase(Trim(AFilter.SearchText)) + '%';
  if Trim(AFilter.Category) <> '' then
    AQry.ParamByName('CAT').AsString := Trim(AFilter.Category);
  if AFilter.CustomerID > 0 then
    AQry.ParamByName('CUSTID').AsInteger := AFilter.CustomerID;
  if AFilter.MediaID > 0 then
    AQry.ParamByName('MEDIAID').AsInteger := AFilter.MediaID;
  if Trim(AFilter.StatusCode) <> '' then
    AQry.ParamByName('STATUS').AsString := Trim(AFilter.StatusCode);
  if Trim(AFilter.Shape) <> '' then
    AQry.ParamByName('SHAPE').AsString := Trim(AFilter.Shape);
  if Trim(AFilter.StorageLocation) <> '' then
    AQry.ParamByName('LOC').AsString := '%' + UpperCase(Trim(AFilter.StorageLocation)) + '%';

  if AFilter.MatchDimensions and (AFilter.TargetAroundMm > 0) and (AFilter.TargetAcrossMm > 0) then
  begin
    AQry.ParamByName('TAROUND').AsFloat := AFilter.TargetAroundMm;
    AQry.ParamByName('TACROSS').AsFloat := AFilter.TargetAcrossMm;
    if AFilter.ToleranceMm > 0 then
      AQry.ParamByName('TOL').AsFloat := AFilter.ToleranceMm
    else
      AQry.ParamByName('TOL').AsFloat := 0.500;
  end;

  AQry.Open;

  TotDies := 0;
  RollDies := 0;
  SheetDies := 0;
  BiDirDies := 0;

  AQry.First;
  while not AQry.Eof do
  begin
    Inc(TotDies);
    if SameText(AQry.FieldByName('CATEGORY').AsString, 'ROLL_FORM') then
      Inc(RollDies)
    else if SameText(AQry.FieldByName('CATEGORY').AsString, 'SHEET_FORM') then
      Inc(SheetDies);

    if AQry.FieldByName('CAN_ROTATE').AsInteger = 1 then
      Inc(BiDirDies);

    AQry.Next;
  end;
  AQry.First;

  if Assigned(AParams) then
  begin
    AParams.Values['TotalCount'] := IntToStr(TotDies);
    AParams.Values['RollCount'] := IntToStr(RollDies);
    AParams.Values['SheetCount'] := IntToStr(SheetDies);
    AParams.Values['BiDirectionalCount'] := IntToStr(BiDirDies);
  end;
end;


end.
