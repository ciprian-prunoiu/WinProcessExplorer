object Form1: TForm1
  Left = 0
  Top = 0
  Caption = 'Form1'
  ClientHeight = 510
  ClientWidth = 962
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  TextHeight = 15
  object SkCard1: TSkCard
    Left = 8
    Top = 382
    Width = 300
    Height = 120
    Title = 'CPU Usage'
    Value = '32.5%'
    TrendText = #8593' +2.1%'
    AccentWidth = 4.000000000000000000
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TitleFontSize = 12.000000000000000000
    ValueFontSize = 26.000000000000000000
    SubtitleFontSize = 11.000000000000000000
    Icon = sciDatabase
    IconBackgroundRadius = 8.000000000000000000
    IconSize = 36.000000000000000000
    SparklinePoints = <
      item
        Value = 28.000000000000000000
      end
      item
        Value = 31.200000762939450000
      end
      item
        Value = 29.500000000000000000
      end
      item
        Value = 34.000000000000000000
      end
      item
        Value = 32.500000000000000000
      end>
  end
  object SkProgressBarStatus1: TSkProgressBarStatus
    Left = 8
    Top = 8
    Width = 280
    Height = 78
    Title = 'CPU Load'
    Subtitle = '8 Cores '#8226' 3.80 GHz'
    StatusFormat = '%.0f%s'
    ValueSuffix = '%'
    MaxValue = 100.000000000000000000
    Value = 22.000000000000000000
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    BarHeight = 8.000000000000000000
    BarCornerRadius = 4.000000000000000000
    TitleFontSize = 12.500000000000000000
    StatusFontSize = 12.500000000000000000
    SubtitleFontSize = 11.000000000000000000
    PaddingHorizontal = 16.000000000000000000
    PaddingVertical = 12.000000000000000000
  end
  object SkChart1: TSkChart
    Left = 112
    Top = 92
    Width = 680
    Height = 270
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    SmoothTension = 0.850000023841857900
    MaxValue = 100.000000000000000000
    YAxisSuffix = '%'
    AxisFontSize = 11.000000000000000000
    LegendFontSize = 12.000000000000000000
    RangeFontSize = 11.500000000000000000
    Series = <
      item
        Title = 'CPU'
        Color = xFF2589F5
        LineWidth = 2.400000095367432000
        FillAlpha = 34
        Metric = csmCpu
        Points = <
          item
            Value = 30.000000000000000000
          end
          item
            Value = 41.000000000000000000
          end
          item
            Value = 48.000000000000000000
          end
          item
            Value = 46.500000000000000000
          end
          item
            Value = 55.000000000000000000
          end
          item
            Value = 56.500000000000000000
          end
          item
            Value = 65.000000000000000000
          end
          item
            Value = 62.000000000000000000
          end
          item
            Value = 49.000000000000000000
          end
          item
            Value = 45.000000000000000000
          end
          item
            Value = 37.000000000000000000
          end
          item
            Value = 38.000000000000000000
          end
          item
            Value = 34.500000000000000000
          end
          item
            Value = 42.000000000000000000
          end
          item
            Value = 46.500000000000000000
          end
          item
            Value = 51.000000000000000000
          end
          item
            Value = 59.000000000000000000
          end
          item
            Value = 66.500000000000000000
          end
          item
            Value = 63.000000000000000000
          end
          item
            Value = 57.500000000000000000
          end
          item
            Value = 43.000000000000000000
          end
          item
            Value = 36.500000000000000000
          end
          item
            Value = 38.000000000000000000
          end
          item
            Value = 49.500000000000000000
          end
          item
            Value = 51.000000000000000000
          end
          item
            Value = 45.000000000000000000
          end
          item
            Value = 44.500000000000000000
          end
          item
            Value = 47.000000000000000000
          end
          item
            Value = 54.000000000000000000
          end
          item
            Value = 56.000000000000000000
          end>
      end
      item
        Title = 'Memory'
        Color = xFF22C55E
        LineWidth = 2.400000095367432000
        FillAlpha = 24
        Metric = csmMemory
        Points = <
          item
            Value = 57.000000000000000000
          end
          item
            Value = 67.000000000000000000
          end
          item
            Value = 71.000000000000000000
          end
          item
            Value = 77.500000000000000000
          end
          item
            Value = 83.000000000000000000
          end
          item
            Value = 78.000000000000000000
          end
          item
            Value = 75.500000000000000000
          end
          item
            Value = 76.000000000000000000
          end
          item
            Value = 69.000000000000000000
          end
          item
            Value = 66.000000000000000000
          end
          item
            Value = 63.500000000000000000
          end
          item
            Value = 68.000000000000000000
          end
          item
            Value = 71.500000000000000000
          end
          item
            Value = 78.000000000000000000
          end
          item
            Value = 81.500000000000000000
          end
          item
            Value = 82.000000000000000000
          end
          item
            Value = 87.500000000000000000
          end
          item
            Value = 85.000000000000000000
          end
          item
            Value = 86.000000000000000000
          end
          item
            Value = 77.500000000000000000
          end
          item
            Value = 72.000000000000000000
          end
          item
            Value = 67.500000000000000000
          end
          item
            Value = 66.500000000000000000
          end
          item
            Value = 75.500000000000000000
          end
          item
            Value = 83.000000000000000000
          end
          item
            Value = 80.500000000000000000
          end
          item
            Value = 76.000000000000000000
          end
          item
            Value = 78.000000000000000000
          end
          item
            Value = 74.000000000000000000
          end
          item
            Value = 70.000000000000000000
          end>
      end
      item
        Title = 'Disk'
        Color = xFFF59E0B
        LineWidth = 2.400000095367432000
        FillAlpha = 24
        Metric = csmDiskActive
        Points = <
          item
            Value = 10.000000000000000000
          end
          item
            Value = 18.500000000000000000
          end
          item
            Value = 19.000000000000000000
          end
          item
            Value = 25.000000000000000000
          end
          item
            Value = 29.500000000000000000
          end
          item
            Value = 35.500000000000000000
          end
          item
            Value = 29.000000000000000000
          end
          item
            Value = 30.000000000000000000
          end
          item
            Value = 20.500000000000000000
          end
          item
            Value = 19.000000000000000000
          end
          item
            Value = 13.500000000000000000
          end
          item
            Value = 16.000000000000000000
          end
          item
            Value = 15.000000000000000000
          end
          item
            Value = 22.000000000000000000
          end
          item
            Value = 28.500000000000000000
          end
          item
            Value = 28.000000000000000000
          end
          item
            Value = 36.000000000000000000
          end
          item
            Value = 40.000000000000000000
          end
          item
            Value = 33.500000000000000000
          end
          item
            Value = 30.500000000000000000
          end
          item
            Value = 22.000000000000000000
          end
          item
            Value = 20.000000000000000000
          end
          item
            Value = 27.000000000000000000
          end
          item
            Value = 33.000000000000000000
          end
          item
            Value = 32.000000000000000000
          end
          item
            Value = 25.500000000000000000
          end
          item
            Value = 26.500000000000000000
          end
          item
            Value = 31.000000000000000000
          end
          item
            Value = 29.000000000000000000
          end
          item
            Value = 32.500000000000000000
          end
          item
            Value = 28.000000000000000000
          end>
      end>
    XLabels = <
      item
        Text = '10:00'
      end
      item
        Text = '10:15'
      end
      item
        Text = '10:30'
      end
      item
        Text = '10:45'
      end
      item
        Text = '11:00'
      end>
    TimeRanges = <
      item
        Caption = '1h'
      end
      item
        Caption = '6h'
      end
      item
        Caption = '24h'
      end
      item
        Caption = '7d'
      end>
  end
end
