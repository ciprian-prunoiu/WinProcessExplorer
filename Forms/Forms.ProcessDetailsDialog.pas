unit Forms.ProcessDetailsDialog;

interface

uses
  App.WindowTheme,
  System.Classes,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  mySkiaControls.Button, System.Skia, Vcl.Skia, Vcl.Controls;

type
  TProcessDetailsDialog = class(TForm)
    PnlContent: TPanel;
    MemoDetails: TMemo;
    PnlButtons: TPanel;
    BtnClose: TSkButton;
    procedure FormShow(Sender: TObject);
  public
    class procedure ShowDetails(
      AOwner: TComponent;
      const ATitle, ADetails: string);
  end;

implementation

{$R *.dfm}

procedure TProcessDetailsDialog.FormShow(Sender: TObject);
begin
if not (csDesigning in ComponentState) then
  ApplyDarkTitleBar(Self);
end;

class procedure TProcessDetailsDialog.ShowDetails(
  AOwner: TComponent;
  const ATitle, ADetails: string);
var
  Dialog: TProcessDetailsDialog;
begin
  Dialog := TProcessDetailsDialog.Create(AOwner);
  try
    Dialog.Caption := ATitle;
    Dialog.MemoDetails.Lines.Text := ADetails;
    Dialog.ShowModal;
  finally
    Dialog.Free;
  end;
end;

end.
