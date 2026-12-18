unit Forms.MainForm;

interface

uses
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
  WM_START_TELEMETRY = WM_APP + 101;
  UiUpdateIntervalMs = 1500;
  InitialProcessRowsPage = 2048;
  ProcessRowsPageStep = 256;
  MaxProcessRowsCap = 2048;
  MinCpuDelta100ns = 5000000;

type
  TProcessCategory = (pcApps, pcBackgrounds, pcSystem);

  TProcessSample = record
    Name: string;
    Pid: Cardinal;
    ParentPid: Cardinal;
    AppRootPid: Cardinal;
    CpuPct: Single;
    MemMB: Single;
    Threads: Cardinal;
    User: string;
    Status: string;
    Category: TProcessCategory;
  end;

  TProcCpuPrev = record
    Pid: Cardinal;
    KernelTime: UInt64;
    UserTime: UInt64;
  end;

  TTelemetrySnapshot = record
    Timestamp: TDateTime;
    CpuPct: Single;
    RamPct: Single;
    DiskMBs: Single;
    DiskActivePct: Single;
    DiskLatencyMs: Single;
    NetMBs: Single;
    CollectMs: Int64;
    ProcessCount: Integer;
    Processes: TArray<TProcessSample>;
  end;

  TMainForm = class;

  TTelemetryWorkerThread = class(TThread)
  private
    FOwner: TMainForm;
    FWakeEvent: TEvent;
    FIntervalMs: Cardinal;
    FForceOnce: Boolean;

    FPdhDll: HMODULE;
    FPdhOpenQuery: function(szDataSource: PWideChar; dwUserData: DWORD_PTR;
      var phQuery: THandle): LongInt; stdcall;
    FPdhAddEnglishCounter: function(hQuery: THandle; szFullPath: PWideChar;
      dwUserData: DWORD_PTR; var phCounter: THandle): LongInt; stdcall;
    FPdhCollectQueryData: function(hQuery: THandle): LongInt; stdcall;
    FPdhGetFormattedCounterValue: function(hCounter: THandle; dwFormat: DWORD;
      lpdwType: PDWORD; pValue: Pointer): LongInt; stdcall;
    FPdhCloseQuery: function(hQuery: THandle): LongInt; stdcall;

    FPdhQuery: THandle;
    FPdhDiskBytesCounter: THandle;
    FPdhDiskActiveCounter: THandle;
    FPdhLatencyCounter: THandle;
    FPdhReady: Boolean;

    procedure InitPdh;
    procedure ClosePdh;
    procedure ReadDiskCounters(out ADiskMBs, ADiskActivePct, ALatencyMs: Single);
  protected
    procedure Execute; override;
    procedure TerminatedSet; override;
  public
    constructor Create(AOwner: TMainForm; AIntervalMs: Cardinal);
    destructor Destroy; override;
    procedure TriggerNow;
    procedure SetIntervalMs(AIntervalMs: Cardinal);
  end;

  TMainForm = class(TForm)
    Timer: TTimer;
    CardCpu: TSkCard;
    CardMem: TSkCard;
    CardDisk: TSkCard;
    CardNet: TSkCard;
    Chart: TSkChart;
    ProgCpu: TSkProgressBarStatus;
    ProgMem: TSkProgressBarStatus;
    ProgDisk: TSkProgressBarStatus;
    Grid: TSkDataGrid;
    BtnRefresh: TSkButton;
    BtnSettings: TSkButton;
    BtnDetails: TSkButton;
    BtnTerminate: TSkButton;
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
    procedure ChartQueryMetricValue(Sender: TObject; ASeries: TSkChartSeriesItem;
        AMetric: TSkChartSeriesMetric; var AValue: Single; var AAccept: Boolean);
    procedure BrandBoxDraw(ASender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
  private
    FCritSec: TCriticalSection;

    FCpu: Single;
    FRam: Single;
    FDiskMBs: Single;
    FDiskActivePct: Single;
    FDiskLatencyMs: Single;
    FNetMBs: Single;

    FTimestamps: TArray<TDateTime>;
    FCpuHistory: TArray<Single>;
    FRamHistory: TArray<Single>;
    FDiskHistory: TArray<Single>;
    FNetHistory: TArray<Single>;

    FHasPrevCpuTimes: Boolean;
    FPrevIdle: UInt64;
    FPrevKernel: UInt64;
    FPrevUser: UInt64;
    FPrevProcTimes: TDictionary<Cardinal, TProcCpuPrev>;
    FSeenPids: TDictionary<Cardinal, Byte>;

    FHasPrevNet: Boolean;
    FPrevNetBytes: UInt64;
    FNetTimer: TStopwatch;
    FNetBuf: TBytes;

    FUserCacheBySid: TDictionary<string, string>;
    FPidUserFallbackCache: TDictionary<Cardinal, string>;
    FAppPids: TDictionary<Cardinal, Byte>;
    FVisibleAppRootPids: TDictionary<Cardinal, Byte>;

    FSnapProcesses: TArray<TProcessSample>;

    FSortColumn: Integer;
    FSortAscending: Boolean;

    FWorker: TTelemetryWorkerThread;
    FWorkerStarted: Boolean;
    FFirstPaintDone: Boolean;
    FDestroying: Boolean;
    FIsMovingOrSizing: Boolean;
    FHasPendingSnapshot: Boolean;
    FPendingSnapshot: TTelemetrySnapshot;
    FForceGridRedrawNext: Boolean;
    FBaseCaption: string;
    FApplyingSnapshot: Boolean;
    FLastUiTick: UInt64;
    FProcessRowLimit: Integer;
    FLastSnapshotProcCount: Integer;
    FLastScrollRequestTick: UInt64;
    FOldGridWndProc: TWndMethod;
    FLastTimerInterval: Cardinal;

    procedure GridWndProcHook(var Message: TMessage);
    procedure CheckAndExpandProcessLimitOnScroll;

    procedure WMEnterSizeMove(var Msg: TMessage); message WM_ENTERSIZEMOVE;
    procedure WMExitSizeMove(var Msg: TMessage); message WM_EXITSIZEMOVE;
    procedure WMPaint(var Msg: TWMPaint); message WM_PAINT;
    procedure WMStartTelemetry(var Msg: TMessage); message WM_START_TELEMETRY;

    procedure ApplyDarkTitleBar;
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
    function UpdateAndGetProcessCpu(APid: Cardinal; AKernelNow, AUserNow,
      ASysDelta: UInt64): Single;
    procedure PruneDeadPidsFromPrevTimes;
    procedure AppendHistory(var AHist: TArray<Single>; AVal: Single; AMaxLen: Integer = 30);
    procedure AppendTimestamp(ATime: TDateTime; AMaxLen: Integer = 30);
    procedure SyncChartTimeAxis;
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
    function GetProcessDetailsText(APid: Cardinal; const AProcName: string): string;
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
  HistoryCapacity = 30;
  InitialNetBufSize = 16384;
  MIB_IF_TYPE_LOOPBACK = 24;
  PDH_FMT_DOUBLE = $00000200;
  PROCESS_QUERY_LIMITED_INFORMATION = $1000;
  TOKEN_QUERY_ACCESS = $0008;

  DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1 = 19;
  DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
  DWMWA_CAPTION_COLOR = 35;

type
  TMIBIfRow = record
    wszName: array[0..255] of WideChar;
    dwIndex: DWORD;
    dwType: DWORD;
    dwMtu: DWORD;
    dwSpeed: DWORD;
    dwPhysAddrLen: DWORD;
    bPhysAddr: array[0..7] of Byte;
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
    bDescr: array[0..255] of AnsiChar;
  end;
  PMIBIfRow = ^TMIBIfRow;

  TMIBIfTable = record
    dwNumEntries: DWORD;
    table: array[0..0] of TMIBIfRow;
  end;
  PMIBIfTable = ^TMIBIfTable;

  TPdhFmtCounterValueDouble = record
    CStatus: DWORD;
    doubleValue: Double;
  end;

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

function GetIfTable(pIfTable: PMIBIfTable; pdwSize: PULONG; bOrder: BOOL): DWORD;
  stdcall; external 'iphlpapi.dll' name 'GetIfTable';

function GetProcessMemoryInfo(Process: THandle; ppsmemCounters: Pointer; cb: DWORD): BOOL;
  stdcall; external 'kernel32.dll' name 'K32GetProcessMemoryInfo';

function ConvertSidToStringSidW(Sid: PSID; var StringSid: LPWSTR): BOOL;
  stdcall; external 'advapi32.dll' name 'ConvertSidToStringSidW';

function QueryFullProcessImageNameW(hProcess: THandle; dwFlags: DWORD;
  lpExeName: LPWSTR; var lpdwSize: DWORD): BOOL;
  stdcall; external 'kernel32.dll' name 'QueryFullProcessImageNameW';

function GetFileVersionInfoSizeW(lptstrFilename: PWideChar;
  var lpdwHandle: DWORD): DWORD;
  stdcall; external 'version.dll' name 'GetFileVersionInfoSizeW';

function GetFileVersionInfoW(lptstrFilename: PWideChar; dwHandle, dwLen: DWORD;
  lpData: Pointer): BOOL;
  stdcall; external 'version.dll' name 'GetFileVersionInfoW';

function VerQueryValueW(pBlock: Pointer; lpSubBlock: PWideChar;
  var lplpBuffer: Pointer; puLen: PUINT): BOOL;
  stdcall; external 'version.dll' name 'VerQueryValueW';

function DwmSetWindowAttribute(hwnd: HWND; dwAttribute: DWORD;
  pvAttribute: Pointer; cbAttribute: DWORD): HRESULT;
  stdcall; external 'dwmapi.dll' name 'DwmSetWindowAttribute';

function FileTimeToUInt64(const AFT: TFileTime): UInt64; inline;
begin
  Result := (UInt64(AFT.dwHighDateTime) shl 32) or UInt64(AFT.dwLowDateTime);
end;


function GetProcessImagePathByPid(const APid: Cardinal): string;
var
  HProc: THandle;
  Buffer: array[0..MAX_PATH * 4 - 1] of WideChar;
  BufferLen: DWORD;
begin
  Result := '';
  if APid = 0 then
    Exit;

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

  function TryQuery(const ALangId, ACodePage: Word): Boolean;
  begin
    Result := False;

    QueryPath := Format('\StringFileInfo\%.4x%.4x\%s',
      [ALangId, ACodePage, AValueName]);

    ValuePtr := nil;
    ValueLen := 0;

    if VerQueryValueW(@Buffer[0], PWideChar(QueryPath),
      ValuePtr, @ValueLen) and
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

  if not GetFileVersionInfoW(PWideChar(AFileName), 0,
    InfoSize, @Buffer[0]) then
    Exit;

  TranslationPtr := nil;
  TranslationLen := 0;

  if VerQueryValueW(@Buffer[0], '\VarFileInfo\Translation',
    TranslationPtr, @TranslationLen) and
    (TranslationPtr <> nil) then
  begin
    TranslationCount := TranslationLen div SizeOf(DWORD);

    for I := 0 to TranslationCount - 1 do
    begin
      LangId := PWord(NativeUInt(TranslationPtr) +
        I * SizeOf(DWORD))^;

      CodePage := PWord(NativeUInt(TranslationPtr) +
        I * SizeOf(DWORD) + SizeOf(Word))^;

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


function GetApplicationDisplayName(const APid: Cardinal;
  const AFallbackName: string): string;
var
  ImagePath: string;
  pid:cardinal;
begin
  // Prefer a stable, user-facing name for well-known Windows applications.
  // Version resources are not reliable as display names: ProductName may
  // contain a generic or unexpected product string (as seen with Taskmgr.exe).
  if SameText(ExtractFileName(AFallbackName), 'Taskmgr.exe') then
    Exit('Task Manager');

  Result := '';
  if aPid = 18224 then
    Pid:=APid;
  result:=inttostr(pid);
  result:='';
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
  if containstext(Result, 'opera')  then
    result:=result;

  // Remove trailing separators and whitespace from version-resource text.
  while (Result <> '') and
    ((Result[Length(Result)] = '\') or
     (Result[Length(Result)] = '/') or
     (Result[Length(Result)] = ' ') or
     (Result[Length(Result)] = #9) or
     (Result[Length(Result)] = #10) or
     (Result[Length(Result)] = #13)) do
    Delete(Result, Length(Result), 1);
  Result := Trim(Result);
end;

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
function EnumAppWindowProc(AWnd: HWND; ALParam: LPARAM): BOOL; stdcall;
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

constructor TTelemetryWorkerThread.Create(AOwner: TMainForm; AIntervalMs: Cardinal);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FOwner := AOwner;
  FIntervalMs := Max(250, AIntervalMs);
  FForceOnce := True;
  FWakeEvent := TEvent.Create(nil, False, False, '');
  InitPdh;
end;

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

  FPdhDll := LoadLibrary('pdh.dll');
  if FPdhDll = 0 then
    Exit;

  @FPdhOpenQuery := GetProcAddress(FPdhDll, 'PdhOpenQueryW');
  @FPdhAddEnglishCounter := GetProcAddress(FPdhDll, 'PdhAddEnglishCounterW');
  @FPdhCollectQueryData := GetProcAddress(FPdhDll, 'PdhCollectQueryData');
  @FPdhGetFormattedCounterValue := GetProcAddress(FPdhDll, 'PdhGetFormattedCounterValue');
  @FPdhCloseQuery := GetProcAddress(FPdhDll, 'PdhCloseQuery');

  if not (Assigned(FPdhOpenQuery) and Assigned(FPdhAddEnglishCounter) and
    Assigned(FPdhCollectQueryData) and Assigned(FPdhGetFormattedCounterValue) and
    Assigned(FPdhCloseQuery)) then
  begin
    ClosePdh;
    Exit;
  end;

  if FPdhOpenQuery(nil, 0, FPdhQuery) <> ERROR_SUCCESS then
  begin
    ClosePdh;
    Exit;
  end;

  FPdhAddEnglishCounter(FPdhQuery, '\PhysicalDisk(_Total)\Disk Bytes/sec', 0, FPdhDiskBytesCounter);
  FPdhAddEnglishCounter(FPdhQuery, '\PhysicalDisk(_Total)\% Disk Time', 0, FPdhDiskActiveCounter);
  FPdhAddEnglishCounter(FPdhQuery, '\PhysicalDisk(_Total)\Avg. Disk sec/Transfer', 0, FPdhLatencyCounter);

  if (FPdhDiskBytesCounter <> 0) or (FPdhDiskActiveCounter <> 0) or (FPdhLatencyCounter <> 0) then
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

procedure TTelemetryWorkerThread.ReadDiskCounters(out ADiskMBs, ADiskActivePct,
  ALatencyMs: Single);
var
  FmtVal: TPdhFmtCounterValueDouble;
  CounterType: DWORD;
begin
  ADiskMBs := 0.0;
  ADiskActivePct := 0.0;
  ALatencyMs := 0.0;

  if not FPdhReady or (FPdhQuery = 0) then
    Exit;

  if FPdhCollectQueryData(FPdhQuery) <> ERROR_SUCCESS then
    Exit;

  if FPdhDiskBytesCounter <> 0 then
  begin
    ZeroMemory(@FmtVal, SizeOf(FmtVal));
    if (FPdhGetFormattedCounterValue(FPdhDiskBytesCounter, PDH_FMT_DOUBLE,
      @CounterType, @FmtVal) = ERROR_SUCCESS) and (FmtVal.CStatus = ERROR_SUCCESS) then
      ADiskMBs := Max(0.0, Single(FmtVal.doubleValue / (1024.0 * 1024.0)));
  end;

  if FPdhDiskActiveCounter <> 0 then
  begin
    ZeroMemory(@FmtVal, SizeOf(FmtVal));
    if (FPdhGetFormattedCounterValue(FPdhDiskActiveCounter, PDH_FMT_DOUBLE,
      @CounterType, @FmtVal) = ERROR_SUCCESS) and (FmtVal.CStatus = ERROR_SUCCESS) then
      ADiskActivePct := EnsureRange(Single(FmtVal.doubleValue), 0.0, 100.0);
  end;

  if FPdhLatencyCounter <> 0 then
  begin
    ZeroMemory(@FmtVal, SizeOf(FmtVal));
    if (FPdhGetFormattedCounterValue(FPdhLatencyCounter, PDH_FMT_DOUBLE,
      @CounterType, @FmtVal) = ERROR_SUCCESS) and (FmtVal.CStatus = ERROR_SUCCESS) then
      ALatencyMs := EnsureRange(Single(FmtVal.doubleValue * 1000.0), 0.0, 9999.0);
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
      Snap := FOwner.CollectSystemTelemetry;
      ReadDiskCounters(Snap.DiskMBs, Snap.DiskActivePct, Snap.DiskLatencyMs);
      if Terminated or FOwner.FDestroying then
        Break;

      // Assign the anonymous method to a local TThreadProcedure
      // variable first; this avoids the E2250 overload ambiguity
      // on TThread.Queue.
      QueueProc :=
        procedure
        begin
          if (FOwner <> nil) and (not FOwner.FDestroying) and (not Terminated) then
            FOwner.ApplyTelemetrySnapshot(Snap);
        end;
      TThread.Queue(nil, QueueProc);
    except
    end;
  end;
end;

{ ============================================================
  TMainForm
  ============================================================ }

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

  RowCountApprox := Grid.Rows.Count * 38.0;
  ViewH := Max(40.0, Grid.Height - 36.0);
  if RowCountApprox <= ViewH then
    Exit;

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

    if (CurLimit < MaxProcessRowsCap) and (CurLastCount >= CurLimit) then
    begin
      NowTick := GetTickCount64;
      if (NowTick - FLastScrollRequestTick) >= 350 then
      begin
        FLastScrollRequestTick := NowTick;
        if FCritSec <> nil then
        begin
          FCritSec.Enter;
          try
            FProcessRowLimit := Min(MaxProcessRowsCap, FProcessRowLimit + ProcessRowsPageStep);
          finally
            FCritSec.Leave;
          end;
        end
        else
          FProcessRowLimit := Min(MaxProcessRowsCap, FProcessRowLimit + ProcessRowsPageStep);

        FForceGridRedrawNext := True;
        if FWorker <> nil then
          FWorker.TriggerNow;
      end;
    end;
  end;
end;

procedure TMainForm.WMEnterSizeMove(var Msg: TMessage);
begin
  FIsMovingOrSizing := True;
  inherited;
end;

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

procedure TMainForm.WMPaint(var Msg: TWMPaint);
begin
  inherited;
  if (not FFirstPaintDone) and (not FDestroying) and (not (csDesigning in ComponentState)) then
  begin
    FFirstPaintDone := True;
    if CardCpu <> nil then CardCpu.Redraw;
    if CardMem <> nil then CardMem.Redraw;
    if CardDisk <> nil then CardDisk.Redraw;
    if CardNet <> nil then CardNet.Redraw;
    if Chart <> nil then Chart.Redraw;
    if ProgCpu <> nil then ProgCpu.Redraw;
    if ProgMem <> nil then ProgMem.Redraw;
    if ProgDisk <> nil then ProgDisk.Redraw;
    if Grid <> nil then Grid.Redraw;
    if BrandBox <> nil then BrandBox.Redraw;
    PostMessage(Handle, WM_START_TELEMETRY, 0, 0);
  end;
end;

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

  IntervalMs := 1500;
  if Timer <> nil then
  begin
    if Timer.Interval < 1500 then
      Timer.Interval := 1500;
    IntervalMs := Timer.Interval;
  end;

  FWorker := TTelemetryWorkerThread.Create(Self, IntervalMs);
  FWorkerStarted := True;
  FWorker.Start;

  if Timer <> nil then
    Timer.Enabled := True;
end;

procedure TMainForm.ApplyDarkTitleBar;
var
  UseDark: BOOL;
  CaptionColor: DWORD;
  Color: TAlphaColor;
begin
  if csDesigning in ComponentState then
    Exit;

  UseDark := True;
  if DwmSetWindowAttribute(Handle, DWMWA_USE_IMMERSIVE_DARK_MODE,
    @UseDark, SizeOf(UseDark)) <> S_OK then
  begin
    DwmSetWindowAttribute(Handle, DWMWA_USE_IMMERSIVE_DARK_MODE_BEFORE_20H1,
      @UseDark, SizeOf(UseDark));
  end;

  Color := $FF161B26;
  CaptionColor :=
    (DWORD((Color shr 16) and $FF)) or
    (DWORD((Color shr 8)  and $FF) shl 8) or
    (DWORD(Color and $FF)         shl 16);
  DwmSetWindowAttribute(Handle, DWMWA_CAPTION_COLOR,
    @CaptionColor, SizeOf(CaptionColor));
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
  Ret := GetIfTable(IfTable, @TableSize, False);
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

  MaxEntries := (Length(FNetBuf) - Integer(SizeOf(DWORD))) div Integer(SizeOf(TMIBIfRow));
  if MaxEntries <= 0 then
    Exit;

  EntryCount := Min(Integer(IfTable^.dwNumEntries), MaxEntries);
  if EntryCount <= 0 then
    Exit;

  TotalBytes := 0;
  RowPtr := @IfTable^.table[0];
  for I := 0 to EntryCount - 1 do
  begin
    if RowPtr^.dwType <> MIB_IF_TYPE_LOOPBACK then
      TotalBytes := TotalBytes + UInt64(RowPtr^.dwInOctets) + UInt64(RowPtr^.dwOutOctets);
    Inc(RowPtr);
  end;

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

  if (ElapsedSec > 0.05) and (TotalBytes >= FPrevNetBytes) then
  begin
    DeltaBytes := TotalBytes - FPrevNetBytes;
    Result := Single((DeltaBytes / (1024.0 * 1024.0)) / ElapsedSec);
  end;

  FPrevNetBytes := TotalBytes;
end;

function TMainForm.IsSystemServiceAccount(const AUser: string): Boolean;
var
  U: string;
begin
  U := UpperCase(Trim(AUser));
  Result := (U = 'SYSTEM') or (U = 'LOCAL SERVICE') or (U = 'NETWORK SERVICE') or
    (U = 'NT AUTHORITY\SYSTEM') or (U = 'NT AUTHORITY\LOCAL SERVICE') or
    (U = 'NT AUTHORITY\NETWORK SERVICE');
end;

function TMainForm.IsNonAppUtilityExe(const AProcName: string): Boolean;
var
  N: string;
begin
  N := LowerCase(Trim(AProcName));
  Result := (N = 'acpowernotification.exe') or
    (N = 'asusosd.exe') or
    (N = 'conhost.exe') or (N = 'openconsole.exe') or
    (N = 'dllhost.exe') or (N = 'rundll32.exe') or (N = 'werfault.exe') or
    (N = 'wermgr.exe') or (N = 'backgroundtaskhost.exe') or
    (N = 'runtimebroker.exe') or (N = 'applicationframehost.exe') or
    (N = 'systemsettings.exe') or
    (N = 'systemsettingshost.exe');
end;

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
//   1. Processes that own a visible top-level window.
//   2. Their direct children ONLY when the child has the SAME
//      executable name as the parent (browser renderers, Delphi
//      helpers, etc.).
// The Windows shell (explorer.exe) and system utilities are never
// treated as Apps so their many background children are not pulled
// into the Apps category.

procedure TMainForm.CollectVisibleAppPids(const AAppPids: TDictionary<Cardinal, Byte>;
  const AProcs: TArray<TProcessSample>);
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
  EnumWindows(@EnumAppWindowProc, LPARAM(AAppPids));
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

function TMainForm.ClassifyProcess(const APid: Cardinal; const AUser: string;
  const AAppPids: TDictionary<Cardinal, Byte>): TProcessCategory;
var
  UpperUser: string;
begin
  if APid <= 4 then
    Exit(pcSystem);

  UpperUser := UpperCase(Trim(AUser));
  if (UpperUser = 'SYSTEM') or (UpperUser = 'LOCAL SERVICE') or
     (UpperUser = 'NETWORK SERVICE') then
    Exit(pcSystem);

  if (AAppPids <> nil) and AAppPids.ContainsKey(APid) then
    Exit(pcApps);

  Result := pcBackgrounds;
end;

function TMainForm.GetShortProcessUser(const APid: Cardinal): string;
var
  HProc, HToken: THandle;
  BufSize: DWORD;
  TokenUserPtr: PTokenUser;
  NameBuf, DomainBuf: array[0..255] of WideChar;
  NameLen, DomainLen: DWORD;
  SidUse: SID_NAME_USE;
  SidKey, CachedName: string;
begin
  if (FPidUserFallbackCache <> nil) and FPidUserFallbackCache.TryGetValue(APid, Result) then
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
    if not OpenProcessToken(HProc, TOKEN_QUERY_ACCESS, HToken) then
      Exit;

    try
      BufSize := 0;
      GetTokenInformation(HToken, TokenUser, nil, 0, BufSize);
      if (BufSize = 0) or (GetLastError <> ERROR_INSUFFICIENT_BUFFER) then
        Exit;

      GetMem(TokenUserPtr, BufSize);
      try
        if not GetTokenInformation(HToken, TokenUser, TokenUserPtr, BufSize, BufSize) then
          Exit;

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

    AProcs := Ordered;
  finally
    PidCategoryMap.Free;
  end;
end;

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

  SnapHandle := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if SnapHandle = INVALID_HANDLE_VALUE then
  begin
    ASnap.ProcessCount := 0;
    SetLength(ASnap.Processes, 0);
    Exit;
  end;

  try
    ProcEntry.dwSize := SizeOf(ProcEntry);
    if Process32First(SnapHandle, ProcEntry) then
    begin
      repeat
        if TotalFound >= Length(AllProcs) then
          SetLength(AllProcs, Length(AllProcs) * 2);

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
          HProc := OpenProcess(PROCESS_QUERY_INFORMATION,
            False, ProcEntry.th32ProcessID);
          if HProc <> 0 then
          begin
            try
              MemCtrs := Default(TProcessMemoryCountersEx);
              MemCtrs.cb := SizeOf(MemCtrs);
              if GetProcessMemoryInfo(HProc, @MemCtrs, SizeOf(MemCtrs)) then
                AllProcs[TotalFound].MemMB :=
                  Max(0.0, Single(MemCtrs.PrivateWorkingSetSize /
                    (1024.0 * 1024.0)));

              if AValidCpuSample and (ASysDelta > 0) and GetProcessTimes(HProc,
                ProcCreateFT, ProcExitFT, ProcKernelFT, ProcUserFT) then
                AllProcs[TotalFound].CpuPct := UpdateAndGetProcessCpu(
                  ProcEntry.th32ProcessID,
                  FileTimeToUInt64(ProcKernelFT),
                  FileTimeToUInt64(ProcUserFT),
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
  CollectVisibleAppPids(FAppPids, AllProcs);

  // First classify every process. This must be a separate pass because
  // the process snapshot order does not guarantee that parents precede children.
  for I := 0 to TotalFound - 1 do
  begin
    if IsNonAppUtilityExe(AllProcs[I].Name) then
      AllProcs[I].Category := pcBackgrounds
    else
      AllProcs[I].Category := ClassifyProcess(AllProcs[I].Pid,
        AllProcs[I].User, FAppPids);
    AllProcs[I].AppRootPid := 0;
  end;

  // Then resolve a common root PID for each application process tree.
  for I := 0 to TotalFound - 1 do
    if AllProcs[I].Category = pcApps then
    begin
      var CurPid: Cardinal := AllProcs[I].Pid;
      var CurIdx: Integer := I;
      var ParIdx: Integer;
      var Depth: Integer := 0;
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
      while (Depth < 64) and
            ((FVisibleAppRootPids = nil) or
             not FVisibleAppRootPids.ContainsKey(CurPid)) do
      begin
        ParIdx := FindProcIdx(AllProcs, AllProcs[CurIdx].ParentPid);
        if (ParIdx < 0) or (AllProcs[ParIdx].Category <> pcApps) then
          Break;
        CurPid := AllProcs[ParIdx].Pid;
        CurIdx := ParIdx;
        Inc(Depth);
      end;

      if (FVisibleAppRootPids = nil) or
         not FVisibleAppRootPids.ContainsKey(CurPid) then
        CurPid := AllProcs[I].Pid;
      AllProcs[I].AppRootPid := CurPid;
    end;

  // Default: stable order by name (case-insensitive) so the order
  // does not jump on every tick. The active sort column (if any) is
  // applied later in ApplySortAndRebuild.
  TArray.Sort<TProcessSample>(AllProcs,
    TComparer<TProcessSample>.Construct(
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

  OrderProcessesForTree(ASnap.Processes);
  ASnap.ProcessCount := KeepCount;
end;

// Rebuild the grid content in place: each existing row is updated
// cell by cell, extra rows are created if needed. No ClearRows, so
// scroll position, selection and expand/collapse state are preserved.
//
// Layout order: for each category (Apps, Backgrounds, System):
//   1. Category header row
//   2. All process rows of that category
//
// Parent resolution rules:
//   - Only inside the Apps category, and only when the parent has the
//     same executable name as the child (browser sub-processes, etc.).
//   - A process cannot be its own parent.
//   - Otherwise the parent is the category header.
//
// Each row gets a stable Tag so the grid can remember its expanded
// state across refreshes even when the header text changes:
//   - Category headers: Tag = Ord(Category) + 1 (1..3)
//   - Process rows:     Tag = Process PID (always > 4)
procedure TMainForm.PopulateGroupedGridRows(const ASnap: TTelemetrySnapshot;
  const ATargetCount: Integer);
var
  GroupRowIdx: array[TProcessCategory] of Integer;
  ProcessCount: array[TProcessCategory] of Integer;
  AppGroupCount: Integer;
  GroupCpuSum: array[TProcessCategory] of Double;
  GroupMemSum: array[TProcessCategory] of Double;
  GroupThreadsSum: array[TProcessCategory] of Cardinal;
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

  function IsValidAppProcess(const AIndex: Integer): Boolean;
  begin
    Result := (AIndex >= 0) and (AIndex < SafeTarget) and
      (ASnap.Processes[AIndex].Category = pcApps);
  end;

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
        AppRootKey := IntToStr(ASnap.Processes[I].AppRootPid);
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
          Row.UpdateCells([
            Format('Apps (%d)', [AppGroupCount]), '',
            FormatFloat('0.0', GroupCpuSum[Cat], TFormatSettings.Invariant) + '%',
            FormatFloat('0.0', GroupMemSum[Cat], TFormatSettings.Invariant) + ' MB',
            IntToStr(GroupThreadsSum[Cat]), '', 'Active'
          ], 0, 0, $FFE2E8F0, gikFolder);
        pcBackgrounds:
          Row.UpdateCells([
            Format('Background processes (%d)', [ProcessCount[Cat]]), '',
            FormatFloat('0.0', GroupCpuSum[Cat], TFormatSettings.Invariant) + '%',
            FormatFloat('0.0', GroupMemSum[Cat], TFormatSettings.Invariant) + ' MB',
            IntToStr(GroupThreadsSum[Cat]), '', 'Running'
          ], 0, 0, $FFE2E8F0, gikFolder);
      else
        Row.UpdateCells([
          Format('Windows processes (%d)', [ProcessCount[Cat]]), '',
          FormatFloat('0.0', GroupCpuSum[Cat], TFormatSettings.Invariant) + '%',
          FormatFloat('0.0', GroupMemSum[Cat], TFormatSettings.Invariant) + ' MB',
          IntToStr(GroupThreadsSum[Cat]), 'SYSTEM', 'Running'
        ], 0, 0, $FFE2E8F0, gikFolder);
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
          AppRootKey := IntToStr(ASnap.Processes[I].AppRootPid);
          IsFirstAppName := not SeenAppNames.ContainsKey(AppRootKey);
          if not IsFirstAppName then
            Continue;
          SeenAppNames.Add(AppRootKey, 1);

          RootProcessIndex := FindProcIdx(ASnap.Processes,
            ASnap.Processes[I].AppRootPid);
          if RootProcessIndex >= 0 then
            AppName := GetApplicationDisplayName(
              ASnap.Processes[RootProcessIndex].Pid,
              ASnap.Processes[RootProcessIndex].Name)
          else
            AppName := GetApplicationDisplayName(
              ASnap.Processes[I].Pid, ASnap.Processes[I].Name);

          AppProcessCount := 0;
          AppCpuSum := 0.0;
          AppMemSum := 0.0;
          AppThreadsSum := 0;
          for J := 0 to SafeTarget - 1 do
            if IsValidAppProcess(J) and
               (ASnap.Processes[J].AppRootPid = ASnap.Processes[I].AppRootPid) then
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
          Row.UpdateCells([
            Format('%s (%d)', [AppName, AppProcessCount]), '',
            FormatFloat('0.0', AppCpuSum, TFormatSettings.Invariant) + '%',
            FormatFloat('0.0', AppMemSum, TFormatSettings.Invariant) + ' MB',
            IntToStr(AppThreadsSum), '', 'Active'
          ], 0, 0, $FFF8FAFC, gikApp);
          Row.ParentIndex := GroupRowIdx[Cat];
          // Stable negative tag preserves expand/collapse state across refreshes.
          Row.Tag := -NativeInt(ASnap.Processes[I].AppRootPid);
          Row.Selected := False;
          Inc(RowIdx);

          for J := 0 to SafeTarget - 1 do
            if IsValidAppProcess(J) and
               (ASnap.Processes[J].AppRootPid = ASnap.Processes[I].AppRootPid) then
            begin
              GetSafeMetrics(J, SafeCpu, SafeMem);
              Row := Grid.EnsureRow(RowIdx);
              Row.UpdateCellsEx([
                ASnap.Processes[J].Name,
                IntToStr(ASnap.Processes[J].Pid),
                FormatFloat('0.0', SafeCpu, TFormatSettings.Invariant) + '%',
                FormatFloat('0.0', SafeMem, TFormatSettings.Invariant) + ' MB',
                IntToStr(ASnap.Processes[J].Threads),
                ASnap.Processes[J].User,
                ASnap.Processes[J].Status
              ], SafeCpu, SafeMem, $FFE2E8F0, gikApp, nil);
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
          Row.UpdateCellsEx([
            ASnap.Processes[I].Name,
            IntToStr(ASnap.Processes[I].Pid),
            FormatFloat('0.0', SafeCpu, TFormatSettings.Invariant) + '%',
            FormatFloat('0.0', SafeMem, TFormatSettings.Invariant) + ' MB',
            IntToStr(ASnap.Processes[I].Threads),
            ASnap.Processes[I].User,
            ASnap.Processes[I].Status
          ], SafeCpu, SafeMem, $FFE2E8F0,
            GetProcessIconKind(ASnap.Processes[I].Name,
              ASnap.Processes[I].User, Cat), nil);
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

function TMainForm.UpdateAndGetProcessCpu(APid: Cardinal; AKernelNow, AUserNow,
  ASysDelta: UInt64): Single;
var
  Prev: TProcCpuPrev;
  ProcDelta: UInt64;
begin
  Result := 0.0;
  if FPrevProcTimes = nil then
    Exit;

  if FPrevProcTimes.TryGetValue(APid, Prev) then
  begin
    if (ASysDelta > 0) and (AKernelNow >= Prev.KernelTime) and (AUserNow >= Prev.UserTime) then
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

procedure TMainForm.AppendHistory(var AHist: TArray<Single>; AVal: Single; AMaxLen: Integer);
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

procedure TMainForm.AppendTimestamp(ATime: TDateTime; AMaxLen: Integer);
var
  Len, I: Integer;
begin
  Len := Length(FTimestamps);
  if Len < AMaxLen then
  begin
    SetLength(FTimestamps, Len + 1);
    FTimestamps[Len] := ATime;
  end
  else if AMaxLen > 0 then
  begin
    for I := 0 to AMaxLen - 2 do
      FTimestamps[I] := FTimestamps[I + 1];
    FTimestamps[AMaxLen - 1] := ATime;
  end;
end;

procedure TMainForm.SyncChartTimeAxis;
const
  MaxAxisTicks = 5;
var
  Count, TickCount, I, Idx: Integer;
  NewLabels: TArray<string>;
begin
  if Chart = nil then
    Exit;

  Count := Length(FTimestamps);
  if Count <= 0 then
    Exit;

  Chart.AutoPreviewByRange := False;

  TickCount := Min(MaxAxisTicks, Count);
  SetLength(NewLabels, TickCount);

  if TickCount = 1 then
    NewLabels[0] := FormatDateTime('hh:nn:ss', FTimestamps[Count - 1])
  else
    for I := 0 to TickCount - 1 do
    begin
      Idx := Round((I / (TickCount - 1)) * (Count - 1));
      NewLabels[I] := FormatDateTime('hh:nn:ss', FTimestamps[Idx]);
    end;

  Chart.XLabels.SetLabels(NewLabels);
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
  ContentLeft, ContentW, CardW, TopAreaY, MidTop, MidH, BottomTop, BottomH: Single;
  I: Integer;
  Cards: array[0..3] of TSkCard;
  Bars: array[0..2] of TSkProgressBarStatus;
  BarH: Single;
  Btns: array[0..3] of TSkButton;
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
      Cards[I].SetBounds(Round(ContentLeft + I * (CardW + Gap)), Round(TopAreaY),
        Round(CardW), CardH);

  MidTop := TopAreaY + CardH + Gap;
  MidH := 252;

  if Chart <> nil then
    Chart.SetBounds(Round(ContentLeft), Round(MidTop), Round(ContentW * 0.52), Round(MidH));

  Bars[0] := ProgCpu;
  Bars[1] := ProgMem;
  Bars[2] := ProgDisk;
  BarH := (MidH - Gap * 2) / 3.0;

  for I := 0 to 2 do
    if Bars[I] <> nil then
      Bars[I].SetBounds(Round(ContentLeft + ContentW * 0.52 + Gap),
        Round(MidTop + I * (BarH + Gap)), Round(ContentW * 0.48 - Gap), Round(BarH));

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
    BrandBox.SetBounds(
      Round(ContentLeft + ContentW - BtnW),
      Round(BottomTop + 4 * (BtnH + Gap)),
      BtnW,
      Max(40, Round(BottomH - 4 * (BtnH + Gap)))
    );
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
  Result := Default(TTelemetrySnapshot);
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
    Result.RamPct := EnsureRange(
      Single(((MemStatus.ullTotalPhys - MemStatus.ullAvailPhys) / MemStatus.ullTotalPhys) * 100.0),
      0.0, 100.0)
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
      if (KernelNow >= FPrevKernel) and (UserNow >= FPrevUser) and (IdleNow >= FPrevIdle) then
      begin
        SysDelta := (KernelNow - FPrevKernel) + (UserNow - FPrevUser);
        IdleDelta := IdleNow - FPrevIdle;
        if (SysDelta >= MinCpuDelta100ns) and (SysDelta >= IdleDelta) then
        begin
          Result.CpuPct := EnsureRange(
            Single(((SysDelta - IdleDelta) / SysDelta) * 100.0),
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

  PopulateProcessesSnapshot(Result, RowCap, Integer(Min(UInt64(High(Integer)), SysDelta)),
    ValidCpuSample);

  PruneDeadPidsFromPrevTimes;

  Sw.Stop;
  Result.CollectMs := Sw.ElapsedMilliseconds;
end;

procedure TMainForm.RedrawDirtyControls(ADrawCards, ADrawGrid: Boolean);
begin
  if FDestroying or FIsMovingOrSizing or (csDestroying in ComponentState) then
    Exit;

  if ADrawCards then
  begin
    if CardCpu <> nil then CardCpu.Redraw;
    if CardMem <> nil then CardMem.Redraw;
    if CardDisk <> nil then CardDisk.Redraw;
    if CardNet <> nil then CardNet.Redraw;
    if ProgCpu <> nil then ProgCpu.Redraw;
    if ProgMem <> nil then ProgMem.Redraw;
    if ProgDisk <> nil then ProgDisk.Redraw;
  end;

  if ADrawGrid and (Grid <> nil) then
  begin
    Grid.Redraw;
    FForceGridRedrawNext := False;
  end;
end;

procedure TMainForm.ApplyCardTrend(ACard: TSkCard; const AHistory: TArray<Single>;
  const AUnit: string; ANeutralThreshold: Single = 0.05;
  APositiveColor: TAlphaColor = $FF6EE7B7;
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

    if IsNan(PrevVal) or IsInfinite(PrevVal) or IsNan(CurrVal) or IsInfinite(CurrVal) then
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
        NewText := FormatFloat('+0.0;-0.0;0.0', Delta, TFormatSettings.Invariant) + AUnit;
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

function TMainForm.CompareProcessesByColumn(const L, R: TProcessSample;
  AColumn: Integer): Integer;
begin
  case AColumn of
    1: Result := CompareValue(L.Pid, R.Pid);
    2: Result := CompareValue(L.CpuPct, R.CpuPct);
    3: Result := CompareValue(L.MemMB, R.MemMB);
    4: Result := CompareValue(L.Threads, R.Threads);
    5: Result := CompareText(L.User, R.User);
    6: Result := CompareText(L.Status, R.Status);
  else
    Result := CompareText(L.Name, R.Name);
  end;
end;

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
    FSortColumn := AColumnIndex;
    FSortAscending := ADirection = gsdAscending;
  end;
  FForceGridRedrawNext := True;
  if FWorker <> nil then
    FWorker.TriggerNow;
end;

procedure TMainForm.ApplySortAndRebuild(var ASnap: TTelemetrySnapshot;
  ATargetCount: Integer);
var
  SortCol: Integer;
  SortAsc: Boolean;
  Comparer: IComparer<TProcessSample>;
  SubSlice: TArray<TProcessSample>;
  I: Integer;
begin
  if ATargetCount < 0 then
    ATargetCount := 0;
  if ATargetCount > Length(ASnap.Processes) then
    ATargetCount := Length(ASnap.Processes);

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

    Comparer := TComparer<TProcessSample>.Construct(
      function(const L, R: TProcessSample): Integer
      begin
        Result := CompareProcessesByColumn(L, R, SortCol);
        if not SortAsc then
          Result := -Result;
        if Result = 0 then
          Result := CompareText(L.Name, R.Name);
        if Result = 0 then
          Result := CompareValue(L.Pid, R.Pid);
      end);

    TArray.Sort<TProcessSample>(SubSlice, Comparer);
    OrderProcessesForTree(SubSlice);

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

  if FIsMovingOrSizing then
  begin
    FPendingSnapshot := ASnap;
    FHasPendingSnapshot := True;
    Exit;
  end;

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

    AppendTimestamp(SampleTime, HistoryCapacity);
    AppendHistory(FCpuHistory, FCpu, HistoryCapacity);
    AppendHistory(FRamHistory, FRam, HistoryCapacity);
    AppendHistory(FDiskHistory, FDiskMBs, HistoryCapacity);
    AppendHistory(FNetHistory, FNetMBs, HistoryCapacity);

    CpuStr := FormatFloat('0.0', FCpu, TFormatSettings.Invariant) + '%';
    RamStr := FormatFloat('0.0', FRam, TFormatSettings.Invariant) + '%';
    DiskStr := FormatFloat('0.0', FDiskMBs, TFormatSettings.Invariant) + ' MB/s';
    NetStr := FormatFloat('0.0', FNetMBs, TFormatSettings.Invariant) + ' MB/s';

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
      ProgDisk.Subtitle := FormatFloat('0.0', FDiskLatencyMs, TFormatSettings.Invariant) +
        ' ms avg latency';
    end;

    NowTick := GetTickCount64;
    ShouldUpdateHeavyUi := FForceGridRedrawNext or (FLastUiTick = 0) or
      ((NowTick - FLastUiTick) >= UiUpdateIntervalMs);
    if not ShouldUpdateHeavyUi then
      Exit;

    FLastUiTick := NowTick;

    if Chart <> nil then
    begin
      Chart.AutoPreviewByRange := False;
      Chart.SampleMetrics(HistoryCapacity);
      SyncChartTimeAxis;
    end;

    if Grid <> nil then
    begin
      // Clamp TargetCount to the actual snapshot length and the row cap.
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
      SnapLocal := ASnap;
      ApplySortAndRebuild(SnapLocal, TargetCount);
    end;

    RedrawDirtyControls(True, True);
  finally
    FApplyingSnapshot := False;
  end;
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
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
  FPrevProcTimes := TDictionary<Cardinal, TProcCpuPrev>.Create;
  FSeenPids := TDictionary<Cardinal, Byte>.Create;
  SetLength(FTimestamps, 0);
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
    FOldGridWndProc := Grid.WindowProc;
    Grid.WindowProc := GridWndProcHook;
    Grid.OnColumnSort := GridColumnSort;
  end;

  if Chart <> nil then
    Chart.AutoPreviewByRange := False;

  if Timer <> nil then
  begin
    Timer.Enabled := False;
    if Timer.Interval < 1500 then
      Timer.Interval := 1500;
    FLastTimerInterval := Timer.Interval;
  end;

  LayoutDashboard;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  if (not FDestroying) and (not (csDesigning in ComponentState)) then
  begin
    ApplyDarkTitleBar;
    PostMessage(Handle, WM_START_TELEMETRY, 0, 0);
  end;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FDestroying := True;
  if Timer <> nil then
    Timer.Enabled := False;

  if (Grid <> nil) and Assigned(FOldGridWndProc) then
    Grid.WindowProc := FOldGridWndProc;

  if FWorker <> nil then
  begin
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

procedure TMainForm.FormResize(Sender: TObject);
begin
  LayoutDashboard;
  if not FIsMovingOrSizing then
    RedrawDirtyControls(True, True);
end;

procedure TMainForm.TimerTick(Sender: TObject);
begin
  if not (csDesigning in ComponentState) and (FWorker <> nil) then
  begin
    if Timer.Interval <> FLastTimerInterval then
    begin
      FLastTimerInterval := Timer.Interval;
      FWorker.SetIntervalMs(Timer.Interval);
    end;
    FWorker.TriggerNow;
  end;
end;

procedure TMainForm.BtnRefreshClick(Sender: TObject);
begin
  FForceGridRedrawNext := True;
  if FWorker <> nil then
    FWorker.TriggerNow;
end;

procedure TMainForm.BtnSettingsClick(Sender: TObject);
begin
  ShowSettingsDialog;
end;

procedure TMainForm.BtnDetailsClick(Sender: TObject);
var
  APid: Cardinal;
  AProcName: string;
begin
  if Grid = nil then
    Exit;

  if not ExtractPidFromGridRow(Grid.SelectedRowIndex, APid, AProcName) then
  begin
    TProcessDetailsDialog.ShowDetails(
      Self,
      'Process details',
      'No process selected (or the selected row is a category header).'
    );
    Exit;
  end;

  TProcessDetailsDialog.ShowDetails(
    Self,
    AProcName,
    GetProcessDetailsText(APid, AProcName)
  );
end;

procedure TMainForm.BtnTerminateClick(Sender: TObject);
begin
  TerminateSelectedProcess;
end;

procedure TMainForm.ChartQueryMetricValue(Sender: TObject; ASeries:
    TSkChartSeriesItem; AMetric: TSkChartSeriesMetric; var AValue: Single; var
    AAccept: Boolean);
begin
  case AMetric of
    csmCpu:        AValue := FCpu;
    csmMemory:     AValue := FRam;
    csmDiskActive: AValue := FDiskActivePct;
    csmDiskMBs:    AValue := FDiskMBs;
    csmNetworkMBs: AValue := FNetMBs;
  else
    AAccept := False;
  end;
end;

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
  ACanvas.Save;
  try
    RRect := RectF(ADest.Left + 1, ADest.Top + 1,
      ADest.Right - 1, ADest.Bottom - 1);
    CardRRect := TSkRoundRect.Create(RRect, CornerR, CornerR);

    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Style := TSkPaintStyle.Fill;
    Paint.Color := $FF161B26;
    ACanvas.DrawRoundRect(CardRRect, Paint);

    ACanvas.Save;
    try
      ACanvas.ClipRoundRect(CardRRect, TSkClipOp.Intersect, True);

      Typeface := TSkTypeface.MakeFromName('Segoe UI', TSkFontStyle.Normal);
      if Typeface = nil then
        Typeface := TSkTypeface.MakeDefault;

      FontTitle := TSkFont.Create(Typeface, 11.0);
      FontSub := TSkFont.Create(Typeface, 11.0);
      FontVer := TSkFont.Create(Typeface, 9.5);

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

      GroupW := LogoSize + Gap + MaxTextW;
      GroupH := LogoSize;

      StartX := ADest.Left + (ADest.Width - GroupW) * 0.5;
      StartY := ADest.Top + (ADest.Height - GroupH) * 0.5;

      LogoLeft := StartX;
      LogoTop := StartY;
      CX := LogoLeft + R;
      CY := LogoTop + R;

      Paint.Color := $FFE03E52;
      ACanvas.DrawCircle(CX, CY, R * 0.92, Paint);

      Paint.Color := $FF8A3AB9;
      ACanvas.DrawCircle(CX, CY, R * 0.62, Paint);

      Paint.Color := $FF161B26;
      ACanvas.DrawCircle(CX, CY, R * 0.32, Paint);

      Paint.Color := $FF1DA1F2;
      PathBuilder := TSkPathBuilder.Create;
      PathBuilder.MoveTo(CX - R * 0.55, CY + R * 0.35);
      PathBuilder.CubicTo(
        CX - R * 0.20, CY - R * 0.65,
        CX + R * 0.35, CY - R * 0.55,
        CX + R * 0.65, CY - R * 0.85
      );
      PathBuilder.LineTo(CX + R * 0.35, CY - R * 0.25);
      PathBuilder.CubicTo(
        CX + R * 0.05, CY - R * 0.05,
        CX - R * 0.15, CY + R * 0.15,
        CX - R * 0.55, CY + R * 0.35
      );
      PathBuilder.Close;
      Path := PathBuilder.Detach;
      ACanvas.DrawPath(Path, Paint);

      TextX := LogoLeft + LogoSize + Gap;

      BaseLine1 := CY - 11;
      BaseLine2 := CY + 1;
      BaseLine3 := CY + 13;

      Paint.Style := TSkPaintStyle.Fill;

      Paint.Color := $FFF1F5F9;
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

  Row := Grid.Rows[ARowIndex];
  AProcName := Row.Cell[0];
  PidStr := Trim(Row.Cell[1]);

  if PidStr = '' then
    Exit;

  APid := Cardinal(StrToIntDef(PidStr, 0));
  Result := APid > 0;
end;

function TMainForm.GetProcessDetailsText(APid: Cardinal;
  const AProcName: string): string;
var
  HProc: THandle;
  ImagePath: array[0..MAX_PATH - 1] of WideChar;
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
    HProc := OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, APid);
    if HProc <> 0 then
    try
      ImageSize := Length(ImagePath);
      if QueryFullProcessImageNameW(HProc, 0, @ImagePath[0], ImageSize) then
        Status := 'Running (path resolved)'
      else
        ImagePath[0] := #0;

      MemCtrs := Default(TProcessMemoryCountersEx);
      MemCtrs.cb := SizeOf(MemCtrs);
      if GetProcessMemoryInfo(HProc, @MemCtrs, SizeOf(MemCtrs)) then
        MemMB := MemCtrs.PrivateWorkingSetSize / (1024.0 * 1024.0);

      if GetProcessTimes(HProc, CreateFT, ExitFT, KernelFT, UserFT) then
        Status := Format('Running (created %s)',
          [FormatDateTime('yyyy-mm-dd hh:nn:ss', FileTimeToLocalDateTime(CreateFT))]);
    finally
      CloseHandle(HProc);
    end;
  end;

  if (Grid <> nil) and (Grid.SelectedRowIndex >= 0) and
     (Grid.SelectedRowIndex < Grid.Rows.Count) then
  begin
    I := Pos('%', Grid.Rows[Grid.SelectedRowIndex].Cell[2]);
    if I > 0 then
      CpuPct := StrToFloatDef(Copy(Grid.Rows[Grid.SelectedRowIndex].Cell[2], 1, I - 1), 0.0);
  end;

  Result :=
    'Process Details'#13#10 +
    '-------------------------'#13#10 +
    Format('Name:        %s'#13#10, [AProcName]) +
    Format('PID:         %d'#13#10, [APid]) +
    Format('Parent PID:  %d'#13#10, [ParentPid]) +
    Format('User:        %s'#13#10, [UserName]) +
    Format('Category:    %s'#13#10, [GetEnumName(TypeInfo(TProcessCategory), Ord(Cat))]) +
    Format('Threads:     %d'#13#10, [Threads]) +
    Format('Memory:      %.1f MB'#13#10, [MemMB]) +
    Format('CPU (last):  %.1f%%'#13#10, [CpuPct]) +
    Format('Status:      %s'#13#10, [Status]) +
    Format('Executable:  %s'#13#10, [string(ImagePath)]);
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
    NewInterval := 1500;

  if not TSettingsDialog.Execute(
    Self, NewInterval, NewMaxRows) then
    Exit;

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
    TProcessActionDialog.ShowInfo(
      Self,
      'No process selected',
      'Select a process from the list to terminate it.'
    );
    Exit;
  end;

  MyPid := GetCurrentProcessId;
  if (APid <= 4) or (APid = MyPid) then
  begin
    TProcessActionDialog.ShowWarning(
      Self,
      'Protected process',
      Format('Refusing to terminate critical process %s (PID %d).',
        [AProcName, APid])
    );
    Exit;
  end;

  if not TProcessActionDialog.Confirm(
    Self,
    'Terminate process?',
    Format('Are you sure you want to terminate %s (PID %d)?',
      [AProcName, APid])
  ) then
    Exit;

  HProc := OpenProcess(PROCESS_TERMINATE, False, APid);
  if HProc = 0 then
  begin
    ErrCode := GetLastError;
    TProcessActionDialog.ShowWarning(
      Self,
      'Unable to open process',
      Format('Failed to open process %s (PID %d).'#13#10 +
        'Windows error code: %d', [AProcName, APid, ErrCode])
    );
    Exit;
  end;

  try
    if TerminateProcess(HProc, 1) then
    begin
      TProcessActionDialog.ShowInfo(
        Self,
        'Process terminated',
        Format('Process %s (PID %d) was terminated.',
          [AProcName, APid])
      );

      FForceGridRedrawNext := True;
      if FWorker <> nil then
        FWorker.TriggerNow;
    end
    else
    begin
      ErrCode := GetLastError;
      TProcessActionDialog.ShowWarning(
        Self,
        'Termination failed',
        Format('TerminateProcess failed for %s (PID %d).'#13#10 +
          'Windows error code: %d', [AProcName, APid, ErrCode])
      );
    end;
  finally
    CloseHandle(HProc);
  end;
end;

end.
