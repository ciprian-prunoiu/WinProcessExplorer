unit mySkiaControls.Button;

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
  // Identifies a coordinated set of background, border, text, and icon colors.
  // The preset gives the button a consistent visual role without requiring each color to be configured separately.
  TSkButtonStyle = (bsPrimary, bsSecondary, bsDanger, bsGhost);

  // Selects which built-in vector symbol DrawBuiltInIcon constructs with Skia.
  // bikNone suppresses the built-in symbol; custom SVG path data can still provide an icon.
  TSkButtonIconKind = (
    bikNone,
    bikRefresh,
    bikSettings,
    bikDetails,
    bikStop,
    bikPlay,
    bikPlus,
    bikSearch,
    bikCheck,
    bikClose
  );

  // Determines the layout relationship between the icon and the caption when both are present.
  // The value is used by DrawTo to calculate the combined content bounds and placement.
  TSkButtonIconPosition = (bipLeft, bipRight, bipTop);

  // Hardware-accelerated Skia VCL button control supporting style presets,
  // built-in vector glyphs, custom SVG path data, interactive hover/press/focus/
  // disabled states, design-time live updates, and standard VCL Click/ModalResult/Action behavior.
  TSkButton = class(TSkCustomWinControl)
  private
    // Current preset identifier; used when a style is selected and when icon colors are resolved.
    FButtonStyle: TSkButtonStyle;
    // Selects a procedural icon such as refresh, settings, play, or stop.
    FIconKind: TSkButtonIconKind;
    // Stores where the icon is placed relative to Caption when both are displayed.
    FIconPosition: TSkButtonIconPosition;
    // Optional SVG path 'd' data; when non-empty it is drawn instead of the selected built-in icon.
    FIconPathData: string;
    // Requested icon width and height; the icon is laid out as a square of this size.
    FIconSize: Single;
    // Gap between the icon and caption, or the vertical gap when the icon is above the caption.
    FIconSpacing: Single;
    // Explicit icon color used when automatic icon coloring is disabled.
    FIconColor: TAlphaColor;
    // When enabled, derives the icon color from the button style/text color instead of FIconColor.
    FAutoIconColor: Boolean;

    // Normal-state surface color painted inside the rounded button shape.
    FBackgroundColor: TAlphaColor;
    // Surface color used while the pointer is over an enabled button and it is not pressed.
    FHoverColor: TAlphaColor;
    // Surface color used while the button is in its pressed interaction state.
    FPressedColor: TAlphaColor;
    // Surface color used when Enabled is False.
    FDisabledColor: TAlphaColor;
    // Border color used in the normal state and as the disabled-state border color.
    FBorderColor: TAlphaColor;
    // Border color used for hover and pressed states to make interaction visible.
    FHoverBorderColor: TAlphaColor;
    // Caption color used while the button is enabled.
    FTextColor: TAlphaColor;
    // Muted color used for both caption and icon when the button is disabled.
    FDisabledTextColor: TAlphaColor;

    // Corner radius applied to the rounded background, border, and clipping shape.
    FCornerRadius: Single;
    // Thickness of the outline; also determines the inset used to keep the stroke inside the bounds.
    FBorderWidth: Single;
    // Controls the regular outline; focus/hover can still request an outline in DrawTo.
    FShowBorder: Boolean;
    // Caption font size passed to the Skia font created by MakeFont.
    FFontSize: Single;
    // Selects the semibold or regular Segoe UI typeface in MakeFont.
    FFontBold: Boolean;
    // Modal result assigned to the containing form when this button is clicked.
    FModalResult: TModalResult;
    // Marks this button as the form's default action for the Enter key.
    FDefault: Boolean;
    // Marks this button as the form's cancel action for the Escape key.
    FCancel: Boolean;

    // Runtime pointer state used to select hover colors and the hover border.
    FHovered: Boolean;
    // Runtime pressed state used for pressed colors and the small visual content offset.
    FPressed: Boolean;
    // Tracks keyboard focus so DrawTo can provide a visible focus outline.
    FFocused: Boolean;

    procedure SetButtonStyle(const Value: TSkButtonStyle);
    procedure SetIconKind(const Value: TSkButtonIconKind);
    procedure SetIconPosition(const Value: TSkButtonIconPosition);
    procedure SetIconPathData(const Value: string);
    procedure SetIconSize(const Value: Single);
    procedure SetIconSpacing(const Value: Single);
    procedure SetIconColor(const Value: TAlphaColor);
    procedure SetAutoIconColor(const Value: Boolean);

    procedure SetBackgroundColor(const Value: TAlphaColor);
    procedure SetHoverColor(const Value: TAlphaColor);
    procedure SetPressedColor(const Value: TAlphaColor);
    procedure SetDisabledColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetHoverBorderColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    procedure SetDisabledTextColor(const Value: TAlphaColor);

    procedure SetCornerRadius(const Value: Single);
    procedure SetBorderWidth(const Value: Single);
    procedure SetShowBorder(const Value: Boolean);
    procedure SetFontSize(const Value: Single);
    procedure SetFontBold(const Value: Boolean);
    procedure SetDefault(const Value: Boolean);

    // Populates color and border defaults for the chosen TSkButtonStyle preset.
    procedure ApplyStylePreset(AStyle: TSkButtonStyle);
    // Builds a Skia ISkFont configured with the current FontSize and FontBold flags.
    function MakeFont: ISkFont;
    // Returns True when either a built-in icon kind or custom SVG path data is set.
    function HasIcon: Boolean;
    // Adjusts RGB channels of an ARGB TAlphaColor by a signed delta while clamping to [0..255].
    function AdjustLuminance(AColor: TAlphaColor; Delta: Integer): TAlphaColor;
    // Renders either a custom SVG path or a procedural built-in vector icon inside AIconRect.
    procedure DrawBuiltInIcon(const ACanvas: ISkCanvas; const AIconRect: TRectF;
      AColor: TAlphaColor);
    // Core Skia rendering pipeline for background, border, icon, caption, and state transitions.
    procedure DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
      const AOpacity: Single = 1.0);
    // Triggers an immediate Skia redraw and VCL paint invalidation when a window handle exists.
    procedure RefreshControl;
  protected
    // Overrides TSkCustomWinControl.Draw to render the control onto the target Skia canvas.
    procedure Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
      const AOpacity: Single); override;
    // Refreshes the Skia surface whenever the control bounds change.
    procedure Resize; override;
    // Forces a visual repaint in the RAD Studio Form Designer without breaking design-time selection.
    procedure ForceDesignRepaint;
    // Handles click dispatch and propagates ModalResult to the owning form if configured.
    procedure Click; override;
    // Handles keyboard press feedback for Space and Enter keys.
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    // Completes Space activation; Enter is handled by CMDialogKey.
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    // Resets hover/press flags and repaints when Enabled changes.
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    // Repaints design-time and runtime views when Caption text changes.
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    // Clears hover and pressed states when the pointer leaves the control bounds.
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    // Supports form-level Default (Enter) and Cancel (Escape) dialog key handling.
    procedure CMDialogKey(var Message: TCMDialogKey); message CM_DIALOGKEY;
    // Processes focus/hover/pressed visuals; inherited VCL code dispatches mouse Click.
    procedure WndProc(var Message: TMessage); override;
  public
    // Initializes default dark-theme properties, style preset, and VCL control styles.
    constructor Create(AOwner: TComponent); override;
  published
    // Standard VCL caption text rendered by Skia as the button's visible label.
    property Caption;
    // Enables or disables user interaction and selects the disabled visual palette.
    property Enabled;
    // Determines this control's position in the parent's keyboard tab sequence.
    property TabOrder;
    // Allows the button to receive focus when the user navigates with the Tab key.
    property TabStop default True;
    // Connects the button to a VCL action that can synchronize its command and state.
    property Action;
    // Assigns the context menu displayed when the user invokes the control's popup menu.
    property PopupMenu;
    // Controls whether the associated Hint is eligible to be displayed for this control.
    property ShowHint;
    // Determines whether the control is displayed by its parent.
    property Visible;
    // Uses a hand pointer to communicate that the control is clickable.
    property Cursor default crHandPoint;

    // Selects a coordinated color preset; changing it applies the preset colors to the internal fields.
    property ButtonStyle: TSkButtonStyle read FButtonStyle write SetButtonStyle default bsPrimary;
    // Chooses the built-in vector icon drawn when IconPathData is empty.
    property IconKind: TSkButtonIconKind read FIconKind write SetIconKind default bikRefresh;
    // Places the icon to the left, right, or above the caption.
    property IconPosition: TSkButtonIconPosition read FIconPosition write SetIconPosition default bipLeft;
    // Optional SVG path geometry; when supplied, it takes precedence over IconKind.
    property IconPathData: string read FIconPathData write SetIconPathData;
    // Sets the square layout size used for the icon.
    property IconSize: Single read FIconSize write SetIconSize;
    // Sets the gap separating the icon and caption.
    property IconSpacing: Single read FIconSpacing write SetIconSpacing;
    // Sets the explicit icon color; assigning it also turns off automatic icon coloring.
    property IconColor: TAlphaColor read FIconColor write SetIconColor default $FFFFFFFF;
    // Uses a color derived from the active style/text palette when True.
    property AutoIconColor: Boolean read FAutoIconColor write SetAutoIconColor default True;

    // Default background is #273042 ($FF273042) matching the dark slate telemetry palette.
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default $FF273042;
    // Surface color shown while the pointer hovers over the enabled button.
    property HoverColor: TAlphaColor read FHoverColor write SetHoverColor default $FF323D54;
    // Surface color shown while the button is pressed.
    property PressedColor: TAlphaColor read FPressedColor write SetPressedColor default $FF1E2533;
    // Surface color shown while Enabled is False.
    property DisabledColor: TAlphaColor read FDisabledColor write SetDisabledColor default $FF1B2230;
    // Outline color in the normal state.
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default $FF374359;
    // Outline color used for hover, pressed, and emphasized focus states.
    property HoverBorderColor: TAlphaColor read FHoverBorderColor write SetHoverBorderColor default $FF4B5B78;
    // Caption color while the button is enabled.
    property TextColor: TAlphaColor read FTextColor write SetTextColor default $FFFFFFFF;
    // Caption and automatic icon color while the button is disabled.
    property DisabledTextColor: TAlphaColor read FDisabledTextColor write SetDisabledTextColor default $FF64748B;

    // Controls how rounded the button's corners appear.
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    // Sets the outline thickness in canvas units.
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;
    // Enables the normal outline; hover/focus can still draw an outline for feedback.
    property ShowBorder: Boolean read FShowBorder write SetShowBorder default True;
    // Sets the caption font size used by the Skia text renderer.
    property FontSize: Single read FFontSize write SetFontSize;
    // Selects semibold or regular Segoe UI for the caption.
    property FontBold: Boolean read FFontBold write SetFontBold default True;
    // Value assigned to the parent form's ModalResult when Click is dispatched.
    property ModalResult: TModalResult read FModalResult write FModalResult default mrNone;
    // Makes Enter activate this button when the containing form processes dialog keys.
    property Default: Boolean read FDefault write SetDefault default False;
    // Makes Escape activate this button when the containing form processes dialog keys.
    property Cancel: Boolean read FCancel write FCancel default False;

    // Standard VCL events are published so forms can respond to mouse and keyboard interaction.
    property OnClick;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
  end;

implementation

{ TSkButton }

constructor TSkButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // Initialize icon and layout metrics.
  FButtonStyle       := bsPrimary;
  FIconKind          := bikRefresh;
  FIconPosition      := bipLeft;
  FIconPathData      := '';
  FIconSize          := 17;
  FIconSpacing       := 10;
  FIconColor         := $FFFFFFFF;
  FAutoIconColor     := True;

  // Initialize geometry, typography, and dialog/focus defaults.
  FCornerRadius      := 10;
  FBorderWidth       := 1.2;
  FShowBorder        := True;
  FFontSize          := 13.5;
  FFontBold          := True;
  FModalResult       := mrNone;
  FDefault           := False;
  FCancel            := False;

  // Initialize transient interaction state flags.
  FHovered           := False;
  FPressed           := False;
  FFocused           := False;

  // Apply the default style preset (bsPrimary with #273042 background).
  ApplyStylePreset(bsPrimary);

  Caption            := 'Refresh';
  Cursor             := crHandPoint;
  TabStop            := True;
  Width              := 210;
  Height             := 42;
  DoubleBuffered     := True;
  // csOpaque avoids background flicker; csClickEvents and csCaptureMouse enable standard pointer clicks.
  ControlStyle       := ControlStyle + [csOpaque, csClickEvents, csCaptureMouse];
end;

procedure TSkButton.ApplyStylePreset(AStyle: TSkButtonStyle);
begin
  case AStyle of
    bsPrimary:
      begin
        // Default primary dark slate surface (#273042) with subtle highlight/press/border shades.
        FBackgroundColor   := $FF273042;
        FHoverColor        := $FF323D54;
        FPressedColor      := $FF1E2533;
        FDisabledColor     := $FF1B2230;
        FBorderColor       := $FF374359;
        FHoverBorderColor  := $FF4B5B78;
        FTextColor         := $FFFFFFFF;
        FIconColor         := $FFFFFFFF;
        FDisabledTextColor := $FF64748B;
        FShowBorder        := True;
      end;

    bsSecondary:
      begin
        // Secondary dark slate preset for auxiliary actions such as Settings or Details.
        FBackgroundColor   := $FF232936;
        FHoverColor        := $FF2C3444;
        FPressedColor      := $FF1B202B;
        FDisabledColor     := $FF171C26;
        FBorderColor       := $FF343D50;
        FHoverBorderColor  := $FF475569;
        FTextColor         := $FFE2E8F0;
        FIconColor         := $FF94A3B8;
        FDisabledTextColor := $FF64748B;
        FShowBorder        := True;
      end;

    bsDanger:
      begin
        // Danger preset with dark crimson surface and red accent border/text for destructive actions.
        FBackgroundColor   := $FF2E1A21;
        FHoverColor        := $FF3D212B;
        FPressedColor      := $FF241319;
        FDisabledColor     := $FF1B2230;
        FBorderColor       := $FF99333D;
        FHoverBorderColor  := $FFEF4444;
        FTextColor         := $FFF85149;
        FIconColor         := $FFF85149;
        FDisabledTextColor := $FF64748B;
        FShowBorder        := True;
      end;

    bsGhost:
      begin
        // Transparent ghost preset with subtle hover fill and no border by default.
        FBackgroundColor   := $00000000;
        FHoverColor        := $FF1E2636;
        FPressedColor      := $FF161C29;
        FDisabledColor     := $00000000;
        FBorderColor       := $FF334155;
        FHoverBorderColor  := $FF475569;
        FTextColor         := $FFCBD5E1;
        FIconColor         := $FF94A3B8;
        FDisabledTextColor := $FF64748B;
        FShowBorder        := False;
      end;
  end;
end;

function TSkButton.AdjustLuminance(AColor: TAlphaColor; Delta: Integer): TAlphaColor;
var
  A, R, G, B: Integer;
begin
  // Extract ARGB channels; cast extracted bytes to Integer before adding signed Delta to avoid W1024.
  A := Integer((AColor shr 24) and $FF);
  R := EnsureRange(Integer((AColor shr 16) and $FF) + Delta, 0, 255);
  G := EnsureRange(Integer((AColor shr 8) and $FF) + Delta, 0, 255);
  B := EnsureRange(Integer(AColor and $FF) + Delta, 0, 255);
  Result := (Cardinal(A) shl 24) or (Cardinal(R) shl 16) or
            (Cardinal(G) shl 8) or Cardinal(B);
end;

function TSkButton.MakeFont: ISkFont;
var
  Typeface: ISkTypeface;
  FontName: string;
begin
  // Prefer Segoe UI Semibold when bold styling is enabled for crisp rendering at small UI sizes.
  if FFontBold then
    FontName := 'Segoe UI Semibold'
  else
    FontName := 'Segoe UI';

  Typeface := TSkTypeface.MakeFromName(FontName, TSkFontStyle.Normal);
  Result := TSkFont.Create(Typeface, FFontSize);
end;

function TSkButton.HasIcon: Boolean;
begin
  Result := (FIconKind <> bikNone) or (Trim(FIconPathData) <> '');
end;

procedure TSkButton.DrawBuiltInIcon(const ACanvas: ISkCanvas; const AIconRect: TRectF;
  AColor: TAlphaColor);
var
  Paint: ISkPaint;
  PathBuilder: ISkPathBuilder;
  Path: ISkPath;
  PathBounds: TRectF;
  RRect: ISkRoundRect;
  CX, CY, Radius, W, H, ScaleVal: Single;
  I: Integer;
  Angle, Rad: Single;
  X1, Y1, X2, Y2: Single;
begin
  // Read the available icon rectangle; all following geometry is calculated relative to it.
  W := AIconRect.Width;
  H := AIconRect.Height;
  // Avoid constructing paths for rectangles too small to render a meaningful symbol.
  if (W <= 2) or (H <= 2) then
    Exit;

  // Use the rectangle center as the common origin for every built-in icon.
  // Radius is based on the shorter dimension so the symbol remains inside non-square bounds.
  CX := AIconRect.Left + W * 0.5;
  CY := AIconRect.Top + H * 0.5;
  Radius := Min(W, H) * 0.42;

  // Custom SVG path data takes precedence over built-in vector glyphs when provided.
  if Trim(FIconPathData) <> '' then
  begin
    Path := TSkPath.Create(FIconPathData);
    PathBounds := Path.Bounds;
    if (PathBounds.Width > 0) and (PathBounds.Height > 0) then
    begin
      // Fit and center the SVG path proportionally inside AIconRect via canvas transforms.
      ScaleVal := Min(W / PathBounds.Width, H / PathBounds.Height);
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := AColor;

      ACanvas.Save;
      try
        ACanvas.Translate(
          AIconRect.Left + (W - PathBounds.Width * ScaleVal) * 0.5,
          AIconRect.Top + (H - PathBounds.Height * ScaleVal) * 0.5
        );
        ACanvas.Scale(ScaleVal, ScaleVal);
        ACanvas.Translate(-PathBounds.Left, -PathBounds.Top);
        ACanvas.DrawPath(Path, Paint);
      finally
        ACanvas.Restore;
      end;
    end;
    Exit;
  end;

  case FIconKind of
    bikRefresh:
      begin
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.Style := TSkPaintStyle.Stroke;
        Paint.StrokeWidth := 2.0;
        Paint.StrokeCap := TSkStrokeCap.Round;

        // Draw upper refresh arc and its clockwise arrowhead.
        ACanvas.DrawArc(
          RectF(CX - Radius, CY - Radius, CX + Radius, CY + Radius),
          200, 145, False, Paint
        );
        X1 := CX + Radius * Cos(DegToRad(-15));
        Y1 := CY + Radius * Sin(DegToRad(-15));
        ACanvas.DrawLine(X1, Y1, X1 - 4.2, Y1 - 0.6, Paint);
        ACanvas.DrawLine(X1, Y1, X1 + 0.3, Y1 - 4.2, Paint);

        // Draw lower refresh arc and its counter-aligned arrowhead.
        ACanvas.DrawArc(
          RectF(CX - Radius, CY - Radius, CX + Radius, CY + Radius),
          20, 145, False, Paint
        );
        X2 := CX + Radius * Cos(DegToRad(165));
        Y2 := CY + Radius * Sin(DegToRad(165));
        ACanvas.DrawLine(X2, Y2, X2 + 4.2, Y2 + 0.6, Paint);
        ACanvas.DrawLine(X2, Y2, X2 - 0.3, Y2 + 4.2, Paint);
      end;

    bikSettings:
      begin
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.Style := TSkPaintStyle.Stroke;
        Paint.StrokeWidth := 2.2;
        Paint.StrokeCap := TSkStrokeCap.Round;

        // Draw center gear ring followed by 8 radially spaced teeth.
        ACanvas.DrawCircle(CX, CY, Radius * 0.62, Paint);
        for I := 0 to 7 do
        begin
          Angle := I * 45.0;
          Rad := DegToRad(Angle);
          X1 := CX + (Radius * 0.72) * Cos(Rad);
          Y1 := CY + (Radius * 0.72) * Sin(Rad);
          X2 := CX + (Radius * 1.02) * Cos(Rad);
          Y2 := CY + (Radius * 1.02) * Sin(Rad);
          ACanvas.DrawLine(X1, Y1, X2, Y2, Paint);
        end;
      end;

bikDetails:
      begin
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.Style := TSkPaintStyle.Stroke;
        Paint.StrokeWidth := 1.8;
        Paint.StrokeCap := TSkStrokeCap.Round;

        // Outer rounded document/details card frame.
        RRect := TSkRoundRect.Create(
          RectF(CX - Radius * 0.88, CY - Radius * 0.92,
                CX + Radius * 0.88, CY + Radius * 0.92),
          2.2, 2.2);
        ACanvas.DrawRoundRect(RRect, Paint);

        // Header line and two detail rows inside the card.
        Paint.Style := TSkPaintStyle.Fill;
        RRect := TSkRoundRect.Create(
          RectF(CX - Radius * 0.52, CY - Radius * 0.48,
                CX + Radius * 0.15, CY - Radius * 0.24),
          1.0, 1.0);
        ACanvas.DrawRoundRect(RRect, Paint);

        RRect := TSkRoundRect.Create(
          RectF(CX - Radius * 0.52, CY - Radius * 0.04,
                CX + Radius * 0.52, CY + Radius * 0.18),
          1.0, 1.0);
        ACanvas.DrawRoundRect(RRect, Paint);

        RRect := TSkRoundRect.Create(
          RectF(CX - Radius * 0.52, CY + Radius * 0.36,
                CX + Radius * 0.32, CY + Radius * 0.58),
          1.0, 1.0);
        ACanvas.DrawRoundRect(RRect, Paint);
      end;

    bikStop:
      begin
        // Use a filled paint for the solid stop-square symbol.
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        RRect := TSkRoundRect.Create(
          RectF(CX - Radius * 0.82, CY - Radius * 0.82,
                CX + Radius * 0.82, CY + Radius * 0.82),
          3.0, 3.0);
        ACanvas.DrawRoundRect(RRect, Paint);
      end;

    bikPlay:
      begin
        // Create an anti-aliased fill paint so the triangular play symbol has smooth edges.
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;

        // Define three vertices: upper-left, right-facing tip, and lower-left.
        // Closing the path joins the last vertex to the first, creating a filled triangle.
        PathBuilder := TSkPathBuilder.Create;
        PathBuilder.MoveTo(CX - Radius * 0.55, CY - Radius * 0.82);
        PathBuilder.LineTo(CX + Radius * 0.85, CY);
        PathBuilder.LineTo(CX - Radius * 0.55, CY + Radius * 0.82);
        PathBuilder.Close;

        // Detach the completed geometry from the builder and fill it with the selected icon color.
        ACanvas.DrawPath(PathBuilder.Detach, Paint);
      end;

    bikPlus:
      begin
        // Draw the plus sign as two perpendicular strokes with rounded endpoints.
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.StrokeWidth := 2.2;
        Paint.StrokeCap := TSkStrokeCap.Round;
        ACanvas.DrawLine(CX - Radius * 0.8, CY, CX + Radius * 0.8, CY, Paint);
        ACanvas.DrawLine(CX, CY - Radius * 0.8, CX, CY + Radius * 0.8, Paint);
      end;

    bikSearch:
      begin
        // The magnifying glass consists of a stroked circular lens and a diagonal handle.
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.Style := TSkPaintStyle.Stroke;
        Paint.StrokeWidth := 2.0;
        Paint.StrokeCap := TSkStrokeCap.Round;
        ACanvas.DrawCircle(CX - Radius * 0.18, CY - Radius * 0.18, Radius * 0.62, Paint);
        ACanvas.DrawLine(CX + Radius * 0.28, CY + Radius * 0.28,
          CX + Radius * 0.88, CY + Radius * 0.88, Paint);
      end;

    bikCheck:
      begin
        // Draw the check mark as two connected diagonal strokes.
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.Style := TSkPaintStyle.Stroke;
        Paint.StrokeWidth := 2.2;
        Paint.StrokeCap := TSkStrokeCap.Round;
        ACanvas.DrawLine(CX - Radius * 0.8, CY + Radius * 0.05,
          CX - Radius * 0.2, CY + Radius * 0.65, Paint);
        ACanvas.DrawLine(CX - Radius * 0.2, CY + Radius * 0.65,
          CX + Radius * 0.85, CY - Radius * 0.55, Paint);
      end;

    bikClose:
      begin
        // Draw an X using two diagonal strokes; rounded caps soften the line endpoints.
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := AColor;
        Paint.StrokeWidth := 2.1;
        Paint.StrokeCap := TSkStrokeCap.Round;
        ACanvas.DrawLine(CX - Radius * 0.72, CY - Radius * 0.72,
          CX + Radius * 0.72, CY + Radius * 0.72, Paint);
        ACanvas.DrawLine(CX + Radius * 0.72, CY - Radius * 0.72,
          CX - Radius * 0.72, CY + Radius * 0.72, Paint);
      end;
  end;
end;

procedure TSkButton.DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
  const AOpacity: Single);
var
  R, IconRect: TRectF;
  CardRRect: ISkRoundRect;
  Paint, LayerPaint: ISkPaint;
  Font: ISkFont;
  TextBounds: TRectF;
  UsedLayer, ShowIcon, ShowText: Boolean;
  BgCol, BrdCol, TxtCol, IcoCol: TAlphaColor;
  TextW, ContentW, ContentH, StartX, StartY, TextX, TextY, PressOffset: Single;
  CapStr: string;
begin
  // Nothing is visible at zero or negative opacity, so no canvas operations are needed.
  if AOpacity <= 0 then
    Exit;

  // Apply component-level opacity via a temporary offscreen layer only when AOpacity < 1.
  UsedLayer := False;
  if AOpacity < 1 then
  begin
    LayerPaint := TSkPaint.Create;
    LayerPaint.Alpha := Round(AOpacity * 255);
    ACanvas.SaveLayer(LayerPaint);
    UsedLayer := True;
  end;

  try
    // Work with a local copy so the caller's destination rectangle is not modified.
    R := ARect;
    // Inset stroke bounds by half BorderWidth so strokes do not clip at the outer edge.
    if FShowBorder and (FBorderWidth > 0) then
      R.Inflate(-FBorderWidth * 0.5, -FBorderWidth * 0.5);

    CardRRect := TSkRoundRect.Create(R, FCornerRadius, FCornerRadius);

    // Resolve active colors and vertical press offset based on Enabled, Pressed, and Hovered states.
    if not Enabled then
    begin
      BgCol := FDisabledColor;
      BrdCol := FBorderColor;
      TxtCol := FDisabledTextColor;
      IcoCol := FDisabledTextColor;
      PressOffset := 0;
    end
    else
    begin
      if FPressed then
      begin
        BgCol := FPressedColor;
        BrdCol := FHoverBorderColor;
        PressOffset := 1.0;
      end
      else if FHovered then
      begin
        BgCol := FHoverColor;
        BrdCol := FHoverBorderColor;
        PressOffset := 0;
      end
      else
      begin
        BgCol := FBackgroundColor;
        BrdCol := FBorderColor;
        PressOffset := 0;
      end;

      TxtCol := FTextColor;
      if FAutoIconColor then
      begin
        if FButtonStyle = bsSecondary then
          IcoCol := $FF94A3B8
        else
          IcoCol := FTextColor;
      end
      else
        IcoCol := FIconColor;
    end;

    // Fill background if alpha channel is non-zero.
    if ((BgCol shr 24) and $FF) > 0 then
    begin
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := BgCol;
      ACanvas.DrawRoundRect(CardRRect, Paint);
    end;

    // Stroke outer border when enabled or when hovered/focused with a positive BorderWidth.
    if (FShowBorder or FHovered or FFocused) and (FBorderWidth > 0) then
    begin
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      if FFocused and Enabled then
        Paint.Color := AdjustLuminance(BrdCol, 35)
      else
        Paint.Color := BrdCol;
      Paint.StrokeWidth := FBorderWidth;
      Paint.Style := TSkPaintStyle.Stroke;
      ACanvas.DrawRoundRect(CardRRect, Paint);
    end;

    // Measure text width so icon + caption pairs can be centered as a single group.
    // Determine which content elements exist before calculating their combined layout.
    CapStr := Caption;
    ShowIcon := HasIcon;
    ShowText := CapStr <> '';
    Font := MakeFont;

    if ShowText then
    begin
      Font.MeasureText(CapStr, TextBounds);
      TextW := TextBounds.Width;
    end
    else
      TextW := 0;

    ACanvas.Save;
    try
      // Restrict icon and caption drawing to the rounded button interior, preventing overflow at the corners.
      ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);

      if ShowIcon and ShowText then
      begin
        case FIconPosition of
          bipTop:
            begin
              // Calculate the total vertical content height so icon and caption can be centered together.
              ContentH := FIconSize + FIconSpacing * 0.6 + FFontSize;
              StartY := R.Top + (R.Height - ContentH) * 0.5 + PressOffset;
              IconRect := RectF(
                R.Left + (R.Width - FIconSize) * 0.5,
                StartY,
                R.Left + (R.Width + FIconSize) * 0.5,
                StartY + FIconSize
              );
              DrawBuiltInIcon(ACanvas, IconRect, IcoCol);

              TextX := R.Left + (R.Width - TextW) * 0.5;
              TextY := IconRect.Bottom + FIconSpacing * 0.6 + FFontSize * 0.85;
              Paint := TSkPaint.Create;
              Paint.AntiAlias := True;
              Paint.Color := TxtCol;
              ACanvas.DrawSimpleText(CapStr, TextX, TextY, Font, Paint);
            end;

          bipRight:
            begin
              // Center the combined caption-plus-icon width rather than centering each element independently.
              ContentW := TextW + FIconSpacing + FIconSize;
              StartX := R.Left + (R.Width - ContentW) * 0.5;
              TextX := StartX;
              TextY := R.Top + R.Height * 0.5 + FFontSize * 0.35 + PressOffset;

              Paint := TSkPaint.Create;
              Paint.AntiAlias := True;
              Paint.Color := TxtCol;
              ACanvas.DrawSimpleText(CapStr, TextX, TextY, Font, Paint);

              IconRect := RectF(
                StartX + TextW + FIconSpacing,
                R.Top + (R.Height - FIconSize) * 0.5 + PressOffset,
                StartX + TextW + FIconSpacing + FIconSize,
                R.Top + (R.Height + FIconSize) * 0.5 + PressOffset
              );
              DrawBuiltInIcon(ACanvas, IconRect, IcoCol);
            end;
        else
          // bipLeft: place icon on the left followed by spacing and centered text baseline.
          // For the default left-icon layout, center the complete icon, gap, and caption group.
          ContentW := FIconSize + FIconSpacing + TextW;
          StartX := R.Left + (R.Width - ContentW) * 0.5;
          IconRect := RectF(
            StartX,
            R.Top + (R.Height - FIconSize) * 0.5 + PressOffset,
            StartX + FIconSize,
            R.Top + (R.Height + FIconSize) * 0.5 + PressOffset
          );
          DrawBuiltInIcon(ACanvas, IconRect, IcoCol);

          TextX := IconRect.Right + FIconSpacing;
          TextY := R.Top + R.Height * 0.5 + FFontSize * 0.35 + PressOffset;
          Paint := TSkPaint.Create;
          Paint.AntiAlias := True;
          Paint.Color := TxtCol;
          ACanvas.DrawSimpleText(CapStr, TextX, TextY, Font, Paint);
        end;
      end
      else if ShowIcon then
      begin
        IconRect := RectF(
          R.Left + (R.Width - FIconSize) * 0.5,
          R.Top + (R.Height - FIconSize) * 0.5 + PressOffset,
          R.Left + (R.Width + FIconSize) * 0.5,
          R.Top + (R.Height + FIconSize) * 0.5 + PressOffset
        );
        DrawBuiltInIcon(ACanvas, IconRect, IcoCol);
      end
      else if ShowText then
      begin
        TextX := R.Left + (R.Width - TextW) * 0.5;
        TextY := R.Top + R.Height * 0.5 + FFontSize * 0.35 + PressOffset;
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := TxtCol;
        ACanvas.DrawSimpleText(CapStr, TextX, TextY, Font, Paint);
      end;
    finally
      ACanvas.Restore;
    end;
  finally
    if UsedLayer then
      ACanvas.Restore;
  end;
end;

procedure TSkButton.Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
  const AOpacity: Single);
begin
  // Bridge the base control's drawing callback to this button's complete rendering routine.
  DrawTo(ACanvas, ADest, AOpacity);
end;

procedure TSkButton.Resize;
begin
  inherited;
  // Repaint because the icon/text layout and rounded background depend on the new dimensions.
  RefreshControl;
end;

procedure TSkButton.RefreshControl;
begin
  // Redraw only after VCL has created the native window handle required by the Skia control.
  if HandleAllocated then
  begin
    Redraw;
    //Invalidate;
  end;
end;

procedure TSkButton.ForceDesignRepaint;
var
  W: Integer;
begin
  // In RAD Studio design mode, nudging bounds triggers an immediate Skia surface refresh.
  if csDesigning in ComponentState then
  begin
    W := Width;
    SetBounds(Left, Top, W + 1, Height);
    SetBounds(Left, Top, W, Height);
  end
  else
    RefreshControl;
end;

procedure TSkButton.Click;
var
  ParentForm: TCustomForm;
begin
  // Find the form that owns this control so ModalResult can close or update a modal dialog.
  ParentForm := GetParentForm(Self);
  if ParentForm <> nil then
    ParentForm.ModalResult := FModalResult;
  inherited Click;
end;

procedure TSkButton.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  // Show pressed feedback for Space or Enter while avoiding repeated state changes on key autorepeat.
  if Enabled and ((Key = VK_SPACE) or (Key = VK_RETURN)) and (not FPressed) then
  begin
    FPressed := True;
    RefreshControl;
  end;
end;

procedure TSkButton.KeyUp(var Key: Word; Shift: TShiftState);
begin
  inherited;

  // Space activates the focused button on key release.
  // Enter is handled centrally by CMDialogKey for Default buttons.
  // Handling Enter here as well would allow the same key press to
  // activate the button through two independent VCL input paths.
  if (Key = VK_SPACE) and FPressed then
  begin
    FPressed := False;
    RefreshControl;

    if Enabled then
      Click;
  end
  else if Key = VK_RETURN then
  begin
    FPressed := False;
    RefreshControl;
  end;
end;

procedure TSkButton.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  // A disabled control cannot remain visually hovered or pressed.
  if not Enabled then
  begin
    FHovered := False;
    FPressed := False;
  end;
  RefreshControl;
end;

procedure TSkButton.CMTextChanged(var Message: TMessage);
begin
  inherited;
  ForceDesignRepaint;
end;

procedure TSkButton.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  // Clear transient pointer states only when there is something to reset.
  if FHovered or FPressed then
  begin
    FHovered := False;
    FPressed := False;
    RefreshControl;
  end;
end;

procedure TSkButton.CMDialogKey(var Message: TCMDialogKey);
begin
  // Dialog keys are handled only for an enabled, visible button.
  // Default maps Enter to Click; Cancel maps Escape to Click.
  if Enabled and Visible then
  begin
    if ((Message.CharCode = VK_RETURN) and FDefault) or
       ((Message.CharCode = VK_ESCAPE) and FCancel) then
    begin
      Click;
      Message.Result := 1;
      Exit;
    end;
  end;
  inherited;
end;

procedure TSkButton.WndProc(var Message: TMessage);
begin
  case Message.Msg of
    WM_SETFOCUS:
      begin
        // Let VCL process focus first, then update the Skia-specific focus visual.
        inherited WndProc(Message);
        FFocused := True;
        RefreshControl;
        Exit;
      end;

    WM_KILLFOCUS:
      begin
        // Remove focus and any stale pressed appearance when keyboard focus moves elsewhere.
        inherited WndProc(Message);
        FFocused := False;
        FPressed := False;
        RefreshControl;
        Exit;
      end;

    WM_MOUSEMOVE:
      begin
        // Preserve VCL mouse-move notifications, then enable hover feedback on first entry.
        inherited WndProc(Message);
        if Enabled and (not FHovered) then
        begin
          FHovered := True;
          RefreshControl;
        end;
        Exit;
      end;

    WM_LBUTTONDOWN:
      begin
        // Let VCL process the mouse-down event; then focus and visually press the enabled button.
        inherited WndProc(Message);
        if Enabled then
        begin
          if CanFocus and TabStop then
            SetFocus;
          FPressed := True;
          RefreshControl;
        end;
        Exit;
      end;

    WM_LBUTTONUP:
      begin
        // Clear the visual pressed state before VCL completes its mouse-up processing.
        // TControl already implements mouse-up hit testing and Click
        // because csClickEvents and csCaptureMouse are enabled.
        // Do not call Click again here: that would dispatch OnClick twice.
        FPressed := False;
        inherited WndProc(Message);
        RefreshControl;
        Exit;
      end;
  end;

  inherited WndProc(Message);
end;

{ Property setters }

procedure TSkButton.SetButtonStyle(const Value: TSkButtonStyle);
begin
  if FButtonStyle <> Value then
  begin
    FButtonStyle := Value;
    ApplyStylePreset(Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetIconKind(const Value: TSkButtonIconKind);
begin
  if FIconKind <> Value then
  begin
    FIconKind := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetIconPosition(const Value: TSkButtonIconPosition);
begin
  if FIconPosition <> Value then
  begin
    FIconPosition := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetIconPathData(const Value: string);
begin
  if FIconPathData <> Value then
  begin
    FIconPathData := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetIconSize(const Value: Single);
begin
  if not SameValue(FIconSize, Value) then
  begin
    FIconSize := Max(8, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetIconSpacing(const Value: Single);
begin
  if not SameValue(FIconSpacing, Value) then
  begin
    FIconSpacing := Max(0, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetIconColor(const Value: TAlphaColor);
begin
  if FIconColor <> Value then
  begin
    FIconColor := Value;
    FAutoIconColor := False;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetAutoIconColor(const Value: Boolean);
begin
  if FAutoIconColor <> Value then
  begin
    FAutoIconColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetHoverColor(const Value: TAlphaColor);
begin
  if FHoverColor <> Value then
  begin
    FHoverColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetPressedColor(const Value: TAlphaColor);
begin
  if FPressedColor <> Value then
  begin
    FPressedColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetDisabledColor(const Value: TAlphaColor);
begin
  if FDisabledColor <> Value then
  begin
    FDisabledColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetHoverBorderColor(const Value: TAlphaColor);
begin
  if FHoverBorderColor <> Value then
  begin
    FHoverBorderColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetDisabledTextColor(const Value: TAlphaColor);
begin
  if FDisabledTextColor <> Value then
  begin
    FDisabledTextColor := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    FCornerRadius := Max(0, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetBorderWidth(const Value: Single);
begin
  if not SameValue(FBorderWidth, Value) then
  begin
    FBorderWidth := Max(0, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetShowBorder(const Value: Boolean);
begin
  if FShowBorder <> Value then
  begin
    FShowBorder := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetFontSize(const Value: Single);
begin
  if not SameValue(FFontSize, Value) then
  begin
    FFontSize := Max(6, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetFontBold(const Value: Boolean);
begin
  if FFontBold <> Value then
  begin
    FFontBold := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkButton.SetDefault(const Value: Boolean);
begin
  if FDefault <> Value then
  begin
    FDefault := Value;
    ForceDesignRepaint;
  end;
end;

end.

