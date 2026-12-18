
unit App.WindowTheme;

interface

uses
  Vcl.Forms,
  System.UITypes;

procedure ApplyDarkTitleBar(
  AForm: TCustomForm;
  AColor: TAlphaColor = $FF161B26
);

implementation

uses
  Winapi.Windows,
  Winapi.Dwmapi,
  System.Classes;

const
  APP_DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
  APP_DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1 = 19;
  APP_DWMWA_CAPTION_COLOR = 35;

procedure ApplyDarkTitleBar(AForm: TCustomForm; AColor: TAlphaColor);
var
  UseDark: BOOL;
  CaptionColor: DWORD;
  HR: HRESULT;
begin
  if (AForm = nil) or
     (csDesigning in AForm.ComponentState) or
     (not AForm.HandleAllocated) then
    Exit;

  UseDark := True;

  HR := DwmSetWindowAttribute(
    AForm.Handle,
    APP_DWMWA_USE_IMMERSIVE_DARK_MODE,
    @UseDark,
    SizeOf(UseDark)
  );

  if HR <> S_OK then
    DwmSetWindowAttribute(
      AForm.Handle,
      APP_DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1,
      @UseDark,
      SizeOf(UseDark)
    );

  // TAlphaColor: $AARRGGBB
  // COLORREF:    $00BBGGRR
  CaptionColor :=
    DWORD((AColor shr 16) and $FF) or
    (DWORD((AColor shr 8) and $FF) shl 8) or
    (DWORD(AColor and $FF) shl 16);

  DwmSetWindowAttribute(
    AForm.Handle,
    APP_DWMWA_CAPTION_COLOR,
    @CaptionColor,
    SizeOf(CaptionColor)
  );
end;

end.
