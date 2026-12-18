unit mySkiaControls.DataGrid;

interface

uses
  Winapi.Messages,
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Math,
  System.Generics.Collections,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Skia,
  System.Skia,
  mySkiaControls.Types;

type
  TSkGridAlignment = (gaLeft, gaCenter, gaRight);

  TSkGridColumnKind = (
    // Renders a single primary text value.
    gckText,
    // Renders a built-in icon followed by primary text.
    gckIconText,
    // Renders primary text with optional secondary text beneath it.
    gckTwoLine,
    // Renders a colored status indicator followed by text.
    gckStatusDot,
    // Renders the cell text inside a centered rounded badge.
    gckBadge,
    // Renders an interactive checked/unchecked box.
    gckCheckbox,
    // Renders the configured action buttons in the cell.
    gckActions
  );

  TSkGridIconKind = (
    // Indicates that no built-in icon is assigned.
    gikNone,
    // Draws the built-in application icon.
    gikApp,
    // Draws the built-in folder icon.
    gikFolder,
    // Draws the built-in system icon.
    gikSystem,
    // Draws the built-in file icon.
    gikFile,
    // Draws the built-in user icon.
    gikUser,
    // Draws the built-in shield icon.
    gikShield
  );

  // Indicates whether the header displays no sort marker, an ascending marker, or a descending marker.
  TSkGridSortDirection = (gsdNone, gsdAscending, gsdDescending);

  TSkGridActionItem = class(TCollectionItem)
  private
    // Stores the text displayed in the column header or action button.
    FCaption: string;
    // Defines the foreground color used for the action caption.
    FColor: TAlphaColor;
    // Stores the background fill color used by this action item or by the grid surface.
    FBackgroundColor: TAlphaColor;
    // Provides an application-defined integer value for identifying or associating this action item.
    FTag: NativeInt;
    procedure SetCaption(const Value: string);
    procedure SetColor(const Value: TAlphaColor);
    procedure SetBackgroundColor(const Value: TAlphaColor);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
  published
    // Caption text displayed for this item in its owning collection.
    property Caption: string read FCaption write SetCaption;
    // Foreground color used to draw the action caption.
    property Color: TAlphaColor read FColor write SetColor default $FFE2E8F0;
    // Background fill color drawn behind this action item caption.
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default $FF242C3D;
    // Application-defined integer metadata used by the owning application to identify or associate this item.
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TSkGridActions = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkGridActionItem;
    procedure SetItem(Index: Integer; const Value: TSkGridActionItem);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkGridActionItem;
    property Items[Index: Integer]: TSkGridActionItem read GetItem write SetItem; default;
  end;

  TSkGridColumn = class(TCollectionItem)
  private
    // Stores the text displayed in the column header or action button.
    FCaption: string;
    // Stores the preferred width of the column before the grid applies its available-width scaling.
    FWidth: Single;
    // Sets the lower width limit used when calculating the final column width.
    FMinWidth: Single;
    // Determines the horizontal alignment of text within cells in this column.
    FAlignment: TSkGridAlignment;
    // Selects the cell renderer, such as plain text, two-line text, status dot, badge, checkbox, or action buttons.
    FKind: TSkGridColumnKind;
    // Provides the default foreground color for the main cell text; a row can override it for an individual cell.
    FTextColor: TAlphaColor;
    // Sets the color used for secondary text in two-line cells.
    FSubTextColor: TAlphaColor;
    // Supplies the status indicator color when a row has not assigned a cell-specific color.
    FDefaultDotColor: TAlphaColor;
    // Defines the background color of badge-style cells.
    FBadgeBgColor: TAlphaColor;
    // Defines the text color drawn inside badge-style cells.
    FBadgeTextColor: TAlphaColor;
    // Enables the per-cell heatmap background for this column.
    FHeatmapEnabled: Boolean;
    // Defines the numeric value mapped to the low end of the heatmap color range.
    FHeatmapMinValue: Single;
    // Defines the numeric value mapped to the high end of the heatmap color range.
    FHeatmapMaxValue: Single;
    // Provides the heatmap color used at the minimum value.
    FHeatmapLowColor: TAlphaColor;
    // Provides the heatmap color used at the maximum value.
    FHeatmapHighColor: TAlphaColor;
    // Controls the opacity of the heatmap overlay independently of its RGB color.
    FHeatmapAlpha: Byte;
    // Owns the list of action buttons rendered in cells whose column kind is gckActions.
    FActions: TSkGridActions;

    procedure SetCaption(const Value: string);
    procedure SetWidth(const Value: Single);
    procedure SetMinWidth(const Value: Single);
    procedure SetAlignment(const Value: TSkGridAlignment);
    procedure SetKind(const Value: TSkGridColumnKind);
    procedure SetTextColor(const Value: TAlphaColor);
    procedure SetSubTextColor(const Value: TAlphaColor);
    procedure SetDefaultDotColor(const Value: TAlphaColor);
    procedure SetBadgeBgColor(const Value: TAlphaColor);
    procedure SetBadgeTextColor(const Value: TAlphaColor);
    procedure SetHeatmapEnabled(const Value: Boolean);
    procedure SetHeatmapMinValue(const Value: Single);
    procedure SetHeatmapMaxValue(const Value: Single);
    procedure SetHeatmapLowColor(const Value: TAlphaColor);
    procedure SetHeatmapHighColor(const Value: TAlphaColor);
    procedure SetHeatmapAlpha(const Value: Byte);
    procedure SetActions(const Value: TSkGridActions);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    // Caption text displayed for this item in its owning collection.
    property Caption: string read FCaption write SetCaption;
    // Preferred column width used by the layout calculation.
    property Width: Single read FWidth write SetWidth;
    // Minimum permitted column width, preventing the layout from shrinking the column below its configured limit.
    property MinWidth: Single read FMinWidth write SetMinWidth;
    // Horizontal alignment applied to the content rendered in this column.
    property Alignment: TSkGridAlignment read FAlignment write SetAlignment default gaLeft;
    // Chooses the visual and interactive cell layout used by this column.
    property Kind: TSkGridColumnKind read FKind write SetKind default gckText;
    // Default color for the primary text in cells of this column.
    property TextColor: TAlphaColor read FTextColor write SetTextColor default $FFE2E8F0;
    // Color used for secondary text in two-line cells.
    property SubTextColor: TAlphaColor read FSubTextColor write SetSubTextColor default $FF94A3B8;
    // Default color of a status dot when no row-specific cell color is assigned.
    property DefaultDotColor: TAlphaColor read FDefaultDotColor write SetDefaultDotColor default $FF22C55E;
    // Background color used by badge-style cells.
    property BadgeBgColor: TAlphaColor read FBadgeBgColor write SetBadgeBgColor default $FF1E3A8A;
    // Foreground color used for the text inside badges.
    property BadgeTextColor: TAlphaColor read FBadgeTextColor write SetBadgeTextColor default $FF93C5FD;
    // Turns numeric heatmap coloring on or off for this column.
    property HeatmapEnabled: Boolean read FHeatmapEnabled write SetHeatmapEnabled default False;
    // Lower numeric boundary of the heatmap mapping range.
    property HeatmapMinValue: Single read FHeatmapMinValue write SetHeatmapMinValue;
    // Upper numeric boundary of the heatmap mapping range.
    property HeatmapMaxValue: Single read FHeatmapMaxValue write SetHeatmapMaxValue;
    // Color assigned to values at or below the low end of the heatmap range.
    property HeatmapLowColor: TAlphaColor read FHeatmapLowColor write SetHeatmapLowColor default $FF0F766E;
    // Color assigned to values at or above the high end of the heatmap range.
    property HeatmapHighColor: TAlphaColor read FHeatmapHighColor write SetHeatmapHighColor default $FFDC2626;
    // Opacity applied to the generated heatmap color.
    property HeatmapAlpha: Byte read FHeatmapAlpha write SetHeatmapAlpha default 70;
    // Collection of action buttons displayed in cells when Kind is gckActions.
    property Actions: TSkGridActions read FActions write SetActions;
  end;

  TSkGridColumns = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkGridColumn;
    procedure SetItem(Index: Integer; const Value: TSkGridColumn);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkGridColumn;
    property Items[Index: Integer]: TSkGridColumn read GetItem write SetItem; default;
  end;

  TSkGridRow = class(TCollectionItem)
  private
    // Stores the index of the parent row; -1 identifies a top-level row.
    FParentIndex: Integer;
    // Controls whether child rows of this row are included in the visible-row list.
    FExpanded: Boolean;
    // Stores the checked state displayed by a checkbox column.
    FChecked: Boolean;
    // Stores whether this row is marked as selected.
    FSelected: Boolean;
    // Stores an optional row-specific background color.
    FRowBgColor: TAlphaColor;
    // Distinguishes an explicitly assigned row background from the grid default, so the custom color is only drawn when requested.
    FHasCustomBgColor: Boolean;
    // Provides an application-defined integer value for identifying or associating this action item.
    FTag: NativeInt;
    // Stores the primary text value for each column in this row.
    FCells: TArray<string>;
    // Stores optional secondary text values used by two-line cell rendering.
    FSubTexts: TArray<string>;
    // Stores optional per-cell text or indicator colors; zero means that the column default should be used.
    FCellColors: TArray<TAlphaColor>;
    // Stores numeric values used to calculate heatmap colors for individual cells.
    FCellHeatValues: TArray<Single>;
    // Tracks whether a heatmap value has actually been assigned, since zero is a valid numeric value.
    FHasCellHeatValue: TArray<Boolean>;
    // Stores the built-in icon kind associated with each cell.
    FCellIconKinds: TArray<TSkGridIconKind>;
    // Stores optional Skia images for cells that display extracted or externally supplied icons.
    FCellImages: TArray<ISkImage>;

    procedure SetParentIndex(const Value: Integer);
    procedure SetExpanded(const Value: Boolean);
    procedure SetChecked(const Value: Boolean);
    procedure SetSelected(const Value: Boolean);
    procedure SetRowBgColor(const Value: TAlphaColor);
    procedure SetHasCustomBgColor(const Value: Boolean);
    procedure EnsureCellCapacity(const ACount: Integer);
    function GetCell(ACol: Integer): string;
    procedure SetCell(ACol: Integer; const AValue: string);
    function GetSubText(ACol: Integer): string;
    procedure SetSubText(ACol: Integer; const AValue: string);
    function GetCellCount: Integer;
    procedure NotifyChange;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;

    // Assigns a cell value and optional secondary text, color, and icon.
    procedure SetCellText(ACol: Integer; const AText: string;
      const ASubText: string = ''; AColor: TAlphaColor = 0;
      AIconKind: TSkGridIconKind = gikNone);
    // Assigns the numeric value used by the column heatmap.
    procedure SetCellHeatValue(ACol: Integer; AHeatValue: Single);
    // Removes the heatmap value from a cell.
    procedure ClearCellHeatValue(ACol: Integer);
    // Reads a cell heatmap value and reports whether one is assigned.
    function GetCellHeatValue(ACol: Integer; out AHeatVal: Single): Boolean;
    // Returns the cell-specific color or a supplied default.
    function GetCellColor(ACol: Integer; ADefault: TAlphaColor): TAlphaColor;
    // Returns the built-in icon kind assigned to a cell.
    function GetCellIconKind(ACol: Integer): TSkGridIconKind;
    // Sets optional color and icon metadata for a cell.
    procedure SetCellStyle(ACol: Integer; AColor: TAlphaColor = 0; AIconKind: TSkGridIconKind = gikNone);

    // Real image support (extracted executable icons).
    // Assigns an externally supplied Skia image to a cell.
    procedure SetCellImage(ACol: Integer; AImage: ISkImage);
    // Returns the image assigned to a cell.
    function GetCellImage(ACol: Integer): ISkImage;

    // Silent variants (no notification, used during in-place refresh).
    // Updates text and style without triggering a grid notification.
    procedure SetCellTextSilent(ACol: Integer; const AText, ASubText: string;
      AColor: TAlphaColor = 0; AIconKind: TSkGridIconKind = gikNone);
    // Updates heatmap data without triggering a grid notification.
    procedure SetCellHeatValueSilent(ACol: Integer; AHeatValue: Single);
    // Clears row content and cell metadata without triggering notifications.
    procedure ResetAllSilent;

    // Bulk update (no notification).
    // Updates a predefined set of row values and CPU/memory heatmap data in one batch.
    procedure UpdateCells(const AValues: array of string;
      const AHeatCpu, AHeatMem: Single; const ANameColor: TAlphaColor;
      const AIconKind: TSkGridIconKind);
    // Updates a row in one batch and also supplies the first-cell image.
    procedure UpdateCellsEx(const AValues: array of string;
      const AHeatCpu, AHeatMem: Single; const ANameColor: TAlphaColor;
      const AIconKind: TSkGridIconKind; const AImage: ISkImage);

    // Gets or sets the primary text value at the specified column index; assigning a value can trigger a grid refresh.
    property Cell[ACol: Integer]: string read GetCell write SetCell;
    // Gets or sets the secondary text value at the specified column index.
    property SubText[ACol: Integer]: string read GetSubText write SetSubText;
    // Number of allocated cell slots in this row, including empty cells.
    property CellCount: Integer read GetCellCount;
  published
    // Index of the parent row, or -1 when the row belongs to the top level.
    property ParentIndex: Integer read FParentIndex write SetParentIndex default -1;
    // Controls whether descendants of this row are included in the visible tree.
    property Expanded: Boolean read FExpanded write SetExpanded default True;
    // Current checked state used by checkbox-style columns.
    property Checked: Boolean read FChecked write SetChecked default False;
    // Indicates whether this row is selected and should receive the selected-row appearance.
    property Selected: Boolean read FSelected write SetSelected default False;
    // Custom background color for this row; assigning it also marks the row as having a custom color.
    property RowBgColor: TAlphaColor read FRowBgColor write SetRowBgColor default $FF1A2234;
    // Indicates whether RowBgColor should override the normal grid, hover, or selection background.
    property HasCustomBgColor: Boolean read FHasCustomBgColor write SetHasCustomBgColor default False;
    // Application-defined integer metadata used by the owning application to identify or associate this item.
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TSkGridRows = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TSkGridRow;
    procedure SetItem(Index: Integer; const Value: TSkGridRow);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TSkGridRow;
    // Removes rows beyond the requested collection size.
    procedure TrimTo(ACount: Integer);
    property Items[Index: Integer]: TSkGridRow read GetItem write SetItem; default;
  end;

  TSkVisibleRowEntry = record
    // Index of the source row in the complete row collection.
    RowIndex: Integer;
    // Number of parent levels between this row and the top-level rows.
    Depth: Integer;
    // Indicates whether this row has child rows and therefore needs an expand/collapse control.
    HasChildren: Boolean;
    // Screen rectangle occupied by the visible row; used for drawing and row hit-testing.
    RowRect: TRectF;
    // Screen rectangle reserved for the tree expand/collapse control.
    ExpandRect: TRectF;
    // Screen rectangle reserved for a checkbox control.
    CheckRect: TRectF;
  end;

  // Callback raised when a row is selected; provides the row index and row object.
  TSkGridRowSelectEvent = procedure(Sender: TObject; ARowIndex: Integer;
    ARow: TSkGridRow) of object;
  // Callback raised when a row checkbox changes; provides the new checked state.
  TSkGridRowCheckEvent = procedure(Sender: TObject; ARowIndex: Integer;
    AChecked: Boolean) of object;
  // Callback raised for an action button; identifies the row, column, action index, and caption.
  TSkGridActionClickEvent = procedure(Sender: TObject; ARowIndex, AColIndex,
    AActionIndex: Integer; const ACaption: string) of object;
  // Callback raised when a column header requests a sort direction.
  TSkGridColumnSortEvent = procedure(Sender: TObject; AColumnIndex: Integer;
    ADirection: TSkGridSortDirection) of object;

  TSkDataGrid = class(TSkCustomWinControl)
  private
    // Stores the background fill color used by this action item or by the grid surface.
    FBackgroundColor: TAlphaColor;
    // Stores the fill color used for the column-header area, visually separating captions from data rows.
    FHeaderBackgroundColor: TAlphaColor;
    // Stores the foreground color used to draw column captions.
    FHeaderTextColor: TAlphaColor;
    // Stores the color used for the optional outer rounded border.
    FBorderColor: TAlphaColor;
    // Stores the color used for horizontal row separators and the separator below the header.
    FRowLineColor: TAlphaColor;
    // Stores the background color applied to the row currently under the mouse pointer.
    FRowHoverColor: TAlphaColor;
    // Stores the background color applied to the selected row.
    FRowSelectedColor: TAlphaColor;
    // Stores the color of vertical and horizontal hierarchy guide lines in the tree column.
    FTreeLineColor: TAlphaColor;
    // Stores the fill color used to draw the vertical scrollbar thumb.
    FScrollThumbColor: TAlphaColor;

    // Stores the radius of the rounded outer grid shape and its clipping boundary.
    FCornerRadius: Single;
    // Stores the thickness of the outer border when border drawing is enabled.
    FBorderWidth: Single;
    // Controls whether the outer rounded outline is drawn.
    FShowBorder: Boolean;
    // Controls whether horizontal separators are drawn between rows and below the header.
    FShowGridLines: Boolean;
    // Controls whether the grid reserves space for and renders the column header.
    FShowHeader: Boolean;
    // Enables hierarchical row visibility, indentation, and expand/collapse controls.
    FTreeEnabled: Boolean;
    // Identifies the column that hosts the hierarchy indentation and expand/collapse controls.
    FTreeColumnIndex: Integer;
    // Stores the horizontal indentation increment applied for each tree depth level.
    FTreeIndentWidth: Single;
    // Controls whether selecting a row leaves other selected rows selected.
    FMultiSelect: Boolean;
    // Prevents user interaction from changing selection, checkbox states, or invoking row actions.
    FReadOnly: Boolean;

    // Stores the vertical space reserved for the column header.
    FHeaderHeight: Single;
    // Stores the height assigned to each visible row.
    FRowHeight: Single;
    // Stores the font size used for column captions.
    FHeaderFontSize: Single;
    // Stores the font size used for primary cell text.
    FCellFontSize: Single;
    // Stores the smaller font size used for secondary text, badges, and action captions.
    FSubTextFontSize: Single;

    // Owns the column definitions, including widths, alignment, cell kinds, colors, heatmap settings, and actions.
    FColumns: TSkGridColumns;
    // Owns all grid data rows, including their cell values and parent-child relationships.
    FRows: TSkGridRows;
    // Caches only the rows currently visible in the tree hierarchy, together with their depth and layout hit rectangles.
    FVisibleEntries: TArray<TSkVisibleRowEntry>;
    // Caches the screen rectangle occupied by each column for drawing and mouse hit-testing.
    FColRects: TArray<TRectF>;
    // Caches whether each row has child rows, avoiding repeated scans while building the visible hierarchy.
    FHasChildrenCache: TArray<Boolean>;

    // Cached Skia fonts. Rebuilt only when a font size setter fires.
    // Caches the bold Skia font used to draw column captions.
    FHeaderFont: ISkFont;
    // Caches the regular Skia font used for primary cell text.
    FCellFont: ISkFont;
    // Caches the smaller Skia font used for secondary text, badges, and action captions.
    FSubFont: ISkFont;
    // Marks the cached Skia fonts as stale after font-size settings change.
    FFontsDirty: Boolean;

    // Cached layout state.
    // Marks the visible tree-row cache as stale after row hierarchy or expansion changes.
    FVisibleDirty: Boolean;
    // Marks the cached column rectangles as stale after size or column-layout changes.
    FColRectsDirty: Boolean;
    // Remembers the most recently calculated body area so scrolling and mouse interaction can reuse the same layout.
    FLastBodyRect: TRectF;

    // In-place update state.
    // Indicates that rows are being refreshed in place, allowing repeated updates without rebuilding and repainting after every cell change.
    FInPlaceUpdate: Boolean;
    // Temporarily prevents collection updates from triggering expensive visibility rebuilds and repaint requests during a bulk refresh.
    FSuppressCollectionNotify: Boolean;
    // Tracks how many rows the current in-place refresh intends to keep; extra old rows are removed when the update ends.
    FInPlaceNewRowCount: Integer;

    // Expanded state preservation across in-place refreshes.
    // Temporarily stores expanded/collapsed state by a stable row key so that a data refresh does not reset the tree state.
    FExpandedStateByKey: TDictionary<string, Boolean>;

    // Sort indicator state.
    // Stores the column currently marked as sorted, or -1 when no column is selected for sorting.
    FSortColumnIndex: Integer;
    // Stores the visual sort direction displayed in the header; the grid reports sorting through an event rather than sorting the data itself.
    FSortDirection: TSkGridSortDirection;

    // Stores the vertical pixel offset applied to the visible rows.
    FScrollY: Single;
    // Stores the largest permitted vertical scroll offset based on content height and viewport height.
    FMaxScrollY: Single;
    // Stores the row currently under the mouse pointer, used to draw the hover highlight.
    FHoverRowIndex: Integer;
    // Stores the primary selected row index and is also used by keyboard navigation.
    FSelectedRowIndex: Integer;
    // Indicates that the user is currently dragging the scrollbar thumb with the mouse.
    FDraggingScroll: Boolean;
    // Stores the pointer offset from the top of the scrollbar thumb when dragging begins, preventing the thumb from jumping under the pointer.
    FDragStartY: Single;
    // Stores the scroll offset at the beginning of a drag operation for reference during thumb movement.
    FDragStartScrollY: Single;
    // Caches the scrollbar thumb rectangle used both for rendering and hit-testing.
    FScrollThumbRect: TRectF;

    // Notifies the owner when row selection changes through user interaction.
    FOnRowSelect: TSkGridRowSelectEvent;
    // Notifies the owner when a checkbox cell changes its checked state.
    FOnRowCheck: TSkGridRowCheckEvent;
    // Notifies the owner which row action was clicked and supplies its caption and indexes.
    FOnActionClick: TSkGridActionClickEvent;
    // Notifies the owner that a header was clicked and reports the requested sort column and direction.
    FOnColumnSort: TSkGridColumnSortEvent;

    procedure SetBackgroundColor(const Value: TAlphaColor);
    procedure SetHeaderBackgroundColor(const Value: TAlphaColor);
    procedure SetHeaderTextColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetRowLineColor(const Value: TAlphaColor);
    procedure SetRowHoverColor(const Value: TAlphaColor);
    procedure SetRowSelectedColor(const Value: TAlphaColor);
    procedure SetTreeLineColor(const Value: TAlphaColor);
    procedure SetScrollThumbColor(const Value: TAlphaColor);

    procedure SetCornerRadius(const Value: Single);
    procedure SetBorderWidth(const Value: Single);
    procedure SetShowBorder(const Value: Boolean);
    procedure SetShowGridLines(const Value: Boolean);
    procedure SetShowHeader(const Value: Boolean);
    procedure SetTreeEnabled(const Value: Boolean);
    procedure SetTreeColumnIndex(const Value: Integer);
    procedure SetTreeIndentWidth(const Value: Single);
    procedure SetMultiSelect(const Value: Boolean);
    procedure SetReadOnly(const Value: Boolean);

    procedure SetHeaderHeight(const Value: Single);
    procedure SetRowHeight(const Value: Single);
    procedure SetHeaderFontSize(const Value: Single);
    procedure SetCellFontSize(const Value: Single);
    procedure SetSubTextFontSize(const Value: Single);

    procedure SetColumns(const Value: TSkGridColumns);
    procedure SetRows(const Value: TSkGridRows);
    procedure SetSelectedRowIndex(const Value: Integer);
    procedure SetScrollY(const Value: Single);

    procedure EnsureFonts;
    function MakeFont(const ASize: Single; ABold: Boolean): ISkFont;
    function MeasureTextWidth(const AFont: ISkFont; const AText: string): Single;
    function LerpColor(AColorA, AColorB: TAlphaColor; T: Single): TAlphaColor;
    function GetHeatmapColor(ACol: TSkGridColumn; ARow: TSkGridRow;
      AColIndex: Integer): TAlphaColor;
    function HasRowChildrenCached(ARowIndex: Integer): Boolean;
    function IsRowAncestorExpanded(ARowIndex: Integer; out ADepth: Integer): Boolean;
    procedure RebuildHasChildrenCache;
    procedure RebuildVisibleEntries;
    procedure EnsureVisibleEntries;
    procedure ComputeColumnRects(const ABodyRect: TRectF);
    procedure LayoutVisibleEntries(const ABodyRect: TRectF);
    procedure UpdateScrollThumbRect(const ABodyRect: TRectF);
    procedure DrawBuiltInIcon(const ACanvas: ISkCanvas; AKind: TSkGridIconKind;
      const ARect: TRectF; APaint: ISkPaint);
    procedure DrawHeader(const ACanvas: ISkCanvas; const AHeaderRect: TRectF);
    procedure DrawCell(const ACanvas: ISkCanvas; const AEntry: TSkVisibleRowEntry;
      AColIndex: Integer; const AColRect: TRectF);
    procedure DrawRows(const ACanvas: ISkCanvas; const ABodyRect: TRectF);
    procedure DrawScrollbar(const ACanvas: ISkCanvas; const ABodyRect: TRectF);
    procedure DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
      const AOpacity: Single = 1.0);
    procedure RefreshControl;
    procedure InitDefaultColumns;
    procedure PopulateSampleData;
    function HitTestRow(const APt: TPointF): Integer;
    function HitTestColumn(const APt: TPointF): Integer;
  protected
    procedure Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
      const AOpacity: Single); override;
    procedure Resize; override;
    procedure ForceDesignRepaint;
    procedure CMDesignHitTest(var Message: TCMDesignHitTest);
      message CM_DESIGNHITTEST;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WndProc(var Message: TMessage); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    // Removes all rows and resets selection and scrolling.
    procedure ClearRows;

    // In-place update API.
    // Begins a bulk refresh while preserving each row expansion state.
    procedure BeginInPlaceUpdate;
    // Completes a bulk refresh, restores tree state, recalculates layout, and repaints.
    procedure EndInPlaceUpdate;
    // Returns the requested row, creating missing rows as necessary.
    function EnsureRow(AIndex: Integer): TSkGridRow;

    // Sort indicator.
    // Sets the sort marker shown in the column header.
    procedure SetSortIndicator(AColumnIndex: Integer;
      ADirection: TSkGridSortDirection);

    // Adds a row, optionally attaches it to a parent, and initializes its cells.
    function AddRow(const AValues: array of string; AParentIndex: Integer = -1;
      AExpanded: Boolean = True): TSkGridRow;
    // Expands every row in the hierarchy.
    procedure ExpandAll;
    // Collapses every row in the hierarchy.
    procedure CollapseAll;

    // Index of the primary selected row; -1 means that no row is selected.
    property SelectedRowIndex: Integer read FSelectedRowIndex write SetSelectedRowIndex;
    // Vertical scroll offset in pixels, clamped to the content range by the setter.
    property ScrollY: Single read FScrollY write SetScrollY;
    // Read-only index of the column currently shown as sorted; it does not itself sort the row collection.
    property SortColumnIndex: Integer read FSortColumnIndex;
    // Read-only direction currently shown by the sort indicator.
    property SortDirection: TSkGridSortDirection read FSortDirection;
  published
    // Owned collection describing the grid columns and their rendering configuration.
    property Columns: TSkGridColumns read FColumns write SetColumns;
    // Owned collection containing the grid data and tree relationships.
    property Rows: TSkGridRows read FRows write SetRows;

    // Background fill color of the rounded grid surface.
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor default $FF161B26;
    // Background fill color of the column-header area.
    property HeaderBackgroundColor: TAlphaColor read FHeaderBackgroundColor write SetHeaderBackgroundColor default $FF1B2230;
    // Color used for column captions.
    property HeaderTextColor: TAlphaColor read FHeaderTextColor write SetHeaderTextColor default $FF94A3B8;
    // Color used to draw the outer grid border.
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default $FF232B3B;
    // Color used for horizontal row separators and the header separator.
    property RowLineColor: TAlphaColor read FRowLineColor write SetRowLineColor default $FF202838;
    // Background color used for the row currently under the pointer.
    property RowHoverColor: TAlphaColor read FRowHoverColor write SetRowHoverColor default $FF202B40;
    // Background color used for the selected row.
    property RowSelectedColor: TAlphaColor read FRowSelectedColor write SetRowSelectedColor default $FF1A4B8C;
    // Color used for hierarchy guide lines in the tree column.
    property TreeLineColor: TAlphaColor read FTreeLineColor write SetTreeLineColor default $FF475569;
    // Fill color of the vertical scrollbar thumb.
    property ScrollThumbColor: TAlphaColor read FScrollThumbColor write SetScrollThumbColor default $FF475569;

    // Radius applied to the outer rounded rectangle of the grid.
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    // Thickness of the optional outer border.
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;
    // Controls whether the outer rounded border is drawn.
    property ShowBorder: Boolean read FShowBorder write SetShowBorder default True;
    // Controls whether horizontal separators are drawn between rows and below the header.
    property ShowGridLines: Boolean read FShowGridLines write SetShowGridLines default True;
    // Controls whether the column-header area is reserved and rendered.
    property ShowHeader: Boolean read FShowHeader write SetShowHeader default True;
    // Enables parent-child visibility, indentation, and expand/collapse controls.
    property TreeEnabled: Boolean read FTreeEnabled write SetTreeEnabled default True;
    // Column in which tree indentation and expand/collapse controls are displayed.
    property TreeColumnIndex: Integer read FTreeColumnIndex write SetTreeColumnIndex default 0;
    // Horizontal indentation added for each level in the row hierarchy.
    property TreeIndentWidth: Single read FTreeIndentWidth write SetTreeIndentWidth;
    // Allows more than one row to remain selected when rows are clicked.
    property MultiSelect: Boolean read FMultiSelect write SetMultiSelect default False;
    // Disables user-driven changes such as selection, checking, and action activation.
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;

    // Height reserved for the column-header area.
    property HeaderHeight: Single read FHeaderHeight write SetHeaderHeight;
    // Height of each visible data row.
    property RowHeight: Single read FRowHeight write SetRowHeight;
    // Text size used for column captions.
    property HeaderFontSize: Single read FHeaderFontSize write SetHeaderFontSize;
    // Text size used for primary cell content.
    property CellFontSize: Single read FCellFontSize write SetCellFontSize;
    // Text size used for secondary cell text, badges, and action captions.
    property SubTextFontSize: Single read FSubTextFontSize write SetSubTextFontSize;

    // Event raised when the user selects a row; receives its index and row object.
    property OnRowSelect: TSkGridRowSelectEvent read FOnRowSelect write FOnRowSelect;
    // Event raised after the user toggles a checkbox; receives the new checked state.
    property OnRowCheck: TSkGridRowCheckEvent read FOnRowCheck write FOnRowCheck;
    // Event raised when an action button is clicked; identifies the row, column, action, and caption.
    property OnActionClick: TSkGridActionClickEvent read FOnActionClick write FOnActionClick;
    // Event raised when the user clicks a column header; the application is responsible for performing the actual sort.
    property OnColumnSort: TSkGridColumnSortEvent read FOnColumnSort write FOnColumnSort;
  end;

implementation

{ ============================================================
  TSkGridActionItem
  ============================================================ }

// Initializes a new action item with its default caption, foreground color, background color, and application tag.
constructor TSkGridActionItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FCaption := 'Act';
  FColor := $FFE2E8F0;
  FBackgroundColor := $FF242C3D;
  FTag := 0;
end;

// Copies the action item configuration from another compatible item and notifies the collection that its contents changed.
procedure TSkGridActionItem.Assign(Source: TPersistent);
var
  Src: TSkGridActionItem;
begin
  if Source is TSkGridActionItem then
  begin
    Src := TSkGridActionItem(Source);
    FCaption := Src.FCaption;
    FColor := Src.FColor;
    FBackgroundColor := Src.FBackgroundColor;
    FTag := Src.FTag;
    Changed(False);
  end
  else
    inherited;
end;

// Returns the action caption for Object Inspector and collection-editor identification, falling back to the inherited name when empty.
function TSkGridActionItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

procedure TSkGridActionItem.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Changed(False);
  end;
end;

procedure TSkGridActionItem.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridActionItem.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    Changed(False);
  end;
end;

{ ============================================================
  TSkGridActions
  ============================================================ }

// Creates an owned collection whose elements are TSkGridActionItem instances.
constructor TSkGridActions.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkGridActionItem);
end;

// Creates and returns a new action item in the collection.
function TSkGridActions.Add: TSkGridActionItem;
begin
  Result := TSkGridActionItem(inherited Add);
end;

// Returns the collection item at the requested index with its concrete action-item type.
function TSkGridActions.GetItem(Index: Integer): TSkGridActionItem;
begin
  Result := TSkGridActionItem(inherited GetItem(Index));
end;

// Delegates indexed item replacement to the base collection implementation.
procedure TSkGridActions.SetItem(Index: Integer; const Value: TSkGridActionItem);
begin
  inherited SetItem(Index, Value);
end;

// Propagates collection changes to the owning grid so design-time rendering can be refreshed.
procedure TSkGridActions.Update(Item: TCollectionItem);
begin
  inherited;
  if (Owner <> nil) and (Owner is TSkGridColumn) and
     (TSkGridColumn(Owner).Collection <> nil) and
     (TSkGridColumn(Owner).Collection.Owner is TSkDataGrid) then
    TSkDataGrid(TSkGridColumn(Owner).Collection.Owner).ForceDesignRepaint;
end;

{ ============================================================
  TSkGridColumn
  ============================================================ }

// Initializes column layout, text colors, cell-rendering defaults, heatmap settings, and the owned action collection.
constructor TSkGridColumn.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FCaption := 'Col';
  FWidth := 110;
  FMinWidth := 48;
  FAlignment := gaLeft;
  FKind := gckText;
  FTextColor := $FFE2E8F0;
  FSubTextColor := $FF94A3B8;
  FDefaultDotColor := $FF22C55E;
  FBadgeBgColor := $FF1E3A8A;
  FBadgeTextColor := $FF93C5FD;
  FHeatmapEnabled := False;
  FHeatmapMinValue := 0;
  FHeatmapMaxValue := 100;
  FHeatmapLowColor := $FF0F766E;
  FHeatmapHighColor := $FFDC2626;
  FHeatmapAlpha := 70;
  FActions := TSkGridActions.Create(Self);
end;

// Releases the action collection owned by this column before destroying the collection item.
destructor TSkGridColumn.Destroy;
begin
  FActions.Free;
  inherited;
end;

// Copies all visual, layout, heatmap, and action settings from another column.
procedure TSkGridColumn.Assign(Source: TPersistent);
var
  Src: TSkGridColumn;
begin
  if Source is TSkGridColumn then
  begin
    Src := TSkGridColumn(Source);
    FCaption := Src.FCaption;
    FWidth := Src.FWidth;
    FMinWidth := Src.FMinWidth;
    FAlignment := Src.FAlignment;
    FKind := Src.FKind;
    FTextColor := Src.FTextColor;
    FSubTextColor := Src.FSubTextColor;
    FDefaultDotColor := Src.FDefaultDotColor;
    FBadgeBgColor := Src.FBadgeBgColor;
    FBadgeTextColor := Src.FBadgeTextColor;
    FHeatmapEnabled := Src.FHeatmapEnabled;
    FHeatmapMinValue := Src.FHeatmapMinValue;
    FHeatmapMaxValue := Src.FHeatmapMaxValue;
    FHeatmapLowColor := Src.FHeatmapLowColor;
    FHeatmapHighColor := Src.FHeatmapHighColor;
    FHeatmapAlpha := Src.FHeatmapAlpha;
    FActions.Assign(Src.FActions);
    Changed(False);
  end
  else
    inherited;
end;

// Returns the column caption as its collection display name, or the inherited name when no caption is set.
function TSkGridColumn.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

procedure TSkGridColumn.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetWidth(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if not SameValue(FWidth, V) then
  begin
    FWidth := V;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetMinWidth(const Value: Single);
var
  V: Single;
begin
  V := Max(20, Value);
  if not SameValue(FMinWidth, V) then
  begin
    FMinWidth := V;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetAlignment(const Value: TSkGridAlignment);
begin
  if FAlignment <> Value then
  begin
    FAlignment := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetKind(const Value: TSkGridColumnKind);
begin
  if FKind <> Value then
  begin
    FKind := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetSubTextColor(const Value: TAlphaColor);
begin
  if FSubTextColor <> Value then
  begin
    FSubTextColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetDefaultDotColor(const Value: TAlphaColor);
begin
  if FDefaultDotColor <> Value then
  begin
    FDefaultDotColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetBadgeBgColor(const Value: TAlphaColor);
begin
  if FBadgeBgColor <> Value then
  begin
    FBadgeBgColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetBadgeTextColor(const Value: TAlphaColor);
begin
  if FBadgeTextColor <> Value then
  begin
    FBadgeTextColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetHeatmapEnabled(const Value: Boolean);
begin
  if FHeatmapEnabled <> Value then
  begin
    FHeatmapEnabled := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetHeatmapMinValue(const Value: Single);
begin
  if not SameValue(FHeatmapMinValue, Value) then
  begin
    FHeatmapMinValue := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetHeatmapMaxValue(const Value: Single);
begin
  if not SameValue(FHeatmapMaxValue, Value) then
  begin
    FHeatmapMaxValue := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetHeatmapLowColor(const Value: TAlphaColor);
begin
  if FHeatmapLowColor <> Value then
  begin
    FHeatmapLowColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetHeatmapHighColor(const Value: TAlphaColor);
begin
  if FHeatmapHighColor <> Value then
  begin
    FHeatmapHighColor := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetHeatmapAlpha(const Value: Byte);
begin
  if FHeatmapAlpha <> Value then
  begin
    FHeatmapAlpha := Value;
    Changed(False);
  end;
end;

procedure TSkGridColumn.SetActions(const Value: TSkGridActions);
begin
  FActions.Assign(Value);
  Changed(False);
end;

{ ============================================================
  TSkGridColumns
  ============================================================ }

// Creates a collection that owns TSkGridColumn items and is associated with the supplied grid owner.
constructor TSkGridColumns.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkGridColumn);
end;

// Adds a new column and returns it as a TSkGridColumn instance.
function TSkGridColumns.Add: TSkGridColumn;
begin
  Result := TSkGridColumn(inherited Add);
end;

// Retrieves a column by index using the concrete column type.
function TSkGridColumns.GetItem(Index: Integer): TSkGridColumn;
begin
  Result := TSkGridColumn(inherited GetItem(Index));
end;

// Uses the base collection implementation to replace a column at the specified index.
procedure TSkGridColumns.SetItem(Index: Integer; const Value: TSkGridColumn);
begin
  inherited SetItem(Index, Value);
end;

// Notifies the owning grid that column definitions changed and requests a repaint.
procedure TSkGridColumns.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkDataGrid then
    TSkDataGrid(Owner).ForceDesignRepaint;
end;

{ ============================================================
  TSkGridRow
  ============================================================ }

// Initializes a row as a top-level, expanded, unchecked, unselected item with default background settings.
constructor TSkGridRow.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FParentIndex := -1;
  FExpanded := True;
  FChecked := False;
  FSelected := False;
  FRowBgColor := $FF1A2234;
  FHasCustomBgColor := False;
  FTag := 0;
end;

// Requests a grid refresh when this row belongs to a TSkDataGrid collection.
procedure TSkGridRow.NotifyChange;
begin
  if (Collection <> nil) and (Collection.Owner is TSkDataGrid) then
    TSkDataGrid(Collection.Owner).RefreshControl;
end;

// Expands every parallel per-cell array together and initializes newly allocated slots to safe defaults.
procedure TSkGridRow.EnsureCellCapacity(const ACount: Integer);
var
  OldLen, I: Integer;
begin
  if ACount <= 0 then
    Exit;

  OldLen := Length(FCells);
  if OldLen < ACount then
  begin
    SetLength(FCells, ACount);
    SetLength(FSubTexts, ACount);
    SetLength(FCellColors, ACount);
    SetLength(FCellHeatValues, ACount);
    SetLength(FHasCellHeatValue, ACount);
    SetLength(FCellIconKinds, ACount);
    SetLength(FCellImages, ACount);
    for I := OldLen to ACount - 1 do
    begin
      FCells[I] := '';
      FSubTexts[I] := '';
      FCellColors[I] := 0;
      FCellHeatValues[I] := 0;
      FHasCellHeatValue[I] := False;
      FCellIconKinds[I] := gikNone;
      FCellImages[I] := nil;
    end;
  end;
end;

// Copies row hierarchy, state, cell values, styles, heatmap metadata, icon kinds, and image references.
procedure TSkGridRow.Assign(Source: TPersistent);
var
  Src: TSkGridRow;
begin
  if Source is TSkGridRow then
  begin
    Src := TSkGridRow(Source);
    FParentIndex := Src.FParentIndex;
    FExpanded := Src.FExpanded;
    FChecked := Src.FChecked;
    FSelected := Src.FSelected;
    FRowBgColor := Src.FRowBgColor;
    FHasCustomBgColor := Src.FHasCustomBgColor;
    FTag := Src.FTag;
    FCells := Copy(Src.FCells);
    FSubTexts := Copy(Src.FSubTexts);
    FCellColors := Copy(Src.FCellColors);
    FCellHeatValues := Copy(Src.FCellHeatValues);
    FHasCellHeatValue := Copy(Src.FHasCellHeatValue);
    FCellIconKinds := Copy(Src.FCellIconKinds);
    FCellImages := Copy(Src.FCellImages);
    Changed(False);
  end
  else
    inherited;
end;

// Uses the first cell as the row display name, falling back to a generated row label.
function TSkGridRow.GetDisplayName: string;
begin
  if (Length(FCells) > 0) and (FCells[0] <> '') then
    Result := FCells[0]
  else
    Result := Format('Row %d', [Index]);
end;

// Returns the allocated number of primary cell-value slots.
function TSkGridRow.GetCellCount: Integer;
begin
  Result := Length(FCells);
end;

// Returns the requested cell text, or an empty string when the column index is outside the allocated range.
function TSkGridRow.GetCell(ACol: Integer): string;
begin
  if (ACol >= 0) and (ACol < Length(FCells)) then
    Result := FCells[ACol]
  else
    Result := '';
end;

procedure TSkGridRow.SetCell(ACol: Integer; const AValue: string);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  if FCells[ACol] <> AValue then
  begin
    FCells[ACol] := AValue;
    NotifyChange;
  end;
end;

// Returns secondary cell text when the requested column exists, otherwise an empty string.
function TSkGridRow.GetSubText(ACol: Integer): string;
begin
  if (ACol >= 0) and (ACol < Length(FSubTexts)) then
    Result := FSubTexts[ACol]
  else
    Result := '';
end;

procedure TSkGridRow.SetSubText(ACol: Integer; const AValue: string);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  if FSubTexts[ACol] <> AValue then
  begin
    FSubTexts[ACol] := AValue;
    NotifyChange;
  end;
end;

// Assigns primary and secondary text plus optional color and icon metadata for one cell, then refreshes the grid.
procedure TSkGridRow.SetCellText(ACol: Integer; const AText, ASubText: string;
  AColor: TAlphaColor; AIconKind: TSkGridIconKind);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  FCells[ACol] := AText;
  FSubTexts[ACol] := ASubText;
  FCellColors[ACol] := AColor;
  FCellIconKinds[ACol] := AIconKind;
  NotifyChange;
end;

// Stores a numeric heatmap value and marks that cell as having a valid value, including when the value is zero.
procedure TSkGridRow.SetCellHeatValue(ACol: Integer; AHeatValue: Single);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  FCellHeatValues[ACol] := AHeatValue;
  FHasCellHeatValue[ACol] := True;
  NotifyChange;
end;

// Removes the valid-value flag for a cell so heatmap rendering falls back to the normal cell background.
procedure TSkGridRow.ClearCellHeatValue(ACol: Integer);
begin
  if (ACol >= 0) and (ACol < Length(FHasCellHeatValue)) then
  begin
    FHasCellHeatValue[ACol] := False;
    NotifyChange;
  end;
end;

// Reports whether a heatmap value exists and returns that value through the output parameter.
function TSkGridRow.GetCellHeatValue(ACol: Integer; out AHeatVal: Single): Boolean;
begin
  Result := (ACol >= 0) and (ACol < Length(FHasCellHeatValue)) and
    FHasCellHeatValue[ACol];
  if Result then
    AHeatVal := FCellHeatValues[ACol]
  else
    AHeatVal := 0;
end;

// Returns a cell-specific color when assigned, otherwise uses the caller-provided column default.
function TSkGridRow.GetCellColor(ACol: Integer; ADefault: TAlphaColor): TAlphaColor;
begin
  if (ACol >= 0) and (ACol < Length(FCellColors)) and (FCellColors[ACol] <> 0) then
    Result := FCellColors[ACol]
  else
    Result := ADefault;
end;

// Returns the icon kind assigned to a cell, or gikNone when the index is invalid.
function TSkGridRow.GetCellIconKind(ACol: Integer): TSkGridIconKind;
begin
  if (ACol >= 0) and (ACol < Length(FCellIconKinds)) then
    Result := FCellIconKinds[ACol]
  else
    Result := gikNone;
end;

// Associates a Skia image with a cell and clears its built-in icon kind so the image can be used instead.
procedure TSkGridRow.SetCellImage(ACol: Integer; AImage: ISkImage);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  FCellImages[ACol] := AImage;
  FCellIconKinds[ACol] := gikNone;
end;

// Returns the Skia image stored for a cell, or nil when no image is assigned.
function TSkGridRow.GetCellImage(ACol: Integer): ISkImage;
begin
  if (ACol >= 0) and (ACol < Length(FCellImages)) then
    Result := FCellImages[ACol]
  else
    Result := nil;
end;

procedure TSkGridRow.SetParentIndex(const Value: Integer);
begin
  if FParentIndex <> Value then
  begin
    FParentIndex := Value;
    Changed(False);
    if (Collection <> nil) and (Collection.Owner is TSkDataGrid) then
      TSkDataGrid(Collection.Owner).RebuildVisibleEntries;
  end;
end;

procedure TSkGridRow.SetExpanded(const Value: Boolean);
begin
  if FExpanded <> Value then
  begin
    FExpanded := Value;
    Changed(False);
    if (Collection <> nil) and (Collection.Owner is TSkDataGrid) then
      TSkDataGrid(Collection.Owner).RebuildVisibleEntries;
  end;
end;

procedure TSkGridRow.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    Changed(False);
  end;
end;

procedure TSkGridRow.SetSelected(const Value: Boolean);
begin
  if FSelected <> Value then
  begin
    FSelected := Value;
    Changed(False);
  end;
end;

procedure TSkGridRow.SetRowBgColor(const Value: TAlphaColor);
begin
  if FRowBgColor <> Value then
  begin
    FRowBgColor := Value;
    FHasCustomBgColor := True;
    Changed(False);
  end;
end;

procedure TSkGridRow.SetHasCustomBgColor(const Value: Boolean);
begin
  if FHasCustomBgColor <> Value then
  begin
    FHasCustomBgColor := Value;
    Changed(False);
  end;
end;

// Updates the optional per-cell foreground color and built-in icon kind, then notifies the grid.
procedure TSkGridRow.SetCellStyle(ACol: Integer; AColor: TAlphaColor;
  AIconKind: TSkGridIconKind);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  FCellColors[ACol] := AColor;
  FCellIconKinds[ACol] := AIconKind;
  NotifyChange;
end;

// Updates cell text and style metadata without triggering a repaint, for use inside bulk refresh operations.
procedure TSkGridRow.SetCellTextSilent(ACol: Integer; const AText, ASubText: string;
  AColor: TAlphaColor; AIconKind: TSkGridIconKind);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  FCells[ACol] := AText;
  FSubTexts[ACol] := ASubText;
  FCellColors[ACol] := AColor;
  FCellIconKinds[ACol] := AIconKind;
end;

// Stores a heatmap value and its validity flag without notifying the grid.
procedure TSkGridRow.SetCellHeatValueSilent(ACol: Integer; AHeatValue: Single);
begin
  if ACol < 0 then
    Exit;
  EnsureCellCapacity(ACol + 1);
  FCellHeatValues[ACol] := AHeatValue;
  FHasCellHeatValue[ACol] := True;
end;

// Clears cell content and presentation metadata and restores the row hierarchy defaults without sending notifications.
procedure TSkGridRow.ResetAllSilent;
var
  I: Integer;
begin
  for I := 0 to Length(FCells) - 1 do
    FCells[I] := '';
  for I := 0 to Length(FSubTexts) - 1 do
    FSubTexts[I] := '';
  for I := 0 to Length(FCellColors) - 1 do
    FCellColors[I] := 0;
  for I := 0 to Length(FHasCellHeatValue) - 1 do
    FHasCellHeatValue[I] := False;
  for I := 0 to Length(FCellIconKinds) - 1 do
    FCellIconKinds[I] := gikNone;
  for I := 0 to Length(FCellImages) - 1 do
    FCellImages[I] := nil;
  FHasCustomBgColor := False;
  FParentIndex := -1;
  FExpanded := True;
end;

// Refreshes a row from an array of values and updates the predefined CPU, memory, name-color, and icon slots without per-cell notifications.
procedure TSkGridRow.UpdateCells(const AValues: array of string;
  const AHeatCpu, AHeatMem: Single; const ANameColor: TAlphaColor;
  const AIconKind: TSkGridIconKind);
var
  I, N: Integer;
begin
  N := Length(AValues);
  EnsureCellCapacity(N);

  for I := 0 to N - 1 do
    if FCells[I] <> AValues[I] then
      FCells[I] := AValues[I];

  for I := N to Length(FCells) - 1 do
    FCells[I] := '';

  if Length(FCellColors) > 0 then
    FCellColors[0] := ANameColor;
  if Length(FCellIconKinds) > 0 then
    FCellIconKinds[0] := AIconKind;
  if Length(FCellImages) > 0 then
    FCellImages[0] := nil;

  if Length(FCellHeatValues) > 2 then
  begin
    FCellHeatValues[2] := AHeatCpu;
    FHasCellHeatValue[2] := True;
  end;
  if Length(FCellHeatValues) > 3 then
  begin
    FCellHeatValues[3] := AHeatMem;
    FHasCellHeatValue[3] := True;
  end;
end;

// Performs the same bulk row refresh as UpdateCells while also assigning an optional image to the first cell.
procedure TSkGridRow.UpdateCellsEx(const AValues: array of string;
  const AHeatCpu, AHeatMem: Single; const ANameColor: TAlphaColor;
  const AIconKind: TSkGridIconKind; const AImage: ISkImage);
var
  I, N: Integer;
begin
  N := Length(AValues);
  EnsureCellCapacity(N);

  for I := 0 to N - 1 do
    if FCells[I] <> AValues[I] then
      FCells[I] := AValues[I];

  for I := N to Length(FCells) - 1 do
    FCells[I] := '';

  if Length(FCellColors) > 0 then
    FCellColors[0] := ANameColor;
  if Length(FCellIconKinds) > 0 then
    FCellIconKinds[0] := AIconKind;
  if Length(FCellImages) > 0 then
    FCellImages[0] := AImage;

  if Length(FCellHeatValues) > 2 then
  begin
    FCellHeatValues[2] := AHeatCpu;
    FHasCellHeatValue[2] := True;
  end;
  if Length(FCellHeatValues) > 3 then
  begin
    FCellHeatValues[3] := AHeatMem;
    FHasCellHeatValue[3] := True;
  end;
end;

{ ============================================================
  TSkGridRows
  ============================================================ }

// Creates the owned row collection for the supplied grid owner.
constructor TSkGridRows.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TSkGridRow);
end;

// Adds a row and returns it as a TSkGridRow instance.
function TSkGridRows.Add: TSkGridRow;
begin
  Result := TSkGridRow(inherited Add);
end;

// Retrieves the row at the specified index using its concrete row type.
function TSkGridRows.GetItem(Index: Integer): TSkGridRow;
begin
  Result := TSkGridRow(inherited GetItem(Index));
end;

// Delegates indexed row replacement to the base collection implementation.
procedure TSkGridRows.SetItem(Index: Integer; const Value: TSkGridRow);
begin
  inherited SetItem(Index, Value);
end;

// Removes rows from the end of the collection until the requested count is reached.
procedure TSkGridRows.TrimTo(ACount: Integer);
var
  I: Integer;
begin
  if ACount < 0 then
    ACount := 0;
  if ACount >= Count then
    Exit;
  BeginUpdate;
  try
    for I := Count - 1 downto ACount do
      Delete(I);
  finally
    EndUpdate;
  end;
end;

// Rebuilds the visible tree cache and refreshes the grid after collection changes, unless notifications are suppressed during an in-place update.
procedure TSkGridRows.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TSkDataGrid then
  begin
    if TSkDataGrid(Owner).FSuppressCollectionNotify then
      Exit;
    TSkDataGrid(Owner).RebuildVisibleEntries;
    TSkDataGrid(Owner).ForceDesignRepaint;
  end;
end;

{ ============================================================
  TSkDataGrid
  ============================================================ }

// Initializes the grid appearance, behavior, caches, owned collections, default columns, and initial design-time or runtime data.
constructor TSkDataGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  FBackgroundColor       := $FF161B26;
  // Stores the fill color used for the column-header area, visually separating captions from data rows.
  FHeaderBackgroundColor := $FF1B2230;
  // Stores the foreground color used to draw column captions.
  FHeaderTextColor       := $FF94A3B8;
  // Stores the color used for the optional outer rounded border.
  FBorderColor           := $FF232B3B;
  // Stores the color used for horizontal row separators and the separator below the header.
  FRowLineColor          := $FF202838;
  // Stores the background color applied to the row currently under the mouse pointer.
  FRowHoverColor         := $FF202B40;
  // Stores the background color applied to the selected row.
  FRowSelectedColor      := $FF1A4B8C;
  // Stores the color of vertical and horizontal hierarchy guide lines in the tree column.
  FTreeLineColor         := $FF475569;
  // Stores the fill color used to draw the vertical scrollbar thumb.
  FScrollThumbColor      := $FF475569;

  // Stores the radius of the rounded outer grid shape and its clipping boundary.
  FCornerRadius          := 12;
  // Stores the thickness of the outer border when border drawing is enabled.
  FBorderWidth           := 1;
  // Controls whether the outer rounded outline is drawn.
  FShowBorder            := True;
  // Controls whether horizontal separators are drawn between rows and below the header.
  FShowGridLines         := True;
  // Controls whether the grid reserves space for and renders the column header.
  FShowHeader            := True;
  // Enables hierarchical row visibility, indentation, and expand/collapse controls.
  FTreeEnabled           := True;
  // Identifies the column that hosts the hierarchy indentation and expand/collapse controls.
  FTreeColumnIndex       := 0;
  // Stores the horizontal indentation increment applied for each tree depth level.
  FTreeIndentWidth       := 18;
  // Controls whether selecting a row leaves other selected rows selected.
  FMultiSelect           := False;
  // Prevents user interaction from changing selection, checkbox states, or invoking row actions.
  FReadOnly              := False;

  // Stores the vertical space reserved for the column header.
  FHeaderHeight          := 36;
  // Stores the height assigned to each visible row.
  FRowHeight             := 38;
  // Stores the font size used for column captions.
  FHeaderFontSize        := 11.5;
  // Stores the font size used for primary cell text.
  FCellFontSize          := 12;
  // Stores the smaller font size used for secondary text, badges, and action captions.
  FSubTextFontSize       := 10;

  FScrollY               := 0;
  FMaxScrollY            := 0;
  FHoverRowIndex         := -1;
  FSelectedRowIndex      := -1;
  FDraggingScroll        := False;
  FFontsDirty            := True;
  FVisibleDirty          := True;
  FColRectsDirty         := True;

  FInPlaceUpdate             := False;
  FSuppressCollectionNotify  := False;
  FInPlaceNewRowCount        := 0;
  FExpandedStateByKey        := TDictionary<string, Boolean>.Create;

  FSortColumnIndex := -1;
  FSortDirection := gsdNone;

  // Owns the column definitions, including widths, alignment, cell kinds, colors, heatmap settings, and actions.
  FColumns := TSkGridColumns.Create(Self);
  // Owns all grid data rows, including their cell values and parent-child relationships.
  FRows := TSkGridRows.Create(Self);

  InitDefaultColumns;

  if not (csDesigning in ComponentState) then
    PopulateSampleData
  else
    RebuildVisibleEntries;

  Width := 820;
  Height := 260;
  DoubleBuffered := True;
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := True;
end;

// Releases the expansion-state dictionary and owned row and column collections before inherited destruction.
destructor TSkDataGrid.Destroy;
begin
  FExpandedStateByKey.Free;
  FRows.Free;
  FColumns.Free;
  inherited;
end;

// Recreates cached Skia fonts only when a font-size change has marked them dirty.
procedure TSkDataGrid.EnsureFonts;
begin
  if not FFontsDirty then
    Exit;
  FHeaderFont := MakeFont(FHeaderFontSize, True);
  FCellFont := MakeFont(FCellFontSize, False);
  FSubFont := MakeFont(FSubTextFontSize, False);
  FFontsDirty := False;
end;

// Creates the standard process-style columns when no column definitions have been supplied.
procedure TSkDataGrid.InitDefaultColumns;
var
  Col: TSkGridColumn;
begin
  if FColumns.Count > 0 then
    Exit;

  Col := FColumns.Add;
  Col.Caption := 'Name';
  Col.Width := 230;
  Col.Kind := gckIconText;
  Col.Alignment := gaLeft;

  Col := FColumns.Add;
  Col.Caption := 'PID';
  Col.Width := 75;
  Col.Kind := gckText;
  Col.Alignment := gaRight;

  Col := FColumns.Add;
  Col.Caption := 'CPU';
  Col.Width := 90;
  Col.Kind := gckText;
  Col.Alignment := gaRight;
  Col.HeatmapEnabled := True;
  Col.HeatmapMinValue := 0;
  Col.HeatmapMaxValue := 100;
  Col.HeatmapLowColor := $FF0F766E;
  Col.HeatmapHighColor := $FFDC2626;
  Col.HeatmapAlpha := 85;

  Col := FColumns.Add;
  Col.Caption := 'Memory (Active Private Working Set)';
  Col.Width := 245;
  Col.Kind := gckText;
  Col.Alignment := gaRight;
  Col.HeatmapEnabled := True;
  Col.HeatmapMinValue := 10;
  Col.HeatmapMaxValue := 600;
  Col.HeatmapLowColor := $FF1E3A8A;
  Col.HeatmapHighColor := $FFD97706;
  Col.HeatmapAlpha := 80;

  Col := FColumns.Add;
  Col.Caption := 'Threads';
  Col.Width := 85;
  Col.Kind := gckText;
  Col.Alignment := gaRight;

  Col := FColumns.Add;
  Col.Caption := 'User';
  Col.Width := 115;
  Col.Kind := gckText;
  Col.Alignment := gaLeft;

  Col := FColumns.Add;
  Col.Caption := 'Status';
  Col.Width := 110;
  Col.Kind := gckStatusDot;
  Col.Alignment := gaLeft;
end;

// Adds representative hierarchical rows and sample cell styles for runtime preview.
procedure TSkDataGrid.PopulateSampleData;
var
  Row: TSkGridRow;
begin
  Row := AddRow(['System', '4', '0.4%', '28 MB', '112', 'SYSTEM', 'Running'], -1, True);
  Row.SetCellText(0, 'System', '', $FFF8FAFC, gikSystem);
  Row.SetCellHeatValue(2, 0.4);
  Row.SetCellHeatValue(3, 28);

  Row := AddRow(['Registry', '180', '0.1%', '42 MB', '6', 'SYSTEM', 'Running'], 0, True);
  Row.SetCellText(0, 'Registry', '', $FFE2E8F0, gikSystem);
  Row.SetCellHeatValue(2, 0.1);
  Row.SetCellHeatValue(3, 42);

  Row := AddRow(['explorer.exe', '2120', '2.1%', '158 MB', '24', 'john', 'Running'], -1, True);
  Row.SetCellText(0, 'explorer.exe', '', $FFF8FAFC, gikFolder);
  Row.SetCellHeatValue(2, 2.1);
  Row.SetCellHeatValue(3, 158);

  Row := AddRow(['chrome.exe', '3248', '12.4%', '512 MB', '32', 'john', 'Running'], 2, True);
  Row.SetCellText(0, 'chrome.exe', '', $FFF8FAFC, gikApp);
  Row.SetCellHeatValue(2, 12.4);
  Row.SetCellHeatValue(3, 512);

  Row := AddRow(['svchost.exe', '1080', '0.7%', '72 MB', '8', 'SYSTEM', 'Running'], -1, True);
  Row.SetCellText(0, 'svchost.exe', '', $FFE2E8F0, gikSystem);
  Row.SetCellHeatValue(2, 0.7);
  Row.SetCellHeatValue(3, 72);
  Row.RowBgColor := $FF2A161C;

  if FRows.Count > 0 then
    FSelectedRowIndex := 0;
end;

// Removes all data rows and resets selection, hover, and scroll state before rebuilding and repainting.
procedure TSkDataGrid.ClearRows;
begin
  FRows.Clear;
  FSelectedRowIndex := -1;
  FHoverRowIndex := -1;
  FScrollY := 0;
  FMaxScrollY := 0;
  RebuildVisibleEntries;
  RefreshControl;
end;

// Starts a bulk row refresh, suppresses collection notifications, and snapshots each row expansion state by a stable key.
procedure TSkDataGrid.BeginInPlaceUpdate;
var
  I: Integer;
  Key: string;
begin
  if FInPlaceUpdate then
    Exit;

  FInPlaceUpdate := True;
  FSuppressCollectionNotify := True;
  FInPlaceNewRowCount := 0;

  FExpandedStateByKey.Clear;
  for I := 0 to FRows.Count - 1 do
  begin
    if FRows[I].Tag <> 0 then
      Key := 'T' + IntToStr(FRows[I].Tag)
    else
    begin
      Key := FRows[I].Cell[0];
      if Key <> '' then
        Key := 'C' + Key;
    end;

    if Key <> '' then
      FExpandedStateByKey.AddOrSetValue(Key, FRows[I].Expanded);
  end;
end;

// Finishes a bulk refresh, trims unused rows, restores expansion state, rebuilds layout caches, clamps scrolling, and repaints once.
procedure TSkDataGrid.EndInPlaceUpdate;
var
  I: Integer;
  Key: string;
  SavedExpanded: Boolean;
begin
  if not FInPlaceUpdate then
    Exit;

  if FRows.Count > FInPlaceNewRowCount then
    FRows.TrimTo(FInPlaceNewRowCount);

  FInPlaceUpdate := False;
  FSuppressCollectionNotify := False;

  for I := 0 to FRows.Count - 1 do
  begin
    if FRows[I].Tag <> 0 then
      Key := 'T' + IntToStr(FRows[I].Tag)
    else
    begin
      Key := FRows[I].Cell[0];
      if Key <> '' then
        Key := 'C' + Key;
    end;

    if (Key <> '') and FExpandedStateByKey.TryGetValue(Key, SavedExpanded) then
      FRows[I].Expanded := SavedExpanded
    else
      FRows[I].Expanded := True;
  end;

  RebuildVisibleEntries;

  if FLastBodyRect.Height > 0 then
    LayoutVisibleEntries(FLastBodyRect);
  FScrollY := EnsureRange(FScrollY, 0.0, FMaxScrollY);

  if (FSelectedRowIndex >= 0) and (FSelectedRowIndex < FRows.Count) then
    FRows[FSelectedRowIndex].Selected := True;

  RefreshControl;
end;

// Ensures that a row exists at the requested index, allocating missing rows and cell capacity as needed.
function TSkDataGrid.EnsureRow(AIndex: Integer): TSkGridRow;
begin
  if AIndex < 0 then
    Exit(nil);

  while FRows.Count <= AIndex do
  begin
    Result := FRows.Add;
    Result.EnsureCellCapacity(FColumns.Count);
  end;

  if AIndex + 1 > FInPlaceNewRowCount then
    FInPlaceNewRowCount := AIndex + 1;

  Result := FRows[AIndex];
end;

// Updates the header sort marker only when the selected column or direction actually changes.
procedure TSkDataGrid.SetSortIndicator(AColumnIndex: Integer;
  ADirection: TSkGridSortDirection);
begin
  if (FSortColumnIndex <> AColumnIndex) or (FSortDirection <> ADirection) then
  begin
    FSortColumnIndex := AColumnIndex;
    FSortDirection := ADirection;
    RefreshControl;
  end;
end;

// Creates a row, assigns its parent and expansion state, allocates enough cells, and copies the supplied values.
function TSkDataGrid.AddRow(const AValues: array of string; AParentIndex: Integer;
  AExpanded: Boolean): TSkGridRow;
var
  I: Integer;
begin
  Result := FRows.Add;
  Result.ParentIndex := AParentIndex;
  Result.Expanded := AExpanded;
  Result.EnsureCellCapacity(Max(FColumns.Count, Length(AValues)));
  for I := 0 to High(AValues) do
    Result.Cell[I] := AValues[I];
end;

// Marks every row expanded inside a collection update block, then rebuilds the visible hierarchy and repaints.
procedure TSkDataGrid.ExpandAll;
var
  I: Integer;
begin
  FRows.BeginUpdate;
  try
    for I := 0 to FRows.Count - 1 do
      FRows[I].Expanded := True;
  finally
    FRows.EndUpdate;
  end;
  RebuildVisibleEntries;
  RefreshControl;
end;

// Marks every row collapsed inside a collection update block, then rebuilds the visible hierarchy and repaints.
procedure TSkDataGrid.CollapseAll;
var
  I: Integer;
begin
  FRows.BeginUpdate;
  try
    for I := 0 to FRows.Count - 1 do
      FRows[I].Expanded := False;
  finally
    FRows.EndUpdate;
  end;
  RebuildVisibleEntries;
  RefreshControl;
end;

// Recalculates which rows have valid children so tree controls can be drawn without scanning the full collection for every row.
procedure TSkDataGrid.RebuildHasChildrenCache;
var
  I: Integer;
begin
  SetLength(FHasChildrenCache, FRows.Count);
  for I := 0 to FRows.Count - 1 do
    FHasChildrenCache[I] := False;

  if not FTreeEnabled then
    Exit;

  for I := 0 to FRows.Count - 1 do
    if (FRows[I].ParentIndex >= 0) and (FRows[I].ParentIndex < FRows.Count) and
       (FRows[I].ParentIndex <> I) then
      FHasChildrenCache[FRows[I].ParentIndex] := True;
end;

// Returns the cached child-state flag for a valid row index.
function TSkDataGrid.HasRowChildrenCached(ARowIndex: Integer): Boolean;
begin
  if (ARowIndex >= 0) and (ARowIndex < Length(FHasChildrenCache)) then
    Result := FHasChildrenCache[ARowIndex]
  else
    Result := False;
end;

// Walks the parent chain to determine whether a row is visible and calculates its nesting depth.
function TSkDataGrid.IsRowAncestorExpanded(ARowIndex: Integer;
  out ADepth: Integer): Boolean;
var
  CurParent, Guard: Integer;
begin
  ADepth := 0;
  Result := True;

  if not FTreeEnabled then
    Exit;

  CurParent := FRows[ARowIndex].ParentIndex;
  Guard := 0;

  while (CurParent >= 0) and (CurParent < FRows.Count) and (CurParent <> ARowIndex) and
        (Guard < FRows.Count + 2) do
  begin
    Inc(ADepth);
    if not FRows[CurParent].Expanded then
      Exit(False);
    CurParent := FRows[CurParent].ParentIndex;
    Inc(Guard);
  end;
end;

// Builds a compact ordered list of rows whose ancestors are expanded and stores their hierarchy depth and initial hit rectangles.
procedure TSkDataGrid.RebuildVisibleEntries;
var
  I, Depth: Integer;
  List: TList<TSkVisibleRowEntry>;
  Entry: TSkVisibleRowEntry;
begin
  RebuildHasChildrenCache;

  List := TList<TSkVisibleRowEntry>.Create;
  try
    for I := 0 to FRows.Count - 1 do
    begin
      if IsRowAncestorExpanded(I, Depth) then
      begin
        Entry.RowIndex := I;
        Entry.Depth := Depth;
        Entry.HasChildren := HasRowChildrenCached(I);
        Entry.RowRect := RectF(0, 0, 0, 0);
        Entry.ExpandRect := RectF(0, 0, 0, 0);
        Entry.CheckRect := RectF(0, 0, 0, 0);
        List.Add(Entry);
      end;
    end;
    FVisibleEntries := List.ToArray;
  finally
    List.Free;
  end;
  FVisibleDirty := False;
end;

// Rebuilds the visible-row list only when a change has marked that cache dirty.
procedure TSkDataGrid.EnsureVisibleEntries;
begin
  if FVisibleDirty then
    RebuildVisibleEntries;
end;

// Calculates each column rectangle from its preferred and minimum widths, scaling the total to fit the body area when necessary.
procedure TSkDataGrid.ComputeColumnRects(const ABodyRect: TRectF);
var
  I: Integer;
  CurX, TotalDefinedW, ScaleFactor, W: Single;
begin
  if FColumns.Count = 0 then
  begin
    SetLength(FColRects, 0);
    Exit;
  end;

  TotalDefinedW := 0;
  for I := 0 to FColumns.Count - 1 do
    TotalDefinedW := TotalDefinedW + Max(FColumns[I].MinWidth, FColumns[I].Width);

  if TotalDefinedW > 0 then
    ScaleFactor := ABodyRect.Width / TotalDefinedW
  else
    ScaleFactor := 1.0;

  if ScaleFactor > 1.0 then
    ScaleFactor := 1.0;
  if TotalDefinedW > ABodyRect.Width then
    ScaleFactor := ABodyRect.Width / TotalDefinedW;

  CurX := ABodyRect.Left;
  SetLength(FColRects, FColumns.Count);
  for I := 0 to FColumns.Count - 1 do
  begin
    W := Max(FColumns[I].MinWidth, FColumns[I].Width) * ScaleFactor;
    FColRects[I] := RectF(CurX, ABodyRect.Top, CurX + W, ABodyRect.Bottom);
    CurX := CurX + W;
  end;
  FColRectsDirty := False;
end;

// Calculates the scrollbar thumb size and position from the ratio of viewport height to total visible content height.
procedure TSkDataGrid.UpdateScrollThumbRect(const ABodyRect: TRectF);
var
  TotalH, Ratio, ThumbH, ThumbTop: Single;
begin
  TotalH := Length(FVisibleEntries) * FRowHeight;
  if (TotalH <= ABodyRect.Height) or (ABodyRect.Height <= 10) then
  begin
    FScrollThumbRect := RectF(0, 0, 0, 0);
    Exit;
  end;

  Ratio := ABodyRect.Height / TotalH;
  ThumbH := Max(24.0, ABodyRect.Height * Ratio);
  if FMaxScrollY > 0 then
    ThumbTop := ABodyRect.Top + (FScrollY / FMaxScrollY) * (ABodyRect.Height - ThumbH)
  else
    ThumbTop := ABodyRect.Top;

  FScrollThumbRect := RectF(
    ABodyRect.Right - 10,
    ThumbTop + 2,
    ABodyRect.Right - 2,
    ThumbTop + ThumbH - 2
  );
end;

// Assigns screen rectangles to visible rows, calculates the maximum scroll offset, clamps the current offset, and updates the scrollbar thumb.
procedure TSkDataGrid.LayoutVisibleEntries(const ABodyRect: TRectF);
var
  I: Integer;
  CurY, TotalH, RowRight: Single;
begin
  EnsureVisibleEntries;

  TotalH := Length(FVisibleEntries) * FRowHeight;
  FMaxScrollY := Max(0.0, TotalH - ABodyRect.Height);
  FScrollY := EnsureRange(FScrollY, 0.0, FMaxScrollY);

  RowRight := ABodyRect.Right - 10;

  CurY := ABodyRect.Top - FScrollY;
  for I := 0 to High(FVisibleEntries) do
  begin
    FVisibleEntries[I].RowRect := RectF(ABodyRect.Left, CurY,
      RowRight, CurY + FRowHeight);
    CurY := CurY + FRowHeight;
  end;

  UpdateScrollThumbRect(ABodyRect);
  FLastBodyRect := ABodyRect;
end;

// Creates a Segoe UI Skia font with the requested size and weight, falling back to the default typeface if needed.
function TSkDataGrid.MakeFont(const ASize: Single; ABold: Boolean): ISkFont;
var
  Typeface: ISkTypeface;
  Style: TSkFontStyle;
begin
  if ABold then
    Style := TSkFontStyle.Bold
  else
    Style := TSkFontStyle.Normal;

  Typeface := TSkTypeface.MakeFromName('Segoe UI', Style);
  if Typeface = nil then
    Typeface := TSkTypeface.MakeDefault;
  Result := TSkFont.Create(Typeface, ASize);
end;

// Measures text using the supplied Skia font and returns zero for empty text or an unavailable font.
function TSkDataGrid.MeasureTextWidth(const AFont: ISkFont;
  const AText: string): Single;
var
  Bounds: TRectF;
begin
  if (AText = '') or (AFont = nil) then
    Exit(0);
  AFont.MeasureText(AText, Bounds);
  Result := Bounds.Width;
end;

// Interpolates the alpha, red, green, and blue channels independently between two colors using a clamped interpolation factor.
function TSkDataGrid.LerpColor(AColorA, AColorB: TAlphaColor; T: Single): TAlphaColor;
var
  Clamped: Single;
  A1, R1, G1, B1, A2, R2, G2, B2: Byte;
  A, R, G, B: Integer;
begin
  Clamped := EnsureRange(T, 0.0, 1.0);
  A1 := (AColorA shr 24) and $FF;
  R1 := (AColorA shr 16) and $FF;
  G1 := (AColorA shr 8) and $FF;
  B1 := AColorA and $FF;

  A2 := (AColorB shr 24) and $FF;
  R2 := (AColorB shr 16) and $FF;
  G2 := (AColorB shr 8) and $FF;
  B2 := AColorB and $FF;

  A := EnsureRange(Round(A1 + (A2 - A1) * Clamped), 0, 255);
  R := EnsureRange(Round(R1 + (R2 - R1) * Clamped), 0, 255);
  G := EnsureRange(Round(G1 + (G2 - G1) * Clamped), 0, 255);
  B := EnsureRange(Round(B1 + (B2 - B1) * Clamped), 0, 255);

  Result := (Cardinal(A) shl 24) or (Cardinal(R) shl 16) or
            (Cardinal(G) shl 8) or Cardinal(B);
end;

// Maps a cell heat value into the configured low-to-high heatmap gradient and applies the configured alpha.
function TSkDataGrid.GetHeatmapColor(ACol: TSkGridColumn; ARow: TSkGridRow;
  AColIndex: Integer): TAlphaColor;
var
  HeatVal, Span, Norm: Single;
  BaseCol: TAlphaColor;
begin
  Result := 0;
  if (ACol = nil) or (not ACol.HeatmapEnabled) or (ACol.HeatmapAlpha = 0) then
    Exit;

  if not ARow.GetCellHeatValue(AColIndex, HeatVal) then
    Exit;

  Span := ACol.HeatmapMaxValue - ACol.HeatmapMinValue;
  if SameValue(Span, 0) then
    Norm := 0.5
  else
    Norm := EnsureRange((HeatVal - ACol.HeatmapMinValue) / Span, 0.0, 1.0);

  BaseCol := LerpColor(ACol.HeatmapLowColor, ACol.HeatmapHighColor, Norm);
  Result := (BaseCol and $00FFFFFF) or (Cardinal(ACol.HeatmapAlpha) shl 24);
end;

// Draws one of the grid built-in icons inside the supplied rectangle using Skia primitives.
procedure TSkDataGrid.DrawBuiltInIcon(const ACanvas: ISkCanvas; AKind: TSkGridIconKind;
  const ARect: TRectF; APaint: ISkPaint);
var
  RRect: ISkRoundRect;
  CX, CY, W, H: Single;
begin
  if AKind = gikNone then
    Exit;

  W := ARect.Width;
  H := ARect.Height;
  CX := ARect.Left + W * 0.5;
  CY := ARect.Top + H * 0.5;

  APaint.Style := TSkPaintStyle.Fill;
  APaint.StrokeWidth := 0;

  case AKind of
    gikApp:
      begin
        RRect := TSkRoundRect.Create(ARect, 4, 4);
        APaint.Color := $FF2563EB;
        ACanvas.DrawRoundRect(RRect, APaint);
        APaint.Color := $FF38BDF8;
        ACanvas.DrawCircle(CX, CY, Min(W, H) * 0.25, APaint);
      end;
    gikFolder:
      begin
        RRect := TSkRoundRect.Create(
          RectF(ARect.Left, ARect.Top + H * 0.22, ARect.Right, ARect.Bottom),
          3, 3);
        APaint.Color := $FFF59E0B;
        ACanvas.DrawRoundRect(RRect, APaint);
      end;
    gikSystem:
      begin
        RRect := TSkRoundRect.Create(ARect, 3, 3);
        APaint.Color := $FF64748B;
        ACanvas.DrawRoundRect(RRect, APaint);
        APaint.Color := $FFFFFFFF;
        ACanvas.DrawCircle(CX, CY, Min(W, H) * 0.22, APaint);
      end;
    gikFile:
      begin
        RRect := TSkRoundRect.Create(ARect, 3, 3);
        APaint.Color := $FF3B82F6;
        ACanvas.DrawRoundRect(RRect, APaint);
      end;
    gikUser:
      begin
        APaint.Color := $FF10B981;
        ACanvas.DrawCircle(CX, ARect.Top + H * 0.34, Min(W, H) * 0.22, APaint);
        RRect := TSkRoundRect.Create(
          RectF(ARect.Left + W * 0.16, ARect.Top + H * 0.58,
                ARect.Right - W * 0.16, ARect.Bottom),
          4, 4);
        ACanvas.DrawRoundRect(RRect, APaint);
      end;
    gikShield:
      begin
        RRect := TSkRoundRect.Create(ARect, 5, 5);
        APaint.Color := $FF8B5CF6;
        ACanvas.DrawRoundRect(RRect, APaint);
      end;
  end;
end;

// Paints the header background, separator, aligned column captions, and the active ascending or descending sort indicator.
procedure TSkDataGrid.DrawHeader(const ACanvas: ISkCanvas; const AHeaderRect: TRectF);
var
  Paint: ISkPaint;
  I: Integer;
  Col: TSkGridColumn;
  CRect: TRectF;
  TextW, TextX, BaselineY: Single;
  IndicatorX, IndicatorY: Single;
  PathBuilder: ISkPathBuilder;
begin
  EnsureFonts;

  Paint := TSkPaint.Create;
  Paint.AntiAlias := True;
  Paint.Color := FHeaderBackgroundColor;
  ACanvas.DrawRect(AHeaderRect, Paint);

  if FShowGridLines then
  begin
    Paint.Color := FRowLineColor;
    Paint.StrokeWidth := 1.0;
    ACanvas.DrawLine(AHeaderRect.Left, AHeaderRect.Bottom, AHeaderRect.Right,
      AHeaderRect.Bottom, Paint);
    Paint.StrokeWidth := 0;
  end;

  BaselineY := AHeaderRect.Top + AHeaderRect.Height * 0.5 + FHeaderFontSize * 0.36;

  for I := 0 to FColumns.Count - 1 do
  begin
    if I >= Length(FColRects) then
      Break;
    Col := FColumns[I];
    CRect := RectF(FColRects[I].Left, AHeaderRect.Top, FColRects[I].Right,
      AHeaderRect.Bottom);

    ACanvas.Save;
    try
      ACanvas.ClipRect(CRect);

      if (I = FSortColumnIndex) and (FSortDirection <> gsdNone) then
        TextW := MeasureTextWidth(FHeaderFont, Col.Caption) + 14
      else
        TextW := MeasureTextWidth(FHeaderFont, Col.Caption);

      case Col.Alignment of
        gaCenter: TextX := CRect.Left + (CRect.Width - TextW) * 0.5;
        gaRight:  TextX := CRect.Right - TextW - 10;
      else
        TextX := CRect.Left + 10;
      end;

      Paint.Color := FHeaderTextColor;
      ACanvas.DrawSimpleText(Col.Caption, TextX, BaselineY, FHeaderFont, Paint);

      if (I = FSortColumnIndex) and (FSortDirection <> gsdNone) then
      begin
        IndicatorX := TextX + MeasureTextWidth(FHeaderFont, Col.Caption) + 4;
        IndicatorY := AHeaderRect.Top + AHeaderRect.Height * 0.5;
        Paint.Color := $FF60A5FA;
        PathBuilder := TSkPathBuilder.Create;
        if FSortDirection = gsdAscending then
        begin
          PathBuilder.MoveTo(IndicatorX, IndicatorY + 4);
          PathBuilder.LineTo(IndicatorX + 8, IndicatorY + 4);
          PathBuilder.LineTo(IndicatorX + 4, IndicatorY - 4);
        end
        else
        begin
          PathBuilder.MoveTo(IndicatorX, IndicatorY - 4);
          PathBuilder.LineTo(IndicatorX + 8, IndicatorY - 4);
          PathBuilder.LineTo(IndicatorX + 4, IndicatorY + 4);
        end;
        PathBuilder.Close;
        ACanvas.DrawPath(PathBuilder.Detach, Paint);
      end;
    finally
      ACanvas.Restore;
    end;
  end;
end;

// Renders one cell according to its column kind, including tree controls, heatmap overlay, text, icons, badges, checkboxes, and action buttons.
procedure TSkDataGrid.DrawCell(const ACanvas: ISkCanvas;
  const AEntry: TSkVisibleRowEntry; AColIndex: Integer; const AColRect: TRectF);
var
  Row: TSkGridRow;
  Col: TSkGridColumn;
  CellRect, IconRect, BoxRect, BadgeRect: TRectF;
  BoxRRect, BadgeRRect: ISkRoundRect;
  Paint: ISkPaint;
  MainText, SubText: string;
  HeatColor, TextCol, SubCol, DotCol: TAlphaColor;
  CurLeft, TextX, MainY, SubY, TextW, BadgeW, BoxSize, BtnW, BtnX: Single;
  IconKind: TSkGridIconKind;
  ActIdx: Integer;
  ActItem: TSkGridActionItem;
begin
  Row := FRows[AEntry.RowIndex];
  Col := FColumns[AColIndex];
  CellRect := RectF(AColRect.Left, AEntry.RowRect.Top, AColRect.Right,
    AEntry.RowRect.Bottom);

  ACanvas.Save;
  try
    ACanvas.ClipRect(CellRect);

    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;

    HeatColor := GetHeatmapColor(Col, Row, AColIndex);
    if HeatColor <> 0 then
    begin
      Paint.Color := HeatColor;
      ACanvas.DrawRect(CellRect, Paint);
    end;

    CurLeft := CellRect.Left + 10;

    // Tree column: draw indent guides and the expand/collapse box.
    // Both the vertical guide line and the horizontal tick are drawn
    // ONLY for Depth > 1 (rows nested under another real process).
    // Depth 1 rows are direct children of the category header and
    // are rendered completely flat (indentation only, no lines).
    if FTreeEnabled and (AColIndex = FTreeColumnIndex) then
    begin
      if AEntry.Depth > 1 then
      begin
        Paint.Color := FTreeLineColor;
        Paint.StrokeWidth := 1.0;

        ACanvas.DrawLine(
          CurLeft + (AEntry.Depth - 0.5) * FTreeIndentWidth,
          CellRect.Top,
          CurLeft + (AEntry.Depth - 0.5) * FTreeIndentWidth,
          CellRect.Bottom,
          Paint
        );

        ACanvas.DrawLine(
          CurLeft + (AEntry.Depth - 0.5) * FTreeIndentWidth,
          CellRect.Top + CellRect.Height * 0.5,
          CurLeft + AEntry.Depth * FTreeIndentWidth,
          CellRect.Top + CellRect.Height * 0.5,
          Paint
        );
        Paint.StrokeWidth := 0;
      end;

      CurLeft := CurLeft + AEntry.Depth * FTreeIndentWidth;

      if AEntry.HasChildren then
      begin
        BoxSize := 12;
        BoxRect := RectF(
          CurLeft,
          CellRect.Top + (CellRect.Height - BoxSize) * 0.5,
          CurLeft + BoxSize,
          CellRect.Top + (CellRect.Height + BoxSize) * 0.5
        );
        BoxRRect := TSkRoundRect.Create(BoxRect, 2, 2);
        Paint.Color := $FF242C3D;
        ACanvas.DrawRoundRect(BoxRRect, Paint);

        Paint.Color := $FFE2E8F0;
        Paint.StrokeWidth := 1.3;
        ACanvas.DrawLine(BoxRect.Left + 2.5, BoxRect.Top + BoxSize * 0.5,
          BoxRect.Right - 2.5, BoxRect.Top + BoxSize * 0.5, Paint);
        if not Row.Expanded then
          ACanvas.DrawLine(BoxRect.Left + BoxSize * 0.5, BoxRect.Top + 2.5,
            BoxRect.Left + BoxSize * 0.5, BoxRect.Bottom - 2.5, Paint);
        Paint.StrokeWidth := 0;

        CurLeft := CurLeft + BoxSize + 6;
      end
      else
        CurLeft := CurLeft + 18;
    end;

    MainText := Row.Cell[AColIndex];
    SubText := Row.SubText[AColIndex];
    TextCol := Row.GetCellColor(AColIndex, Col.TextColor);
    SubCol := Col.SubTextColor;

    case Col.Kind of
      gckCheckbox:
        begin
          BoxSize := 15;
          BoxRect := RectF(
            CellRect.Left + (CellRect.Width - BoxSize) * 0.5,
            CellRect.Top + (CellRect.Height - BoxSize) * 0.5,
            CellRect.Left + (CellRect.Width + BoxSize) * 0.5,
            CellRect.Top + (CellRect.Height + BoxSize) * 0.5
          );
          BoxRRect := TSkRoundRect.Create(BoxRect, 3, 3);
          if FReadOnly then
          begin
            if Row.Checked then Paint.Color := $FF334155 else Paint.Color := $FF1A1F2B;
          end
          else
          begin
            if Row.Checked then Paint.Color := $FF2563EB else Paint.Color := $FF242C3D;
          end;
          ACanvas.DrawRoundRect(BoxRRect, Paint);

          if Row.Checked then
          begin
            Paint.Color := IfThen(FReadOnly, $FF64748B, $FFFFFFFF);
            Paint.StrokeWidth := 1.6;
            ACanvas.DrawLine(BoxRect.Left + 3.5, BoxRect.Top + 7.5,
              BoxRect.Left + 6.5, BoxRect.Bottom - 4.0, Paint);
            ACanvas.DrawLine(BoxRect.Left + 6.5, BoxRect.Bottom - 4.0,
              BoxRect.Right - 3.5, BoxRect.Top + 4.0, Paint);
            Paint.StrokeWidth := 0;
          end;
        end;

      gckIconText:
        begin
          IconKind := Row.GetCellIconKind(AColIndex);
          if IconKind <> gikNone then
          begin
            BoxSize := 16;
            IconRect := RectF(
              CurLeft,
              CellRect.Top + (CellRect.Height - BoxSize) * 0.5,
              CurLeft + BoxSize,
              CellRect.Top + (CellRect.Height + BoxSize) * 0.5
            );
            DrawBuiltInIcon(ACanvas, IconKind, IconRect, Paint);
            CurLeft := CurLeft + BoxSize + 8;
          end;

          TextW := MeasureTextWidth(FCellFont, MainText);
          case Col.Alignment of
            gaCenter: TextX := CurLeft + Max(0.0, (CellRect.Right - CurLeft - TextW) * 0.5);
            gaRight:  TextX := Max(CurLeft, CellRect.Right - TextW - 10);
          else
            TextX := CurLeft;
          end;

          Paint.Color := TextCol;
          Paint.Style := TSkPaintStyle.Fill;
          Paint.StrokeWidth := 0;
          ACanvas.DrawSimpleText(
            MainText,
            TextX,
            CellRect.Top + CellRect.Height * 0.5 + FCellFontSize * 0.36,
            FCellFont,
            Paint
          );
        end;

      gckTwoLine:
        begin
          if SubText <> '' then
          begin
            MainY := CellRect.Top + CellRect.Height * 0.42;
            SubY := MainY + FSubTextFontSize + 3;
          end
          else
          begin
            MainY := CellRect.Top + CellRect.Height * 0.5 + FCellFontSize * 0.36;
            SubY := 0;
          end;

          TextW := MeasureTextWidth(FCellFont, MainText);
          case Col.Alignment of
            gaCenter: TextX := CurLeft + Max(0.0, (CellRect.Right - CurLeft - TextW) * 0.5);
            gaRight:  TextX := Max(CurLeft, CellRect.Right - TextW - 10);
          else
            TextX := CurLeft;
          end;

          Paint.Color := TextCol;
          ACanvas.DrawSimpleText(MainText, TextX, MainY, FCellFont, Paint);

          if SubText <> '' then
          begin
            TextW := MeasureTextWidth(FSubFont, SubText);
            case Col.Alignment of
              gaCenter: TextX := CurLeft + Max(0.0, (CellRect.Right - CurLeft - TextW) * 0.5);
              gaRight:  TextX := Max(CurLeft, CellRect.Right - TextW - 10);
            else
              TextX := CurLeft;
            end;
            Paint.Color := SubCol;
            ACanvas.DrawSimpleText(SubText, TextX, SubY, FSubFont, Paint);
          end;
        end;

      gckStatusDot:
        begin
          DotCol := Row.GetCellColor(AColIndex, Col.DefaultDotColor);
          Paint.Color := DotCol;
          ACanvas.DrawCircle(CurLeft + 4.5, CellRect.Top + CellRect.Height * 0.5,
            4.5, Paint);

          Paint.Color := TextCol;
          ACanvas.DrawSimpleText(
            MainText,
            CurLeft + 15,
            CellRect.Top + CellRect.Height * 0.5 + FCellFontSize * 0.36,
            FCellFont,
            Paint
          );
        end;

      gckBadge:
        begin
          if MainText <> '' then
          begin
            TextW := MeasureTextWidth(FSubFont, MainText);
            BadgeW := TextW + 16;
            BadgeRect := RectF(
              CellRect.Left + (CellRect.Width - BadgeW) * 0.5,
              CellRect.Top + (CellRect.Height - 20) * 0.5,
              CellRect.Left + (CellRect.Width + BadgeW) * 0.5,
              CellRect.Top + (CellRect.Height + 20) * 0.5
            );
            BadgeRRect := TSkRoundRect.Create(BadgeRect, 10, 10);
            Paint.Color := Col.BadgeBgColor;
            ACanvas.DrawRoundRect(BadgeRRect, Paint);

            Paint.Color := Col.BadgeTextColor;
            ACanvas.DrawSimpleText(
              MainText,
              BadgeRect.Left + (BadgeRect.Width - TextW) * 0.5,
              BadgeRect.Top + BadgeRect.Height * 0.5 + FSubTextFontSize * 0.36,
              FSubFont,
              Paint
            );
          end;
        end;

      gckActions:
        begin
          if Col.Actions.Count > 0 then
          begin
            BtnW := 24;
            BtnX := CellRect.Left + (CellRect.Width - Col.Actions.Count * (BtnW + 4) + 4) * 0.5;
            for ActIdx := 0 to Col.Actions.Count - 1 do
            begin
              ActItem := Col.Actions[ActIdx];
              BoxRect := RectF(
                BtnX,
                CellRect.Top + (CellRect.Height - 20) * 0.5,
                BtnX + BtnW,
                CellRect.Top + (CellRect.Height + 20) * 0.5
              );
              BoxRRect := TSkRoundRect.Create(BoxRect, 5, 5);
              Paint.Color := ActItem.BackgroundColor;
              ACanvas.DrawRoundRect(BoxRRect, Paint);

              TextW := MeasureTextWidth(FSubFont, ActItem.Caption);
              Paint.Color := ActItem.Color;
              ACanvas.DrawSimpleText(
                ActItem.Caption,
                BoxRect.Left + (BoxRect.Width - TextW) * 0.5,
                BoxRect.Top + BoxRect.Height * 0.5 + FSubTextFontSize * 0.36,
                FSubFont,
                Paint
              );
              BtnX := BtnX + BtnW + 4;
            end;
          end;
        end;
    else
      TextW := MeasureTextWidth(FCellFont, MainText);
      case Col.Alignment of
        gaCenter: TextX := CellRect.Left + (CellRect.Width - TextW) * 0.5;
        gaRight:  TextX := CellRect.Right - TextW - 10;
      else
        TextX := CurLeft;
      end;

      Paint.Color := TextCol;
      ACanvas.DrawSimpleText(
        MainText,
        TextX,
        CellRect.Top + CellRect.Height * 0.5 + FCellFontSize * 0.36,
        FCellFont,
        Paint
      );
    end;
  finally
    ACanvas.Restore;
  end;
end;

// Clips drawing to the body, lays out visible rows, paints selection/hover/custom backgrounds, renders cells, and draws row separators.
procedure TSkDataGrid.DrawRows(const ACanvas: ISkCanvas; const ABodyRect: TRectF);
var
  I, CIdx, RowIdx: Integer;
  Row: TSkGridRow;
  RowRect: TRectF;
  Paint: ISkPaint;
  IsSelected, IsHover: Boolean;
begin
  EnsureVisibleEntries;
  LayoutVisibleEntries(ABodyRect);

  ACanvas.Save;
  try
    ACanvas.ClipRect(ABodyRect);

    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;

    for I := 0 to High(FVisibleEntries) do
    begin
      RowIdx := FVisibleEntries[I].RowIndex;
      if (RowIdx < 0) or (RowIdx >= FRows.Count) then
        Continue;
      Row := FRows[RowIdx];
      RowRect := FVisibleEntries[I].RowRect;

      if (RowRect.Bottom < ABodyRect.Top) or (RowRect.Top > ABodyRect.Bottom) then
        Continue;

      // Category headers use Tag 1..3 and ParentIndex = -1.
      // Keep them visually neutral even if the user clicks their row.
      IsSelected := (Row.Selected or (RowIdx = FSelectedRowIndex)) and
        not ((Row.ParentIndex = -1) and (Row.Tag >= 1) and (Row.Tag <= 3));
      IsHover := (RowIdx = FHoverRowIndex) and (not IsSelected);

      if IsSelected then
      begin
        Paint.Color := FRowSelectedColor;
        ACanvas.DrawRect(RowRect, Paint);
      end
      else if IsHover then
      begin
        Paint.Color := FRowHoverColor;
        ACanvas.DrawRect(RowRect, Paint);
      end
      else if Row.HasCustomBgColor then
      begin
        Paint.Color := Row.RowBgColor;
        ACanvas.DrawRect(RowRect, Paint);
      end;

      for CIdx := 0 to FColumns.Count - 1 do
        if CIdx < Length(FColRects) then
          DrawCell(ACanvas, FVisibleEntries[I], CIdx, FColRects[CIdx]);

      if FShowGridLines then
      begin
        Paint.Color := FRowLineColor;
        Paint.StrokeWidth := 1.0;
        ACanvas.DrawLine(RowRect.Left, RowRect.Bottom, RowRect.Right,
          RowRect.Bottom, Paint);
        Paint.StrokeWidth := 0;
      end;
    end;
  finally
    ACanvas.Restore;
  end;
end;

// Draws the scrollbar thumb when the content exceeds the available body height.
procedure TSkDataGrid.DrawScrollbar(const ACanvas: ISkCanvas; const ABodyRect: TRectF);
var
  ThumbRRect: ISkRoundRect;
  Paint: ISkPaint;
begin
  if FScrollThumbRect.Width <= 0 then
    Exit;

  ThumbRRect := TSkRoundRect.Create(FScrollThumbRect, 3, 3);
  Paint := TSkPaint.Create;
  Paint.AntiAlias := True;
  Paint.Color := FScrollThumbColor;
  ACanvas.DrawRoundRect(ThumbRRect, Paint);
end;

// Renders the complete rounded grid surface, optionally through an opacity layer, including header, rows, scrollbar, and border.
procedure TSkDataGrid.DrawTo(const ACanvas: ISkCanvas; const ARect: TRectF;
  const AOpacity: Single);
var
  R, HeaderRect, BodyRect: TRectF;
  CardRRect: ISkRoundRect;
  Paint, LayerPaint: ISkPaint;
  UsedLayer: Boolean;
  HdrH: Single;
begin
  if AOpacity <= 0 then
    Exit;

  EnsureFonts;

  UsedLayer := False;
  if AOpacity < 1 then
  begin
    LayerPaint := TSkPaint.Create;
    LayerPaint.Alpha := Round(AOpacity * 255);
    ACanvas.SaveLayer(LayerPaint);
    UsedLayer := True;
  end;

  try
    R := ARect;
    CardRRect := TSkRoundRect.Create(R, FCornerRadius, FCornerRadius);

    ACanvas.Save;
    try
      ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);

      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FBackgroundColor;
      ACanvas.DrawRoundRect(CardRRect, Paint);

      if FShowHeader then
        HdrH := FHeaderHeight
      else
        HdrH := 0;

      HeaderRect := RectF(R.Left, R.Top, R.Right, R.Top + HdrH);
      BodyRect := RectF(R.Left, R.Top + HdrH, R.Right, R.Bottom);

      EnsureVisibleEntries;
      ComputeColumnRects(BodyRect);

      if FShowHeader and (HdrH > 0) then
        DrawHeader(ACanvas, HeaderRect);

      if (BodyRect.Width > 8) and (BodyRect.Height > 8) then
      begin
        DrawRows(ACanvas, BodyRect);
        DrawScrollbar(ACanvas, BodyRect);
      end;
    finally
      ACanvas.Restore;
    end;

    if FShowBorder and (FBorderWidth > 0) then
    begin
      Paint := TSkPaint.Create;
      Paint.AntiAlias := True;
      Paint.Color := FBorderColor;
      Paint.StrokeWidth := FBorderWidth;
      Paint.Style := TSkPaintStyle.Stroke;
      ACanvas.DrawRoundRect(CardRRect, Paint);
    end;
  finally
    if UsedLayer then
      ACanvas.Restore;
  end;
end;

// Forwards the control drawing request to DrawTo using the destination rectangle and requested opacity.
procedure TSkDataGrid.Draw(const ACanvas: ISkCanvas; const ADest: TRectF;
  const AOpacity: Single);
begin
  DrawTo(ACanvas, ADest, AOpacity);
end;

// Marks column geometry stale after a resize and requests a repaint so the layout is recalculated.
procedure TSkDataGrid.Resize;
begin
  inherited;
  FColRectsDirty := True;
  RefreshControl;
end;

// Refreshes the VCL control only when its window handle has already been created.
procedure TSkDataGrid.RefreshControl;
begin
  if HandleAllocated then
    Redraw;
end;

// Uses an immediate redraw at design time and a normal refresh at runtime.
procedure TSkDataGrid.ForceDesignRepaint;
begin
  if csDesigning in ComponentState then
  begin
    if HandleAllocated then
    begin
      Redraw;
      Invalidate;
    end;
  end
  else
    RefreshControl;
end;

// Handles the VCL designer hit-test message so the grid can participate correctly in design-time selection.
procedure TSkDataGrid.CMDesignHitTest(var Message: TCMDesignHitTest);
begin
  Message.Result := 0;
end;

// Clears the hover-row state when the pointer leaves the control and repaints if necessary.
procedure TSkDataGrid.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if FHoverRowIndex <> -1 then
  begin
    FHoverRowIndex := -1;
    RefreshControl;
  end;
end;

// Finds the underlying row index whose visible row rectangle contains the supplied point.
function TSkDataGrid.HitTestRow(const APt: TPointF): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(FVisibleEntries) do
    if FVisibleEntries[I].RowRect.Contains(APt) then
      Exit(FVisibleEntries[I].RowIndex);
end;

// Finds the column whose cached rectangle contains the supplied horizontal coordinate.
function TSkDataGrid.HitTestColumn(const APt: TPointF): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(FColRects) do
    if (APt.X >= FColRects[I].Left) and (APt.X <= FColRects[I].Right) then
      Exit(I);
end;

// Main message handler: mouse (hover, drag scrollbar, click, sort,
// expand/collapse, checkbox, actions, selection) and keyboard
// navigation.
// Processes mouse wheel, pointer movement, scrollbar dragging, header sorting, tree expansion, checkbox/action clicks, row selection, and keyboard navigation before delegating unhandled messages to VCL.
procedure TSkDataGrid.WndProc(var Message: TMessage);
var
  Pt: TPointF;
  I, HitRow, HitCol, ActIdx: Integer;
  WheelDelta: SmallInt;
  Col: TSkGridColumn;
  Row: TSkGridRow;
  CellRect, BtnRect: TRectF;
  BtnW, BtnX: Single;
  CIdx: Integer;
  HdrH: Single;
  CurPos: TPoint;
  ThumbH, TrackH, NewScrollY: Single;
  ThumbRectExpanded: TRectF;
begin
  case Message.Msg of
    WM_MOUSEWHEEL:
      begin
        WheelDelta := SmallInt(HiWord(Message.WParam));
        SetScrollY(FScrollY - (WheelDelta / WHEEL_DELTA) * (FRowHeight * 2.0));
        Message.Result := 1;
        Exit;
      end;

    WM_MOUSEMOVE:
      begin
        GetCursorPos(CurPos);
        Pt := TPointF.Create(
            Integer(SmallInt(LongRec(Message.LParam).Lo)),
            Integer(SmallInt(LongRec(Message.LParam).Hi)));

        // Drag scrollbar thumb
        if FDraggingScroll then
        begin
          if (FLastBodyRect.Height > 0) and (FScrollThumbRect.Height > 0) then
          begin
            ThumbH := FScrollThumbRect.Height;
            TrackH := Max(1.0, FLastBodyRect.Height - ThumbH);
            NewScrollY := ((Pt.Y - FLastBodyRect.Top - FDragStartY)
              / TrackH) * FMaxScrollY;
            SetScrollY(NewScrollY);
          end;
          Message.Result := 1;
          Exit;
        end;

        // Hover row
        HitRow := HitTestRow(Pt);
        if HitRow <> FHoverRowIndex then
        begin
          FHoverRowIndex := HitRow;
          RefreshControl;
        end;
        inherited WndProc(Message);
        Exit;
      end;

    WM_LBUTTONDOWN:
      begin
        GetCursorPos(CurPos);
        Pt := TPointF.Create(
            Integer(SmallInt(LongRec(Message.LParam).Lo)),
            Integer(SmallInt(LongRec(Message.LParam).Hi)));

        if FInPlaceUpdate then
        begin
          inherited WndProc(Message);
          Exit;
        end;

        // Ensure body rect is valid
        if FLastBodyRect.Height <= 0 then
        begin
          if FShowHeader then
            HdrH := FHeaderHeight
          else
            HdrH := 0;
          FLastBodyRect := RectF(0, HdrH, ClientWidth, ClientHeight);
        end;
        LayoutVisibleEntries(FLastBodyRect);

        // 1) Scrollbar thumb — check first (with 4px tolerance).
        if FScrollThumbRect.Width > 0 then
        begin
          ThumbRectExpanded := RectF(
            FScrollThumbRect.Left - 4,
            FScrollThumbRect.Top - 4,
            FScrollThumbRect.Right + 4,
            FScrollThumbRect.Bottom + 4
          );
          if ThumbRectExpanded.Contains(Pt) then
          begin
            FDraggingScroll := True;
            // Keep the pointer offset from the top of the thumb. The thumb
            // moves after every SetScrollY/paint; using its current Top in
            // the drag calculation causes runaway movement.
            FDragStartY := Pt.Y - FScrollThumbRect.Top;
            FDragStartScrollY := FScrollY;
            SetCapture(Handle);
            Message.Result := 1;
            Exit;
          end;
        end;

        // 2) Scrollbar track click — page up/down
        if (FScrollThumbRect.Width > 0) and (FLastBodyRect.Height > 0) and
           (Pt.X >= FScrollThumbRect.Left - 4) and (Pt.X <= FScrollThumbRect.Right + 4) and
           (Pt.Y >= FLastBodyRect.Top) and (Pt.Y <= FLastBodyRect.Bottom) then
        begin
          if Pt.Y < FScrollThumbRect.Top then
            SetScrollY(FScrollY - FLastBodyRect.Height * 0.9)
          else if Pt.Y > FScrollThumbRect.Bottom then
            SetScrollY(FScrollY + FLastBodyRect.Height * 0.9);
          Message.Result := 1;
          Exit;
        end;

        // 3) Header click — toggle sort
        if FShowHeader then
          HdrH := FHeaderHeight
        else
          HdrH := 0;
        if Pt.Y < HdrH then
        begin
          HitCol := HitTestColumn(Pt);
          if (HitCol >= 0) and (HitCol < FColumns.Count) then
          begin
            if FSortColumnIndex = HitCol then
            begin
              if FSortDirection = gsdAscending then
                SetSortIndicator(HitCol, gsdDescending)
              else
                SetSortIndicator(HitCol, gsdAscending);
            end
            else
              SetSortIndicator(HitCol, gsdAscending);

            if Assigned(FOnColumnSort) then
              FOnColumnSort(Self, FSortColumnIndex, FSortDirection);
          end;
          Message.Result := 1;
          Exit;
        end;

        // 4) Row hit-test
        HitRow := HitTestRow(Pt);
        if HitRow < 0 then
        begin
          inherited WndProc(Message);
          Exit;
        end;

        Row := FRows[HitRow];

        // 5) Expand/collapse toggle
        if FTreeEnabled and (Length(FColRects) > 0) then
        begin
          CIdx := Min(FTreeColumnIndex, High(FColRects));
          if CIdx >= 0 then
          begin
            for I := 0 to High(FVisibleEntries) do
              if FVisibleEntries[I].RowIndex = HitRow then
              begin
                if FVisibleEntries[I].HasChildren and
                   (Pt.X <= FColRects[CIdx].Left +
                     (FVisibleEntries[I].Depth + 2) * FTreeIndentWidth + 16) then
                begin
                  Row.Expanded := not Row.Expanded;
                  RebuildVisibleEntries;
                  RefreshControl;
                  Message.Result := 1;
                  Exit;
                end;
                Break;
              end;
          end;
        end;

        // 6) Checkbox / Actions column
        HitCol := HitTestColumn(Pt);
        if (HitCol >= 0) and (HitCol < FColumns.Count) then
        begin
          Col := FColumns[HitCol];
          CellRect := RectF(FColRects[HitCol].Left, 0, FColRects[HitCol].Right, 0);
          for I := 0 to High(FVisibleEntries) do
            if FVisibleEntries[I].RowIndex = HitRow then
            begin
              CellRect := RectF(FColRects[HitCol].Left, FVisibleEntries[I].RowRect.Top,
                FColRects[HitCol].Right, FVisibleEntries[I].RowRect.Bottom);
              Break;
            end;

          if (Col.Kind = gckCheckbox) and (not FReadOnly) then
          begin
            Row.Checked := not Row.Checked;
            RefreshControl;
            if Assigned(FOnRowCheck) then
              FOnRowCheck(Self, HitRow, Row.Checked);
            Message.Result := 1;
            Exit;
          end;

          if (Col.Kind = gckActions) and (Col.Actions.Count > 0) and
             (not FReadOnly) then
          begin
            BtnW := 24;
            BtnX := CellRect.Left + (CellRect.Width -
              Col.Actions.Count * (BtnW + 4) + 4) * 0.5;
            for ActIdx := 0 to Col.Actions.Count - 1 do
            begin
              BtnRect := RectF(BtnX, CellRect.Top + (CellRect.Height - 20) * 0.5,
                BtnX + BtnW, CellRect.Top + (CellRect.Height + 20) * 0.5);
              if BtnRect.Contains(Pt) then
              begin
                if Assigned(FOnActionClick) then
                  FOnActionClick(Self, HitRow, HitCol, ActIdx,
                    Col.Actions[ActIdx].Caption);
                Message.Result := 1;
                Exit;
              end;
              BtnX := BtnX + BtnW + 4;
            end;
          end;
        end;

        // 7) Default: select the row
        if not FReadOnly then
        begin
          if not FMultiSelect then
          begin
            for CIdx := 0 to FRows.Count - 1 do
              if FRows[CIdx].Selected then
                FRows[CIdx].Selected := False;
          end;
          Row.Selected := True;
          SetSelectedRowIndex(HitRow);
        end;
        Message.Result := 1;
        Exit;
      end;

    WM_LBUTTONUP:
      begin
        if FDraggingScroll then
        begin
          FDraggingScroll := False;
          ReleaseCapture;
          Message.Result := 1;
          Exit;
        end;
        inherited WndProc(Message);
        Exit;
      end;

    WM_CAPTURECHANGED:
      begin
        FDraggingScroll := False;
        inherited WndProc(Message);
        Exit;
      end;

    WM_KEYDOWN:
      begin
        if FReadOnly then
        begin
          inherited WndProc(Message);
          Exit;
        end;
        case Message.WParam of
          VK_DOWN:
            begin
              if (FSelectedRowIndex < 0) or (FSelectedRowIndex < FRows.Count - 1) then
                SetSelectedRowIndex(FSelectedRowIndex + 1);
              Message.Result := 1;
              Exit;
            end;
          VK_UP:
            begin
              if FSelectedRowIndex > 0 then
                SetSelectedRowIndex(FSelectedRowIndex - 1);
              Message.Result := 1;
              Exit;
            end;
          VK_HOME:
            begin
              if FRows.Count > 0 then
                SetSelectedRowIndex(0);
              Message.Result := 1;
              Exit;
            end;
          VK_END:
            begin
              if FRows.Count > 0 then
                SetSelectedRowIndex(FRows.Count - 1);
              Message.Result := 1;
              Exit;
            end;
          VK_PRIOR:
            begin
              SetSelectedRowIndex(Max(0, FSelectedRowIndex - 10));
              Message.Result := 1;
              Exit;
            end;
          VK_NEXT:
            begin
              SetSelectedRowIndex(Min(FRows.Count - 1, FSelectedRowIndex + 10));
              Message.Result := 1;
              Exit;
            end;
        end;
        inherited WndProc(Message);
        Exit;
      end;
  end;

  inherited WndProc(Message);
end;

procedure TSkDataGrid.SetBackgroundColor(const Value: TAlphaColor);
begin
  if FBackgroundColor <> Value then
  begin
    FBackgroundColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetHeaderBackgroundColor(const Value: TAlphaColor);
begin
  if FHeaderBackgroundColor <> Value then
  begin
    // Stores the fill color used for the column-header area, visually separating captions from data rows.
    FHeaderBackgroundColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetHeaderTextColor(const Value: TAlphaColor);
begin
  if FHeaderTextColor <> Value then
  begin
    // Stores the foreground color used to draw column captions.
    FHeaderTextColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    // Stores the color used for the optional outer rounded border.
    FBorderColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetRowLineColor(const Value: TAlphaColor);
begin
  if FRowLineColor <> Value then
  begin
    // Stores the color used for horizontal row separators and the separator below the header.
    FRowLineColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetRowHoverColor(const Value: TAlphaColor);
begin
  if FRowHoverColor <> Value then
  begin
    // Stores the background color applied to the row currently under the mouse pointer.
    FRowHoverColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetRowSelectedColor(const Value: TAlphaColor);
begin
  if FRowSelectedColor <> Value then
  begin
    // Stores the background color applied to the selected row.
    FRowSelectedColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetTreeLineColor(const Value: TAlphaColor);
begin
  if FTreeLineColor <> Value then
  begin
    // Stores the color of vertical and horizontal hierarchy guide lines in the tree column.
    FTreeLineColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetScrollThumbColor(const Value: TAlphaColor);
begin
  if FScrollThumbColor <> Value then
  begin
    // Stores the fill color used to draw the vertical scrollbar thumb.
    FScrollThumbColor := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    // Stores the radius of the rounded outer grid shape and its clipping boundary.
    FCornerRadius := Max(0, Value);
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetBorderWidth(const Value: Single);
begin
  if not SameValue(FBorderWidth, Value) then
  begin
    // Stores the thickness of the outer border when border drawing is enabled.
    FBorderWidth := Max(0, Value);
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetShowBorder(const Value: Boolean);
begin
  if FShowBorder <> Value then
  begin
    // Controls whether the outer rounded outline is drawn.
    FShowBorder := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetShowGridLines(const Value: Boolean);
begin
  if FShowGridLines <> Value then
  begin
    // Controls whether horizontal separators are drawn between rows and below the header.
    FShowGridLines := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetShowHeader(const Value: Boolean);
begin
  if FShowHeader <> Value then
  begin
    // Controls whether the grid reserves space for and renders the column header.
    FShowHeader := Value;
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetTreeEnabled(const Value: Boolean);
begin
  if FTreeEnabled <> Value then
  begin
    // Enables hierarchical row visibility, indentation, and expand/collapse controls.
    FTreeEnabled := Value;
    RebuildVisibleEntries;
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetTreeColumnIndex(const Value: Integer);
begin
  if FTreeColumnIndex <> Value then
  begin
    // Identifies the column that hosts the hierarchy indentation and expand/collapse controls.
    FTreeColumnIndex := Max(0, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetTreeIndentWidth(const Value: Single);
begin
  if not SameValue(FTreeIndentWidth, Value) then
  begin
    // Stores the horizontal indentation increment applied for each tree depth level.
    FTreeIndentWidth := Max(8, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetMultiSelect(const Value: Boolean);
begin
  if FMultiSelect <> Value then
  begin
    // Controls whether selecting a row leaves other selected rows selected.
    FMultiSelect := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetReadOnly(const Value: Boolean);
begin
  if FReadOnly <> Value then
  begin
    // Prevents user interaction from changing selection, checkbox states, or invoking row actions.
    FReadOnly := Value;
    RefreshControl;
  end;
end;

procedure TSkDataGrid.SetHeaderHeight(const Value: Single);
begin
  if not SameValue(FHeaderHeight, Value) then
  begin
    // Stores the vertical space reserved for the column header.
    FHeaderHeight := Max(20, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetRowHeight(const Value: Single);
begin
  if not SameValue(FRowHeight, Value) then
  begin
    // Stores the height assigned to each visible row.
    FRowHeight := Max(20, Value);
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetHeaderFontSize(const Value: Single);
begin
  if not SameValue(FHeaderFontSize, Value) then
  begin
    // Stores the font size used for column captions.
    FHeaderFontSize := Max(7, Value);
    FFontsDirty := True;
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetCellFontSize(const Value: Single);
begin
  if not SameValue(FCellFontSize, Value) then
  begin
    // Stores the font size used for primary cell text.
    FCellFontSize := Max(7, Value);
    FFontsDirty := True;
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetSubTextFontSize(const Value: Single);
begin
  if not SameValue(FSubTextFontSize, Value) then
  begin
    // Stores the smaller font size used for secondary text, badges, and action captions.
    FSubTextFontSize := Max(6, Value);
    FFontsDirty := True;
    ForceDesignRepaint;
  end;
end;

procedure TSkDataGrid.SetColumns(const Value: TSkGridColumns);
begin
  FColumns.Assign(Value);
  FColRectsDirty := True;
  ForceDesignRepaint;
end;

procedure TSkDataGrid.SetRows(const Value: TSkGridRows);
begin
  FRows.Assign(Value);
  RebuildVisibleEntries;
  ForceDesignRepaint;
end;

procedure TSkDataGrid.SetSelectedRowIndex(const Value: Integer);
var
  OldIdx: Integer;
  I: Integer;
begin
  if FSelectedRowIndex <> Value then
  begin
    OldIdx := FSelectedRowIndex;
    FSelectedRowIndex := Value;
    if (not FMultiSelect) and (OldIdx >= 0) and (OldIdx < FRows.Count) then
      FRows[OldIdx].Selected := False;
    if (FSelectedRowIndex >= 0) and (FSelectedRowIndex < FRows.Count) then
    begin
      FRows[FSelectedRowIndex].Selected := True;
      if (Length(FVisibleEntries) > 0) and (FLastBodyRect.Height > 0) then
      begin
        for I := 0 to High(FVisibleEntries) do
          if FVisibleEntries[I].RowIndex = FSelectedRowIndex then
          begin
            if FVisibleEntries[I].RowRect.Top < FLastBodyRect.Top then
              SetScrollY(FScrollY - (FLastBodyRect.Top - FVisibleEntries[I].RowRect.Top))
            else if FVisibleEntries[I].RowRect.Bottom > FLastBodyRect.Bottom then
              SetScrollY(FScrollY + (FVisibleEntries[I].RowRect.Bottom - FLastBodyRect.Bottom));
            Break;
          end;
      end;
    end;
    RefreshControl;
    if (FSelectedRowIndex >= 0) and (FSelectedRowIndex < FRows.Count) and
       Assigned(FOnRowSelect) then
      FOnRowSelect(Self, FSelectedRowIndex, FRows[FSelectedRowIndex]);
  end;
end;

procedure TSkDataGrid.SetScrollY(const Value: Single);
var
  Clamped: Single;
begin
  Clamped := EnsureRange(Value, 0.0, FMaxScrollY);
  if not SameValue(FScrollY, Clamped) then
  begin
    FScrollY := Clamped;
    RefreshControl;
  end;
end;

end.
