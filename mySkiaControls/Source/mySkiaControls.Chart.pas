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
  // Flat value representation used by the chart's compatibility Values property.
  // Timestamps are stored separately in TSkChartPoint items.
  TSkChartValues = TArray<Single>;

  // Identifies the source of a series value. csmCustom is supplied by the application;
  // the other values describe metrics that the OnQueryMetricValue event can provide.
  TSkChartSeriesMetric = (
    csmCustom,
    csmCpu,
    csmMemory,
    csmDiskActive,
    csmDiskMBs,
    csmNetworkMBs
  );

  // One timestamped sample in a chart series. Keeping the timestamp beside the value
  // allows the X axis to represent real time rather than merely the point index.
  TSkChartPoint = class(TCollectionItem)
  private
    FValue: Single;                // Numeric measurement represented by this sample.
    FTimestamp: TDateTime;         // Date/time used to position this sample along the X axis.
    procedure SetValue(const AValue: Single);
    procedure SetTimestamp(const AValue: TDateTime);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    // Sample time used to calculate the point's horizontal position on the chart.
    property Timestamp: TDateTime read FTimestamp write SetTimestamp;
  published
    // Numeric measurement plotted on the vertical axis.
    property Value: Single read FValue write SetValue;
  end;

  // Owns the samples belonging to one series. As an owned collection it can notify
  // its series when items are added, removed, or edited.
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
    // Indexed access to the timestamped samples owned by this collection.
    property Items[Index: Integer]: TSkChartPoint read GetItem write SetItem; default;
  end;

  // Configuration and data for one plotted line: its appearance, visibility,
  // metric identifier, and collection of timestamped samples.
  TSkChartSeriesItem = class(TCollectionItem)
  private
    FTitle: string;                 // Human-readable series name displayed in the chart legend.
    FColor: TAlphaColor;            // Main color used for the series stroke and as the basis for its area fill.
    FLineWidth: Single;             // Thickness of the plotted line in Skia canvas units.
    FFillAlpha: Byte;               // Opacity of the gradient area beneath the line; zero produces no visible fill.
    FVisible: Boolean;              // Controls rendering without deleting or modifying the stored samples.
    FMetric: TSkChartSeriesMetric;  // Identifies which measurement the chart asks the sampling event to provide.
    FTag: NativeInt;                // Application-defined integer storage associated with this series.
    FPoints: TSkChartPoints;        // Owned, timestamped samples that define the plotted series.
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
    procedure AddValue(const AValue: Single; AMaxPoints: Integer = 0); overload;
    procedure AddValue(const AValue: Single; const ATimestamp: TDateTime;
      AMaxPoints: Integer = 0); overload;
    // Compatibility view exposing only sample values; timestamps are generated when values are assigned.
    property Values: TSkChartValues read GetValues write SetValues;
  published
    // Name shown in the legend and used to identify this series in collection editors.
    property Title: string read FTitle write SetTitle;
    // Main series color used for the plotted line and the associated area fill.
    property Color: TAlphaColor read FColor write SetColor default $FF3B82F6;
    // Thickness of the plotted series line, in Skia canvas units.
    property LineWidth: Single read FLineWidth write SetLineWidth;
    // Alpha value controlling the translucency of the filled area beneath the line.
    property FillAlpha: Byte read FFillAlpha write SetFillAlpha default 28;
    // Hides or shows this series without removing its samples from the collection.
    property Visible: Boolean read FVisible write SetVisible default True;
    // Metric identifier passed to OnQueryMetricValue when this series is sampled.
    property Metric: TSkChartSeriesMetric read FMetric write SetMetric default csmCustom;
    // Application-owned integer value; the chart itself does not interpret it.
    property Tag: NativeInt read FTag write FTag default 0;
    // Timestamped samples used to build the plotted line and area.
    property Points: TSkChartPoints read FPoints write SetPoints;
  end;

  // Collection of chart series. Its owner is TSkChart, so collection changes
  // can trigger a repaint of the control.
  TSkChartSeriesCollection = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkChartSeriesItem;
    procedure SetItem(Index: Integer; const Value: TSkChartSeriesItem);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkChartSeriesItem;
    // Indexed access to the chart's series definitions.
    property Items[Index: Integer]: TSkChartSeriesItem read GetItem write SetItem; default;
  end;

  // A single text label displayed along the horizontal (time) axis.
  TSkChartAxisLabel = class(TCollectionItem)
  private
    FText: string;                  // Text rendered at one X-axis tick position.
    procedure SetText(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    // Text displayed at the corresponding X-axis tick position.
    // Caption drawn at this X-axis tick position.
    property Text: string read FText write SetText;
  end;

  // Ordered X-axis labels generated from the current time window and tick interval.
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
    // Indexed access to the X-axis label items.
    property Items[Index: Integer]: TSkChartAxisLabel read GetItem write SetItem; default;
  end;

  // One selectable time-range option shown in the chart header.
  TSkChartTimeRangeItem = class(TCollectionItem)
  private
    FCaption: string;               // Caption displayed inside one selectable time-range button.
    FTag: NativeInt;
    procedure SetCaption(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    // Text displayed inside this time-range selector button.
    property Caption: string read FCaption write SetCaption;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  // Collection of selectable time ranges, such as 1m, 5m, or 1h.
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
    // Indexed access to the selectable time-range options.
    property Items[Index: Integer]: TSkChartTimeRangeItem read GetItem write SetItem; default;
  end;

  // Fired after the selected time-range option changes. AIndex identifies the option
  // in TimeRanges and ACaption supplies its current display caption.
  TSkChartRangeChangeEvent = procedure(Sender: TObject; AIndex: Integer;
    const ACaption: string) of object;

  // Called once for each series during SampleMetrics. The handler supplies AValue and
  // controls AAccept; the var parameters let it return both the measurement and its decision.
  TSkChartQueryMetricEvent = procedure(Sender: TObject; ASeries: TSkChartSeriesItem;
    AMetric: TSkChartSeriesMetric; var AValue: Single; var AAccept: Boolean) of object;

  // Skia-rendered time-series chart hosted in a VCL windowed control.
  // The control owns its series, axis labels, and range options; drawing and hit-testing
  // share cached rectangles so the visible header elements respond to mouse input.
  TSkChart = class(TSkCustomWinControl)
  private
    FBackgroundColor: TAlphaColor;  // Fill color of the chart card behind all chart content.
    FBorderColor: TAlphaColor;      // Color of the optional outline drawn around the rounded chart card.
    FGridColor: TAlphaColor;        // Shared color used for horizontal and vertical plot grid lines.
    FAxisTextColor: TAlphaColor;    // Color used for numeric Y-axis labels and time-axis labels.
    FLegendTextColor: TAlphaColor;  // Color used for series names in the legend.
    FRangeContainerColor: TAlphaColor; // Background color behind the group of time-range buttons.
    FRangeActiveColor: TAlphaColor; // Background color of the currently selected time-range button.
    FRangeHoverColor: TAlphaColor;  // Background color shown while the pointer hovers over a range button.
    FRangeTextColor: TAlphaColor;   // Caption color for inactive time-range buttons.
    FRangeActiveTextColor: TAlphaColor; // Caption color for the active time-range button.

    FDownRangeIndex: Integer;       // Range option pressed on mouse-down; -1 means no range button is currently pressed.
    FDownLegendIndex: Integer;      // Legend entry pressed on mouse-down; -1 means no legend entry is currently pressed.

    FCornerRadius: Single;          // Corner radius used by the card clipping path and optional border.
    FBorderWidth: Single;           // Stroke width of the optional outer border.
    FShowBorder: Boolean;           // Enables drawing the chart card outline.
    FShowLegend: Boolean;            // Enables the series legend in the chart header.
    FShowTimeRanges: Boolean;        // Enables the selectable time-window buttons in the header.
    FShowHorizontalGrid: Boolean;    // Controls horizontal grid lines aligned with Y-axis steps.
    FShowVerticalGrid: Boolean;      // Controls vertical grid lines aligned with X-axis ticks.
    FSmoothLines: Boolean;           // Selects curved Bézier paths instead of straight segments.
    FSmoothTension: Single;          // Controls how strongly neighboring samples influence Bézier curve handles.
    FToggleSeriesOnLegendClick: Boolean; // Allows a legend click to toggle the corresponding series visibility.
    FAutoPreviewByRange: Boolean;    // Uses a moving Now-based window instead of deriving the window from stored samples.
    FReadOnly: Boolean;              // Prevents interactive changes while leaving the chart visible and drawable.

    FMinValue: Single;               // Lower numeric boundary used to map and clamp series values on the Y axis.
    FMaxValue: Single;               // Upper numeric boundary used to map and clamp series values on the Y axis.
    FYAxisSteps: Integer;             // Number of intervals used to divide the vertical axis.
    FYAxisSuffix: string;             // Unit text appended to Y-axis values, for example '%'.
    FAxisFontSize: Single;            // Skia text size used for both X- and Y-axis labels.
    FLegendFontSize: Single;          // Skia text size used for series names in the legend.
    FRangeFontSize: Single;           // Skia text size used for time-range button captions.

    FSeries: TSkChartSeriesCollection; // Series definitions and their timestamped measurement points.
    FXLabels: TSkChartAxisLabels;     // Current text labels associated with the X-axis tick positions.
    FTimeRanges: TSkChartTimeRanges;  // Available selectable time windows shown in the header.
    FActiveRangeIndex: Integer;      // Index of the selected time-range option; controls window and tick calculations.
    FHoverRangeIndex: Integer;       // Index of the range button currently under the pointer, or -1 when none is hovered.

    FLastDrawRect: TRectF;           // Last destination rectangle used for drawing; reused to calculate hit-test geometry.
    FRangeButtonRects: TArray<TRectF>; // Cached screen-space bounds of range buttons for mouse hit-testing.
    FLegendItemRects: TArray<TRectF>; // Cached bounds of legend entries for click and hover detection.
    FOnRangeChange: TSkChartRangeChangeEvent; // Notifies the application when the selected time-range option changes.
    FOnQueryMetricValue: TSkChartQueryMetricEvent; // Lets the application supply a measurement for each series during SampleMetrics.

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
    function GetRangeDurationDays: TDateTime;
    function GetRangeTickSeconds: Integer;
    function GetRangeLabelEveryTicks: Integer;
    procedure GetTimeWindow(out AStart, AEnd: TDateTime);
    procedure UpdateTimeAxis;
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
    procedure SampleMetrics(AMaxPoints: Integer = 0); overload;
    procedure SampleMetrics(const ATimestamp: TDateTime;
      AMaxPoints: Integer = 0); overload;
  published
    // Main card background, visible behind the axes, header, grid, and series.
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default $FF161B26;
    // Color of the optional outline around the rounded chart card.
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default $FF232B3B;
    // Color shared by horizontal and vertical plot grid lines.
    property GridColor: TAlphaColor read FGridColor write SetGridColor default $FF202736;
    // Color used for numeric Y-axis labels and time labels on the X axis.
    property AxisTextColor: TAlphaColor read FAxisTextColor write SetAxisTextColor default $FF94A3B8;
    // Text color used for series names in the legend.
    property LegendTextColor: TAlphaColor read FLegendTextColor write SetLegendTextColor default $FFE2E8F0;
    // Background color behind the complete time-range selector.
    property RangeContainerColor: TAlphaColor read FRangeContainerColor write SetRangeContainerColor default $FF1E2534;
    // Background color highlighting the currently selected range option.
    property RangeActiveColor: TAlphaColor read FRangeActiveColor write SetRangeActiveColor default $FF1D74F5;
    // Background color used while the pointer is over a range option.
    property RangeHoverColor: TAlphaColor read FRangeHoverColor write SetRangeHoverColor default $FF2A3447;
    // Caption color for range options that are not currently selected.
    property RangeTextColor: TAlphaColor read FRangeTextColor write SetRangeTextColor default $FF94A3B8;
    // Caption color for the currently selected range option.
    property RangeActiveTextColor: TAlphaColor read FRangeActiveTextColor write SetRangeActiveTextColor default $FFFFFFFF;

    // Radius of the rounded card corners used by clipping and border drawing.
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    // Thickness of the optional card border.
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;
    // Enables or disables the card outline.
    property ShowBorder: Boolean read FShowBorder write SetShowBorder default True;
    // Shows or hides the series legend in the header.
    property ShowLegend: Boolean read FShowLegend write SetShowLegend default True;
    // Shows or hides the selectable time-range buttons in the header.
    property ShowTimeRanges: Boolean read FShowTimeRanges write SetShowTimeRanges default True;
    // Controls horizontal grid lines aligned with Y-axis steps.
    property ShowHorizontalGrid: Boolean read FShowHorizontalGrid write SetShowHorizontalGrid default True;
    // Controls vertical grid lines aligned with X-axis ticks.
    property ShowVerticalGrid: Boolean read FShowVerticalGrid write SetShowVerticalGrid default True;
    // Uses curved Bézier segments when enabled; otherwise connects samples with straight lines.
    property SmoothLines: Boolean read FSmoothLines write SetSmoothLines default True;
    // Controls the curvature of smoothed series paths by adjusting Bézier control points.
    property SmoothTension: Single read FSmoothTension write SetSmoothTension;
    // Allows clicking a legend item to toggle the corresponding series visibility.
    property ToggleSeriesOnLegendClick: Boolean read FToggleSeriesOnLegendClick write SetToggleSeriesOnLegendClick default False;
    // When enabled, displays a moving time window ending at Now and sized by ActiveRangeIndex.
    property AutoPreviewByRange: Boolean read FAutoPreviewByRange write SetAutoPreviewByRange default True;
    // Disables interactive range/legend changes while keeping the chart drawable.
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;

    // Lower bound of the numeric Y-axis range; values are mapped relative to this limit.
    property MinValue: Single read FMinValue write SetMinValue;
    // Upper bound of the numeric Y-axis range; values are mapped relative to this limit.
    property MaxValue: Single read FMaxValue write SetMaxValue;
    // Number of intervals dividing the Y axis and determining horizontal grid positions.
    property YAxisSteps: Integer read FYAxisSteps write SetYAxisSteps default 4;
    // Unit suffix appended to Y-axis labels, such as '%' or ' MB'.
    property YAxisSuffix: string read FYAxisSuffix write SetYAxisSuffix;
    // Font size used for both horizontal and vertical axis labels.
    property AxisFontSize: Single read FAxisFontSize write SetAxisFontSize;
    // Font size used for series names in the header legend.
    property LegendFontSize: Single read FLegendFontSize write SetLegendFontSize;
    // Font size used for captions inside time-range buttons.
    property RangeFontSize: Single read FRangeFontSize write SetRangeFontSize;

    // Collection of plotted series, each with its own style and timestamped samples.
    property Series: TSkChartSeriesCollection read FSeries write SetSeries;
    // Collection of text labels currently associated with X-axis tick positions.
    property XLabels: TSkChartAxisLabels read FXLabels write SetXLabels;
    // Options displayed in the time-range selector in the chart header.
    property TimeRanges: TSkChartTimeRanges read FTimeRanges write SetTimeRanges;
    // Index of the selected TimeRanges item; determines the visible time span and tick density.
    property ActiveRangeIndex: Integer read FActiveRangeIndex write SetActiveRangeIndex default 0;

    // Event raised when the user selects a different time-range option.
    property OnRangeChange: TSkChartRangeChangeEvent read FOnRangeChange write FOnRangeChange;
    // Callback used by SampleMetrics to obtain and optionally accept a value for each series.
    property OnQueryMetricValue: TSkChartQueryMetricEvent read FOnQueryMetricValue write FOnQueryMetricValue;
  end;

implementation

{ TSkChartPoint }

  // New samples default to the current local date and time.
  // Creates a collection item representing one chart sample. The inherited constructor registers the
  //   item in its TCollection; the timestamp is initialized to Now so a newly added point has a
  //   valid horizontal position even before the caller supplies an explicit time.
constructor TSkChartPoint.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FTimestamp := Now;
end;

  // Copies both parts of a sample so collection assignment preserves its position in time.
  // Copies a point from another persistent object. Both the numeric value and timestamp are copied
  //   because they form one logical sample; copying only the value would place the sample at
  //   the wrong X coordinate. Objects of other types are delegated to the inherited Assign
  //   implementation.
procedure TSkChartPoint.Assign(Source: TPersistent);
begin
  if Source is TSkChartPoint then
  begin
    FValue := TSkChartPoint(Source).FValue;
    FTimestamp := TSkChartPoint(Source).FTimestamp;
  end
  else
    inherited;
end;

  // Supplies a useful item name in the Object Inspector collection editor.
function TSkChartPoint.GetDisplayName: string;
begin
  Result := Format('Point %d (%.2f)', [Index, FValue]);
end;

  // Notify the owning collection when a sample value changes so the chart can repaint.
  // Changes the numeric measurement only when it is different from the current value. The equality
  //   check avoids unnecessary collection notifications; Changed(False) then informs the owning
  //   collection that the item data changed and the chart may need repainting.
procedure TSkChartPoint.SetValue(const AValue: Single);
begin
  if not SameValue(FValue, AValue) then
  begin
    FValue := AValue;
    Changed(False);
  end;
end;

  // A timestamp change affects the sample's horizontal position and therefore invalidates the chart.
  // Changes the sample's date/time only when necessary. Since the timestamp determines the point's
  //   horizontal position on the time axis, Changed(False) propagates the edit so the chart can
  //   update its rendering.
procedure TSkChartPoint.SetTimestamp(const AValue: TDateTime);
begin
  if not SameValue(FTimestamp, AValue) then
  begin
    FTimestamp := AValue;
    Changed(False);
  end;
end;

{ TSkChartPoints }

  // The collection stores TSkChartPoint objects and retains the series as its owner.
  // Creates an owned collection whose item class is TSkChartPoint. Passing AOwner to
  //   TOwnedCollection preserves the link to the series, allowing collection updates to
  //   propagate back to that series and its chart.
constructor TSkChartPoints.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartPoint);
end;

  // Typed Add wrapper avoids callers having to cast the generic collection result.
function TSkChartPoints.Add: TSkChartPoint;
begin
  Result := TSkChartPoint(inherited Add);
end;

  // Typed access to a sample at the requested collection index.
  // Returns the requested collection entry as TSkChartPoint. The cast is safe because the
  //   constructor restricts this collection to that item class.
function TSkChartPoints.GetItem(Index: Integer): TSkChartPoint;
begin
  Result := TSkChartPoint(inherited GetItem(Index));
end;

  // Typed collection assignment; TCollection handles copying/replacement semantics.
  // Replaces the item at the specified index using TCollection's assignment/replacement behavior.
  //   The inherited implementation also preserves the standard collection notification
  //   semantics.
procedure TSkChartPoints.SetItem(Index: Integer; const Value: TSkChartPoint);
begin
  inherited SetItem(Index, Value);
end;

  // Propagate sample edits to the owning series/chart through the collection owner.
  // Receives notifications whenever the point collection changes. It first allows TOwnedCollection
  //   to perform its normal update processing, then notifies the owning TSkChartSeriesItem so
  //   changes to individual samples can invalidate the chart display.
procedure TSkChartPoints.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChartSeriesItem then
    TSkChartSeriesItem(Owner).Changed(False);
end;

  // Exposes sample values as a simple array for callers that do not need timestamps.
function TSkChartPoints.ToArray: TSkChartValues;
var
  I: Integer;
begin
  // Allocate exactly one array element per point and preserve collection order.
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    Result[I] := Items[I].Value;
end;

  // Replaces the collection from a plain value array. Synthetic one-second spacing
  // gives legacy value-only data a usable time axis, ending at the current time.
  // Rebuilds the point collection from a value-only array. BeginUpdate/EndUpdate groups the
  //   clear-and-add sequence into one collection update; each value receives a synthetic
  //   timestamp spaced one second apart, with the final sample aligned to the current time.
  //   This gives legacy data without timestamps a usable time axis.
procedure TSkChartPoints.FromArray(const AValues: TSkChartValues);
var
  I: Integer;
  BaseTime: TDateTime;
begin
  // Avoid repainting after Clear and after every individual point insertion.
  BeginUpdate;
  try
    Clear;
    // Position the final sample at Now and place earlier samples one second apart.
    BaseTime := Now - (Max(0, Length(AValues) - 1) / 86400);
    for I := 0 to High(AValues) do
    begin
      Add.Value := AValues[I];
      Items[Count - 1].Timestamp := BaseTime + (I / 86400);
    end;
  finally
    EndUpdate;
  end;
end;

{ TSkChartSeriesItem }

  // Establishes the default visual style and creates the owned point collection.
  // Initializes a new chart series with its default title, blue line color, line thickness,
  //   translucent area fill, visibility, and custom metric mode. It also creates the
  //   series-owned point collection, which keeps sample lifetime tied to the series.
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

  // The series owns its points collection, so it must release it before destruction.
  // Releases the point collection created by this series before the inherited collection-item
  //   destructor runs. Explicitly freeing this owned object prevents the series from leaving
  //   its sample collection allocated.
destructor TSkChartSeriesItem.Destroy;
begin
  FPoints.Free;
  inherited;
end;

  // Copies series configuration and sample data when a series is duplicated or assigned.
  // Copies all series configuration and its point data from another TSkChartSeriesItem. The
  //   destination keeps its own FPoints collection and copies the source contents into it;
  //   Changed(False) then notifies the parent collection that the series has changed.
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

  // Uses the series title as its readable name in collection editors.
  // Returns a readable collection-editor label containing the series title and current sample count.
  //   If the title is empty, the inherited display name is used as a fallback.
function TSkChartSeriesItem.GetDisplayName: string;
begin
  if FTitle <> '' then
    Result := Format('%s (%d pts)', [FTitle, FPoints.Count])
  else
    Result := inherited GetDisplayName;
end;

  // Convenience overload: timestamps the new sample with Now and delegates to the full overload.
  // Convenience overload for adding a sample at the current local time. It delegates to the
  //   timestamp-aware overload so point-limit handling and collection updates are implemented
  //   in one place.
procedure TSkChartSeriesItem.AddValue(const AValue: Single; AMaxPoints: Integer);
begin
  AddValue(AValue, Now, AMaxPoints);
end;

  // Appends a timestamped sample. A positive AMaxPoints keeps a rolling window by
  // removing the oldest item before the new point is added when the limit is reached.
  // Appends one timestamped measurement to the series. BeginUpdate/EndUpdate suppresses repeated
  //   intermediate notifications; when AMaxPoints is positive and the limit has already been
  //   reached, the oldest point at index zero is removed before the new point is appended. A
  //   zero or negative limit leaves the collection unbounded.
procedure TSkChartSeriesItem.AddValue(const AValue: Single;
  const ATimestamp: TDateTime; AMaxPoints: Integer);
var
  P: TSkChartPoint;
begin
  // Batch deletion and insertion so the owner receives one consolidated collection update.
  FPoints.BeginUpdate;
  try
    // Keep a rolling history only when the caller supplied a positive point limit.
    if (AMaxPoints > 0) and (FPoints.Count >= AMaxPoints) then
      FPoints.Delete(0);
    // Create the new collection item, then populate both components of the sample.
    P := FPoints.Add;
    P.Value := AValue;
    P.Timestamp := ATimestamp;
  finally
    FPoints.EndUpdate;
  end;
end;

  // Returns only numeric values for compatibility with code that uses simple arrays.
  // Provides the series' samples through the value-only compatibility property.
  //   TSkChartPoints.ToArray copies the numeric values in order and intentionally discards
  //   timestamps.
function TSkChartSeriesItem.GetValues: TSkChartValues;
begin
  Result := FPoints.ToArray;
end;

  // Replaces the series samples from values; FromArray assigns evenly spaced timestamps.
  // Replaces the series samples from a value-only array. The point collection creates timestamps at
  //   one-second intervals, so callers using Values do not have to construct TSkChartPoint
  //   objects themselves.
procedure TSkChartSeriesItem.SetValues(const Value: TSkChartValues);
begin
  FPoints.FromArray(Value);
end;

  // A title is displayed in the legend, so changing it requires a repaint.
  // Updates the text used to identify the series in the legend and collection editor. A change
  //   notification is sent only when the title actually differs, avoiding redundant redraw
  //   requests.
procedure TSkChartSeriesItem.SetTitle(const Value: string);
begin
  if FTitle <> Value then
  begin
    FTitle := Value;
    Changed(False);
  end;
end;

  // Updates the line/fill color used when this series is rendered.
  // Changes the color used to render this series. The equality check avoids an unnecessary update
  //   when the requested color is already active.
procedure TSkChartSeriesItem.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Changed(False);
  end;
end;

  // Controls the stroke thickness of the rendered series line.
  // Sets the line thickness after enforcing a minimum width of 0.5. This prevents a configured
  //   series from becoming effectively invisible due to a zero or extremely small stroke width.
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

  // Controls the opacity of the area gradient drawn beneath the series line.
  // Changes the alpha component used for the filled area beneath the series line. The line color
  //   remains unchanged; this value controls the translucency of the area treatment.
procedure TSkChartSeriesItem.SetFillAlpha(const Value: Byte);
begin
  if FFillAlpha <> Value then
  begin
    FFillAlpha := Value;
    Changed(False);
  end;
end;

  // Visibility affects both the plotted line and its legend presentation.
  // Changes whether the series participates in chart rendering. Its data remains in the collection,
  //   so hiding and showing a series does not discard collected measurements.
procedure TSkChartSeriesItem.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

  // Selects which metric the sampling callback should request for this series.
  // Changes the metric identifier associated with this series. The identifier is passed to the
  //   OnQueryMetricValue event when SampleMetrics requests a new measurement.
procedure TSkChartSeriesItem.SetMetric(const Value: TSkChartSeriesMetric);
begin
  if FMetric <> Value then
  begin
    FMetric := Value;
    Changed(False);
  end;
end;

  // Copies incoming points into the existing owned collection rather than replacing its owner.
  // Copies the supplied point collection into the existing owned collection. The collection object
  //   itself is not replaced, preserving its owner relationship with this series.
procedure TSkChartSeriesItem.SetPoints(const Value: TSkChartPoints);
begin
  FPoints.Assign(Value);
end;

{ TSkChartSeriesCollection }

  // Creates a typed collection whose items are chart series and whose owner is the chart.
  // Creates a typed collection of TSkChartSeriesItem objects owned by the supplied persistent
  //   object, normally the chart control.
constructor TSkChartSeriesCollection.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartSeriesItem);
end;

  // Typed Add wrapper for creating a new series.
  // Adds a series and returns it using its concrete type, allowing callers to configure the new
  //   series without a cast.
function TSkChartSeriesCollection.Add: TSkChartSeriesItem;
begin
  Result := TSkChartSeriesItem(inherited Add);
end;

  // Typed access to a series by collection index.
  // Returns the series at the requested index as TSkChartSeriesItem. The collection's item class
  //   guarantees the concrete type.
function TSkChartSeriesCollection.GetItem(Index: Integer): TSkChartSeriesItem;
begin
  Result := TSkChartSeriesItem(inherited GetItem(Index));
end;

  // Typed setter used by the default indexed property.
  // Assigns or replaces the series at the specified index through the inherited TCollection
  //   implementation, retaining standard collection semantics.
procedure TSkChartSeriesCollection.SetItem(Index: Integer; const Value: TSkChartSeriesItem);
begin
  inherited SetItem(Index, Value);
end;

  // Series collection changes invalidate the chart's rendered appearance.
  // Handles collection-level changes such as adding, removing, or editing a series. After inherited
  //   update processing, it asks the owning chart to repaint so the legend and plotted lines
  //   reflect the new collection state.
procedure TSkChartSeriesCollection.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChart then
    TSkChart(Owner).ForceDesignRepaint;
end;

{ TSkChartAxisLabel }

  // Copies the label text when collection items are assigned.
  // Copies the label text when another axis-label item is assigned. Other persistent object types
  //   are handled by the inherited implementation.
procedure TSkChartAxisLabel.Assign(Source: TPersistent);
begin
  if Source is TSkChartAxisLabel then
    FText := TSkChartAxisLabel(Source).FText
  else
    inherited;
end;

  // Makes the label text visible as the collection item's display name.
  // Returns the label text for display in Delphi's collection editor, making the X-axis label
  //   identifiable while editing the collection.
function TSkChartAxisLabel.GetDisplayName: string;
begin
  if FText <> '' then
    Result := FText
  else
    Result := inherited GetDisplayName;
end;

  // Changing an axis label changes the rendered X axis and triggers collection update.
  // Updates the displayed X-axis text and notifies the collection only when the string changes. The
  //   notification allows the chart to refresh its axis labels.
procedure TSkChartAxisLabel.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(False);
  end;
end;

{ TSkChartAxisLabels }

  // Creates the owned collection of X-axis label objects.
  // Creates an owned collection restricted to TSkChartAxisLabel items. The owner relationship is
  //   used to propagate label changes to the chart.
constructor TSkChartAxisLabels.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartAxisLabel);
end;

  // Typed Add wrapper for a new axis label.
  // Creates and returns a new X-axis label using the concrete item type.
function TSkChartAxisLabels.Add: TSkChartAxisLabel;
begin
  Result := TSkChartAxisLabel(inherited Add);
end;

  // Typed access to an X-axis label.
  // Returns the indexed X-axis label as TSkChartAxisLabel, avoiding repeated casts at call sites.
function TSkChartAxisLabels.GetItem(Index: Integer): TSkChartAxisLabel;
begin
  Result := TSkChartAxisLabel(inherited GetItem(Index));
end;

  // Typed assignment for the indexed label property.
  // Assigns the label at the requested index using the inherited collection replacement behavior.
procedure TSkChartAxisLabels.SetItem(Index: Integer; const Value: TSkChartAxisLabel);
begin
  inherited SetItem(Index, Value);
end;

  // Notifies the chart that the X-axis label collection has changed.
  // Propagates edits to the X-axis label collection to its owning chart. The inherited update is
  //   called first so standard collection notifications remain intact.
procedure TSkChartAxisLabels.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChart then
    TSkChart(Owner).ForceDesignRepaint;
end;

  // Rebuilds the label collection from a string array while preserving collection ownership.
  // Replaces the complete label list from an array of strings. The update block groups the
  //   clear-and-repopulate operation so the owner is not asked to redraw for every individual
  //   label.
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

  // Copies the range caption and Tag when a range item is assigned.
  // Copies the range caption and Tag from another time-range item. These fields define the visible
  //   option and the application-defined value associated with it.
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

  // Uses the visible caption as the collection editor's item name.
  // Returns the range caption as its collection-editor display name, making each selectable range
  //   recognizable during design-time editing.
function TSkChartTimeRangeItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

  // The caption is shown in the range selector, so a change requires repainting.
  // Changes the text displayed in the time-range selector. A collection notification is issued only
  //   when the caption actually changes.
procedure TSkChartTimeRangeItem.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Changed(False);
  end;
end;

{ TSkChartTimeRanges }

  // Creates the collection of selectable time-window definitions.
  // Creates an owned collection containing TSkChartTimeRangeItem entries. The owner link lets
  //   changes to the selector options invalidate the chart.
constructor TSkChartTimeRanges.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkChartTimeRangeItem);
end;

  // Typed Add wrapper for a new time-range option.
  // Adds one selectable time-range item and returns it as TSkChartTimeRangeItem for immediate
  //   configuration.
function TSkChartTimeRanges.Add: TSkChartTimeRangeItem;
begin
  Result := TSkChartTimeRangeItem(inherited Add);
end;

  // Typed access to a time-range option.
  // Returns the indexed time-range option using its concrete item type.
function TSkChartTimeRanges.GetItem(Index: Integer): TSkChartTimeRangeItem;
begin
  Result := TSkChartTimeRangeItem(inherited GetItem(Index));
end;

  // Typed setter for the indexed range item.
  // Replaces or assigns a time-range option using the standard TCollection implementation.
procedure TSkChartTimeRanges.SetItem(Index: Integer; const Value: TSkChartTimeRangeItem);
begin
  inherited SetItem(Index, Value);
end;

  // Range edits notify the chart so its header and time axis stay synchronized.
  // Forwards changes in the range-option collection to the owning chart after inherited collection
  //   processing.
procedure TSkChartTimeRanges.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkChart then
    TSkChart(Owner).ForceDesignRepaint;
end;

  // Rebuilds the range options from captions; range duration is mapped separately by index.
  // Rebuilds the selector options from an array of captions. The collection update block groups the
  //   operation, and each resulting item receives the corresponding caption in the supplied
  //   order.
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

  // Initializes the chart's dark visual defaults, owned collections, range options,
  // and initial preview data so the control is immediately visible at design time.
  // Initializes the VCL control and all chart-owned collections. It establishes the dark visual
  //   theme, layout and interaction defaults, Y-axis range, font sizes, active/hover states,
  //   and initial drawing bounds; it then creates the series/axis/range collections and
  //   populates a sample preview. The final size and control styles provide a useful default
  //   design-time appearance and reduce flicker during painting.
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
  // Reset the other target so a single mouse gesture cannot activate both header item types.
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

  // Releases the collections created and owned by this control.
  // Frees the collections allocated by the chart before allowing the inherited control destructor to
  //   run. The chart owns these collections, so it is responsible for their lifetime.
destructor TSkChart.Destroy;
begin
  FTimeRanges.Free;
  FXLabels.Free;
  FSeries.Free;
  inherited;
end;

  // Adds representative CPU, memory, and disk samples for the initial design-time preview.
  // Creates the built-in time-range choices and three representative series (CPU, Memory, and Disk)
  //   for the initial chart preview. Each series receives a title, metric identifier, color,
  //   fill opacity, and sample values; the loop then assigns timestamps at one-second intervals
  //   so all three lines occupy a common time window. UpdateTimeAxis synchronizes the X-axis
  //   labels with that sample interval.
procedure TSkChart.PopulateSampleData;
var
  S: TSkChartSeriesItem;
  I: Integer;
  BaseTime: TDateTime;
begin
  FTimeRanges.SetRanges(['1 min', '5 min', '10 min', '30 min', '1 h', '6 h']);
  BaseTime := Now - (29 / 86400);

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
  for I := 0 to S.Points.Count - 1 do
    S.Points[I].Timestamp := BaseTime + (I / 86400);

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
  for I := 0 to S.Points.Count - 1 do
    S.Points[I].Timestamp := BaseTime + (I / 86400);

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
  for I := 0 to S.Points.Count - 1 do
    S.Points[I].Timestamp := BaseTime + (I / 86400);
  UpdateTimeAxis;
end;

  // Samples all configured metrics using the current time as the sample timestamp.
  // Requests a fresh measurement for each configured series and appends accepted results at the
  //   caller-supplied timestamp. Sampling occurs only when an event handler exists and at least
  //   one series is configured. The handler receives the series and metric identifier and can
  //   provide the value and decide whether it should be accepted; custom metrics start rejected
  //   by default. Accepted values are clamped to the configured Y-axis bounds before insertion.
  //   The method updates the time axis and requests repainting even when no callback is
  //   assigned, keeping the visible time window current.
procedure TSkChart.SampleMetrics(AMaxPoints: Integer);
begin
  SampleMetrics(Now, AMaxPoints);
end;

  // Requests a value for each configured series from OnQueryMetricValue and appends
  // accepted values using the supplied timestamp. Custom metrics are not accepted by default.
  // Requests a fresh measurement for each configured series and appends accepted results at the
  //   caller-supplied timestamp. Sampling occurs only when an event handler exists and at least
  //   one series is configured. The handler receives the series and metric identifier and can
  //   provide the value and decide whether it should be accepted; custom metrics start rejected
  //   by default. Accepted values are clamped to the configured Y-axis bounds before insertion.
  //   The method updates the time axis and requests repainting even when no callback is
  //   assigned, keeping the visible time window current.
procedure TSkChart.SampleMetrics(const ATimestamp: TDateTime;
  AMaxPoints: Integer);
var
  I: Integer;
  Item: TSkChartSeriesItem;
  Val, MinV, MaxV: Single;
  Accept: Boolean;
begin
  // Sampling requires an application callback and at least one configured series.
  if Assigned(FOnQueryMetricValue) and (FSeries.Count > 0) then
  begin
    MinV := Min(FMinValue, FMaxValue);
    MaxV := Max(FMinValue, FMaxValue);

    // Ask the callback separately for each series because each can request a different metric.
    for I := 0 to FSeries.Count - 1 do
    begin
      Item := FSeries[I];
      Val := 0.0;
      // Built-in metric types are accepted by default; custom metrics require explicit acceptance.
      Accept := Item.Metric <> csmCustom;
      FOnQueryMetricValue(Self, Item, Item.Metric, Val, Accept);
      // Clamp accepted measurements to the configured Y-axis range before storing them.
      if Accept then
        Item.AddValue(EnsureRange(Val, MinV, MaxV), ATimestamp, AMaxPoints);
    end;
  end;

  // The time axis must keep moving even when no metric callback is assigned.
  UpdateTimeAxis;
  ForceDesignRepaint;
end;

  // Converts the selected range index into a TDateTime duration, expressed in days.
  // Maps the active range selector index to a TDateTime duration. Delphi stores TDateTime intervals
  //   in days, so seconds, minutes, and hours are converted to fractions of a day; the result
  //   defines the width of the automatic preview window.
function TSkChart.GetRangeDurationDays: TDateTime;
begin
  case FActiveRangeIndex of
    0: Result := 60 / 86400;             // 1 minute
    1: Result := 5 / 1440;              // 5 minutes
    2: Result := 10 / 1440;             // 10 minutes
    3: Result := 30 / 1440;             // 30 minutes
    4: Result := 1 / 24;                // 1 hour
  else
    Result := 6 / 24;                  // 6 hours
  end;
end;

  // Chooses the horizontal-axis tick interval in seconds for the selected time range.
  // Returns the X-axis tick spacing in seconds for the selected time range. Shorter windows use
  //   finer tick intervals, while longer windows use coarser intervals to keep the number of
  //   grid positions manageable.
function TSkChart.GetRangeTickSeconds: Integer;
begin
  case FActiveRangeIndex of
    0: Result := 1;     // 1 minute: ticks every second
    1: Result := 10;    // 5 minutes: ticks every 10 seconds
    2: Result := 30;    // 10 minutes: ticks every 30 seconds
    3: Result := 60;    // 30 minutes: ticks every minute
    4: Result := 300;   // 1 hour: ticks every 5 minutes
  else
    Result := 1800;    // 6 hours: ticks every 30 minutes
  end;
end;

  // Controls label density independently of tick/grid density to avoid crowded text.
  // Determines how many tick positions are skipped between visible text labels. Grid/tick spacing
  //   and label density are deliberately independent: the chart can retain regular grid
  //   positions while suppressing crowded text.
function TSkChart.GetRangeLabelEveryTicks: Integer;
begin
  // Grid ticks remain at the requested granularity. Text labels are sparser
  // where necessary so that adjacent labels do not overlap.
  case FActiveRangeIndex of
    0: Result := 10;   // label every 10 seconds
    1: Result := 3;    // label every 30 seconds
    2: Result := 4;    // label every 2 minutes
    3: Result := 5;    // label every 5 minutes
    4: Result := 2;    // label every 10 minutes
  else
    Result := 2;       // label every hour
  end;
end;

  // Determines the visible time interval. In automatic preview mode it ends at Now;
  // otherwise it is derived from the earliest and latest timestamps in the series.
  // Calculates the start and end timestamps used to map samples onto the X axis. In
  //   automatic-preview mode the window ends at Now and spans the selected duration; otherwise
  //   the method scans every point in every series to find the earliest and latest valid
  //   timestamps. If no valid timestamp exists, it falls back to the selected duration ending
  //   at the current time.
procedure TSkChart.GetTimeWindow(out AStart, AEnd: TDateTime);
var
  S, P: Integer;
  T: TDateTime;
  HasTimestamp: Boolean;
begin
  // Automatic mode follows the clock; manual mode derives its bounds from stored samples.
  if FAutoPreviewByRange then
  begin
    // A moving window ending at the current wall-clock time.
    // Incoming samples are plotted at their real timestamp within this window.
    AEnd := Now;
    AStart := AEnd - GetRangeDurationDays;
    Exit;
  end;

  // Initialize the search state before scanning for the first valid timestamp.
  AStart := 0;
  AEnd := 0;
  HasTimestamp := False;

  // Find the actual data extent across every point in every series.
  for S := 0 to FSeries.Count - 1 do
    for P := 0 to FSeries[S].Points.Count - 1 do
    begin
      T := FSeries[S].Points[P].Timestamp;
      if T <= 0 then
        Continue;
      if not HasTimestamp then
      begin
        AStart := T;
        AEnd := T;
        HasTimestamp := True;
      end
      else
      begin
        if T < AStart then AStart := T;
        if T > AEnd then AEnd := T;
      end;
    end;

  // Empty data has no natural time bounds, so use the selected range as a fallback.
  if not HasTimestamp then
  begin
    AEnd := Now;
    AStart := AEnd - GetRangeDurationDays;
  end;
end;

  // Regenerates X-axis labels for the current time window. Tick positions remain regular,
  // while only selected ticks receive text labels for readability.
  // Rebuilds the X-axis label collection from the current time window. It calculates the number of
  //   regular ticks from the window duration and tick interval, chooses a time format based on
  //   the selected range, creates a timestamp for each tick, and writes text only at the
  //   first/last positions and configured label intervals. Empty strings preserve tick
  //   positions without displaying every label; SetLabels replaces the collection in one
  //   grouped update.
procedure TSkChart.UpdateTimeAxis;
var
  StartTime, EndTime, TickTime: TDateTime;
  I, TickCount, TickSeconds, LabelEvery: Integer;
  Labels: TArray<string>;
  TimeFormat: string;
begin
  // Determine the time domain first; all tick positions are derived from this same interval.
  // Use exactly the same time window for filtering samples and mapping them to X coordinates.
  GetTimeWindow(StartTime, EndTime);
  TickSeconds := Max(1, GetRangeTickSeconds);
  TickCount := Round((EndTime - StartTime) * 86400 / TickSeconds);
  TickCount := Max(1, TickCount);
  SetLength(Labels, TickCount + 1);
  LabelEvery := Max(1, GetRangeLabelEveryTicks);

  // These are wall-clock timestamps, not elapsed durations.
  // Short windows include seconds; longer windows show hours and minutes.
  if FActiveRangeIndex <= 1 then
    TimeFormat := 'hh:nn:ss'
  else
    TimeFormat := 'hh:nn';

  // Generate every tick position, but leave most captions empty when labels would be crowded.
  for I := 0 to TickCount do
  begin
    TickTime := StartTime + (I * TickSeconds / 86400);
    if (I = 0) or (I = TickCount) or ((I mod LabelEvery) = 0) then
      Labels[I] := FormatDateTime(TimeFormat, TickTime)
    else
      Labels[I] := '';
  end;

  // Replacing the collection in one operation keeps its contents aligned with the calculated window.
  FXLabels.SetLabels(Labels);
end;

  // Requests a VCL repaint only after the control has a window handle.
  // Requests a redraw only after the VCL control has allocated its window handle. This guard avoids
  //   invoking handle-dependent painting work while the component is not yet attached to a live
  //   window.
procedure TSkChart.RefreshControl;
begin
  // Redraw depends on a valid VCL window handle; do nothing before handle creation.
  if HandleAllocated then
    Redraw;
end;

  // Recalculates range-selector hit rectangles from the most recently drawn control bounds.
  // Recalculates the clickable rectangles for the time-range selector using the last drawing
  //   rectangle and the same sizing/alignment rules as the header renderer. Keeping these
  //   hit-test bounds synchronized with layout allows mouse handling to target the visible
  //   pills accurately.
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

  // Returns the range button under the given control-relative point, or -1 if none.
  // Checks the supplied point against the cached range-button rectangles and returns the matching
  //   range index. A result of -1 indicates that the pointer is outside every range option.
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

  // Updates the mouse cursor according to whether the pointer is over an interactive range button.
  // Updates the mouse cursor according to the element under the pointer. Range selector hit-testing
  //   determines whether the cursor should indicate an interactive target or the normal chart
  //   surface.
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

  // Creates the Skia font shared by chart labels, legend text, and range captions.
  // Creates a Skia font using the requested size and weight. Centralizing font construction keeps
  //   axis, legend, and range-selector text consistent and allows drawing methods to request
  //   regular or bold text without duplicating setup.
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

  // Measures text in Skia so header elements can be laid out without clipping or overlap.
  // Measures a string with the supplied Skia font. Header layout uses this width to calculate legend
  //   and selector item bounds before drawing and hit-testing them.
function TSkChart.MeasureTextWidth(const AFont: ISkFont; const AText: string): Single;
var
  Bounds: TRectF;
begin
  if AText = '' then
    Exit(0);

  AFont.MeasureText(AText, Bounds);
  Result := Bounds.Width;
end;

  // Draws the legend and time-range selector and records their rectangles for mouse hit-testing.
  // Renders the chart header and calculates its bottom edge for the plot layout. It draws the series
  //   legend and selectable time-range pills when enabled, measures text to size and position
  //   each item, applies active/hover/visibility styling, and stores the resulting rectangles
  //   for later mouse hit-testing.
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
  // Rebuild hit-test geometry on every paint so cached rectangles match the current layout.
  SetLength(FLegendItemRects, 0);
  SetLength(FRangeButtonRects, 0);

  // With both header sections hidden, the plot can start at the top of the inner card.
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

  // Lay out and draw the range selector on the right side of the header.
  if FShowTimeRanges and (FTimeRanges.Count > 0) then
  begin
    SetLength(FRangeButtonRects, FTimeRanges.Count);
    PillGap := 4;
    ContainerW := 6;

    // Measure every caption first because the container width depends on all button widths.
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

      // Cache the exact painted button bounds for later mouse hit-testing.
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

  // Draw the legend independently from the range selector; either section can be hidden.
  if FShowLegend and (FSeries.Count > 0) then
  begin
    SetLength(FLegendItemRects, FSeries.Count);
    DotRadius := Max(4.5, FLegendFontSize * 0.42);
    CurX := AInner.Left + 10;

    for I := 0 to FSeries.Count - 1 do
    begin
      TextW := MeasureTextWidth(LegendFont, FSeries[I].Title);
      ItemWidth := DotRadius * 2 + 8 + TextW;

      // Legend hit areas include a small margin around the dot and title for easier clicking.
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

  // Renders Y-axis values, horizontal grid lines, X-axis labels, and vertical grid lines.
  // Draws the Y-axis labels and horizontal grid lines, then renders the X-axis labels and optional
  //   vertical grid lines across the plot rectangle. Coordinates are derived from the plot
  //   bounds and configured axis ranges; grid visibility flags affect lines without changing
  //   the label data.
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

  // Each step defines one horizontal grid position and one corresponding numeric label.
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

  // X-axis label count also defines the number of evenly distributed vertical tick positions.
  LabelCount := FXLabels.Count;

  if LabelCount > 0 then
  begin
    for I := 0 to LabelCount - 1 do
    begin
      if LabelCount = 1 then
        // Normalize time to 0..1 across the window, then scale it into the plot width.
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

  // Builds the line geometry and its closed area-fill geometry. Depending on SmoothLines,
  // the line uses straight segments or cubic Bézier curves with the configured tension.
  // Converts a sequence of plot-space points into a Skia line path and a closed area-fill path. It
  //   uses straight segments when smoothing is disabled or there are too few points; otherwise
  //   it calculates cubic Bézier control points from neighboring samples and the configured
  //   tension. The fill path follows the same curve and closes down to the chart baseline so it
  //   can be painted beneath the stroke.
procedure TSkChart.BuildSeriesPaths(const APoints: TArray<TPointF>; ATopY, ABottomY: Single;
  out ALinePath, AFillPath: ISkPath);
var
  LineBuilder, FillBuilder: ISkPathBuilder;
  I, LastIdx: Integer;
  P0, P1, P2, P3, C1, C2: TPointF;
  TensionFactor, MinY, MaxY: Single;
begin
  // High(APoints) is the last valid sample index; fewer than two points cannot form a line.
  LastIdx := High(APoints);
  if LastIdx < 1 then
  begin
    ALinePath := nil;
    AFillPath := nil;
    Exit;
  end;

  // Separate builders are required because the line remains open while the area path is closed.
  LineBuilder := TSkPathBuilder.Create;
  FillBuilder := TSkPathBuilder.Create;

  // Keep Bézier control-point Y coordinates within the vertical plot bounds.
  MinY := Min(ATopY, ABottomY);
  MaxY := Max(ATopY, ABottomY);

  LineBuilder.MoveTo(APoints[0].X, APoints[0].Y);
  FillBuilder.MoveTo(APoints[0].X, ABottomY);
  FillBuilder.LineTo(APoints[0].X, APoints[0].Y);

  // With two points there is no reliable neighboring tangent, so use straight segments.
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
    // Convert the public tension setting into a conservative control-handle multiplier.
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

      // C1 and C2 are the outgoing/incoming Bézier handles for the P1-to-P2 segment.
      // Their Y values are clamped to the plot area to avoid control handles escaping vertically.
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

  // Return to the baseline and close the fill polygon beneath the complete curve.
  FillBuilder.LineTo(APoints[LastIdx].X, ABottomY);
  FillBuilder.Close;

  ALinePath := LineBuilder.Detach;
  AFillPath := FillBuilder.Detach;
end;

  // Converts visible timestamped samples into plot coordinates, clips drawing to the plot,
  // and paints each series' gradient area followed by its stroked line.
  // Renders each visible series inside the plot rectangle. It filters samples to the active time
  //   window, maps timestamps to X coordinates and values to clamped Y coordinates, builds
  //   line/fill paths, clips drawing to the plot area, paints the translucent vertical gradient
  //   when enabled, and finally strokes the line with the configured color and width.
procedure TSkChart.DrawSeries(const ACanvas: ISkCanvas; const APlotRect: TRectF);
var
  SIdx, PIdx, PtCount: Integer;
  Item: TSkChartSeriesItem;
  Pts: TArray<TPointF>;
  SpanV, RawVal, NormY, X, Y: Single;
  LinePath, FillPath: ISkPath;
  Paint: ISkPaint;
  TopCol, BotCol: TAlphaColor;
  StartTime, EndTime, TimeSpan: TDateTime;
  PointTime: TDateTime;
begin
  // Protect the value-to-pixel normalization from a zero-height numeric range.
  SpanV := FMaxValue - FMinValue;
  if SameValue(SpanV, 0) then
    SpanV := 1.0;

  GetTimeWindow(StartTime, EndTime);
  TimeSpan := EndTime - StartTime;
  if TimeSpan <= 0 then
    TimeSpan := 1 / 86400; // one second, avoids division by zero

  ACanvas.Save;
  try
    ACanvas.ClipRect(RectF(APlotRect.Left, APlotRect.Top,
      APlotRect.Right, APlotRect.Bottom));

    for SIdx := 0 to FSeries.Count - 1 do
    begin
      Item := FSeries[SIdx];
      if not Item.Visible then
        Continue;

      // First count in-range points so the dynamic coordinate array has its exact required size.
      PtCount := 0;
      for PIdx := 0 to Item.Points.Count - 1 do
      begin
        PointTime := Item.Points[PIdx].Timestamp;
        if (PointTime > 0) and (PointTime >= StartTime) and
           (PointTime <= EndTime) then
          Inc(PtCount);
      end;

      if PtCount < 2 then
        Continue;

      // Allocate the coordinate buffer, then perform a second pass to populate it.
      SetLength(Pts, PtCount);
      PtCount := 0;
      for PIdx := 0 to Item.Points.Count - 1 do
      begin
        PointTime := Item.Points[PIdx].Timestamp;
        if (PointTime <= 0) or (PointTime < StartTime) or
           (PointTime > EndTime) then
          Continue;

        X := APlotRect.Left +
          EnsureRange((PointTime - StartTime) / TimeSpan, 0.0, 1.0) *
          APlotRect.Width;
        // Normalize the measurement against the Y range; screen Y grows downward, so invert it.
        RawVal := Item.Points[PIdx].Value;
        NormY := EnsureRange((RawVal - FMinValue) / SpanV, 0.0, 1.0);
        Y := APlotRect.Bottom - NormY * APlotRect.Height;
        Pts[PtCount] := TPointF.Create(X, Y);
        Inc(PtCount);
      end;

      BuildSeriesPaths(Pts, APlotRect.Top, APlotRect.Bottom, LinePath, FillPath);
      if (LinePath = nil) or (FillPath = nil) then
        Continue;

      // Draw the area first so the opaque series stroke remains visually dominant above it.
      if Item.FillAlpha > 0 then
      begin
        // Preserve the series RGB color while applying FillAlpha at the top of the gradient.
        TopCol := (Item.Color and $00FFFFFF) or
          (Cardinal(Item.FillAlpha) shl 24);
        BotCol := Item.Color and $00FFFFFF;
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Style := TSkPaintStyle.Fill;
        Paint.Shader := TSkShader.MakeGradientLinear(
          TPointF.Create(APlotRect.Left, APlotRect.Top),
          TPointF.Create(APlotRect.Left, APlotRect.Bottom),
          [TopCol, BotCol], nil, TSkTileMode.Clamp);
        ACanvas.DrawPath(FillPath, Paint);
      end;

      // The line is a separate stroke pass with rounded caps/joins for a smooth appearance.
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

  // Main rendering pipeline: applies opacity and rounded clipping, draws the card/header,
  // computes the plot area, then renders axes and series before restoring the canvas state.
  // Draws the complete chart into the supplied Skia canvas rectangle. It optionally creates an
  //   opacity layer, clips content to the rounded card shape, paints the background, draws the
  //   header, computes plot margins from axis text and header dimensions, draws axes and
  //   series, restores the canvas state, and paints the optional border.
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
  // A fully transparent control has nothing visible to contribute to the canvas.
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
    // Cache the actual drawing bounds because mouse hit-testing must use the same geometry.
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

      // Reserve padding inside the card so content does not touch the rounded border.
      Inner := RectF(
        R.Left + 16,
        R.Top + 14,
        R.Right - 18,
        R.Bottom - 14
      );

      DrawHeader(ACanvas, Inner, HeaderBottom);

      // Measure the widest Y-axis label to reserve enough horizontal room for the axis text.
      AxisFont := MakeFont(FAxisFontSize, False);
      LeftAxisW := MeasureTextWidth(
        AxisFont,
        Format('%.0f%s', [FMaxValue, FYAxisSuffix])
      ) + 14;

      BottomAxisH := FAxisFontSize + 14;

      // The plot rectangle excludes the Y-axis gutter, header, and X-axis label area.
      PlotRect := RectF(
        Inner.Left + LeftAxisW,
        HeaderBottom + 16,
        Inner.Right - 6,
        Inner.Bottom - BottomAxisH
      );

      // Skip plot drawing when the control is too small to provide a meaningful data area.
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

  // TSkCustomWinControl drawing entry point; delegates the actual chart rendering to DrawTo.
  // Implements the inherited Skia drawing hook by forwarding the destination rectangle and opacity
  //   to DrawTo. This keeps the control's rendering pipeline centralized in one routine.
procedure TSkChart.Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
  const AOpacity: Single);
begin
  DrawTo(ACanvas, ADest, AOpacity);
end;

  // A size change alters all layout and hit-test coordinates, so the control must repaint.
  // Responds to VCL size changes by running the inherited resize handling and requesting a repaint,
  //   because the header, plot rectangle, axes, and hit-test areas all depend on the control
  //   dimensions.
procedure TSkChart.Resize;
begin
  inherited;
  SetLength(FRangeButtonRects, 0);
  RefreshControl;
end;

  // Uses Redraw at design time for immediate designer feedback and normal Refresh at runtime.
  // Chooses the appropriate refresh mechanism for the current component state: design-time changes
  //   request a direct redraw, while runtime changes use the normal control refresh path.
procedure TSkChart.ForceDesignRepaint;
begin
  if csDesigning in ComponentState then
    Redraw
  else
    RefreshControl;
end;

  // Allows the range selector to be selected in the form designer instead of treating it
  // as passive painted content; read-only/hidden configurations remain non-interactive.
  // Handles the VCL designer hit-test message so time-range selector items can be selected and
  //   edited at design time. The method respects read-only/visibility state and checks the
  //   pointer against the range-button rectangles before deciding whether the control should
  //   claim the hit.
procedure TSkChart.CMDesignHitTest(var Message: TCMDesignHitTest);
var
  Pt: TPointF;
begin
  // Default to no designer hit; claim the hit only when the pointer is over an active range button.
  Message.Result := 0;

  if FReadOnly or (not FShowTimeRanges) or (FTimeRanges.Count = 0) then
    Exit;

  EnsureRangeButtonRects;

  Pt := TPointF.Create(Message.Pos.X, Message.Pos.Y);

  if HitTestRange(Pt) >= 0 then
    Message.Result := 1;
end;


  // Handles mouse interaction with range buttons and legend entries. A click is committed
  // on mouse-up only when release occurs over the same item that received mouse-down.
  // Processes mouse messages for the chart's interactive header elements before delegating unhandled
  //   messages to the inherited window procedure. Mouse-down captures the intended range or
  //   legend item; mouse-up activates it only if release occurs over the same item. Mouse
  //   movement updates hover state and cursor feedback, while capture-change handling clears
  //   stale pressed state.
procedure TSkChart.WndProc(var Message: TMessage);
var
  Pt: TPointF;
  CurPos: TPoint;
  HitIdx, I: Integer;
begin
  // Process only the messages needed by the chart's custom header interactions.
  case Message.Msg of

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
      begin
        SetCapture(Handle);

        FDownRangeIndex := -1;
        FDownLegendIndex := -1;

        if not FReadOnly then
        begin
          // Convert the global mouse position to control coordinates before testing chart items.
          GetCursorPos(CurPos);
          Winapi.Windows.ScreenToClient(Handle, CurPos);
          Pt := TPointF.Create(CurPos.X, CurPos.Y);

          // Recalculate bounds before hit-testing, then update hover feedback only on state changes.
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
        // Save the original pressed target because the indices are cleared after capture release.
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
          // A range press takes precedence; only if no range was pressed can a legend entry be toggled.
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
          // Leaving the control removes the hover highlight from the previously active range option.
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

    // Capture can be lost externally; clear pressed indices to prevent stale clicks.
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


  // Handles WM_SETCURSOR so the pointer reflects the range selector's interactive area.
  // Handles WM_SETCURSOR and applies the cursor appropriate to the current pointer position. The
  //   inherited message processing is retained when the chart does not need to override the
  //   cursor.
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

  // Clears hover state after the pointer leaves the control.
  // Clears the range hover state when the pointer leaves the control and requests a redraw if the
  //   visual hover indication needs to disappear.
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

  // Changes the chart card's background color and requests repainting only when the new color
  //   differs from the current setting.
procedure TSkChart.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    RefreshControl;
  end;
end;

  // Changes the outline color used when the chart border is enabled, then refreshes the control if
  //   the value changed.
procedure TSkChart.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    RefreshControl;
  end;
end;

  // Changes the color used for chart grid lines and refreshes the rendering when necessary.
procedure TSkChart.SetGridColor(const Value: TAlphaColor);
begin
  if FGridColor <> Value then
  begin
    FGridColor := Value;
    RefreshControl;
  end;
end;

  // Changes the color used for axis labels and requests a repaint when the setting changes.
procedure TSkChart.SetAxisTextColor(const Value: TAlphaColor);
begin
  if FAxisTextColor <> Value then
  begin
    FAxisTextColor := Value;
    RefreshControl;
  end;
end;

  // Changes the text color used by the series legend and refreshes the chart when necessary.
procedure TSkChart.SetLegendTextColor(const Value: TAlphaColor);
begin
  if FLegendTextColor <> Value then
  begin
    FLegendTextColor := Value;
    RefreshControl;
  end;
end;

  // Changes the background color of the time-range selector container and requests a repaint when
  //   the color changes.
procedure TSkChart.SetRangeContainerColor(const Value: TAlphaColor);
begin
  if FRangeContainerColor <> Value then
  begin
    FRangeContainerColor := Value;
    RefreshControl;
  end;
end;

  // Changes the background color used by the currently selected time-range option and refreshes the
  //   control when needed.
procedure TSkChart.SetRangeActiveColor(const Value: TAlphaColor);
begin
  if FRangeActiveColor <> Value then
  begin
    FRangeActiveColor := Value;
    RefreshControl;
  end;
end;

  // Changes the background color used while the pointer hovers over a time-range option and
  //   refreshes the control when needed.
procedure TSkChart.SetRangeHoverColor(const Value: TAlphaColor);
begin
  if FRangeHoverColor <> Value then
  begin
    FRangeHoverColor := Value;
    RefreshControl;
  end;
end;

  // Changes the text color used by inactive time-range options and requests a repaint when changed.
procedure TSkChart.SetRangeTextColor(const Value: TAlphaColor);
begin
  if FRangeTextColor <> Value then
  begin
    FRangeTextColor := Value;
    RefreshControl;
  end;
end;

  // Changes the text color used by the active time-range option and refreshes the chart when
  //   necessary.
procedure TSkChart.SetRangeActiveTextColor(const Value: TAlphaColor);
begin
  if FRangeActiveTextColor <> Value then
  begin
    FRangeActiveTextColor := Value;
    RefreshControl;
  end;
end;

  // Sets the rounded-card corner radius used by clipping and border drawing. A change affects the
  //   overall card silhouette, so the control is repainted.
procedure TSkChart.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    FCornerRadius := Value;
    RefreshControl;
  end;
end;

  // Sets the thickness of the optional chart border. The setter validates/normalizes the supplied
  //   width in its implementation and repaints when the effective value changes.
procedure TSkChart.SetBorderWidth(const Value: Single);
begin
  if not SameValue(FBorderWidth, Value) then
  begin
    FBorderWidth := Value;
    RefreshControl;
  end;
end;

  // Enables or disables border rendering without changing the border color or width. The control is
  //   repainted so the new setting is visible.
procedure TSkChart.SetShowBorder(const Value: Boolean);
begin
  if FShowBorder <> Value then
  begin
    FShowBorder := Value;
    RefreshControl;
  end;
end;

  // Controls whether the series legend is drawn in the header. Changing it affects header layout and
  //   therefore the available plot area, so a repaint is required.
procedure TSkChart.SetShowLegend(const Value: Boolean);
begin
  if FShowLegend <> Value then
  begin
    FShowLegend := Value;
    ForceDesignRepaint;
  end;
end;

  // Controls whether the time-range selector is displayed. The header and plot layout change with
  //   this option, so the control is refreshed.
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

  // Enables or disables horizontal grid lines across the plot area without changing the Y-axis
  //   labels.
procedure TSkChart.SetShowHorizontalGrid(const Value: Boolean);
begin
  if FShowHorizontalGrid <> Value then
  begin
    FShowHorizontalGrid := Value;
    RefreshControl;
  end;
end;

  // Enables or disables vertical grid lines aligned with X-axis ticks without changing the X-axis
  //   label collection.
procedure TSkChart.SetShowVerticalGrid(const Value: Boolean);
begin
  if FShowVerticalGrid <> Value then
  begin
    FShowVerticalGrid := Value;
    RefreshControl;
  end;
end;

  // Selects whether series paths use cubic Bézier smoothing or straight line segments. A change
  //   affects the geometry of every rendered series.
procedure TSkChart.SetSmoothLines(const Value: Boolean);
begin
  if FSmoothLines <> Value then
  begin
    FSmoothLines := Value;
    ForceDesignRepaint;
  end;
end;

  // Adjusts the influence of neighboring samples on Bézier control points. The implementation
  //   constrains the accepted range so the curve does not become excessively distorted.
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

  // Controls whether clicking a legend item toggles that series' Visible state. This changes
  //   interaction behavior rather than the stored series data.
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

  // Controls how the horizontal time window is selected. When enabled, the chart follows the current
  //   time and selected range; when disabled, the window is derived from the timestamps present
  //   in the series.
procedure TSkChart.SetAutoPreviewByRange(const Value: Boolean);
begin
  if FAutoPreviewByRange <> Value then
  begin
    FAutoPreviewByRange := Value;
    UpdateTimeAxis;
    ForceDesignRepaint;
  end;
end;

  // Enables or disables interactive changes made through the chart header. Read-only mode preserves
  //   rendering but prevents user actions such as selecting ranges or toggling series.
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

  // Changes the lower bound of the Y-axis value range. The setter maintains a valid range
  //   relationship in conjunction with MaxValue and refreshes the chart because all sample Y
  //   coordinates may change.
procedure TSkChart.SetMinValue(const Value: Single);
begin
  if not SameValue(FMinValue, Value) then
  begin
    FMinValue := Value;
    ForceDesignRepaint;
  end;
end;

  // Changes the upper bound of the Y-axis value range. The setter maintains a valid range
  //   relationship in conjunction with MinValue and refreshes the chart because all sample Y
  //   coordinates may change.
procedure TSkChart.SetMaxValue(const Value: Single);
begin
  if not SameValue(FMaxValue, Value) then
  begin
    FMaxValue := Value;
    ForceDesignRepaint;
  end;
end;

  // Sets the number of intervals used to divide the Y axis. The implementation enforces a sensible
  //   minimum so grid/label calculations cannot divide by zero.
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

  // Changes the text appended to Y-axis values, such as a percent sign or unit abbreviation. The
  //   axis labels must be redrawn to display the new suffix.
procedure TSkChart.SetYAxisSuffix(const Value: string);
begin
  if FYAxisSuffix <> Value then
  begin
    FYAxisSuffix := Value;
    ForceDesignRepaint;
  end;
end;

  // Changes the font size used for axis labels. Because text width affects plot margins, a repaint
  //   recalculates both typography and chart layout.
procedure TSkChart.SetAxisFontSize(const Value: Single);
begin
  if not SameValue(FAxisFontSize, Value) then
  begin
    FAxisFontSize := Value;
    ForceDesignRepaint;
  end;
end;

  // Changes the font size used for series names in the legend. The header item widths may change, so
  //   the chart is repainted.
procedure TSkChart.SetLegendFontSize(const Value: Single);
begin
  if not SameValue(FLegendFontSize, Value) then
  begin
    FLegendFontSize := Value;
    ForceDesignRepaint;
  end;
end;

  // Changes the font size used by the time-range selector captions. The selector button widths and
  //   header layout may change, requiring a repaint.
procedure TSkChart.SetRangeFontSize(const Value: Single);
begin
  if not SameValue(FRangeFontSize, Value) then
  begin
    FRangeFontSize := Value;
    ForceDesignRepaint;
  end;
end;

  // Assigns incoming series data to the chart's existing owned collection rather than replacing that
  //   collection object. This preserves the owner relationship used for update notifications.
procedure TSkChart.SetSeries(const Value: TSkChartSeriesCollection);
begin
  FSeries.Assign(Value);
end;

  // Copies supplied X-axis labels into the chart's existing owned label collection, preserving its
  //   link to the chart and its update notifications.
procedure TSkChart.SetXLabels(const Value: TSkChartAxisLabels);
begin
  FXLabels.Assign(Value);
end;

  // Copies supplied time-range options into the chart's existing owned collection so the selector
  //   retains its owner relationship.
procedure TSkChart.SetTimeRanges(const Value: TSkChartTimeRanges);
begin
  FTimeRanges.Assign(Value);

  if FTimeRanges.Count = 0 then
    FActiveRangeIndex := -1
  else if (FActiveRangeIndex < 0) or (FActiveRangeIndex >= FTimeRanges.Count) then
    SetActiveRangeIndex(0)
  else
    UpdateTimeAxis;

  ForceDesignRepaint;
end;

  // Changes the selected time-range option after validating the requested index against the
  //   available range items. The active range determines the visible time window, tick spacing,
  //   and label density; the setter updates the axis and refreshes the chart.
procedure TSkChart.SetActiveRangeIndex(const Value: Integer);
begin
  if (Value < 0) or (Value >= FTimeRanges.Count) then
    Exit;

  if FActiveRangeIndex = Value then
    Exit;

  FActiveRangeIndex := Value;
  FHoverRangeIndex := -1;

  UpdateTimeAxis;
  ForceDesignRepaint;

  if Assigned(FOnRangeChange) then
    FOnRangeChange(
      Self,
      FActiveRangeIndex,
      FTimeRanges[FActiveRangeIndex].Caption
    );
end;

end.
