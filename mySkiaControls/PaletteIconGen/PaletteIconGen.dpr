program PaletteIconGen24;

{$APPTYPE CONSOLE}

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Skia;

type
  TComponentGlyphSpec = record
    ClassUpper: string;
    GlyphKind: Integer;
  end;

const
  // Colțul stânga-jos (0, 23) = magenta pur -> transparență în Tool Palette
  TransparentKey: TAlphaColor = $FFFF00FF;

procedure DrawFuturisticGlyph24(const ACanvas: ISkCanvas; const AKind: Integer);
var
  FillP, StrokeP, GlowP: ISkPaint;
begin
  ACanvas.Clear(TransparentKey);

  FillP := TSkPaint.Create;
  FillP.AntiAlias := True;
  FillP.Style := TSkPaintStyle.Fill;

  StrokeP := TSkPaint.Create;
  StrokeP.AntiAlias := True;
  StrokeP.Style := TSkPaintStyle.Stroke;
  StrokeP.StrokeCap := TSkStrokeCap.Round;
  StrokeP.StrokeJoin := TSkStrokeJoin.Round;

  GlowP := TSkPaint.Create;
  GlowP.AntiAlias := True;
  GlowP.Style := TSkPaintStyle.Stroke;
  GlowP.StrokeCap := TSkStrokeCap.Round;

  case AKind of
    0: // TSKCARD - Panou HUD teșit cu accent cyan
      begin
        FillP.Color := $FF0B1220;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.5, 3.5, 21.5, 20.5), 2, 2), FillP);

        StrokeP.Color := $FF00F0FF;
        StrokeP.StrokeWidth := 1.4;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.5, 3.5, 21.5, 20.5), 2, 2), StrokeP);

        FillP.Color := $FF00F0FF;
        ACanvas.DrawRect(RectF(5.5, 7, 13.5, 8.6), FillP);
        ACanvas.DrawCircle(18.2, 7.8, 1.3, FillP);

        StrokeP.Color := $FF64748B;
        StrokeP.StrokeWidth := 1.2;
        ACanvas.DrawLine(5.5, 12.5, 18.5, 12.5, StrokeP);
        ACanvas.DrawLine(5.5, 16.2, 13.0, 16.2, StrokeP);
      end;

    1: // TSKCHART - Grafic bară neon + linie de trend
      begin
        FillP.Color := $FF00F0FF;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(4.2, 13.5, 7.2, 19.5), 1, 1), FillP);

        FillP.Color := $FF3B82F6;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(10.2, 9.5, 13.2, 19.5), 1, 1), FillP);

        FillP.Color := $FFA855F7;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(16.2, 5.5, 19.2, 19.5), 1, 1), FillP);

        StrokeP.Color := $FF38BDF8;
        StrokeP.StrokeWidth := 1.5;
        ACanvas.DrawLine(5.7, 11.0, 11.7, 7.0, StrokeP);
        ACanvas.DrawLine(11.7, 7.0, 17.7, 3.5, StrokeP);

        FillP.Color := $FFFFFFFF;
        ACanvas.DrawCircle(5.7, 11.0, 1.3, FillP);
        ACanvas.DrawCircle(11.7, 7.0, 1.3, FillP);
        ACanvas.DrawCircle(17.7, 3.5, 1.3, FillP);
      end;

    2: // TSKPROGRESSBARSTATUS - Bară tehnologică segmentată cu vârf luminos
      begin
        FillP.Color := $FF0B1220;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.0, 8.5, 22.0, 15.5), 2.5, 2.5), FillP);

        StrokeP.Color := $FF38BDF8;
        StrokeP.StrokeWidth := 1.2;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.0, 8.5, 22.0, 15.5), 2.5, 2.5), StrokeP);

        FillP.Color := $FF00F0FF;
        ACanvas.DrawRect(RectF(4.0, 10.6, 8.0, 13.4), FillP);
        ACanvas.DrawRect(RectF(9.2, 10.6, 13.2, 13.4), FillP);
        FillP.Color := $FF818CF8;
        ACanvas.DrawRect(RectF(14.4, 10.6, 17.5, 13.4), FillP);
      end;

    3: // TSKDATAGRID - Matrice / grid neon pe fundal întunecat
      begin
        FillP.Color := $FF0B1220;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.5, 3.5, 21.5, 20.5), 2, 2), FillP);

        StrokeP.Color := $FF00F0FF;
        StrokeP.StrokeWidth := 1.3;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.5, 3.5, 21.5, 20.5), 2, 2), StrokeP);

        FillP.Color := $FF2563EB;
        ACanvas.DrawRect(RectF(3.3, 4.3, 20.7, 8.0), FillP);

        StrokeP.Color := $FF38BDF8;
        StrokeP.StrokeWidth := 1.0;
        ACanvas.DrawLine(3.0, 12.2, 21.0, 12.2, StrokeP);
        ACanvas.DrawLine(3.0, 16.2, 21.0, 16.2, StrokeP);
        ACanvas.DrawLine(9.0, 8.0, 9.0, 20.0, StrokeP);
        ACanvas.DrawLine(15.0, 8.0, 15.0, 20.0, StrokeP);
      end;

    4: // TSKBUTTON - Capsulă control albastru-electric cu indicator activ
      begin
        FillP.Color := $FF0B1220;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.0, 6.5, 22.0, 17.5), 4, 4), FillP);

        StrokeP.Color := $FF2563EB;
        StrokeP.StrokeWidth := 1.5;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(2.0, 6.5, 22.0, 17.5), 4, 4), StrokeP);

        FillP.Color := $FF2563EB;
        ACanvas.DrawRoundRect(TSkRoundRect.Create(RectF(5.5, 9.5, 14.5, 14.5), 2, 2), FillP);

        FillP.Color := $FF00F0FF;
        ACanvas.DrawCircle(18.2, 12.0, 1.5, FillP);
      end;
  end;
end;

procedure SaveBmp24NoPinkHalo(const AFileName: string;
  const APixels: array of TAlphaColor);
const
  RowBytes = 24 * 3;
var
  Fs: TFileStream;
  FileHdr: TBitmapFileHeader;
  InfoHdr: TBitmapInfoHeader;
  RowBuf: array[0..RowBytes - 1] of Byte;
  X, Y: Integer;
  C: TAlphaColor;
  A, R, G, B: Byte;
begin
  FillChar(FileHdr, SizeOf(FileHdr), 0);
  FileHdr.bfType := $4D42;
  FileHdr.bfOffBits := SizeOf(TBitmapFileHeader) + SizeOf(TBitmapInfoHeader);
  FileHdr.bfSize := FileHdr.bfOffBits + RowBytes * 24;

  FillChar(InfoHdr, SizeOf(InfoHdr), 0);
  InfoHdr.biSize := SizeOf(TBitmapInfoHeader);
  InfoHdr.biWidth := 24;
  InfoHdr.biHeight := 24;
  InfoHdr.biPlanes := 1;
  InfoHdr.biBitCount := 24;
  InfoHdr.biCompression := BI_RGB;
  InfoHdr.biSizeImage := RowBytes * 24;

  Fs := TFileStream.Create(AFileName, fmCreate);
  try
    Fs.WriteBuffer(FileHdr, SizeOf(FileHdr));
    Fs.WriteBuffer(InfoHdr, SizeOf(InfoHdr));
    for Y := 23 downto 0 do
    begin
      for X := 0 to 23 do
      begin
        C := APixels[Y * 24 + X];
        A := (C shr 24) and $FF;
        R := (C shr 16) and $FF;
        G := (C shr 8) and $FF;
        B := C and $FF;

        // Elimină atât fundalul magenta, cât și pixelii intermediari roz/violet
        if (C = TransparentKey) or (A < 220) or
           ((R > 185) and (B > 185) and (G < 130)) then
        begin
          RowBuf[X * 3 + 0] := $FF; // B
          RowBuf[X * 3 + 1] := $00; // G
          RowBuf[X * 3 + 2] := $FF; // R
        end
        else
        begin
          RowBuf[X * 3 + 0] := B;
          RowBuf[X * 3 + 1] := G;
          RowBuf[X * 3 + 2] := R;
        end;
      end;
      Fs.WriteBuffer(RowBuf[0], RowBytes);
    end;
  finally
    Fs.Free;
  end;
end;

procedure GenerateAll;
const
  Specs: array[0..4] of TComponentGlyphSpec = (
    (ClassUpper: 'TSKCARD';              GlyphKind: 0),
    (ClassUpper: 'TSKCHART';             GlyphKind: 1),
    (ClassUpper: 'TSKPROGRESSBARSTATUS'; GlyphKind: 2),
    (ClassUpper: 'TSKDATAGRID';          GlyphKind: 3),
    (ClassUpper: 'TSKBUTTON';            GlyphKind: 4)
  );
var
  OutDir, RcPath, BmpName: string;
  RcLines: TStringList;
  I: Integer;
  Pixels: TArray<TAlphaColor>;
  Surface: ISkSurface;
begin
  OutDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  RcLines := TStringList.Create;
  try
    for I := Low(Specs) to High(Specs) do
    begin
      SetLength(Pixels, 24 * 24);
      Surface := TSkSurface.MakeRasterDirect(
        TSkImageInfo.Create(24, 24, TSkColorType.BGRA8888, TSkAlphaType.Premul),
        @Pixels[0], 24 * SizeOf(TAlphaColor));
      DrawFuturisticGlyph24(Surface.Canvas, Specs[I].GlyphKind);

      BmpName := Specs[I].ClassUpper + '.bmp';
      SaveBmp24NoPinkHalo(OutDir + BmpName, Pixels);
      RcLines.Add(Format('%s BITMAP "%s"', [Specs[I].ClassUpper, BmpName]));
    end;
    RcPath := OutDir + 'mySkiaControlsPalette.rc';
    RcLines.SaveToFile(RcPath, TEncoding.ASCII);
    Writeln('Generate OK in: ' + OutDir);
  finally
    RcLines.Free;
  end;
end;

begin
  GenerateAll;
  Readln;
end.
