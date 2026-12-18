unit mySkiaControls.ProgressBarStatus;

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
  // Controls whether the progress bar renders a solid color or a two-stop horizontal gradient.
  TSkProgressFillMode = (pfSolid, pfGradient);

  // Event triggered when Value changes at runtime or design-time.
  TSkProgressChangeEvent = procedure(Sender: TObject; AValue: Single) of object;

  // Hardware-accelerated Skia VCL progress/status card with title, formatted right-side
  // status text (e.g. "65%", "11.2 / 16 GB"), rounded track, and optional subtitle.
  TSkProgressBarStatus = class(TSkCustomWinControl)
  private
        // Main card surface color, used when ShowBackground is enabled.
    FBackgroundColor: TAlphaColor;
        // Outline color drawn around the rounded card when ShowBorder is enabled.
    FBorderColor: TAlphaColor;
        // Background color of the progress track, representing the portion not yet completed.
    FTrackColor: TAlphaColor;
        // Single solid color used for the completed portion when FillMode is pfSolid.
    FFillColor: TAlphaColor;
        // Left-hand color stop of the horizontal progress gradient when FillMode is pfGradient.
    FFillGradientStart: TAlphaColor;
        // Right-hand color stop of the horizontal progress gradient when FillMode is pfGradient.
    FFillGradientEnd: TAlphaColor;
        // Text color for the title displayed at the upper-left of the card.
    FTitleColor: TAlphaColor;
        // Text color for the status value displayed at the upper-right of the card.
    FStatusColor: TAlphaColor;
        // Text color for the optional secondary line displayed below the progress track.
    FSubtitleColor: TAlphaColor;

        // Primary label identifying the metric or operation represented by this progress bar.
    FTitle: string;
        // Optional descriptive text shown below the bar, such as hardware details or a secondary explanation.
    FSubtitle: string;
        // Explicit status string supplied by the caller; when non-empty it takes precedence over automatic formatting.
    FStatusText: string;
        // Format mask passed to Format when automatic status text is generated; expects the value and suffix arguments.
    FStatusFormat: string;
        // Text appended to the numeric value by the default status format, commonly '%' or a unit.
    FValueSuffix: string;
        // Enables generation of the status string from Value, StatusFormat, and ValueSuffix instead of requiring custom text.
    FAutoStatusText: Boolean;

        // Lower bound of the numeric range; normalized progress is zero at this value.
    FMinValue: Single;
        // Upper bound of the numeric range; normalized progress is one at this value.
    FMaxValue: Single;
        // Current measured progress value, constrained to the configured minimum and maximum.
    FValue: Single;
        // Selects whether the completed part of the track is painted with one color or a horizontal gradient.
    FFillMode: TSkProgressFillMode;

        // Corner radius applied to the outer card background and border.
    FCornerRadius: Single;
        // Thickness of the card outline; zero effectively produces no visible border.
    FBorderWidth: Single;
        // Controls whether the card outline is drawn around the outer rounded rectangle.
    FShowBorder: Boolean;
        // Controls whether the card surface is filled and clipped to its rounded outer shape.
    FShowBackground: Boolean;
        // Vertical thickness of the progress track and its filled portion.
    FBarHeight: Single;
        // Requested corner radius for the track and fill; drawing limits it to half the bar height.
    FBarCornerRadius: Single;
        // Font size used for the primary title text.
    FTitleFontSize: Single;
        // Font size used for the numeric or custom status text.
    FStatusFontSize: Single;
        // Font size used for the optional subtitle below the bar.
    FSubtitleFontSize: Single;
        // Inner left and right spacing between the card edges and its content.
    FPaddingHorizontal: Single;
        // Inner top and bottom spacing between the card edges and its content.
    FPaddingVertical: Single;

        // Optional notification invoked after Value actually changes, receiving the new clamped value.
    FOnChange: TSkProgressChangeEvent;

    procedure SetBackgroundColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetTrackColor(const Value: TAlphaColor);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure SetFillGradientStart(const Value: TAlphaColor);
    procedure SetFillGradientEnd(const Value: TAlphaColor);
    procedure SetTitleColor(const Value: TAlphaColor);
    procedure SetStatusColor(const Value: TAlphaColor);
    procedure SetSubtitleColor(const Value: TAlphaColor);

    procedure SetTitle(const Value: string);
    procedure SetSubtitle(const Value: string);
    procedure SetStatusText(const Value: string);
    procedure SetStatusFormat(const Value: string);
    procedure SetValueSuffix(const Value: string);
    procedure SetAutoStatusText(const Value: Boolean);

    procedure SetMinValue(const Value: Single);
    procedure SetMaxValue(const Value: Single);
    procedure SetValue(const Value: Single);
    procedure SetFillMode(const Value: TSkProgressFillMode);

    procedure SetCornerRadius(const Value: Single);
    procedure SetBorderWidth(const Value: Single);
    procedure SetShowBorder(const Value: Boolean);
    procedure SetShowBackground(const Value: Boolean);
    procedure SetBarHeight(const Value: Single);
    procedure SetBarCornerRadius(const Value: Single);
    procedure SetTitleFontSize(const Value: Single);
    procedure SetStatusFontSize(const Value: Single);
    procedure SetSubtitleFontSize(const Value: Single);
    procedure SetPaddingHorizontal(const Value: Single);
    procedure SetPaddingVertical(const Value: Single);

        // Creates a Skia font using the control's chosen Segoe UI face and requested size/weight.
    function MakeFont(const ASize: Single; ABold: Boolean): ISkFont;
        // Returns the measured horizontal extent of text so the status value can be right-aligned accurately.
    function MeasureTextWidth(const AFont: ISkFont; const AText: string): Single;
        // Converts the current value from the configured numeric range into a drawing fraction between zero and one.
    function GetNormalizedProgress: Single;
        // Resolves the text shown beside the title, choosing custom text or formatting the current value automatically.
    function GetEffectiveStatusText: string;
        // Requests a runtime redraw when the native window handle exists.
    procedure RefreshControl;
        // Draws the complete card into the supplied canvas rectangle, applying opacity to the rendered result.
    procedure DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
      const AOpacity: Single = 1.0);
  protected
        // Skia control paint entry point; forwards the destination rectangle and opacity to the shared drawing routine.
    procedure Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
      const AOpacity: Single); override;
        // Repaints after the VCL control dimensions change because all content positions depend on its bounds.
    procedure Resize; override;
        // Refreshes the IDE designer as well as runtime rendering when a visual property changes.
    procedure ForceDesignRepaint;
  public
        // Initializes the default palette, labels, numeric range, typography, spacing, and initial control size.
    constructor Create(AOwner: TComponent); override;
        // Convenience API for updating the maximum and current value together, with an optional custom status string.
    procedure SetProgress(const AValue, AMaxValue: Single;
      const AStatusText: string = '');
        // Read-only progress fraction in the range 0..1, derived from Value, MinValue, and MaxValue.
    property NormalizedProgress: Single read GetNormalizedProgress;
  published
        // Sets the card surface color used when ShowBackground is True.
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default $FF161B26;
        // Sets the outline color used when the card border is visible.
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default $FF232B3B;
        // Sets the unfilled track color, which remains visible behind the completed portion.
    property TrackColor: TAlphaColor read FTrackColor write SetTrackColor default $FF242C3D;
        // Sets the solid fill color used when FillMode is pfSolid.
    property FillColor: TAlphaColor read FFillColor write SetFillColor default $FF2589F5;
        // Sets the gradient color at the left edge of the progress track.
    property FillGradientStart: TAlphaColor read FFillGradientStart write SetFillGradientStart default $FF1D74F5;
        // Sets the gradient color at the right edge of the progress track.
    property FillGradientEnd: TAlphaColor read FFillGradientEnd write SetFillGradientEnd default $FF38BDF8;
        // Sets the color of the title text.
    property TitleColor: TAlphaColor read FTitleColor write SetTitleColor default $FFE2E8F0;
        // Sets the color of the status readout aligned to the right of the title.
    property StatusColor: TAlphaColor read FStatusColor write SetStatusColor default $FFF8FAFC;
        // Sets the color of the optional subtitle.
    property SubtitleColor: TAlphaColor read FSubtitleColor write SetSubtitleColor default $FF94A3B8;

        // Text identifying the metric, displayed on the left side of the top row.
    property Title: string read FTitle write SetTitle;
        // Optional explanatory text displayed beneath the progress bar.
    property Subtitle: string read FSubtitle write SetSubtitle;
        // Custom status text; a non-empty value overrides the automatically formatted numeric readout.
    property StatusText: string read FStatusText write SetStatusText;
        // Format string used by Format for automatic status text; its arguments are the current value and suffix.
    property StatusFormat: string read FStatusFormat write SetStatusFormat;
        // Unit or suffix appended to the current value in automatically generated status text.
    property ValueSuffix: string read FValueSuffix write SetValueSuffix;
        // When enabled, generates the status readout from Value, StatusFormat, and ValueSuffix if no custom text is supplied.
    property AutoStatusText: Boolean read FAutoStatusText write SetAutoStatusText default True;

        // Defines the lower endpoint of the progress range and the value corresponding to an empty bar.
    property MinValue: Single read FMinValue write SetMinValue;
        // Defines the upper endpoint of the progress range and the value corresponding to a full bar.
    property MaxValue: Single read FMaxValue write SetMaxValue;
        // Current progress measurement; values outside the configured range are clamped before storage.
    property Value: Single read FValue write SetValue;
        // Chooses a single-color fill or a left-to-right gradient for the completed part of the bar.
    property FillMode: TSkProgressFillMode read FFillMode write SetFillMode default pfGradient;

        // Controls the rounding of the outer card corners.
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
        // Controls the stroke thickness of the optional outer border.
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;
        // Enables or suppresses drawing of the outer card outline.
    property ShowBorder: Boolean read FShowBorder write SetShowBorder default True;
        // Enables or suppresses the filled card surface and its rounded clipping region.
    property ShowBackground: Boolean read FShowBackground write SetShowBackground default True;
        // Sets the thickness of the horizontal progress track and its fill.
    property BarHeight: Single read FBarHeight write SetBarHeight;
        // Sets the desired rounding of the track ends and filled bar ends.
    property BarCornerRadius: Single read FBarCornerRadius write SetBarCornerRadius;
        // Sets the font size of the title in the top row.
    property TitleFontSize: Single read FTitleFontSize write SetTitleFontSize;
        // Sets the font size of the right-aligned status value.
    property StatusFontSize: Single read FStatusFontSize write SetStatusFontSize;
        // Sets the font size of the subtitle below the bar.
    property SubtitleFontSize: Single read FSubtitleFontSize write SetSubtitleFontSize;
        // Sets the horizontal inset applied between the card boundary and its content.
    property PaddingHorizontal: Single read FPaddingHorizontal write SetPaddingHorizontal;
        // Sets the vertical inset applied between the card boundary and its content.
    property PaddingVertical: Single read FPaddingVertical write SetPaddingVertical;

        // Event fired after the stored progress Value changes; AValue contains the new clamped value.
    property OnChange: TSkProgressChangeEvent read FOnChange write FOnChange;
  end;

implementation

{ TSkProgressBarStatus }

// Initializes default dark telemetry palette, typography metrics, sample values, and dimensions.
constructor TSkProgressBarStatus.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // Establish a coordinated dark palette so the card, track, labels, and progress fill have sufficient contrast.
  FBackgroundColor    := $FF161B26;
  FBorderColor        := $FF232B3B;
  FTrackColor         := $FF242C3D;
  FFillColor          := $FF2589F5;
  FFillGradientStart  := $FF1D74F5;
  FFillGradientEnd    := $FF38BDF8;
  FTitleColor         := $FFE2E8F0;
  FStatusColor        := $FFF8FAFC;
  FSubtitleColor      := $FF94A3B8;

  // Provide useful design-time preview content; applications can replace these labels and values at runtime.
  FTitle              := 'CPU Load';
  FSubtitle           := '8 Cores • 3.80 GHz';
  FStatusText         := '';
  FStatusFormat       := '%.0f%s';
  FValueSuffix        := '%';
  FAutoStatusText     := True;

  // Start with a percentage-style range and a partially filled preview bar.
  FMinValue           := 0;
  FMaxValue           := 100;
  FValue              := 64;
  FFillMode           := pfGradient;

  FCornerRadius       := 12;
  FBorderWidth        := 1;
  FShowBorder         := True;
  FShowBackground     := True;
  FBarHeight          := 8;
  FBarCornerRadius    := 4;
  FTitleFontSize      := 12.5;
  FStatusFontSize     := 12.5;
  FSubtitleFontSize   := 11;
  FPaddingHorizontal  := 16;
  FPaddingVertical    := 12;

  // Choose a compact default footprint that accommodates the title, bar, and subtitle.
  Width := 280;
  Height := 78;
  DoubleBuffered := True;
  ControlStyle := ControlStyle + [csOpaque];
end;

// Creates an ISkFont instance with Segoe UI or Segoe UI Semibold.
function TSkProgressBarStatus.MakeFont(const ASize: Single; ABold: Boolean): ISkFont;
var
  Typeface: ISkTypeface;
  FontName: string;
begin
  // Select a matching typeface family variant before creating the font at the requested size.
  if ABold then
    FontName := 'Segoe UI Semibold'
  else
    FontName := 'Segoe UI';

  // Resolve the requested system typeface and wrap it in a Skia font used by the text drawing calls.
  Typeface := TSkTypeface.MakeFromName(FontName, TSkFontStyle.Normal);
  Result := TSkFont.Create(Typeface, ASize);
end;

// Measures horizontal pixel width of AText using AFont.
function TSkProgressBarStatus.MeasureTextWidth(const AFont: ISkFont;
  const AText: string): Single;
var
  Bounds: TRectF;
begin
  // An empty string has no visible width, so avoid asking Skia to measure it.
  if AText = '' then
    Exit(0);

  // Skia returns text bounds for the selected font; the width is used to align the status at the right edge.
  AFont.MeasureText(AText, Bounds);
  Result := Bounds.Width;
end;

// Computes normalized progress in [0.0..1.0] from FValue, FMinValue, and FMaxValue.
function TSkProgressBarStatus.GetNormalizedProgress: Single;
var
  Span: Single;
begin
  // The range span is the denominator when converting the raw value into a proportional fill amount.
  Span := FMaxValue - FMinValue;
  // A zero or negative range cannot produce a meaningful percentage, so treat it as no progress.
  if Span <= 0 then
    Exit(0.0);

  // Normalize relative to MinValue and clamp the fraction so drawing never extends beyond the track.
  Result := EnsureRange((FValue - FMinValue) / Span, 0.0, 1.0);
end;

// Returns FStatusText when manually overridden, or formats FValue using FStatusFormat and FValueSuffix.
function TSkProgressBarStatus.GetEffectiveStatusText: string;
begin
  // A caller-supplied status string takes precedence; disabling automatic text also returns the stored text as-is.
  if (not FAutoStatusText) or (FStatusText <> '') then
    Exit(FStatusText);

  try
    // Apply the configured format to the current value and suffix, for example '64%'.
    Result := Format(FStatusFormat, [FValue, FValueSuffix]);
  except
    // Fall back to a safe default if the custom format string is invalid or has incompatible placeholders.
    Result := Format('%.0f%s', [FValue, FValueSuffix]);
  end;
end;

// Forces Skia4Delphi's win control surface to redraw immediately at runtime and invalidates the window.
procedure TSkProgressBarStatus.RefreshControl;
begin
  // Avoid invoking window painting before the VCL control has created its native handle.
  if HandleAllocated then
  begin
    Redraw;
    Invalidate;
  end;
end;

// Forces a visual update in the IDE form designer via a 1px width nudge or delegates to RefreshControl at runtime.
procedure TSkProgressBarStatus.ForceDesignRepaint;
var
  W: Integer;
begin
  if csDesigning in ComponentState then
  begin
    // The small temporary size change makes the IDE designer notice visual updates to this custom control.
    W := Width;
    SetBounds(Left, Top, W + 1, Height);
    SetBounds(Left, Top, W, Height);
  end
  else
    RefreshControl;
end;

// Convenience helper to update Value, MaxValue, and optional custom StatusText atomically.
procedure TSkProgressBarStatus.SetProgress(const AValue, AMaxValue: Single;
  const AStatusText: string);
begin
  // Keep the upper bound strictly above the lower bound to prevent a degenerate range.
  FMaxValue := Max(FMinValue + 0.0001, AMaxValue);
  if AStatusText <> '' then
  begin
    // A supplied label becomes an explicit override, so automatic formatting is disabled for this update.
    FStatusText := AStatusText;
    FAutoStatusText := False;
  end;
  // Reuse the normal Value setter so range clamping, repainting, and OnChange notification remain consistent.
  SetValue(AValue);
end;

// Renders the optional card container, top title + right status readout, rounded progress track,
// filled progress bar (solid or linear gradient), and optional bottom subtitle.
procedure TSkProgressBarStatus.DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
  const AOpacity: Single);
var
  R, Inner, TrackRect, FillRect: TRectF;
  CardRRect, TrackRRect, FillRRect: ISkRoundRect;
  Paint, LayerPaint: ISkPaint;
  TitleFont, StatusFont, SubtitleFont: ISkFont;
  UsedLayer: Boolean;
  StatusStr: string;
  StatusW, CurY, Progress, FillW, EffectiveBarRadius: Single;
begin
  // A fully transparent control has nothing visible to contribute to the canvas.
  if AOpacity <= 0 then
    Exit;

  // SaveLayer applies opacity to the finished card as a whole, including text, fill, and border.
  UsedLayer := False;
  if AOpacity < 1 then
  begin
    LayerPaint := TSkPaint.Create;
    // Skia alpha is an 8-bit value, so convert the normalized opacity into the 0..255 range.
    LayerPaint.Alpha := Round(AOpacity * 255);
    ACanvas.SaveLayer(LayerPaint);
    UsedLayer := True;
  end;

  try
    // Preserve the supplied destination bounds and prepare the rounded geometry used by the card background and border.
    R := ARect;
    CardRRect := TSkRoundRect.Create(R, FCornerRadius, FCornerRadius);

    ACanvas.Save;
    try
      if FShowBackground then
      begin
        // Clip subsequent card content to the rounded surface so it cannot paint outside the card corners.
        ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := FBackgroundColor;
        ACanvas.DrawRoundRect(CardRRect, Paint);
      end;

      // Inset the available rectangle by the configured padding to obtain the content layout area.
      Inner := RectF(
        R.Left + FPaddingHorizontal,
        R.Top + FPaddingVertical,
        R.Right - FPaddingHorizontal,
        R.Bottom - FPaddingVertical
      );

      // Skip layout and text/bar drawing when the remaining content area is too small to render reliably.
      if (Inner.Width <= 4) or (Inner.Height <= 4) then
        Exit;

      // Create fonts once per paint pass and reuse them for the corresponding text elements.
      TitleFont := MakeFont(FTitleFontSize, True);
      StatusFont := MakeFont(FStatusFontSize, True);
      SubtitleFont := MakeFont(FSubtitleFontSize, False);

      // Resolve and measure the status string before drawing so its right edge can be aligned with Inner.Right.
      StatusStr := GetEffectiveStatusText;
      StatusW := MeasureTextWidth(StatusFont, StatusStr);

      // Draw top row: Title on the left, Status readout aligned to the right.
      // Use the larger top-row font size to establish a baseline that accommodates both title and status text.
      CurY := Inner.Top + Max(FTitleFontSize, FStatusFontSize);

      // Do not create a paint object or issue a draw call when the title is empty.
      if FTitle <> '' then
      begin
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := FTitleColor;
        ACanvas.DrawSimpleText(FTitle, Inner.Left, CurY, TitleFont, Paint);
      end;

      // Position the status readout by subtracting its measured width from the content area's right edge.
      if StatusStr <> '' then
      begin
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := FStatusColor;
        ACanvas.DrawSimpleText(
          StatusStr,
          Inner.Right - StatusW,
          CurY,
          StatusFont,
          Paint
        );
      end;

      // Position and draw the background progress track.
      CurY := CurY + 9;
      // The track spans the full available content width; only its height is controlled by BarHeight.
      TrackRect := RectF(Inner.Left, CurY, Inner.Right, CurY + FBarHeight);
      // Limit the radius to half the bar height to avoid malformed or excessively rounded geometry.
      EffectiveBarRadius := Min(FBarCornerRadius, FBarHeight * 0.5);
      TrackRRect := TSkRoundRect.Create(TrackRect, EffectiveBarRadius, EffectiveBarRadius);

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FTrackColor;
      ACanvas.DrawRoundRect(TrackRRect, Paint);

      // Draw active progress fill clipped cleanly to the rounded track.
      // Convert the numeric value into a fraction, then multiply by track width to get the filled pixel width.
      Progress := GetNormalizedProgress;
      FillW := TrackRect.Width * Progress;

      // Avoid drawing a sub-pixel sliver when progress is zero or too small to be visibly meaningful.
      if FillW > 0.5 then
      begin
        ACanvas.Save;
        try
          // Intersect the canvas clip with the rounded track so the fill's leading edge follows the track silhouette.
          ACanvas.ClipRoundRect(TrackRRect, TSkClipOp.Intersect, True);

          // Build a rectangle from the track's left edge to the calculated progress endpoint.
          FillRect := RectF(
            TrackRect.Left,
            TrackRect.Top,
            TrackRect.Left + FillW,
            TrackRect.Bottom
          );
          FillRRect := TSkRoundRect.Create(FillRect, EffectiveBarRadius, EffectiveBarRadius);

          Paint := TSkPaint.Create;
          Paint.AntiAlias := True;

          // Use a horizontal shader for gradient mode; otherwise the paint uses the configured solid FillColor.
          if FFillMode = pfGradient then
          begin
            Paint.Shader := TSkShader.MakeGradientLinear(
                            // The two points define a left-to-right gradient across the entire track, not just the filled segment.
              TPointF.Create(TrackRect.Left, TrackRect.Top),
              TPointF.Create(TrackRect.Right, TrackRect.Top),
              [FFillGradientStart, FFillGradientEnd],
              nil,
              TSkTileMode.Clamp
            );
          end
          else
            Paint.Color := FFillColor;

          // Draw the completed portion with rounded ends while the track clip prevents overflow.
          ACanvas.DrawRoundRect(FillRRect, Paint);
        finally
          ACanvas.Restore;
        end;
      end;

      // Draw optional secondary caption below the progress bar.
      // The subtitle is optional and is placed below the track using its own font and color.
      if FSubtitle <> '' then
      begin
        CurY := TrackRect.Bottom + FSubtitleFontSize + 7;
        Paint := TSkPaint.Create;
        Paint.AntiAlias := True;
        Paint.Color := FSubtitleColor;
        ACanvas.DrawSimpleText(FSubtitle, Inner.Left, CurY, SubtitleFont, Paint);
      end;
    finally
      ACanvas.Restore;
    end;

    // Draw outer card border if enabled.
    // Draw the outline last so it remains crisp above the background and all content; it is only meaningful with a background.
    if FShowBackground and FShowBorder and (FBorderWidth > 0) then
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

// Overrides TSkCustomWinControl.Draw to render the control onto ADest.
procedure TSkProgressBarStatus.Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
  const AOpacity: Single);
begin
  // Keep the framework override thin: all layout and painting logic lives in DrawTo.
  DrawTo(ACanvas, ADest, AOpacity);
end;

// Refreshes the control whenever its bounds change.
procedure TSkProgressBarStatus.Resize;
begin
  // Let the base control process its resize behavior before repainting with the new dimensions.
  inherited;
  RefreshControl;
end;

{ Property setters }

procedure TSkProgressBarStatus.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetTrackColor(const Value: TAlphaColor);
begin
  if FTrackColor <> Value then
  begin
    FTrackColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetFillColor(const Value: TAlphaColor);
begin
  if FFillColor <> Value then
  begin
    FFillColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetFillGradientStart(const Value: TAlphaColor);
begin
  if FFillGradientStart <> Value then
  begin
    FFillGradientStart := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetFillGradientEnd(const Value: TAlphaColor);
begin
  if FFillGradientEnd <> Value then
  begin
    FFillGradientEnd := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetTitleColor(const Value: TAlphaColor);
begin
  if FTitleColor <> Value then
  begin
    FTitleColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetStatusColor(const Value: TAlphaColor);
begin
  if FStatusColor <> Value then
  begin
    FStatusColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetSubtitleColor(const Value: TAlphaColor);
begin
  if FSubtitleColor <> Value then
  begin
    FSubtitleColor := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetTitle(const Value: string);
begin
  if FTitle <> Value then
  begin
    FTitle := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetSubtitle(const Value: string);
begin
  if FSubtitle <> Value then
  begin
    FSubtitle := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetStatusText(const Value: string);
begin
  if FStatusText <> Value then
  begin
    FStatusText := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetStatusFormat(const Value: string);
begin
  if FStatusFormat <> Value then
  begin
    FStatusFormat := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetValueSuffix(const Value: string);
begin
  if FValueSuffix <> Value then
  begin
    FValueSuffix := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetAutoStatusText(const Value: Boolean);
begin
  if FAutoStatusText <> Value then
  begin
    FAutoStatusText := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetMinValue(const Value: Single);
begin
  if not SameValue(FMinValue, Value) then
  begin
    FMinValue := Value;
    if FMaxValue < FMinValue then
      FMaxValue := FMinValue;
    FValue := EnsureRange(FValue, FMinValue, FMaxValue);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetMaxValue(const Value: Single);
begin
  if not SameValue(FMaxValue, Value) then
  begin
    FMaxValue := Max(FMinValue, Value);
    FValue := EnsureRange(FValue, FMinValue, FMaxValue);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetValue(const Value: Single);
var
  Clamped: Single;
begin
  Clamped := EnsureRange(Value, FMinValue, FMaxValue);
  if not SameValue(FValue, Clamped) then
  begin
    FValue := Clamped;
    ForceDesignRepaint;
    if Assigned(FOnChange) then
      FOnChange(Self, FValue);
  end;
end;

procedure TSkProgressBarStatus.SetFillMode(const Value: TSkProgressFillMode);
begin
  if FFillMode <> Value then
  begin
    FFillMode := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    FCornerRadius := Max(0, Value);
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetBorderWidth(const Value: Single);
begin
  if not SameValue(FBorderWidth, Value) then
  begin
    FBorderWidth := Max(0, Value);
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetShowBorder(const Value: Boolean);
begin
  if FShowBorder <> Value then
  begin
    FShowBorder := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetShowBackground(const Value: Boolean);
begin
  if FShowBackground <> Value then
  begin
    FShowBackground := Value;
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetBarHeight(const Value: Single);
begin
  if not SameValue(FBarHeight, Value) then
  begin
    FBarHeight := Max(2, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetBarCornerRadius(const Value: Single);
begin
  if not SameValue(FBarCornerRadius, Value) then
  begin
    FBarCornerRadius := Max(0, Value);
    RefreshControl;
  end;
end;

procedure TSkProgressBarStatus.SetTitleFontSize(const Value: Single);
begin
  if not SameValue(FTitleFontSize, Value) then
  begin
    FTitleFontSize := Max(6, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetStatusFontSize(const Value: Single);
begin
  if not SameValue(FStatusFontSize, Value) then
  begin
    FStatusFontSize := Max(6, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetSubtitleFontSize(const Value: Single);
begin
  if not SameValue(FSubtitleFontSize, Value) then
  begin
    FSubtitleFontSize := Max(6, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetPaddingHorizontal(const Value: Single);
begin
  if not SameValue(FPaddingHorizontal, Value) then
  begin
    FPaddingHorizontal := Max(0, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkProgressBarStatus.SetPaddingVertical(const Value: Single);
begin
  if not SameValue(FPaddingVertical, Value) then
  begin
    FPaddingVertical := Max(0, Value);
    ForceDesignRepaint;
  end;
end;

end.

