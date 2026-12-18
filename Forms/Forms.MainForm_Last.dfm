object MainForm: TMainForm
  Left = 0
  Top = 0
  ActiveControl = BtnTerminate
  Caption = 'Skia4Delphi System Monitor'
  ClientHeight = 825
  ClientWidth = 1160
  Color = clBlack
  DoubleBuffered = True
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnResize = FormResize
  OnShow = FormShow
  TextHeight = 15
  object SkPaintBoxMain: TSkPaintBox
    Left = 0
    Top = 0
    Width = 1160
    Height = 825
    Align = alClient
    ExplicitLeft = -8
    ExplicitTop = -16
    ExplicitWidth = 1344
    ExplicitHeight = 801
  end
  object BrandBox: TSkPaintBox
    Left = 878
    Top = 728
    Width = 254
    Height = 89
    OnDraw = BrandBoxDraw
  end
  object CardCpu: TSkCard
    Left = 8
    Top = 8
    Width = 272
    Height = 122
    Title = 'CPU Usage'
    Value = '32.5%'
    TrendText = '0.0%'
    TrendColor = xFF94A3B8
    ShowTrend = False
    AccentWidth = 4.000000000000000000
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TitleFontSize = 12.000000000000000000
    ValueFontSize = 26.000000000000000000
    SubtitleFontSize = 11.000000000000000000
    Icon = sciCPU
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
  object CardMem: TSkCard
    Left = 290
    Top = 8
    Width = 272
    Height = 122
    Title = 'Memory Usage'
    Value = '68.4%'
    TrendText = '0.0%'
    TrendColor = xFF94A3B8
    ShowTrend = False
    AccentColor = xFF22C55E
    AccentWidth = 4.000000000000000000
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TitleFontSize = 12.000000000000000000
    ValueFontSize = 26.000000000000000000
    SubtitleFontSize = 11.000000000000000000
    Icon = sciMemory
    IconColor = xFF22C55E
    AutoIconColor = False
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
    SparklineColor = xFF22C55E
  end
  object CardDisk: TSkCard
    Left = 572
    Top = 8
    Width = 272
    Height = 122
    Title = 'Disk Activity'
    Value = '142 MB/s'
    TrendText = '0.0%'
    TrendColor = xFF94A3B8
    ShowTrend = False
    AccentColor = xFFF59E0B
    AccentWidth = 4.000000000000000000
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TitleFontSize = 12.000000000000000000
    ValueFontSize = 26.000000000000000000
    SubtitleFontSize = 11.000000000000000000
    Icon = sciDisk
    IconColor = xFFF59E0B
    AutoIconColor = False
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
    SparklineColor = xFFF59E0B
  end
  object CardNet: TSkCard
    Left = 854
    Top = 8
    Width = 278
    Height = 122
    Title = 'Network'
    Value = '84.2 MB/s'
    TrendText = '0.0%'
    TrendColor = xFF94A3B8
    ShowTrend = False
    AccentColor = claBlueviolet
    AccentWidth = 4.000000000000000000
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TitleFontSize = 12.000000000000000000
    ValueFontSize = 26.000000000000000000
    SubtitleFontSize = 11.000000000000000000
    Icon = sciNetwork
    IconColor = claBlueviolet
    AutoIconColor = False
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
    SparklineColor = claBlueviolet
  end
  object Chart: TSkChart
    Left = 8
    Top = 146
    Width = 558
    Height = 251
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    SmoothTension = 0.850000023841857900
    AutoPreviewByRange = False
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
        Metric = csmDiskMBs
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
      end
      item
        Title = 'Network'
        Color = claBlueviolet
        LineWidth = 2.400000095367432000
        Metric = csmNetworkMBs
        Points = <
          item
            Value = 5.000000000000000000
          end
          item
            Value = 15.000000000000000000
          end
          item
            Value = 17.000000000000000000
          end
          item
            Value = 13.000000000000000000
          end
          item
            Value = 27.000000000000000000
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
    OnQueryMetricValue = ChartQueryMetricValue
  end
  object ProgCpu: TSkProgressBarStatus
    Left = 572
    Top = 146
    Width = 560
    Height = 78
    Title = 'CPU Load'
    Subtitle = '8 Cores - 3.80 GHz'
    StatusFormat = '%.0f%s'
    ValueSuffix = '%'
    MaxValue = 100.000000000000000000
    Value = 64.000000000000000000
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
  object ProgMem: TSkProgressBarStatus
    Left = 572
    Top = 232
    Width = 560
    Height = 78
    FillGradientStart = xFF22C55E
    Title = 'Memory Allocation'
    Subtitle = '10.9 / 16.0 GB DDR4'
    StatusFormat = '%.0f%s'
    ValueSuffix = '%'
    MaxValue = 100.000000000000000000
    Value = 68.000000000000000000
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
  object ProgDisk: TSkProgressBarStatus
    Left = 572
    Top = 318
    Width = 560
    Height = 79
    FillGradientStart = xFFF59E0B
    Title = 'Disk Active Time'
    Subtitle = '0.4 ms avg latency'
    StatusFormat = '%.0f%s'
    ValueSuffix = '%'
    MaxValue = 100.000000000000000000
    Value = 28.000000000000000000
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
  object Grid: TSkDataGrid
    Left = 8
    Top = 413
    Width = 856
    Height = 304
    Columns = <
      item
        Caption = 'Name'
        Width = 230.000000000000000000
        MinWidth = 48.000000000000000000
        Kind = gckIconText
        HeatmapMaxValue = 100.000000000000000000
        Actions = <>
      end
      item
        Caption = 'PID'
        Width = 75.000000000000000000
        MinWidth = 48.000000000000000000
        Alignment = gaRight
        HeatmapMaxValue = 100.000000000000000000
        Actions = <>
      end
      item
        Caption = 'CPU'
        Width = 90.000000000000000000
        MinWidth = 48.000000000000000000
        Alignment = gaRight
        HeatmapEnabled = True
        HeatmapMaxValue = 100.000000000000000000
        HeatmapAlpha = 85
        Actions = <>
      end
      item
        Caption = 'Memory'
        Width = 115.000000000000000000
        MinWidth = 48.000000000000000000
        Alignment = gaRight
        HeatmapEnabled = True
        HeatmapMinValue = 10.000000000000000000
        HeatmapMaxValue = 600.000000000000000000
        HeatmapLowColor = xFF1E3A8A
        HeatmapHighColor = xFFD97706
        HeatmapAlpha = 80
        Actions = <>
      end
      item
        Caption = 'Threads'
        Width = 85.000000000000000000
        MinWidth = 48.000000000000000000
        Alignment = gaRight
        HeatmapMaxValue = 100.000000000000000000
        Actions = <>
      end
      item
        Caption = 'User'
        Width = 115.000000000000000000
        MinWidth = 48.000000000000000000
        HeatmapMaxValue = 100.000000000000000000
        Actions = <>
      end
      item
        Caption = 'Status'
        Width = 110.000000000000000000
        MinWidth = 48.000000000000000000
        Kind = gckStatusDot
        HeatmapMaxValue = 100.000000000000000000
        Actions = <>
      end>
    Rows = <>
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TreeIndentWidth = 18.000000000000000000
    HeaderHeight = 36.000000000000000000
    RowHeight = 38.000000000000000000
    HeaderFontSize = 11.500000000000000000
    CellFontSize = 12.000000000000000000
    SubTextFontSize = 10.000000000000000000
  end
  object BtnRefresh: TSkButton
    Left = 878
    Top = 413
    Width = 254
    Height = 68
    OnClick = BtnRefreshClick
    Caption = 'Refresh'
    TabOrder = 9
    IconSize = 17.000000000000000000
    IconSpacing = 10.000000000000000000
    CornerRadius = 10.000000000000000000
    BorderWidth = 1.200000047683716000
    FontSize = 13.500000000000000000
  end
  object BtnSettings: TSkButton
    Left = 878
    Top = 491
    Width = 254
    Height = 68
    OnClick = BtnSettingsClick
    Caption = 'Settings'
    TabOrder = 10
    ButtonStyle = bsSecondary
    IconKind = bikSettings
    IconSize = 17.000000000000000000
    IconSpacing = 10.000000000000000000
    IconColor = xFF94A3B8
    BackgroundColor = xFF232936
    HoverColor = xFF2C3444
    PressedColor = xFF1B202B
    DisabledColor = xFF171C26
    BorderColor = xFF343D50
    HoverBorderColor = xFF475569
    TextColor = xFFE2E8F0
    CornerRadius = 10.000000000000000000
    BorderWidth = 1.200000047683716000
    FontSize = 13.500000000000000000
  end
  object BtnDetails: TSkButton
    Left = 878
    Top = 569
    Width = 254
    Height = 68
    OnClick = BtnDetailsClick
    Caption = 'Details'
    TabOrder = 11
    ButtonStyle = bsSecondary
    IconKind = bikDetails
    IconSize = 17.000000000000000000
    IconSpacing = 10.000000000000000000
    IconColor = xFF94A3B8
    BackgroundColor = xFF232936
    HoverColor = xFF2C3444
    PressedColor = xFF1B202B
    DisabledColor = xFF171C26
    BorderColor = xFF343D50
    HoverBorderColor = xFF475569
    TextColor = xFFE2E8F0
    CornerRadius = 10.000000000000000000
    BorderWidth = 1.200000047683716000
    FontSize = 13.500000000000000000
  end
  object BtnTerminate: TSkButton
    Left = 878
    Top = 647
    Width = 254
    Height = 69
    OnClick = BtnTerminateClick
    Caption = 'Terminate'
    TabOrder = 12
    ButtonStyle = bsDanger
    IconKind = bikStop
    IconSize = 17.000000000000000000
    IconSpacing = 10.000000000000000000
    IconColor = xFFF85149
    BackgroundColor = xFF2E1A21
    HoverColor = xFF3D212B
    PressedColor = xFF241319
    BorderColor = xFF99333D
    HoverBorderColor = xFFEF4444
    TextColor = xFFF85149
    CornerRadius = 10.000000000000000000
    BorderWidth = 1.200000047683716000
    FontSize = 13.500000000000000000
  end
  object Timer: TTimer
    Enabled = False
    Interval = 1500
    OnTimer = TimerTick
    Left = 672
    Top = 20
  end
end
