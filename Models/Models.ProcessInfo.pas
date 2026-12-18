unit Models.ProcessInfo;

interface

type
  TProcessInfo = record
    ProcessId: Cardinal;
    Name: string;
    MemoryBytes: UInt64;
    Threads: Cardinal;
  end;

implementation

end.
