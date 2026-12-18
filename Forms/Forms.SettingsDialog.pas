unit Forms.SettingsDialog;

interface

uses
  App.WindowTheme,
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Math,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  mySkiaControls.Card,
  mySkiaControls.Button, System.Skia, Vcl.Skia;

type
  TSettingsDialog = class(TForm)
    // Card that visually groups the settings header and provides the dialog's Skia-based card appearance.
    CardHeader: TSkCard;
    // Label identifying the interval setting displayed beside EditInterval.
    LblInterval: TLabel;
    // Explanatory text describing the interval setting and helping the user choose a valid value.
    LblIntervalHint: TLabel;
    // Label identifying the maximum-row setting displayed beside EditMaxRows.
    LblMaxRows: TLabel;
    // Explanatory text describing the maximum-row setting and its effect on the displayed data.
    LblMaxRowsHint: TLabel;
    // Input field in which the user enters the telemetry sampling or refresh interval.
    EditInterval: TEdit;
    // Input field in which the user specifies the maximum number of rows to retain or display.
    EditMaxRows: TEdit;
    // Skia-styled button used to confirm the entered settings and close the dialog successfully.
    BtnApply: TSkButton;
    // Skia-styled button used to dismiss the dialog without applying the edited values.
    BtnCancel: TSkButton;
    // Configures input restrictions when the form is created.
    procedure FormCreate(Sender: TObject);
    // Applies the runtime title-bar appearance when the dialog is shown.
    procedure FormShow(Sender: TObject);
  public
    // Displays the settings dialog, validates the edited values, and copies them back to the caller
    // only when the user confirms the dialog. The var parameters allow the caller's settings to be updated.
    class function Execute(
      AOwner: TComponent;
      var AInterval: Integer;
      var AMaxRows: Integer): Boolean; static;
  end;

implementation

{$R *.dfm}

procedure TSettingsDialog.FormCreate(Sender: TObject);
begin
  // Restrict the interval edit box to numeric input, preventing non-numeric characters
  // from being entered through normal keyboard interaction.
  EditInterval.NumbersOnly := True;

  // Apply the same numeric-input restriction to the maximum-row edit box.
  // Range validation is performed later by Execute, after the user confirms the dialog.
  EditMaxRows.NumbersOnly := True;
end;


class function TSettingsDialog.Execute(
  AOwner: TComponent;
  var AInterval: Integer;
  var AMaxRows: Integer): Boolean;
var
  // Local form instance. It owns the edit controls and is destroyed before Execute returns.
  Dialog: TSettingsDialog;
  // Temporary validated interval; keeping it local prevents caller settings from changing
  // until the user accepts the dialog.
  NewInterval: Integer;
  // Temporary validated row limit, committed to the caller only after successful confirmation.
  NewMaxRows: Integer;
begin
  // Default to cancellation. This also covers any path that exits before the user confirms.
  Result := False;

  // Create the dialog using the supplied owner so its lifetime is associated with the caller's component.
  Dialog := TSettingsDialog.Create(AOwner);
  try
    // Populate the edit controls with the current values so the user can review or modify them.
    Dialog.EditInterval.Text := IntToStr(AInterval);
    Dialog.EditMaxRows.Text := IntToStr(AMaxRows);

    // Give keyboard focus to the interval field when the modal dialog first becomes active.
    Dialog.ActiveControl := Dialog.EditInterval;

    // ShowModal blocks the caller until the dialog is closed. Any result other than mrOk
    // means the user did not confirm the changes, so leave the original values untouched.
    if Dialog.ShowModal <> mrOk then
      Exit;

    // Convert the trimmed interval text to an integer. If conversion fails, retain the
    // original interval as a safe fallback instead of raising a conversion exception.
    NewInterval := StrToIntDef(
      Trim(Dialog.EditInterval.Text), AInterval);

    // Convert the maximum-row text in the same way, falling back to its original value
    // when the entered text cannot be parsed as an integer.
    NewMaxRows := StrToIntDef(
      Trim(Dialog.EditMaxRows.Text), AMaxRows);

    // Clamp the interval to the supported range: values below 500 become 500,
    // and values above 10000 become 10000. This keeps the setting within expected limits.
    NewInterval := EnsureRange(NewInterval, 500, 10000);

    // Restrict the row limit to the supported range of 20 through 1000 rows.
    // EnsureRange prevents values outside this interval from reaching the caller.
    NewMaxRows := EnsureRange(NewMaxRows, 20, 1000);

    // Commit both validated values only after the user has accepted the dialog.
    // Because the parameters are declared as var, these assignments update the caller's variables.
    AInterval := NewInterval;
    AMaxRows := NewMaxRows;

    // Report success to the caller; the settings were accepted and copied back.
    Result := True;
  finally
    // Always release the dialog and its owned controls, including when conversion or other
    // code raises an exception or when the user cancels the modal dialog.
    Dialog.Free;
  end;
end;

procedure TSettingsDialog.FormShow(Sender: TObject);
begin
  // Avoid changing the operating-system title bar while the form is being displayed
  // inside the IDE designer. Apply the dark title-bar treatment only to a running application.
  if not (csDesigning in ComponentState) then
    // Pass this form to the theme helper so the native window title bar matches the application's dark UI.
    ApplyDarkTitleBar(Self);
end;


end.

