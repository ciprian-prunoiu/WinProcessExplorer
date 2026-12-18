unit Forms.ProcessActionDialog;

interface

uses
  App.WindowTheme,
  System.Classes,
  System.SysUtils,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  mySkiaControls.Card,
  mySkiaControls.Button,
  System.Skia,
  System.UITypes,
  Vcl.Skia;

type
  TProcessActionDialog = class(TForm)
    CardHeader: TSkCard;
    LblMessage: TLabel;
    BtnSecondary: TSkButton;
    BtnPrimary: TSkButton;
    procedure FormShow(Sender: TObject);
  public
    class procedure ShowInfo(
      AOwner: TComponent;
      const ATitle, AMessage: string); static;

    class procedure ShowWarning(
      AOwner: TComponent;
      const ATitle, AMessage: string); static;

    class function Confirm(
      AOwner: TComponent;
      const ATitle, AMessage: string): Boolean; static;
  end;

implementation

{$R *.dfm}

class procedure TProcessActionDialog.ShowInfo(
  AOwner: TComponent;
  const ATitle, AMessage: string);
var
  Dialog: TProcessActionDialog;
begin
  Dialog := TProcessActionDialog.Create(AOwner);
  try
    Dialog.Caption := ATitle;
    Dialog.CardHeader.Title := ATitle;
    Dialog.CardHeader.Subtitle := 'WinProcessExplorer';
    Dialog.LblMessage.Caption := AMessage;

    Dialog.BtnSecondary.Visible := False;
    Dialog.BtnPrimary.Caption := 'Close';
    Dialog.BtnPrimary.ModalResult := mrOk;
    Dialog.BtnPrimary.Default := True;

    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

class procedure TProcessActionDialog.ShowWarning(
  AOwner: TComponent;
  const ATitle, AMessage: string);
var
  Dialog: TProcessActionDialog;
begin
  Dialog := TProcessActionDialog.Create(AOwner);
  try
    Dialog.Caption := ATitle;
    Dialog.CardHeader.Title := ATitle;
    Dialog.CardHeader.Subtitle := 'Action not completed';
    Dialog.LblMessage.Caption := AMessage;

    Dialog.CardHeader.BackgroundColor := TAlphaColor($FFDEB887);
    Dialog.BtnSecondary.Visible := False;
    Dialog.BtnPrimary.Caption := 'Close';
    Dialog.BtnPrimary.ModalResult := mrOk;
    Dialog.BtnPrimary.Default := True;

    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

class function TProcessActionDialog.Confirm(
  AOwner: TComponent;
  const ATitle, AMessage: string): Boolean;
var
  Dialog: TProcessActionDialog;
begin
  Result := False;

  Dialog := TProcessActionDialog.Create(AOwner);
  try
    Dialog.Caption := ATitle;
    Dialog.CardHeader.Title := ATitle;
    Dialog.CardHeader.Subtitle := 'Please confirm this operation';
    Dialog.LblMessage.Caption := AMessage;

    Dialog.BtnSecondary.Visible := True;
    Dialog.BtnSecondary.Caption := 'Cancel';
    Dialog.BtnSecondary.ModalResult := mrCancel;
    Dialog.BtnSecondary.Default := False;

    Dialog.BtnPrimary.Visible := True;
    Dialog.BtnPrimary.Caption := 'Terminate';
    Dialog.BtnPrimary.ModalResult := mrYes;
    Dialog.BtnPrimary.Default := True;

    Result := Dialog.ShowModal = mrYes;
  finally
    Dialog.Free;
  end;
end;

procedure TProcessActionDialog.FormShow(Sender: TObject);
begin
if not (csDesigning in ComponentState) then
  ApplyDarkTitleBar(Self);
end;

end.
