
unit mySkiaControls.Chart;

interface

uses
  Winapi.Messages,
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Math,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Skia,
  System.Skia,
  mySkiaControls.Types;

type
  TSkChartValues = TArray<Single>;

  TSkChartSeriesMetric = (
    csmCustom,
    csmCpu,
    csmMemory,
    csmDiskActive,
    csmDiskMBs,
    csmNetworkMBs
  );

  TSkChartPoint = class(TCollectionItem)
  private
    FValue: Single;
    procedure SetValue(const AValue: Single);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    property Value: Single read FValue write SetValue;
  end;

  TSkChartPoints = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkChartPoint;
    procedure SetItem(Index: Integer; const Value: TSkChartPoint);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkChartPoint;
    function ToArray: TSkChartValues;
    procedure FromArray(const AValues: TSkChartValues);
    property Items[Index: Integer]: TSkChartPoint read GetItem write SetItem; default;
  end;

  TSkChartSeriesItem = class(TCollectionItem)
  private
    FTitle: string;
    FColor: TAlphaColor;
    FLineWidth: Single;
    FFillAlpha: Byte;
    FVisible: Boolean;
    FMetric: TSkChartSeriesMetric;
    FTag: NativeInt;
    FPoints: TSkChartPoints;
    procedure SetTitle(const Value: string);
    procedure SetColor(const Value: TAlphaColor);
    procedure SetLineWidth(const Value: Single);
    procedure SetFillAlpha(const Value: Byte);
    procedure SetVisible(const Value: Boolean);
    procedure SetMetric(const Value: TSkChartSeriesMetric);
    procedure SetPoints(const Value: TSkChartPoints);
    function GetValues: TSkChartValues;
    procedure SetValues(const Value: TSkChartValues);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    procedure AddValue(const AValue: Single; AMaxPoints: Integer = 0);
    property Values: TSkChartValues read GetValues write SetValues;
  published
    property Title: string read FTitle write SetTitle;
    property Color: TAlphaColor read FColor write SetColor default $FF3B82F6;
    property LineWidth: Single read FLineWidth write SetLineWidth;
    property FillAlpha: Byte read FFillAlpha write SetFillAlpha default 28;
    property Visible: Boolean read FVisible write SetVisible default True;
    property Metric: TSkChartSeriesMetric read FMetric write SetMetric default csmCustom;
    property Tag: NativeInt read FTag write FTag default 0;
    property Points: TSkChartPoints read FPoints write SetPoints;
  end;

  TSkChartSeriesCollection = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkChartSeriesItem;
    procedure SetItem(Index: Integer; const Value: TSkChartSeriesItem);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkChartSeriesItem;
    property Items[Index: Integer]: TSkChartSeriesItem read GetItem write SetItem; default;
  end;

  TSkChartAxisLabel = class(TCollectionItem)
  private
    FText: string;
    procedure SetText(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    property Text: string read FText write SetText;
  end;

  TSkChartAxisLabels = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkChartAxisLabel;
    procedure SetItem(Index: Integer; const Value: TSkChartAxisLabel);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkChartAxisLabel;
    procedure SetLabels(const ALabels: TArray<string>);
    property Items[Index: Integer]: TSkChartAxisLabel read GetItem write SetItem; default;
  end;

  TSkChartTimeRangeItem = class(TCollectionItem)
  private
    FCaption: string;
    FTag: NativeInt;
    procedure SetCaption(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    property Caption: string read FCaption write SetCaption;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TSkChartTimeRanges = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkChartTimeRangeItem;
    procedure SetItem(Index: Integer; const Value: TSkChartTimeRangeItem);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkChartTimeRangeItem;
    procedure SetRanges(const ACaptions: TArray<string>);
    property Items[Index: Integer]: TSkChartTimeRangeItem read GetItem write SetItem; default;
  end;

  TSkChartRangeChangeEvent = procedure(Sender: TObject; AIndex: Integer;
    const ACaption: string) of object;

  TSkChartQueryMetricEvent = procedure(Sender: TObject; ASeries: TSkChartSeriesItem;
    AMetric: TSkChartSeriesMetric; var AValue: Single; var AAccept: Boolean) of object;

  TSkChart = class(TSkCustomWinControl)
  private
    FBackgroundColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FGridColor: TAlphaColor;
    FAxisTextColor: TAlphaColor;
    FLegendTextColor: TAlphaColor;
    FRangeContainerColor: TAlphaColor;
    FRangeActiveColor: TAlphaColor;
    FRangeHoverColor: TAlphaColor;
    FRangeTextColor: TAlphaColor;
    FRangeActiveTextColor: TAlphaColor;

    FDownRangeIndex: Integer;
    FDownLegendIndex: Integer;

    FCornerRadius: Single;
    FBorderWidth: Single;
    FShowBorder: Boolean;
    FShowLegend: Boolean;
    FShowTimeRanges: Boolean;
    FShowHorizontalGrid: Boolean;
    FShowVerticalGrid: Boolean;
    FSmoothLines: Boolean;
    FSmoothTension: Single;
    FToggleSeriesOnLegendClick: Boolean;
    FAutoPreviewByRange: Boolean;
    FReadOnly: Boolean;

    FMinValue: Single;
    FMaxValue: Single;
    FYAxisSteps: Integer;
    FYAxisSuffix: string;
    FAxisFontSize: Single;
    FLegendFontSize: Single;
    FRangeFontSize: Single;

    FSeries: TSkChartSeriesCollection;
    FXLabels: TSkChartAxisLabels;
    FTimeRanges: TSkChartTimeRanges;
    FActiveRangeIndex: Integer;
    FHoverRangeIndex: Integer;

    FLastDrawRect: TRectF;
    FRangeButtonRects: TArray<TRectF>;
    FLegendItemRects: TArray<TRectF>;
    FOnRangeChange: TSkChartRangeChangeEvent;
    FOnQueryMetricValue: TSkChartQueryMetricEvent;

    procedure SetBackgroundColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetGridColor(const Value: TAlphaColor);
    procedure SetAxisTextColor(const Value: TAlphaColor);
    procedure SetLegendTextColor(const Value: TAlphaColor);
    procedure SetRangeContainerColor(const Value: TAlphaColor);
    procedure SetRangeActiveColor(const Value: TAlphaColor);
    procedure SetRangeHoverColor(const Value: TAlphaColor);
    procedure SetRangeTextColor(const Value: TAlphaColor);
    procedure SetRangeActiveTextColor(const Value: TAlphaColor);

    procedure SetCornerRadius(const Value: Single);
    procedure SetBorderWidth(const Value: Single);
    procedure SetShowBorder(const Value: Boolean);
    procedure SetShowLegend(const Value: Boolean);
    procedure SetShowTimeRanges(const Value: Boolean);
    procedure SetShowHorizontalGrid(const Value: Boolean);
    procedure SetShowVerticalGrid(const Value: Boolean);
    procedure SetSmoothLines(const Value: Boolean);
    procedure SetSmoothTension(const Value: Single);
    procedure SetToggleSeriesOnLegendClick(const Value: Boolean);
    procedure SetAutoPreviewByRange(const Value: Boolean);
    procedure SetReadOnly(const Value: Boolean);

    procedure SetMinValue(const Value: Single);
    procedure SetMaxValue(const Value: Single);
    procedure SetYAxisSteps(const Value: Integer);
    procedure SetYAxisSuffix(const Value: string);
    procedure SetAxisFontSize(const Value: Single);
    procedure SetLegendFontSize(const Value: Single);
    procedure SetRangeFontSize(const Value: Single);

    procedure SetSeries(const Value: TSkChartSeriesCollection);
    procedure SetXLabels(const Value: TSkChartAxisLabels);
    procedure SetTimeRanges(const Value: TSkChartTimeRanges);
    procedure SetActiveRangeIndex(const Value: Integer);

    function MakeFont(const ASize: Single; ABold: Boolean): ISkFont;
    function MeasureTextWidth(const AFont: ISkFont; const AText: string): Single;
    function GetVisiblePointCount(const APointCount: Integer): Integer;
    procedure UpdateDefaultXLabelsForRange(const AIndex: Integer);
    procedure EnsureRangeButtonRects;
    function HitTestRange(const Pt: TPointF): Integer;
    procedure ApplyCursorForPoint(const Pt: TPointF);
    procedure RefreshControl;
    procedure BuildSeriesPaths(const APoints: TArray<TPointF>; ATopY, ABottomY: Single;
      out ALinePath, AFillPath: ISkPath);
    procedure DrawHeader(const ACanvas: ISkCanvas; const AInner: TRectF;
      out AHeaderBottom: Single);
    procedure DrawGridAndAxes(const ACanvas: ISkCanvas; const APlotRect: TRectF);
    procedure DrawSeries(const ACanvas: ISkCanvas; const APlotRect: TRectF);
    procedure DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
      const AOpacity: Single = 1.0);
    procedure PopulateSampleData;
  protected
    procedure Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
      const AOpacity: Single); override;
    procedure Resize; override;
    procedure WMSetCursor(var Message: TWMSetCursor); message WM_SETCURSOR;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure CMDesignHitTest(var Message: TCMDesignHitTest);
      message CM_DESIGNHITTEST;
    procedure ForceDesignRepaint;
    procedure WndProc(var Message: TMessage); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SampleMetrics(AMaxPoints: Integer = 0);
  published
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default $FF161B26;
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default $FF232B3B;
    property GridColor: TAlphaColor read FGridColor write SetGridColor default $FF202736;
    property AxisTextColor: TAlphaColor read FAxisTextColor write SetAxisTextColor default $FF94A3B8;
    property LegendTextColor: TAlphaColor read FLegendTextColor write SetLegendTextColor default $FFE2E8F0;
    property RangeContainerColor: TAlphaColor read FRangeContainerColor write SetRangeContainerColor default $FF1E2534;
    property RangeActiveColor: TAlphaColor read FRangeActiveColor write SetRangeActiveColor default $FF1D74F5;
    property RangeHoverColor: TAlphaColor read FRangeHoverColor write SetRangeHoverColor default $FF2A3447;
    property RangeTextColor: TAlphaColor read FRangeTextColor write SetRangeTextColor default $FF94A3B8;
    property RangeActiveTextColor: TAlphaColor read FRangeActiveTextColor write SetRangeActiveTextColor default $FFFFFFFF;

    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;
    property ShowBorder: Boolean read FShowBorder write SetShowBorder default True;
    property ShowLegend: Boolean read FShowLegend write SetShowLegend default True;
    property ShowTimeRanges: Boolean read FShowTimeRanges write SetShowTimeRanges default True;
    property ShowHorizontalGrid: Boolean read FShowHorizontalGrid write SetShowHorizontalGrid default True;
    property ShowVerticalGrid: Boolean read FShowVerticalGrid write SetShowVerticalGrid default True;
    property SmoothLines: Boolean read FSmoothLines write SetSmoothLines default True;
    property SmoothTension: Single read FSmoothTension write SetSmoothTension;
    property ToggleSeriesOnLegendClick: Boolean read FToggleSeriesOnLegendClick write SetToggleSeriesOnLegendClick default False;
    property AutoPreviewByRange: Boolean read FAutoPreviewByRange write SetAutoPreviewByRange default True;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;

    property MinValue: Single read FMinValue write SetMinValue;
    property MaxValue: Single read FMaxValue write SetMaxValue;
    property YAxisSteps: Integer read FYAxisSteps write SetYAxisSteps default 4;
    property YAxisSuffix: string read FYAxisSuffix write SetYAxisSuffix;
    property AxisFontSize: Single read FAxisFontSize write SetAxisFontSize;
    property LegendFontSize: Single read FLegendFontSize write SetLegendFontSize;
    property RangeFontSize: Single read FRangeFontSize write SetRangeFontSize;

    property Series: TSkChartSeriesCollection read FSeries write SetSeries;
    property XLabels: TSkChartAxisLabels read FXLabels write SetXLabels;
    property TimeRanges: TSkChartTimeRanges read FTimeRanges write SetTimeRanges;
    property ActiveRangeIndex: Integer read FActiveRangeIndex write SetActiveRangeIndex default 0;

    property OnRangeChange: TSkChartRangeChangeEvent read FOnRangeChange write FOnRangeChange;
    property OnQueryMetricValue: TSkChartQueryMetricEvent read FOnQueryMetricValue write FOnQueryMetricValue;
  end;

implementation

{ TSkChartPoint }

procedure TSkChartPoint.Assign(Source: TPersistent);
begin
  if Source is TSkChartPoint then
    FValue := TSkChartPoint(Source).FValue
  else
    inherited;
end;

function TSkChartPoint.GetDisplayName: string;
begin
  Result := Format('Point %d (%.2f)', [Index, FValue]);
end;

procedure TSkChartPoint.SetValue(const AValue: Single);
begin
  if not SameValue(FValue, AValue) then
  begin
    FValue := AValue;
    Changed(False);
  end;
end;

{ TSkChartPoints }

constructor TSkChartPoints.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartPoint);
end;

function TSkChartPoints.Add: TSkChartPoint;
begin
  Result := TSkChartPoint(inherited Add);
end;

function TSkChartPoints.GetItem(Index: Integer): TSkChartPoint;
begin
  Result := TSkChartPoint(inherited GetItem(Index));
end;

procedure TSkChartPoints.SetItem(Index: Integer; const Value: TSkChartPoint);
begin
  inherited SetItem(Index, Value);
end;

procedure TSkChartPoints.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChartSeriesItem then
    TSkChartSeriesItem(Owner).Changed(False);
end;

function TSkChartPoints.ToArray: TSkChartValues;
var
  I: Integer;
begin
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    Result[I] := Items[I].Value;
end;

procedure TSkChartPoints.FromArray(const AValues: TSkChartValues);
var
  I: Integer;
begin
  BeginUpdate;
  try
    Clear;
    for I := 0 to High(AValues) do
      Add.Value := AValues[I];
  finally
    EndUpdate;
  end;
end;

{ TSkChartSeriesItem }

constructor TSkChartSeriesItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FTitle := Format('Series %d', [Index + 1]);
  FColor := $FF3B82F6;
  FLineWidth := 2.4;
  FFillAlpha := 28;
  FVisible := True;
  FMetric := csmCustom;
  FTag := 0;
  FPoints := TSkChartPoints.Create(Self);
end;

destructor TSkChartSeriesItem.Destroy;
begin
  FPoints.Free;
  inherited;
end;

procedure TSkChartSeriesItem.Assign(Source: TPersistent);
var
  Src: TSkChartSeriesItem;
begin
  if Source is TSkChartSeriesItem then
  begin
    Src := TSkChartSeriesItem(Source);
    FTitle := Src.FTitle;
    FColor := Src.FColor;
    FLineWidth := Src.FLineWidth;
    FFillAlpha := Src.FFillAlpha;
    FVisible := Src.FVisible;
    FMetric := Src.FMetric;
    FTag := Src.FTag;
    FPoints.Assign(Src.FPoints);
    Changed(False);
  end
  else
    inherited;
end;

function TSkChartSeriesItem.GetDisplayName: string;
begin
  if FTitle <> '' then
    Result := Format('%s (%d pts)', [FTitle, FPoints.Count])
  else
    Result := inherited GetDisplayName;
end;

procedure TSkChartSeriesItem.AddValue(const AValue: Single; AMaxPoints: Integer);
begin
  FPoints.BeginUpdate;
  try
    if (AMaxPoints > 0) and (FPoints.Count >= AMaxPoints) then
      FPoints.Delete(0);
    FPoints.Add.Value := AValue;
  finally
    FPoints.EndUpdate;
  end;
end;

function TSkChartSeriesItem.GetValues: TSkChartValues;
begin
  Result := FPoints.ToArray;
end;

procedure TSkChartSeriesItem.SetValues(const Value: TSkChartValues);
begin
  FPoints.FromArray(Value);
end;

procedure TSkChartSeriesItem.SetTitle(const Value: string);
begin
  if FTitle <> Value then
  begin
    FTitle := Value;
    Changed(False);
  end;
end;

procedure TSkChartSeriesItem.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Changed(False);
  end;
end;

procedure TSkChartSeriesItem.SetLineWidth(const Value: Single);
var
  V: Single;
begin
  V := Max(0.5, Value);
  if not SameValue(FLineWidth, V) then
  begin
    FLineWidth := V;
    Changed(False);
  end;
end;

procedure TSkChartSeriesItem.SetFillAlpha(const Value: Byte);
begin
  if FFillAlpha <> Value then
  begin
    FFillAlpha := Value;
    Changed(False);
  end;
end;

procedure TSkChartSeriesItem.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

procedure TSkChartSeriesItem.SetMetric(const Value: TSkChartSeriesMetric);
begin
  if FMetric <> Value then
  begin
    FMetric := Value;
    Changed(False);
  end;
end;

procedure TSkChartSeriesItem.SetPoints(const Value: TSkChartPoints);
begin
  FPoints.Assign(Value);
end;

{ TSkChartSeriesCollection }

constructor TSkChartSeriesCollection.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartSeriesItem);
end;

function TSkChartSeriesCollection.Add: TSkChartSeriesItem;
begin
  Result := TSkChartSeriesItem(inherited Add);
end;

function TSkChartSeriesCollection.GetItem(Index: Integer): TSkChartSeriesItem;
begin
  Result := TSkChartSeriesItem(inherited GetItem(Index));
end;

procedure TSkChartSeriesCollection.SetItem(Index: Integer; const Value: TSkChartSeriesItem);
begin
  inherited SetItem(Index, Value);
end;

procedure TSkChartSeriesCollection.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChart then
    TSkChart(Owner).ForceDesignRepaint;
end;

{ TSkChartAxisLabel }

procedure TSkChartAxisLabel.Assign(Source: TPersistent);
begin
  if Source is TSkChartAxisLabel then
    FText := TSkChartAxisLabel(Source).FText
  else
    inherited;
end;

function TSkChartAxisLabel.GetDisplayName: string;
begin
  if FText <> '' then
    Result := FText
  else
    Result := inherited GetDisplayName;
end;

procedure TSkChartAxisLabel.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(False);
  end;
end;

{ TSkChartAxisLabels }

constructor TSkChartAxisLabels.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartAxisLabel);
end;

function TSkChartAxisLabels.Add: TSkChartAxisLabel;
begin
  Result := TSkChartAxisLabel(inherited Add);
end;

function TSkChartAxisLabels.GetItem(Index: Integer): TSkChartAxisLabel;
begin
  Result := TSkChartAxisLabel(inherited GetItem(Index));
end;

procedure TSkChartAxisLabels.SetItem(Index: Integer; const Value: TSkChartAxisLabel);
begin
  inherited SetItem(Index, Value);
end;

procedure TSkChartAxisLabels.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChart then
    TSkChart(Owner).ForceDesignRepaint;
end;

procedure TSkChartAxisLabels.SetLabels(const ALabels: TArray<string>);
var
  S: string;
begin
  BeginUpdate;
  try
    Clear;
    for S in ALabels do
      Add.Text := S;
  finally
    EndUpdate;
  end;
end;

{ TSkChartTimeRangeItem }

procedure TSkChartTimeRangeItem.Assign(Source: TPersistent);
begin
  if Source is TSkChartTimeRangeItem then
  begin
    FCaption := TSkChartTimeRangeItem(Source).FCaption;
    FTag := TSkChartTimeRangeItem(Source).FTag;
    Changed(False);
  end
  else
    inherited;
end;

function TSkChartTimeRangeItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

procedure TSkChartTimeRangeItem.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Changed(False);
  end;
end;

{ TSkChartTimeRanges }

constructor TSkChartTimeRanges.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartTimeRangeItem);
end;

function TSkChartTimeRanges.Add: TSkChartTimeRangeItem;
begin
  Result := TSkChartTimeRangeItem(inherited Add);
end;

function TSkChartTimeRanges.GetItem(Index: Integer): TSkChartTimeRangeItem;
begin
  Result := TSkChartTimeRangeItem(inherited GetItem(Index));
end;

procedure TSkChartTimeRanges.SetItem(Index: Integer; const Value: TSkChartTimeRangeItem);
begin
  inherited SetItem(Index, Value);
end;

procedure TSkChartTimeRanges.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChart then
    TSkChart(Owner).ForceDesignRepaint;
end;

procedure TSkChartTimeRanges.SetRanges(const ACaptions: TArray<string>);
var
  S: string;
begin
  BeginUpdate;
  try
    Clear;
    for S in ACaptions do
      Add.Caption := S;
  finally
    EndUpdate;
  end;
end;

{ TSkChart }

constructor TSkChart.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  FBackgroundColor           := $FF161B26;
  FBorderColor               := $FF232B3B;
  FGridColor                 := $FF202736;
  FAxisTextColor             := $FF94A3B8;
  FLegendTextColor           := $FFE2E8F0;
  FRangeContainerColor       := $FF1E2534;
  FRangeActiveColor          := $FF1D74F5;
  FRangeHoverColor           := $FF2A3447;
  FRangeTextColor            := $FF94A3B8;
  FRangeActiveTextColor      := $FFFFFFFF;

  FCornerRadius              := 12;
  FBorderWidth               := 1;
  FShowBorder                := True;
  FShowLegend                := True;
  FShowTimeRanges            := True;
  FShowHorizontalGrid        := True;
  FShowVerticalGrid          := True;
  FSmoothLines               := True;
  FSmoothTension             := 0.85;
  FToggleSeriesOnLegendClick := False;
  FAutoPreviewByRange        := True;
  FReadOnly                  := False;

  FMinValue                  := 0;
  FMaxValue                  := 100;
  FYAxisSteps                := 4;
  FYAxisSuffix               := '%';
  FAxisFontSize              := 11;
  FLegendFontSize            := 12;
  FRangeFontSize             := 11.5;

  FActiveRangeIndex          := 0;
  FHoverRangeIndex           := -1;
  FLastDrawRect              := RectF(0, 0, 680, 270);

  FDownRangeIndex := -1;
  FDownLegendIndex := -1;

  FSeries := TSkChartSeriesCollection.Create(Self);
  FXLabels := TSkChartAxisLabels.Create(Self);
  FTimeRanges := TSkChartTimeRanges.Create(Self);

  PopulateSampleData;

  Width := 680;
  Height := 270;
  DoubleBuffered := True;
  ControlStyle := ControlStyle + [csOpaque];
end;

destructor TSkChart.Destroy;
begin
  FTimeRanges.Free;
  FXLabels.Free;
  FSeries.Free;
  inherited;
end;

procedure TSkChart.PopulateSampleData;
var
  S: TSkChartSeriesItem;
begin
  FTimeRanges.SetRanges(['1h', '6h', '24h', '7d']);
  UpdateDefaultXLabelsForRange(FActiveRangeIndex);

  S := FSeries.Add;
  S.Title := 'CPU';
  S.Metric := csmCpu;
  S.Color := $FF2589F5;
  S.FillAlpha := 34;
  S.Values := [
    30.0, 41.0, 48.0, 46.5, 55.0, 56.5, 65.0, 62.0, 49.0, 45.0,
    37.0, 38.0, 34.5, 42.0, 46.5, 51.0, 59.0, 66.5, 63.0, 57.5,
    43.0, 36.5, 38.0, 49.5, 51.0, 45.0, 44.5, 47.0, 54.0, 56.0
  ];

  S := FSeries.Add;
  S.Title := 'Memory';
  S.Metric := csmMemory;
  S.Color := $FF22C55E;
  S.FillAlpha := 24;
  S.Values := [
    57.0, 67.0, 71.0, 77.5, 83.0, 78.0, 75.5, 76.0, 69.0, 66.0,
    63.5, 68.0, 71.5, 78.0, 81.5, 82.0, 87.5, 85.0, 86.0, 77.5,
    72.0, 67.5, 66.5, 75.5, 83.0, 80.5, 76.0, 78.0, 74.0, 70.0
  ];

  S := FSeries.Add;
  S.Title := 'Disk';
  S.Metric := csmDiskActive;
  S.Color := $FFF59E0B;
  S.FillAlpha := 24;
  S.Values := [
    10.0, 18.5, 19.0, 25.0, 29.5, 35.5, 29.0, 30.0, 20.5, 19.0,
    13.5, 16.0, 15.0, 22.0, 28.5, 28.0, 36.0, 40.0, 33.5, 30.5,
    22.0, 20.0, 27.0, 33.0, 32.0, 25.5, 26.5, 31.0, 29.0, 32.5, 28.0
  ];
end;

procedure TSkChart.SampleMetrics(AMaxPoints: Integer);
var
  I: Integer;
  Item: TSkChartSeriesItem;
  Val, MinV, MaxV: Single;
  Accept: Boolean;
begin
  if (not Assigned(FOnQueryMetricValue)) or (FSeries.Count = 0) then
    Exit;

  MinV := Min(FMinValue, FMaxValue);
  MaxV := Max(FMinValue, FMaxValue);

  for I := 0 to FSeries.Count - 1 do
  begin
    Item := FSeries[I];
    Val := 0.0;
    Accept := Item.Metric <> csmCustom;
    FOnQueryMetricValue(Self, Item, Item.Metric, Val, Accept);
    if Accept then
      Item.AddValue(EnsureRange(Val, MinV, MaxV), AMaxPoints);
  end;
end;

function TSkChart.GetVisiblePointCount(const APointCount: Integer): Integer;
var
  RangePointCount: Integer;
begin
  if APointCount <= 0 then
    Exit(0);

  if not FAutoPreviewByRange then
    Exit(APointCount);

  case FActiveRangeIndex of
    0: RangePointCount := 5;
    1: RangePointCount := 10;
    2: RangePointCount := 20;
  else
    RangePointCount := APointCount;
  end;

  Result := Min(APointCount, RangePointCount);
end;

procedure TSkChart.UpdateDefaultXLabelsForRange(const AIndex: Integer);
begin
  case AIndex of
    0: FXLabels.SetLabels(['10:00', '10:15', '10:30', '10:45', '11:00']);
    1: FXLabels.SetLabels(['05:00', '06:30', '08:00', '09:30', '11:00']);
    2: FXLabels.SetLabels(['12:00', '18:00', '00:00', '06:00', '12:00']);
    3: FXLabels.SetLabels(['Lun', 'Mie', 'Vin', 'Sâm', 'Dum']);
  else
    FXLabels.SetLabels(['T-4', 'T-3', 'T-2', 'T-1', 'Acum']);
  end;
end;

procedure TSkChart.RefreshControl;
begin
  if HandleAllocated then
    Redraw;
end;

procedure TSkChart.EnsureRangeButtonRects;
var
  R, Inner: TRectF;
  RangeFont: ISkFont;
  I: Integer;
  PillH, PillGap, ContainerW, ContainerX, ContainerY, BtnX,
    PillW, TextW: Single;
begin
  if (not FShowTimeRanges) or (FTimeRanges.Count = 0) then
  begin
    SetLength(FRangeButtonRects, 0);
    Exit;
  end;

  if (FLastDrawRect.Width > 0) and (FLastDrawRect.Height > 0) then
    R := FLastDrawRect
  else
    R := RectF(0, 0, Width, Height);

  Inner := RectF(R.Left + 16, R.Top + 14, R.Right - 18, R.Bottom - 14);
  RangeFont := MakeFont(FRangeFontSize, True);

  PillH := Max(26, FRangeFontSize + 15);
  ContainerY := Inner.Top;
  PillGap := 4;
  ContainerW := 6;

  for I := 0 to FTimeRanges.Count - 1 do
  begin
    TextW := MeasureTextWidth(RangeFont, FTimeRanges[I].Caption);
    PillW := Max(38, TextW + 20);
    ContainerW := ContainerW + PillW;
    if I < FTimeRanges.Count - 1 then
      ContainerW := ContainerW + PillGap;
  end;

  ContainerW := ContainerW + 3;
  ContainerX := Inner.Right - ContainerW;

  SetLength(FRangeButtonRects, FTimeRanges.Count);
  BtnX := ContainerX + 3;

  for I := 0 to FTimeRanges.Count - 1 do
  begin
    TextW := MeasureTextWidth(RangeFont, FTimeRanges[I].Caption);
    PillW := Max(38, TextW + 20);
    FRangeButtonRects[I] := RectF(
      BtnX,
      ContainerY + 3,
      BtnX + PillW,
      ContainerY + 3 + PillH
    );
    BtnX := BtnX + PillW + PillGap;
  end;
end;

function TSkChart.HitTestRange(const Pt: TPointF): Integer;
var
  I: Integer;
begin
  Result := -1;

  if FReadOnly or (not FShowTimeRanges) then
    Exit;

  for I := 0 to High(FRangeButtonRects) do
    if FRangeButtonRects[I].Contains(Pt) then
      Exit(I);
end;

procedure TSkChart.ApplyCursorForPoint(const Pt: TPointF);
var
  HitIdx, I: Integer;
  OverLegend: Boolean;
begin
  if FReadOnly then
  begin
    Cursor := crDefault;
    Exit;
  end;

  HitIdx := HitTestRange(Pt);
  if HitIdx >= 0 then
  begin
    Cursor := crHandPoint;
    Exit;
  end;

  OverLegend := False;
  if FToggleSeriesOnLegendClick and FShowLegend then
    for I := 0 to High(FLegendItemRects) do
      if FLegendItemRects[I].Contains(Pt) then
      begin
        OverLegend := True;
        Break;
      end;

  if OverLegend then
    Cursor := crHandPoint
  else
    Cursor := crDefault;
end;

function TSkChart.MakeFont(const ASize: Single; ABold: Boolean): ISkFont;
var
  Typeface: ISkTypeface;
  FontName: string;
begin
  if ABold then
    FontName := 'Segoe UI Semibold'
  else
    FontName := 'Segoe UI';

  Typeface := TSkTypeface.MakeFromName(FontName, TSkFontStyle.Normal);
  Result := TSkFont.Create(Typeface, ASize);
end;

function TSkChart.MeasureTextWidth(const AFont: ISkFont; const AText: string): Single;
var
  Bounds: TRectF;
begin
  if AText = '' then
    Exit(0);

  AFont.MeasureText(AText, Bounds);
  Result := Bounds.Width;
end;

procedure TSkChart.DrawHeader(const ACanvas: ISkCanvas; const AInner: TRectF;
  out AHeaderBottom: Single);
var
  LegendFont, RangeFont: ISkFont;
  Paint: ISkPaint;
  I: Integer;
  CurX, CenterY, DotRadius, ItemWidth, TextW: Single;
  PillH, PillW, PillGap, ContainerW, ContainerH, ContainerX, ContainerY,
    BtnX: Single;
  ContainerRect, BtnRect: TRectF;
  IsActive, IsHover: Boolean;
begin
  SetLength(FLegendItemRects, 0);
  SetLength(FRangeButtonRects, 0);

  if (not FShowLegend) and (not FShowTimeRanges) then
  begin
    AHeaderBottom := AInner.Top;
    Exit;
  end;

  LegendFont := MakeFont(FLegendFontSize, False);
  RangeFont := MakeFont(FRangeFontSize, True);

  PillH := Max(26, FRangeFontSize + 15);
  ContainerH := PillH + 6;
  ContainerY := AInner.Top;
  CenterY := ContainerY + ContainerH * 0.5;

  if FShowTimeRanges and (FTimeRanges.Count > 0) then
  begin
    SetLength(FRangeButtonRects, FTimeRanges.Count);
    PillGap := 4;
    ContainerW := 6;

    for I := 0 to FTimeRanges.Count - 1 do
    begin
      TextW := MeasureTextWidth(RangeFont, FTimeRanges[I].Caption);
      PillW := Max(38, TextW + 20);
      ContainerW := ContainerW + PillW;
      if I < FTimeRanges.Count - 1 then
        ContainerW := ContainerW + PillGap;
    end;

    ContainerW := ContainerW + 3;
    ContainerX := AInner.Right - ContainerW;

    ContainerRect := RectF(
      ContainerX,
      ContainerY,
      AInner.Right,
      ContainerY + ContainerH
    );

    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Color := FRangeContainerColor;
    ACanvas.DrawRoundRect(ContainerRect, 8, 8, Paint);

    BtnX := ContainerX + 3;

    for I := 0 to FTimeRanges.Count - 1 do
    begin
      TextW := MeasureTextWidth(RangeFont, FTimeRanges[I].Caption);
      PillW := Max(38, TextW + 20);

      BtnRect := RectF(
        BtnX,
        ContainerY + 3,
        BtnX + PillW,
        ContainerY + 3 + PillH
      );

      FRangeButtonRects[I] := BtnRect;

      IsActive := I = FActiveRangeIndex;
      IsHover := (not FReadOnly) and
        (I = FHoverRangeIndex) and (not IsActive);

      if IsActive or IsHover then
      begin
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;

        if IsActive then
          Paint.Color := FRangeActiveColor
        else
          Paint.Color := FRangeHoverColor;

        ACanvas.DrawRoundRect(BtnRect, 6, 6, Paint);
      end;

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;

      if IsActive then
        Paint.Color := FRangeActiveTextColor
      else
        Paint.Color := FRangeTextColor;

      ACanvas.DrawSimpleText(
        FTimeRanges[I].Caption,
        BtnRect.Left + (BtnRect.Width - TextW) * 0.5,
        CenterY + FRangeFontSize * 0.36,
        RangeFont,
        Paint
      );

      BtnX := BtnX + PillW + PillGap;
    end;
  end;

  if FShowLegend and (FSeries.Count > 0) then
  begin
    SetLength(FLegendItemRects, FSeries.Count);
    DotRadius := Max(4.5, FLegendFontSize * 0.42);
    CurX := AInner.Left + 44;

    for I := 0 to FSeries.Count - 1 do
    begin
      TextW := MeasureTextWidth(LegendFont, FSeries[I].Title);
      ItemWidth := DotRadius * 2 + 8 + TextW;

      FLegendItemRects[I] := RectF(
        CurX - 4,
        CenterY - ContainerH * 0.5,
        CurX + ItemWidth + 4,
        CenterY + ContainerH * 0.5
      );

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FSeries[I].Color;

      if not FSeries[I].Visible then
        Paint.Alpha := 80;

      ACanvas.DrawCircle(CurX + DotRadius, CenterY, DotRadius, Paint);

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FLegendTextColor;

      if not FSeries[I].Visible then
        Paint.Alpha := 100;

      ACanvas.DrawSimpleText(
        FSeries[I].Title,
        CurX + DotRadius * 2 + 8,
        CenterY + FLegendFontSize * 0.36,
        LegendFont,
        Paint
      );

      CurX := CurX + ItemWidth + 18;
    end;
  end;

  AHeaderBottom := ContainerY + ContainerH;
end;

procedure TSkChart.DrawGridAndAxes(const ACanvas: ISkCanvas; const APlotRect: TRectF);
var
  AxisFont: ISkFont;
  GridPaint, TextPaint: ISkPaint;
  I, Steps, LabelCount: Integer;
  T, Y, X, Val, TextW: Single;
  LabelStr: string;
begin
  AxisFont := MakeFont(FAxisFontSize, False);

  GridPaint := TSkPaint.Create;
  GridPaint.AntiAlias := True;
  GridPaint.Color := FGridColor;
  GridPaint.Style := TSkPaintStyle.Stroke;
  GridPaint.StrokeWidth := 1.0;

  TextPaint := TSkPaint.Create;
  TextPaint.AntiAlias := True;
  TextPaint.Color := FAxisTextColor;

  Steps := Max(1, FYAxisSteps);

  for I := 0 to Steps do
  begin
    T := I / Steps;
    Y := APlotRect.Bottom - T * APlotRect.Height;

    if FShowHorizontalGrid then
      ACanvas.DrawLine(APlotRect.Left, Y, APlotRect.Right, Y, GridPaint);

    Val := FMinValue + T * (FMaxValue - FMinValue);
    LabelStr := Format('%.0f%s', [Val, FYAxisSuffix]);
    TextW := MeasureTextWidth(AxisFont, LabelStr);

    ACanvas.DrawSimpleText(
      LabelStr,
      APlotRect.Left - TextW - 12,
      Y + FAxisFontSize * 0.36,
      AxisFont,
      TextPaint
    );
  end;

  LabelCount := FXLabels.Count;

  if LabelCount > 0 then
  begin
    for I := 0 to LabelCount - 1 do
    begin
      if LabelCount = 1 then
        X := APlotRect.Left + APlotRect.Width * 0.5
      else
        X := APlotRect.Left + (I / (LabelCount - 1)) * APlotRect.Width;

      if FShowVerticalGrid then
        ACanvas.DrawLine(X, APlotRect.Top, X, APlotRect.Bottom, GridPaint);

      LabelStr := FXLabels[I].Text;

      if LabelStr <> '' then
      begin
        TextW := MeasureTextWidth(AxisFont, LabelStr);

        ACanvas.DrawSimpleText(
          LabelStr,
          X - TextW * 0.5,
          APlotRect.Bottom + FAxisFontSize + 10,
          AxisFont,
          TextPaint
        );
      end;
    end;
  end;
end;

procedure TSkChart.BuildSeriesPaths(const APoints: TArray<TPointF>; ATopY, ABottomY: Single;
  out ALinePath, AFillPath: ISkPath);
var
  LineBuilder, FillBuilder: ISkPathBuilder;
  I, LastIdx: Integer;
  P0, P1, P2, P3, C1, C2: TPointF;
  TensionFactor, MinY, MaxY: Single;
begin
  LastIdx := High(APoints);
  if LastIdx < 1 then
  begin
    ALinePath := nil;
    AFillPath := nil;
    Exit;
  end;

  LineBuilder := TSkPathBuilder.Create;
  FillBuilder := TSkPathBuilder.Create;

  MinY := Min(ATopY, ABottomY);
  MaxY := Max(ATopY, ABottomY);

  LineBuilder.MoveTo(APoints[0].X, APoints[0].Y);
  FillBuilder.MoveTo(APoints[0].X, ABottomY);
  FillBuilder.LineTo(APoints[0].X, APoints[0].Y);

  if (not FSmoothLines) or (LastIdx < 2) then
  begin
    for I := 1 to LastIdx do
    begin
      LineBuilder.LineTo(APoints[I].X, APoints[I].Y);
      FillBuilder.LineTo(APoints[I].X, APoints[I].Y);
    end;
  end
  else
  begin
    TensionFactor := EnsureRange(FSmoothTension, 0.0, 1.5) / 6.0;

    for I := 0 to LastIdx - 1 do
    begin
      if I = 0 then
        P0 := APoints[0]
      else
        P0 := APoints[I - 1];

      P1 := APoints[I];
      P2 := APoints[I + 1];

      if I + 2 <= LastIdx then
        P3 := APoints[I + 2]
      else
        P3 := APoints[LastIdx];

      C1 := TPointF.Create(
        P1.X + (P2.X - P0.X) * TensionFactor,
        EnsureRange(P1.Y + (P2.Y - P0.Y) * TensionFactor, MinY, MaxY)
      );

      C2 := TPointF.Create(
        P2.X - (P3.X - P1.X) * TensionFactor,
        EnsureRange(P2.Y - (P3.Y - P1.Y) * TensionFactor, MinY, MaxY)
      );

      LineBuilder.CubicTo(C1.X, C1.Y, C2.X, C2.Y, P2.X, P2.Y);
      FillBuilder.CubicTo(C1.X, C1.Y, C2.X, C2.Y, P2.X, P2.Y);
    end;
  end;

  FillBuilder.LineTo(APoints[LastIdx].X, ABottomY);
  FillBuilder.Close;

  ALinePath := LineBuilder.Detach;
  AFillPath := FillBuilder.Detach;
end;

procedure TSkChart.DrawSeries(const ACanvas: ISkCanvas; const APlotRect: TRectF);
var
  SIdx, PIdx, PtCount, StartIndex, SourceIndex: Integer;
  Item: TSkChartSeriesItem;
  Pts: TArray<TPointF>;
  SpanV, RawVal, NormY, X, Y: Single;
  LinePath, FillPath: ISkPath;
  Paint: ISkPaint;
  TopCol, BotCol: TAlphaColor;
begin
  SpanV := FMaxValue - FMinValue;

  if SameValue(SpanV, 0) then
    SpanV := 1.0;

  ACanvas.Save;
  try
    ACanvas.ClipRect(RectF(
      APlotRect.Left,
      APlotRect.Top,
      APlotRect.Right,
      APlotRect.Bottom
    ));

    for SIdx := 0 to FSeries.Count - 1 do
    begin
      Item := FSeries[SIdx];

      if not Item.Visible then
        Continue;

      PtCount := GetVisiblePointCount(Item.Points.Count);

      if PtCount < 2 then
        Continue;

      StartIndex := Item.Points.Count - PtCount;
      SetLength(Pts, PtCount);

      for PIdx := 0 to PtCount - 1 do
      begin
        SourceIndex := StartIndex + PIdx;

        X := APlotRect.Left +
          (PIdx / (PtCount - 1)) * APlotRect.Width;

        RawVal := Item.Points[SourceIndex].Value;
        NormY := EnsureRange((RawVal - FMinValue) / SpanV, 0.0, 1.0);
        Y := APlotRect.Bottom - NormY * APlotRect.Height;

        Pts[PIdx] := TPointF.Create(X, Y);
      end;

      BuildSeriesPaths(Pts, APlotRect.Top, APlotRect.Bottom, LinePath, FillPath);

      if (LinePath = nil) or (FillPath = nil) then
        Continue;

      if Item.FillAlpha > 0 then
      begin
        TopCol := (Item.Color and $00FFFFFF) or
          (Cardinal(Item.FillAlpha) shl 24);
        BotCol := Item.Color and $00FFFFFF;

        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Style := TSkPaintStyle.Fill;
        Paint.Shader := TSkShader.MakeGradientLinear(
          TPointF.Create(APlotRect.Left, APlotRect.Top),
          TPointF.Create(APlotRect.Left, APlotRect.Bottom),
          [TopCol, BotCol],
          nil,
          TSkTileMode.Clamp
        );

        ACanvas.DrawPath(FillPath, Paint);
      end;

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Style := TSkPaintStyle.Stroke;
      Paint.StrokeWidth := Item.LineWidth;
      Paint.StrokeCap := TSkStrokeCap.Round;
      Paint.StrokeJoin := TSkStrokeJoin.Round;
      Paint.Color := Item.Color;

      ACanvas.DrawPath(LinePath, Paint);
    end;
  finally
    ACanvas.Restore;
  end;
end;

procedure TSkChart.DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
  const AOpacity: Single);
var
  R, Inner, PlotRect: TRectF;
  CardRRect: ISkRoundRect;
  Paint, LayerPaint: ISkPaint;
  AxisFont: ISkFont;
  UsedLayer: Boolean;
  HeaderBottom, LeftAxisW, BottomAxisH: Single;
begin
  if AOpacity <= 0 then
    Exit;

  UsedLayer := False;

  if AOpacity < 1 then
  begin
    LayerPaint := TSkPaint.Create;
    LayerPaint.Alpha := Round(AOpacity * 255);
    ACanvas.SaveLayer(LayerPaint);
    UsedLayer := True;
  end;

  try
    R := ARect;
    FLastDrawRect := R;
    CardRRect := TSkRoundRect.Create(R, FCornerRadius, FCornerRadius);

    ACanvas.Save;
    try
      ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FBackgroundColor;
      ACanvas.DrawRoundRect(CardRRect, Paint);

      Inner := RectF(
        R.Left + 16,
        R.Top + 14,
        R.Right - 18,
        R.Bottom - 14
      );

      DrawHeader(ACanvas, Inner, HeaderBottom);

      AxisFont := MakeFont(FAxisFontSize, False);
      LeftAxisW := MeasureTextWidth(
        AxisFont,
        Format('%.0f%s', [FMaxValue, FYAxisSuffix])
      ) + 14;

      BottomAxisH := FAxisFontSize + 14;

      PlotRect := RectF(
        Inner.Left + LeftAxisW,
        HeaderBottom + 16,
        Inner.Right - 6,
        Inner.Bottom - BottomAxisH
      );

      if (PlotRect.Width > 10) and (PlotRect.Height > 10) then
      begin
        DrawGridAndAxes(ACanvas, PlotRect);
        DrawSeries(ACanvas, PlotRect);
      end;
    finally
      ACanvas.Restore;
    end;

    if FShowBorder and (FBorderWidth > 0) then
    begin
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FBorderColor;
      Paint.StrokeWidth := FBorderWidth;
      Paint.Style := TSkPaintStyle.Stroke;
      ACanvas.DrawRoundRect(CardRRect, Paint);
    end;
  finally
    if UsedLayer then
      ACanvas.Restore;
  end;
end;

procedure TSkChart.Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
  const AOpacity: Single);
begin
  DrawTo(ACanvas, ADest, AOpacity);
end;

procedure TSkChart.Resize;
begin
  inherited;
  SetLength(FRangeButtonRects, 0);
  RefreshControl;
end;

procedure TSkChart.ForceDesignRepaint;
begin
  if csDesigning in ComponentState then
    Redraw
  else
    RefreshControl;
end;

procedure TSkChart.CMDesignHitTest(var Message: TCMDesignHitTest);
var
  Pt: TPointF;
begin
  Message.Result := 0;

  if FReadOnly or (not FShowTimeRanges) or (FTimeRanges.Count = 0) then
    Exit;

  EnsureRangeButtonRects;

  Pt := TPointF.Create(Message.Pos.X, Message.Pos.Y);

  if HitTestRange(Pt) >= 0 then
    Message.Result := 1;
end;


procedure TSkChart.WndProc(var Message: TMessage);
var
  Pt: TPointF;
  CurPos: TPoint;
  HitIdx, I: Integer;
begin
  case Message.Msg of

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
      begin
        SetCapture(Handle);

        FDownRangeIndex := -1;
        FDownLegendIndex := -1;

        if not FReadOnly then
        begin
          GetCursorPos(CurPos);
          Winapi.Windows.ScreenToClient(Handle, CurPos);
          Pt := TPointF.Create(CurPos.X, CurPos.Y);

          EnsureRangeButtonRects;

          HitIdx := HitTestRange(Pt);

          if HitIdx >= 0 then
            FDownRangeIndex := HitIdx
          else if FToggleSeriesOnLegendClick and FShowLegend then
          begin
            for I := 0 to High(FLegendItemRects) do
            begin
              if (I < FSeries.Count) and
                 FLegendItemRects[I].Contains(Pt) then
              begin
                FDownLegendIndex := I;
                Break;
              end;
            end;
          end;
        end;

        Message.Result := 0;
        Exit;
      end;

    WM_LBUTTONUP:
      begin
        // Preserve the pressed targets before releasing capture.
        HitIdx := FDownRangeIndex;
        I := FDownLegendIndex;

        if GetCapture = Handle then
          ReleaseCapture;

        FDownRangeIndex := -1;
        FDownLegendIndex := -1;

        if not FReadOnly then
        begin
          GetCursorPos(CurPos);
          Winapi.Windows.ScreenToClient(Handle, CurPos);
          Pt := TPointF.Create(CurPos.X, CurPos.Y);

          EnsureRangeButtonRects;

          // Activate the range only when down and up
          // occurred on the same range button.
          if HitIdx >= 0 then
          begin
            if HitTestRange(Pt) = HitIdx then
            begin
              SetActiveRangeIndex(HitIdx);
              ApplyCursorForPoint(Pt);
            end;
          end
          // Toggle the legend item only when down and up
          // occurred on the same legend item.
          else if (I >= 0) and
                  FToggleSeriesOnLegendClick and
                  FShowLegend and
                  (I < Length(FLegendItemRects)) and
                  (I < FSeries.Count) then
          begin
            if FLegendItemRects[I].Contains(Pt) then
            begin
              FSeries[I].Visible := not FSeries[I].Visible;
              ApplyCursorForPoint(Pt);
            end;
          end;
        end;

        Message.Result := 0;
        Exit;
      end;

    WM_MOUSEMOVE:
      begin
        GetCursorPos(CurPos);
        Winapi.Windows.ScreenToClient(Handle, CurPos);
        Pt := TPointF.Create(CurPos.X, CurPos.Y);

        if FReadOnly then
        begin
          if FHoverRangeIndex <> -1 then
          begin
            FHoverRangeIndex := -1;
            RefreshControl;
          end;

          Cursor := crDefault;
        end
        else
        begin
          EnsureRangeButtonRects;

          HitIdx := HitTestRange(Pt);

          if HitIdx <> FHoverRangeIndex then
          begin
            FHoverRangeIndex := HitIdx;
            RefreshControl;
          end;

          ApplyCursorForPoint(Pt);
        end;

        Message.Result := 0;
        Exit;
      end;

    WM_CAPTURECHANGED:
      begin
        FDownRangeIndex := -1;
        FDownLegendIndex := -1;

        inherited WndProc(Message);
        Exit;
      end;
  end;

  inherited WndProc(Message);
end;


procedure TSkChart.WMSetCursor(var Message: TWMSetCursor);
var
  ClientPt: TPoint;
begin
  if Message.HitTest = HTCLIENT then
  begin
    ClientPt := ScreenToClient(Mouse.CursorPos);
    ApplyCursorForPoint(TPointF.Create(ClientPt.X, ClientPt.Y));
    Winapi.Windows.SetCursor(Screen.Cursors[Cursor]);
    Message.Result := 1;
    Exit;
  end;

  inherited;
end;

procedure TSkChart.CMMouseLeave(var Message: TMessage);
begin
  inherited;

  if FHoverRangeIndex <> -1 then
  begin
    FHoverRangeIndex := -1;
    RefreshControl;
  end;

  Cursor := crDefault;
end;

{ Property setters }

procedure TSkChart.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetGridColor(const Value: TAlphaColor);
begin
  if FGridColor <> Value then
  begin
    FGridColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetAxisTextColor(const Value: TAlphaColor);
begin
  if FAxisTextColor <> Value then
  begin
    FAxisTextColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetLegendTextColor(const Value: TAlphaColor);
begin
  if FLegendTextColor <> Value then
  begin
    FLegendTextColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetRangeContainerColor(const Value: TAlphaColor);
begin
  if FRangeContainerColor <> Value then
  begin
    FRangeContainerColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetRangeActiveColor(const Value: TAlphaColor);
begin
  if FRangeActiveColor <> Value then
  begin
    FRangeActiveColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetRangeHoverColor(const Value: TAlphaColor);
begin
  if FRangeHoverColor <> Value then
  begin
    FRangeHoverColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetRangeTextColor(const Value: TAlphaColor);
begin
  if FRangeTextColor <> Value then
  begin
    FRangeTextColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetRangeActiveTextColor(const Value: TAlphaColor);
begin
  if FRangeActiveTextColor <> Value then
  begin
    FRangeActiveTextColor := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    FCornerRadius := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetBorderWidth(const Value: Single);
begin
  if not SameValue(FBorderWidth, Value) then
  begin
    FBorderWidth := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetShowBorder(const Value: Boolean);
begin
  if FShowBorder <> Value then
  begin
    FShowBorder := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetShowLegend(const Value: Boolean);
begin
  if FShowLegend <> Value then
  begin
    FShowLegend := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetShowTimeRanges(const Value: Boolean);
begin
  if FShowTimeRanges <> Value then
  begin
    FShowTimeRanges := Value;
    SetLength(FRangeButtonRects, 0);
    FHoverRangeIndex := -1;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetShowHorizontalGrid(const Value: Boolean);
begin
  if FShowHorizontalGrid <> Value then
  begin
    FShowHorizontalGrid := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetShowVerticalGrid(const Value: Boolean);
begin
  if FShowVerticalGrid <> Value then
  begin
    FShowVerticalGrid := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetSmoothLines(const Value: Boolean);
begin
  if FSmoothLines <> Value then
  begin
    FSmoothLines := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetSmoothTension(const Value: Single);
var
  V: Single;
begin
  V := EnsureRange(Value, 0.0, 1.5);

  if not SameValue(FSmoothTension, V) then
  begin
    FSmoothTension := V;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetToggleSeriesOnLegendClick(const Value: Boolean);
begin
  if FToggleSeriesOnLegendClick <> Value then
  begin
    FToggleSeriesOnLegendClick := Value;

    if not FToggleSeriesOnLegendClick then
      Cursor := crDefault;

    RefreshControl;
  end;
end;

procedure TSkChart.SetAutoPreviewByRange(const Value: Boolean);
begin
  if FAutoPreviewByRange <> Value then
  begin
    FAutoPreviewByRange := Value;
    RefreshControl;
  end;
end;

procedure TSkChart.SetReadOnly(const Value: Boolean);
begin
  if FReadOnly <> Value then
  begin
    FReadOnly := Value;

    if FReadOnly then
    begin
      FHoverRangeIndex := -1;
      Cursor := crDefault;
    end;

    RefreshControl;
  end;
end;

procedure TSkChart.SetMinValue(const Value: Single);
begin
  if not SameValue(FMinValue, Value) then
  begin
    FMinValue := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetMaxValue(const Value: Single);
begin
  if not SameValue(FMaxValue, Value) then
  begin
    FMaxValue := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetYAxisSteps(const Value: Integer);
var
  V: Integer;
begin
  V := Max(1, Value);

  if FYAxisSteps <> V then
  begin
    FYAxisSteps := V;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetYAxisSuffix(const Value: string);
begin
  if FYAxisSuffix <> Value then
  begin
    FYAxisSuffix := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetAxisFontSize(const Value: Single);
begin
  if not SameValue(FAxisFontSize, Value) then
  begin
    FAxisFontSize := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetLegendFontSize(const Value: Single);
begin
  if not SameValue(FLegendFontSize, Value) then
  begin
    FLegendFontSize := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetRangeFontSize(const Value: Single);
begin
  if not SameValue(FRangeFontSize, Value) then
  begin
    FRangeFontSize := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkChart.SetSeries(const Value: TSkChartSeriesCollection);
begin
  FSeries.Assign(Value);
end;

procedure TSkChart.SetXLabels(const Value: TSkChartAxisLabels);
begin
  FXLabels.Assign(Value);
end;

procedure TSkChart.SetTimeRanges(const Value: TSkChartTimeRanges);
begin
  FTimeRanges.Assign(Value);

  if FTimeRanges.Count = 0 then
    FActiveRangeIndex := -1
  else if (FActiveRangeIndex < 0) or (FActiveRangeIndex >= FTimeRanges.Count) then
    SetActiveRangeIndex(0);

  ForceDesignRepaint;
end;

procedure TSkChart.SetActiveRangeIndex(const Value: Integer);
begin
  if (Value < 0) or (Value >= FTimeRanges.Count) then
    Exit;

  if FActiveRangeIndex = Value then
    Exit;

  FActiveRangeIndex := Value;
  FHoverRangeIndex := -1;

  UpdateDefaultXLabelsForRange(FActiveRangeIndex);
  ForceDesignRepaint;

  if Assigned(FOnRangeChange) then
    FOnRangeChange(
      Self,
      FActiveRangeIndex,
      FTimeRanges[FActiveRangeIndex].Caption
    );
end;

end.

