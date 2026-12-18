unit Forms.MainForm;

interface

uses
  App.WindowTheme,
  Winapi.Messages,
  Winapi.Windows,
  Winapi.TlHelp32,
  Winapi.Dwmapi,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Math,
  System.SyncObjs,
  System.Diagnostics,
  System.TypInfo,
  System.Generics.Collections,
  System.Generics.Defaults,
  System.StrUtils,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Dialogs,
  Vcl.ExtCtrls,
  Vcl.Graphics,
  Vcl.Skia,
  System.Skia,
  mySkiaControls.Types,
  mySkiaControls.Icons,
  mySkiaControls.Card,
  mySkiaControls.Chart,
  mySkiaControls.ProgressBarStatus,
  mySkiaControls.DataGrid,
  mySkiaControls.Button,
  Forms.SettingsDialog,
  Forms.ProcessDetailsDialog,
  Forms.ProcessActionDialog;

const
  // Private window message used to start the worker after the form's first paint.
  WM_START_TELEMETRY = WM_APP + 101;
  // Default UI refresh interval in milliseconds.
  UiUpdateIntervalMs = 1500;
  // Initial maximum number of process rows requested for the grid.
  InitialProcessRowsPage = 2048;
  // Number of additional process rows requested when the user scrolls near the end.
  ProcessRowsPageStep = 256;
  // Upper bound for process rows to avoid unbounded grid construction.
  MaxProcessRowsCap = 2048;
  // Minimum system CPU-time delta (100-nanosecond units) required for a meaningful process CPU calculation.
  MinCpuDelta100ns = 5000000;

type
  // High-level group used to organize processes in the grid: visible applications, background work, or
  // operating-system activity.
  TProcessCategory = (pcApps, pcBackgrounds, pcSystem);

  // One process as captured during a telemetry pass. The record keeps identity, hierarchy, resource usage,
  // owner, and display classification together.
  TProcessSample = record
    // Executable image name used for display and process identification.
    Name: string;
    // Windows process identifier; the primary key used to query and select this process.
    Pid: Cardinal;
    // PID of the parent process, used to reconstruct process hierarchy.
    ParentPid: Cardinal;
    // PID of the top-level application process to which this process is grouped.
    // Root process ID used to associate this process with its owning application, when known.
    AppRootPid: Cardinal;
    // Total CPU utilization percentage at the time of this snapshot.
    CpuPct: Single;
    // Process memory amount in megabytes, using the memory metric collected by the process enumerator.
    MemMB: Single;
    // Number of threads reported for this process.
    Threads: Cardinal;
    // Account name associated with the process token.
    User: string;
    // Human-readable process status shown in the grid.
    Status: string;
    // Display group assigned by the process classifier.
    Category: TProcessCategory;
  end;

  // Cumulative CPU-time baseline for one PID. Comparing consecutive values produces CPU usage for the
  // interval between samples.
  TProcCpuPrev = record
    // Process identifier whose cumulative CPU times are cached.
    Pid: Cardinal;
    // Cumulative kernel-mode execution time for this process, in Windows 100-nanosecond units.
    KernelTime: UInt64;
    // Cumulative user-mode execution time for this process, in Windows 100-nanosecond units.
    UserTime: UInt64;
  end;

  // Immutable-style data packet passed from the worker thread to the UI thread. It contains one timestamped
  // system sample and its process list.
  TTelemetrySnapshot = record
    // Local sample time used to identify when this snapshot was collected.
    Timestamp: TDateTime;
    // Total CPU utilization percentage at the time of this snapshot.
    CpuPct: Single;
    // Physical memory utilization percentage at the time of this snapshot.
    RamPct: Single;
    // Physical-disk throughput in megabytes per second.
    DiskMBs: Single;
    // Percentage of the sampling interval during which the physical disk was active.
    DiskActivePct: Single;
    // Average disk transfer latency in milliseconds.
    DiskLatencyMs: Single;
    // Combined network receive/transmit throughput in megabytes per second.
    NetMBs: Single;
    // Time spent building this snapshot, in milliseconds.
    CollectMs: Int64;
    // Number of process entries included in the snapshot.
    ProcessCount: Integer;
    // Flat process records collected for this snapshot.
    Processes: TArray<TProcessSample>;
  end;

  TMainForm = class;

  // Collects system and process telemetry away from the VCL thread, then queues completed snapshots for
  // safe UI application.
  TTelemetryWorkerThread = class(TThread)
  private
    // Form that receives completed snapshots and provides the synchronized telemetry collection routines.
    FOwner: TMainForm;
    // Interruptible wait handle used for interval timing, immediate refresh requests, and worker shutdown.
    FWakeEvent: TEvent;
    // Delay between regular telemetry samples, in milliseconds.
    FIntervalMs: Cardinal;
    // One-shot request that makes Execute skip its normal wait and collect a sample immediately.
    FForceOnce: Boolean;

    // Dynamically loaded PDH library handle; zero means the library is not available.
    FPdhDll: HMODULE;
    // Dynamically resolved PDH entry point used to create a counter query.
    FPdhOpenQuery: function(szDataSource: PWideChar; dwUserData: DWORD_PTR;
      var phQuery: THandle): LongInt; stdcall;
    // Dynamically resolved PDH entry point used to add a counter by its English path.
    FPdhAddEnglishCounter: function(hQuery: THandle; szFullPath: PWideChar;
      dwUserData: DWORD_PTR; var phCounter: THandle): LongInt; stdcall;
    // Dynamically resolved PDH entry point that refreshes all counters in the query.
    FPdhCollectQueryData: function(hQuery: THandle): LongInt; stdcall;
    // Dynamically resolved PDH entry point that reads a formatted counter value.
    FPdhGetFormattedCounterValue: function(hCounter: THandle; dwFormat: DWORD;
      lpdwType: PDWORD; pValue: Pointer): LongInt; stdcall;
    // Dynamically resolved PDH entry point used to release the query and its counter handles.
    FPdhCloseQuery: function(hQuery: THandle): LongInt; stdcall;

    // PDH query containing the disk performance counters collected together.
    FPdhQuery: THandle;
    // Counter handle for total physical-disk bytes transferred per second.
    FPdhDiskBytesCounter: THandle;
    // Counter handle for the percentage of time the physical disk is active.
    FPdhDiskActiveCounter: THandle;
    // Counter handle for average disk transfer time, returned by PDH in seconds.
    FPdhLatencyCounter: THandle;
    // Indicates that the PDH query and at least one disk counter are ready for sampling.
    FPdhReady: Boolean;

    procedure InitPdh;
    procedure ClosePdh;
    procedure ReadDiskCounters(out ADiskMBs, ADiskActivePct,
      ALatencyMs: Single);
  protected
    procedure Execute; override;
    procedure TerminatedSet; override;
  public
    constructor Create(AOwner: TMainForm; AIntervalMs: Cardinal);
    destructor Destroy; override;
    procedure TriggerNow;
    procedure SetIntervalMs(AIntervalMs: Cardinal);
  end;

  // Main dashboard form: owns the visual controls, telemetry state, process caches, sorting, and
  // worker-thread coordination.
  TMainForm = class(TForm)
    // VCL timer that requests regular worker samples and tracks the configured refresh interval.
    Timer: TTimer;
    // Summary card showing current CPU usage and its recent sparkline.
    CardCpu: TSkCard;
    // Summary card showing current physical-memory usage and its recent sparkline.
    CardMem: TSkCard;
    // Summary card showing disk throughput and its recent trend.
    CardDisk: TSkCard;
    // Summary card showing combined network throughput and its recent trend.
    CardNet: TSkCard;
    // Time-series chart displaying the system metrics supplied by ChartQueryMetricValue.
    Chart: TSkChart;
    // Progress indicator for current total CPU utilization.
    ProgCpu: TSkProgressBarStatus;
    // Progress indicator for current physical-memory utilization.
    ProgMem: TSkProgressBarStatus;
    // Progress indicator for disk active time, with average latency shown as supporting text.
    ProgDisk: TSkProgressBarStatus;
    // Process table grouped by application/background/system category.
    Grid: TSkDataGrid;
    // Button that requests an immediate telemetry sample and grid refresh.
    BtnRefresh: TSkButton;
    // Button that opens the dashboard settings dialog.
    BtnSettings: TSkButton;
    // Button that opens details for the selected process row.
    BtnDetails: TSkButton;
    // Button that starts the selected-process termination workflow.
    BtnTerminate: TSkButton;
    // Skia paint box responsible for drawing the application branding.
    BrandBox: TSkPaintBox;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure BtnRefreshClick(Sender: TObject);
    procedure BtnSettingsClick(Sender: TObject);
    procedure BtnDetailsClick(Sender: TObject);
    procedure BtnTerminateClick(Sender: TObject);
    procedure ChartQueryMetricValue(Sender: TObject;
      ASeries: TSkChartSeriesItem; AMetric: TSkChartSeriesMetric;
      var AValue: Single; var AAccept: Boolean);
    procedure BrandBoxDraw(ASender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
  private
    // Protects state shared by the UI thread and telemetry worker, including trigger flags and process-row
    // limits.
    FCritSec: TCriticalSection;

    // Latest total CPU percentage copied from the worker snapshot.
    FCpu: Single;
    // Latest physical-memory usage percentage.
    FRam: Single;
    // Latest physical-disk throughput in MB/s.
    FDiskMBs: Single;
    // Latest physical-disk active-time percentage.
    FDiskActivePct: Single;
    // Latest average disk transfer latency in milliseconds.
    FDiskLatencyMs: Single;
    // Latest combined network throughput in MB/s.
    FNetMBs: Single;

    // Rolling CPU samples used by the chart and card trend indicator.
    FCpuHistory: TArray<Single>;
    // Rolling RAM percentage samples used for chart and trend presentation.
    FRamHistory: TArray<Single>;
    // Rolling disk activity samples used by the dashboard history display.
    FDiskHistory: TArray<Single>;
    // Rolling network-throughput samples used by the chart and trend presentation.
    FNetHistory: TArray<Single>;

    // Indicates whether the previous system CPU counters are available for delta calculations.
    FHasPrevCpuTimes: Boolean;
    // Previous cumulative idle time from the system CPU counters.
    FPrevIdle: UInt64;
    // Previous cumulative kernel time from the system CPU counters.
    FPrevKernel: UInt64;
    // Previous cumulative user time from the system CPU counters.
    FPrevUser: UInt64;
    // Per-PID cumulative CPU-time baselines required to calculate process CPU percentages between snapshots.
    FPrevProcTimes: TDictionary<Cardinal, TProcCpuPrev>;
    // Set of PIDs encountered in the current enumeration; used to prune obsolete CPU baselines.
    FSeenPids: TDictionary<Cardinal, Byte>;

    // Indicates whether a baseline network byte count has been captured.
    FHasPrevNet: Boolean;
    // Previous sum of received and transmitted bytes across non-loopback interfaces.
    FPrevNetBytes: UInt64;
    // Measures the elapsed time between network byte-counter samples.
    FNetTimer: TStopwatch;
    // Reusable memory buffer for the variable-sized MIB interface table returned by IP Helper.
    FNetBuf: TBytes;

    // Cache mapping security identifiers to readable account names, avoiding repeated Windows account lookups.
    FUserCacheBySid: TDictionary<string, string>;
    // Fallback cache for process-owner names when a SID-based lookup is unavailable.
    FPidUserFallbackCache: TDictionary<Cardinal, string>;
    // Set of process IDs identified as application roots or members of visible applications.
    FAppPids: TDictionary<Cardinal, Byte>;
    // Set of root PIDs associated with top-level visible application windows.
    FVisibleAppRootPids: TDictionary<Cardinal, Byte>;

    // Most recently collected flat process list, retained for selection, sorting, and details operations.
    FSnapProcesses: TArray<TProcessSample>;

    // Index of the process-grid column currently used for sorting.
    FSortColumn: Integer;
    // True for ascending order and False for descending order in the active sort column.
    FSortAscending: Boolean;

    // Background thread responsible for periodic system and process sampling.
    FWorker: TTelemetryWorkerThread;
    // Prevents the worker from being created and started more than once.
    FWorkerStarted: Boolean;
    // Tracks completion of the first real form paint so telemetry startup can be deferred until the UI is
    // visible.
    FFirstPaintDone: Boolean;
    // Shutdown guard checked by worker and queued callbacks to prevent access to form controls during
    // destruction.
    FDestroying: Boolean;
    // Indicates interactive window movement/resizing; snapshots can be deferred to avoid repeated expensive
    // UI updates.
    FIsMovingOrSizing: Boolean;
    // Marks whether a newer worker snapshot is waiting to be applied after interactive resizing ends.
    FHasPendingSnapshot: Boolean;
    // Latest deferred snapshot retained while the form is being moved or resized.
    FPendingSnapshot: TTelemetrySnapshot;
    // Requests a full grid redraw on the next safe UI update, for example after increasing the process row
    // limit.
    FForceGridRedrawNext: Boolean;
    // Original form caption retained when the live process or telemetry status temporarily changes the title.
    FBaseCaption: string;
    // Guards snapshot application against overlapping or re-entrant UI update paths.
    FApplyingSnapshot: Boolean;
    // Tick count of the previous UI update, used to measure elapsed time between dashboard refreshes.
    FLastUiTick: UInt64;
    // Maximum number of process records requested for the current grid page.
    FProcessRowLimit: Integer;
    // Number of processes returned by the latest snapshot; reaching the row limit indicates that more may
    // be available.
    FLastSnapshotProcCount: Integer;
    // Tick count of the last row-limit expansion request, used to throttle repeated requests while scrolling.
    FLastScrollRequestTick: UInt64;
    // Original grid window procedure saved before installing the form's scrolling hook; it must be restored
    // during shutdown.
    FOldGridWndProc: TWndMethod;
    // Previously applied timer interval, allowing the form to avoid unnecessary interval reconfiguration.
    FLastTimerInterval: Cardinal;

    procedure GridWndProcHook(var Message: TMessage);
    procedure CheckAndExpandProcessLimitOnScroll;

    procedure WMEnterSizeMove(var Msg: TMessage); message WM_ENTERSIZEMOVE;
    procedure WMExitSizeMove(var Msg: TMessage); message WM_EXITSIZEMOVE;
    procedure WMPaint(var Msg: TWMPaint); message WM_PAINT;
    procedure WMStartTelemetry(var Msg: TMessage); message WM_START_TELEMETRY;

    function ReadNetMBs: Single;
    procedure CollectVisibleAppPids(const AAppPids: TDictionary<Cardinal, Byte>;
      const AProcs: TArray<TProcessSample>);
    function ClassifyProcess(const APid: Cardinal; const AUser: string;
      const AAppPids: TDictionary<Cardinal, Byte>): TProcessCategory;
    function GetShortProcessUser(const APid: Cardinal): string;
    function GetProcessIconKind(const AProcName, AUser: string;
      ACategory: TProcessCategory): TSkGridIconKind;
    procedure PopulateProcessesSnapshot(var ASnap: TTelemetrySnapshot;
      const ARowCap, ASysDelta: Integer; const AValidCpuSample: Boolean);
    procedure OrderProcessesForTree(var AProcs: TArray<TProcessSample>);
    procedure PopulateGroupedGridRows(const ASnap: TTelemetrySnapshot;
      const ATargetCount: Integer);
    function UpdateAndGetProcessCpu(APid: Cardinal;
      AKernelNow, AUserNow, ASysDelta: UInt64): Single;
    procedure PruneDeadPidsFromPrevTimes;
    procedure AppendHistory(var AHist: TArray<Single>; AVal: Single;
      AMaxLen: Integer = 30);
    procedure LayoutDashboard;
    procedure EnsureWorkerStarted;
    function CollectSystemTelemetry: TTelemetrySnapshot;
    procedure ApplyTelemetrySnapshot(const ASnap: TTelemetrySnapshot);
    procedure RedrawDirtyControls(ADrawCards, ADrawGrid: Boolean);
    procedure ApplyCardTrend(ACard: TSkCard; const AHistory: TArray<Single>;
      const AUnit: string; ANeutralThreshold: Single = 0.05;
      APositiveColor: TAlphaColor = $FF6EE7B7;
      ANegativeColor: TAlphaColor = $FFF87171;
      ANeutralColor: TAlphaColor = $FF94A3B8);

    function ExtractPidFromGridRow(ARowIndex: Integer; out APid: Cardinal;
      out AProcName: string): Boolean;
    function GetProcessDetailsText(APid: Cardinal;
      const AProcName: string): string;
    procedure ShowSettingsDialog;
    procedure TerminateSelectedProcess;

    procedure GridColumnSort(Sender: TObject; AColumnIndex: Integer;
      ADirection: TSkGridSortDirection);
    function CompareProcessesByColumn(const L, R: TProcessSample;
      AColumn: Integer): Integer;
    procedure ApplySortAndRebuild(var ASnap: TTelemetrySnapshot;
      ATargetCount: Integer);
    function IsNonAppUtilityExe(const AProcName: string): Boolean;
    function IsSystemServiceAccount(const AUser: string): Boolean;
  public
  end;

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

const
  // Number of recent samples retained for compact card trend calculations.
  HistoryCapacity = 30;
  // Chart sample capacity: approximately six hours at one sample per second, with a small margin.
  ChartHistoryCapacity = 21602; // 6 hours at one sample per second, plus margin
  // Initial buffer size for the variable-length IP Helper interface table.
  InitialNetBufSize = 16384;
  MIB_IF_TYPE_LOOPBACK = 24;
  PDH_FMT_DOUBLE = $00000200;
  PROCESS_QUERY_LIMITED_INFORMATION = $1000;
  TOKEN_QUERY_ACCESS = $0008;

  DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1 = 19;
  DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
  DWMWA_CAPTION_COLOR = 35;

type
  // Binary layout of one network-interface row returned by the Windows IP Helper GetIfTable API.
  TMIBIfRow = record
    wszName: array [0 .. 255] of WideChar;
    dwIndex: DWORD;
    dwType: DWORD;
    dwMtu: DWORD;
    dwSpeed: DWORD;
    dwPhysAddrLen: DWORD;
    bPhysAddr: array [0 .. 7] of Byte;
    dwAdminStatus: DWORD;
    dwOperStatus: DWORD;
    dwLastChange: DWORD;
    dwInOctets: DWORD;
    dwInUcastPkts: DWORD;
    dwInNUcastPkts: DWORD;
    dwInDiscards: DWORD;
    dwInErrors: DWORD;
    dwInUnknownProtos: DWORD;
    dwOutOctets: DWORD;
    dwOutUcastPkts: DWORD;
    dwOutNUcastPkts: DWORD;
    dwOutDiscards: DWORD;
    dwOutErrors: DWORD;
    dwOutQLen: DWORD;
    dwDescrLen: DWORD;
    bDescr: array [0 .. 255] of AnsiChar;
  end;

  PMIBIfRow = ^TMIBIfRow;

  // Header and variable-length array layout returned by GetIfTable; table[0] is the first row.
  TMIBIfTable = record
    dwNumEntries: DWORD;
    table: array [0 .. 0] of TMIBIfRow;
  end;

  PMIBIfTable = ^TMIBIfTable;

  // PDH formatted-counter result containing a status code and a floating-point counter value.
  TPdhFmtCounterValueDouble = record
    CStatus: DWORD;
    doubleValue: Double;
  end;

  // Windows PROCESS_MEMORY_COUNTERS_EX-compatible layout extended with private working-set and
  // shared-commit fields.
  TProcessMemoryCountersEx = record
    cb: DWORD;
    PageFaultCount: DWORD;
    PeakWorkingSetSize: SIZE_T;
    WorkingSetSize: SIZE_T;
    QuotaPeakPagedPoolUsage: SIZE_T;
    QuotaPagedPoolUsage: SIZE_T;
    QuotaPeakNonPagedPoolUsage: SIZE_T;
    QuotaNonPagedPoolUsage: SIZE_T;
    PagefileUsage: SIZE_T;
    PeakPagefileUsage: SIZE_T;
    PrivateUsage: SIZE_T;
    PrivateWorkingSetSize: SIZE_T;
    SharedCommitUsage: UInt64;
  end;

function GetIfTable(pIfTable: PMIBIfTable; pdwSize: PULONG; bOrder: BOOL)
  : DWORD; stdcall; external 'iphlpapi.dll' name 'GetIfTable';

function GetProcessMemoryInfo(Process: THandle; ppsmemCounters: Pointer;
  cb: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'K32GetProcessMemoryInfo';

function ConvertSidToStringSidW(Sid: PSID; var StringSid: LPWSTR): BOOL;
  stdcall; external 'advapi32.dll' name 'ConvertSidToStringSidW';

function QueryFullProcessImageNameW(hProcess: THandle; dwFlags: DWORD;
  lpExeName: LPWSTR; var lpdwSize: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'QueryFullProcessImageNameW';

function GetFileVersionInfoSizeW(lptstrFilename: PWideChar;
  var lpdwHandle: DWORD): DWORD; stdcall;
  external 'version.dll' name 'GetFileVersionInfoSizeW';

function GetFileVersionInfoW(lptstrFilename: PWideChar; dwHandle, dwLen: DWORD;
  lpData: Pointer): BOOL; stdcall;
  external 'version.dll' name 'GetFileVersionInfoW';

function VerQueryValueW(pBlock: Pointer; lpSubBlock: PWideChar;
  var lplpBuffer: Pointer; puLen: PUINT): BOOL; stdcall;
  external 'version.dll' name 'VerQueryValueW';

function DwmSetWindowAttribute(hwnd: hwnd; dwAttribute: DWORD;
  pvAttribute: Pointer; cbAttribute: DWORD): HRESULT; stdcall;
  external 'dwmapi.dll' name 'DwmSetWindowAttribute';

// Combines the high and low DWORD parts of a Windows FILETIME value into one 64-bit integer. Keeping the original 100-nanosecond units makes cumulative CPU-time values easy to subtract without losing precision.
function FileTimeToUInt64(const AFT: TFileTime): UInt64; inline;
begin
  Result := (UInt64(AFT.dwHighDateTime) shl 32) or UInt64(AFT.dwLowDateTime);
end;

// Opens a process with query-only access and asks Windows for its full executable image path. The returned path is used to inspect version resources and derive a friendly application name.
function GetProcessImagePathByPid(const APid: Cardinal): string;
var
  HProc: THandle;
  Buffer: array [0 .. MAX_PATH * 4 - 1] of WideChar;
  BufferLen: DWORD;
begin
  Result := '';
  if APid = 0 then
    Exit;

  // Open the process with query-only access; no process modification rights are needed to read its image path.
  HProc := OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, APid);
  if HProc = 0 then
    Exit;
  try
    BufferLen := Length(Buffer);
    if QueryFullProcessImageNameW(HProc, 0, @Buffer[0], BufferLen) then
      Result := string(PWideChar(@Buffer[0]));
  finally
    CloseHandle(HProc);
  end;
end;

// Reads the version-information resource embedded in an executable and returns the requested string field. It checks the language/code-page translations advertised by the file, then tries the user's language and English as fallbacks.
function GetVersionResourceString(const AFileName, AValueName: string): string;
var
  Dummy: DWORD;
  InfoSize: DWORD;
  Buffer: TBytes;
  TranslationPtr: Pointer;
  TranslationLen: UINT;
  ValuePtr: Pointer;
  ValueLen: UINT;
  LangId, CodePage: Word;
  QueryPath: string;
  I, TranslationCount: Integer;

// Builds the version-resource lookup path for one language/code-page pair and extracts the requested string when that translation exists.
  function TryQuery(const ALangId, ACodePage: Word): Boolean;
  begin
    Result := False;

    QueryPath := Format('\StringFileInfo\%.4x%.4x\%s',
      [ALangId, ACodePage, AValueName]);

    ValuePtr := nil;
    ValueLen := 0;

    if VerQueryValueW(@Buffer[0], PWideChar(QueryPath), ValuePtr, @ValueLen) and
      (ValuePtr <> nil) and (ValueLen > 1) then
    begin
      Result := True;
      GetVersionResourceString := Trim(string(PWideChar(ValuePtr)));
    end;
  end;

begin
  Result := '';

  if AFileName = '' then
    Exit;

  InfoSize := GetFileVersionInfoSizeW(PWideChar(AFileName), Dummy);
  if InfoSize = 0 then
    Exit;

  SetLength(Buffer, InfoSize);

  if not GetFileVersionInfoW(PWideChar(AFileName), 0, InfoSize, @Buffer[0]) then
    Exit;

  TranslationPtr := nil;
  TranslationLen := 0;

  if VerQueryValueW(@Buffer[0], '\VarFileInfo\Translation', TranslationPtr,
    @TranslationLen) and (TranslationPtr <> nil) then
  begin
    TranslationCount := TranslationLen div SizeOf(DWORD);

    for I := 0 to TranslationCount - 1 do
    begin
      LangId := PWord(NativeUInt(TranslationPtr) + I * SizeOf(DWORD))^;

      CodePage := PWord(NativeUInt(TranslationPtr) + I * SizeOf(DWORD) +
        SizeOf(Word))^;

      if TryQuery(LangId, CodePage) then
        Exit;
    end;
  end;

  // Fallback: limba utilizatorului, Unicode.
  if TryQuery(GetUserDefaultLangID, $04B0) then
    Exit;

  // Fallback: English (United States), Unicode.
  TryQuery($0409, $04B0);
end;

// Derives a user-facing application label from the executable's version resources, preferring FileDescription and then ProductName. Known applications can receive an explicit display name, while the executable name is used when metadata is missing.
function GetApplicationDisplayName(const APid: Cardinal;
  const AFallbackName: string): string;
var
  ImagePath: string;
  Pid: Cardinal;
begin
  // Prefer a stable, user-facing name for well-known Windows applications.
  // Version resources are not reliable as display names: ProductName may
  // contain a generic or unexpected product string (as seen with Taskmgr.exe).
  if SameText(ExtractFileName(AFallbackName), 'Taskmgr.exe') then
    Exit('Task Manager');

  Result := '';
  /////// TEST
  if APid = 18224 then
    Pid := APid;
  Result := inttostr(Pid);
  /////////
  Result := '';
  ImagePath := GetProcessImagePathByPid(APid);
  if ImagePath <> '' then
  begin
    // FileDescription is generally a better per-executable label than
    // ProductName, which often describes an entire product suite.
    Result := GetVersionResourceString(ImagePath, 'FileDescription');
    if Result = '' then
      Result := GetVersionResourceString(ImagePath, 'ProductName');
  end;

  if Result = '' then
    Result := ChangeFileExt(ExtractFileName(AFallbackName), '');
  if Result = '' then
    Result := AFallbackName;

  if Result = '' then
  begin
    Result := ChangeFileExt(ExtractFileName(AFallbackName), '');
    if Result = '' then
      Result := AFallbackName;
  end;
  if containstext(Result, 'opera') then
    Result := Result;

  // Remove trailing separators and whitespace from version-resource text.
  while (Result <> '') and ((Result[Length(Result)] = '\') or
    (Result[Length(Result)] = '/') or (Result[Length(Result)] = ' ') or
    (Result[Length(Result)] = #9) or (Result[Length(Result)] = #10) or
    (Result[Length(Result)] = #13)) do
    Delete(Result, Length(Result), 1);
  Result := Trim(Result);
end;

// Converts a Windows FILETIME timestamp into a local Delphi TDateTime value. It first applies the local time-zone conversion and falls back to the original FILETIME if that conversion fails.
function FileTimeToLocalDateTime(const AFT: TFileTime): TDateTime;
var
  LocalFT: TFileTime;
  SysTime: TSystemTime;
begin
  if not FileTimeToLocalFileTime(AFT, LocalFT) then
    LocalFT := AFT;
  if not FileTimeToSystemTime(LocalFT, SysTime) then
  begin
    Result := 0;
    Exit;
  end;
  Result := SystemTimeToDateTime(SysTime);
end;

// Validates a Windows security identifier and converts it to its canonical string representation. The string is suitable as a dictionary key for caching account-name lookups.
function SidToCacheKey(const ASid: PSID): string;
var
  StrSid: LPWSTR;
begin
  Result := '';
  if (ASid = nil) or (not IsValidSid(ASid)) then
    Exit;

  StrSid := nil;
  if ConvertSidToStringSidW(ASid, StrSid) and (StrSid <> nil) then
  begin
    try
      Result := string(StrSid);
    finally
      LocalFree(HLOCAL(StrSid));
    end;
  end;
end;

// EnumWindows callback: mark PIDs that own a visible top-level window
// with a non-empty title. No owner / toolwindow filters, so apps that
// use tool windows or tray windows are still captured.
// Callback used by EnumWindows to collect process IDs that own visible, titled top-level windows. It excludes child windows, owned popups, and tool windows so those do not become independent application roots.
function EnumAppWindowProc(AWnd: hwnd; ALParam: LPARAM): BOOL; stdcall;
var
  AppPids: TDictionary<Cardinal, Byte>;
  Pid: DWORD;
  Style, ExStyle: LongInt;
  TitleLen: Integer;
begin
  Result := True;
  AppPids := TDictionary<Cardinal, Byte>(ALParam);
  if (AppPids = nil) or (not IsWindowVisible(AWnd)) then
    Exit;

  Style := GetWindowLongW(AWnd, GWL_STYLE);
  if (Style and WS_CHILD) <> 0 then
    Exit;

  // Ignore owned popup/tool windows: they should not create App roots.
  if GetWindow(AWnd, GW_OWNER) <> 0 then
    Exit;

  ExStyle := GetWindowLongW(AWnd, GWL_EXSTYLE);
  if (ExStyle and WS_EX_TOOLWINDOW) <> 0 then
    Exit;

  TitleLen := GetWindowTextLengthW(AWnd);
  if TitleLen <= 0 then
    Exit;

  Pid := 0;
  GetWindowThreadProcessId(AWnd, @Pid);
  if Pid > 4 then
    AppPids.AddOrSetValue(Pid, 1);
end;

{ ============================================================
  TTelemetryWorkerThread
  ============================================================ }

  // Creates the background telemetry worker in a suspended state, stores the owning form and sampling
  // interval, creates the wake-up event, and initializes the optional Performance Data Helper (PDH)
  // counters before the thread is started.
constructor TTelemetryWorkerThread.Create(AOwner: TMainForm;
  AIntervalMs: Cardinal);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FOwner := AOwner;
  FIntervalMs := Max(250, AIntervalMs);
  FForceOnce := True;
  FWakeEvent := TEvent.Create(nil, False, False, '');
  InitPdh;
end;

  // Signals the worker's wait event so it can wake during shutdown, allows the thread destructor to
  // complete its termination handling, then releases PDH resources and the event object.
destructor TTelemetryWorkerThread.Destroy;
begin
  if FWakeEvent <> nil then
    FWakeEvent.SetEvent;
  inherited;
  ClosePdh;
  FreeAndNil(FWakeEvent);
end;

procedure TTelemetryWorkerThread.InitPdh;
begin
  FPdhReady := False;
  FPdhQuery := 0;
  FPdhDiskBytesCounter := 0;
  FPdhDiskActiveCounter := 0;
  FPdhLatencyCounter := 0;

  // Load PDH at runtime so the application can still start on systems where the library or counters are
  // unavailable.
  FPdhDll := LoadLibrary('pdh.dll');
  if FPdhDll = 0 then
    Exit;

  // Resolve each exported function before calling it; a missing entry point makes PDH sampling unavailable.
  @FPdhOpenQuery := GetProcAddress(FPdhDll, 'PdhOpenQueryW');
  @FPdhAddEnglishCounter := GetProcAddress(FPdhDll, 'PdhAddEnglishCounterW');
  @FPdhCollectQueryData := GetProcAddress(FPdhDll, 'PdhCollectQueryData');
  @FPdhGetFormattedCounterValue := GetProcAddress(FPdhDll,
    'PdhGetFormattedCounterValue');
  @FPdhCloseQuery := GetProcAddress(FPdhDll, 'PdhCloseQuery');

  if not(Assigned(FPdhOpenQuery) and Assigned(FPdhAddEnglishCounter) and
    Assigned(FPdhCollectQueryData) and Assigned(FPdhGetFormattedCounterValue)
    and Assigned(FPdhCloseQuery)) then
  begin
    ClosePdh;
    Exit;
  end;

  // Open a query container that will hold all registered disk counters.
  if FPdhOpenQuery(nil, 0, FPdhQuery) <> ERROR_SUCCESS then
  begin
    ClosePdh;
    Exit;
  end;

  FPdhAddEnglishCounter(FPdhQuery, '\PhysicalDisk(_Total)\Disk Bytes/sec', 0,
    FPdhDiskBytesCounter);
  FPdhAddEnglishCounter(FPdhQuery, '\PhysicalDisk(_Total)\% Disk Time', 0,
    FPdhDiskActiveCounter);
  FPdhAddEnglishCounter(FPdhQuery,
    '\PhysicalDisk(_Total)\Avg. Disk sec/Transfer', 0, FPdhLatencyCounter);

  // PDH is considered usable when at least one of the requested counters was successfully created.
  if (FPdhDiskBytesCounter <> 0) or (FPdhDiskActiveCounter <> 0) or
    (FPdhLatencyCounter <> 0) then
  begin
    FPdhCollectQueryData(FPdhQuery);
    FPdhReady := True;
  end
  else
    ClosePdh;
end;

procedure TTelemetryWorkerThread.ClosePdh;
begin
  FPdhReady := False;
  if (FPdhQuery <> 0) and Assigned(FPdhCloseQuery) then
    FPdhCloseQuery(FPdhQuery);
  FPdhQuery := 0;
  FPdhDiskBytesCounter := 0;
  FPdhDiskActiveCounter := 0;
  FPdhLatencyCounter := 0;

  if FPdhDll <> 0 then
  begin
    FreeLibrary(FPdhDll);
    FPdhDll := 0;
  end;
end;

  // Collects the current PDH query sample and converts the three disk counters into application units:
  // MB/s, percentage active time, and milliseconds of latency. Each output is initialized to zero so failed
  // or unavailable counters do not leave old values in the snapshot.
procedure TTelemetryWorkerThread.ReadDiskCounters(out ADiskMBs, ADiskActivePct,
  ALatencyMs: Single);
var
  FmtVal: TPdhFmtCounterValueDouble;
  CounterType: DWORD;
begin
  ADiskMBs := 0.0;
  ADiskActivePct := 0.0;
  ALatencyMs := 0.0;

  // Return the initialized zero values when PDH could not be prepared.
  if not FPdhReady or (FPdhQuery = 0) then
    Exit;

  // Refresh the query before reading formatted counter values.
  if FPdhCollectQueryData(FPdhQuery) <> ERROR_SUCCESS then
    Exit;

  if FPdhDiskBytesCounter <> 0 then
  begin
    ZeroMemory(@FmtVal, SizeOf(FmtVal));
    if (FPdhGetFormattedCounterValue(FPdhDiskBytesCounter, PDH_FMT_DOUBLE,
      @CounterType, @FmtVal) = ERROR_SUCCESS) and
      (FmtVal.CStatus = ERROR_SUCCESS) then
      // PDH reports bytes per second; convert to megabytes per second and reject negative readings.
      ADiskMBs := Max(0.0, Single(FmtVal.doubleValue / (1024.0 * 1024.0)));
  end;

  if FPdhDiskActiveCounter <> 0 then
  begin
    ZeroMemory(@FmtVal, SizeOf(FmtVal));
    if (FPdhGetFormattedCounterValue(FPdhDiskActiveCounter, PDH_FMT_DOUBLE,
      @CounterType, @FmtVal) = ERROR_SUCCESS) and
      (FmtVal.CStatus = ERROR_SUCCESS) then
      // Clamp the reported active time to the valid percentage range.
      ADiskActivePct := EnsureRange(Single(FmtVal.doubleValue), 0.0, 100.0);
  end;

  if FPdhLatencyCounter <> 0 then
  begin
    ZeroMemory(@FmtVal, SizeOf(FmtVal));
    if (FPdhGetFormattedCounterValue(FPdhLatencyCounter, PDH_FMT_DOUBLE,
      @CounterType, @FmtVal) = ERROR_SUCCESS) and
      (FmtVal.CStatus = ERROR_SUCCESS) then
      // The PDH average transfer time is in seconds; convert it to milliseconds for display.
      ALatencyMs := EnsureRange(Single(FmtVal.doubleValue * 1000.0),
        0.0, 9999.0);
  end;
end;

procedure TTelemetryWorkerThread.TerminatedSet;
begin
  inherited;
  if FWakeEvent <> nil then
    FWakeEvent.SetEvent;
end;

procedure TTelemetryWorkerThread.TriggerNow;
begin
  if (FOwner <> nil) and (FOwner.FCritSec <> nil) then
  begin
    FOwner.FCritSec.Enter;
    try
      FForceOnce := True;
    finally
      FOwner.FCritSec.Leave;
    end;
  end
  else
    FForceOnce := True;

  if FWakeEvent <> nil then
    FWakeEvent.SetEvent;
end;

  // Changes the worker sampling interval while synchronizing access to the shared value. The minimum
  // interval prevents excessively frequent system sampling.
procedure TTelemetryWorkerThread.SetIntervalMs(AIntervalMs: Cardinal);
begin
  if (FOwner <> nil) and (FOwner.FCritSec <> nil) then
  begin
    FOwner.FCritSec.Enter;
    try
      FIntervalMs := Max(250, AIntervalMs);
    finally
      FOwner.FCritSec.Leave;
    end;
  end
  else
    FIntervalMs := Max(250, AIntervalMs);
end;

procedure TTelemetryWorkerThread.Execute;
var
  Snap: TTelemetrySnapshot;
  WaitRes: TWaitResult;
  DoForce: Boolean;
  CurInterval: Cardinal;
  QueueProc: TThreadProcedure;
begin
  // Keep sampling until the thread receives a termination request.
  while not Terminated do
  begin
    if (FOwner <> nil) and (FOwner.FCritSec <> nil) then
    begin
      FOwner.FCritSec.Enter;
      try
        DoForce := FForceOnce;
        CurInterval := FIntervalMs;
      finally
        FOwner.FCritSec.Leave;
      end;
    end
    else
    begin
      DoForce := FForceOnce;
      CurInterval := FIntervalMs;
    end;

    if not DoForce then
    begin
      WaitRes := FWakeEvent.WaitFor(CurInterval);
      if Terminated then
        Break;
      if (FOwner <> nil) and (FOwner.FCritSec <> nil) then
      begin
        FOwner.FCritSec.Enter;
        try
          FForceOnce := False;
        finally
          FOwner.FCritSec.Leave;
        end;
      end
      else if WaitRes = wrSignaled then
        FForceOnce := False;
    end
    else
    begin
      if (FOwner <> nil) and (FOwner.FCritSec <> nil) then
      begin
        FOwner.FCritSec.Enter;
        try
          FForceOnce := False;
        finally
          FOwner.FCritSec.Leave;
        end;
      end
      else
        FForceOnce := False;
    end;

    if Terminated or (FOwner = nil) or FOwner.FDestroying then
      Break;

    try
      // Collect the system/process snapshot on this worker thread; no visual controls are accessed here.
      Snap := FOwner.CollectSystemTelemetry;
      ReadDiskCounters(Snap.DiskMBs, Snap.DiskActivePct, Snap.DiskLatencyMs);
      if Terminated or FOwner.FDestroying then
        Break;

      // Assign the anonymous method to a local TThreadProcedure
      // variable first; this avoids the E2250 overload ambiguity
      // on TThread.Queue.
      QueueProc := procedure
        begin
          if (FOwner <> nil) and (not FOwner.FDestroying) and (not Terminated)
          then
            FOwner.ApplyTelemetrySnapshot(Snap);
        end;
      // Marshal snapshot application to the main VCL thread, where control updates are thread-safe.
      TThread.Queue(nil, QueueProc);
    except
    end;
  end;
end;

{ ============================================================
  TMainForm
  ============================================================ }

  // Calls the grid's original window procedure first so normal VCL and control processing is preserved,
  // then checks whether scrolling should extend the number of process rows currently requested.
procedure TMainForm.GridWndProcHook(var Message: TMessage);
begin
  if Assigned(FOldGridWndProc) then
    FOldGridWndProc(Message);

  case Message.Msg of
    WM_MOUSEWHEEL, WM_VSCROLL:
      CheckAndExpandProcessLimitOnScroll;
  end;
end;

procedure TMainForm.CheckAndExpandProcessLimitOnScroll;
var
  RowCountApprox, ViewH, NearBottomThreshold: Single;
  NowTick: UInt64;
  CurLimit, CurLastCount: Integer;
begin
  if FDestroying or (Grid = nil) or (Grid.Height <= 0) then
    Exit;

  // Estimate the full content height from the current row count and approximate row height.
  RowCountApprox := Grid.Rows.Count * 38.0;
  ViewH := Max(40.0, Grid.Height - 36.0);
  if RowCountApprox <= ViewH then
    Exit;

  // Trigger another page while roughly six rows remain below the viewport, rather than waiting until the
  // absolute end.
  NearBottomThreshold := Max(120.0, RowCountApprox - ViewH - (38.0 * 6.0));
  if Grid.ScrollY >= NearBottomThreshold then
  begin
    if FCritSec <> nil then
    begin
      FCritSec.Enter;
      try
        CurLimit := FProcessRowLimit;
        CurLastCount := FLastSnapshotProcCount;
      finally
        FCritSec.Leave;
      end;
    end
    else
    begin
      CurLimit := FProcessRowLimit;
      CurLastCount := FLastSnapshotProcCount;
    end;

    // Expand only when the current snapshot filled its requested limit and the global cap has not been reached.
    if (CurLimit < MaxProcessRowsCap) and (CurLastCount >= CurLimit) then
    begin
      NowTick := GetTickCount64;
      // Throttle expansion requests so rapid wheel events do not queue repeated snapshots.
      if (NowTick - FLastScrollRequestTick) >= 350 then
      begin
        FLastScrollRequestTick := NowTick;
        if FCritSec <> nil then
        begin
          FCritSec.Enter;
          try
            FProcessRowLimit := Min(MaxProcessRowsCap,
              FProcessRowLimit + ProcessRowsPageStep);
          finally
            FCritSec.Leave;
          end;
        end
        else
          FProcessRowLimit := Min(MaxProcessRowsCap,
            FProcessRowLimit + ProcessRowsPageStep);

        // The row set will grow, so the next snapshot must rebuild the grid rather than update cells in place.
        FForceGridRedrawNext := True;
        if FWorker <> nil then
          FWorker.TriggerNow;
      end;
    end;
  end;
end;

  // Marks the form as being interactively moved or resized. Snapshot application can use this state to
  // avoid expensive layout and grid updates while Windows is continuously resizing the window.
procedure TMainForm.WMEnterSizeMove(var Msg: TMessage);
begin
  FIsMovingOrSizing := True;
  inherited;
end;

  // Clears the interactive sizing state and applies the latest deferred snapshot, if one arrived while
  // resizing. If no snapshot is pending, it performs the required deferred redraw.
procedure TMainForm.WMExitSizeMove(var Msg: TMessage);
begin
  inherited;
  FIsMovingOrSizing := False;
  if FHasPendingSnapshot and (not FDestroying) then
  begin
    FHasPendingSnapshot := False;
    ApplyTelemetrySnapshot(FPendingSnapshot);
  end
  else if not FDestroying then
    RedrawDirtyControls(True, FForceGridRedrawNext);
end;

  // Handles the form's first real paint. After the initial VCL paint completes, it explicitly redraws the
  // custom Skia controls and posts a private message to start telemetry outside the paint handler.
procedure TMainForm.WMPaint(var Msg: TWMPaint);
begin
  inherited;
  if (not FFirstPaintDone) and (not FDestroying) and
    (not(csDesigning in ComponentState)) then
  begin
    FFirstPaintDone := True;
    if CardCpu <> nil then
      CardCpu.Redraw;
    if CardMem <> nil then
      CardMem.Redraw;
    if CardDisk <> nil then
      CardDisk.Redraw;
    if CardNet <> nil then
      CardNet.Redraw;
    if Chart <> nil then
      Chart.Redraw;
    if ProgCpu <> nil then
      ProgCpu.Redraw;
    if ProgMem <> nil then
      ProgMem.Redraw;
    if ProgDisk <> nil then
      ProgDisk.Redraw;
    if Grid <> nil then
      Grid.Redraw;
    if BrandBox <> nil then
      BrandBox.Redraw;
    // Defer worker startup until after the current paint message has completed.
    PostMessage(Handle, WM_START_TELEMETRY, 0, 0);
  end;
end;

  // Receives the deferred startup message and starts the telemetry worker only after the form has completed
  // its first paint.
procedure TMainForm.WMStartTelemetry(var Msg: TMessage);
begin
  EnsureWorkerStarted;
end;

procedure TMainForm.EnsureWorkerStarted;
var
  IntervalMs: Cardinal;
begin
  if FDestroying or FWorkerStarted or (csDesigning in ComponentState) then
    Exit;

  IntervalMs := 1000;
  if Timer <> nil then
  begin
    if Timer.Interval < 1000 then
      Timer.Interval := 1000;
    IntervalMs := Timer.Interval;
  end;

  // Create the worker suspended; Start below begins its sampling loop.
  FWorker := TTelemetryWorkerThread.Create(Self, IntervalMs);
  FWorkerStarted := True;
  FWorker.Start;

  if Timer <> nil then
    Timer.Enabled := True;
end;

function TMainForm.ReadNetMBs: Single;
var
  TableSize: ULONG;
  IfTable: PMIBIfTable;
  RowPtr: PMIBIfRow;
  I, EntryCount, MaxEntries: Integer;
  TotalBytes: UInt64;
  ElapsedSec: Double;
  DeltaBytes: UInt64;
  Ret: DWORD;
begin
  Result := 0.0;
  if Length(FNetBuf) < InitialNetBufSize then
    SetLength(FNetBuf, InitialNetBufSize);

  TableSize := ULONG(Length(FNetBuf));
  IfTable := PMIBIfTable(@FNetBuf[0]);
  // Ask IP Helper for the interface table; the first call may report the required buffer size.
  Ret := GetIfTable(IfTable, @TableSize, False);
  // Resize the reusable buffer and retry when the operating system reports that it is too small.
  if Ret = ERROR_INSUFFICIENT_BUFFER then
  begin
    SetLength(FNetBuf, Integer(TableSize) + SizeOf(TMIBIfRow));
    TableSize := ULONG(Length(FNetBuf));
    IfTable := PMIBIfTable(@FNetBuf[0]);
    Ret := GetIfTable(IfTable, @TableSize, False);
  end;

  if (Ret <> NO_ERROR) or (Length(FNetBuf) <= Integer(SizeOf(DWORD))) then
    Exit;
  if Integer(TableSize) > Length(FNetBuf) then
    Exit;

  MaxEntries := (Length(FNetBuf) - Integer(SizeOf(DWORD)))
    div Integer(SizeOf(TMIBIfRow));
  if MaxEntries <= 0 then
    Exit;

  EntryCount := Min(Integer(IfTable^.dwNumEntries), MaxEntries);
  if EntryCount <= 0 then
    Exit;

  TotalBytes := 0;
  RowPtr := @IfTable^.table[0];
  // Sum inbound and outbound traffic across physical/logical adapters, excluding loopback traffic.
  for I := 0 to EntryCount - 1 do
  begin
    if RowPtr^.dwType <> MIB_IF_TYPE_LOOPBACK then
      TotalBytes := TotalBytes + UInt64(RowPtr^.dwInOctets) +
        UInt64(RowPtr^.dwOutOctets);
    Inc(RowPtr);
  end;

  // The first successful read establishes a byte counter baseline; a rate cannot be calculated yet.
  if not FHasPrevNet then
  begin
    FPrevNetBytes := TotalBytes;
    FNetTimer := TStopwatch.StartNew;
    FHasPrevNet := True;
    Exit;
  end;

  FNetTimer.Stop;
  ElapsedSec := FNetTimer.Elapsed.TotalSeconds;
  FNetTimer := TStopwatch.StartNew;

  // Calculate a rate only for a meaningful elapsed interval and a non-decreasing cumulative byte counter.
  if (ElapsedSec > 0.05) and (TotalBytes >= FPrevNetBytes) then
  begin
    DeltaBytes := TotalBytes - FPrevNetBytes;
    Result := Single((DeltaBytes / (1024.0 * 1024.0)) / ElapsedSec);
  end;

  FPrevNetBytes := TotalBytes;
end;

  // Normalizes an account name and recognizes the built-in Windows service identities. This classification
  // helps distinguish operating-system processes from ordinary user applications.
function TMainForm.IsSystemServiceAccount(const AUser: string): Boolean;
var
  U: string;
begin
  // Normalize spacing and case so built-in account names can be compared consistently.
  U := UpperCase(Trim(AUser));
  Result := (U = 'SYSTEM') or (U = 'LOCAL SERVICE') or (U = 'NETWORK SERVICE')
    or (U = 'NT AUTHORITY\SYSTEM') or (U = 'NT AUTHORITY\LOCAL SERVICE') or
    (U = 'NT AUTHORITY\NETWORK SERVICE');
end;

  // Checks a normalized executable name against a list of Windows helper processes that may have windows or
  // processes but should not be presented as independent user applications.
function TMainForm.IsNonAppUtilityExe(const AProcName: string): Boolean;
var
  N: string;
begin
  // Normalize the executable name before checking the helper-process exclusion list.
  N := LowerCase(Trim(AProcName));
  Result := (N = 'acpowernotification.exe') or (N = 'asusosd.exe') or
    (N = 'conhost.exe') or (N = 'openconsole.exe') or (N = 'dllhost.exe') or
    (N = 'rundll32.exe') or (N = 'werfault.exe') or (N = 'wermgr.exe') or
    (N = 'backgroundtaskhost.exe') or (N = 'runtimebroker.exe') or
    (N = 'applicationframehost.exe') or (N = 'systemsettings.exe') or
    (N = 'systemsettingshost.exe');
end;

  // Finds a process sample by PID in the supplied array. Returning -1 when no match is found lets callers
  // distinguish a missing parent or process without relying on array position assumptions.
function FindProcIdx(const AProcs: TArray<TProcessSample>;
  APid: Cardinal): Integer;
var
  K: Integer;
begin
  for K := 0 to High(AProcs) do
    if AProcs[K].Pid = APid then
      Exit(K);
  Result := -1;
end;

// Build the app PID set:
// 1. Processes that own a visible top-level window.
// 2. Their direct children ONLY when the child has the SAME
// executable name as the parent (browser renderers, Delphi
// helpers, etc.).
// The Windows shell (explorer.exe) and system utilities are never
// treated as Apps so their many background children are not pulled
// into the Apps category.

  // Builds the set of process IDs that belong to visible application windows. It enumerates top-level
  // windows and associates their owning processes with the process snapshot so application grouping
  // reflects actual visible windows.
procedure TMainForm.CollectVisibleAppPids(const AAppPids
  : TDictionary<Cardinal, Byte>; const AProcs: TArray<TProcessSample>);
var
  MyPid: Cardinal;
  AddedNew: Boolean;
  I, CurIdx, ParIdx, Depth: Integer;
  MatchesAncestor: Boolean;
begin
  if AAppPids = nil then
    Exit;

  AAppPids.Clear;
  if FVisibleAppRootPids <> nil then
    FVisibleAppRootPids.Clear;
  // Start with processes that own top-level windows; later passes remove utility hosts and add eligible
  // descendants.
  EnumWindows(@EnumAppWindowProc, LPARAM(AAppPids));
  // Exclude this dashboard itself so it is never listed as one of the monitored applications.
  MyPid := Cardinal(GetCurrentProcessId);
  AAppPids.Remove(MyPid);

  // A visible window alone does not make a process a user application.
  // Remove shell hosts and known helper/utility processes before walking
  // descendants; otherwise their child processes would be promoted to Apps.
  for I := 0 to High(AProcs) do
    if SameText(AProcs[I].Name, 'explorer.exe') or
      SameText(AProcs[I].Name, 'ApplicationFrameHost.exe') or
      IsNonAppUtilityExe(AProcs[I].Name) then
      AAppPids.Remove(AProcs[I].Pid);

  // Preserve the actual window-owning processes separately. AAppPids is
  // expanded below with descendants and must not be used as the root set.
  if FVisibleAppRootPids <> nil then
    for I := 0 to High(AProcs) do
      if AAppPids.ContainsKey(AProcs[I].Pid) then
        FVisibleAppRootPids.AddOrSetValue(AProcs[I].Pid, 1);

  // Repeat until a full pass adds no new descendants; this propagates application membership through
  // multiple tree levels.
  repeat
    AddedNew := False;
    for I := 0 to High(AProcs) do
    begin
      if (AProcs[I].Pid <= 4) or (AProcs[I].Pid = MyPid) then
        Continue;
      if IsNonAppUtilityExe(AProcs[I].Name) or
        SameText(AProcs[I].Name, 'Taskmgr.exe') or
        IsSystemServiceAccount(AProcs[I].User) then
        Continue;
      if AAppPids.ContainsKey(AProcs[I].Pid) then
        Continue;

      // Walk up the process tree. Any eligible descendant belongs to
      // the visible application, even when it uses another executable.
      // This handles browser workers, language servers and app helpers.
      MatchesAncestor := False;
      CurIdx := I;
      Depth := 0;
      // Walk toward the root with a depth limit to avoid malformed or cyclic parent chains.
      while (Depth < 64) and (CurIdx >= 0) do
      begin
        ParIdx := FindProcIdx(AProcs, AProcs[CurIdx].ParentPid);
        if ParIdx < 0 then
          Break;
        if AAppPids.ContainsKey(AProcs[ParIdx].Pid) then
        begin
          // Chrome's process tree can launch unrelated helpers or external
          // applications. Only chrome.exe descendants belong to the Chrome
          // app group; do not absorb every process below the browser root.
          if SameText(AProcs[ParIdx].Name, 'chrome.exe') and
            not SameText(AProcs[I].Name, 'chrome.exe') then
            Break;

          MatchesAncestor := True;
          Break;
        end;
        CurIdx := ParIdx;
        Inc(Depth);
      end;

      if MatchesAncestor then
      begin
        AAppPids.AddOrSetValue(AProcs[I].Pid, 1);
        AddedNew := True;
      end;
    end;
  until not AddedNew;
end;

  // Assigns a process to the Apps, Background, or System category using its relationship to discovered
  // application roots and its user/account context. This classification drives the grouped grid
  // presentation.
function TMainForm.ClassifyProcess(const APid: Cardinal; const AUser: string;
  const AAppPids: TDictionary<Cardinal, Byte>): TProcessCategory;
var
  UpperUser: string;
begin
  if APid <= 4 then
    Exit(pcSystem);

  // Normalize the account string before testing the well-known service identities.
  UpperUser := UpperCase(Trim(AUser));
  if (UpperUser = 'SYSTEM') or (UpperUser = 'LOCAL SERVICE') or
    (UpperUser = 'NETWORK SERVICE') then
    Exit(pcSystem);

  if (AAppPids <> nil) and AAppPids.ContainsKey(APid) then
    Exit(pcApps);

  Result := pcBackgrounds;
end;

  // Resolves the account associated with a process and returns a compact display name. SID-based caching
  // avoids repeating token and account lookups for processes owned by the same identity.
function TMainForm.GetShortProcessUser(const APid: Cardinal): string;
var
  HProc, HToken: THandle;
  BufSize: DWORD;
  TokenUserPtr: PTokenUser;
  NameBuf, DomainBuf: array [0 .. 255] of WideChar;
  NameLen, DomainLen: DWORD;
  SidUse: SID_NAME_USE;
  SidKey, CachedName: string;
begin
  if (FPidUserFallbackCache <> nil) and FPidUserFallbackCache.TryGetValue(APid,
    Result) then
    Exit;

  if APid <= 4 then
  begin
    Result := 'SYSTEM';
    if FPidUserFallbackCache <> nil then
      FPidUserFallbackCache.AddOrSetValue(APid, Result);
    Exit;
  end;

  Result := 'N/A';
  HProc := OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, APid);
  if HProc = 0 then
    Exit;

  try
    // Request token-query access so the process owner's SID can be read from its security token.
      if not OpenProcessToken(HProc, TOKEN_QUERY_ACCESS, HToken) then
      Exit;

    try
      BufSize := 0;
      // First call obtains the required buffer size; the second call below retrieves the actual token user SID.
      GetTokenInformation(HToken, TokenUser, nil, 0, BufSize);
      if (BufSize = 0) or (GetLastError <> ERROR_INSUFFICIENT_BUFFER) then
        Exit;

      GetMem(TokenUserPtr, BufSize);
      try
        if not GetTokenInformation(HToken, TokenUser, TokenUserPtr, BufSize,
          BufSize) then
          Exit;

        // Use the SID as a stable cache key because different PIDs can belong to the same account.
        SidKey := SidToCacheKey(TokenUserPtr^.User.Sid);
        if (SidKey <> '') and (FUserCacheBySid <> nil) and
          FUserCacheBySid.TryGetValue(SidKey, CachedName) then
        begin
          Result := CachedName;
          if FPidUserFallbackCache <> nil then
            FPidUserFallbackCache.AddOrSetValue(APid, Result);
          Exit;
        end;

        NameLen := Length(NameBuf);
        DomainLen := Length(DomainBuf);
        SidUse := SidTypeUnknown;
        // Resolve the SID into a readable account name only when it is not already cached.
        if LookupAccountSidW(nil, TokenUserPtr^.User.Sid, NameBuf, NameLen,
          DomainBuf, DomainLen, SidUse) then
        begin
          Result := string(NameBuf);
          if (SidKey <> '') and (FUserCacheBySid <> nil) then
            FUserCacheBySid.AddOrSetValue(SidKey, Result);
          if FPidUserFallbackCache <> nil then
            FPidUserFallbackCache.AddOrSetValue(APid, Result);
        end;
      finally
        FreeMem(TokenUserPtr);
      end;
    finally
      CloseHandle(HToken);
    end;
  finally
    CloseHandle(HProc);
  end;
end;

  // Chooses the semantic icon used by the process grid from the executable name, account, and process
  // category. The icon is a presentation hint and does not change process classification or execution.
function TMainForm.GetProcessIconKind(const AProcName, AUser: string;
  ACategory: TProcessCategory): TSkGridIconKind;
begin
  if ACategory = pcSystem then
    Exit(gikSystem);
  if ACategory = pcApps then
    Exit(gikApp);
  if ACategory = pcBackgrounds then
    Exit(gikFile);
  Result := gikNone;
end;

  // Reorders process samples so parent processes appear before their descendants and the grid can build a
  // coherent process tree. Processes whose parent is absent are retained as roots rather than discarded.
procedure TMainForm.OrderProcessesForTree(var AProcs: TArray<TProcessSample>);
var
  N, I, PlacedCount: Integer;
  Placed: TArray<Boolean>;
  Ordered: TArray<TProcessSample>;
  PidCategoryMap: TDictionary<Cardinal, TProcessCategory>;
  ParentCat: TProcessCategory;
  HasSameCatParent: Boolean;
begin
  N := Length(AProcs);
  if N <= 1 then
    Exit;

  // Build a PID-to-category lookup so each process can determine whether its parent belongs to the same
  // grid group.
  PidCategoryMap := TDictionary<Cardinal, TProcessCategory>.Create;
  try
    for I := 0 to N - 1 do
      if not PidCategoryMap.ContainsKey(AProcs[I].Pid) then
        PidCategoryMap.Add(AProcs[I].Pid, AProcs[I].Category);

    SetLength(Placed, N);
    SetLength(Ordered, N);
    PlacedCount := 0;

    for I := 0 to N - 1 do
    begin
      if Placed[I] then
        Continue;
      // Identify category roots first; their descendants can then follow them in the resulting order.
      HasSameCatParent := (AProcs[I].ParentPid <> AProcs[I].Pid) and
        PidCategoryMap.TryGetValue(AProcs[I].ParentPid, ParentCat) and
        (ParentCat = AProcs[I].Category);
      if not HasSameCatParent then
      begin
        Ordered[PlacedCount] := AProcs[I];
        Inc(PlacedCount);
        Placed[I] := True;
      end;
    end;

    for I := 0 to N - 1 do
      if not Placed[I] then
      begin
        Ordered[PlacedCount] := AProcs[I];
        Inc(PlacedCount);
        Placed[I] := True;
      end;

    // Replace the input array only after the ordered copy has been fully constructed.
    AProcs := Ordered;
  finally
    PidCategoryMap.Free;
  end;
end;

  // Enumerates system processes, reads their metadata and resource usage, classifies them, and fills the
  // snapshot's process array up to the requested row cap. It also calculates per-process CPU from
  // cumulative process times and the system CPU delta.
procedure TMainForm.PopulateProcessesSnapshot(var ASnap: TTelemetrySnapshot;
  const ARowCap, ASysDelta: Integer; const AValidCpuSample: Boolean);
var
  SnapHandle: THandle;
  ProcEntry: TProcessEntry32;
  AllProcs: TArray<TProcessSample>;
  TotalFound, KeepCount, I: Integer;
  HProc: THandle;
  MemCtrs: TProcessMemoryCountersEx;
  ProcCreateFT, ProcExitFT, ProcKernelFT, ProcUserFT: TFileTime;
  UserName: string;
begin
  TotalFound := 0;
  SetLength(AllProcs, 64);
  if FSeenPids <> nil then
    FSeenPids.Clear;

  // Take a Tool Help snapshot of the current process table; its handle owns the enumeration view used below.
  SnapHandle := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if SnapHandle = INVALID_HANDLE_VALUE then
  begin
    ASnap.ProcessCount := 0;
    SetLength(ASnap.Processes, 0);
    Exit;
  end;

  try
    ProcEntry.dwSize := SizeOf(ProcEntry);
    // Begin enumerating process entries and continue until the snapshot has no further records.
    if Process32First(SnapHandle, ProcEntry) then
    begin
      repeat
        if TotalFound >= Length(AllProcs) then
          SetLength(AllProcs, Length(AllProcs) * 2);

        // Resolve the process owner once and store it with the sample for later classification and display.
        UserName := GetShortProcessUser(ProcEntry.th32ProcessID);
        AllProcs[TotalFound].Name := string(ProcEntry.szExeFile);
        AllProcs[TotalFound].Pid := ProcEntry.th32ProcessID;
        AllProcs[TotalFound].ParentPid := ProcEntry.th32ParentProcessID;
        AllProcs[TotalFound].CpuPct := 0.0;
        AllProcs[TotalFound].MemMB := 0.0;
        AllProcs[TotalFound].Threads := ProcEntry.cntThreads;
        AllProcs[TotalFound].User := UserName;
        AllProcs[TotalFound].Status := 'Running';
        // Category is resolved later, after FAppPids is fully built.
        AllProcs[TotalFound].Category := pcBackgrounds;

        if FSeenPids <> nil then
          FSeenPids.AddOrSetValue(ProcEntry.th32ProcessID, 1);

        if ProcEntry.th32ProcessID > 4 then
        begin
          HProc := OpenProcess(PROCESS_QUERY_INFORMATION, False,
            ProcEntry.th32ProcessID);
          if HProc <> 0 then
          begin
            try
              MemCtrs := Default (TProcessMemoryCountersEx);
              MemCtrs.cb := SizeOf(MemCtrs);
              // Query the process memory counters and use the private working-set amount for the displayed
              // memory value.
              // Read private working-set memory, which excludes shared pages from the per-process amount
              // shown here.
        if GetProcessMemoryInfo(HProc, @MemCtrs, SizeOf(MemCtrs)) then
                AllProcs[TotalFound].MemMB :=
                  Max(0.0, Single(MemCtrs.PrivateWorkingSetSize /
                  (1024.0 * 1024.0)));

              // Process CPU is meaningful only when the system sample has a valid non-zero time delta.
              if AValidCpuSample and (ASysDelta > 0) and
                GetProcessTimes(HProc, ProcCreateFT, ProcExitFT, ProcKernelFT,
                ProcUserFT) then
                AllProcs[TotalFound].CpuPct :=
                  UpdateAndGetProcessCpu(ProcEntry.th32ProcessID,
                  FileTimeToUInt64(ProcKernelFT), FileTimeToUInt64(ProcUserFT),
                  UInt64(ASysDelta));
            finally
              CloseHandle(HProc);
            end;
          end;
        end;

        Inc(TotalFound);
      until not Process32Next(SnapHandle, ProcEntry);
    end;
  finally
    CloseHandle(SnapHandle);
  end;

  SetLength(AllProcs, TotalFound);

  // Build the application PID set from visible top-level windows and
  // eligible descendants in the process tree.
  // Determine application membership only after the complete process list is known, so parent/child
  // relationships can be resolved.
  CollectVisibleAppPids(FAppPids, AllProcs);

  // First classify every process. This must be a separate pass because
  // the process snapshot order does not guarantee that parents precede children.
  for I := 0 to TotalFound - 1 do
  begin
    if IsNonAppUtilityExe(AllProcs[I].Name) then
      AllProcs[I].Category := pcBackgrounds
    else
      AllProcs[I].Category := ClassifyProcess(AllProcs[I].Pid, AllProcs[I].User,
        FAppPids);
    AllProcs[I].AppRootPid := 0;
  end;

  // Then resolve a common root PID for each application process tree.
  for I := 0 to TotalFound - 1 do
    if AllProcs[I].Category = pcApps then
    begin
      var
        CurPid: Cardinal := AllProcs[I].Pid;
      var
        CurIdx: Integer := I;
      var
        ParIdx: Integer;
      var
        Depth: Integer := 0;
        // Task Manager is a top-level user application in this view. Do not
        // inherit a parent/root display name from an unrelated Windows process.
      if SameText(AllProcs[I].Name, 'Taskmgr.exe') then
      begin
        AllProcs[I].AppRootPid := AllProcs[I].Pid;
        Continue;
      end;
      // Attach descendants to the nearest process that owns a visible
      // top-level window, not to the oldest ancestor that happened to be
      // promoted into Apps. This prevents unrelated processes (including
      // Task Manager launched by another app) inheriting that app's label.
      while (Depth < 64) and ((FVisibleAppRootPids = nil) or
        not FVisibleAppRootPids.ContainsKey(CurPid)) do
      begin
        ParIdx := FindProcIdx(AllProcs, AllProcs[CurIdx].ParentPid);
        if (ParIdx < 0) or (AllProcs[ParIdx].Category <> pcApps) then
          Break;
        CurPid := AllProcs[ParIdx].Pid;
        CurIdx := ParIdx;
        Inc(Depth);
      end;

      if (FVisibleAppRootPids = nil) or not FVisibleAppRootPids.ContainsKey
        (CurPid) then
        CurPid := AllProcs[I].Pid;
      AllProcs[I].AppRootPid := CurPid;
    end;

  // Default: stable order by name (case-insensitive) so the order
  // does not jump on every tick. The active sort column (if any) is
  // applied later in ApplySortAndRebuild.
  TArray.Sort<TProcessSample>(AllProcs, TComparer<TProcessSample>.Construct(
    function(const L, R: TProcessSample): Integer
    begin
      Result := CompareText(L.Name, R.Name);
      if Result = 0 then
        Result := CompareValue(L.Pid, R.Pid);
    end));

  // Keep the complete process snapshot. Group counts (e.g. Chrome (27))
  // must be calculated from every process, not from the first UI page.
  // ARowCap is retained in the method signature for compatibility with
  // the existing worker call, but it must not truncate telemetry data.
  KeepCount := TotalFound;
  SetLength(ASnap.Processes, KeepCount);
  for I := 0 to KeepCount - 1 do
    ASnap.Processes[I] := AllProcs[I];

  // Arrange records so related parent/child processes appear in a stable tree-friendly order.
  OrderProcessesForTree(ASnap.Processes);
  ASnap.ProcessCount := KeepCount;
end;

// Rebuild the grid content in place: each existing row is updated
// cell by cell, extra rows are created if needed. No ClearRows, so
// scroll position, selection and expand/collapse state are preserved.
//
// Layout order: for each category (Apps, Backgrounds, System):
// 1. Category header row
// 2. All process rows of that category
//
// Parent resolution rules:
// - Only inside the Apps category, and only when the parent has the
// same executable name as the child (browser sub-processes, etc.).
// - A process cannot be its own parent.
// - Otherwise the parent is the category header.
//
// Each row gets a stable Tag so the grid can remember its expanded
// state across refreshes even when the header text changes:
// - Category headers: Tag = Ord(Category) + 1 (1..3)
// - Process rows:     Tag = Process PID (always > 4)
  // Converts the flat process snapshot into the grouped row structure consumed by the custom grid. Category
  // headers and process rows are added in display order, while the target count limits the amount of row
  // data built for the current page.
procedure TMainForm.PopulateGroupedGridRows(const ASnap: TTelemetrySnapshot;
const ATargetCount: Integer);
var
  GroupRowIdx: array [TProcessCategory] of Integer;
  ProcessCount: array [TProcessCategory] of Integer;
  AppGroupCount: Integer;
  GroupCpuSum: array [TProcessCategory] of Double;
  GroupMemSum: array [TProcessCategory] of Double;
  GroupThreadsSum: array [TProcessCategory] of Cardinal;
  Cat: TProcessCategory;
  I, J: Integer;
  SafeTarget: Integer;
  SafeCpu, SafeMem: Single;
  Row: TSkGridRow;
  RowIdx: Integer;
  AppName: string;
  AppProcessCount: Integer;
  AppCpuSum, AppMemSum: Double;
  AppThreadsSum: Cardinal;
  AppGroupRowIdx: Integer;
  AppGroupOrdinal: Integer;
  IsFirstAppName: Boolean;
  SeenAppNames: TDictionary<string, Byte>;
  AppRootKey: string;
  RootProcessIndex: Integer;

  // Checks whether the process at the specified index qualifies as an application process for the current
  // grouping pass. It centralizes the validity test used by the local row-building helpers.
  function IsValidAppProcess(const AIndex: Integer): Boolean;
  begin
    Result := (AIndex >= 0) and (AIndex < SafeTarget) and
      (ASnap.Processes[AIndex].Category = pcApps);
  end;

  // Reads CPU and memory values for a process index while supplying safe defaults for invalid or
  // unavailable entries. This keeps row generation from indexing outside the process array.
  procedure GetSafeMetrics(const AIndex: Integer; out ACpu, AMem: Single);
  begin
    ACpu := ASnap.Processes[AIndex].CpuPct;
    if IsNan(ACpu) or IsInfinite(ACpu) then
      ACpu := 0.0
    else
      ACpu := EnsureRange(ACpu, 0.0, 100.0);

    AMem := ASnap.Processes[AIndex].MemMB;
    if IsNan(AMem) or IsInfinite(AMem) then
      AMem := 0.0
    else
      AMem := Max(0.0, AMem);
  end;

begin
  // Clamp the requested count to the actual snapshot length.
  SafeTarget := EnsureRange(ATargetCount, 0, Length(ASnap.Processes));

  for Cat := Low(TProcessCategory) to High(TProcessCategory) do
  begin
    GroupRowIdx[Cat] := -1;
    ProcessCount[Cat] := 0;
    GroupCpuSum[Cat] := 0.0;
    GroupMemSum[Cat] := 0.0;
    GroupThreadsSum[Cat] := 0;
  end;
  AppGroupCount := 0;

  // Category totals count processes. Apps is displayed separately below
  // using the number of distinct executable-name groups.
  for I := 0 to SafeTarget - 1 do
  begin
    Cat := ASnap.Processes[I].Category;
    Inc(ProcessCount[Cat]);
    GetSafeMetrics(I, SafeCpu, SafeMem);
    GroupCpuSum[Cat] := GroupCpuSum[Cat] + SafeCpu;
    GroupMemSum[Cat] := GroupMemSum[Cat] + SafeMem;
    Inc(GroupThreadsSum[Cat], ASnap.Processes[I].Threads);
  end;

  SeenAppNames := TDictionary<string, Byte>.Create;
  try
    // Count distinct visible application roots (Task Manager-style app groups).
    // The number shown beside each app name below is the process count in that
    // root's complete descendant tree, not the number of distinct exe names.
    for I := 0 to SafeTarget - 1 do
      if IsValidAppProcess(I) then
      begin
        AppRootKey := inttostr(ASnap.Processes[I].AppRootPid);
        if not SeenAppNames.ContainsKey(AppRootKey) then
        begin
          SeenAppNames.Add(AppRootKey, 1);
          Inc(AppGroupCount);
        end;
      end;

    RowIdx := 0;

    for Cat := Low(TProcessCategory) to High(TProcessCategory) do
    begin
      if ProcessCount[Cat] = 0 then
        Continue;

      // Category header. Tag 1..3 identifies these non-select-highlight rows
      // in TSkDataGrid.DrawRows.
      Row := Grid.EnsureRow(RowIdx);
      case Cat of
        pcApps:
          Row.UpdateCells([Format('Apps (%d)', [AppGroupCount]), '',
            FormatFloat('0.0', GroupCpuSum[Cat], TFormatSettings.Invariant) +
            '%', FormatFloat('0.0', GroupMemSum[Cat], TFormatSettings.Invariant)
            + ' MB', inttostr(GroupThreadsSum[Cat]), '', 'Active'], 0, 0,
            $FFE2E8F0, gikFolder);
        pcBackgrounds:
          Row.UpdateCells([Format('Background processes (%d)',
            [ProcessCount[Cat]]), '', FormatFloat('0.0', GroupCpuSum[Cat],
            TFormatSettings.Invariant) + '%', FormatFloat('0.0',
            GroupMemSum[Cat], TFormatSettings.Invariant) + ' MB',
            inttostr(GroupThreadsSum[Cat]), '', 'Running'], 0, 0, $FFE2E8F0,
            gikFolder);
      else
        Row.UpdateCells([Format('Windows processes (%d)', [ProcessCount[Cat]]),
          '', FormatFloat('0.0', GroupCpuSum[Cat], TFormatSettings.Invariant) +
          '%', FormatFloat('0.0', GroupMemSum[Cat], TFormatSettings.Invariant) +
          ' MB', inttostr(GroupThreadsSum[Cat]), 'SYSTEM', 'Running'], 0, 0,
          $FFE2E8F0, gikFolder);
      end;
      Row.ParentIndex := -1;
      Row.Tag := Ord(Cat) + 1;
      Row.Selected := False;
      GroupRowIdx[Cat] := RowIdx;
      Inc(RowIdx);

      if Cat = pcApps then
      begin
        // Group by the top-level visible application process. Executable
        // names may differ inside one app (e.g. Delphi + language servers).
        SeenAppNames.Clear;
        for I := 0 to SafeTarget - 1 do
        begin
          if not IsValidAppProcess(I) then
            Continue;
          AppRootKey := inttostr(ASnap.Processes[I].AppRootPid);
          IsFirstAppName := not SeenAppNames.ContainsKey(AppRootKey);
          if not IsFirstAppName then
            Continue;
          SeenAppNames.Add(AppRootKey, 1);

          RootProcessIndex := FindProcIdx(ASnap.Processes,
            ASnap.Processes[I].AppRootPid);
          if RootProcessIndex >= 0 then
            AppName := GetApplicationDisplayName
              (ASnap.Processes[RootProcessIndex].Pid,
              ASnap.Processes[RootProcessIndex].Name)
          else
            AppName := GetApplicationDisplayName(ASnap.Processes[I].Pid,
              ASnap.Processes[I].Name);

          AppProcessCount := 0;
          AppCpuSum := 0.0;
          AppMemSum := 0.0;
          AppThreadsSum := 0;
          for J := 0 to SafeTarget - 1 do
            if IsValidAppProcess(J) and
              (ASnap.Processes[J].AppRootPid = ASnap.Processes[I].AppRootPid)
            then
            begin
              Inc(AppProcessCount);
              GetSafeMetrics(J, SafeCpu, SafeMem);
              AppCpuSum := AppCpuSum + SafeCpu;
              AppMemSum := AppMemSum + SafeMem;
              Inc(AppThreadsSum, ASnap.Processes[J].Threads);
            end;

          Inc(AppGroupOrdinal);
          AppGroupRowIdx := RowIdx;
          Row := Grid.EnsureRow(RowIdx);
          Row.UpdateCells([Format('%s (%d)', [AppName, AppProcessCount]), '',
            FormatFloat('0.0', AppCpuSum, TFormatSettings.Invariant) + '%',
            FormatFloat('0.0', AppMemSum, TFormatSettings.Invariant) + ' MB',
            inttostr(AppThreadsSum), '', 'Active'], 0, 0, $FFF8FAFC, gikApp);
          Row.ParentIndex := GroupRowIdx[Cat];
          // Stable negative tag preserves expand/collapse state across refreshes.
          Row.Tag := -NativeInt(ASnap.Processes[I].AppRootPid);
          Row.Selected := False;
          Inc(RowIdx);

          for J := 0 to SafeTarget - 1 do
            if IsValidAppProcess(J) and
              (ASnap.Processes[J].AppRootPid = ASnap.Processes[I].AppRootPid)
            then
            begin
              GetSafeMetrics(J, SafeCpu, SafeMem);
              Row := Grid.EnsureRow(RowIdx);
              Row.UpdateCellsEx([ASnap.Processes[J].Name,
                inttostr(ASnap.Processes[J].Pid), FormatFloat('0.0', SafeCpu,
                TFormatSettings.Invariant) + '%', FormatFloat('0.0', SafeMem,
                TFormatSettings.Invariant) + ' MB',
                inttostr(ASnap.Processes[J].Threads), ASnap.Processes[J].User,
                ASnap.Processes[J].Status], SafeCpu, SafeMem, $FFE2E8F0,
                gikApp, nil);
              Row.ParentIndex := AppGroupRowIdx;
              Row.Tag := ASnap.Processes[J].Pid;
              Inc(RowIdx);
            end;
        end;
      end
      else
      begin
        // Background and Windows processes remain individual rows under
        // their category, as in Task Manager's corresponding sections.
        for I := 0 to SafeTarget - 1 do
        begin
          if ASnap.Processes[I].Category <> Cat then
            Continue;
          GetSafeMetrics(I, SafeCpu, SafeMem);
          Row := Grid.EnsureRow(RowIdx);
          Row.UpdateCellsEx([ASnap.Processes[I].Name,
            inttostr(ASnap.Processes[I].Pid), FormatFloat('0.0', SafeCpu,
            TFormatSettings.Invariant) + '%', FormatFloat('0.0', SafeMem,
            TFormatSettings.Invariant) + ' MB',
            inttostr(ASnap.Processes[I].Threads), ASnap.Processes[I].User,
            ASnap.Processes[I].Status], SafeCpu, SafeMem, $FFE2E8F0,
            GetProcessIconKind(ASnap.Processes[I].Name, ASnap.Processes[I].User,
            Cat), nil);
          Row.ParentIndex := GroupRowIdx[Cat];
          Row.Tag := ASnap.Processes[I].Pid;
          Inc(RowIdx);
        end;
      end;
    end;

  finally
    SeenAppNames.Free;
  end;
end;

  // Calculates a process's CPU percentage from the change in its kernel and user execution times relative
  // to the system CPU delta. It stores the current counters for the next sample and returns a bounded
  // percentage.
function TMainForm.UpdateAndGetProcessCpu(APid: Cardinal;
AKernelNow, AUserNow, ASysDelta: UInt64): Single;
var
  Prev: TProcCpuPrev;
  ProcDelta: UInt64;
begin
  Result := 0.0;
  if FPrevProcTimes = nil then
    Exit;

  if FPrevProcTimes.TryGetValue(APid, Prev) then
  begin
    if (ASysDelta > 0) and (AKernelNow >= Prev.KernelTime) and
      (AUserNow >= Prev.UserTime) then
    begin
      ProcDelta := (AKernelNow - Prev.KernelTime) + (AUserNow - Prev.UserTime);
      Result := EnsureRange((ProcDelta / ASysDelta) * 100.0, 0.0, 100.0);
    end;
  end;

  Prev.Pid := APid;
  Prev.KernelTime := AKernelNow;
  Prev.UserTime := AUserNow;
  FPrevProcTimes.AddOrSetValue(APid, Prev);
end;

procedure TMainForm.PruneDeadPidsFromPrevTimes;
var
  DeadPids: TArray<Cardinal>;
  I: Integer;
  Pair: TPair<Cardinal, TProcCpuPrev>;
begin
  if (FPrevProcTimes = nil) or (FSeenPids = nil) then
    Exit;
  if FPrevProcTimes.Count = 0 then
    Exit;

  SetLength(DeadPids, 0);
  for Pair in FPrevProcTimes do
    if not FSeenPids.ContainsKey(Pair.Key) then
    begin
      SetLength(DeadPids, Length(DeadPids) + 1);
      DeadPids[High(DeadPids)] := Pair.Key;
    end;

  for I := 0 to High(DeadPids) do
    FPrevProcTimes.Remove(DeadPids[I]);
end;

  // Appends a metric sample to a fixed-length history array. When the configured capacity is exceeded, the
  // oldest values are discarded so charts and trend indicators retain a rolling time window.
procedure TMainForm.AppendHistory(var AHist: TArray<Single>; AVal: Single;
AMaxLen: Integer);
var
  Len, I: Integer;
begin
  Len := Length(AHist);
  if Len < AMaxLen then
  begin
    SetLength(AHist, Len + 1);
    AHist[Len] := AVal;
  end
  else if AMaxLen > 0 then
  begin
    for I := 0 to AMaxLen - 2 do
      AHist[I] := AHist[I + 1];
    AHist[AMaxLen - 1] := AVal;
  end;
end;

procedure TMainForm.LayoutDashboard;
const
  SideW = 0;
  Pad = 14;
  Gap = 10;
  TopBarH = 10;
  CardH = 122;
  BtnW = 240;
  BtnH = 54;
var
  ContentLeft, ContentW, CardW, TopAreaY, MidTop, MidH, BottomTop,
    BottomH: Single;
  I: Integer;
  Cards: array [0 .. 3] of TSkCard;
  Bars: array [0 .. 2] of TSkProgressBarStatus;
  BarH: Single;
  Btns: array [0 .. 3] of TSkButton;
begin
  ContentLeft := SideW + Pad;
  ContentW := Max(400.0, ClientWidth - ContentLeft - Pad);
  TopAreaY := TopBarH + 8;

  CardW := (ContentW - Gap * 3) / 4.0;
  Cards[0] := CardCpu;
  Cards[1] := CardMem;
  Cards[2] := CardDisk;
  Cards[3] := CardNet;

  for I := 0 to 3 do
    if Cards[I] <> nil then
      Cards[I].SetBounds(Round(ContentLeft + I * (CardW + Gap)),
        Round(TopAreaY), Round(CardW), CardH);

  MidTop := TopAreaY + CardH + Gap;
  MidH := 252;

  if Chart <> nil then
    Chart.SetBounds(Round(ContentLeft), Round(MidTop), Round(ContentW * 0.52),
      Round(MidH));

  Bars[0] := ProgCpu;
  Bars[1] := ProgMem;
  Bars[2] := ProgDisk;
  BarH := (MidH - Gap * 2) / 3.0;

  for I := 0 to 2 do
    if Bars[I] <> nil then
      Bars[I].SetBounds(Round(ContentLeft + ContentW * 0.52 + Gap),
        Round(MidTop + I * (BarH + Gap)), Round(ContentW * 0.48 - Gap),
        Round(BarH));

  BottomTop := MidTop + MidH + Gap;
  BottomH := Max(140.0, ClientHeight - BottomTop - Pad);

  if Grid <> nil then
    Grid.SetBounds(Round(ContentLeft), Round(BottomTop),
      Round(Max(200.0, ContentW - BtnW - Gap)), Round(BottomH));

  Btns[0] := BtnRefresh;
  Btns[1] := BtnSettings;
  Btns[2] := BtnDetails;
  Btns[3] := BtnTerminate;

  for I := 0 to 3 do
    if Btns[I] <> nil then
      Btns[I].SetBounds(Round(ContentLeft + ContentW - BtnW),
        Round(BottomTop + I * (BtnH + Gap)), BtnW, BtnH);

  if BrandBox <> nil then
    BrandBox.SetBounds(Round(ContentLeft + ContentW - BtnW),
      Round(BottomTop + 4 * (BtnH + Gap)), BtnW,
      Max(40, Round(BottomH - 4 * (BtnH + Gap))));
end;

function TMainForm.CollectSystemTelemetry: TTelemetrySnapshot;
var
  Sw: TStopwatch;
  MemStatus: TMemoryStatusEx;
  MemOk: Boolean;
  IdleFT, KernelFT, UserFT: TFileTime;
  IdleNow, KernelNow, UserNow: UInt64;
  SysDelta, IdleDelta: UInt64;
  ValidCpuSample: Boolean;
  RowCap: Integer;
begin
  Sw := TStopwatch.StartNew;
  Result := Default (TTelemetrySnapshot);
  // Mark the beginning of this collection packet; CollectMs is filled after the remaining queries complete.
  Result.Timestamp := Now;

  if FCritSec <> nil then
  begin
    FCritSec.Enter;
    try
      RowCap := FProcessRowLimit;
    finally
      FCritSec.Leave;
    end;
  end
  else
    RowCap := FProcessRowLimit;

  if RowCap < InitialProcessRowsPage then
    RowCap := InitialProcessRowsPage;
  if RowCap > MaxProcessRowsCap then
    RowCap := MaxProcessRowsCap;

  MemStatus.dwLength := SizeOf(MemStatus);
  MemOk := GlobalMemoryStatusEx(MemStatus);
  if MemOk and (MemStatus.ullTotalPhys > 0) then
    Result.RamPct := EnsureRange
      (Single(((MemStatus.ullTotalPhys - MemStatus.ullAvailPhys) /
      MemStatus.ullTotalPhys) * 100.0), 0.0, 100.0)
  else if MemOk then
    Result.RamPct := EnsureRange(Single(MemStatus.dwMemoryLoad), 0.0, 100.0);

  Result.CpuPct := FCpu;
  SysDelta := 0;
  ValidCpuSample := False;

  if GetSystemTimes(IdleFT, KernelFT, UserFT) then
  begin
    IdleNow := FileTimeToUInt64(IdleFT);
    KernelNow := FileTimeToUInt64(KernelFT);
    UserNow := FileTimeToUInt64(UserFT);

    if FHasPrevCpuTimes then
    begin
      if (KernelNow >= FPrevKernel) and (UserNow >= FPrevUser) and
        (IdleNow >= FPrevIdle) then
      begin
        SysDelta := (KernelNow - FPrevKernel) + (UserNow - FPrevUser);
        IdleDelta := IdleNow - FPrevIdle;
        if (SysDelta >= MinCpuDelta100ns) and (SysDelta >= IdleDelta) then
        begin
          Result.CpuPct :=
            EnsureRange(Single(((SysDelta - IdleDelta) / SysDelta) * 100.0),
            0.0, 100.0);
          ValidCpuSample := True;
          FPrevIdle := IdleNow;
          FPrevKernel := KernelNow;
          FPrevUser := UserNow;
        end;
      end;
    end
    else
    begin
      FPrevIdle := IdleNow;
      FPrevKernel := KernelNow;
      FPrevUser := UserNow;
      FHasPrevCpuTimes := True;
    end;
  end;

  Result.DiskMBs := 0.0;
  Result.DiskActivePct := 0.0;
  Result.DiskLatencyMs := 0.0;
  Result.NetMBs := ReadNetMBs;

  PopulateProcessesSnapshot(Result, RowCap,
    Integer(Min(UInt64(High(Integer)), SysDelta)), ValidCpuSample);

  PruneDeadPidsFromPrevTimes;

  Sw.Stop;
  Result.CollectMs := Sw.ElapsedMilliseconds;
end;

  // Redraws only the requested dashboard elements. Separating card redraws from grid redraws avoids
  // rebuilding the comparatively expensive process list when only metric cards have changed.
procedure TMainForm.RedrawDirtyControls(ADrawCards, ADrawGrid: Boolean);
begin
  if FDestroying or FIsMovingOrSizing or (csDestroying in ComponentState) then
    Exit;

  // Card redraws are independent of grid rebuilding; update only the visual groups requested by the caller.
  if ADrawCards then
  begin
    if CardCpu <> nil then
      CardCpu.Redraw;
    if CardMem <> nil then
      CardMem.Redraw;
    if CardDisk <> nil then
      CardDisk.Redraw;
    if CardNet <> nil then
      CardNet.Redraw;
    if ProgCpu <> nil then
      ProgCpu.Redraw;
    if ProgMem <> nil then
      ProgMem.Redraw;
    if ProgDisk <> nil then
      ProgDisk.Redraw;
  end;

  if ADrawGrid and (Grid <> nil) then
  begin
    Grid.Redraw;
    FForceGridRedrawNext := False;
  end;
end;

  // Derives a trend indication from the supplied history and applies its text/color presentation to a
  // metric card. The neutral threshold prevents insignificant fluctuations from being presented as
  // meaningful improvement or deterioration.
procedure TMainForm.ApplyCardTrend(ACard: TSkCard;
const AHistory: TArray<Single>; const AUnit: string;
ANeutralThreshold: Single = 0.05; APositiveColor: TAlphaColor = $FF6EE7B7;
ANegativeColor: TAlphaColor = $FFF87171;
ANeutralColor: TAlphaColor = $FF94A3B8);
var
  PrevVal, CurrVal, Delta: Single;
  NewText: string;
  NewColor: TAlphaColor;
  Len: Integer;
begin
  if ACard = nil then
    Exit;

  Len := Length(AHistory);
  if Len < 2 then
  begin
    NewText := '0.0' + AUnit;
    NewColor := ANeutralColor;
  end
  else
  begin
    PrevVal := AHistory[Len - 2];
    CurrVal := AHistory[Len - 1];

    if IsNan(PrevVal) or IsInfinite(PrevVal) or IsNan(CurrVal) or
      IsInfinite(CurrVal) then
    begin
      NewText := '0.0' + AUnit;
      NewColor := ANeutralColor;
    end
    else
    begin
      Delta := CurrVal - PrevVal;
      if Abs(Delta) < ANeutralThreshold then
      begin
        NewText := '0.0' + AUnit;
        NewColor := ANeutralColor;
      end
      else
      begin
        NewText := FormatFloat('+0.0;-0.0;0.0', Delta,
          TFormatSettings.Invariant) + AUnit;
        if Delta > 0 then
          NewColor := APositiveColor
        else
          NewColor := ANegativeColor;
      end;
    end;
  end;

  if ACard.TrendText <> NewText then
    ACard.TrendText := NewText;
  if ACard.TrendColor <> NewColor then
    ACard.TrendColor := NewColor;
end;

  // Compares two process records according to the selected grid column. The result follows the comparison
  // contract expected by the sort routine and supports ascending or descending ordering at the caller.
function TMainForm.CompareProcessesByColumn(const L, R: TProcessSample;
AColumn: Integer): Integer;
begin
  // Select the comparison field corresponding to the grid column being sorted.
  case AColumn of
    1:
      Result := CompareValue(L.Pid, R.Pid);
    2:
      Result := CompareValue(L.CpuPct, R.CpuPct);
    3:
      Result := CompareValue(L.MemMB, R.MemMB);
    4:
      Result := CompareValue(L.Threads, R.Threads);
    5:
      Result := CompareText(L.User, R.User);
    6:
      Result := CompareText(L.Status, R.Status);
  else
    Result := CompareText(L.Name, R.Name);
  end;
end;

  // Receives the grid's column-sort request, stores the selected sort direction and column, then rebuilds
  // the displayed process rows from the latest snapshot.
procedure TMainForm.GridColumnSort(Sender: TObject; AColumnIndex: Integer;
ADirection: TSkGridSortDirection);
begin
  if ADirection = gsdNone then
  begin
    FSortColumn := -1;
    FSortAscending := True;
  end
  else
  begin
    // Remember the user's sort choice so subsequent telemetry refreshes preserve the same ordering.
  FSortColumn := AColumnIndex;
    FSortAscending := ADirection = gsdAscending;
  end;
  FForceGridRedrawNext := True;
  if FWorker <> nil then
    FWorker.TriggerNow;
end;

  // Sorts the process data using the active column and direction, then reconstructs the grouped rows while
  // preserving the snapshot as the source of truth.
procedure TMainForm.ApplySortAndRebuild(var ASnap: TTelemetrySnapshot;
  ATargetCount: Integer);
type
  TAppSortMetrics = record
    CpuPct: Double;
    MemMB: Double;
    Threads: UInt64;
    RootProcess: TProcessSample;
  end;
var
  SortCol: Integer;
  SortAsc: Boolean;
  Comparer: IComparer<TProcessSample>;
  SubSlice: TArray<TProcessSample>;
  AppMetrics: TDictionary<Cardinal, TAppSortMetrics>;
  Metrics: TAppSortMetrics;
  LeftMetrics, RightMetrics: TAppSortMetrics;
  I: Integer;

begin
  ATargetCount := EnsureRange(ATargetCount, 0, Length(ASnap.Processes));
  SortCol := FSortColumn;
  SortAsc := FSortAscending;
  if SortCol < 0 then
  begin
    SortCol := 0;
    SortAsc := True;
  end;

  if ATargetCount > 0 then
  begin
    SetLength(SubSlice, ATargetCount);
    for I := 0 to ATargetCount - 1 do
      SubSlice[I] := ASnap.Processes[I];

    // Build aggregate values for each application. The visible application row
    // represents the sum of its member processes, so group ordering must use these totals.
    AppMetrics := TDictionary<Cardinal, TAppSortMetrics>.Create;
    try
      for I := 0 to ATargetCount - 1 do
        if SubSlice[I].Category = pcApps then
        begin
          if not AppMetrics.TryGetValue(SubSlice[I].AppRootPid, Metrics) then
          begin
            Metrics.CpuPct := 0.0;
            Metrics.MemMB := 0.0;
            Metrics.Threads := 0;
            Metrics.RootProcess := SubSlice[I];
          end;

          Metrics.CpuPct := Metrics.CpuPct + EnsureRange(SubSlice[I].CpuPct, 0.0, 100.0);
          Metrics.MemMB := Metrics.MemMB + Max(0.0, SubSlice[I].MemMB);
          Inc(Metrics.Threads, SubSlice[I].Threads);
          if SubSlice[I].Pid = SubSlice[I].AppRootPid then
            Metrics.RootProcess := SubSlice[I];
          AppMetrics.AddOrSetValue(SubSlice[I].AppRootPid, Metrics);
        end;

      Comparer := TComparer<TProcessSample>.Construct(
        function(const L, R: TProcessSample): Integer
        begin
          // Keep category membership deterministic; the grid renders each category
          // in its own section, but a total ordering also keeps the sort comparator valid.
          Result := CompareValue(Ord(L.Category), Ord(R.Category));
          if Result <> 0 then
            Exit;

          if (L.Category = pcApps) and (L.AppRootPid <> R.AppRootPid) then
          begin
            // Compare application groups by their aggregate values. Every process
            // belonging to the same application receives the same group-level key.
            if not AppMetrics.TryGetValue(L.AppRootPid, LeftMetrics) or
               not AppMetrics.TryGetValue(R.AppRootPid, RightMetrics) then
              Result := 0
            else
              case SortCol of
                1:
                  Result := CompareValue(L.AppRootPid, R.AppRootPid);
                2:
                  Result := CompareValue(LeftMetrics.CpuPct, RightMetrics.CpuPct);
                3:
                  Result := CompareValue(LeftMetrics.MemMB, RightMetrics.MemMB);
                4:
                  Result := CompareValue(LeftMetrics.Threads, RightMetrics.Threads);
                5, 6:
                  Result := CompareProcessesByColumn(LeftMetrics.RootProcess,
                    RightMetrics.RootProcess, SortCol);
              else
                Result := CompareText(LeftMetrics.RootProcess.Name,
                  RightMetrics.RootProcess.Name);
              end;

            if Result = 0 then
              Result := CompareValue(L.AppRootPid, R.AppRootPid);
          end
          else
            // Within one application, sort every process by its own column value.
            // This changes child order without separating it from its application group.
            Result := CompareProcessesByColumn(L, R, SortCol);

          if not SortAsc then
            Result := -Result;
          if Result = 0 then
            Result := CompareText(L.Name, R.Name);
          if Result = 0 then
            Result := CompareValue(L.Pid, R.Pid);
        end);

      TArray.Sort<TProcessSample>(SubSlice, Comparer);
    finally
      AppMetrics.Free;
    end;

    // Do not call OrderProcessesForTree here: it would move process roots ahead
    // of the requested order. PopulateGroupedGridRows groups app members by AppRootPid.
    for I := 0 to ATargetCount - 1 do
      ASnap.Processes[I] := SubSlice[I];
  end;

  Grid.BeginInPlaceUpdate;
  try
    if ATargetCount > 0 then
      PopulateGroupedGridRows(ASnap, ATargetCount)
    else
      Grid.ClearRows;
  finally
    Grid.EndInPlaceUpdate;
  end;
end;

// UI thread: apply a snapshot (cards, progress bars, chart, grid).
// Heavy UI is throttled to UiUpdateIntervalMs except on forced redraws.
  // Transfers a completed worker snapshot to the UI thread, updates the current metric values and
  // histories, refreshes card/chart/grid data, and defers visual work when the form is being resized or
  // destroyed.
procedure TMainForm.ApplyTelemetrySnapshot(const ASnap: TTelemetrySnapshot);
var
  TargetCount: Integer;
  CpuStr, RamStr, DiskStr, NetStr: string;
  SampleTime: TDateTime;
  NowTick: UInt64;
  ShouldUpdateHeavyUi: Boolean;
  CurRowLimit: Integer;
  SnapLocal: TTelemetrySnapshot;
begin
  if FDestroying or (csDestroying in ComponentState) or FApplyingSnapshot then
    Exit;

  // Avoid rebuilding visual controls continuously during interactive window movement or resizing.
  // Keep only the newest snapshot during interactive resizing; applying every intermediate sample would
  // cause needless layout work.
  if FIsMovingOrSizing then
  begin
    // Replace any older deferred packet so the form applies the most recent telemetry after resizing ends.
    FPendingSnapshot := ASnap;
    FHasPendingSnapshot := True;
    Exit;
  end;

  // Guard the update sequence so nested events do not start a second snapshot application.
  // Mark the complete UI update as active; the finally block always clears this guard.
  FApplyingSnapshot := True;
  try
    if ASnap.Timestamp > 0 then
      SampleTime := ASnap.Timestamp
    else
      SampleTime := Now;

    if FCritSec <> nil then
    begin
      FCritSec.Enter;
      try
        CurRowLimit := FProcessRowLimit;
      finally
        FCritSec.Leave;
      end;
    end
    else
      CurRowLimit := FProcessRowLimit;

    FCpu := EnsureRange(ASnap.CpuPct, 0.0, 100.0);
    FRam := EnsureRange(ASnap.RamPct, 0.0, 100.0);
    FDiskMBs := Max(0.0, ASnap.DiskMBs);
    FDiskActivePct := EnsureRange(ASnap.DiskActivePct, 0.0, 100.0);
    FDiskLatencyMs := EnsureRange(ASnap.DiskLatencyMs, 0.0, 9999.0);
    FNetMBs := Max(0.0, ASnap.NetMBs);
    FLastSnapshotProcCount := ASnap.ProcessCount;

    FSnapProcesses := Copy(ASnap.Processes);

    // Append each new metric to its bounded history for sparklines and trend comparisons.
  AppendHistory(FCpuHistory, FCpu, HistoryCapacity);
    AppendHistory(FRamHistory, FRam, HistoryCapacity);
    AppendHistory(FDiskHistory, FDiskMBs, HistoryCapacity);
    AppendHistory(FNetHistory, FNetMBs, HistoryCapacity);

    CpuStr := FormatFloat('0.0', FCpu, TFormatSettings.Invariant) + '%';
    RamStr := FormatFloat('0.0', FRam, TFormatSettings.Invariant) + '%';
    DiskStr := FormatFloat('0.0', FDiskMBs, TFormatSettings.Invariant)
      + ' MB/s';
    NetStr := FormatFloat('0.0', FNetMBs, TFormatSettings.Invariant) + ' MB/s';

    // Chart sampling follows every telemetry snapshot (1 second by default),
    // independently of the slower process-grid refresh cadence.
    if Chart <> nil then
      Chart.SampleMetrics(SampleTime, ChartHistoryCapacity);

    if CardCpu <> nil then
    begin
      CardCpu.Value := CpuStr;
      CardCpu.SetSparklineValues(FCpuHistory);
      ApplyCardTrend(CardCpu, FCpuHistory, '%');
    end;

    if CardMem <> nil then
    begin
      CardMem.Value := RamStr;
      CardMem.SetSparklineValues(FRamHistory);
      ApplyCardTrend(CardMem, FRamHistory, '%');
    end;

    if CardDisk <> nil then
    begin
      CardDisk.Value := DiskStr;
      CardDisk.SetSparklineValues(FDiskHistory);
      ApplyCardTrend(CardDisk, FDiskHistory, ' MB/s', 0.1);
    end;

    if CardNet <> nil then
    begin
      CardNet.Value := NetStr;
      CardNet.SetSparklineValues(FNetHistory);
      ApplyCardTrend(CardNet, FNetHistory, ' MB/s', 0.1);
    end;

    if ProgCpu <> nil then
      ProgCpu.Value := FCpu;

    if ProgMem <> nil then
      ProgMem.Value := FRam;

    if ProgDisk <> nil then
    begin
      ProgDisk.Title := 'Disk Active Time';
      ProgDisk.Value := FDiskActivePct;
      ProgDisk.Subtitle := FormatFloat('0.0', FDiskLatencyMs,
        TFormatSettings.Invariant) + ' ms avg latency';
    end;

    NowTick := GetTickCount64;
    ShouldUpdateHeavyUi := FForceGridRedrawNext or (FLastUiTick = 0) or
      ((NowTick - FLastUiTick) >= UiUpdateIntervalMs);
    // Metric cards can be refreshed more frequently than the process grid; skip the heavier rebuild until
    // its own interval expires.
  if not ShouldUpdateHeavyUi then
      Exit;

    FLastUiTick := NowTick;

    if Grid <> nil then
    begin
      // Clamp TargetCount to the actual snapshot length and the row cap.
      // Determine the number of process rows to display without exceeding either the snapshot data or the
      // configured page limit.
      TargetCount := ASnap.ProcessCount;
      if TargetCount > Length(ASnap.Processes) then
        TargetCount := Length(ASnap.Processes);
      if TargetCount > CurRowLimit then
        TargetCount := CurRowLimit;
      if TargetCount < 0 then
        TargetCount := 0;

      if FSortColumn >= 0 then
      begin
        if FSortAscending then
          Grid.SetSortIndicator(FSortColumn, gsdAscending)
        else
          Grid.SetSortIndicator(FSortColumn, gsdDescending);
      end
      else
        Grid.SetSortIndicator(-1, gsdNone);

      // Pass a local copy of the snapshot so ApplySortAndRebuild can
      // sort ASnap.Processes without mutating the const parameter.
      // Copy the record because sorting/rebuilding modifies its dynamic process array while the input
      // parameter is const.
      SnapLocal := ASnap;
      ApplySortAndRebuild(SnapLocal, TargetCount);
    end;

    RedrawDirtyControls(True, True);
  finally
    FApplyingSnapshot := False;
  end;
end;

  // Initializes form-level synchronization objects, caches, histories, process-row limits, and event
  // connections. It configures the custom controls and prepares the dashboard without starting background
  // collection before the first paint.
procedure TMainForm.FormCreate(Sender: TObject);
begin
  // Create the lock before starting any worker so shared form/worker state always has a synchronization object.
  FCritSec := TCriticalSection.Create;
  FApplyingSnapshot := False;
  FBaseCaption := Caption;
  FDestroying := False;
  FWorkerStarted := False;
  FFirstPaintDone := False;
  FIsMovingOrSizing := False;
  FHasPendingSnapshot := False;
  FForceGridRedrawNext := True;
  FHasPrevCpuTimes := False;
  FHasPrevNet := False;
  SetLength(FNetBuf, InitialNetBufSize);
  // Create per-process CPU baselines and caches once; they are reused across telemetry cycles.
  FPrevProcTimes := TDictionary<Cardinal, TProcCpuPrev>.Create;
  FSeenPids := TDictionary<Cardinal, Byte>.Create;
  FLastUiTick := 0;
  FProcessRowLimit := InitialProcessRowsPage;
  FLastSnapshotProcCount := 0;
  FLastScrollRequestTick := 0;
  FLastTimerInterval := 0;
  FSortColumn := -1;
  FSortAscending := True;

  FUserCacheBySid := TDictionary<string, string>.Create;
  FPidUserFallbackCache := TDictionary<Cardinal, string>.Create;
  FAppPids := TDictionary<Cardinal, Byte>.Create;
  FVisibleAppRootPids := TDictionary<Cardinal, Byte>.Create;
  SetLength(FSnapProcesses, 0);

  BorderStyle := bsSingle;
  BorderIcons := BorderIcons - [biMaximize];

  if Grid <> nil then
  begin
    // Preserve the grid's original message handler before inserting the scroll-expansion hook.
    FOldGridWndProc := Grid.WindowProc;
    // Intercept scroll messages while forwarding all normal processing to the saved handler.
    Grid.WindowProc := GridWndProcHook;
    Grid.OnColumnSort := GridColumnSort;
  end;

  if Chart <> nil then
  begin
    // Override the legacy TimeRanges collection still stored in the DFM.
    // Replace the time-range labels stored in the form resource with the ranges supported by this dashboard.
    Chart.TimeRanges.SetRanges(['1m', '5m', '10m', '30m', '1h', '6h']);
    Chart.ActiveRangeIndex := 0;
    Chart.AutoPreviewByRange := True;
  end;

  if Timer <> nil then
  begin
    Timer.Enabled := False;
    if Timer.Interval < 1000 then
      Timer.Interval := 1000;
    FLastTimerInterval := Timer.Interval;
  end;

  LayoutDashboard;
end;

  // Performs work that requires the form to be visible, such as finalizing initial layout and ensuring the
  // first display state is ready.
procedure TMainForm.FormShow(Sender: TObject);
begin
  // Apply runtime window styling and defer worker startup; design-time execution must not launch telemetry.
  if (not FDestroying) and (not(csDesigning in ComponentState)) then
  begin
    ApplyDarkTitleBar(Self);
    PostMessage(Handle, WM_START_TELEMETRY, 0, 0);
  end;
end;

  // Marks the form as destroying, stops timers and the worker thread, restores the grid window procedure,
  // and releases dictionaries, synchronization objects, and other resources while preventing queued UI work
  // from accessing a dying form.
procedure TMainForm.FormDestroy(Sender: TObject);
begin
  // Set the shutdown flag before releasing resources so queued callbacks and the worker stop touching the form.
  FDestroying := True;
  if Timer <> nil then
    Timer.Enabled := False;

  if (Grid <> nil) and Assigned(FOldGridWndProc) then
    Grid.WindowProc := FOldGridWndProc;

  if FWorker <> nil then
  begin
    // Request worker shutdown; the worker's termination handler also wakes its wait event.
  FWorker.Terminate;
    FWorker.WaitFor;
    FreeAndNil(FWorker);
  end;

  FreeAndNil(FUserCacheBySid);
  FreeAndNil(FPidUserFallbackCache);
  FreeAndNil(FAppPids);
  FreeAndNil(FVisibleAppRootPids);
  FreeAndNil(FPrevProcTimes);
  FreeAndNil(FSeenPids);
  FreeAndNil(FCritSec);
end;

  // Recalculates the dashboard layout when the client area changes and redraws the controls whose bounds or
  // rendered content may have changed.
procedure TMainForm.FormResize(Sender: TObject);
begin
  LayoutDashboard;
  if not FIsMovingOrSizing then
    RedrawDirtyControls(True, True);
end;

  // Handles the UI timer tick and coordinates periodic visual refresh behavior. Telemetry collection itself
  // is performed by the worker thread rather than blocking the VCL message loop.
procedure TMainForm.TimerTick(Sender: TObject);
begin
  if not(csDesigning in ComponentState) and (FWorker <> nil) then
  begin
    // Propagate interval changes to the worker only when the user or settings dialog has actually changed
    // the timer value.
  if Timer.Interval <> FLastTimerInterval then
    begin
      FLastTimerInterval := Timer.Interval;
      FWorker.SetIntervalMs(Timer.Interval);
    end;
    FWorker.TriggerNow;
  end;
end;

  // Requests an immediate telemetry sample instead of waiting for the next scheduled interval.
procedure TMainForm.BtnRefreshClick(Sender: TObject);
begin
  FForceGridRedrawNext := True;
  if FWorker <> nil then
    FWorker.TriggerNow;
end;

  // Opens the settings dialog and applies the user's selected dashboard configuration through the form's
  // settings workflow.
procedure TMainForm.BtnSettingsClick(Sender: TObject);
begin
  ShowSettingsDialog;
end;

  // Determines the selected process and opens its details view when a valid process row is selected.
procedure TMainForm.BtnDetailsClick(Sender: TObject);
var
  APid: Cardinal;
  AProcName: string;
begin
  if Grid = nil then
    Exit;

  // A category heading or empty selection has no PID and must not be passed to process-specific actions.
  if not ExtractPidFromGridRow(Grid.SelectedRowIndex, APid, AProcName) then
  begin
    TProcessDetailsDialog.ShowDetails(Self, 'Process details',
      'No process selected (or the selected row is a category header).');
    Exit;
  end;

  TProcessDetailsDialog.ShowDetails(Self, AProcName, GetProcessDetailsText(APid,
    AProcName));
end;

  // Starts the process-termination workflow for the currently selected process, including the
  // confirmation/action dialog where required.
procedure TMainForm.BtnTerminateClick(Sender: TObject);
begin
  TerminateSelectedProcess;
end;

  // Supplies the chart with the latest value corresponding to a requested metric series. It accepts only
  // metrics that this form can provide and maps each chart metric to the current telemetry field.
procedure TMainForm.ChartQueryMetricValue(Sender: TObject;
ASeries: TSkChartSeriesItem; AMetric: TSkChartSeriesMetric; var AValue: Single;
var AAccept: Boolean);
begin
  // Map each chart series metric to the latest value collected by the dashboard.
  case AMetric of
    csmCpu:
      AValue := FCpu;
    csmMemory:
      AValue := FRam;
    csmDiskActive:
      AValue := FDiskActivePct;
    csmDiskMBs:
      AValue := FDiskMBs;
    csmNetworkMBs:
      AValue := FNetMBs;
  else
    AAccept := False;
  end;
end;

  // Draws the application branding into the Skia paint box. The destination rectangle and opacity are
  // supplied by the control, allowing the drawing to scale with the layout and respect control-level
  // fading.
procedure TMainForm.BrandBoxDraw(ASender: TObject; const ACanvas: ISkCanvas;
const ADest: TRectF; const AOpacity: Single);
const
  CornerR = 10.0;
var
  Paint: ISkPaint;
  CardRRect: ISkRoundRect;
  Path: ISkPath;
  PathBuilder: ISkPathBuilder;
  LogoSize, R, Gap: Single;
  GroupW, GroupH, StartX, StartY: Single;
  LogoLeft, LogoTop, CX, CY: Single;
  TextX, BaseLine1, BaseLine2, BaseLine3: Single;
  Typeface: ISkTypeface;
  FontTitle, FontSub, FontVer: ISkFont;
  Bounds: TRectF;
  W1, W2, W3, MaxTextW: Single;
  RRect: TRectF;
begin
  // Isolate the paint-box transformations and clipping from the canvas state owned by the parent control.
  ACanvas.Save;
  try
    RRect := RectF(ADest.Left + 1, ADest.Top + 1, ADest.Right - 1,
      ADest.Bottom - 1);
    CardRRect := TSkRoundRect.Create(RRect, CornerR, CornerR);

    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Style := TSkPaintStyle.Fill;
    Paint.Color := $FF161B26;
    ACanvas.DrawRoundRect(CardRRect, Paint);

    ACanvas.Save;
    try
      // Restrict all logo and text drawing to the rounded card interior.
    ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);

      Typeface := TSkTypeface.MakeFromName('Segoe UI', TSkFontStyle.Normal);
      if Typeface = nil then
        Typeface := TSkTypeface.MakeDefault;

      FontTitle := TSkFont.Create(Typeface, 11.0);
      FontSub := TSkFont.Create(Typeface, 11.0);
      FontVer := TSkFont.Create(Typeface, 9.5);

      // Measure each label before layout so the complete logo-and-text group can be centered as one unit.
      FontTitle.MeasureText('Skia4Delphi', Bounds);
      W1 := Bounds.Width;
      FontSub.MeasureText('Powered', Bounds);
      W2 := Bounds.Width;
      FontVer.MeasureText('v1.0.0', Bounds);
      W3 := Bounds.Width;
      MaxTextW := Max(W1, Max(W2, W3));

      LogoSize := Min(ADest.Height - 16, 40.0);
      R := LogoSize * 0.5;
      Gap := 10.0;

      // Calculate the combined logo/text dimensions; centering the group avoids centering the logo and text
      // separately.
      GroupW := LogoSize + Gap + MaxTextW;
      GroupH := LogoSize;

      StartX := ADest.Left + (ADest.Width - GroupW) * 0.5;
      StartY := ADest.Top + (ADest.Height - GroupH) * 0.5;

      LogoLeft := StartX;
      LogoTop := StartY;
      CX := LogoLeft + R;
      CY := LogoTop + R;

      Paint.Color := $FFE03E52;
      // Concentric circles form the layered circular mark; each radius creates a separate colored ring.
      ACanvas.DrawCircle(CX, CY, R * 0.92, Paint);

      Paint.Color := $FF8A3AB9;
      ACanvas.DrawCircle(CX, CY, R * 0.62, Paint);

      Paint.Color := $FF161B26;
      ACanvas.DrawCircle(CX, CY, R * 0.32, Paint);

      Paint.Color := $FF1DA1F2;
      PathBuilder := TSkPathBuilder.Create;
      // Build the inner curved accent as a closed vector path using cubic Bézier segments.
      PathBuilder.MoveTo(CX - R * 0.55, CY + R * 0.35);
      PathBuilder.CubicTo(CX - R * 0.20, CY - R * 0.65, CX + R * 0.35,
        CY - R * 0.55, CX + R * 0.65, CY - R * 0.85);
      PathBuilder.LineTo(CX + R * 0.35, CY - R * 0.25);
      PathBuilder.CubicTo(CX + R * 0.05, CY - R * 0.05, CX - R * 0.15,
        CY + R * 0.15, CX - R * 0.55, CY + R * 0.35);
      PathBuilder.Close;
      Path := PathBuilder.Detach;
      ACanvas.DrawPath(Path, Paint);

      TextX := LogoLeft + LogoSize + Gap;

      BaseLine1 := CY - 11;
      BaseLine2 := CY + 1;
      BaseLine3 := CY + 13;

      Paint.Style := TSkPaintStyle.Fill;

      Paint.Color := $FFF1F5F9;
      // Draw the three text lines at calculated baselines so their vertical spacing remains consistent.
      ACanvas.DrawSimpleText('Skia4Delphi', TextX, BaseLine1, FontTitle, Paint);

      Paint.Color := $FFE2E8F0;
      ACanvas.DrawSimpleText('Powered', TextX, BaseLine2, FontSub, Paint);

      Paint.Color := $FF93C5FD;
      ACanvas.DrawSimpleText('v1.0.0', TextX, BaseLine3, FontVer, Paint);
    finally
      ACanvas.Restore;
    end;

    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Style := TSkPaintStyle.Stroke;
    Paint.StrokeWidth := 1.2;
    Paint.Color := $FF343D50;
    ACanvas.DrawRoundRect(CardRRect, Paint);

  finally
    ACanvas.Restore;
  end;
end;

  // Extracts the PID and process name associated with a data row. It rejects group/header rows and invalid
  // row indices so process actions cannot accidentally target a category heading.
function TMainForm.ExtractPidFromGridRow(ARowIndex: Integer; out APid: Cardinal;
out AProcName: string): Boolean;
var
  Row: TSkGridRow;
  PidStr: string;
begin
  Result := False;
  APid := 0;
  AProcName := '';

  if (Grid = nil) or (ARowIndex < 0) or (ARowIndex >= Grid.Rows.Count) then
    Exit;

  // Read the selected data row only after validating the index; column 0 is the process name and column 1
  // contains its PID.
  Row := Grid.Rows[ARowIndex];
  AProcName := Row.Cell[0];
  PidStr := Trim(Row.Cell[1]);

  if PidStr = '' then
    Exit;

  APid := Cardinal(StrToIntDef(PidStr, 0));
  Result := APid > 0;
end;

  // Builds the textual summary shown by the process details dialog from the selected PID and process name,
  // querying current process information where available.
function TMainForm.GetProcessDetailsText(APid: Cardinal;
const AProcName: string): string;
var
  HProc: THandle;
  ImagePath: array [0 .. MAX_PATH - 1] of WideChar;
  ImageSize: DWORD;
  CreateFT, ExitFT, KernelFT, UserFT: TFileTime;
  MemCtrs: TProcessMemoryCountersEx;
  UserName: string;
  Cat: TProcessCategory;
  CpuPct: Single;
  MemMB: Single;
  Threads: Integer;
  ParentPid: Cardinal;
  Status: string;
  I: Integer;
  ProcEntry: TProcessEntry32;
  SnapHandle: THandle;
begin
  UserName := GetShortProcessUser(APid);
  Cat := ClassifyProcess(APid, UserName, FAppPids);
  CpuPct := 0;
  MemMB := 0;
  Threads := 0;
  ParentPid := 0;
  ImagePath[0] := #0;
  Status := 'Running';

  // Take a fresh process snapshot to retrieve the selected process's parent PID and thread count.
  SnapHandle := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if SnapHandle <> INVALID_HANDLE_VALUE then
    try
      ProcEntry.dwSize := SizeOf(ProcEntry);
      if Process32First(SnapHandle, ProcEntry) then
        repeat
          if ProcEntry.th32ProcessID = APid then
          begin
            ParentPid := ProcEntry.th32ParentProcessID;
            Threads := ProcEntry.cntThreads;
            Break;
          end;
        until not Process32Next(SnapHandle, ProcEntry);
    finally
      CloseHandle(SnapHandle);
    end;

  if APid > 4 then
  begin
    // Open the selected process with query-only rights for image path, memory, and creation-time information.
    HProc := OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, APid);
    if HProc <> 0 then
      try
        ImageSize := Length(ImagePath);
        if QueryFullProcessImageNameW(HProc, 0, @ImagePath[0], ImageSize) then
          Status := 'Running (path resolved)'
        else
          ImagePath[0] := #0;

        MemCtrs := Default (TProcessMemoryCountersEx);
        MemCtrs.cb := SizeOf(MemCtrs);
        if GetProcessMemoryInfo(HProc, @MemCtrs, SizeOf(MemCtrs)) then
          MemMB := MemCtrs.PrivateWorkingSetSize / (1024.0 * 1024.0);

        if GetProcessTimes(HProc, CreateFT, ExitFT, KernelFT, UserFT) then
          Status := Format('Running (created %s)',
            [FormatDateTime('yyyy-mm-dd hh:nn:ss',
            FileTimeToLocalDateTime(CreateFT))]);
      finally
        CloseHandle(HProc);
      end;
  end;

  if (Grid <> nil) and (Grid.SelectedRowIndex >= 0) and
    (Grid.SelectedRowIndex < Grid.Rows.Count) then
  begin
    I := Pos('%', Grid.Rows[Grid.SelectedRowIndex].Cell[2]);
    if I > 0 then
      CpuPct := StrToFloatDef(Copy(Grid.Rows[Grid.SelectedRowIndex].Cell[2], 1,
        I - 1), 0.0);
  end;

  Result := 'Process Details'#13#10 + '-------------------------'#13#10 +
    Format('Name:        %s'#13#10, [AProcName]) +
    Format('PID:         %d'#13#10, [APid]) + Format('Parent PID:  %d'#13#10,
    [ParentPid]) + Format('User:        %s'#13#10, [UserName]) +
    Format('Category:    %s'#13#10, [GetEnumName(TypeInfo(TProcessCategory),
    Ord(Cat))]) + Format('Threads:     %d'#13#10, [Threads]) +
    Format('Memory:      %.1f MB'#13#10, [MemMB]) +
    Format('CPU (last):  %.1f%%'#13#10, [CpuPct]) +
    Format('Status:      %s'#13#10, [Status]) + Format('Executable:  %s'#13#10,
    [string(ImagePath)]);
end;

procedure TMainForm.ShowSettingsDialog;
var
  NewInterval: Integer;
  NewMaxRows: Integer;
begin
  if FCritSec <> nil then
  begin
    FCritSec.Enter;
    try
      NewMaxRows := FProcessRowLimit;
    finally
      FCritSec.Leave;
    end;
  end
  else
    NewMaxRows := FProcessRowLimit;

  if Timer <> nil then
    NewInterval := Timer.Interval
  else
    NewInterval := Integer(FLastTimerInterval);

  if NewInterval <= 0 then
    NewInterval := 1000;

  // The dialog returns False when cancelled; in that case none of its proposed settings are applied.
  if not TSettingsDialog.Execute(Self, NewInterval, NewMaxRows) then
    Exit;

  // Enforce the minimum supported sampling interval before updating the timer and worker.
  NewInterval := Max(1000, NewInterval);

  if Timer <> nil then
  begin
    Timer.Interval := NewInterval;
    FLastTimerInterval := NewInterval;
  end;

  if FWorker <> nil then
    FWorker.SetIntervalMs(NewInterval);

  if FCritSec <> nil then
  begin
    FCritSec.Enter;
    try
      FProcessRowLimit := NewMaxRows;
    finally
      FCritSec.Leave;
    end;
  end
  else
    FProcessRowLimit := NewMaxRows;

  FForceGridRedrawNext := True;

  if FWorker <> nil then
    FWorker.TriggerNow;
end;

procedure TMainForm.TerminateSelectedProcess;
var
  APid: Cardinal;
  AProcName: string;
  HProc: THandle;
  ErrCode: DWORD;
  MyPid: Cardinal;
begin
  if Grid = nil then
    Exit;

  if not ExtractPidFromGridRow(Grid.SelectedRowIndex, APid, AProcName) then
  begin
    TProcessActionDialog.ShowInfo(Self, 'No process selected',
      'Select a process from the list to terminate it.');
    Exit;
  end;

  MyPid := GetCurrentProcessId;
  if (APid <= 4) or (APid = MyPid) then
  begin
    TProcessActionDialog.ShowWarning(Self, 'Protected process',
      Format('Refusing to terminate critical process %s (PID %d).',
      [AProcName, APid]));
    Exit;
  end;

  // Require explicit confirmation because terminating a process discards its unsaved work and may affect
  // the system.
  if not TProcessActionDialog.Confirm(Self, 'Terminate process?',
    Format('Are you sure you want to terminate %s (PID %d)?', [AProcName, APid]))
  then
    Exit;

  // Request only termination access after validation and confirmation; query access is not sufficient for
  // this operation.
  HProc := OpenProcess(PROCESS_TERMINATE, False, APid);
  if HProc = 0 then
  begin
    ErrCode := GetLastError;
    TProcessActionDialog.ShowWarning(Self, 'Unable to open process',
      Format('Failed to open process %s (PID %d).'#13#10 +
      'Windows error code: %d', [AProcName, APid, ErrCode]));
    Exit;
  end;

  try
    // Attempt termination and report the Windows error code if the operation is denied or fails.
    if TerminateProcess(HProc, 1) then
    begin
      TProcessActionDialog.ShowInfo(Self, 'Process terminated',
        Format('Process %s (PID %d) was terminated.', [AProcName, APid]));

      FForceGridRedrawNext := True;
      if FWorker <> nil then
        FWorker.TriggerNow;
    end
    else
    begin
      ErrCode := GetLastError;
      TProcessActionDialog.ShowWarning(Self, 'Termination failed',
        Format('TerminateProcess failed for %s (PID %d).'#13#10 +
        'Windows error code: %d', [AProcName, APid, ErrCode]));
    end;
  finally
    CloseHandle(HProc);
  end;
end;

end.
