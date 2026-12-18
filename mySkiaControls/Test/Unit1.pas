unit Unit1;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, System.Skia, Vcl.Skia,
  mySkiaControls.Card, mySkiaControls.Chart,
  mySkiaControls.ProgressBarStatus, mySkiaControls.DataGrid,
  mySkiaControls.Button;

type
  TForm1 = class(TForm)
    SkCard1: TSkCard;
    SkProgressBarStatus1: TSkProgressBarStatus;
    SkChart1: TSkChart;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

end.
