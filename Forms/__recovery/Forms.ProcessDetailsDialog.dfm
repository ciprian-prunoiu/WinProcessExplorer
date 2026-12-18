object ProcessDetailsDialog: TProcessDetailsDialog
  Left = 0
  Top = 0
  ActiveControl = BtnClose
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Process details'
  ClientHeight = 520
  ClientWidth = 760
  Color = 1973790
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWhite
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  OnShow = FormShow
  TextHeight = 17
  object PnlContent: TPanel
    Left = 0
    Top = 0
    Width = 760
    Height = 480
    Align = alClient
    BevelOuter = bvNone
    Color = 2631720
    ParentBackground = False
    TabOrder = 0
    object MemoDetails: TMemo
      Left = 0
      Top = 0
      Width = 760
      Height = 480
      Align = alClient
      BorderStyle = bsNone
      Color = 2631720
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 15790320
      Font.Height = -13
      Font.Name = 'Consolas'
      Font.Style = []
      ParentFont = False
      ReadOnly = True
      TabOrder = 0
      WordWrap = False
    end
  end
  object PnlButtons: TPanel
    Left = 0
    Top = 480
    Width = 760
    Height = 40
    Align = alBottom
    BevelOuter = bvNone
    Color = 1973790
    ParentBackground = False
    TabOrder = 1
    object BtnClose: TSkButton
      Left = 608
      Top = 0
      Width = 120
      Height = 36
      Caption = 'Close'
      TabOrder = 0
      IconKind = bikClose
      IconSize = 17.000000000000000000
      IconSpacing = 10.000000000000000000
      CornerRadius = 10.000000000000000000
      BorderWidth = 1.200000047683716000
      FontSize = 13.500000000000000000
      ModalResult = 1
      Default = True
    end
  end
end
