object SettingsDialog: TSettingsDialog
  Left = 0
  Top = 0
  ActiveControl = BtnCancel
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Settings'
  ClientHeight = 316
  ClientWidth = 460
  Color = 2826009
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWhite
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  Position = poOwnerFormCenter
  OnCreate = FormCreate
  OnShow = FormShow
  TextHeight = 17
  object LblInterval: TLabel
    Left = 28
    Top = 119
    Width = 90
    Height = 17
    Caption = 'Refresh interval'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWhite
    Font.Height = -13
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    Transparent = True
  end
  object LblIntervalHint: TLabel
    Left = 28
    Top = 146
    Width = 140
    Height = 15
    Caption = 'Milliseconds  |  500 - 10000'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = 9273229
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    Transparent = True
  end
  object LblMaxRows: TLabel
    Left = 28
    Top = 190
    Width = 139
    Height = 17
    Caption = 'Maximum process rows'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWhite
    Font.Height = -13
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    Transparent = True
  end
  object LblMaxRowsHint: TLabel
    Left = 28
    Top = 217
    Width = 166
    Height = 15
    Caption = 'Visible process limit  |  20 - 1000'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = 9273229
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    Transparent = True
  end
  object CardHeader: TSkCard
    Left = 20
    Top = 18
    Width = 412
    Height = 71
    Title = 'Settings'
    Value = '32.5%'
    ShowValue = False
    Subtitle = 'Configure monitoring and process list'
    TrendText = #8593' +2.1%'
    TrendColor = xFF38BDF8
    ShowTrend = False
    AccentColor = xFF38BDF8
    AccentWidth = 4.000000000000000000
    BackgroundColor = xFF232936
    BorderColor = xFF343D50
    CornerRadius = 12.000000000000000000
    BorderWidth = 1.000000000000000000
    TitleFontSize = 15.000000000000000000
    ValueFontSize = 26.000000000000000000
    SubtitleFontSize = 11.000000000000000000
    Icon = sciDatabase
    IconColor = xFF38BDF8
    AutoIconColor = False
    IconBackgroundRadius = 8.000000000000000000
    IconSize = 36.000000000000000000
    ShowIcon = False
    ShowSparkLine = False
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
    SparklineColor = claRed
  end
  object EditInterval: TEdit
    Left = 290
    Top = 112
    Width = 142
    Height = 26
    Alignment = taRightJustify
    Color = 3544611
    Ctl3D = False
    Font.Charset = DEFAULT_CHARSET
    Font.Color = 15201256
    Font.Height = -15
    Font.Name = 'Segoe UI'
    Font.Style = []
    NumbersOnly = True
    ParentCtl3D = False
    ParentFont = False
    TabOrder = 1
    Text = '1500'
  end
  object EditMaxRows: TEdit
    Left = 290
    Top = 183
    Width = 142
    Height = 26
    Alignment = taRightJustify
    Color = 3544611
    Ctl3D = False
    Font.Charset = DEFAULT_CHARSET
    Font.Color = 15201256
    Font.Height = -15
    Font.Name = 'Segoe UI'
    Font.Style = []
    NumbersOnly = True
    ParentCtl3D = False
    ParentFont = False
    TabOrder = 2
    Text = '2048'
  end
  object BtnCancel: TSkButton
    Left = 164
    Top = 258
    Width = 124
    Height = 40
    Caption = 'Cancel'
    TabOrder = 3
    ButtonStyle = bsSecondary
    IconKind = bikClose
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
    ModalResult = 2
    Cancel = True
  end
  object BtnApply: TSkButton
    Left = 304
    Top = 258
    Width = 128
    Height = 40
    Caption = 'Apply'
    TabOrder = 4
    IconKind = bikCheck
    IconSize = 17.000000000000000000
    IconSpacing = 10.000000000000000000
    CornerRadius = 10.000000000000000000
    BorderWidth = 1.200000047683716000
    FontSize = 13.500000000000000000
    ModalResult = 1
    Default = True
  end
end
