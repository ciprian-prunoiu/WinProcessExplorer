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
    // Card that presents the dialog heading and its supporting subtitle.
    // Keeping the heading in a dedicated Skia card gives information, warning,
    // and confirmation dialogs a consistent visual structure.
    CardHeader: TSkCard;

    // Displays the explanatory message associated with the requested operation.
    // This label is populated at runtime so the same form can present different messages.
    LblMessage: TLabel;

    // Secondary action button, normally used for Cancel in confirmation dialogs.
    // It is hidden in information and warning dialogs because those dialogs have
    // only one action for dismissing the message.
    BtnSecondary: TSkButton;

    // Primary action button. Its caption and ModalResult are configured according
    // to the dialog type: Close for message dialogs and Terminate for confirmation.
    BtnPrimary: TSkButton;

    // Runs when the form is displayed and applies the application's dark title-bar
    // styling at runtime. The design-time check avoids changing the IDE designer window.
    procedure FormShow(Sender: TObject);
  public
    // Displays an informational message with a single Close button.
    // AOwner is the component owner used when creating the temporary dialog.
    // ATitle is shown in the window title and header card; AMessage is shown in the body.
    // The method is static because it does not operate on an existing dialog instance.
    class procedure ShowInfo(
      AOwner: TComponent;
      const ATitle, AMessage: string); static;

    // Displays a warning message indicating that the requested action was not completed.
    // AOwner controls the lifetime ownership of the temporary form.
    // ATitle identifies the warning, while AMessage explains what happened.
    // The header receives a warning color and the dialog offers only a Close button.
    class procedure ShowWarning(
      AOwner: TComponent;
      const ATitle, AMessage: string); static;

    // Asks the user to confirm an operation and returns True only when the primary
    // confirmation button is selected. Choosing Cancel or closing the dialog returns False.
    // AOwner is used as the component owner; ATitle and AMessage describe the operation.
    class function Confirm(
      AOwner: TComponent;
      const ATitle, AMessage: string): Boolean; static;
  end;

implementation

{$R *.dfm}

// Creates a temporary informational dialog, assigns its content and configures
// a single Close action. ShowModal keeps the caller's form inactive until the
// user dismisses the message; the finally block then releases the dialog instance.
class procedure TProcessActionDialog.ShowInfo(
  AOwner: TComponent;
  const ATitle, AMessage: string);
var
  // Holds the dialog instance created for this call. It is local because the form
  // is used only while this class method is executing.
  Dialog: TProcessActionDialog;
begin
  // Create a fresh dialog so each invocation starts with the form's designed defaults.
  Dialog := TProcessActionDialog.Create(AOwner);
  try
    // Use the supplied title both as the operating-system window caption
    // and as the visible title inside the header card.
    Dialog.Caption := ATitle;
    Dialog.CardHeader.Title := ATitle;

    // Identify the application in the header subtitle and place the message
    // supplied by the caller in the dialog's main content area.
    Dialog.CardHeader.Subtitle := 'WinProcessExplorer';
    Dialog.LblMessage.Caption := AMessage;

    // An informational message needs no secondary choice, so hide Cancel.
    Dialog.BtnSecondary.Visible := False;

    // Configure the primary button to dismiss the dialog with mrOk.
    // Default=True makes it the default keyboard action, typically activated by Enter.
    Dialog.BtnPrimary.Caption := 'Close';
    Dialog.BtnPrimary.ModalResult := mrOk;
    Dialog.BtnPrimary.Default := True;

    // Display the message modally; execution continues after the user closes it.
    Dialog.ShowModal;
  finally
    // Free the temporary form even if ShowModal or message handling raises an exception.
    Dialog.Free;
  end;
end;

// Displays a warning using the same dialog layout as ShowInfo, but changes the
// subtitle and header background to communicate that the requested action did not complete.
// The single Close button simply dismisses the warning.
class procedure TProcessActionDialog.ShowWarning(
  AOwner: TComponent;
  const ATitle, AMessage: string);
var
  // Local reference to the temporary warning dialog.
  Dialog: TProcessActionDialog;
begin
  // Construct a new form for this warning message.
  Dialog := TProcessActionDialog.Create(AOwner);
  try
    // Populate the window caption and header title from the caller's title.
    Dialog.Caption := ATitle;
    Dialog.CardHeader.Title := ATitle;

    // Distinguish this message from ordinary information dialogs.
    Dialog.CardHeader.Subtitle := 'Action not completed';
    Dialog.LblMessage.Caption := AMessage;

    // Apply a warm warning background to the header card.
    // TAlphaColor stores the color as an ARGB value.
    Dialog.CardHeader.BackgroundColor := TAlphaColor($FFDEB887);

    // Hide the secondary button because the warning offers no alternative action.
    Dialog.BtnSecondary.Visible := False;

    // Configure the only visible action to close the modal warning with mrOk.
    Dialog.BtnPrimary.Caption := 'Close';
    Dialog.BtnPrimary.ModalResult := mrOk;
    Dialog.BtnPrimary.Default := True;

    // Wait until the user dismisses the warning.
    Dialog.ShowModal;
  finally
    // Ensure the temporary form and its owned components are released.
    Dialog.Free;
  end;
end;

// Displays a confirmation dialog and converts the modal result into a Boolean decision.
// The result is True only for mrYes, which is assigned to the primary Terminate button;
// Cancel, closing the window, or any other modal result leaves the result False.
class function TProcessActionDialog.Confirm(
  AOwner: TComponent;
  const ATitle, AMessage: string): Boolean;
var
  // Holds the temporary confirmation form while the user makes a choice.
  Dialog: TProcessActionDialog;
begin
  // Use False as the safe default: the operation must not proceed unless explicitly confirmed.
  Result := False;

  // Create a separate dialog instance for this confirmation request.
  Dialog := TProcessActionDialog.Create(AOwner);
  try
    // Set the supplied title in both the window caption and the header card.
    Dialog.Caption := ATitle;
    Dialog.CardHeader.Title := ATitle;

    // Explain that the dialog is requesting approval before an operation is performed.
    Dialog.CardHeader.Subtitle := 'Please confirm this operation';
    Dialog.LblMessage.Caption := AMessage;

    // Show the secondary button as Cancel and associate it with mrCancel.
    // It is not the default button, so Enter will not accidentally choose cancellation.
    Dialog.BtnSecondary.Visible := True;
    Dialog.BtnSecondary.Caption := 'Cancel';
    Dialog.BtnSecondary.ModalResult := mrCancel;
    Dialog.BtnSecondary.Default := False;

    // Ensure the primary action is visible and clearly names the operation being confirmed.
    // mrYes is used as a distinct result so the caller can recognize explicit approval.
    // Default=True allows the user to confirm with the Enter key.
    Dialog.BtnPrimary.Visible := True;
    Dialog.BtnPrimary.Caption := 'Terminate';
    Dialog.BtnPrimary.ModalResult := mrYes;
    Dialog.BtnPrimary.Default := True;

    // Run the dialog modally and return True only if the user activates Terminate.
    // Any other way of closing the dialog evaluates to False.
    Result := Dialog.ShowModal = mrYes;
  finally
    // Release the dialog after the user's decision has been captured in Result.
    Dialog.Free;
  end;
end;

// Applies the dark title-bar theme when the form is shown at runtime.
// ComponentState is checked so the application-specific window styling is not
// applied while the form is being edited in the Delphi form designer.
procedure TProcessActionDialog.FormShow(Sender: TObject);
begin
if not (csDesigning in ComponentState) then
  ApplyDarkTitleBar(Self);
end;

end.

