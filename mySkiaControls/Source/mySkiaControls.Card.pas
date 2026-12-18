unit mySkiaControls.Card;

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Math,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.Skia,
  System.Skia,
  mySkiaControls.Types,
  mySkiaControls.Icons;

type
  // A dynamic array of floating-point samples used as the source data for the card's sparkline.
  // Each array element represents one measurement; its position determines its horizontal order.
  TSkSparklineArray = TArray<Single>;

  // Represents one measurement in the sparkline collection. Using collection items
  // allows the values to be edited individually in the Object Inspector and streamed
  // as part of the owning card component.
  TSkSparklinePoint = class(TCollectionItem)
  private
    // Numeric measurement represented by this point. The drawing code maps its
    // value into the vertical range of the sparkline.
    FValue: Single;
    // Updates the measurement and notifies the collection when the value changes,
    // allowing the owning card to refresh its visual representation.
    procedure SetValue(const AValue: Single);
  protected
    // Supplies a descriptive name for this item in the Object Inspector, including
    // its collection index and current numeric value.
    function GetDisplayName: string; override;
  public
    // Copies the measurement from another sparkline point. This supports standard
    // TPersistent assignment and collection operations such as Assign.
    procedure Assign(Source: TPersistent); override;
  published
    // The measurement stored by this point. Writes go through SetValue so that
    // collection change notifications are generated when the value is modified.
    property Value: Single read FValue write SetValue;
  end;

  // A strongly typed collection of sparkline points owned by a persistent object
  // (normally TSkCard). It provides typed access while retaining Delphi collection
  // features such as streaming, assignment, update batching, and Object Inspector editing.
  TSkSparklinePoints = class(TOwnedCollection)
  private
    // Returns a collection item as TSkSparklinePoint instead of the generic
    // TCollectionItem type exposed by the base collection.
    function GetItem(Index: Integer): TSkSparklinePoint;
    // Assigns a point at the specified collection index using the strongly typed
    // TSkSparklinePoint interface.
    procedure SetItem(Index: Integer; const Value: TSkSparklinePoint);
  protected
    // Receives collection change notifications. The implementation forwards the
    // notification and asks the owning card to repaint so edited points become visible.
    procedure Update(Item: TCollectionItem); override;
  public
    // Creates a collection associated with AOwner and restricts its items to
    // TSkSparklinePoint instances.
    constructor Create(AOwner: TPersistent);
    // Adds a new point and returns it with the concrete TSkSparklinePoint type.
    function Add: TSkSparklinePoint;
    // Exports the collection values into a simple dynamic array, which is convenient
    // for assigning or processing sparkline data without collection objects.
    function ToArray: TSkSparklineArray;
    // Replaces the collection contents with the supplied array values. Collection
    // notifications are grouped so the owner is not asked to repaint for every item.
    procedure FromArray(const AValues: TSkSparklineArray);
    // Default indexed access to the strongly typed points, allowing syntax such as
    // Points[0].Value without explicitly calling GetItem.
    property Items[Index: Integer]: TSkSparklinePoint read GetItem write SetItem; default;
  end;

  // A custom Skia-rendered VCL control that presents a metric card. It combines
  // a title, primary value, optional subtitle and trend, an icon, a colored accent,
  // a border, and an optional sparkline. TSkCustomWinControl supplies the VCL/Skia
  // control infrastructure; TSkCard defines the card-specific data and rendering.
  TSkCard = class(TSkCustomWinControl)
  private
    // Main heading displayed near the top of the card.
    FTitle: string;
    // Primary metric displayed more prominently than the title and supporting text.
    FValue: string;
    // Controls whether the primary metric is drawn; the stored value is retained
    // when hidden so it can be shown again without being reassigned.
    FShowValue: Boolean;
    // Optional supporting text displayed below the primary value.
    FSubtitle: string;
    // Optional trend annotation, for example a percentage change or direction indicator.
    FTrendText: string;
    // Color used specifically for the trend annotation, allowing positive/negative
    // or otherwise meaningful trends to be distinguished visually.
    FTrendColor: TAlphaColor;
    // Enables or suppresses the trend annotation without clearing its text.
    FShowTrend: boolean;

    // Color of the narrow decorative accent strip drawn along the card's left edge.
    FAccentColor: TAlphaColor;
    // Width of the accent strip in Skia canvas coordinate units. A zero width
    // effectively removes the strip even when ShowAccent is enabled.
    FAccentWidth: Single;
    // Fill color used for the rounded card surface. It is also used as the basis
    // for choosing a contrasting automatic icon color.
    FBackgroundColor: TAlphaColor;
    // Stroke color used for the card outline when ShowBorder is enabled.
    FBorderColor: TAlphaColor;
    // Text color for the title.
    FTitleColor: TAlphaColor;
    // Text color for the primary metric.
    FValueColor: TAlphaColor;
    // Text color used for the subtitle. The trend annotation has its own independent
    // color in FTrendColor.
    FSubtitleColor: TAlphaColor;

    // Radius applied to the card's rounded corners.
    FCornerRadius: Single;
    // Thickness of the outline stroke. The border is drawn only when this value
    // is greater than zero and ShowBorder is enabled.
    FBorderWidth: Single;
    // Determines whether the decorative accent strip is rendered.
    FShowAccent: Boolean;
    // Determines whether the card outline is rendered.
    FShowBorder: Boolean;

    // Font size used for the card title.
    FTitleFontSize: Single;
    // Font size used for the primary metric, normally the largest text on the card.
    FValueFontSize: Single;
    // Font size used for supporting text and the trend annotation.
    FSubtitleFontSize: Single;

    // Selects a predefined icon from TSkIcons, or sciCustom when user-supplied SVG
    // markup in FIconSvg should be rendered. sciNone represents no selected icon.
    FIcon: TSkCardIcon;
    // Holds custom SVG markup as text lines. TStringList is used at runtime so
    // changes can be observed through its OnChange event.
    FIconSvg: TStrings;
    // Defines whether the SVG is rendered with its original colors or recolored
    // using FIconColor (tint mode).
    FIconColorMode: TSkIconColorMode;
    // Explicit or automatically selected color used for the icon tint and fallback
    // design-time placeholder.
    FIconColor: TAlphaColor;
    // When enabled, the icon color is recalculated from the card background to
    // provide a basic contrasting foreground. Disabling it preserves manual color.
    FAutoIconColor: Boolean;
    // Background color of the rounded chip behind the icon. A fully transparent
    // value triggers the implementation's translucent icon-color fallback.
    FIconBackgroundColor: TAlphaColor;
    // Corner radius of the rounded background chip drawn behind the icon.
    FIconBackgroundRadius: Single;
    // Width and height allocated to the SVG icon; the icon is rendered into a
    // square area of this size.
    FIconSize: Single;
    // Determines whether the icon is placed to the left, right, or above the text.
    FIconPosition: TSkIconPosition;
    // Allows the icon to be hidden without changing the selected icon or its settings.
    FShowIcon: Boolean;

    // Enables or disables the miniature data plot at the bottom of the card.
    FShowSparkLine: Boolean;
    // Owned collection containing the ordered measurements used to build the
    // sparkline path. The collection notifies this card when its contents change.
    FSparklinePoints: TSkSparklinePoints;
    // Main color of the sparkline stroke and the upper color of its translucent fill.
    FSparklineColor: TAlphaColor;
    // Alpha component (0..255) used for the gradient fill beneath the sparkline.
    // Lower values make the filled area more transparent.
    FSparklineFillAlpha: Byte;

    // Exact SVG source used to create FCachedSvgDOM. Comparing the source text
    // avoids reparsing unchanged SVG markup during subsequent paint operations.
    FCachedSvgText: string;
    // Parsed Skia SVG document retained between paints. The interface manages its
    // lifetime through reference counting; it is cleared when the SVG source changes.
    FCachedSvgDOM: ISkSVGDOM;

    // Called by FIconSvg when its text changes. Invalidates the cached parsed SVG
    // and requests a repaint when the custom icon is currently selected.
    procedure IconSvgChanged(Sender: TObject);

    procedure SetTitle(const Value: string);
    procedure SetValue(const Value: string);
    procedure SetShowValue(const Value: Boolean);
    procedure SetSubtitle(const Value: string);
    procedure SetTrendText(const Value: string);
    procedure SetTrendColor(const Value: TAlphaColor);
    procedure SetShowTrend(const Value: Boolean);

    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetAccentWidth(const Value: Single);
    procedure SetBackgroundColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetTitleColor(const Value: TAlphaColor);
    procedure SetValueColor(const Value: TAlphaColor);
    procedure SetSubtitleColor(const Value: TAlphaColor);

    procedure SetCornerRadius(const Value: Single);
    procedure SetBorderWidth(const Value: Single);
    procedure SetShowAccent(const Value: Boolean);
    procedure SetShowBorder(const Value: Boolean);

    procedure SetTitleFontSize(const Value: Single);
    procedure SetValueFontSize(const Value: Single);
    procedure SetSubtitleFontSize(const Value: Single);

    procedure SetIcon(const Value: TSkCardIcon);
    procedure SetIconSvg(const Value: TStrings);
    procedure SetIconColorMode(const Value: TSkIconColorMode);
    procedure SetIconColor(const Value: TAlphaColor);
    procedure SetAutoIconColor(const Value: Boolean);
    procedure SetIconBackgroundColor(const Value: TAlphaColor);
    procedure SetIconBackgroundRadius(const Value: Single);
    procedure SetIconSize(const Value: Single);
    procedure SetIconPosition(const Value: TSkIconPosition);
    procedure SetShowIcon(const Value: Boolean);

    procedure SetShowSparkLine(const Value: Boolean);
    procedure SetSparklinePoints(const Value: TSkSparklinePoints);
    procedure SetSparklineColor(const Value: TAlphaColor);
    procedure SetSparklineFillAlpha(const Value: Byte);
    function GetSparklineValues: TSkSparklineArray;

    // Chooses a simple black or white icon tint from the current background brightness.
    // Does nothing when automatic icon coloring is disabled.
    procedure UpdateAutoIconColor;
    // Returns the SVG source appropriate for the selected icon: user-provided text
    // for sciCustom, or the built-in SVG associated with the selected icon otherwise.
    function GetEffectiveSvg: string;
    // Returns the parsed SVG document, creating and caching it when the effective
    // SVG source differs from the previously parsed source.
    function GetSvgDOM: ISkSVGDOM;
    // Calculates the square destination rectangle for the icon within the supplied
    // card bounds. The result depends on icon size and the selected position.
    function IconRect(const R: TRectF): TRectF;
    // Draws the icon background chip and then renders the selected SVG into R.
    // In tint mode, a Skia color filter recolors the SVG while preserving its shape.
    procedure DrawIcon(const Canvas: ISkCanvas; const R: TRectF);
    // Draws one line of text using the requested font size, color, and weight.
    // X and Y specify the text baseline origin in canvas coordinates.
    procedure DrawTextLine(const Canvas: ISkCanvas; const S: string;
      X, Y, Size: Single; Color: TAlphaColor; Bold: Boolean);
    // Performs the complete card rendering operation in the supplied destination
    // rectangle. It coordinates clipping, background, text, accent, sparkline, icon,
    // border, and optional overall opacity.
    procedure DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF; const AOpacity: Single = 1.0);
    // Requests a repaint in both the form designer and a running application. This
    // wrapper is used by setters and collection notifications after visual data changes.
    procedure ForceDesignRepaint;
  protected
    // Overrides the base Skia control drawing hook and delegates the card-specific
    // rendering to DrawTo using the destination rectangle and opacity supplied by VCL/Skia.
    procedure Draw(const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single); override;
    // Ensures the card is repainted after its dimensions change, because the layout
    // of text, icon, accent, and sparkline is calculated from the current bounds.
    procedure Resize; override;
    // Draws the optional vertical accent and sparkline. ATopLimit marks the earliest
    // vertical position available to the graph so it does not overlap the text above it.
    procedure DrawAccentAndSparkline(const ACanvas: ISkCanvas; const R: TRectF;
      const ATopLimit: Single); virtual;
  public
    // Initializes the card defaults, creates its owned sparkline collection and SVG
    // text storage, and configures the initial control dimensions and painting style.
    constructor Create(AOwner: TComponent); override;
    // Releases objects created and owned by this control before the inherited VCL
    // destructor completes destruction of the base control.
    destructor Destroy; override;
    // Replaces all sparkline measurements from a simple array. This is a convenient
    // public alternative to editing collection items one at a time.
    procedure SetSparklineValues(const Value: TSkSparklineArray);
    // Array-based access to the sparkline data. Reading creates an array copy from
    // the collection; writing replaces the collection contents with the supplied values.
    property SparklineValues: TSkSparklineArray read GetSparklineValues write SetSparklineValues;
  published
    // Main heading displayed at the top of the card.
    property Title: string read FTitle write SetTitle;
    // Primary metric text, such as a number, percentage, or status.
    property Value: string read FValue write SetValue;
    // Shows or hides the primary metric without clearing its assigned text.
    property ShowValue: Boolean read FShowValue write SetShowValue default True;
    // Optional secondary description displayed below the primary metric.
    property Subtitle: string read FSubtitle write SetSubtitle;
    // Optional trend annotation, for example a change amount or direction.
    property TrendText: string read FTrendText write SetTrendText;
    // Color used to distinguish the trend annotation from the other card text.
    property TrendColor: TAlphaColor read FTrendColor write SetTrendColor default $FF22C55E;
    // Controls visibility of the trend annotation while retaining its text and color.
    property ShowTrend: Boolean read FShowTrend write SetShowTrend default true;

    // Color of the vertical accent strip at the left edge of the card.
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default $FF3B82F6;
    // Width of the accent strip; zero disables its visible width.
    property AccentWidth: Single read FAccentWidth write SetAccentWidth;
    // Fill color of the card surface. Changing it may also recalculate the automatic icon color.
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default SkDefaultBackground;
    // Color of the card outline when ShowBorder is enabled.
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default SkDefaultBorder;
    // Color used to draw the title text.
    property TitleColor: TAlphaColor read FTitleColor write SetTitleColor default SkDefaultTitleColor;
    // Color used to draw the primary metric text.
    property ValueColor: TAlphaColor read FValueColor write SetValueColor default SkDefaultValueColor;
    // Color used for the subtitle text.
    property SubtitleColor: TAlphaColor read FSubtitleColor write SetSubtitleColor default SkDefaultSubtitleColor;

    // Radius of the rounded card corners.
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    // Thickness of the card outline; a value of zero prevents the outline from being drawn.
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;

    // Shows or hides the decorative accent strip.
    property ShowAccent: Boolean read FShowAccent write SetShowAccent default True;
    // Shows or hides the card outline.
    property ShowBorder: Boolean read FShowBorder write SetShowBorder default True;

    // Font size of the title, expressed in canvas coordinate units.
    property TitleFontSize: Single read FTitleFontSize write SetTitleFontSize;
    // Font size of the primary metric, normally larger than the other text.
    property ValueFontSize: Single read FValueFontSize write SetValueFontSize;
    // Font size shared by the subtitle and trend annotation.
    property SubtitleFontSize: Single read FSubtitleFontSize write SetSubtitleFontSize;

    // Selects a built-in icon, a custom SVG (sciCustom), or no icon (sciNone).
    property Icon: TSkCardIcon read FIcon write SetIcon default sciNone;
    // SVG source text used when Icon is sciCustom. Supply SVG markup, not a file path.
    property IconSvg: TStrings read FIconSvg write SetIconSvg;
    // Chooses between recoloring the SVG with IconColor and preserving its original colors.
    property IconColorMode: TSkIconColorMode read FIconColorMode write SetIconColorMode default icmTint;
    // Tint color for the icon and the color basis for its translucent background fallback.
    property IconColor: TAlphaColor read FIconColor write SetIconColor default SkDefaultAccent;
    // Automatically chooses a black or white icon color according to BackgroundColor.
    property AutoIconColor: Boolean read FAutoIconColor write SetAutoIconColor default True;
    // Background chip color behind the icon. Fully transparent selects a translucent tint based on IconColor.
    property IconBackgroundColor: TAlphaColor read FIconBackgroundColor write SetIconBackgroundColor default $00000000;
    // Corner radius of the icon background chip.
    property IconBackgroundRadius: Single read FIconBackgroundRadius write SetIconBackgroundRadius;
    // Size of the square area reserved for the icon.
    property IconSize: Single read FIconSize write SetIconSize;
    // Places the icon to the left, right, or top of the card text.
    property IconPosition: TSkIconPosition read FIconPosition write SetIconPosition default ipLeft;
    // Controls icon visibility without changing the selected icon or its configuration.
    property ShowIcon: Boolean read FShowIcon write SetShowIcon default True;

    // Shows or hides the sparkline graph at the bottom of the card.
    property ShowSparkLine: Boolean read FShowSparkLine write SetShowSparkLine default True;
    // Collection of individual sparkline measurements, editable as collection items.
    property SparklinePoints: TSkSparklinePoints read FSparklinePoints write SetSparklinePoints;
    // Stroke color of the graph and base RGB color of its gradient fill.
    property SparklineColor: TAlphaColor read FSparklineColor write SetSparklineColor default $FF3B82F6;
    // Transparency of the gradient fill below the graph line; 0 is transparent and 255 is opaque.
    property SparklineFillAlpha: Byte read FSparklineFillAlpha write SetSparklineFillAlpha default 55;

  end;

implementation

{ TSkSparklinePoint }

// Copies the stored value when Source is another sparkline point. Delegating to
// the inherited method for other persistent types preserves the base class behavior.
procedure TSkSparklinePoint.Assign(Source: TPersistent);
begin
  if Source is TSkSparklinePoint then
    FValue := TSkSparklinePoint(Source).FValue
  else
    inherited;
end;

// Builds the item label shown by collection editors and the Object Inspector.
// Index identifies the point within the collection; FValue makes the label informative.
function TSkSparklinePoint.GetDisplayName: string;
begin
  Result := Format('Point %d (%.2f)', [Index, FValue]);
end;

// Changes the measurement only when its numeric value is meaningfully different.
// Changed(False) notifies the owning collection without requesting a structural update.
procedure TSkSparklinePoint.SetValue(const AValue: Single);
begin
  if not SameValue(FValue, AValue) then
  begin
    FValue := AValue;
    Changed(False);
  end;
end;

{ TSkSparklinePoints }

// Initializes an owned collection whose items are all TSkSparklinePoint objects.
// AOwner is retained by TOwnedCollection so updates can be routed to the card.
constructor TSkSparklinePoints.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkSparklinePoint);
end;

// Uses the base collection to create an item, then returns it as the concrete point type.
function TSkSparklinePoints.Add: TSkSparklinePoint;
begin
  Result := TSkSparklinePoint(inherited Add);
end;

// Provides type-safe indexed access while relying on TCollection for bounds handling.
function TSkSparklinePoints.GetItem(Index: Integer): TSkSparklinePoint;
begin
  Result := TSkSparklinePoint(inherited GetItem(Index));
end;

// Forwards indexed item assignment to the base collection, which performs the
// standard collection assignment and notification behavior.
procedure TSkSparklinePoints.SetItem(Index: Integer; const Value: TSkSparklinePoint);
begin
  inherited SetItem(Index, Value);
end;

// Called by the collection framework after an item or the collection changes.
// The inherited implementation performs the base notification; the owner check then
// refreshes the card when this collection belongs to a TSkCard instance.
procedure TSkSparklinePoints.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkCard then
    TSkCard(Owner).ForceDesignRepaint;
end;

// Converts object-based collection data into a plain array of Single values.
// The resulting array contains values in collection order and is independent of the items.
function TSkSparklinePoints.ToArray: TSkSparklineArray;
var
  I: Integer;
begin
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    Result[I] := Items[I].Value;
end;

// Rebuilds the collection from an array. BeginUpdate/EndUpdate brackets the operation
// so the collection can consolidate change notifications instead of refreshing the
// owner repeatedly while each point is added. EndUpdate is guaranteed by the finally block.
procedure TSkSparklinePoints.FromArray(const AValues: TSkSparklineArray);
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

{ TSkCard }

// Establishes the initial visual and data state of the card. The constructor also
// creates the owned sparkline collection and SVG text list, connects the SVG change
// notification, and configures the initial size and opaque/double-buffered painting.
constructor TSkCard.Create(AOwner: TComponent);
var
  SL: TStringList;
begin
  inherited Create(AOwner);

  FTitle                := 'CPU Usage';
  FValue                := '32.5%';
  FShowValue            := True;
  FSubtitle             := '';
  FTrendText            := '↑ +2.1%';
  FTrendColor           := $FF22C55E;

  FAccentColor          := $FF3B82F6;
  FAccentWidth          := 4.0;
  FBackgroundColor      := SkDefaultBackground;
  FBorderColor          := SkDefaultBorder;
  FTitleColor           := SkDefaultTitleColor;
  FValueColor           := SkDefaultValueColor;
  FSubtitleColor        := SkDefaultSubtitleColor;

  FCornerRadius         := 12;
  FBorderWidth          := 1;
  FShowAccent           := True;
  FShowBorder           := True;

  FTitleFontSize        := 12;
  FValueFontSize        := 26;
  FSubtitleFontSize     := 11;

  FIcon                 := sciNone;
  FIconColorMode        := icmTint;
  FIconColor            := SkDefaultAccent;
  FAutoIconColor        := True;
  FIconBackgroundColor  := $00000000;
  FIconBackgroundRadius := 8;
  FIconSize             := 36;
  FIconPosition         := ipLeft;
  FShowIcon             := True;

  FShowSparkLine        := True;
  FSparklinePoints      := TSkSparklinePoints.Create(Self);
  FSparklineColor       := $FF3B82F6;
  FSparklineFillAlpha   := 55;
  SetSparklineValues([28.0, 31.2, 29.5, 34.0, 32.5]);

  SL := TStringList.Create;
  SL.OnChange := IconSvgChanged;
  FIconSvg := SL;

  Width := 300;
  Height := 120;
  DoubleBuffered := True;
  ControlStyle := ControlStyle + [csOpaque];
end;

// Releases the TStringList and sparkline collection created by this control. These
// are ordinary owned objects, so they must be freed explicitly before inherited destruction.
destructor TSkCard.Destroy;
begin
  FIconSvg.Free;
  FSparklinePoints.Free;
  inherited;
end;

// TStringList invokes this handler when custom SVG text is edited. The cached source
// and parsed DOM are discarded because they no longer describe the current markup.
// A repaint is needed only when the custom icon is selected; otherwise the change is dormant.
procedure TSkCard.IconSvgChanged(Sender: TObject);
begin
  if FIcon = sciCustom then
  begin
    FCachedSvgText := '';
    FCachedSvgDOM := nil;
    ForceDesignRepaint;
  end;
end;

// Resolves the SVG source for the currently selected icon. Custom mode reads the
// editable FIconSvg text; built-in modes retrieve their SVG definition from TSkIcons.
function TSkCard.GetEffectiveSvg: string;
begin
  if FIcon = sciCustom then
  begin
    if Assigned(FIconSvg) then
      Result := FIconSvg.Text
    else
      Result := '';
  end
  else
    Result := TSkIcons.GetSvg(FIcon);
end;

// Converts the effective SVG source into Skia's parsed SVG document representation.
// Empty source produces no document. If the source matches the cached text, the existing
// DOM is reused; otherwise the SVG is parsed once and stored for subsequent paint calls.
function TSkCard.GetSvgDOM: ISkSVGDOM;
var
  SvgText: string;
begin
  SvgText := GetEffectiveSvg;

  if SvgText = '' then
    Exit(nil);

  if (SvgText = FCachedSvgText) and (FCachedSvgDOM <> nil) then
    Exit(FCachedSvgDOM);

  FCachedSvgText := SvgText;
  FCachedSvgDOM := TSkSVGDOM.Make(SvgText);

  Result := FCachedSvgDOM;
end;

// Selects a high-contrast black or white icon color using a weighted estimate of
// background brightness. The RGB weights approximate human sensitivity to green, red,
// and blue. This is a simple threshold-based contrast choice, not a full WCAG contrast test.
procedure TSkCard.UpdateAutoIconColor;
var
  Lum: Single;
  R, G, B: Byte;
begin
  if not FAutoIconColor then
    Exit;

  R := TAlphaColorRec(FBackgroundColor).R;
  G := TAlphaColorRec(FBackgroundColor).G;
  B := TAlphaColorRec(FBackgroundColor).B;

  // Weighted RGB brightness estimate: green contributes most, followed by red and blue.
  Lum := 0.299 * R + 0.587 * G + 0.114 * B;

  if Lum < 128 then
    FIconColor := $FFFFFFFF
  else
    FIconColor := $FF000000;
end;

// Draws a single text string directly onto the Skia canvas. Skia paint controls the
// antialiasing and color, while the selected typeface and size define the glyph appearance.
// Y is the text baseline coordinate rather than the top edge of the text bounds.
procedure TSkCard.DrawTextLine(const Canvas: ISkCanvas; const S: string;
  X, Y, Size: Single; Color: TAlphaColor; Bold: Boolean);
var
  Paint: ISkPaint;
  Font: ISkFont;
  Typeface: ISkTypeface;
  Name: string;
begin
  if S = '' then
    Exit;

  Paint := TSkPaint.Create;
  Paint.AntiAlias := True;
  Paint.Color := Color;

  if Bold then
    Name := 'Segoe UI Semibold'
  else
    Name := 'Segoe UI';

  Typeface := TSkTypeface.MakeFromName(Name, TSkFontStyle.Normal);
  Font := TSkFont.Create(Typeface, Size);
  Canvas.DrawSimpleText(S, X, Y, Font, Paint);
end;

// Computes the icon destination rectangle relative to the card bounds R. Left and
// right positions are vertically centered; the top position is horizontally centered.
// The fixed offsets provide spacing between the icon and the card edges.
function TSkCard.IconRect(const R: TRectF): TRectF;
var
  S: Single;
begin
  S := FIconSize;
  case FIconPosition of
    ipLeft:
      Result := RectF(R.Left + 20, R.Top + (R.Height - S) / 2,
                      R.Left + 20 + S, R.Top + (R.Height + S) / 2);
    ipRight:
      Result := RectF(R.Right - 20 - S, R.Top + (R.Height - S) / 2,
                      R.Right - 20,     R.Top + (R.Height + S) / 2);
    ipTop:
      Result := RectF(R.Left + (R.Width - S) / 2, R.Top + 16,
                      R.Left + (R.Width + S) / 2, R.Top + 16 + S);
  else
    Result := RectF(0, 0, 0, 0);
  end;
end;

// Entry point called by the inherited Skia control painting pipeline. Keeping the
// override small centralizes all card layout and drawing logic in DrawTo.
procedure TSkCard.Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
  const AOpacity: Single);
begin
  DrawTo(ACanvas, ADest, AOpacity);
end;

// Renders the icon and its rounded background chip. If no explicit chip color is
// configured, a low-alpha version of the icon color is used. The SVG is positioned by
// translating the canvas to R.Left/R.Top; tint mode uses a saved layer and SrcIn blend
// filtering so the SVG shape is recolored without changing its geometry. Save/Restore
// protect the caller's canvas transform and layer state.
procedure TSkCard.DrawIcon(const Canvas: ISkCanvas; const R: TRectF);
var
  Svg: ISkSVGDOM;
  Paint: ISkPaint;
  BgR: TRectF;
  ChipColor: TAlphaColor;
  C: TAlphaColorRec;
begin
  Svg := GetSvgDOM;

  if TAlphaColorRec(FIconBackgroundColor).A = 0 then
  begin
    C := TAlphaColorRec(FIconColor);
    C.A := 30;
    ChipColor := TAlphaColor(C);
  end
  else
    ChipColor := FIconBackgroundColor;

  BgR := RectF(R.Left - 8, R.Top - 8, R.Right + 8, R.Bottom + 8);
  Paint := TSkPaint.Create;
  Paint.AntiAlias := True;
  Paint.Color := ChipColor;
  Canvas.DrawRoundRect(BgR, FIconBackgroundRadius, FIconBackgroundRadius, Paint);

  if Svg = nil then
  begin
    if csDesigning in ComponentState then
    begin
      Paint.Color := FIconColor;
      Canvas.DrawRect(R, Paint);
    end;
    Exit;
  end;

  // Sets the SVG viewport to the icon destination dimensions so its viewBox is
  // rendered into the available icon area.
  Svg.SetContainerSize(TSizeF.Create(R.Width, R.Height));

  Canvas.Save;
  try
    Canvas.Translate(R.Left, R.Top);

    if FIconColorMode = icmTint then
    begin
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      // SrcIn keeps the source SVG alpha/shape and replaces its visible RGB color
      // with FIconColor, producing a monochrome tint while preserving transparency.
      Paint.ColorFilter := TSkColorFilter.MakeBlend(
        FIconColor, TSkBlendMode.SrcIn);
      // Render into a temporary layer with the color filter applied to the layer
      // content, then restore to composite that layer onto the destination canvas.
      Canvas.SaveLayer(Paint);
      try
        Svg.Render(Canvas);
      finally
        Canvas.Restore;
      end;
    end
    else
      Svg.Render(Canvas);
  finally
    Canvas.Restore;
  end;
end;


// Draws two independent decorative elements: the vertical accent strip and the data
// sparkline. The graph is built from the collection values, normalized into a drawing
// rectangle, then rendered as a gradient-filled closed path plus a stroked line.
procedure TSkCard.DrawAccentAndSparkline(const ACanvas: ISkCanvas;
  const R: TRectF; const ATopLimit: Single);
var
  Paint: ISkPaint;
  LinePath, FillPath: ISkPathBuilder;
  LineSkPath, FillSkPath: ISkPath;
  SparkRect, IconR: TRectF;
  I, Count: Integer;
  MinV, MaxV, SpanV, StepX, NormY, X, Y: Single;
  LeftInset, SparkLeft, SparkRight, SparkTop: Single;
  TopCol, BotCol: TAlphaColor;
  HasIcon: Boolean;
begin
  LeftInset := 0;

  // Draw the vertical accent independently of the sparkline.
  if FShowAccent and (FAccentWidth > 0) then
  begin
    LeftInset := Min(FAccentWidth, R.Width);

    ACanvas.Save;
    try
      ACanvas.ClipRect(
        TRectF.Create(R.Left, R.Top, R.Left + LeftInset, R.Bottom));

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FAccentColor;

      ACanvas.DrawRect(
        TRectF.Create(R.Left, R.Top, R.Left + LeftInset, R.Bottom),
        Paint);
    finally
      ACanvas.Restore;
    end;
  end;

  // The sparkline can be hidden without affecting the accent or icon.
  if not FShowSparkLine then
    Exit;

  Count := FSparklinePoints.Count;
  if Count < 2 then
    Exit;

  SparkLeft := R.Left + LeftInset + 12;
  SparkRight := R.Right - 12;

  HasIcon := FShowIcon and (FIcon <> sciNone);

  // Reserve space for the icon and its background.
  if HasIcon then
  begin
    IconR := IconRect(R);

    case FIconPosition of
      ipLeft:
        SparkLeft := Max(SparkLeft, IconR.Right + 24);

      ipRight:
        SparkRight := Min(SparkRight, IconR.Left - 24);
    end;
  end;

  // Keep the sparkline below the text and away from the card's bottom edge.
  SparkTop := Max(ATopLimit, R.Top + R.Height * 0.56);

  SparkRect := TRectF.Create(
    SparkLeft,
    SparkTop,
    SparkRight,
    R.Bottom - 8
  );

  if (SparkRect.Width <= 4) or (SparkRect.Height <= 4) then
    Exit;

  // Calculate the data range.
  MinV := FSparklinePoints[0].Value;
  MaxV := FSparklinePoints[0].Value;

  for I := 1 to Count - 1 do
  begin
    if FSparklinePoints[I].Value < MinV then
      MinV := FSparklinePoints[I].Value;

    if FSparklinePoints[I].Value > MaxV then
      MaxV := FSparklinePoints[I].Value;
  end;

  SpanV := MaxV - MinV;
  if SameValue(SpanV, 0) then
    // A flat data set has no vertical range. Using a non-zero span avoids division
    // by zero; all equal values then map to the same horizontal level.
    SpanV := 1.0;

  // Evenly distributes the samples across the graph width. Count - 1 is used
  // because the first and last points occupy the two horizontal endpoints.
  StepX := SparkRect.Width / (Count - 1);

  LinePath := TSkPathBuilder.Create;
  FillPath := TSkPathBuilder.Create;

  // Build the line and the filled area.
  for I := 0 to Count - 1 do
  begin
    X := SparkRect.Left + I * StepX;
    // Converts the sample into the normalized 0..1 range: the minimum maps to 0
    // and the maximum maps to 1, independent of the original measurement units.
    NormY := (FSparklinePoints[I].Value - MinV) / SpanV;
    // Canvas Y coordinates increase downward, so subtracting the normalized height
    // places larger values higher and smaller values lower in the graph.
    Y := SparkRect.Bottom - NormY * SparkRect.Height;

    if I = 0 then
    begin
      LinePath.MoveTo(X, Y);

      FillPath.MoveTo(X, SparkRect.Bottom);
      FillPath.LineTo(X, Y);
    end
    else
    begin
      LinePath.LineTo(X, Y);
      FillPath.LineTo(X, Y);
    end;
  end;

  FillPath.LineTo(SparkRect.Right, SparkRect.Bottom);
  FillPath.Close;

  LineSkPath := LinePath.Detach;
  FillSkPath := FillPath.Detach;

  // Keep the configured RGB channels but replace alpha with the requested fill alpha.
  TopCol := (FSparklineColor and $00FFFFFF) or
    (Cardinal(FSparklineFillAlpha) shl 24);

  // The lower gradient color uses the same RGB with zero alpha, fading to transparency.
  BotCol := FSparklineColor and $00FFFFFF;

  ACanvas.Save;
  try
    ACanvas.ClipRect(SparkRect);

    // Draw the gradient fill.
    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Style := TSkPaintStyle.Fill;
    Paint.Shader := TSkShader.MakeGradientLinear(
      TPointF.Create(SparkRect.Left, SparkRect.Top),
      TPointF.Create(SparkRect.Left, SparkRect.Bottom),
      [TopCol, BotCol],
      nil,
      TSkTileMode.Clamp
    );

    ACanvas.DrawPath(FillSkPath, Paint);

    // Draw the sparkline.
    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Style := TSkPaintStyle.Stroke;
    Paint.StrokeWidth := 2.0;
    Paint.Color := FSparklineColor;

    ACanvas.DrawPath(LineSkPath, Paint);
  finally
    ACanvas.Restore;
  end;
end;


// Coordinates the complete card layout and paint sequence. The optional opacity is
// applied to the entire card through a Skia save layer. The card is clipped to rounded
// bounds, its text area is adjusted to avoid the icon, and each visual element is drawn
// in a deliberate order so the icon, graph, and border appear above/below the right layers.
procedure TSkCard.DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
  const AOpacity: Single);
var
  R, Inner, IconR, TextR: TRectF;
  Paint, LayerPaint: ISkPaint;
  TitleX, TextY, LastTextY: Single;
  HasIcon, UsedLayer: Boolean;
  CardRRect: TSkRoundRect;
begin
  if AOpacity <= 0 then
    Exit;

  UsedLayer := False;

  if AOpacity < 1 then
  begin
    LayerPaint := TSkPaint.Create;
    LayerPaint.Alpha := Round(AOpacity * 255);
    // SaveLayer isolates the whole card so AOpacity can be applied uniformly to
    // background, text, icon, graph, and border rather than adjusting each paint separately.
    ACanvas.SaveLayer(LayerPaint);
    UsedLayer := True;
  end;

  try
    R := ARect;
    CardRRect := TSkRoundRect.Create(R, FCornerRadius, FCornerRadius);

    ACanvas.Save;
    try
      // Intersect the existing clip with the rounded card shape. This prevents
      // the background and interior content from drawing outside the card corners.
      ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);

      // Draw card background.
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FBackgroundColor;
      // Draw the outline as a stroke rather than a filled shape, so the card
      // background remains visible inside the border.
      ACanvas.DrawRoundRect(CardRRect, Paint);

      // Calculate the available content area.
      HasIcon := FShowIcon and (FIcon <> sciNone);

      // Start with a content rectangle inset from the left and right card edges.
      // The icon position may further reduce this rectangle before text is laid out.
      Inner := RectF(
        R.Left + 20,
        R.Top,
        R.Right - 16,
        R.Bottom
      );

      if HasIcon then
      begin
        IconR := IconRect(R);

        case FIconPosition of
          ipLeft:
            Inner.Left := IconR.Right + 16;

          ipRight:
            Inner.Right := IconR.Left - 16;

          ipTop:
            Inner.Top := IconR.Bottom + 12;
        end;
      end;

      TextR := Inner;
      TitleX := TextR.Left;

      // Draw title.
      TextY := TextR.Top + FTitleFontSize + 12;

      DrawTextLine(
        ACanvas,
        FTitle,
        TitleX,
        TextY,
        FTitleFontSize,
        FTitleColor,
        True
      );

      // Retain an approximate lower text position. Subsequent lines and the sparkline
      // use this value to maintain vertical spacing from the preceding text.
      LastTextY := TextY + FTitleFontSize * 0.25;

      // Draw value only when enabled and not empty.
      if FShowValue and (FValue <> '') then
      begin
        TextY := LastTextY + FValueFontSize + 3;

        DrawTextLine(
          ACanvas,
          FValue,
          TitleX,
          TextY,
          FValueFontSize,
          FValueColor,
          True
        );

        LastTextY := TextY + FValueFontSize * 0.25;
      end;

      // Draw subtitle only when it contains text.
      if FSubtitle <> '' then
      begin
        TextY := LastTextY + FSubtitleFontSize + 5;

        DrawTextLine(
          ACanvas,
          FSubtitle,
          TitleX,
          TextY,
          FSubtitleFontSize,
          FSubtitleColor,
          False
        );

        LastTextY := TextY + FSubtitleFontSize * 0.25;
      end;

      // Draw trend only when enabled and not empty.
      if FShowTrend and (FTrendText <> '') then
      begin
        TextY := LastTextY + FSubtitleFontSize + 4;

        DrawTextLine(
          ACanvas,
          FTrendText,
          TitleX,
          TextY,
          FSubtitleFontSize,
          FTrendColor,
          True
        );

        LastTextY := TextY + FSubtitleFontSize * 0.25;
      end;

      // Draw accent and sparkline independently of the icon.
      DrawAccentAndSparkline(ACanvas, R, LastTextY + 6);

      // Draw icon above the card content.
      if HasIcon then
        DrawIcon(ACanvas, IconRect(R));

    finally
      ACanvas.Restore;
    end;

    // Draw border.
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

// The card layout is calculated from its current width and height, so any size change
// invalidates the rendered content. The inherited Resize call preserves base control behavior.
procedure TSkCard.Resize;
begin
  inherited;
  Invalidate;
end;

// Provides one repaint entry point for property changes in both the IDE designer and
// a running application. At design time it calls the inherited Skia redraw mechanism;
// at runtime it invalidates the control so Windows/VCL schedules a fresh paint.
procedure TSkCard.ForceDesignRepaint;
begin
  if csDesigning in ComponentState then
  begin
    // Force a design-time repaint by temporarily changing the control width.
    {W := Width;
    SetBounds(Left, Top, W + 1, Height);
    SetBounds(Left, Top, W, Height);
    }
    redraw;
  end
  else
    Invalidate;
end;

{ Property setters }

// Stores a new title and invalidates the control only when the text actually changes.
procedure TSkCard.SetTitle(const Value: string);
begin
  if FTitle <> Value then begin FTitle := Value; Invalidate; end;
end;

// Stores the primary metric text and requests a repaint so the updated value is displayed.
procedure TSkCard.SetValue(const Value: string);
begin
  if FValue <> Value then
  begin
    FValue := Value;
    ForceDesignRepaint;
  end;
end;

// Updates the optional supporting line and repaints the card when its text changes.
procedure TSkCard.SetSubtitle(const Value: string);
begin
  if FSubtitle <> Value then begin FSubtitle := Value; Invalidate; end;
end;

// Updates the trend annotation; repainting is required because its displayed text changes.
procedure TSkCard.SetTrendText(const Value: string);
begin
  if FTrendText <> Value then
  begin
    FTrendText := Value;
    ForceDesignRepaint;
  end;
end;

// Changes the trend annotation color and refreshes the rendered card.
procedure TSkCard.SetTrendColor(const Value: TAlphaColor);
begin
  if FTrendColor <> Value then
  begin
    FTrendColor := Value;
    ForceDesignRepaint;
  end;
end;

// Changes the accent strip color and refreshes the card drawing.
procedure TSkCard.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    ForceDesignRepaint;
  end;
end;

// Clamps the requested strip width to zero or greater before storing it; negative
// widths have no useful geometric meaning for the accent rectangle.
procedure TSkCard.SetAccentWidth(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if not SameValue(FAccentWidth, V) then
  begin
    FAccentWidth := V;
    ForceDesignRepaint;
  end;
end;

// Changes the card surface color. Automatic icon color is recalculated because
// its contrast decision depends on the background brightness.
procedure TSkCard.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    UpdateAutoIconColor;
    ForceDesignRepaint;
  end;
end;

// Updates the outline color and repaints the card if the color has changed.
procedure TSkCard.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    ForceDesignRepaint;
  end;
end;

// Updates the title text color and invalidates the control for repainting.
procedure TSkCard.SetTitleColor(const Value: TAlphaColor);
begin
  if FTitleColor <> Value then begin FTitleColor := Value; Invalidate; end;
end;

// Updates the primary metric color and refreshes the rendered card.
procedure TSkCard.SetValueColor(const Value: TAlphaColor);
begin
  if FValueColor <> Value then
  begin
    FValueColor := Value;
    ForceDesignRepaint;
  end;
end;

// Updates the subtitle color and invalidates the control for repainting.
procedure TSkCard.SetSubtitleColor(const Value: TAlphaColor);
begin
  if FSubtitleColor <> Value then begin FSubtitleColor := Value; Invalidate; end;
end;

// Updates the rounded-corner radius. The new value changes the card clipping
// geometry and the background/border shape.
procedure TSkCard.SetCornerRadius(const Value: Single);
begin
  if FCornerRadius <> Value then begin FCornerRadius := Value; Invalidate; end;
end;

// Updates the outline thickness. A zero width suppresses the border in DrawTo.
procedure TSkCard.SetBorderWidth(const Value: Single);
begin
  if FBorderWidth <> Value then begin FBorderWidth := Value; Invalidate; end;
end;

// Enables or disables the accent strip without changing its configured color or width.
procedure TSkCard.SetShowAccent(const Value: Boolean);
begin
  if FShowAccent <> Value then
  begin
    FShowAccent := Value;
    ForceDesignRepaint;
  end;
end;

// Enables or disables the outline while retaining its color and width settings.
procedure TSkCard.SetShowBorder(const Value: Boolean);
begin
  if FShowBorder <> Value then begin FShowBorder := Value; Invalidate; end;
end;

// Changes the title font size; a repaint recalculates its baseline and surrounding layout.
procedure TSkCard.SetTitleFontSize(const Value: Single);
begin
  if FTitleFontSize <> Value then begin FTitleFontSize := Value; Invalidate; end;
end;

// Changes the primary metric font size and refreshes the text layout.
procedure TSkCard.SetValueFontSize(const Value: Single);
begin
  if FValueFontSize <> Value then begin FValueFontSize := Value; Invalidate; end;
end;

// Changes the font size used for the subtitle and trend annotation.
procedure TSkCard.SetSubtitleFontSize(const Value: Single);
begin
  if FSubtitleFontSize <> Value then begin FSubtitleFontSize := Value; Invalidate; end;
end;

// Selects a different built-in/custom icon. The cached SVG must be cleared because
// the selected icon may refer to a different SVG source.
procedure TSkCard.SetIcon(const Value: TSkCardIcon);
begin
  if FIcon <> Value then
  begin
    FIcon := Value;
    FCachedSvgText := '';
    FCachedSvgDOM := nil;
    ForceDesignRepaint;
  end;
end;

// Copies the supplied SVG text into the internally owned string list (or clears it).
// When custom mode is active, the parsed SVG cache is invalidated and the card is repainted.
procedure TSkCard.SetIconSvg(const Value: TStrings);
begin
  if Assigned(Value) then
    FIconSvg.Assign(Value)
  else
    FIconSvg.Clear;

  if FIcon = sciCustom then
  begin
    FCachedSvgText := '';
    FCachedSvgDOM := nil;
    ForceDesignRepaint;
  end;
end;

// Switches between SVG tinting and original SVG colors, then invalidates the card.
procedure TSkCard.SetIconColorMode(const Value: TSkIconColorMode);
begin
  if FIconColorMode <> Value then begin FIconColorMode := Value; Invalidate; end;
end;

// Sets a manual icon color and disables automatic selection so a later background
// change does not overwrite the user's explicit color choice.
procedure TSkCard.SetIconColor(const Value: TAlphaColor);
begin
  if FIconColor <> Value then
  begin
    FIconColor := Value;
    FAutoIconColor := False;
    Invalidate;
  end;
end;

// Enables or disables automatic icon contrast. When enabled, the current background
// is evaluated immediately so the displayed color is synchronized with the setting.
procedure TSkCard.SetAutoIconColor(const Value: Boolean);
begin
  if FAutoIconColor <> Value then
  begin
    FAutoIconColor := Value;
    UpdateAutoIconColor;
    Invalidate;
  end;
end;

// Changes the rounded chip fill behind the icon and repaints the card.
procedure TSkCard.SetIconBackgroundColor(const Value: TAlphaColor);
begin
  if FIconBackgroundColor <> Value then begin FIconBackgroundColor := Value; Invalidate; end;
end;

// Changes the corner rounding of the icon background chip.
procedure TSkCard.SetIconBackgroundRadius(const Value: Single);
begin
  if FIconBackgroundRadius <> Value then begin FIconBackgroundRadius := Value; Invalidate; end;
end;

// Changes the square layout area used for the icon; the card is repainted to
// recalculate its placement and the available text/sparkline space.
procedure TSkCard.SetIconSize(const Value: Single);
begin
  if FIconSize <> Value then begin FIconSize := Value; Invalidate; end;
end;

// Moves the icon to another supported position. The card layout and graph
// reservation are recalculated during the next paint.
procedure TSkCard.SetIconPosition(const Value: TSkIconPosition);
begin
  if FIconPosition <> Value then begin FIconPosition := Value; Invalidate; end;
end;

// Hides or shows the selected icon without clearing its SVG or other settings.
procedure TSkCard.SetShowIcon(const Value: Boolean);
begin
  if FShowIcon <> Value then
    begin
        FShowIcon := Value;
        ForceDesignRepaint;
    end;
end;

// Hides or shows the graph while retaining all measurement points and styling.
procedure TSkCard.SetShowSparkLine(const Value: Boolean);
begin
  if FShowSparkLine <> Value then
    begin
        FShowSparkLine := Value;
        ForceDesignRepaint;
    end;
end;

// Toggles trend visibility while preserving the configured trend text and color.
procedure TSkCard.SetShowTrend(const Value: Boolean);
begin
  if FShowTrend <> Value then
  begin
    FShowTrend := Value;
    ForceDesignRepaint;
  end;
end;

// Toggles visibility of the primary metric without modifying the stored metric text.
procedure TSkCard.SetShowValue(const Value: Boolean);
begin
  if FShowValue <> Value then
  begin
    FShowValue := Value;
    ForceDesignRepaint;
  end;
end;

// Copies another collection into this card's owned collection rather than
// replacing the collection object. This preserves ownership and its update notification.
procedure TSkCard.SetSparklinePoints(const Value: TSkSparklinePoints);
begin
  if Value = FSparklinePoints then
    Exit;

  if Value <> nil then
    FSparklinePoints.Assign(Value)
  else
    FSparklinePoints.Clear;
end;

// Exposes the collection as a plain array by delegating conversion to ToArray.
function TSkCard.GetSparklineValues: TSkSparklineArray;
begin
  Result := FSparklinePoints.ToArray;
end;

// Replaces the graph measurements through FromArray, which batches collection updates.
procedure TSkCard.SetSparklineValues(const Value: TSkSparklineArray);
begin
  FSparklinePoints.FromArray(Value);
end;

// Changes the graph line color and the RGB basis used by its gradient fill.
procedure TSkCard.SetSparklineColor(const Value: TAlphaColor);
begin
  if FSparklineColor <> Value then
  begin
    FSparklineColor := Value;
    ForceDesignRepaint;
  end;
end;

// Changes the alpha value of the gradient fill beneath the graph line.
procedure TSkCard.SetSparklineFillAlpha(const Value: Byte);
begin
  if FSparklineFillAlpha <> Value then
  begin
    FSparklineFillAlpha := Value;
    ForceDesignRepaint;
  end;
end;

end.

