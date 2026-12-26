unit DieVix.Repositories;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  FireDAC Data Access Repositories for Firebird 5.0
  Fully parameterized SQL with transaction safety and clean mapping.
==============================================================================}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  System.Generics.Defaults,
  FireDAC.Comp.Client,
  FireDAC.Stan.Param,
  Data.DB,
  DieVix.Domain,
  DieVix.ConnectionManager,
  DieVix.CalculationEngine;

type
  { Base Repository }
  TBaseRepository = class(TInterfacedObject)
  protected
    FConnection: TFDConnection;
    function GetConn: TFDConnection; virtual;
    function CreateQuery: TFDQuery;
  public
    constructor Create(AConn: TFDConnection = nil); virtual;
  end;

  { Customer Repository }
  TCustomerRepository = class(TBaseRepository, ICustomerRepository)
  public
    function GetAll(const ActiveOnly: Boolean = False): TList<TCustomer>;
    function GetByID(const AID: Integer): TCustomer;
    function GetByCode(const ACode: string): TCustomer;
    function Insert(const ACustomer: TCustomer): Integer;
    function Update(const ACustomer: TCustomer): Boolean;
    function Delete(const AID: Integer): Boolean;
  end;

  { Media Substrate Repository }
  TMediaRepository = class(TBaseRepository, IMediaRepository)
  public
    function GetAll(const ActiveOnly: Boolean = False): TList<TMedia>;
    function GetByID(const AID: Integer): TMedia;
    function GetByCode(const ACode: string): TMedia;
    function Insert(const AMedia: TMedia): Integer;
    function Update(const AMedia: TMedia): Boolean;
    function Delete(const AID: Integer): Boolean;
  end;

  { Die Status Repository }
  TDieStatusRepository = class(TBaseRepository, IDieStatusRepository)
  public
    function GetAll: TList<TDieStatus>;
    function GetByCode(const ACode: string): TDieStatus;
    function Save(const AStatus: TDieStatus): Boolean;
    function Delete(const ACode: string): Boolean;
  end;

  { Cylinder Fleet Repository }
  TCylinderRepository = class(TBaseRepository, ICylinderRepository)
  public
    function GetAll(const ActiveOnly: Boolean = False): TList<TCylinder>;
    function GetByTeeth(const ATeeth: Integer): TCylinder;
    function Insert(const ACylinder: TCylinder): Boolean;
    function Update(const ACylinder: TCylinder): Boolean;
    function Delete(const ATeeth: Integer): Boolean;
    function IsReferencedByDies(const ATeeth: Integer): Boolean;
  end;

  { Machine Repository }
  TMachineRepository = class(TBaseRepository, IMachineRepository)
  public
    function GetAll(const ActiveOnly: Boolean = False): TList<TMachine>;
    function GetByID(const AID: Integer): TMachine;
    function GetByCode(const ACode: string): TMachine;
    function Insert(const AMachine: TMachine): Integer;
    function Update(const AMachine: TMachine): Boolean;
    function Delete(const AID: Integer): Boolean;
  end;

  { Machine-Cylinder Compatibility Repository }
  TMachineCylinderRepository = class(TBaseRepository, IMachineCylinderRepository)
  public
    function GetCylindersForMachine(const AMachineID: Integer): TList<Integer>;
    function GetMachinesForCylinder(const ATeeth: Integer): TList<Integer>;
    function AssignCylinder(const AMachineID: Integer; const ATeeth: Integer): Boolean;
    function UnassignCylinder(const AMachineID: Integer; const ATeeth: Integer): Boolean;
    function SetAssignments(const AMachineID: Integer; const ATeethList: TArray<Integer>): Boolean;
    function IsAssigned(const AMachineID: Integer; const ATeeth: Integer): Boolean;
  end;

  { App Setting Repository }
  TAppSettingRepository = class(TBaseRepository, IAppSettingRepository)
  public
    function GetAll: TList<TAppSetting>;
    function GetValue(const AKey: string; const ADefault: string = ''): string;
    function GetInt(const AKey: string; const ADefault: Integer = 0): Integer;
    function GetFloat(const AKey: string; const ADefault: Double = 0.0): Double;
    function SetValue(const AKey, AValue: string; const ADescription: string = ''): Boolean;
  end;

  { Die Tooling Repository }
  TDieRepository = class(TBaseRepository, IDieRepository)
  private
    function MapFromQuery(Qry: TFDQuery): TDie;
  public
    function GetAll: TList<TDie>;
    function GetByID(const AID: Integer): TDie;
    function GetBySerial(const ASerialNo: string): TDie;
    function Search(const AFilter: TDieSearchFilter): TList<TDie>;
    function Insert(var ADie: TDie): Integer;
    function Update(const ADie: TDie): Boolean;
    function Delete(const AID: Integer): Boolean;
    function Archive(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer = 0): Boolean;
    function Restore(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer = 0): Boolean;
    function CanPermanentlyDelete(const AID: Integer; out ARefusalReason: string): Boolean;
    function PermanentlyDelete(const AID: Integer): Boolean;
    function SerialExists(const ASerialNo: string; const AExcludeID: Integer = 0): Boolean;
    function ChangeStatus(const AID: Integer; const ANewStatusCode, AReason, AUser: string; const AExpectedVersion: Integer = 0): Boolean;
    function UpdateLocation(const AID: Integer; const ARack, AShelf, ABin, ANotes, AUser: string; const AExpectedVersion: Integer = 0): Boolean;
    function FindSimilarDies(
      const ATeeth: Integer;
      const AAroundSizeMm, AAcrossSizeMm: Double;
      const AAroundUps, AAcrossUps: Integer;
      const AShape: string;
      const AToleranceMm: Double = 0.5;
      const AExcludeID: Integer = 0
    ): TList<TSimilarDieResult>;
    function SmartSearchDies(
      const AFilter: TSmartDieSizeFilter;
      out ATotalCount: Integer
    ): TList<TSmartDieSearchResult>;
    function GetAuditLog(const ADieID: Integer): TList<TDieAuditEntry>;
    function AddAuditEntry(const AEntry: TDieAuditEntry): Boolean;
  end;

  { Flatbed Die Tooling Repository }
  TFlatbedDieRepository = class(TBaseRepository, IFlatbedDieRepository)
  private
    function MapFromQuery(Qry: TFDQuery): TFlatbedDie;
  public
    function GetAll: TList<TFlatbedDie>;
    function GetByID(const AID: Integer): TFlatbedDie;
    function GetBySerial(const ASerialNo: string): TFlatbedDie;
    function Search(const AFilter: TFlatbedDieSearchFilter): TList<TFlatbedDie>;
    function SearchMatchingDimensions(
      const ATargetAroundMm, ATargetAcrossMm: Double;
      const ACategory: string = '';
      const AToleranceMm: Double = 0.500;
      const AAllowRotation: Boolean = True;
      const AActiveOnly: Boolean = True
    ): TList<TFlatbedDieSearchResult>;
    function Insert(var ADie: TFlatbedDie): Integer;
    function Update(const ADie: TFlatbedDie): Boolean;
    function Delete(const AID: Integer): Boolean;
    function Archive(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer = 0): Boolean;
    function Restore(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer = 0): Boolean;
    function CanPermanentlyDelete(const AID: Integer; out ARefusalReason: string): Boolean;
    function PermanentlyDelete(const AID: Integer): Boolean;
    function SerialExists(const ASerialNo: string; const AExcludeID: Integer = 0): Boolean;
    function ChangeStatus(const AID: Integer; const ANewStatusCode, AReason, AUser: string; const AExpectedVersion: Integer): Boolean;
    function UpdateLocation(const AID: Integer; const ARack, AShelf, ABin, ANotes, AUser: string; const AExpectedVersion: Integer): Boolean;
    function GetAuditLog(const AFlatbedDieID: Integer): TList<TFlatbedDieAuditEntry>;
    function AddAuditEntry(const AEntry: TFlatbedDieAuditEntry): Boolean;
  end;

implementation

{ TBaseRepository }

constructor TBaseRepository.Create(AConn: TFDConnection);
begin
  inherited Create;
  FConnection := AConn;
end;

function TBaseRepository.GetConn: TFDConnection;
begin
  if Assigned(FConnection) then
    Result := FConnection
  else
    Result := TDieVixConnectionManager.Instance.GetConnection;
end;

function TBaseRepository.CreateQuery: TFDQuery;
begin
  Result := TFDQuery.Create(nil);
  Result.Connection := GetConn;
end;

{ -----------------------------------------------------------------------------
  TCustomerRepository
----------------------------------------------------------------------------- }

function TCustomerRepository.GetAll(const ActiveOnly: Boolean): TList<TCustomer>;
var
  Qry: TFDQuery;
  Cust: TCustomer;
begin
  Result := TList<TCustomer>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT ID, CODE, NAME, CONTACT_PERSON, PHONE, EMAIL, CITY, NOTES, IS_ACTIVE, CREATED_AT, UPDATED_AT ' +
                    'FROM CUSTOMER ';
    if ActiveOnly then
      Qry.SQL.Text := Qry.SQL.Text + 'WHERE IS_ACTIVE = 1 ';
    Qry.SQL.Text := Qry.SQL.Text + 'ORDER BY NAME';
    Qry.Open;

    while not Qry.Eof do
    begin
      Cust := Default(TCustomer);
      Cust.ID := Qry.FieldByName('ID').AsInteger;
      Cust.Code := Qry.FieldByName('CODE').AsString;
      Cust.Name := Qry.FieldByName('NAME').AsString;
      Cust.ContactPerson := Qry.FieldByName('CONTACT_PERSON').AsString;
      Cust.Phone := Qry.FieldByName('PHONE').AsString;
      Cust.Email := Qry.FieldByName('EMAIL').AsString;
      Cust.City := Qry.FieldByName('CITY').AsString;
      Cust.Notes := Qry.FieldByName('NOTES').AsString;
      Cust.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Cust.CreatedAt := Qry.FieldByName('CREATED_AT').AsDateTime;
      Cust.UpdatedAt := Qry.FieldByName('UPDATED_AT').AsDateTime;
      Result.Add(Cust);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TCustomerRepository.GetByID(const AID: Integer): TCustomer;
var
  Qry: TFDQuery;
begin
  Result := Default(TCustomer);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT ID, CODE, NAME, CONTACT_PERSON, PHONE, EMAIL, CITY, NOTES, IS_ACTIVE, CREATED_AT, UPDATED_AT ' +
                    'FROM CUSTOMER WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.ID := Qry.FieldByName('ID').AsInteger;
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Name := Qry.FieldByName('NAME').AsString;
      Result.ContactPerson := Qry.FieldByName('CONTACT_PERSON').AsString;
      Result.Phone := Qry.FieldByName('PHONE').AsString;
      Result.Email := Qry.FieldByName('EMAIL').AsString;
      Result.City := Qry.FieldByName('CITY').AsString;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Result.CreatedAt := Qry.FieldByName('CREATED_AT').AsDateTime;
      Result.UpdatedAt := Qry.FieldByName('UPDATED_AT').AsDateTime;
    end;
  finally
    Qry.Free;
  end;
end;

function TCustomerRepository.GetByCode(const ACode: string): TCustomer;
var
  Qry: TFDQuery;
begin
  Result := Default(TCustomer);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT ID, CODE, NAME, CONTACT_PERSON, PHONE, EMAIL, CITY, NOTES, IS_ACTIVE, CREATED_AT, UPDATED_AT ' +
                    'FROM CUSTOMER WHERE CODE = :CODE';
    Qry.ParamByName('CODE').AsString := Trim(ACode);
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.ID := Qry.FieldByName('ID').AsInteger;
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Name := Qry.FieldByName('NAME').AsString;
      Result.ContactPerson := Qry.FieldByName('CONTACT_PERSON').AsString;
      Result.Phone := Qry.FieldByName('PHONE').AsString;
      Result.Email := Qry.FieldByName('EMAIL').AsString;
      Result.City := Qry.FieldByName('CITY').AsString;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Result.CreatedAt := Qry.FieldByName('CREATED_AT').AsDateTime;
      Result.UpdatedAt := Qry.FieldByName('UPDATED_AT').AsDateTime;
    end;
  finally
    Qry.Free;
  end;
end;

function TCustomerRepository.Insert(const ACustomer: TCustomer): Integer;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'INSERT INTO CUSTOMER (CODE, NAME, CONTACT_PERSON, PHONE, EMAIL, CITY, NOTES, IS_ACTIVE) ' +
      'VALUES (:CODE, :NAME, :CONTACT_PERSON, :PHONE, :EMAIL, :CITY, :NOTES, :IS_ACTIVE) ' +
      'RETURNING ID';
    Qry.ParamByName('CODE').AsString := Trim(ACustomer.Code);
    Qry.ParamByName('NAME').AsString := Trim(ACustomer.Name);
    Qry.ParamByName('CONTACT_PERSON').AsString := Trim(ACustomer.ContactPerson);
    Qry.ParamByName('PHONE').AsString := Trim(ACustomer.Phone);
    Qry.ParamByName('EMAIL').AsString := Trim(ACustomer.Email);
    Qry.ParamByName('CITY').AsString := Trim(ACustomer.City);
    Qry.ParamByName('NOTES').AsString := Trim(ACustomer.Notes);
    if ACustomer.IsActive then
      Qry.ParamByName('IS_ACTIVE').AsInteger := 1
    else
      Qry.ParamByName('IS_ACTIVE').AsInteger := 0;
    Qry.Open;
    Result := Qry.Fields[0].AsInteger;
  finally
    Qry.Free;
  end;
end;

function TCustomerRepository.Update(const ACustomer: TCustomer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE CUSTOMER SET ' +
      '  CODE = :CODE, ' +
      '  NAME = :NAME, ' +
      '  CONTACT_PERSON = :CONTACT_PERSON, ' +
      '  PHONE = :PHONE, ' +
      '  EMAIL = :EMAIL, ' +
      '  CITY = :CITY, ' +
      '  NOTES = :NOTES, ' +
      '  IS_ACTIVE = :IS_ACTIVE, ' +
      '  UPDATED_AT = CURRENT_TIMESTAMP ' +
      'WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := ACustomer.ID;
    Qry.ParamByName('CODE').AsString := Trim(ACustomer.Code);
    Qry.ParamByName('NAME').AsString := Trim(ACustomer.Name);
    Qry.ParamByName('CONTACT_PERSON').AsString := Trim(ACustomer.ContactPerson);
    Qry.ParamByName('PHONE').AsString := Trim(ACustomer.Phone);
    Qry.ParamByName('EMAIL').AsString := Trim(ACustomer.Email);
    Qry.ParamByName('CITY').AsString := Trim(ACustomer.City);
    Qry.ParamByName('NOTES').AsString := Trim(ACustomer.Notes);
    if ACustomer.IsActive then
      Qry.ParamByName('IS_ACTIVE').AsInteger := 1
    else
      Qry.ParamByName('IS_ACTIVE').AsInteger := 0;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

function TCustomerRepository.Delete(const AID: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'DELETE FROM CUSTOMER WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

{ -----------------------------------------------------------------------------
  TMediaRepository
----------------------------------------------------------------------------- }

function TMediaRepository.GetAll(const ActiveOnly: Boolean): TList<TMedia>;
var
  Qry: TFDQuery;
  M: TMedia;
begin
  Result := TList<TMedia>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT ID, CODE, NAME, FACE_MATERIAL, LINER_MATERIAL, ADHESIVE_TYPE, TOTAL_CALIPER_UM, NOTES, IS_ACTIVE ' +
                    'FROM MEDIA ';
    if ActiveOnly then
      Qry.SQL.Text := Qry.SQL.Text + 'WHERE IS_ACTIVE = 1 ';
    Qry.SQL.Text := Qry.SQL.Text + 'ORDER BY NAME';
    Qry.Open;

    while not Qry.Eof do
    begin
      M := Default(TMedia);
      M.ID := Qry.FieldByName('ID').AsInteger;
      M.Code := Qry.FieldByName('CODE').AsString;
      M.Name := Qry.FieldByName('NAME').AsString;
      M.FaceMaterial := Qry.FieldByName('FACE_MATERIAL').AsString;
      M.LinerMaterial := Qry.FieldByName('LINER_MATERIAL').AsString;
      M.AdhesiveType := Qry.FieldByName('ADHESIVE_TYPE').AsString;
      M.TotalCaliperUm := Qry.FieldByName('TOTAL_CALIPER_UM').AsInteger;
      M.Notes := Qry.FieldByName('NOTES').AsString;
      M.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Result.Add(M);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TMediaRepository.GetByID(const AID: Integer): TMedia;
var
  Qry: TFDQuery;
begin
  Result := Default(TMedia);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT ID, CODE, NAME, FACE_MATERIAL, LINER_MATERIAL, ADHESIVE_TYPE, TOTAL_CALIPER_UM, NOTES, IS_ACTIVE ' +
                    'FROM MEDIA WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.ID := Qry.FieldByName('ID').AsInteger;
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Name := Qry.FieldByName('NAME').AsString;
      Result.FaceMaterial := Qry.FieldByName('FACE_MATERIAL').AsString;
      Result.LinerMaterial := Qry.FieldByName('LINER_MATERIAL').AsString;
      Result.AdhesiveType := Qry.FieldByName('ADHESIVE_TYPE').AsString;
      Result.TotalCaliperUm := Qry.FieldByName('TOTAL_CALIPER_UM').AsInteger;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
    end;
  finally
    Qry.Free;
  end;
end;

function TMediaRepository.GetByCode(const ACode: string): TMedia;
var
  Qry: TFDQuery;
begin
  Result := Default(TMedia);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT ID, CODE, NAME, FACE_MATERIAL, LINER_MATERIAL, ADHESIVE_TYPE, TOTAL_CALIPER_UM, NOTES, IS_ACTIVE ' +
                    'FROM MEDIA WHERE CODE = :CODE';
    Qry.ParamByName('CODE').AsString := Trim(ACode);
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.ID := Qry.FieldByName('ID').AsInteger;
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Name := Qry.FieldByName('NAME').AsString;
      Result.FaceMaterial := Qry.FieldByName('FACE_MATERIAL').AsString;
      Result.LinerMaterial := Qry.FieldByName('LINER_MATERIAL').AsString;
      Result.AdhesiveType := Qry.FieldByName('ADHESIVE_TYPE').AsString;
      Result.TotalCaliperUm := Qry.FieldByName('TOTAL_CALIPER_UM').AsInteger;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
    end;
  finally
    Qry.Free;
  end;
end;

function TMediaRepository.Insert(const AMedia: TMedia): Integer;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'INSERT INTO MEDIA (CODE, NAME, FACE_MATERIAL, LINER_MATERIAL, ADHESIVE_TYPE, TOTAL_CALIPER_UM, NOTES, IS_ACTIVE) ' +
      'VALUES (:CODE, :NAME, :FACE, :LINER, :ADHESIVE, :CALIPER, :NOTES, :IS_ACTIVE) ' +
      'RETURNING ID';
    Qry.ParamByName('CODE').AsString := Trim(AMedia.Code);
    Qry.ParamByName('NAME').AsString := Trim(AMedia.Name);
    Qry.ParamByName('FACE').AsString := Trim(AMedia.FaceMaterial);
    Qry.ParamByName('LINER').AsString := Trim(AMedia.LinerMaterial);
    Qry.ParamByName('ADHESIVE').AsString := Trim(AMedia.AdhesiveType);
    Qry.ParamByName('CALIPER').AsInteger := AMedia.TotalCaliperUm;
    Qry.ParamByName('NOTES').AsString := Trim(AMedia.Notes);
    if AMedia.IsActive then
      Qry.ParamByName('IS_ACTIVE').AsInteger := 1
    else
      Qry.ParamByName('IS_ACTIVE').AsInteger := 0;
    Qry.Open;
    Result := Qry.Fields[0].AsInteger;
  finally
    Qry.Free;
  end;
end;

function TMediaRepository.Update(const AMedia: TMedia): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE MEDIA SET ' +
      '  CODE = :CODE, ' +
      '  NAME = :NAME, ' +
      '  FACE_MATERIAL = :FACE, ' +
      '  LINER_MATERIAL = :LINER, ' +
      '  ADHESIVE_TYPE = :ADHESIVE, ' +
      '  TOTAL_CALIPER_UM = :CALIPER, ' +
      '  NOTES = :NOTES, ' +
      '  IS_ACTIVE = :IS_ACTIVE, ' +
      '  UPDATED_AT = CURRENT_TIMESTAMP ' +
      'WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AMedia.ID;
    Qry.ParamByName('CODE').AsString := Trim(AMedia.Code);
    Qry.ParamByName('NAME').AsString := Trim(AMedia.Name);
    Qry.ParamByName('FACE').AsString := Trim(AMedia.FaceMaterial);
    Qry.ParamByName('LINER').AsString := Trim(AMedia.LinerMaterial);
    Qry.ParamByName('ADHESIVE').AsString := Trim(AMedia.AdhesiveType);
    Qry.ParamByName('CALIPER').AsInteger := AMedia.TotalCaliperUm;
    Qry.ParamByName('NOTES').AsString := Trim(AMedia.Notes);
    if AMedia.IsActive then
      Qry.ParamByName('IS_ACTIVE').AsInteger := 1
    else
      Qry.ParamByName('IS_ACTIVE').AsInteger := 0;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

function TMediaRepository.Delete(const AID: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'DELETE FROM MEDIA WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

{ -----------------------------------------------------------------------------
  TDieStatusRepository
----------------------------------------------------------------------------- }

function TDieStatusRepository.GetAll: TList<TDieStatus>;
var
  Qry: TFDQuery;
  S: TDieStatus;
begin
  Result := TList<TDieStatus>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT CODE, DESCRIPTION, IS_USABLE, BADGE_COLOR, SORT_ORDER FROM DIE_STATUS ORDER BY SORT_ORDER, CODE';
    Qry.Open;
    while not Qry.Eof do
    begin
      S := Default(TDieStatus);
      S.Code := Qry.FieldByName('CODE').AsString;
      S.Description := Qry.FieldByName('DESCRIPTION').AsString;
      S.IsUsable := Qry.FieldByName('IS_USABLE').AsInteger = 1;
      S.BadgeColor := Qry.FieldByName('BADGE_COLOR').AsString;
      S.SortOrder := Qry.FieldByName('SORT_ORDER').AsInteger;
      Result.Add(S);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TDieStatusRepository.GetByCode(const ACode: string): TDieStatus;
var
  Qry: TFDQuery;
begin
  Result := Default(TDieStatus);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT CODE, DESCRIPTION, IS_USABLE, BADGE_COLOR, SORT_ORDER FROM DIE_STATUS WHERE CODE = :C';
    Qry.ParamByName('C').AsString := Trim(ACode);
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Description := Qry.FieldByName('DESCRIPTION').AsString;
      Result.IsUsable := Qry.FieldByName('IS_USABLE').AsInteger = 1;
      Result.BadgeColor := Qry.FieldByName('BADGE_COLOR').AsString;
      Result.SortOrder := Qry.FieldByName('SORT_ORDER').AsInteger;
    end;
  finally
    Qry.Free;
  end;
end;

function TDieStatusRepository.Save(const AStatus: TDieStatus): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE OR INSERT INTO DIE_STATUS (CODE, DESCRIPTION, IS_USABLE, BADGE_COLOR, SORT_ORDER) ' +
      'VALUES (:CODE, :DESCRIPTION, :IS_USABLE, :BADGE_COLOR, :SORT_ORDER) MATCHING (CODE)';
    Qry.ParamByName('CODE').AsString := Trim(AStatus.Code);
    Qry.ParamByName('DESCRIPTION').AsString := Trim(AStatus.Description);
    if AStatus.IsUsable then
      Qry.ParamByName('IS_USABLE').AsInteger := 1
    else
      Qry.ParamByName('IS_USABLE').AsInteger := 0;
    Qry.ParamByName('BADGE_COLOR').AsString := Trim(AStatus.BadgeColor);
    Qry.ParamByName('SORT_ORDER').AsInteger := AStatus.SortOrder;
    Qry.ExecSQL;
    Result := True;
  finally
    Qry.Free;
  end;
end;

function TDieStatusRepository.Delete(const ACode: string): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'DELETE FROM DIE_STATUS WHERE CODE = :C';
    Qry.ParamByName('C').AsString := Trim(ACode);
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

{ -----------------------------------------------------------------------------
  TCylinderRepository
----------------------------------------------------------------------------- }

function TCylinderRepository.GetAll(const ActiveOnly: Boolean): TList<TCylinder>;
var
  Qry: TFDQuery;
  Cyl: TCylinder;
begin
  Result := TList<TCylinder>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT TEETH, PITCH_UM, REPEAT_MM, REPEAT_INCH, IS_ACTIVE, NOTES FROM CYLINDER_SIZE ';
    if ActiveOnly then
      Qry.SQL.Text := Qry.SQL.Text + 'WHERE IS_ACTIVE = 1 ';
    Qry.SQL.Text := Qry.SQL.Text + 'ORDER BY TEETH ASC';
    Qry.Open;

    while not Qry.Eof do
    begin
      Cyl := Default(TCylinder);
      Cyl.Teeth := Qry.FieldByName('TEETH').AsInteger;
      Cyl.PitchUm := Qry.FieldByName('PITCH_UM').AsInteger;
      Cyl.RepeatMm := Qry.FieldByName('REPEAT_MM').AsFloat;
      Cyl.RepeatInch := Qry.FieldByName('REPEAT_INCH').AsFloat;
      Cyl.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Cyl.Notes := Qry.FieldByName('NOTES').AsString;
      Result.Add(Cyl);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TCylinderRepository.GetByTeeth(const ATeeth: Integer): TCylinder;
var
  Qry: TFDQuery;
begin
  Result := Default(TCylinder);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT TEETH, PITCH_UM, REPEAT_MM, REPEAT_INCH, IS_ACTIVE, NOTES FROM CYLINDER_SIZE WHERE TEETH = :T';
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.Teeth := Qry.FieldByName('TEETH').AsInteger;
      Result.PitchUm := Qry.FieldByName('PITCH_UM').AsInteger;
      Result.RepeatMm := Qry.FieldByName('REPEAT_MM').AsFloat;
      Result.RepeatInch := Qry.FieldByName('REPEAT_INCH').AsFloat;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
    end;
  finally
    Qry.Free;
  end;
end;

function TCylinderRepository.Insert(const ACylinder: TCylinder): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'INSERT INTO CYLINDER_SIZE (TEETH, PITCH_UM, IS_ACTIVE, NOTES) ' +
      'VALUES (:T, :P, :A, :N)';
    Qry.ParamByName('T').AsInteger := ACylinder.Teeth;
    Qry.ParamByName('P').AsInteger := ACylinder.PitchUm;
    if ACylinder.IsActive then
      Qry.ParamByName('A').AsInteger := 1
    else
      Qry.ParamByName('A').AsInteger := 0;
    Qry.ParamByName('N').AsString := Trim(ACylinder.Notes);
    Qry.ExecSQL;
    Result := True;
  finally
    Qry.Free;
  end;
end;

function TCylinderRepository.Update(const ACylinder: TCylinder): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE CYLINDER_SIZE SET ' +
      '  PITCH_UM = :P, ' +
      '  IS_ACTIVE = :A, ' +
      '  NOTES = :N ' +
      'WHERE TEETH = :T';
    Qry.ParamByName('T').AsInteger := ACylinder.Teeth;
    Qry.ParamByName('P').AsInteger := ACylinder.PitchUm;
    if ACylinder.IsActive then
      Qry.ParamByName('A').AsInteger := 1
    else
      Qry.ParamByName('A').AsInteger := 0;
    Qry.ParamByName('N').AsString := Trim(ACylinder.Notes);
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

function TCylinderRepository.Delete(const ATeeth: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'DELETE FROM CYLINDER_SIZE WHERE TEETH = :T';
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

function TCylinderRepository.IsReferencedByDies(const ATeeth: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT COUNT(*) FROM DIE WHERE TEETH = :T';
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.Open;
    Result := Qry.Fields[0].AsInteger > 0;
  finally
    Qry.Free;
  end;
end;

{ -----------------------------------------------------------------------------
  TMachineRepository
----------------------------------------------------------------------------- }

function TMachineRepository.GetAll(const ActiveOnly: Boolean): TList<TMachine>;
var
  Qry: TFDQuery;
  M: TMachine;
begin
  Result := TList<TMachine>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT ID, CODE, NAME, MAX_WEB_WIDTH_MM, MIN_WEB_WIDTH_MM, DEFAULT_MARGIN_MM, PRINT_METHOD, NOTES, IS_ACTIVE ' +
      'FROM MACHINE ';
    if ActiveOnly then
      Qry.SQL.Text := Qry.SQL.Text + 'WHERE IS_ACTIVE = 1 ';
    Qry.SQL.Text := Qry.SQL.Text + 'ORDER BY NAME';
    Qry.Open;

    while not Qry.Eof do
    begin
      M := Default(TMachine);
      M.ID := Qry.FieldByName('ID').AsInteger;
      M.Code := Qry.FieldByName('CODE').AsString;
      M.Name := Qry.FieldByName('NAME').AsString;
      M.MaxWebWidthMm := Qry.FieldByName('MAX_WEB_WIDTH_MM').AsFloat;
      M.MinWebWidthMm := Qry.FieldByName('MIN_WEB_WIDTH_MM').AsFloat;
      M.DefaultMarginMm := Qry.FieldByName('DEFAULT_MARGIN_MM').AsFloat;
      M.PrintMethod := Qry.FieldByName('PRINT_METHOD').AsString;
      M.Notes := Qry.FieldByName('NOTES').AsString;
      M.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
      Result.Add(M);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TMachineRepository.GetByID(const AID: Integer): TMachine;
var
  Qry: TFDQuery;
begin
  Result := Default(TMachine);
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT ID, CODE, NAME, MAX_WEB_WIDTH_MM, MIN_WEB_WIDTH_MM, DEFAULT_MARGIN_MM, PRINT_METHOD, NOTES, IS_ACTIVE ' +
      'FROM MACHINE WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.ID := Qry.FieldByName('ID').AsInteger;
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Name := Qry.FieldByName('NAME').AsString;
      Result.MaxWebWidthMm := Qry.FieldByName('MAX_WEB_WIDTH_MM').AsFloat;
      Result.MinWebWidthMm := Qry.FieldByName('MIN_WEB_WIDTH_MM').AsFloat;
      Result.DefaultMarginMm := Qry.FieldByName('DEFAULT_MARGIN_MM').AsFloat;
      Result.PrintMethod := Qry.FieldByName('PRINT_METHOD').AsString;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
    end;
  finally
    Qry.Free;
  end;
end;

function TMachineRepository.GetByCode(const ACode: string): TMachine;
var
  Qry: TFDQuery;
begin
  Result := Default(TMachine);
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT ID, CODE, NAME, MAX_WEB_WIDTH_MM, MIN_WEB_WIDTH_MM, DEFAULT_MARGIN_MM, PRINT_METHOD, NOTES, IS_ACTIVE ' +
      'FROM MACHINE WHERE CODE = :CODE';
    Qry.ParamByName('CODE').AsString := Trim(ACode);
    Qry.Open;
    if not Qry.IsEmpty then
    begin
      Result.ID := Qry.FieldByName('ID').AsInteger;
      Result.Code := Qry.FieldByName('CODE').AsString;
      Result.Name := Qry.FieldByName('NAME').AsString;
      Result.MaxWebWidthMm := Qry.FieldByName('MAX_WEB_WIDTH_MM').AsFloat;
      Result.MinWebWidthMm := Qry.FieldByName('MIN_WEB_WIDTH_MM').AsFloat;
      Result.DefaultMarginMm := Qry.FieldByName('DEFAULT_MARGIN_MM').AsFloat;
      Result.PrintMethod := Qry.FieldByName('PRINT_METHOD').AsString;
      Result.Notes := Qry.FieldByName('NOTES').AsString;
      Result.IsActive := Qry.FieldByName('IS_ACTIVE').AsInteger = 1;
    end;
  finally
    Qry.Free;
  end;
end;

function TMachineRepository.Insert(const AMachine: TMachine): Integer;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'INSERT INTO MACHINE (CODE, NAME, MAX_WEB_WIDTH_MM, MIN_WEB_WIDTH_MM, DEFAULT_MARGIN_MM, PRINT_METHOD, NOTES, IS_ACTIVE) ' +
      'VALUES (:CODE, :NAME, :MAX_W, :MIN_W, :DEF_M, :PM, :NOTES, :IS_ACTIVE) ' +
      'RETURNING ID';
    Qry.ParamByName('CODE').AsString := Trim(AMachine.Code);
    Qry.ParamByName('NAME').AsString := Trim(AMachine.Name);
    Qry.ParamByName('MAX_W').AsFloat := AMachine.MaxWebWidthMm;
    Qry.ParamByName('MIN_W').AsFloat := AMachine.MinWebWidthMm;
    Qry.ParamByName('DEF_M').AsFloat := AMachine.DefaultMarginMm;
    Qry.ParamByName('PM').AsString := Trim(AMachine.PrintMethod);
    Qry.ParamByName('NOTES').AsString := Trim(AMachine.Notes);
    if AMachine.IsActive then
      Qry.ParamByName('IS_ACTIVE').AsInteger := 1
    else
      Qry.ParamByName('IS_ACTIVE').AsInteger := 0;
    Qry.Open;
    Result := Qry.Fields[0].AsInteger;
  finally
    Qry.Free;
  end;
end;

function TMachineRepository.Update(const AMachine: TMachine): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE MACHINE SET ' +
      '  CODE = :CODE, ' +
      '  NAME = :NAME, ' +
      '  MAX_WEB_WIDTH_MM = :MAX_W, ' +
      '  MIN_WEB_WIDTH_MM = :MIN_W, ' +
      '  DEFAULT_MARGIN_MM = :DEF_M, ' +
      '  PRINT_METHOD = :PM, ' +
      '  NOTES = :NOTES, ' +
      '  IS_ACTIVE = :IS_ACTIVE, ' +
      '  UPDATED_AT = CURRENT_TIMESTAMP ' +
      'WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AMachine.ID;
    Qry.ParamByName('CODE').AsString := Trim(AMachine.Code);
    Qry.ParamByName('NAME').AsString := Trim(AMachine.Name);
    Qry.ParamByName('MAX_W').AsFloat := AMachine.MaxWebWidthMm;
    Qry.ParamByName('MIN_W').AsFloat := AMachine.MinWebWidthMm;
    Qry.ParamByName('DEF_M').AsFloat := AMachine.DefaultMarginMm;
    Qry.ParamByName('PM').AsString := Trim(AMachine.PrintMethod);
    Qry.ParamByName('NOTES').AsString := Trim(AMachine.Notes);
    if AMachine.IsActive then
      Qry.ParamByName('IS_ACTIVE').AsInteger := 1
    else
      Qry.ParamByName('IS_ACTIVE').AsInteger := 0;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

function TMachineRepository.Delete(const AID: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'DELETE FROM MACHINE WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

{ -----------------------------------------------------------------------------
  TMachineCylinderRepository
----------------------------------------------------------------------------- }

function TMachineCylinderRepository.GetCylindersForMachine(const AMachineID: Integer): TList<Integer>;
var
  Qry: TFDQuery;
begin
  Result := TList<Integer>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT TEETH FROM MACHINE_CYLINDER WHERE MACHINE_ID = :MID ORDER BY TEETH ASC';
    Qry.ParamByName('MID').AsInteger := AMachineID;
    Qry.Open;
    while not Qry.Eof do
    begin
      Result.Add(Qry.Fields[0].AsInteger);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TMachineCylinderRepository.GetMachinesForCylinder(const ATeeth: Integer): TList<Integer>;
var
  Qry: TFDQuery;
begin
  Result := TList<Integer>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT MACHINE_ID FROM MACHINE_CYLINDER WHERE TEETH = :T ORDER BY MACHINE_ID ASC';
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.Open;
    while not Qry.Eof do
    begin
      Result.Add(Qry.Fields[0].AsInteger);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TMachineCylinderRepository.AssignCylinder(const AMachineID, ATeeth: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE OR INSERT INTO MACHINE_CYLINDER (MACHINE_ID, TEETH) VALUES (:M, :T) MATCHING (MACHINE_ID, TEETH)';
    Qry.ParamByName('M').AsInteger := AMachineID;
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.ExecSQL;
    Result := True;
  finally
    Qry.Free;
  end;
end;

function TMachineCylinderRepository.UnassignCylinder(const AMachineID, ATeeth: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'DELETE FROM MACHINE_CYLINDER WHERE MACHINE_ID = :M AND TEETH = :T';
    Qry.ParamByName('M').AsInteger := AMachineID;
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.ExecSQL;
    Result := Qry.RowsAffected > 0;
  finally
    Qry.Free;
  end;
end;

function TMachineCylinderRepository.IsAssigned(const AMachineID, ATeeth: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT COUNT(*) FROM MACHINE_CYLINDER WHERE MACHINE_ID = :M AND TEETH = :T';
    Qry.ParamByName('M').AsInteger := AMachineID;
    Qry.ParamByName('T').AsInteger := ATeeth;
    Qry.Open;
    Result := Qry.Fields[0].AsInteger > 0;
  finally
    Qry.Free;
  end;
end;

function TMachineCylinderRepository.SetAssignments(
  const AMachineID: Integer;
  const ATeethList: TArray<Integer>
): Boolean;
var
  Qry: TFDQuery;
  T: Integer;
begin
  Result := False;
  GetConn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      // Clear current assignments
      Qry.SQL.Text := 'DELETE FROM MACHINE_CYLINDER WHERE MACHINE_ID = :M';
      Qry.ParamByName('M').AsInteger := AMachineID;
      Qry.ExecSQL;

      // Insert new
      Qry.SQL.Text := 'INSERT INTO MACHINE_CYLINDER (MACHINE_ID, TEETH) VALUES (:M, :T)';
      for T in ATeethList do
      begin
        Qry.ParamByName('M').AsInteger := AMachineID;
        Qry.ParamByName('T').AsInteger := T;
        Qry.ExecSQL;
      end;
    finally
      Qry.Free;
    end;
    GetConn.Commit;
    Result := True;
  except
    GetConn.Rollback;
    raise;
  end;
end;

{ -----------------------------------------------------------------------------
  TAppSettingRepository
----------------------------------------------------------------------------- }

function TAppSettingRepository.GetAll: TList<TAppSetting>;
var
  Qry: TFDQuery;
  S: TAppSetting;
begin
  Result := TList<TAppSetting>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT SETTING_KEY, SETTING_VALUE, DESCRIPTION FROM APP_SETTING ORDER BY SETTING_KEY';
    Qry.Open;
    while not Qry.Eof do
    begin
      S := Default(TAppSetting);
      S.Key := Qry.FieldByName('SETTING_KEY').AsString;
      S.Value := Qry.FieldByName('SETTING_VALUE').AsString;
      S.Description := Qry.FieldByName('DESCRIPTION').AsString;
      Result.Add(S);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TAppSettingRepository.GetValue(const AKey, ADefault: string): string;
var
  Qry: TFDQuery;
begin
  Result := ADefault;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT SETTING_VALUE FROM APP_SETTING WHERE SETTING_KEY = :K';
    Qry.ParamByName('K').AsString := Trim(AKey);
    Qry.Open;
    if not Qry.IsEmpty then
      Result := Qry.Fields[0].AsString;
  finally
    Qry.Free;
  end;
end;

function TAppSettingRepository.GetInt(const AKey: string; const ADefault: Integer): Integer;
var
  ValStr: string;
begin
  ValStr := GetValue(AKey, '');
  if ValStr <> '' then
    Result := StrToIntDef(ValStr, ADefault)
  else
    Result := ADefault;
end;

function TAppSettingRepository.GetFloat(const AKey: string; const ADefault: Double): Double;
var
  ValStr: string;
begin
  ValStr := GetValue(AKey, '');
  if ValStr <> '' then
    Result := StrToFloatDef(ValStr, ADefault)
  else
    Result := ADefault;
end;

function TAppSettingRepository.SetValue(const AKey, AValue, ADescription: string): Boolean;
var
  Qry: TFDQuery;
begin
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'UPDATE OR INSERT INTO APP_SETTING (SETTING_KEY, SETTING_VALUE, DESCRIPTION) ' +
      'VALUES (:K, :V, :D) MATCHING (SETTING_KEY)';
    Qry.ParamByName('K').AsString := Trim(AKey);
    Qry.ParamByName('V').AsString := Trim(AValue);
    Qry.ParamByName('D').AsString := Trim(ADescription);
    Qry.ExecSQL;
    Result := True;
  finally
    Qry.Free;
  end;
end;

{ -----------------------------------------------------------------------------
  TDieRepository
----------------------------------------------------------------------------- }

function TDieRepository.MapFromQuery(Qry: TFDQuery): TDie;
begin
  Result := Default(TDie);
  Result.ID := Qry.FieldByName('ID').AsInteger;
  Result.SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
  Result.Description := Qry.FieldByName('DESCRIPTION').AsString;
  Result.InternalRef := Qry.FieldByName('INTERNAL_REF').AsString;
  Result.CustomerRef := Qry.FieldByName('CUSTOMER_REF').AsString;

  if not Qry.FieldByName('CUSTOMER_ID').IsNull then
    Result.CustomerID := Qry.FieldByName('CUSTOMER_ID').AsInteger
  else
    Result.CustomerID := 0;
  Result.CustomerName := Qry.FieldByName('CUSTOMER_NAME').AsString;

  if not Qry.FieldByName('MEDIA_ID').IsNull then
    Result.MediaID := Qry.FieldByName('MEDIA_ID').AsInteger
  else
    Result.MediaID := 0;
  Result.MediaName := Qry.FieldByName('MEDIA_NAME').AsString;

  Result.Teeth := Qry.FieldByName('TEETH').AsInteger;
  Result.PitchUm := Qry.FieldByName('PITCH_UM').AsInteger;
  if Result.PitchUm = 0 then
    Result.PitchUm := STANDARD_PITCH_UM;

  Result.RepeatMm := TeethToRepeatMm(Result.Teeth, Result.PitchUm);
  Result.RepeatInch := TeethToRepeatInch(Result.Teeth);
  Result.AroundSizeMm := Qry.FieldByName('AROUND_SIZE_MM').AsCurrency;
  Result.AcrossSizeMm := Qry.FieldByName('ACROSS_SIZE_MM').AsCurrency;
  Result.AroundUps := Qry.FieldByName('AROUND_UPS').AsInteger;
  Result.AcrossUps := Qry.FieldByName('ACROSS_UPS').AsInteger;
  Result.AroundGapMm := Qry.FieldByName('AROUND_GAP_MM').AsCurrency;
  Result.AcrossGapMm := Qry.FieldByName('ACROSS_GAP_MM').AsCurrency;
  Result.CornerRadiusMm := Qry.FieldByName('CORNER_RADIUS_MM').AsCurrency;
  Result.Shape := Qry.FieldByName('SHAPE').AsString;
  Result.CutType := Qry.FieldByName('CUT_TYPE').AsString;

  Result.StorageLocation := Qry.FieldByName('STORAGE_LOCATION').AsString;
  Result.StorageRack := Qry.FieldByName('STORAGE_RACK').AsString;
  Result.StorageShelf := Qry.FieldByName('STORAGE_SHELF').AsString;
  Result.StorageBin := Qry.FieldByName('STORAGE_BIN').AsString;

  Result.StatusCode := Qry.FieldByName('STATUS_CODE').AsString;
  Result.StatusName := Qry.FieldByName('STATUS_NAME').AsString;
  Result.BadgeColor := Qry.FieldByName('BADGE_COLOR').AsString;
  Result.OverrideReason := Qry.FieldByName('OVERRIDE_REASON').AsString;
  Result.GapPolicyStatus := Qry.FieldByName('GAP_POLICY_STATUS').AsString;

  if Qry.FindField('AROUND_GAP_UM') <> nil then
    Result.AroundGapUm := Qry.FieldByName('AROUND_GAP_UM').AsLargeInt
  else
    Result.AroundGapUm := MmToUm(Result.AroundGapMm);

  if Qry.FindField('GAP_STATUS') <> nil then
    Result.GapStatus := Qry.FieldByName('GAP_STATUS').AsString
  else
    Result.GapStatus := Result.GapPolicyStatus;

  if not Qry.FieldByName('PURCHASE_DATE').IsNull then
    Result.PurchaseDate := Qry.FieldByName('PURCHASE_DATE').AsDateTime
  else
    Result.PurchaseDate := 0;

  if not Qry.FieldByName('RECEIVED_DATE').IsNull then
    Result.ReceivedDate := Qry.FieldByName('RECEIVED_DATE').AsDateTime
  else
    Result.ReceivedDate := 0;

  Result.DieMaker := Qry.FieldByName('DIE_MAKER').AsString;
  Result.SupplierRef := Qry.FieldByName('SUPPLIER_REF').AsString;
  Result.TotalRunMetres := Qry.FieldByName('TOTAL_RUN_METRES').AsInteger;
  Result.Notes := Qry.FieldByName('NOTES').AsString;
  Result.Version := Qry.FieldByName('VERSION').AsInteger;
  Result.CreatedBy := Qry.FieldByName('CREATED_BY').AsString;
  Result.CreatedAt := Qry.FieldByName('CREATED_AT').AsDateTime;
  Result.UpdatedBy := Qry.FieldByName('UPDATED_BY').AsString;
  Result.UpdatedAt := Qry.FieldByName('UPDATED_AT').AsDateTime;
end;

function TDieRepository.GetAll: TList<TDie>;
var
  Qry: TFDQuery;
begin
  Result := TList<TDie>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT * FROM V_DIE_CATALOG ORDER BY SERIAL_NO ASC';
    Qry.Open;
    while not Qry.Eof do
    begin
      Result.Add(MapFromQuery(Qry));
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TDieRepository.GetByID(const AID: Integer): TDie;
var
  Qry: TFDQuery;
begin
  Result := Default(TDie);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT * FROM V_DIE_CATALOG WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if not Qry.IsEmpty then
      Result := MapFromQuery(Qry);
  finally
    Qry.Free;
  end;
end;

function TDieRepository.GetBySerial(const ASerialNo: string): TDie;
var
  Qry: TFDQuery;
begin
  Result := Default(TDie);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT * FROM V_DIE_CATALOG WHERE UPPER(SERIAL_NO) = :S';
    Qry.ParamByName('S').AsString := UpperCase(Trim(ASerialNo));
    Qry.Open;
    if not Qry.IsEmpty then
      Result := MapFromQuery(Qry);
  finally
    Qry.Free;
  end;
end;

function TDieRepository.Search(const AFilter: TDieSearchFilter): TList<TDie>;
var
  Qry: TFDQuery;
  Sql: string;
begin
  Result := TList<TDie>.Create;
  Qry := CreateQuery;
  try
    Sql := 'SELECT * FROM V_DIE_CATALOG WHERE (1 = 1) ';

    if Trim(AFilter.SearchText) <> '' then
    begin
      Sql := Sql +
        ' AND (UPPER(SERIAL_NO) LIKE :ST ' +
        '  OR UPPER(DESCRIPTION) LIKE :ST ' +
        '  OR UPPER(INTERNAL_REF) LIKE :ST ' +
        '  OR UPPER(CUSTOMER_REF) LIKE :ST ' +
        '  OR UPPER(CUSTOMER_NAME) LIKE :ST) ';
    end;

    if AFilter.CustomerID > 0 then
      Sql := Sql + ' AND (CUSTOMER_ID = :CUSTID) ';

    if AFilter.Teeth > 0 then
      Sql := Sql + ' AND (TEETH = :TEETH) ';

    if AFilter.MediaID > 0 then
      Sql := Sql + ' AND (MEDIA_ID = :MEDIAID) ';

    if Trim(AFilter.Shape) <> '' then
      Sql := Sql + ' AND (SHAPE = :SHAPE) ';

    if Trim(AFilter.StorageLocation) <> '' then
    begin
      Sql := Sql +
        ' AND (UPPER(STORAGE_LOCATION) LIKE :LOC ' +
        '  OR UPPER(STORAGE_RACK) LIKE :LOC ' +
        '  OR UPPER(STORAGE_SHELF) LIKE :LOC ' +
        '  OR UPPER(STORAGE_BIN) LIKE :LOC) ';
    end;

    if AFilter.OnlySub3mm then
      Sql := Sql + ' AND (AROUND_GAP_UM < (SELECT CAST(SETTING_VALUE AS BIGINT) FROM APP_SETTING WHERE SETTING_KEY = ''MIN_AROUND_GAP_UM'')) ';

    if AFilter.ActiveOnly then
      Sql := Sql + ' AND (STATUS_CODE IN (SELECT CODE FROM DIE_STATUS WHERE IS_USABLE = 1)) '
    else if Trim(AFilter.StatusCode) <> '' then
      Sql := Sql + ' AND (STATUS_CODE = :STATUS) '
    else if not AFilter.IncludeArchived then
      Sql := Sql + ' AND (STATUS_CODE <> ''ARCHIVED'') ';

    Sql := Sql + ' ORDER BY SERIAL_NO ASC';

    Qry.SQL.Text := Sql;

    if Trim(AFilter.SearchText) <> '' then
      Qry.ParamByName('ST').AsString := '%' + UpperCase(Trim(AFilter.SearchText)) + '%';
    if AFilter.CustomerID > 0 then
      Qry.ParamByName('CUSTID').AsInteger := AFilter.CustomerID;
    if AFilter.Teeth > 0 then
      Qry.ParamByName('TEETH').AsInteger := AFilter.Teeth;
    if AFilter.MediaID > 0 then
      Qry.ParamByName('MEDIAID').AsInteger := AFilter.MediaID;
    if (not AFilter.ActiveOnly) and (Trim(AFilter.StatusCode) <> '') then
      Qry.ParamByName('STATUS').AsString := Trim(AFilter.StatusCode);
    if Trim(AFilter.Shape) <> '' then
      Qry.ParamByName('SHAPE').AsString := Trim(AFilter.Shape);
    if Trim(AFilter.StorageLocation) <> '' then
      Qry.ParamByName('LOC').AsString := '%' + UpperCase(Trim(AFilter.StorageLocation)) + '%';

    Qry.Open;
    while not Qry.Eof do
    begin
      Result.Add(MapFromQuery(Qry));
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TDieRepository.Insert(var ADie: TDie): Integer;
var
  Qry: TFDQuery;
  Audit: TDieAuditEntry;
  Conn: TFDConnection;
  StartedTx: Boolean;
begin
  Result := 0;
  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      Qry.SQL.Text :=
        'INSERT INTO DIE (' +
        '  SERIAL_NO, DESCRIPTION, INTERNAL_REF, CUSTOMER_REF, ' +
        '  CUSTOMER_ID, MEDIA_ID, TEETH, PITCH_UM, ' +
        '  AROUND_SIZE_MM, ACROSS_SIZE_MM, AROUND_UPS, ACROSS_UPS, ' +
        '  ACROSS_GAP_MM, CORNER_RADIUS_MM, SHAPE, CUT_TYPE, ' +
        '  STORAGE_LOCATION, STORAGE_RACK, STORAGE_SHELF, STORAGE_BIN, ' +
        '  STATUS_CODE, OVERRIDE_REASON, PURCHASE_DATE, RECEIVED_DATE, ' +
        '  DIE_MAKER, SUPPLIER_REF, TOTAL_RUN_METRES, NOTES, ' +
        '  AROUND_GAP_UM, GAP_STATUS, ' +
        '  CREATED_BY, UPDATED_BY, VERSION' +
        ') VALUES (' +
        '  :SERIAL_NO, :DESCRIPTION, :INTERNAL_REF, :CUSTOMER_REF, ' +
        '  :CUSTOMER_ID, :MEDIA_ID, :TEETH, :PITCH_UM, ' +
        '  :AROUND_SIZE_MM, :ACROSS_SIZE_MM, :AROUND_UPS, :ACROSS_UPS, ' +
        '  :ACROSS_GAP_MM, :CORNER_RADIUS_MM, :SHAPE, :CUT_TYPE, ' +
        '  :STORAGE_LOCATION, :STORAGE_RACK, :STORAGE_SHELF, :STORAGE_BIN, ' +
        '  :STATUS_CODE, :OVERRIDE_REASON, :PURCHASE_DATE, :RECEIVED_DATE, ' +
        '  :DIE_MAKER, :SUPPLIER_REF, :TOTAL_RUN_METRES, :NOTES, ' +
        '  :AROUND_GAP_UM, :GAP_STATUS, ' +
        '  :CREATED_BY, :UPDATED_BY, 1' +
        ') RETURNING ID';

      Qry.ParamByName('SERIAL_NO').AsString := Trim(ADie.SerialNo);
      Qry.ParamByName('DESCRIPTION').AsString := Trim(ADie.Description);
      Qry.ParamByName('INTERNAL_REF').AsString := Trim(ADie.InternalRef);
      Qry.ParamByName('CUSTOMER_REF').AsString := Trim(ADie.CustomerRef);

      if ADie.CustomerID > 0 then
        Qry.ParamByName('CUSTOMER_ID').AsInteger := ADie.CustomerID
      else
        Qry.ParamByName('CUSTOMER_ID').Clear;

      if ADie.MediaID > 0 then
        Qry.ParamByName('MEDIA_ID').AsInteger := ADie.MediaID
      else
        Qry.ParamByName('MEDIA_ID').Clear;

      Qry.ParamByName('TEETH').AsInteger := ADie.Teeth;

      if ADie.PitchUm <= 0 then
        ADie.PitchUm := STANDARD_PITCH_UM;
      Qry.ParamByName('PITCH_UM').AsInteger := ADie.PitchUm;

      Qry.ParamByName('AROUND_SIZE_MM').AsCurrency := ADie.AroundSizeMm;
      Qry.ParamByName('ACROSS_SIZE_MM').AsCurrency := ADie.AcrossSizeMm;
      Qry.ParamByName('AROUND_UPS').AsInteger := ADie.AroundUps;
      Qry.ParamByName('ACROSS_UPS').AsInteger := ADie.AcrossUps;
      Qry.ParamByName('ACROSS_GAP_MM').AsCurrency := ADie.AcrossGapMm;
      Qry.ParamByName('CORNER_RADIUS_MM').AsCurrency := ADie.CornerRadiusMm;
      Qry.ParamByName('AROUND_GAP_UM').AsLargeInt := ADie.AroundGapUm;
      if ADie.GapStatus <> '' then
        Qry.ParamByName('GAP_STATUS').AsString := ADie.GapStatus
      else
        Qry.ParamByName('GAP_STATUS').AsString := 'APPROVED';
      Qry.ParamByName('SHAPE').AsString := Trim(ADie.Shape);
      if ADie.CutType <> '' then
        Qry.ParamByName('CUT_TYPE').AsString := Trim(ADie.CutType)
      else
        Qry.ParamByName('CUT_TYPE').AsString := 'ROTARY';

      Qry.ParamByName('STORAGE_LOCATION').AsString := Trim(ADie.StorageLocation);
      Qry.ParamByName('STORAGE_RACK').AsString := Trim(ADie.StorageRack);
      Qry.ParamByName('STORAGE_SHELF').AsString := Trim(ADie.StorageShelf);
      Qry.ParamByName('STORAGE_BIN').AsString := Trim(ADie.StorageBin);

      if Trim(ADie.StatusCode) <> '' then
        Qry.ParamByName('STATUS_CODE').AsString := Trim(ADie.StatusCode)
      else
        Qry.ParamByName('STATUS_CODE').AsString := 'ACTIVE';

      Qry.ParamByName('OVERRIDE_REASON').AsString := Trim(ADie.OverrideReason);

      if ADie.PurchaseDate > 0 then
        Qry.ParamByName('PURCHASE_DATE').AsDate := Trunc(ADie.PurchaseDate)
      else
        Qry.ParamByName('PURCHASE_DATE').Clear;

      if ADie.ReceivedDate > 0 then
        Qry.ParamByName('RECEIVED_DATE').AsDate := Trunc(ADie.ReceivedDate)
      else
        Qry.ParamByName('RECEIVED_DATE').Clear;

      Qry.ParamByName('DIE_MAKER').AsString := Trim(ADie.DieMaker);
      Qry.ParamByName('SUPPLIER_REF').AsString := Trim(ADie.SupplierRef);
      Qry.ParamByName('TOTAL_RUN_METRES').AsInteger := ADie.TotalRunMetres;
      Qry.ParamByName('NOTES').AsString := Trim(ADie.Notes);

      if (Trim(ADie.CreatedBy) <> '') and not SameText(Trim(ADie.CreatedBy), 'OPERATOR') then
        Qry.ParamByName('CREATED_BY').AsString := Trim(ADie.CreatedBy)
      else
        Qry.ParamByName('CREATED_BY').AsString := GetCurrentAppUser;

      if (Trim(ADie.UpdatedBy) <> '') and not SameText(Trim(ADie.UpdatedBy), 'OPERATOR') then
        Qry.ParamByName('UPDATED_BY').AsString := Trim(ADie.UpdatedBy)
      else
        Qry.ParamByName('UPDATED_BY').AsString := GetCurrentAppUser;

      Qry.Open;
      Result := Qry.Fields[0].AsInteger;
      ADie.ID := Result;
      ADie.Version := 1;
      Qry.Close;

      // Log Creation Audit Entry inside the same transaction
      Audit := TDieAuditEntry.CreateEntry(Result, 'CREATE', 'Die tooling registered', ADie.CreatedBy, ADie.SerialNo);
      Audit.OverrideReason := ADie.OverrideReason;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TDieRepository.Update(const ADie: TDie): Boolean;
var
  Qry, Previous, Current: TFDQuery;
  I: Integer;
  FieldName, OldValue, NewValue: string;
  Audit: TDieAuditEntry;
  Conn: TFDConnection;
  StartedTx: Boolean;
begin
  Result := False;
  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    Previous := CreateQuery;
    Current := CreateQuery;
    try
      Previous.SQL.Text := 'SELECT * FROM DIE WHERE ID = :ID';
      Previous.ParamByName('ID').AsInteger := ADie.ID;
      Previous.Open;
      Previous.FetchAll;

      Qry.SQL.Text :=
        'UPDATE DIE SET ' +
        '  SERIAL_NO = :SERIAL_NO, ' +
        '  DESCRIPTION = :DESCRIPTION, ' +
        '  INTERNAL_REF = :INTERNAL_REF, ' +
        '  CUSTOMER_REF = :CUSTOMER_REF, ' +
        '  CUSTOMER_ID = :CUSTOMER_ID, ' +
        '  MEDIA_ID = :MEDIA_ID, ' +
        '  TEETH = :TEETH, ' +
        '  PITCH_UM = :PITCH_UM, ' +
        '  AROUND_SIZE_MM = :AROUND_SIZE_MM, ' +
        '  ACROSS_SIZE_MM = :ACROSS_SIZE_MM, ' +
        '  AROUND_UPS = :AROUND_UPS, ' +
        '  ACROSS_UPS = :ACROSS_UPS, ' +
        '  ACROSS_GAP_MM = :ACROSS_GAP_MM, ' +
        '  CORNER_RADIUS_MM = :CORNER_RADIUS_MM, ' +
        '  AROUND_GAP_UM = :AROUND_GAP_UM, ' +
        '  GAP_STATUS = :GAP_STATUS, ' +
        '  SHAPE = :SHAPE, ' +
        '  CUT_TYPE = :CUT_TYPE, ' +
        '  STORAGE_LOCATION = :STORAGE_LOCATION, ' +
        '  STORAGE_RACK = :STORAGE_RACK, ' +
        '  STORAGE_SHELF = :STORAGE_SHELF, ' +
        '  STORAGE_BIN = :STORAGE_BIN, ' +
        '  STATUS_CODE = :STATUS_CODE, ' +
        '  OVERRIDE_REASON = :OVERRIDE_REASON, ' +
        '  PURCHASE_DATE = :PURCHASE_DATE, ' +
        '  RECEIVED_DATE = :RECEIVED_DATE, ' +
        '  DIE_MAKER = :DIE_MAKER, ' +
        '  SUPPLIER_REF = :SUPPLIER_REF, ' +
        '  TOTAL_RUN_METRES = :TOTAL_RUN_METRES, ' +
        '  NOTES = :NOTES, ' +
        '  UPDATED_BY = :UPDATED_BY, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :ORIG_VER';

      Qry.ParamByName('SERIAL_NO').AsString := Trim(ADie.SerialNo);
      Qry.ParamByName('DESCRIPTION').AsString := Trim(ADie.Description);
      Qry.ParamByName('INTERNAL_REF').AsString := Trim(ADie.InternalRef);
      Qry.ParamByName('CUSTOMER_REF').AsString := Trim(ADie.CustomerRef);

      if ADie.CustomerID > 0 then
        Qry.ParamByName('CUSTOMER_ID').AsInteger := ADie.CustomerID
      else
        Qry.ParamByName('CUSTOMER_ID').Clear;

      if ADie.MediaID > 0 then
        Qry.ParamByName('MEDIA_ID').AsInteger := ADie.MediaID
      else
        Qry.ParamByName('MEDIA_ID').Clear;

      Qry.ParamByName('TEETH').AsInteger := ADie.Teeth;

      if ADie.PitchUm <= 0 then
        Qry.ParamByName('PITCH_UM').AsInteger := STANDARD_PITCH_UM
      else
        Qry.ParamByName('PITCH_UM').AsInteger := ADie.PitchUm;

      Qry.ParamByName('AROUND_SIZE_MM').AsCurrency := ADie.AroundSizeMm;
      Qry.ParamByName('ACROSS_SIZE_MM').AsCurrency := ADie.AcrossSizeMm;
      Qry.ParamByName('AROUND_UPS').AsInteger := ADie.AroundUps;
      Qry.ParamByName('ACROSS_UPS').AsInteger := ADie.AcrossUps;
      Qry.ParamByName('ACROSS_GAP_MM').AsCurrency := ADie.AcrossGapMm;
      Qry.ParamByName('CORNER_RADIUS_MM').AsCurrency := ADie.CornerRadiusMm;
      Qry.ParamByName('AROUND_GAP_UM').AsLargeInt := ADie.AroundGapUm;
      if ADie.GapStatus <> '' then
        Qry.ParamByName('GAP_STATUS').AsString := ADie.GapStatus
      else
        Qry.ParamByName('GAP_STATUS').AsString := 'APPROVED';
      Qry.ParamByName('SHAPE').AsString := Trim(ADie.Shape);
      if ADie.CutType <> '' then
        Qry.ParamByName('CUT_TYPE').AsString := Trim(ADie.CutType)
      else
        Qry.ParamByName('CUT_TYPE').AsString := 'ROTARY';

      Qry.ParamByName('STORAGE_LOCATION').AsString := Trim(ADie.StorageLocation);
      Qry.ParamByName('STORAGE_RACK').AsString := Trim(ADie.StorageRack);
      Qry.ParamByName('STORAGE_SHELF').AsString := Trim(ADie.StorageShelf);
      Qry.ParamByName('STORAGE_BIN').AsString := Trim(ADie.StorageBin);
      Qry.ParamByName('STATUS_CODE').AsString := Trim(ADie.StatusCode);
      Qry.ParamByName('OVERRIDE_REASON').AsString := Trim(ADie.OverrideReason);

      if ADie.PurchaseDate > 0 then
        Qry.ParamByName('PURCHASE_DATE').AsDate := Trunc(ADie.PurchaseDate)
      else
        Qry.ParamByName('PURCHASE_DATE').Clear;

      if ADie.ReceivedDate > 0 then
        Qry.ParamByName('RECEIVED_DATE').AsDate := Trunc(ADie.ReceivedDate)
      else
        Qry.ParamByName('RECEIVED_DATE').Clear;

      Qry.ParamByName('DIE_MAKER').AsString := Trim(ADie.DieMaker);
      Qry.ParamByName('SUPPLIER_REF').AsString := Trim(ADie.SupplierRef);
      Qry.ParamByName('TOTAL_RUN_METRES').AsInteger := ADie.TotalRunMetres;
      Qry.ParamByName('NOTES').AsString := Trim(ADie.Notes);

      if (Trim(ADie.UpdatedBy) <> '') and not SameText(Trim(ADie.UpdatedBy), 'OPERATOR') then
        Qry.ParamByName('UPDATED_BY').AsString := Trim(ADie.UpdatedBy)
      else
        Qry.ParamByName('UPDATED_BY').AsString := GetCurrentAppUser;

      Qry.ParamByName('ID').AsInteger := ADie.ID;
      Qry.ParamByName('ORIG_VER').AsInteger := ADie.Version;

      Qry.ExecSQL;
      Result := (Qry.RowsAffected > 0);

      if not Result then
      begin
        if StartedTx then
          Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before saving.'
        );
      end;

      Current.SQL.Text := 'SELECT * FROM DIE WHERE ID = :ID';
      Current.ParamByName('ID').AsInteger := ADie.ID;
      Current.Open;
      for I := 0 to Previous.FieldCount - 1 do
      begin
        FieldName := Previous.Fields[I].FieldName;
        if (Qry.FindParam(FieldName) = nil) or SameText(FieldName, 'ID')
          or SameText(FieldName, 'UPDATED_BY') then Continue;
        OldValue := Previous.Fields[I].AsString;
        NewValue := Current.FieldByName(FieldName).AsString;
        if (OldValue = NewValue) and
          (Previous.Fields[I].IsNull = Current.FieldByName(FieldName).IsNull) then Continue;
        if SameText(FieldName, 'STATUS_CODE') then
          Audit := TDieAuditEntry.CreateEntry(ADie.ID, 'STATUS_CHANGE', 'Status changed', ADie.UpdatedBy, ADie.SerialNo)
        else
          Audit := TDieAuditEntry.CreateEntry(ADie.ID, 'UPDATE', FieldName + ' changed', ADie.UpdatedBy, ADie.SerialNo);
        Audit.FieldName := FieldName;
        Audit.OldValue := OldValue;
        Audit.NewValue := NewValue;
        Audit.OverrideReason := ADie.OverrideReason;
        AddAuditEntry(Audit);
      end;

      if StartedTx then
        Conn.Commit;
    finally
      Current.Free;
      Previous.Free;
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TDieRepository.Delete(const AID: Integer): Boolean;
var
  RefusalReason: string;
begin
  if not CanPermanentlyDelete(AID, RefusalReason) then
    raise EDieVixValidationException.Create(
      'Cannot delete die record: ' + RefusalReason + ' Use Archive operation instead.'
    );
  Result := PermanentlyDelete(AID);
end;

function TDieRepository.CanPermanentlyDelete(const AID: Integer; out ARefusalReason: string): Boolean;
var
  Qry: TFDQuery;
  StagingCount, RunMetres, ImportAuditCount: Integer;
  Serial: string;
begin
  ARefusalReason := '';
  Result := False;
  Qry := CreateQuery;
  try
    // 1. Verify die exists
    Qry.SQL.Text := 'SELECT SERIAL_NO, STATUS_CODE, COALESCE(TOTAL_RUN_METRES, 0) AS RUN_M FROM DIE WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if Qry.IsEmpty then
    begin
      ARefusalReason := 'Die tooling record does not exist.';
      Exit;
    end;
    Serial := Qry.FieldByName('SERIAL_NO').AsString;
    RunMetres := Qry.FieldByName('RUN_M').AsInteger;
    if (RunMetres > 0) or SameText(Qry.FieldByName('STATUS_CODE').AsString, 'IN_USE') then
    begin
      ARefusalReason := 'Die has production usage or is IN_USE. Archive instead.';
      Exit;
    end;
    Qry.Close;

    // 2. Check historical staging import dependency
    Qry.SQL.Text := 'SELECT COUNT(*) FROM STAGING_LEGACY_KEYLINE WHERE CLEANED_DIE_ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    StagingCount := Qry.Fields[0].AsInteger;
    Qry.Close;

    if StagingCount > 0 then
    begin
      ARefusalReason := Format(
        'Die "%s" is linked to %d historical legacy staging import record(s) in STAGING_LEGACY_KEYLINE. ' +
        'Archiving is required to preserve import provenance and relational integrity.',
        [Serial, StagingCount]
      );
      Exit;
    end;

    // 3. Check legacy import audit history
    Qry.SQL.Text := 'SELECT COUNT(*) FROM DIE_AUDIT_LOG WHERE DIE_ID = :ID AND ACTION = ''LEGACY_IMPORT''';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    ImportAuditCount := Qry.Fields[0].AsInteger;
    Qry.Close;

    if ImportAuditCount > 0 then
    begin
      ARefusalReason := Format(
        'Die "%s" originated from a historical legacy import. ' +
        'Archiving is required to preserve historical audit trail.',
        [Serial]
      );
      Exit;
    end;

    // Safe to delete (unreferenced disposable record)
    Result := True;
  finally
    Qry.Free;
  end;
end;

function TDieRepository.PermanentlyDelete(const AID: Integer): Boolean;
var
  Qry: TFDQuery;
  Conn: TFDConnection;
  SerialNo: string;
  RefusalReason: string;
  StartedTx: Boolean;
begin
  Result := False;
  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    if not CanPermanentlyDelete(AID, RefusalReason) then
      raise EDieVixValidationException.Create(RefusalReason);
    Qry := CreateQuery;
    try
      // 1. Fetch serial number before deleting die
      SerialNo := '';
      Qry.SQL.Text := 'SELECT SERIAL_NO FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if not Qry.IsEmpty then
        SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      // 2. Write one new audit row recording the permanent delete action, serial number, and DIE_ID.
      // Truncate any text safely to the column limits (500 chars for DETAILS, 50 chars for CHANGED_BY).
      Qry.SQL.Text :=
        'INSERT INTO DIE_AUDIT_LOG (DIE_ID, DIE_SERIAL_NO, ACTION, CHANGED_BY, DETAILS, CHANGED_AT) ' +
        'VALUES (:DIE_ID, :SERIAL_NO, ''PERMANENT_DELETE'', :CHANGED_BY, :DETAILS, CURRENT_TIMESTAMP)';
      Qry.ParamByName('DIE_ID').AsInteger := AID;
      if SerialNo <> '' then
        Qry.ParamByName('SERIAL_NO').AsString := SerialNo
      else
        Qry.ParamByName('SERIAL_NO').Clear;
      Qry.ParamByName('CHANGED_BY').AsString := Copy(GetCurrentAppUser, 1, 50);
      Qry.ParamByName('DETAILS').AsString := Copy('Die ID ' + IntToStr(AID) + ' (Serial: ' + SerialNo + ') permanently deleted', 1, 500);
      Qry.ExecSQL;

      // 3. Delete from DIE table (FK was dropped in V007; previous audit rows remain completely untouched with original DIE_ID)
      Qry.SQL.Text := 'DELETE FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ExecSQL;
      Result := (Qry.RowsAffected > 0);

      if StartedTx then
        Conn.Commit;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TDieRepository.Archive(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer): Boolean;
var
  Qry: TFDQuery;
  OldStatus: string;
  OldVersion: Integer;
  SerialNo: string;
  Audit: TDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      // 1. Fetch current status, version, and serial number
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STATUS_CODE, VERSION, SERIAL_NO FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldStatus := Qry.FieldByName('STATUS_CODE').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before archiving.'
        );
      end;

      if SameText(OldStatus, 'ARCHIVED') then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;

      // 2. Perform optimistic update
      Qry.SQL.Text :=
        'UPDATE DIE SET ' +
        '  STATUS_CODE = ''ARCHIVED'', ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :EXP_VER';
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('EXP_VER').AsInteger := OldVersion;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before archiving.'
        );
      end;

      // 3. Record audit entry
      Audit := TDieAuditEntry.CreateEntry(AID, 'ARCHIVE', 'Tooling archived: ' + AReason, EffectiveUser, SerialNo);
      Audit.FieldName := 'STATUS_CODE';
      Audit.OldValue := OldStatus;
      Audit.NewValue := 'ARCHIVED';
      Audit.OverrideReason := AReason;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
      Result := True;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
      begin
        if StartedTx then
          Conn.Rollback;
        var ConcurEx := TranslateDBException(E);
        if ConcurEx <> nil then
          raise ConcurEx
        else
          raise;
      end;
  end;
end;

function TDieRepository.Restore(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer): Boolean;
var
  Qry: TFDQuery;
  OldStatus: string;
  OldVersion: Integer;
  SerialNo: string;
  Audit: TDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      // 1. Fetch current status, version, and serial number
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STATUS_CODE, VERSION, SERIAL_NO FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldStatus := Qry.FieldByName('STATUS_CODE').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before restoring.'
        );
      end;

      if not SameText(OldStatus, 'ARCHIVED') then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;

      // 2. Perform optimistic update restoring to ACTIVE
      Qry.SQL.Text :=
        'UPDATE DIE SET ' +
        '  STATUS_CODE = ''ACTIVE'', ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :EXP_VER';
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('EXP_VER').AsInteger := OldVersion;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before restoring.'
        );
      end;

      // 3. Record audit entry
      if Trim(AReason) <> '' then
        Audit := TDieAuditEntry.CreateEntry(AID, 'RESTORE', 'Tooling restored: ' + AReason, EffectiveUser, SerialNo)
      else
        Audit := TDieAuditEntry.CreateEntry(AID, 'RESTORE', 'Tooling restored to active register', EffectiveUser, SerialNo);
      Audit.FieldName := 'STATUS_CODE';
      Audit.OldValue := 'ARCHIVED';
      Audit.NewValue := 'ACTIVE';
      Audit.OverrideReason := AReason;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
      Result := True;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TDieRepository.SerialExists(const ASerialNo: string; const AExcludeID: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Result := False;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT COUNT(*) FROM DIE WHERE UPPER(SERIAL_NO) = :S AND (:EX_ID = 0 OR ID <> :EX_ID)';
    Qry.ParamByName('S').AsString := UpperCase(Trim(ASerialNo));
    Qry.ParamByName('EX_ID').AsInteger := AExcludeID;
    Qry.Open;
    Result := (Qry.Fields[0].AsInteger > 0);
  finally
    Qry.Free;
  end;
end;

function TDieRepository.ChangeStatus(
  const AID: Integer;
  const ANewStatusCode, AReason, AUser: string;
  const AExpectedVersion: Integer
): Boolean;
var
  Qry: TFDQuery;
  OldStatus: string;
  OldVersion: Integer;
  SerialNo: string;
  Audit: TDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  if SameText(Trim(ANewStatusCode), 'ARCHIVED') then
    raise EDieVixValidationException.Create(
      'Status "ARCHIVED" cannot be set via ChangeStatus. Use ArchiveDie instead.'
    );

  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      // 1. Verify status code exists in DIE_STATUS
      Qry.SQL.Text := 'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = :CODE';
      Qry.ParamByName('CODE').AsString := Trim(ANewStatusCode);
      Qry.Open;
      if Qry.Fields[0].AsInteger = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixValidationException.Create(
          Format('Status code "%s" does not exist in DIE_STATUS.', [Trim(ANewStatusCode)])
        );
      end;
      Qry.Close;

      // 2. Get old status, version and serial number
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STATUS_CODE, VERSION, SERIAL_NO FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldStatus := Qry.FieldByName('STATUS_CODE').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before changing status.'
        );
      end;

      // 3. Update status with optimistic concurrency check
      Qry.SQL.Text :=
        'UPDATE DIE SET ' +
        '  STATUS_CODE = :NEW_STATUS, ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :EXP_VER';
      Qry.ParamByName('NEW_STATUS').AsString := Trim(ANewStatusCode);
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('EXP_VER').AsInteger := OldVersion;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before changing status.'
        );
      end;

      Audit := TDieAuditEntry.CreateEntry(AID, 'STATUS_CHANGE', 'Status changed from ' + OldStatus + ' to ' + ANewStatusCode, EffectiveUser, SerialNo);
      Audit.FieldName := 'STATUS_CODE';
      Audit.OldValue := OldStatus;
      Audit.NewValue := ANewStatusCode;
      Audit.OverrideReason := AReason;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
      Result := True;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TDieRepository.UpdateLocation(
  const AID: Integer;
  const ARack, AShelf, ABin, ANotes, AUser: string;
  const AExpectedVersion: Integer
): Boolean;
var
  Qry: TFDQuery;
  OldLoc: string;
  OldVersion: Integer;
  NewLoc: string;
  SerialNo: string;
  Audit: TDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  NewLoc := Format('Rack %s, Shelf %s, Bin %s', [Trim(ARack), Trim(AShelf), Trim(ABin)]);

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STORAGE_LOCATION, VERSION, SERIAL_NO FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldLoc := Qry.FieldByName('STORAGE_LOCATION').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before updating location.'
        );
      end;

      Qry.SQL.Text :=
        'UPDATE DIE SET ' +
        '  STORAGE_RACK = :RACK, ' +
        '  STORAGE_SHELF = :SHELF, ' +
        '  STORAGE_BIN = :BIN, ' +
        '  STORAGE_LOCATION = :LOC, ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :EXP_VER';
      Qry.ParamByName('RACK').AsString := Trim(ARack);
      Qry.ParamByName('SHELF').AsString := Trim(AShelf);
      Qry.ParamByName('BIN').AsString := Trim(ABin);
      Qry.ParamByName('LOC').AsString := NewLoc;
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('EXP_VER').AsInteger := OldVersion;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before updating location.'
        );
      end;

      Audit := TDieAuditEntry.CreateEntry(AID, 'LOCATION_CHANGE', 'Storage location moved to ' + NewLoc, EffectiveUser, SerialNo);
      Audit.FieldName := 'STORAGE_LOCATION';
      Audit.OldValue := OldLoc;
      Audit.NewValue := NewLoc;
      Audit.Details := ANotes;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
      Result := True;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TDieRepository.FindSimilarDies(
  const ATeeth: Integer;
  const AAroundSizeMm, AAcrossSizeMm: Double;
  const AAroundUps, AAcrossUps: Integer;
  const AShape: string;
  const AToleranceMm: Double;
  const AExcludeID: Integer
): TList<TSimilarDieResult>;
var
  Qry: TFDQuery;
  Item: TSimilarDieResult;
  AroundDiff, AcrossDiff: Double;
begin
  Result := TList<TSimilarDieResult>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT * FROM V_DIE_CATALOG ' +
      'WHERE TEETH = :TEETH ' +
      '  AND SHAPE = :SHAPE ' +
      '  AND STATUS_CODE NOT IN (''ARCHIVED'', ''SCRAPPED'') ' +
      '  AND ABS(AROUND_SIZE_MM - :AROUND) <= :TOL ' +
      '  AND ABS(ACROSS_SIZE_MM - :ACROSS) <= :TOL ' +
      '  AND (:EX_ID = 0 OR ID <> :EX_ID) ' +
      'ORDER BY (ABS(AROUND_SIZE_MM - :AROUND) + ABS(ACROSS_SIZE_MM - :ACROSS)) ASC';

    Qry.ParamByName('TEETH').AsInteger := ATeeth;
    Qry.ParamByName('SHAPE').AsString := Trim(AShape);
    Qry.ParamByName('AROUND').AsFloat := AAroundSizeMm;
    Qry.ParamByName('ACROSS').AsFloat := AAcrossSizeMm;
    Qry.ParamByName('TOL').AsFloat := AToleranceMm;
    Qry.ParamByName('EX_ID').AsInteger := AExcludeID;

    Qry.Open;
    while not Qry.Eof do
    begin
      Item.Die := MapFromQuery(Qry);
      AroundDiff := Abs(Item.Die.AroundSizeMm - AAroundSizeMm);
      AcrossDiff := Abs(Item.Die.AcrossSizeMm - AAcrossSizeMm);
      Item.AroundDiffMm := AroundDiff;
      Item.AcrossDiffMm := AcrossDiff;

      if (AroundDiff < 0.001) and (AcrossDiff < 0.001) and
         (Item.Die.AroundUps = AAroundUps) and (Item.Die.AcrossUps = AAcrossUps) then
      begin
        Item.MatchType := smtExact;
        Item.MatchDescription := 'Exact geometry match';
      end
      else if (Item.Die.AroundUps = AAroundUps) and (Item.Die.AcrossUps = AAcrossUps) then
      begin
        Item.MatchType := smtReusableAlternative;
        Item.MatchDescription := Format('Compatible ups; diff around %0.2fmm, across %0.2fmm', [AroundDiff, AcrossDiff]);
      end
      else
      begin
        Item.MatchType := smtIncompatible;
        Item.MatchDescription := Format('Ups mismatch: existing %dx%d (requested %dx%d)', [Item.Die.AroundUps, Item.Die.AcrossUps, AAroundUps, AAcrossUps]);
      end;

      Result.Add(Item);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TDieRepository.GetAuditLog(const ADieID: Integer): TList<TDieAuditEntry>;
var
  Qry: TFDQuery;
  Entry: TDieAuditEntry;
  Serial: string;
  Det: string;
  P, P2: Integer;
  S: string;
begin
  Result := TList<TDieAuditEntry>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT A.*, D.SERIAL_NO AS DIE_TABLE_SERIAL_NO ' +
      'FROM DIE_AUDIT_LOG A ' +
      'LEFT JOIN DIE D ON D.ID = A.DIE_ID ' +
      'WHERE A.DIE_ID = :ID ORDER BY A.CHANGED_AT DESC, A.ID DESC';
    Qry.ParamByName('ID').AsInteger := ADieID;
    Qry.Open;
    while not Qry.Eof do
    begin
      Entry := Default(TDieAuditEntry);
      Entry.ID := Qry.FieldByName('ID').AsInteger;
      Entry.DieID := Qry.FieldByName('DIE_ID').AsInteger;

      // Primary: read dedicated DIE_SERIAL_NO column directly
      Serial := Qry.FieldByName('DIE_SERIAL_NO').AsString;
      if Serial = '' then
        Serial := Qry.FieldByName('DIE_TABLE_SERIAL_NO').AsString;
      if Serial = '' then
      begin
        // Legacy fallback: parse DETAILS for old rows created before V008 with no DIE_SERIAL_NO
        Det := Qry.FieldByName('DETAILS').AsString;
        P := Pos('Serial: ', Det);
        if P > 0 then
        begin
          S := Copy(Det, P + 8, MaxInt);
          P2 := Pos(')', S);
          if P2 > 0 then
            Serial := Trim(Copy(S, 1, P2 - 1))
          else
          begin
            P2 := Pos(' ', S);
            if P2 > 0 then
              Serial := Trim(Copy(S, 1, P2 - 1))
            else
              Serial := Trim(S);
          end;
        end;
      end;
      Entry.SerialNumber := Serial;

      Entry.Action := Qry.FieldByName('ACTION').AsString;
      Entry.FieldName := Qry.FieldByName('FIELD_NAME').AsString;
      Entry.OldValue := Qry.FieldByName('OLD_VALUE').AsString;
      Entry.NewValue := Qry.FieldByName('NEW_VALUE').AsString;
      Entry.OverrideReason := Qry.FieldByName('OVERRIDE_REASON').AsString;
      Entry.Details := Qry.FieldByName('DETAILS').AsString;
      Entry.ChangedBy := Qry.FieldByName('CHANGED_BY').AsString;
      Entry.ChangedAt := Qry.FieldByName('CHANGED_AT').AsDateTime;
      Result.Add(Entry);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TDieRepository.AddAuditEntry(const AEntry: TDieAuditEntry): Boolean;
var
  Qry: TFDQuery;
  ResolvedSerial: string;
begin
  Qry := CreateQuery;
  try
    ResolvedSerial := Trim(AEntry.SerialNumber);
    if (ResolvedSerial = '') and (AEntry.DieID > 0) then
    begin
      Qry.SQL.Text := 'SELECT SERIAL_NO FROM DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AEntry.DieID;
      Qry.Open;
      if not Qry.IsEmpty then
        ResolvedSerial := Qry.Fields[0].AsString;
      Qry.Close;
    end;

    Qry.SQL.Text :=
      'INSERT INTO DIE_AUDIT_LOG (' +
      '  DIE_ID, DIE_SERIAL_NO, ACTION, FIELD_NAME, OLD_VALUE, NEW_VALUE, OVERRIDE_REASON, DETAILS, CHANGED_BY, CHANGED_AT' +
      ') VALUES (' +
      '  :DIE_ID, :SERIAL_NO, :ACTION, :FIELD_NAME, :OLD_VALUE, :NEW_VALUE, :OVERRIDE_REASON, :DETAILS, :CHANGED_BY, CURRENT_TIMESTAMP' +
      ')';
    Qry.ParamByName('DIE_ID').AsInteger := AEntry.DieID;
    if ResolvedSerial <> '' then
      Qry.ParamByName('SERIAL_NO').AsString := ResolvedSerial
    else
      Qry.ParamByName('SERIAL_NO').Clear;
    Qry.ParamByName('ACTION').AsString := Trim(AEntry.Action);
    Qry.ParamByName('FIELD_NAME').AsString := Trim(AEntry.FieldName);
    Qry.ParamByName('OLD_VALUE').AsString := Trim(AEntry.OldValue);
    Qry.ParamByName('NEW_VALUE').AsString := Trim(AEntry.NewValue);
    Qry.ParamByName('OVERRIDE_REASON').AsString := Trim(AEntry.OverrideReason);
    Qry.ParamByName('DETAILS').AsString := Trim(AEntry.Details);
    if (Trim(AEntry.ChangedBy) <> '') and not SameText(Trim(AEntry.ChangedBy), 'OPERATOR') then
      Qry.ParamByName('CHANGED_BY').AsString := Trim(AEntry.ChangedBy)
    else
      Qry.ParamByName('CHANGED_BY').AsString := GetCurrentAppUser;

    Qry.ExecSQL;
    Result := True;
  finally
    Qry.Free;
  end;
end;

function TDieRepository.SmartSearchDies(
  const AFilter: TSmartDieSizeFilter;
  out ATotalCount: Integer
): TList<TSmartDieSearchResult>;
var
  Qry: TFDQuery;
  Sql: string;
  TargetAroundUm, TargetAcrossUm, TolUm: Int64;
  MinAroundMm, MaxAroundMm: Double;
  MinAcrossMm, MaxAcrossMm: Double;
  Die: TDie;
  DieAroundUm, DieAcrossUm: Int64;
  DiffAroundUm, DiffAcrossUm: Int64;
  AbsAroundUm, AbsAcrossUm: Int64;
  MatchClass: TSmartDieMatchClass;
  MatchClassName: string;
  ReusabilityNote: string;
  Item: TSmartDieSearchResult;
  Candidates: TList<TSmartDieSearchResult>;
  I, StartIdx, EndIdx: Integer;
begin
  Result := TList<TSmartDieSearchResult>.Create;
  ATotalCount := 0;

  TargetAroundUm := MmToUm(AFilter.TargetAroundMm);
  TargetAcrossUm := MmToUm(AFilter.TargetAcrossMm);
  TolUm := MmToUm(AFilter.ToleranceMm);
  if TolUm <= 0 then
    TolUm := 2000;

  MinAroundMm := (TargetAroundUm - TolUm) / 1000.0;
  MaxAroundMm := (TargetAroundUm + TolUm) / 1000.0;
  MinAcrossMm := (TargetAcrossUm - TolUm) / 1000.0;
  MaxAcrossMm := (TargetAcrossUm + TolUm) / 1000.0;

  Candidates := TList<TSmartDieSearchResult>.Create;
  Qry := CreateQuery;
  try
    Sql := 'SELECT * FROM V_DIE_CATALOG ' +
           'WHERE (AROUND_SIZE_MM >= :MIN_AROUND AND AROUND_SIZE_MM <= :MAX_AROUND) ';

    if not AFilter.IncludeSlitting then
      Sql := Sql + ' AND (ACROSS_SIZE_MM >= :MIN_ACROSS AND ACROSS_SIZE_MM <= :MAX_ACROSS) '
    else
      Sql := Sql + ' AND (ACROSS_SIZE_MM >= :MIN_ACROSS) ';

    if AFilter.Teeth > 0 then
      Sql := Sql + ' AND (TEETH = :TEETH) ';

    if AFilter.MachineID > 0 then
      Sql := Sql + ' AND (TEETH IN (SELECT TEETH FROM MACHINE_CYLINDER WHERE MACHINE_ID = :MACH_ID)) ';

    if AFilter.ActiveOnly then
      Sql := Sql + ' AND (STATUS_CODE IN (SELECT CODE FROM DIE_STATUS WHERE IS_USABLE = 1)) '
    else if Trim(AFilter.StatusCode) <> '' then
      Sql := Sql + ' AND (STATUS_CODE = :STATUS_CODE) '
    else if not AFilter.IncludeArchived then
      Sql := Sql + ' AND (STATUS_CODE <> ''ARCHIVED'') ';

    if Trim(AFilter.Shape) <> '' then
      Sql := Sql + ' AND (UPPER(SHAPE) = :SHAPE) ';

    if Trim(AFilter.CutType) <> '' then
      Sql := Sql + ' AND (UPPER(CUT_TYPE) = :CUT_TYPE) ';

    if AFilter.CornerRadiusMm >= 0 then
      Sql := Sql + ' AND (ABS(CORNER_RADIUS_MM - :CR_TARGET) <= :CR_TOL) ';

    Qry.SQL.Text := Sql;

    Qry.ParamByName('MIN_AROUND').AsFloat := MinAroundMm;
    Qry.ParamByName('MAX_AROUND').AsFloat := MaxAroundMm;
    Qry.ParamByName('MIN_ACROSS').AsFloat := MinAcrossMm;
    if not AFilter.IncludeSlitting then
      Qry.ParamByName('MAX_ACROSS').AsFloat := MaxAcrossMm;

    if AFilter.Teeth > 0 then
      Qry.ParamByName('TEETH').AsInteger := AFilter.Teeth;

    if AFilter.MachineID > 0 then
      Qry.ParamByName('MACH_ID').AsInteger := AFilter.MachineID;

    if (not AFilter.ActiveOnly) and (Trim(AFilter.StatusCode) <> '') then
      Qry.ParamByName('STATUS_CODE').AsString := Trim(AFilter.StatusCode);

    if Trim(AFilter.Shape) <> '' then
      Qry.ParamByName('SHAPE').AsString := UpperCase(Trim(AFilter.Shape));

    if Trim(AFilter.CutType) <> '' then
      Qry.ParamByName('CUT_TYPE').AsString := UpperCase(Trim(AFilter.CutType));

    if AFilter.CornerRadiusMm >= 0 then
    begin
      Qry.ParamByName('CR_TARGET').AsFloat := AFilter.CornerRadiusMm;
      Qry.ParamByName('CR_TOL').AsFloat := AFilter.CornerRadiusTolMm;
    end;

    Qry.Open;
    while not Qry.Eof do
    begin
      Die := MapFromQuery(Qry);
      DieAroundUm := MmToUm(Die.AroundSizeMm);
      DieAcrossUm := MmToUm(Die.AcrossSizeMm);
      DiffAroundUm := DieAroundUm - TargetAroundUm;
      DiffAcrossUm := DieAcrossUm - TargetAcrossUm;
      AbsAroundUm := Abs(DiffAroundUm);
      AbsAcrossUm := Abs(DiffAcrossUm);

      if AbsAroundUm <= TolUm then
      begin
        if (AbsAroundUm = 0) and (AbsAcrossUm = 0) then
        begin
          MatchClass := sdmExactMatch;
          MatchClassName := '1. Exact Dimension Match';
          ReusabilityNote := 'Exact label size match. Geometrical match only - verify web layout, machine clearance & cavity gap before production.';
        end
        else if (AbsAroundUm <= 1000) and (AbsAcrossUm <= 1000) then
        begin
          MatchClass := sdmNearMatchTier1;
          MatchClassName := '2. Near Match (Within '#177'1.0mm)';
          ReusabilityNote := 'Near label size within '#177'1.0mm. Geometrical candidate - customer artwork & dimensional approval required.';
        end
        else if (AbsAroundUm <= TolUm) and (AbsAcrossUm <= TolUm) then
        begin
          MatchClass := sdmNearMatchTier2;
          MatchClassName := Format('3. Near Match (Within '#177'%0.1fmm)', [AFilter.ToleranceMm]);
          ReusabilityNote := Format('Near dimensions within '#177'%0.1fmm tolerance. Customer dimensional approval & keyline sign-off required.', [AFilter.ToleranceMm]);
        end
        else if AFilter.IncludeSlitting and (DieAcrossUm >= TargetAcrossUm) then
        begin
          MatchClass := sdmSlittingCandidate;
          MatchClassName := '4. Slitting Candidate (Review Required)';
          ReusabilityNote := 'Across width or lane count differs - REVIEW REQUIRED: A larger Across Size is not sufficient proof of compatibility; inspect actual lane and cut geometry before marking reusable.';
        end
        else
          MatchClass := sdmExcluded;

        if MatchClass <> sdmExcluded then
        begin
          Item := Default(TSmartDieSearchResult);
          Item.Die := Die;
          Item.AroundDiffUm := DiffAroundUm;
          Item.AcrossDiffUm := DiffAcrossUm;
          Item.AbsAroundDiffUm := AbsAroundUm;
          Item.AbsAcrossDiffUm := AbsAcrossUm;
          Item.AroundDiffMm := DiffAroundUm / 1000.0;
          Item.AcrossDiffMm := DiffAcrossUm / 1000.0;
          Item.MatchClass := MatchClass;
          Item.MatchClassName := MatchClassName;
          Item.ReusabilityNote := ReusabilityNote;
          Candidates.Add(Item);
        end;
      end;

      Qry.Next;
    end;

    // Sort order: MatchClass ASC, Around proximity ASC, Across proximity ASC, Teeth, SerialNo
    Candidates.Sort(TComparer<TSmartDieSearchResult>.Construct(
      function(const Left, Right: TSmartDieSearchResult): Integer
      begin
        if Left.MatchClass <> Right.MatchClass then
          Exit(Ord(Left.MatchClass) - Ord(Right.MatchClass));

        if Left.AbsAroundDiffUm <> Right.AbsAroundDiffUm then
          Exit(TComparer<Int64>.Default.Compare(Left.AbsAroundDiffUm, Right.AbsAroundDiffUm));

        if Left.AbsAcrossDiffUm <> Right.AbsAcrossDiffUm then
          Exit(TComparer<Int64>.Default.Compare(Left.AbsAcrossDiffUm, Right.AbsAcrossDiffUm));

        if Left.Die.Teeth <> Right.Die.Teeth then
          Exit(Left.Die.Teeth - Right.Die.Teeth);

        Result := CompareStr(Left.Die.SerialNo, Right.Die.SerialNo);
      end
    ));

    ATotalCount := Candidates.Count;

    if (AFilter.Page > 0) and (AFilter.PageSize > 0) then
    begin
      StartIdx := (AFilter.Page - 1) * AFilter.PageSize;
      EndIdx := StartIdx + AFilter.PageSize - 1;
      if EndIdx >= Candidates.Count then
        EndIdx := Candidates.Count - 1;

      for I := StartIdx to EndIdx do
        Result.Add(Candidates[I]);
    end
    else
    begin
      for I := 0 to Candidates.Count - 1 do
        Result.Add(Candidates[I]);
    end;

  finally
    Candidates.Free;
    Qry.Free;
  end;
end;

{ TFlatbedDieRepository }

function TFlatbedDieRepository.MapFromQuery(Qry: TFDQuery): TFlatbedDie;
begin
  Result := Default(TFlatbedDie);
  Result.ID := Qry.FieldByName('ID').AsInteger;
  Result.SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
  Result.Description := Qry.FieldByName('DESCRIPTION').AsString;
  Result.Category := Qry.FieldByName('CATEGORY').AsString;
  Result.CustomerID := Qry.FieldByName('CUSTOMER_ID').AsInteger;
  Result.CustomerName := Qry.FieldByName('CUSTOMER_NAME').AsString;
  Result.MediaID := Qry.FieldByName('MEDIA_ID').AsInteger;
  Result.MediaName := Qry.FieldByName('MEDIA_NAME').AsString;
  Result.CustomerRef := Qry.FieldByName('CUSTOMER_REF').AsString;
  Result.SupplierRef := Qry.FieldByName('SUPPLIER_REF').AsString;
  Result.InternalRef := Qry.FieldByName('INTERNAL_REF').AsString;
  Result.AroundSizeMm := Qry.FieldByName('AROUND_SIZE_MM').AsCurrency;
  Result.AcrossSizeMm := Qry.FieldByName('ACROSS_SIZE_MM').AsCurrency;
  Result.AroundUps := Qry.FieldByName('AROUND_UPS').AsInteger;
  Result.AcrossUps := Qry.FieldByName('ACROSS_UPS').AsInteger;
  Result.TotalUps := Qry.FieldByName('TOTAL_UPS').AsInteger;
  Result.AroundGapMm := Qry.FieldByName('AROUND_GAP_MM').AsCurrency;
  Result.AcrossGapMm := Qry.FieldByName('ACROSS_GAP_MM').AsCurrency;
  Result.CornerRadiusMm := Qry.FieldByName('CORNER_RADIUS_MM').AsCurrency;
  Result.Shape := Qry.FieldByName('SHAPE').AsString;
  Result.PlateWidthMm := Qry.FieldByName('PLATE_WIDTH_MM').AsCurrency;
  Result.PlateLengthMm := Qry.FieldByName('PLATE_LENGTH_MM').AsCurrency;
  Result.MaxFeedStrokeMm := Qry.FieldByName('MAX_FEED_STROKE_MM').AsCurrency;
  Result.TotalCutAroundMm := Qry.FieldByName('TOTAL_CUT_AROUND_MM').AsCurrency;
  Result.TotalCutAcrossMm := Qry.FieldByName('TOTAL_CUT_ACROSS_MM').AsCurrency;
  Result.CanRotate := (Qry.FieldByName('CAN_ROTATE').AsInteger = 1);
  Result.RotationSupport := Qry.FieldByName('ROTATION_SUPPORT').AsString;
  Result.StorageLocation := Qry.FieldByName('STORAGE_LOCATION').AsString;
  Result.StorageRack := Qry.FieldByName('STORAGE_RACK').AsString;
  Result.StorageShelf := Qry.FieldByName('STORAGE_SHELF').AsString;
  Result.StorageBin := Qry.FieldByName('STORAGE_BIN').AsString;
  Result.StatusCode := Qry.FieldByName('STATUS_CODE').AsString;
  Result.StatusName := Qry.FieldByName('STATUS_NAME').AsString;
  Result.BadgeColor := Qry.FieldByName('BADGE_COLOR').AsString;

  if not Qry.FieldByName('PURCHASE_DATE').IsNull then
    Result.PurchaseDate := Qry.FieldByName('PURCHASE_DATE').AsDateTime
  else
    Result.PurchaseDate := 0;

  if not Qry.FieldByName('RECEIVED_DATE').IsNull then
    Result.ReceivedDate := Qry.FieldByName('RECEIVED_DATE').AsDateTime
  else
    Result.ReceivedDate := 0;

  Result.DieMaker := Qry.FieldByName('DIE_MAKER').AsString;
  Result.TotalImpressions := Qry.FieldByName('TOTAL_IMPRESSIONS').AsInteger;
  Result.Notes := Qry.FieldByName('NOTES').AsString;
  Result.Version := Qry.FieldByName('VERSION').AsInteger;
  Result.CreatedBy := Qry.FieldByName('CREATED_BY').AsString;
  Result.CreatedAt := Qry.FieldByName('CREATED_AT').AsDateTime;
  Result.UpdatedBy := Qry.FieldByName('UPDATED_BY').AsString;
  Result.UpdatedAt := Qry.FieldByName('UPDATED_AT').AsDateTime;
end;

function TFlatbedDieRepository.GetAll: TList<TFlatbedDie>;
var
  Qry: TFDQuery;
begin
  Result := TList<TFlatbedDie>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT * FROM V_FLATBED_DIE_CATALOG ORDER BY SERIAL_NO ASC';
    Qry.Open;
    while not Qry.Eof do
    begin
      Result.Add(MapFromQuery(Qry));
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.GetByID(const AID: Integer): TFlatbedDie;
var
  Qry: TFDQuery;
begin
  Result := Default(TFlatbedDie);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT * FROM V_FLATBED_DIE_CATALOG WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if not Qry.IsEmpty then
      Result := MapFromQuery(Qry);
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.GetBySerial(const ASerialNo: string): TFlatbedDie;
var
  Qry: TFDQuery;
begin
  Result := Default(TFlatbedDie);
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT * FROM V_FLATBED_DIE_CATALOG WHERE UPPER(SERIAL_NO) = :S';
    Qry.ParamByName('S').AsString := UpperCase(Trim(ASerialNo));
    Qry.Open;
    if not Qry.IsEmpty then
      Result := MapFromQuery(Qry);
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.Search(const AFilter: TFlatbedDieSearchFilter): TList<TFlatbedDie>;
var
  Qry: TFDQuery;
  Sql: string;
  Die: TFlatbedDie;
  Rotated: Boolean;
begin
  Result := TList<TFlatbedDie>.Create;
  Qry := CreateQuery;
  try
    Sql := 'SELECT * FROM V_FLATBED_DIE_CATALOG WHERE 1=1 ';

    if Trim(AFilter.SearchText) <> '' then
    begin
      Sql := Sql +
        ' AND (UPPER(SERIAL_NO) LIKE :ST ' +
        '  OR UPPER(DESCRIPTION) LIKE :ST ' +
        '  OR UPPER(CUSTOMER_REF) LIKE :ST ' +
        '  OR UPPER(CUSTOMER_NAME) LIKE :ST ' +
        '  OR UPPER(INTERNAL_REF) LIKE :ST) ';
    end;

    if Trim(AFilter.Category) <> '' then
      Sql := Sql + ' AND (CATEGORY = :CAT) ';

    if AFilter.CustomerID > 0 then
      Sql := Sql + ' AND (CUSTOMER_ID = :CUSTID) ';

    if AFilter.MediaID > 0 then
      Sql := Sql + ' AND (MEDIA_ID = :MEDIAID) ';

    if Trim(AFilter.Shape) <> '' then
      Sql := Sql + ' AND (SHAPE = :SHAPE) ';

    if Trim(AFilter.StorageLocation) <> '' then
    begin
      Sql := Sql +
        ' AND (UPPER(STORAGE_LOCATION) LIKE :LOC ' +
        '  OR UPPER(STORAGE_RACK) LIKE :LOC ' +
        '  OR UPPER(STORAGE_SHELF) LIKE :LOC ' +
        '  OR UPPER(STORAGE_BIN) LIKE :LOC) ';
    end;

    if AFilter.ActiveOnly then
      Sql := Sql + ' AND (STATUS_CODE IN (SELECT CODE FROM DIE_STATUS WHERE IS_USABLE = 1)) '
    else if Trim(AFilter.StatusCode) <> '' then
      Sql := Sql + ' AND (STATUS_CODE = :STATUS) '
    else if not AFilter.IncludeArchived then
      Sql := Sql + ' AND (STATUS_CODE <> ''ARCHIVED'') ';

    Sql := Sql + ' ORDER BY SERIAL_NO ASC';

    Qry.SQL.Text := Sql;

    if Trim(AFilter.SearchText) <> '' then
      Qry.ParamByName('ST').AsString := '%' + UpperCase(Trim(AFilter.SearchText)) + '%';
    if Trim(AFilter.Category) <> '' then
      Qry.ParamByName('CAT').AsString := Trim(AFilter.Category);
    if AFilter.CustomerID > 0 then
      Qry.ParamByName('CUSTID').AsInteger := AFilter.CustomerID;
    if AFilter.MediaID > 0 then
      Qry.ParamByName('MEDIAID').AsInteger := AFilter.MediaID;
    if (not AFilter.ActiveOnly) and (Trim(AFilter.StatusCode) <> '') then
      Qry.ParamByName('STATUS').AsString := Trim(AFilter.StatusCode);
    if Trim(AFilter.Shape) <> '' then
      Qry.ParamByName('SHAPE').AsString := Trim(AFilter.Shape);
    if Trim(AFilter.StorageLocation) <> '' then
      Qry.ParamByName('LOC').AsString := '%' + UpperCase(Trim(AFilter.StorageLocation)) + '%';

    Qry.Open;
    while not Qry.Eof do
    begin
      Die := MapFromQuery(Qry);
      if AFilter.MatchDimensions and (AFilter.TargetAroundMm > 0) and (AFilter.TargetAcrossMm > 0) then
      begin
        if MatchesFlatbedDimensions(Die.AroundSizeMm, Die.AcrossSizeMm,
             AFilter.TargetAroundMm, AFilter.TargetAcrossMm,
             AFilter.AllowRotation and Die.CanRotate, Rotated, AFilter.ToleranceMm) then
          Result.Add(Die);
      end
      else
        Result.Add(Die);

      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.SearchMatchingDimensions(
  const ATargetAroundMm, ATargetAcrossMm: Double;
  const ACategory: string;
  const AToleranceMm: Double;
  const AAllowRotation: Boolean;
  const AActiveOnly: Boolean
): TList<TFlatbedDieSearchResult>;
var
  Qry: TFDQuery;
  Sql: string;
  Die: TFlatbedDie;
  Rotated: Boolean;
  Match: TFlatbedDieSearchResult;
begin
  Result := TList<TFlatbedDieSearchResult>.Create;
  Qry := CreateQuery;
  try
    Sql := 'SELECT * FROM V_FLATBED_DIE_CATALOG WHERE 1=1 ';
    if Trim(ACategory) <> '' then
      Sql := Sql + ' AND (CATEGORY = :CAT) ';
    if AActiveOnly then
      Sql := Sql + ' AND (STATUS_CODE IN (SELECT CODE FROM DIE_STATUS WHERE IS_USABLE = 1)) '
    else
      Sql := Sql + ' AND (STATUS_CODE <> ''ARCHIVED'') ';

    Sql := Sql + ' ORDER BY SERIAL_NO ASC';
    Qry.SQL.Text := Sql;
    if Trim(ACategory) <> '' then
      Qry.ParamByName('CAT').AsString := Trim(ACategory);
    Qry.Open;

    while not Qry.Eof do
    begin
      Die := MapFromQuery(Qry);
      if MatchesFlatbedDimensions(Die.AroundSizeMm, Die.AcrossSizeMm,
           ATargetAroundMm, ATargetAcrossMm,
           AAllowRotation and Die.CanRotate, Rotated, AToleranceMm) then
      begin
        Match := Default(TFlatbedDieSearchResult);
        Match.Die := Die;
        Match.IsRotated := Rotated;
        if Rotated then
        begin
          Match.AroundDiffMm := Die.AcrossSizeMm - ATargetAroundMm;
          Match.AcrossDiffMm := Die.AroundSizeMm - ATargetAcrossMm;
          Match.MatchNote := '90'#176' Bi-directional rotated fit';
        end
        else
        begin
          Match.AroundDiffMm := Die.AroundSizeMm - ATargetAroundMm;
          Match.AcrossDiffMm := Die.AcrossSizeMm - ATargetAcrossMm;
          Match.MatchNote := 'Standard orientation fit';
        end;
        Result.Add(Match);
      end;
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.Insert(var ADie: TFlatbedDie): Integer;
var
  Qry: TFDQuery;
  Audit: TFlatbedDieAuditEntry;
  Conn: TFDConnection;
  StartedTx: Boolean;
begin
  Result := 0;
  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
    Qry.SQL.Text :=
      'INSERT INTO FLATBED_DIE (' +
      '  SERIAL_NO, DESCRIPTION, CATEGORY, CUSTOMER_ID, MEDIA_ID, ' +
      '  CUSTOMER_REF, SUPPLIER_REF, INTERNAL_REF, ' +
      '  AROUND_SIZE_MM, ACROSS_SIZE_MM, AROUND_UPS, ACROSS_UPS, ' +
      '  AROUND_GAP_MM, ACROSS_GAP_MM, CORNER_RADIUS_MM, SHAPE, ' +
      '  PLATE_WIDTH_MM, PLATE_LENGTH_MM, MAX_FEED_STROKE_MM, ' +
      '  STORAGE_LOCATION, STORAGE_RACK, STORAGE_SHELF, STORAGE_BIN, ' +
      '  STATUS_CODE, PURCHASE_DATE, RECEIVED_DATE, ' +
      '  DIE_MAKER, TOTAL_IMPRESSIONS, NOTES, ' +
      '  CREATED_BY, UPDATED_BY, VERSION' +
      ') VALUES (' +
      '  :SERIAL_NO, :DESCRIPTION, :CATEGORY, :CUSTOMER_ID, :MEDIA_ID, ' +
      '  :CUSTOMER_REF, :SUPPLIER_REF, :INTERNAL_REF, ' +
      '  :AROUND_SIZE_MM, :ACROSS_SIZE_MM, :AROUND_UPS, :ACROSS_UPS, ' +
      '  :AROUND_GAP_MM, :ACROSS_GAP_MM, :CORNER_RADIUS_MM, :SHAPE, ' +
      '  :PLATE_WIDTH_MM, :PLATE_LENGTH_MM, :MAX_FEED_STROKE_MM, ' +
      '  :STORAGE_LOCATION, :STORAGE_RACK, :STORAGE_SHELF, :STORAGE_BIN, ' +
      '  :STATUS_CODE, :PURCHASE_DATE, :RECEIVED_DATE, ' +
      '  :DIE_MAKER, :TOTAL_IMPRESSIONS, :NOTES, ' +
      '  :CREATED_BY, :UPDATED_BY, 1' +
      ') RETURNING ID';

    Qry.ParamByName('SERIAL_NO').AsString := Trim(ADie.SerialNo);
    Qry.ParamByName('DESCRIPTION').AsString := Trim(ADie.Description);
    if SameText(Trim(ADie.Category), 'ROLL_FORM') or SameText(Trim(ADie.Category), 'ROLLFORM') then
      Qry.ParamByName('CATEGORY').AsString := 'ROLL_FORM'
    else
      Qry.ParamByName('CATEGORY').AsString := 'SHEET_FORM';

    if ADie.CustomerID > 0 then
      Qry.ParamByName('CUSTOMER_ID').AsInteger := ADie.CustomerID
    else
      Qry.ParamByName('CUSTOMER_ID').Clear;

    if ADie.MediaID > 0 then
      Qry.ParamByName('MEDIA_ID').AsInteger := ADie.MediaID
    else
      Qry.ParamByName('MEDIA_ID').Clear;

    Qry.ParamByName('CUSTOMER_REF').AsString := Trim(ADie.CustomerRef);
    Qry.ParamByName('SUPPLIER_REF').AsString := Trim(ADie.SupplierRef);
    Qry.ParamByName('INTERNAL_REF').AsString := Trim(ADie.InternalRef);

    Qry.ParamByName('AROUND_SIZE_MM').AsCurrency := ADie.AroundSizeMm;
    Qry.ParamByName('ACROSS_SIZE_MM').AsCurrency := ADie.AcrossSizeMm;
    Qry.ParamByName('AROUND_UPS').AsInteger := ADie.AroundUps;
    Qry.ParamByName('ACROSS_UPS').AsInteger := ADie.AcrossUps;
    Qry.ParamByName('AROUND_GAP_MM').AsCurrency := ADie.AroundGapMm;
    Qry.ParamByName('ACROSS_GAP_MM').AsCurrency := ADie.AcrossGapMm;
    Qry.ParamByName('CORNER_RADIUS_MM').AsCurrency := ADie.CornerRadiusMm;
    Qry.ParamByName('SHAPE').AsString := Trim(ADie.Shape);

    if ADie.PlateWidthMm > 0 then
      Qry.ParamByName('PLATE_WIDTH_MM').AsCurrency := ADie.PlateWidthMm
    else
      Qry.ParamByName('PLATE_WIDTH_MM').Clear;

    if ADie.PlateLengthMm > 0 then
      Qry.ParamByName('PLATE_LENGTH_MM').AsCurrency := ADie.PlateLengthMm
    else
      Qry.ParamByName('PLATE_LENGTH_MM').Clear;

    if ADie.MaxFeedStrokeMm > 0 then
      Qry.ParamByName('MAX_FEED_STROKE_MM').AsCurrency := ADie.MaxFeedStrokeMm
    else
      Qry.ParamByName('MAX_FEED_STROKE_MM').Clear;

    Qry.ParamByName('STORAGE_LOCATION').AsString := Trim(ADie.StorageLocation);
    Qry.ParamByName('STORAGE_RACK').AsString := Trim(ADie.StorageRack);
    Qry.ParamByName('STORAGE_SHELF').AsString := Trim(ADie.StorageShelf);
    Qry.ParamByName('STORAGE_BIN').AsString := Trim(ADie.StorageBin);

    if Trim(ADie.StatusCode) <> '' then
      Qry.ParamByName('STATUS_CODE').AsString := Trim(ADie.StatusCode)
    else
      Qry.ParamByName('STATUS_CODE').AsString := 'ACTIVE';

    if ADie.PurchaseDate > 0 then
      Qry.ParamByName('PURCHASE_DATE').AsDate := Trunc(ADie.PurchaseDate)
    else
      Qry.ParamByName('PURCHASE_DATE').Clear;

    if ADie.ReceivedDate > 0 then
      Qry.ParamByName('RECEIVED_DATE').AsDate := Trunc(ADie.ReceivedDate)
    else
      Qry.ParamByName('RECEIVED_DATE').Clear;

    Qry.ParamByName('DIE_MAKER').AsString := Trim(ADie.DieMaker);
    Qry.ParamByName('TOTAL_IMPRESSIONS').AsInteger := ADie.TotalImpressions;
    Qry.ParamByName('NOTES').AsString := Trim(ADie.Notes);

    if (Trim(ADie.CreatedBy) <> '') and not SameText(Trim(ADie.CreatedBy), 'OPERATOR') then
      Qry.ParamByName('CREATED_BY').AsString := Trim(ADie.CreatedBy)
    else
      Qry.ParamByName('CREATED_BY').AsString := GetCurrentAppUser;

    if (Trim(ADie.UpdatedBy) <> '') and not SameText(Trim(ADie.UpdatedBy), 'OPERATOR') then
      Qry.ParamByName('UPDATED_BY').AsString := Trim(ADie.UpdatedBy)
    else
      Qry.ParamByName('UPDATED_BY').AsString := GetCurrentAppUser;

    Qry.Open;
    Result := Qry.Fields[0].AsInteger;
    ADie.ID := Result;
    ADie.Version := 1;
    Qry.Close;

    Audit := TFlatbedDieAuditEntry.CreateEntry(Result, 'CREATE', 'Flatbed die tooling registered', ADie.CreatedBy, ADie.SerialNo);
    AddAuditEntry(Audit);

    if StartedTx then
      Conn.Commit;
  finally
    Qry.Free;
  end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TFlatbedDieRepository.Update(const ADie: TFlatbedDie): Boolean;
var
  Qry: TFDQuery;
  Audit: TFlatbedDieAuditEntry;
  Conn: TFDConnection;
  StartedTx: Boolean;
begin
  Result := False;
  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      Qry.SQL.Text :=
        'UPDATE FLATBED_DIE SET ' +
        '  SERIAL_NO = :SERIAL_NO, ' +
        '  DESCRIPTION = :DESCRIPTION, ' +
        '  CATEGORY = :CATEGORY, ' +
        '  CUSTOMER_ID = :CUSTOMER_ID, ' +
        '  MEDIA_ID = :MEDIA_ID, ' +
        '  CUSTOMER_REF = :CUSTOMER_REF, ' +
        '  SUPPLIER_REF = :SUPPLIER_REF, ' +
        '  INTERNAL_REF = :INTERNAL_REF, ' +
        '  AROUND_SIZE_MM = :AROUND_SIZE_MM, ' +
        '  ACROSS_SIZE_MM = :ACROSS_SIZE_MM, ' +
        '  AROUND_UPS = :AROUND_UPS, ' +
        '  ACROSS_UPS = :ACROSS_UPS, ' +
        '  AROUND_GAP_MM = :AROUND_GAP_MM, ' +
        '  ACROSS_GAP_MM = :ACROSS_GAP_MM, ' +
        '  CORNER_RADIUS_MM = :CORNER_RADIUS_MM, ' +
        '  SHAPE = :SHAPE, ' +
        '  PLATE_WIDTH_MM = :PLATE_WIDTH_MM, ' +
        '  PLATE_LENGTH_MM = :PLATE_LENGTH_MM, ' +
        '  MAX_FEED_STROKE_MM = :MAX_FEED_STROKE_MM, ' +
        '  STORAGE_LOCATION = :STORAGE_LOCATION, ' +
        '  STORAGE_RACK = :STORAGE_RACK, ' +
        '  STORAGE_SHELF = :STORAGE_SHELF, ' +
        '  STORAGE_BIN = :STORAGE_BIN, ' +
        '  STATUS_CODE = :STATUS_CODE, ' +
        '  PURCHASE_DATE = :PURCHASE_DATE, ' +
        '  RECEIVED_DATE = :RECEIVED_DATE, ' +
        '  DIE_MAKER = :DIE_MAKER, ' +
        '  TOTAL_IMPRESSIONS = :TOTAL_IMPRESSIONS, ' +
        '  NOTES = :NOTES, ' +
        '  UPDATED_BY = :UPDATED_BY, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :ORIG_VER';

      Qry.ParamByName('SERIAL_NO').AsString := Trim(ADie.SerialNo);
      Qry.ParamByName('DESCRIPTION').AsString := Trim(ADie.Description);
      if SameText(Trim(ADie.Category), 'ROLL_FORM') or SameText(Trim(ADie.Category), 'ROLLFORM') then
        Qry.ParamByName('CATEGORY').AsString := 'ROLL_FORM'
      else
        Qry.ParamByName('CATEGORY').AsString := 'SHEET_FORM';

      if ADie.CustomerID > 0 then
        Qry.ParamByName('CUSTOMER_ID').AsInteger := ADie.CustomerID
      else
        Qry.ParamByName('CUSTOMER_ID').Clear;

      if ADie.MediaID > 0 then
        Qry.ParamByName('MEDIA_ID').AsInteger := ADie.MediaID
      else
        Qry.ParamByName('MEDIA_ID').Clear;

      Qry.ParamByName('CUSTOMER_REF').AsString := Trim(ADie.CustomerRef);
      Qry.ParamByName('SUPPLIER_REF').AsString := Trim(ADie.SupplierRef);
      Qry.ParamByName('INTERNAL_REF').AsString := Trim(ADie.InternalRef);

      Qry.ParamByName('AROUND_SIZE_MM').AsCurrency := ADie.AroundSizeMm;
      Qry.ParamByName('ACROSS_SIZE_MM').AsCurrency := ADie.AcrossSizeMm;
      Qry.ParamByName('AROUND_UPS').AsInteger := ADie.AroundUps;
      Qry.ParamByName('ACROSS_UPS').AsInteger := ADie.AcrossUps;
      Qry.ParamByName('AROUND_GAP_MM').AsCurrency := ADie.AroundGapMm;
      Qry.ParamByName('ACROSS_GAP_MM').AsCurrency := ADie.AcrossGapMm;
      Qry.ParamByName('CORNER_RADIUS_MM').AsCurrency := ADie.CornerRadiusMm;
      Qry.ParamByName('SHAPE').AsString := Trim(ADie.Shape);

      if ADie.PlateWidthMm > 0 then
        Qry.ParamByName('PLATE_WIDTH_MM').AsCurrency := ADie.PlateWidthMm
      else
        Qry.ParamByName('PLATE_WIDTH_MM').Clear;

      if ADie.PlateLengthMm > 0 then
        Qry.ParamByName('PLATE_LENGTH_MM').AsCurrency := ADie.PlateLengthMm
      else
        Qry.ParamByName('PLATE_LENGTH_MM').Clear;

      if ADie.MaxFeedStrokeMm > 0 then
        Qry.ParamByName('MAX_FEED_STROKE_MM').AsCurrency := ADie.MaxFeedStrokeMm
      else
        Qry.ParamByName('MAX_FEED_STROKE_MM').Clear;

      Qry.ParamByName('STORAGE_LOCATION').AsString := Trim(ADie.StorageLocation);
      Qry.ParamByName('STORAGE_RACK').AsString := Trim(ADie.StorageRack);
      Qry.ParamByName('STORAGE_SHELF').AsString := Trim(ADie.StorageShelf);
      Qry.ParamByName('STORAGE_BIN').AsString := Trim(ADie.StorageBin);
      Qry.ParamByName('STATUS_CODE').AsString := Trim(ADie.StatusCode);

      if ADie.PurchaseDate > 0 then
        Qry.ParamByName('PURCHASE_DATE').AsDate := Trunc(ADie.PurchaseDate)
      else
        Qry.ParamByName('PURCHASE_DATE').Clear;

      if ADie.ReceivedDate > 0 then
        Qry.ParamByName('RECEIVED_DATE').AsDate := Trunc(ADie.ReceivedDate)
      else
        Qry.ParamByName('RECEIVED_DATE').Clear;

      Qry.ParamByName('DIE_MAKER').AsString := Trim(ADie.DieMaker);
      Qry.ParamByName('TOTAL_IMPRESSIONS').AsInteger := ADie.TotalImpressions;
      Qry.ParamByName('NOTES').AsString := Trim(ADie.Notes);

      if (Trim(ADie.UpdatedBy) <> '') and not SameText(Trim(ADie.UpdatedBy), 'OPERATOR') then
        Qry.ParamByName('UPDATED_BY').AsString := Trim(ADie.UpdatedBy)
      else
        Qry.ParamByName('UPDATED_BY').AsString := GetCurrentAppUser;

      Qry.ParamByName('ID').AsInteger := ADie.ID;
      Qry.ParamByName('ORIG_VER').AsInteger := ADie.Version;

      Qry.ExecSQL;
      Result := (Qry.RowsAffected > 0);

      if not Result then
        raise EDieVixConcurrencyException.Create('Flatbed tooling changed. Reload before saving.');
      if Result then
      begin
        Audit := TFlatbedDieAuditEntry.CreateEntry(ADie.ID, 'UPDATE', 'Flatbed die specifications updated', ADie.UpdatedBy, ADie.SerialNo);
        AddAuditEntry(Audit);
      end;
    finally
      Qry.Free;
    end;
    if StartedTx then
      Conn.Commit;
  except
    on E: Exception do
    begin
      if StartedTx then Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then raise ConcurEx else raise;
    end;
  end;
end;

function TFlatbedDieRepository.Delete(const AID: Integer): Boolean;
var
  RefusalReason: string;
begin
  if not CanPermanentlyDelete(AID, RefusalReason) then
    raise EDieVixValidationException.Create(
      'Cannot delete flatbed die record: ' + RefusalReason + ' Use Archive operation instead.'
    );
  Result := PermanentlyDelete(AID);
end;

function TFlatbedDieRepository.CanPermanentlyDelete(const AID: Integer; out ARefusalReason: string): Boolean;
var
  Qry: TFDQuery;
  Serial: string;
  Impressions: Integer;
begin
  ARefusalReason := '';
  Result := False;
  Qry := CreateQuery;
  try
    Qry.SQL.Text := 'SELECT SERIAL_NO, STATUS_CODE, COALESCE(TOTAL_IMPRESSIONS, 0) AS IMP FROM FLATBED_DIE WHERE ID = :ID';
    Qry.ParamByName('ID').AsInteger := AID;
    Qry.Open;
    if Qry.IsEmpty then
    begin
      ARefusalReason := 'Flatbed die tooling record does not exist.';
      Exit;
    end;
    Serial := Qry.FieldByName('SERIAL_NO').AsString;
    Impressions := Qry.FieldByName('IMP').AsInteger;
    if SameText(Qry.FieldByName('STATUS_CODE').AsString, 'IN_USE') then
    begin
      ARefusalReason := 'Flatbed die is IN_USE. Archive instead.';
      Exit;
    end;
    Qry.Close;

    if Impressions > 0 then
    begin
      ARefusalReason := Format(
        'Flatbed die "%s" has %d recorded production impressions. Archiving is required to preserve production provenance.',
        [Serial, Impressions]
      );
      Exit;
    end;

    Result := True;
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.PermanentlyDelete(const AID: Integer): Boolean;
var
  Qry: TFDQuery;
  Conn: TFDConnection;
  SerialNo: string;
  RefusalReason: string;
  StartedTx: Boolean;
begin
  Result := False;
  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    if not CanPermanentlyDelete(AID, RefusalReason) then
      raise EDieVixValidationException.Create(RefusalReason);
    Qry := CreateQuery;
    try
      SerialNo := '';
      Qry.SQL.Text := 'SELECT SERIAL_NO FROM FLATBED_DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if not Qry.IsEmpty then
        SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      Qry.SQL.Text :=
        'INSERT INTO FLATBED_DIE_AUDIT_LOG (FLATBED_DIE_ID, DIE_SERIAL_NO, ACTION, CHANGED_BY, DETAILS, CHANGED_AT) ' +
        'VALUES (:DIE_ID, :SERIAL_NO, ''PERMANENT_DELETE'', :CHANGED_BY, :DETAILS, CURRENT_TIMESTAMP)';
      Qry.ParamByName('DIE_ID').AsInteger := AID;
      if SerialNo <> '' then
        Qry.ParamByName('SERIAL_NO').AsString := SerialNo
      else
        Qry.ParamByName('SERIAL_NO').Clear;
      Qry.ParamByName('CHANGED_BY').AsString := Copy(GetCurrentAppUser, 1, 50);
      Qry.ParamByName('DETAILS').AsString := Copy('Flatbed Die ID ' + IntToStr(AID) + ' (Serial: ' + SerialNo + ') permanently deleted', 1, 500);
      Qry.ExecSQL;

      Qry.SQL.Text := 'DELETE FROM FLATBED_DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ExecSQL;
      Result := (Qry.RowsAffected > 0);

      if StartedTx then
        Conn.Commit;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TFlatbedDieRepository.Archive(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer): Boolean;
var
  Qry: TFDQuery;
  OldStatus: string;
  OldVersion: Integer;
  SerialNo: string;
  Audit: TFlatbedDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STATUS_CODE, VERSION, SERIAL_NO FROM FLATBED_DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldStatus := Qry.FieldByName('STATUS_CODE').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The flatbed die record has been modified by another session. Please reload and review before archiving.'
        );
      end;

      if SameText(OldStatus, 'ARCHIVED') then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;

      Qry.SQL.Text :=
        'UPDATE FLATBED_DIE SET ' +
        '  STATUS_CODE = ''ARCHIVED'', ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :ORIG_VER';
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('ORIG_VER').AsInteger := OldVersion;
      Qry.ExecSQL;
      Result := (Qry.RowsAffected > 0);

      if Result then
      begin
        Audit := TFlatbedDieAuditEntry.CreateEntry(
          AID, 'ARCHIVE',
          Format('Flatbed die archived. Reason: %s (Previous Status: %s)', [AReason, OldStatus]),
          EffectiveUser, SerialNo
        );
        Audit.OldValue := OldStatus;
        Audit.NewValue := 'ARCHIVED';
        Audit.FieldName := 'STATUS_CODE';
        AddAuditEntry(Audit);
      end;

      if StartedTx then
        Conn.Commit;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TFlatbedDieRepository.Restore(const AID: Integer; const AReason, AUser: string; const AExpectedVersion: Integer): Boolean;
var
  Qry: TFDQuery;
  OldStatus: string;
  OldVersion: Integer;
  SerialNo: string;
  Audit: TFlatbedDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STATUS_CODE, VERSION, SERIAL_NO FROM FLATBED_DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldStatus := Qry.FieldByName('STATUS_CODE').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The flatbed die record has been modified by another session. Please reload and review before restoring.'
        );
      end;

      if not SameText(OldStatus, 'ARCHIVED') then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;

      Qry.SQL.Text :=
        'UPDATE FLATBED_DIE SET ' +
        '  STATUS_CODE = ''ACTIVE'', ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :ORIG_VER';
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('ORIG_VER').AsInteger := OldVersion;
      Qry.ExecSQL;
      Result := (Qry.RowsAffected > 0);

      if Result then
      begin
        Audit := TFlatbedDieAuditEntry.CreateEntry(
          AID, 'RESTORE',
          Format('Flatbed die restored from archive. Reason: %s', [AReason]),
          EffectiveUser, SerialNo
        );
        Audit.OldValue := 'ARCHIVED';
        Audit.NewValue := 'ACTIVE';
        Audit.FieldName := 'STATUS_CODE';
        AddAuditEntry(Audit);
      end;

      if StartedTx then
        Conn.Commit;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TFlatbedDieRepository.SerialExists(const ASerialNo: string; const AExcludeID: Integer): Boolean;
var
  Qry: TFDQuery;
begin
  Result := False;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT COUNT(*) FROM FLATBED_DIE ' +
      'WHERE UPPER(SERIAL_NO) = :S AND ID <> :EXID';
    Qry.ParamByName('S').AsString := UpperCase(Trim(ASerialNo));
    Qry.ParamByName('EXID').AsInteger := AExcludeID;
    Qry.Open;
    Result := (Qry.Fields[0].AsInteger > 0);
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.ChangeStatus(
  const AID: Integer;
  const ANewStatusCode, AReason, AUser: string;
  const AExpectedVersion: Integer
): Boolean;
var
  Qry: TFDQuery;
  OldStatus: string;
  OldVersion: Integer;
  SerialNo: string;
  Audit: TFlatbedDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  if SameText(Trim(ANewStatusCode), 'ARCHIVED') then
    raise EDieVixValidationException.Create(
      'Status "ARCHIVED" cannot be set via ChangeStatus. Use ArchiveDie instead.'
    );

  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      // 1. Verify status code exists in DIE_STATUS
      Qry.SQL.Text := 'SELECT COUNT(*) FROM DIE_STATUS WHERE CODE = :CODE';
      Qry.ParamByName('CODE').AsString := Trim(ANewStatusCode);
      Qry.Open;
      if Qry.Fields[0].AsInteger = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixValidationException.Create(
          Format('Status code "%s" does not exist in DIE_STATUS.', [Trim(ANewStatusCode)])
        );
      end;
      Qry.Close;

      // 2. Get old status, version and serial number
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STATUS_CODE, VERSION, SERIAL_NO FROM FLATBED_DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldStatus := Qry.FieldByName('STATUS_CODE').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before changing status.'
        );
      end;

      // 3. Update status with optimistic concurrency check
      Qry.SQL.Text :=
        'UPDATE FLATBED_DIE SET ' +
        '  STATUS_CODE = :NEW_STATUS, ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :EXP_VER';
      Qry.ParamByName('NEW_STATUS').AsString := Trim(ANewStatusCode);
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('EXP_VER').AsInteger := OldVersion;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before changing status.'
        );
      end;

      Audit := TFlatbedDieAuditEntry.CreateEntry(AID, 'STATUS_CHANGE', 'Status changed from ' + OldStatus + ' to ' + ANewStatusCode, EffectiveUser, SerialNo);
      Audit.FieldName := 'STATUS_CODE';
      Audit.OldValue := OldStatus;
      Audit.NewValue := ANewStatusCode;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
      Result := True;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TFlatbedDieRepository.UpdateLocation(
  const AID: Integer;
  const ARack, AShelf, ABin, ANotes, AUser: string;
  const AExpectedVersion: Integer
): Boolean;
var
  Qry: TFDQuery;
  OldLoc: string;
  OldVersion: Integer;
  NewLoc: string;
  SerialNo: string;
  Audit: TFlatbedDieAuditEntry;
  Conn: TFDConnection;
  EffectiveUser: string;
  StartedTx: Boolean;
begin
  Result := False;
  EffectiveUser := Trim(AUser);
  if (EffectiveUser = '') or SameText(EffectiveUser, 'OPERATOR') then
    EffectiveUser := GetCurrentAppUser;

  NewLoc := Format('Rack %s, Shelf %s, Bin %s', [Trim(ARack), Trim(AShelf), Trim(ABin)]);

  Conn := GetConn;
  StartedTx := not Conn.InTransaction;
  if StartedTx then
    Conn.StartTransaction;
  try
    Qry := CreateQuery;
    try
      SerialNo := '';
      Qry.SQL.Text := 'SELECT STORAGE_LOCATION, VERSION, SERIAL_NO FROM FLATBED_DIE WHERE ID = :ID';
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.Open;
      if Qry.IsEmpty then
      begin
        if StartedTx then Conn.Rollback;
        Exit;
      end;
      OldLoc := Qry.FieldByName('STORAGE_LOCATION').AsString;
      OldVersion := Qry.FieldByName('VERSION').AsInteger;
      SerialNo := Qry.FieldByName('SERIAL_NO').AsString;
      Qry.Close;

      if (AExpectedVersion > 0) and (OldVersion <> AExpectedVersion) then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before updating location.'
        );
      end;

      Qry.SQL.Text :=
        'UPDATE FLATBED_DIE SET ' +
        '  STORAGE_RACK = :RACK, ' +
        '  STORAGE_SHELF = :SHELF, ' +
        '  STORAGE_BIN = :BIN, ' +
        '  STORAGE_LOCATION = :LOC, ' +
        '  UPDATED_BY = :USER, ' +
        '  UPDATED_AT = CURRENT_TIMESTAMP, ' +
        '  VERSION = VERSION + 1 ' +
        'WHERE ID = :ID AND VERSION = :EXP_VER';
      Qry.ParamByName('RACK').AsString := Trim(ARack);
      Qry.ParamByName('SHELF').AsString := Trim(AShelf);
      Qry.ParamByName('BIN').AsString := Trim(ABin);
      Qry.ParamByName('LOC').AsString := NewLoc;
      Qry.ParamByName('USER').AsString := EffectiveUser;
      Qry.ParamByName('ID').AsInteger := AID;
      Qry.ParamByName('EXP_VER').AsInteger := OldVersion;
      Qry.ExecSQL;

      if Qry.RowsAffected = 0 then
      begin
        if StartedTx then Conn.Rollback;
        raise EDieVixConcurrencyException.Create(
          'Concurrency conflict: The die record has been modified by another session. Please reload and review before updating location.'
        );
      end;

      Audit := TFlatbedDieAuditEntry.CreateEntry(AID, 'LOCATION_CHANGE', 'Storage location moved to ' + NewLoc, EffectiveUser, SerialNo);
      Audit.FieldName := 'STORAGE_LOCATION';
      Audit.OldValue := OldLoc;
      Audit.NewValue := NewLoc;
      Audit.Details := ANotes;
      AddAuditEntry(Audit);

      if StartedTx then
        Conn.Commit;
      Result := True;
    finally
      Qry.Free;
    end;
  except
    on E: Exception do
    begin
      if StartedTx then
        Conn.Rollback;
      var ConcurEx := TranslateDBException(E);
      if ConcurEx <> nil then
        raise ConcurEx
      else
        raise;
    end;
  end;
end;

function TFlatbedDieRepository.GetAuditLog(const AFlatbedDieID: Integer): TList<TFlatbedDieAuditEntry>;
var
  Qry: TFDQuery;
  Entry: TFlatbedDieAuditEntry;
begin
  Result := TList<TFlatbedDieAuditEntry>.Create;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'SELECT * FROM FLATBED_DIE_AUDIT_LOG ' +
      'WHERE FLATBED_DIE_ID = :ID ' +
      'ORDER BY CHANGED_AT DESC, ID DESC';
    Qry.ParamByName('ID').AsInteger := AFlatbedDieID;
    Qry.Open;

    while not Qry.Eof do
    begin
      Entry := Default(TFlatbedDieAuditEntry);
      Entry.ID := Qry.FieldByName('ID').AsInteger;
      Entry.FlatbedDieID := Qry.FieldByName('FLATBED_DIE_ID').AsInteger;
      Entry.DieSerialNo := Qry.FieldByName('DIE_SERIAL_NO').AsString;
      Entry.Action := Qry.FieldByName('ACTION').AsString;
      Entry.FieldName := Qry.FieldByName('FIELD_NAME').AsString;
      Entry.OldValue := Qry.FieldByName('OLD_VALUE').AsString;
      Entry.NewValue := Qry.FieldByName('NEW_VALUE').AsString;
      Entry.Details := Qry.FieldByName('DETAILS').AsString;
      Entry.ChangedBy := Qry.FieldByName('CHANGED_BY').AsString;
      Entry.ChangedAt := Qry.FieldByName('CHANGED_AT').AsDateTime;
      Result.Add(Entry);
      Qry.Next;
    end;
  finally
    Qry.Free;
  end;
end;

function TFlatbedDieRepository.AddAuditEntry(const AEntry: TFlatbedDieAuditEntry): Boolean;
var
  Qry: TFDQuery;
begin
  Result := False;
  Qry := CreateQuery;
  try
    Qry.SQL.Text :=
      'INSERT INTO FLATBED_DIE_AUDIT_LOG (' +
      '  FLATBED_DIE_ID, DIE_SERIAL_NO, ACTION, FIELD_NAME, ' +
      '  OLD_VALUE, NEW_VALUE, DETAILS, CHANGED_BY, CHANGED_AT' +
      ') VALUES (' +
      '  :FLATBED_DIE_ID, :DIE_SERIAL_NO, :ACTION, :FIELD_NAME, ' +
      '  :OLD_VALUE, :NEW_VALUE, :DETAILS, :CHANGED_BY, CURRENT_TIMESTAMP' +
      ')';

    if AEntry.FlatbedDieID > 0 then
      Qry.ParamByName('FLATBED_DIE_ID').AsInteger := AEntry.FlatbedDieID
    else
      Qry.ParamByName('FLATBED_DIE_ID').Clear;

    Qry.ParamByName('DIE_SERIAL_NO').AsString := Trim(AEntry.DieSerialNo);
    Qry.ParamByName('ACTION').AsString := Trim(AEntry.Action);
    Qry.ParamByName('FIELD_NAME').AsString := Trim(AEntry.FieldName);
    Qry.ParamByName('OLD_VALUE').AsString := Trim(AEntry.OldValue);
    Qry.ParamByName('NEW_VALUE').AsString := Trim(AEntry.NewValue);
    Qry.ParamByName('DETAILS').AsString := Trim(AEntry.Details);

    if (Trim(AEntry.ChangedBy) <> '') and not SameText(Trim(AEntry.ChangedBy), 'OPERATOR') then
      Qry.ParamByName('CHANGED_BY').AsString := Trim(AEntry.ChangedBy)
    else
      Qry.ParamByName('CHANGED_BY').AsString := GetCurrentAppUser;

    Qry.ExecSQL;
    Result := (Qry.RowsAffected > 0);
  finally
    Qry.Free;
  end;
end;

end.
