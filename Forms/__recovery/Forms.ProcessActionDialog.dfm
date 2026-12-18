object ProcessActionDialog: TProcessActionDialog
  Left = 0
  Top = 0
  ActiveControl = BtnSecondary
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Process action'
  ClientHeight = 247
  ClientWidth = 521
  Color = 2826009
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWhite
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  Position = poOwnerFormCenter
  OnShow = FormShow
  TextHeight = 17
  object LblMessage: TLabel
    Left = 20
    Top = 98
    Width = 480
    Height = 78
    AutoSize = False
    Caption = 'Message'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWhite
    Font.Height = -13
    Font.Name = 'Segoe UI'
    Font.Style = []
    ParentFont = False
    Transparent = True
    WordWrap = True
  end
  object CardHeader: TSkCard
    Left = 20
    Top = 18
    Width = 480
    Height = 63
    Title = 'Process action'
    Value = '0'
    ShowValue = False
    Subtitle = 'WinProcessExplorer'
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
  end
  object BtnSecondary: TSkButton
    Left = 220
    Top = 190
    Width = 128
    Height = 40
    Caption = 'Cancel'
    TabOrder = 0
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
  end
  object BtnPrimary: TSkButton
    Left = 372
    Top = 190
    Width = 128
    Height = 40
    Caption = 'Close'
    TabOrder = 1
    IconSize = 17.000000000000000000
    IconSpacing = 10.000000000000000000
    CornerRadius = 10.000000000000000000
    BorderWidth = 1.200000047683716000
    FontSize = 13.500000000000000000
    ModalResult = 1
    Default = True
  end
end
