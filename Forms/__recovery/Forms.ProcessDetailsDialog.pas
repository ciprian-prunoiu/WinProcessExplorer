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
    // Hosts the content area of the dialog and provides the panel on which the details memo is placed.
    PnlContent: TPanel;

    // Displays the process information as text. TMemo is used because the details can contain
    // multiple lines and the user may need to select or copy that information.
    MemoDetails: TMemo;

    // Holds the dialog's action controls, keeping the close button separate from the details area.
    PnlButtons: TPanel;

    // Skia-based close button used to dismiss the modal process-details dialog.
    BtnClose: TSkButton;

    // Runs when the form is shown. Applies the application's dark title-bar styling at display time.
    procedure FormShow(Sender: TObject);
  public
    // Creates and displays a modal dialog containing the supplied process details.
    // AOwner determines the component owner of the temporary form.
    // ATitle becomes the window caption, while ADetails supplies the text shown in the memo.
    // The dialog is destroyed after it closes, so callers do not need to manage its lifetime.
    class procedure ShowDetails(
      AOwner: TComponent;
      const ATitle, ADetails: string);
  end;

implementation

{$R *.dfm}

// Applies the dark title-bar appearance when the dialog is displayed at runtime.
// The design-time check prevents runtime window styling from being applied inside the IDE designer.
procedure TProcessDetailsDialog.FormShow(Sender: TObject);
begin
if not (csDesigning in ComponentState) then
  ApplyDarkTitleBar(Self);
end;

// Builds a short-lived dialog, fills it with the requested title and process information,
// displays it modally, and releases it regardless of how the modal display operation exits.
class procedure TProcessDetailsDialog.ShowDetails(
  AOwner: TComponent;
  const ATitle, ADetails: string);
var
  // Holds the temporary form instance for the duration of this method.
  Dialog: TProcessDetailsDialog;
begin
  // Create the dialog using the caller-supplied component owner.
  Dialog := TProcessDetailsDialog.Create(AOwner);
  try
    // Set the window title so the dialog identifies the information being displayed.
    Dialog.Caption := ATitle;

    // Copy the complete details string into the memo's Lines collection.
    // Assigning Lines.Text lets the memo interpret line breaks as separate displayed lines.
    Dialog.MemoDetails.Lines.Text := ADetails;

    // ShowModal keeps the dialog active until the user closes it and prevents interaction
    // with its owner form while the details window is open.
    Dialog.ShowModal;
  finally
    // Always release the temporary form, including when displaying the dialog raises an exception.
    Dialog.Free;
  end;
end;

end.

