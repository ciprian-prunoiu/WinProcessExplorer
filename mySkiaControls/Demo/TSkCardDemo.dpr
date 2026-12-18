program TSkCardDemo;

uses
  Vcl.Forms,
  TSkCardDemo.Main in 'TSkCardDemo.Main.pas' {DemoForm};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'TSkCard Demo';
  Application.CreateForm(TDemoForm, DemoForm);
  Application.Run;
end.