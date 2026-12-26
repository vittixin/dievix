unit frmAuditLog;

{==============================================================================
  DieVix - Rotary Die & Keyline Manager
  Audit Log Viewer (read-only) for rotary and flatbed die history
==============================================================================}

interface

uses
  System.Classes, System.SysUtils, System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls,
  Vcl.ExtCtrls, Vcl.Dialogs,
  FireDAC.Comp.Client, FireDAC.Stan.Param, Data.DB,
  DieVix.ConnectionManager;

type
  TfrmAuditLog = class(TForm)
  private
    FSource: TComboBox;
    FFilter: TEdit;
    FLimit: TComboBox;
    FList: TListView;
    FStatus: TLabel;
    procedure BuildInterface;
    procedure FormShown(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure FilterKeyPress(Sender: TObject; var Key: Char);
    procedure LoadRows;
    procedure AddColumn(const ACaption: string; const AWidth: Integer);
    function BuildSql(const AFiltered: Boolean): string;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

const
  SRC_ROTARY = 0;
  SRC_FLATBED = 1;

constructor TfrmAuditLog.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'DieVix - Audit Log';
  Position := poOwnerFormCenter;
  BorderStyle := bsSizeable;
  Constraints.MinWidth := 800;
  Constraints.MinHeight := 420;
  Width := 1100;
  Height := 620;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  OnShow := FormShown;
  BuildInterface;
end;

procedure TfrmAuditLog.AddColumn(const ACaption: string; const AWidth: Integer);
var
  Col: TListColumn;
begin
  Col := FList.Columns.Add;
  Col.Caption := ACaption;
  Col.Width := AWidth;
end;

procedure TfrmAuditLog.BuildInterface;
var
  Bar: TPanel;
  L: TLabel;
  B: TButton;
begin
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := 48;
  Bar.BevelOuter := bvNone;

  L := TLabel.Create(Bar);
  L.Parent := Bar;
  L.SetBounds(16, 14, 50, 20);
  L.Caption := 'Source';

  FSource := TComboBox.Create(Bar);
  FSource.Parent := Bar;
  FSource.SetBounds(70, 10, 160, 28);
  FSource.Style := csDropDownList;
  FSource.Items.Add('Rotary dies');
  FSource.Items.Add('Flatbed dies');
  FSource.ItemIndex := SRC_ROTARY;

  L := TLabel.Create(Bar);
  L.Parent := Bar;
  L.SetBounds(250, 14, 40, 20);
  L.Caption := 'Filter';

  FFilter := TEdit.Create(Bar);
  FFilter.Parent := Bar;
  FFilter.SetBounds(295, 10, 260, 28);
  FFilter.TextHint := 'User, action, serial no. or details';
  FFilter.OnKeyPress := FilterKeyPress;

  L := TLabel.Create(Bar);
  L.Parent := Bar;
  L.SetBounds(575, 14, 40, 20);
  L.Caption := 'Rows';

  FLimit := TComboBox.Create(Bar);
  FLimit.Parent := Bar;
  FLimit.SetBounds(620, 10, 90, 28);
  FLimit.Style := csDropDownList;
  FLimit.Items.Add('200');
  FLimit.Items.Add('500');
  FLimit.Items.Add('1000');
  FLimit.Items.Add('5000');
  FLimit.ItemIndex := 1;

  B := TButton.Create(Bar);
  B.Parent := Bar;
  B.SetBounds(730, 9, 100, 30);
  B.Caption := 'Refresh';
  B.Default := True;
  B.OnClick := RefreshClick;

  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.Align := alBottom;
  FStatus.AlignWithMargins := True;
  FStatus.Margins.SetBounds(16, 6, 16, 8);

  FList := TListView.Create(Self);
  FList.Parent := Self;
  FList.Align := alClient;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.GridLines := True;
  AddColumn('When', 140);
  AddColumn('User', 110);
  AddColumn('Action', 130);
  AddColumn('Die serial', 110);
  AddColumn('Field', 110);
  AddColumn('Old value', 140);
  AddColumn('New value', 140);
  AddColumn('Details', 360);
end;

procedure TfrmAuditLog.FormShown(Sender: TObject);
begin
  LoadRows;
end;

procedure TfrmAuditLog.RefreshClick(Sender: TObject);
begin
  LoadRows;
end;

procedure TfrmAuditLog.FilterKeyPress(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    LoadRows;
  end;
end;

function TfrmAuditLog.BuildSql(const AFiltered: Boolean): string;
var
  Table, Cols, Where: string;
begin
  if FSource.ItemIndex = SRC_FLATBED then
  begin
    Table := 'FLATBED_DIE_AUDIT_LOG';
    Cols := 'CHANGED_AT, CHANGED_BY, ACTION, DIE_SERIAL_NO, FIELD_NAME, OLD_VALUE, NEW_VALUE, DETAILS, ID';
  end
  else
  begin
    Table := 'DIE_AUDIT_LOG';
    Cols := 'CHANGED_AT, CHANGED_BY, ACTION, DIE_SERIAL_NO, FIELD_NAME, OLD_VALUE, NEW_VALUE, DETAILS, ID';
  end;
  Where := '';
  if AFiltered then
    Where := ' WHERE CHANGED_BY CONTAINING :F OR ACTION CONTAINING :F' +
      ' OR DIE_SERIAL_NO CONTAINING :F OR DETAILS CONTAINING :F' +
      ' OR FIELD_NAME CONTAINING :F';
  Result := 'SELECT ' + Cols + ' FROM ' + Table + Where +
    ' ORDER BY CHANGED_AT DESC, ID DESC ROWS :N';
end;

procedure TfrmAuditLog.LoadRows;
var
  Q: TFDQuery;
  Item: TListItem;
  FilterText: string;
  Total: Integer;
begin
  FStatus.Font.Color := clWindowText;
  FList.Items.BeginUpdate;
  Q := TFDQuery.Create(nil);
  try
    try
      FList.Items.Clear;
      FilterText := Trim(FFilter.Text);
      Q.Connection := TDieVixConnectionManager.Instance.GetConnection;
      Q.SQL.Text := BuildSql(FilterText <> '');
      if FilterText <> '' then
        Q.ParamByName('F').AsString := FilterText;
      Q.ParamByName('N').AsInteger := StrToInt(FLimit.Text);
      Q.Open;
      Total := 0;
      while not Q.Eof do
      begin
        Item := FList.Items.Add;
        Item.Caption := FormatDateTime('yyyy-mm-dd hh:nn:ss', Q.FieldByName('CHANGED_AT').AsDateTime);
        Item.SubItems.Add(Q.FieldByName('CHANGED_BY').AsString);
        Item.SubItems.Add(Q.FieldByName('ACTION').AsString);
        Item.SubItems.Add(Q.FieldByName('DIE_SERIAL_NO').AsString);
        Item.SubItems.Add(Q.FieldByName('FIELD_NAME').AsString);
        Item.SubItems.Add(Q.FieldByName('OLD_VALUE').AsString);
        Item.SubItems.Add(Q.FieldByName('NEW_VALUE').AsString);
        Item.SubItems.Add(Q.FieldByName('DETAILS').AsString);
        Inc(Total);
        Q.Next;
      end;
      FStatus.Caption := Format('%d entries shown (newest first).', [Total]);
    except
      on E: Exception do
      begin
        FStatus.Font.Color := clMaroon;
        FStatus.Caption := 'Could not load audit log: ' + E.Message;
      end;
    end;
  finally
    Q.Free;
    FList.Items.EndUpdate;
  end;
end;

end.
