unit Core.SystemMonitor;

interface

uses
  Winapi.Windows;

type
  TSystemSnapshot = record
    CpuPercent: Single;
    MemoryPercent: Single;
    MemoryUsed: UInt64;
    MemoryTotal: UInt64;
  end;

  TSystemMonitor = class
  private
    FPreviousIdle: UInt64;
    FPreviousKernel: UInt64;
    FPreviousUser: UInt64;
    FHasPrevious: Boolean;
    class function FileTimeToUInt64(const Value: TFileTime): UInt64; static;
  public
    function Sample: TSystemSnapshot;
  end;

implementation

uses
  System.SysUtils, System.Math;

class function TSystemMonitor.FileTimeToUInt64(const Value: TFileTime): UInt64;
begin
  Result := (UInt64(Value.dwHighDateTime) shl 32) or Value.dwLowDateTime;
end;

function TSystemMonitor.Sample: TSystemSnapshot;
var
  IdleTime, KernelTime, UserTime: TFileTime;
  IdleNow, KernelNow, UserNow: UInt64;
  TotalDelta, IdleDelta: UInt64;
  Mem: TMemoryStatusEx;
begin
  Result.CpuPercent := 0;
  Result.MemoryPercent := 0;
  Result.MemoryUsed := 0;
  Result.MemoryTotal := 0;

  if GetSystemTimes(IdleTime, KernelTime, UserTime) then
  begin
    IdleNow := FileTimeToUInt64(IdleTime);
    KernelNow := FileTimeToUInt64(KernelTime);
    UserNow := FileTimeToUInt64(UserTime);

    if FHasPrevious then
    begin
      TotalDelta := (KernelNow - FPreviousKernel) + (UserNow - FPreviousUser);
      IdleDelta := IdleNow - FPreviousIdle;
      if TotalDelta > 0 then
        Result.CpuPercent := EnsureRange(
          100.0 * (TotalDelta - IdleDelta) / TotalDelta, 0.0, 100.0);
    end;

    FPreviousIdle := IdleNow;
    FPreviousKernel := KernelNow;
    FPreviousUser := UserNow;
    FHasPrevious := True;
  end;

  ZeroMemory(@Mem, SizeOf(Mem));
  Mem.dwLength := SizeOf(Mem);
  if GlobalMemoryStatusEx(Mem) then
  begin
    Result.MemoryTotal := Mem.ullTotalPhys;
    Result.MemoryUsed := Mem.ullTotalPhys - Mem.ullAvailPhys;
    if Mem.ullTotalPhys > 0 then
      Result.MemoryPercent := 100.0 * Result.MemoryUsed / Mem.ullTotalPhys;
  end;
end;

end.
