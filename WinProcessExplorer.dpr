program WinProcessExplorer;

uses
  Vcl.Forms,
  Core.SystemMonitor in 'Core\Core.SystemMonitor.pas',
  Core.ProcessManager in 'Core\Core.ProcessManager.pas',
  Models.ProcessInfo in 'Models\Models.ProcessInfo.pas',
  Forms.MainForm in 'Forms\Forms.MainForm.pas',
  Forms.SettingsDialog in 'Forms\Forms.SettingsDialog.pas' {SettingsDialog},
  Forms.ProcessDetailsDialog in 'Forms\Forms.ProcessDetailsDialog.pas' {ProcessDetailsDialog},
  Forms.ProcessActionDialog in 'Forms\Forms.ProcessActionDialog.pas' {ProcessActionDialog},
  App.WindowTheme in 'Core\App.WindowTheme.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'WinProcessExplorer';
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
