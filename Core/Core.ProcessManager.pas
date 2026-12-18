unit Core.ProcessManager;

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  Models.ProcessInfo;

type
  TProcessManager = class
  public
    class function GetProcesses: TArray<TProcessInfo>; static;
  end;

implementation

uses
  Winapi.Windows,
  Winapi.TlHelp32,
  Winapi.PsAPI;

class function TProcessManager.GetProcesses: TArray<TProcessInfo>;
var
  Snapshot: THandle;
  Entry: TProcessEntry32;
  Proc: THandle;
  MemInfo: PROCESS_MEMORY_COUNTERS;
  Item: TProcessInfo;
  Items: TList<TProcessInfo>;
begin
  Items := TList<TProcessInfo>.Create;
  try
    Snapshot := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if Snapshot <> INVALID_HANDLE_VALUE then
    try
      ZeroMemory(@Entry, SizeOf(Entry));
      Entry.dwSize := SizeOf(Entry);
      if Process32First(Snapshot, Entry) then
      repeat
        Item.ProcessId := Entry.th32ProcessID;
        Item.Name := string(Entry.szExeFile);
        Item.Threads := Entry.cntThreads;
        Item.MemoryBytes := 0;

        Proc := OpenProcess(PROCESS_QUERY_INFORMATION or PROCESS_VM_READ,
          False, Entry.th32ProcessID);
        if Proc <> 0 then
        try
          ZeroMemory(@MemInfo, SizeOf(MemInfo));
          MemInfo.cb := SizeOf(MemInfo);
          if GetProcessMemoryInfo(Proc, @MemInfo, SizeOf(MemInfo)) then
            Item.MemoryBytes := MemInfo.WorkingSetSize;
        finally
          CloseHandle(Proc);
        end;

        Items.Add(Item);
      until not Process32Next(Snapshot, Entry);
    finally
      CloseHandle(Snapshot);
    end;

    Result := Items.ToArray;
  finally
    Items.Free;
  end;
end;

end.
