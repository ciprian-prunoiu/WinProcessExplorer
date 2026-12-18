unit mySkiaControls.Icons;

// This unit centralizes the vector artwork used by the application's Skia-based
// controls. It provides two related services:
//
//   1. Built-in SVG documents for metric/card icons.
//   2. Sidebar navigation icons, available both as SVG text and as VCL bitmaps.
//
// Keeping the artwork and rendering helpers here prevents individual forms
// from duplicating SVG markup or icon-drawing code.


interface

uses
  System.SysUtils,
  System.Types,
  System.UITypes,
  System.Math,
  Vcl.Graphics,
  System.Skia,
  mySkiaControls.Types;

type
  // Identifies the navigation symbols supported by this unit. The enum value
  // selects the matching SVG template or the corresponding Skia vector drawing.
  TSkNavIcon = (
    sniDashboard,
    sniProcesses,
    sniPerformance,
    sniSettings,
    sniAbout
  );

  // Stateless icon provider. All members are class methods because icon
  // generation does not require an instance or retain per-icon state.
  TSkIcons = class
  public
    // Returns the SVG document for a built-in card/metric icon. Icons that are
    // represented by sciNone or sciCustom are not generated here and return
    // an empty string so the caller can handle those cases separately.
    /// <summary>Returns the built-in SVG source for the given icon, or an
    /// empty string for sciNone / sciCustom.</summary>
    class function GetSvg(const AIcon: TSkCardIcon): string; static;

    // Builds the SVG document for a navigation icon. The supplied color is
    // converted to a CSS hexadecimal color and inserted into the SVG template.
    /// <summary>Returns SVG source for a sidebar navigation item tinted to
    /// AColor.</summary>
    class function GetNavSvg(const AIcon: TSkNavIcon;
      const AColor: TAlphaColor = $FFFFFFFF): string; static;

    // Rasterizes a navigation icon into a 32-bit VCL bitmap. This is useful
    // when a VCL property expects a TBitmap rather than SVG or an Skia canvas.
    /// <summary>Renders a navigation icon into a 32-bit VCL TBitmap of size
    /// ASize x ASize.</summary>
    class function GetNavIconBitmap(const AIcon: TSkNavIcon;
      const ASize: Integer = 18;
      const AColor: TAlphaColor = $FFFFFFFF): TBitmap; static;
  end;

implementation

const
  // The following constants are complete, self-contained SVG documents.
  // They use a 24 x 24 viewBox so the same artwork scales consistently at
  // different display sizes. The white source color is intended to be tinted
  // or interpreted by the consuming control as appropriate.
  SvgCPU =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<rect x="6" y="6" width="12" height="12" rx="3" ry="3"/>' +
    '<rect x="9" y="9" width="6" height="6" rx="1.5" ry="1.5"/>' +
    '<path d="M9 2v3M15 2v3M9 19v3M15 19v3M2 9h3M2 15h3M19 9h3M19 15h3" ' +
    'stroke-linecap="round" stroke-linejoin="round"/>' +
    '</svg>';

  // Memory-module/chip symbol used by the memory metric card.
  SvgMemory =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<rect x="2" y="7" width="20" height="10" rx="3" ry="3"/>' +
    '<path d="M6 7V4M10 7V4M14 7V4M18 7V4M6 17v3M10 17v3M14 17v3M18 17v3" ' +
    'stroke-linecap="round" stroke-linejoin="round"/>' +
    '<path d="M6 11h2M10 11h2M14 11h2" ' +
    'stroke-linecap="round" stroke-linejoin="round"/>' +
    '</svg>';

  // Storage-drive symbol used by the disk metric card.
  SvgDisk =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<rect x="3" y="4" width="18" height="16" rx="3.5" ry="3.5"/>' +
    '<path d="M3 14h18" stroke-linecap="round" stroke-linejoin="round"/>' +
    '<circle cx="17" cy="17.5" r="0.8" fill="currentColor"/>' +
    '<path d="M7 8h10" stroke-linecap="round" stroke-linejoin="round"/>' +
    '</svg>';

  // Bar-chart symbol used by the network metric card.
  SvgNetwork =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#FFFFFF">' +
    '<rect x="3" y="14" width="4" height="7" rx="2" ry="2"/>' +
    '<rect x="10" y="9" width="4" height="12" rx="2" ry="2"/>' +
    '<rect x="17" y="4" width="4" height="17" rx="2" ry="2"/>' +
    '</svg>';

  // Database cylinder symbol for database-related cards.
  SvgDatabase =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<ellipse cx="12" cy="6" rx="8" ry="3"/>' +
    '<path d="M4 6v12c0 1.66 3.58 3 8 3s8-1.34 8-3V6"/>' +
    '<path d="M4 12c0 1.66 3.58 3 8 3s8-1.34 8-3"/>' +
    '</svg>';

  // Window/list symbol used to represent a running process.
  SvgProcess =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<rect x="3" y="4" width="18" height="14" rx="3.5" ry="3.5"/>' +
    '<path d="M7 8h10M7 12h6" stroke-linecap="round" stroke-linejoin="round"/>' +
    '<path d="M8 21h8" stroke-linecap="round" stroke-linejoin="round"/>' +
    '</svg>';

  // Thermometer symbol used by temperature-related metrics.
  SvgTemperature =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<path d="M10 13V5a2 2 0 1 1 4 0v8a4 4 0 1 1-4 0z"/>' +
    '<circle cx="12" cy="17" r="1.2" fill="currentColor"/>' +
    '</svg>';

  // Power-button symbol used by power-related metrics.
  SvgPower =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<path d="M12 3v9"/>' +
    '<path d="M6.3 6.3a8 8 0 1 0 11.4 0"/>' +
    '</svg>';

  // Navigation SVG templates use %s placeholders for the requested stroke
  // color. GetNavSvg replaces those placeholders at runtime.
  NavSvgDashboard =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="%s" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<path d="M3 11.5L12 4l9 7.5"/>' +
    '<path d="M6 10v9h4.5v-5h3v5H18v-9"/>' +
    '</svg>';

  // Sidebar symbol representing the process list.
  NavSvgProcesses =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="%s" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<rect x="3" y="4" width="18" height="16" rx="3" ry="3"/>' +
    '<path d="M3 9h18"/>' +
    '<circle cx="12" cy="14.5" r="2"/>' +
    '</svg>';

  // Sidebar symbol representing performance monitoring.
  NavSvgPerformance =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="%s" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<path d="M3 18l5.5-6.5 4.5 3.5L18.5 7 21 9.5"/>' +
    '</svg>';

  // Sidebar symbol representing application settings.
  NavSvgSettings =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="%s" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<circle cx="12" cy="12" r="3.2"/>' +
    '<path d="M12 3v2.5M12 18.5V21M3 12h2.5M18.5 12H21' +
    'M5.6 5.6l1.8 1.8M16.6 16.6l1.8 1.8M18.4 5.6l-1.8 1.8M7.4 16.6l-1.8 1.8"/>' +
    '</svg>';

  // Sidebar symbol representing the About section.
  NavSvgAbout =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
    'stroke="%s" stroke-width="1.6" stroke-linecap="round" ' +
    'stroke-linejoin="round">' +
    '<circle cx="12" cy="12" r="9"/>' +
    '<path d="M12 10.5v6"/>' +
    '<circle cx="12" cy="7.5" r="0.8" fill="%s"/>' +
    '</svg>';

// Converts a Delphi TAlphaColor value ($AARRGGBB) into a CSS #RRGGBB string.
// The alpha byte is deliberately omitted because these SVG templates use a
// solid stroke/fill color; transparency is handled by the drawing surface.
function AlphaColorToHex(const AColor: TAlphaColor): string;
begin
  Result := '#' + IntToHex(AColor and $00FFFFFF, 6);
end;

// Draws one navigation symbol directly onto an Skia canvas. Unlike the SVG
// route, this method constructs the geometry with Skia primitives, which makes
// it possible to render the icon into an off-screen surface before converting
// the result to a VCL bitmap.
procedure DrawNavVector(const ACanvas: ISkCanvas; const ARect: TRectF;
  const AIcon: TSkNavIcon; const AColor: TAlphaColor);
var
  Paint: ISkPaint;                 // Shared stroke/fill settings for the icon.
  W, H, CX, CY, S: Single;         // Target dimensions, center point and scale.
  Builder: ISkPathBuilder;         // Builds multi-segment vector paths.
  Path: ISkPath;                   // Immutable path submitted to the canvas.
begin
  // Derive all geometry from the target rectangle so the icon scales
  // proportionally and remains centered even when the target is not square.
  W := ARect.Width;
  H := ARect.Height;
  CX := ARect.Left + W * 0.5;
  CY := ARect.Top + H * 0.5;
  S := Min(W, H);

  // Create anti-aliased paint with rounded joins/caps. A relative stroke width
  // keeps line weight visually consistent as the icon is resized.
  Paint := TSkPaint.Create;
  Paint.AntiAlias := True;
  Paint.Color := AColor;
  Paint.StrokeWidth := Max(1.5, S * 0.09);
  Paint.Style := TSkPaintStyle.Stroke;
  Paint.StrokeCap := TSkStrokeCap.Round;
  Paint.StrokeJoin := TSkStrokeJoin.Round;

  // Each enum member has its own geometry. All coordinates are calculated
  // relative to ARect, avoiding fixed pixel coordinates.
  // Format the selected SVG template. An unknown enum value produces an
  // empty result rather than returning unrelated artwork.
  case AIcon of
    sniDashboard:
      begin
        Builder := TSkPathBuilder.Create;
        Builder.MoveTo(ARect.Left + W * 0.14, CY);
        Builder.LineTo(CX, ARect.Top + H * 0.16);
        Builder.LineTo(ARect.Right - W * 0.14, CY);
        Path := Builder.Detach;
        ACanvas.DrawPath(Path, Paint);

        ACanvas.DrawRoundRect(
          TSkRoundRect.Create(
            RectF(ARect.Left + W * 0.25, CY,
                  ARect.Right - W * 0.25, ARect.Bottom - H * 0.16),
            2, 2),
          Paint);
      end;

    sniProcesses:
      begin
        ACanvas.DrawRoundRect(
          TSkRoundRect.Create(
            RectF(ARect.Left + W * 0.14, ARect.Top + H * 0.18,
                  ARect.Right - W * 0.14, ARect.Bottom - H * 0.18),
            3, 3),
          Paint);
        ACanvas.DrawLine(ARect.Left + W * 0.14, ARect.Top + H * 0.38,
          ARect.Right - W * 0.14, ARect.Top + H * 0.38, Paint);
        ACanvas.DrawCircle(CX, CY + H * 0.09, S * 0.09, Paint);
      end;

    sniPerformance:
      begin
        Builder := TSkPathBuilder.Create;
        Builder.MoveTo(ARect.Left + W * 0.14, ARect.Bottom - H * 0.20);
        Builder.LineTo(ARect.Left + W * 0.36, ARect.Top + H * 0.45);
        Builder.LineTo(CX, ARect.Top + H * 0.62);
        Builder.LineTo(ARect.Left + W * 0.68, ARect.Top + H * 0.24);
        Builder.LineTo(ARect.Right - W * 0.14, ARect.Top + H * 0.42);
        Path := Builder.Detach;
        ACanvas.DrawPath(Path, Paint);
      end;

    sniSettings:
      begin
        ACanvas.DrawCircle(CX, CY, S * 0.14, Paint);
        ACanvas.DrawCircle(CX, CY, S * 0.30, Paint);
      end;

    sniAbout:
      begin
        ACanvas.DrawCircle(CX, CY, S * 0.34, Paint);
        ACanvas.DrawLine(CX, CY - S * 0.02, CX, CY + S * 0.16, Paint);
        Paint.Style := TSkPaintStyle.Fill;
        ACanvas.DrawCircle(CX, CY - S * 0.15, S * 0.05, Paint);
      end;
  end;
end;

// Selects the predefined SVG document for a metric/card icon. This method
// only returns source text; it does not parse or render the SVG.
class function TSkIcons.GetSvg(const AIcon: TSkCardIcon): string;
begin
  // Map each supported card icon to its corresponding SVG constant. Returning
  // an empty string for unsupported/custom icons leaves their handling to the
  // control that requested the artwork.
  case AIcon of
    sciCPU:         Result := SvgCPU;
    sciMemory:      Result := SvgMemory;
    sciDisk:        Result := SvgDisk;
    sciNetwork:     Result := SvgNetwork;
    sciDatabase:    Result := SvgDatabase;
    sciProcess:     Result := SvgProcess;
    sciTemperature: Result := SvgTemperature;
    sciPower:       Result := SvgPower;
  else
    Result := '';
  end;
end;

// Returns a colorized SVG document for a sidebar navigation icon. The
// template is selected by AIcon and its %s placeholder(s) are replaced with
// the CSS color produced from AColor.
class function TSkIcons.GetNavSvg(const AIcon: TSkNavIcon;
  const AColor: TAlphaColor): string;
var
  HexCol: string; // CSS-compatible RGB color used by the SVG format string.
begin
  // Convert the Delphi color once, then reuse it for all placeholders in the
  // selected template (the About icon has both stroke and fill placeholders).
  HexCol := AlphaColorToHex(AColor);
  case AIcon of
    sniDashboard:   Result := Format(NavSvgDashboard, [HexCol]);
    sniProcesses:   Result := Format(NavSvgProcesses, [HexCol]);
    sniPerformance: Result := Format(NavSvgPerformance, [HexCol]);
    sniSettings:    Result := Format(NavSvgSettings, [HexCol]);
    sniAbout:       Result := Format(NavSvgAbout, [HexCol, HexCol]);
  else
    Result := '';
  end;
end;

// Creates a VCL bitmap containing the requested navigation icon. Rendering
// takes place on a Skia raster surface backed by a temporary pixel array; the
// resulting pixels are then copied row by row into the TBitmap scan lines.
class function TSkIcons.GetNavIconBitmap(const AIcon: TSkNavIcon;
  const ASize: Integer; const AColor: TAlphaColor): TBitmap;
var
  SizePx, X, Y: Integer;           // Clamped bitmap size and pixel-copy indices.
  Info: TSkImageInfo;              // Pixel dimensions, channel order and alpha mode.
  Pixels: TArray<TAlphaColor>;     // Temporary memory shared with the Skia surface.
  Surface: ISkSurface;             // Off-screen raster target used for drawing.
  ScanLinePtr: PCardinal;          // Pointer to the current destination bitmap pixel.
begin
  // Enforce a small minimum size so callers cannot request a zero-sized or
  // unusably tiny bitmap.
  SizePx := Max(8, ASize);
  // Allocate the VCL bitmap and request a 32-bit pixel format. The caller
  // owns the returned bitmap and is responsible for freeing it.
  Result := TBitmap.Create;
  Result.PixelFormat := pf32bit;
  Result.SetSize(SizePx, SizePx);

  // Allocate one 32-bit color value per pixel. The Skia surface writes
  // directly into this buffer, avoiding an intermediate image conversion.
  SetLength(Pixels, SizePx * SizePx);
  Info := TSkImageInfo.Create(SizePx, SizePx, TSkColorType.BGRA8888,
    TSkAlphaType.Premul);
  // Create a raster surface over the allocated pixel buffer. The final
  // argument is the number of bytes in one row (stride), not the total buffer
  // size. The BGRA8888 format matches the 32-bit VCL bitmap representation
  // used by the copy loop below.
  Surface := TSkSurface.MakeRasterDirect(Info, @Pixels[0],
    SizePx * SizeOf(TAlphaColor));
  // If Skia successfully created the surface, clear it to fully transparent
  // and draw the selected vector icon over the complete square area. If surface
  // creation fails, the pixel buffer remains in its initial state.
  if Surface <> nil then
  begin
    Surface.Canvas.Clear($00000000);
    DrawNavVector(Surface.Canvas, RectF(0, 0, SizePx, SizePx), AIcon, AColor);
  end;

  // Copy the rendered pixels into the VCL bitmap. ScanLine[Y] addresses the
  // first pixel of a destination row; incrementing the pointer advances one
  // 32-bit pixel at a time. The source buffer is laid out in the same row order.
  for Y := 0 to SizePx - 1 do
  begin
    ScanLinePtr := PCardinal(Result.ScanLine[Y]);
    for X := 0 to SizePx - 1 do
    begin
      ScanLinePtr^ := Pixels[Y * SizePx + X];
      Inc(ScanLinePtr);
    end;
  end;
end;

end.
