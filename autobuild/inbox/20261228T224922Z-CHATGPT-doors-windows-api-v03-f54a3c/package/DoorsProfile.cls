/* Doors v0.3: independent stateful Windows provider, without engine edits. */
::class DoorsProfile public
::method newSession class
  use strict arg scenario="default", profile="windows-10-x64", valueClass=.nil
  session=.DoorsSession~new(profile)
  if valueClass\==.nil then session~setCppValueClass(valueClass)
  if scenario=="present-file" then session~addFile("C:\notes.txt",32)
  if scenario=="denied-file" then session~denyPath("C:\secret.txt")
  return session
::method header class
  return '#ifndef DOORS_WINDOWS_H' || "0a"x ||,
    '#define DOORS_WINDOWS_H' || "0a"x ||,
    'typedef unsigned int DWORD;' || "0a"x ||,
    'typedef int BOOL;' || "0a"x ||,
    'typedef long long HANDLE;' || "0a"x ||,
    '#define WINAPI' || "0a"x || '#define TRUE 1' || "0a"x || '#define FALSE 0' || "0a"x ||,
    '#define ERROR_SUCCESS 0U' || "0a"x || '#define ERROR_FILE_NOT_FOUND 2U' || "0a"x ||,
    '#define ERROR_PATH_NOT_FOUND 3U' || "0a"x || '#define ERROR_ACCESS_DENIED 5U' || "0a"x ||,
    '#define ERROR_INVALID_PARAMETER 87U' || "0a"x ||,
    '#define ERROR_DIR_NOT_EMPTY 145U' || "0a"x || '#define ERROR_DIRECTORY 267U' || "0a"x ||,
    '#define ERROR_INVALID_HANDLE 6U' || "0a"x ||,
    '#define ERROR_SHARING_VIOLATION 32U' || "0a"x ||,
    '#define ERROR_FILE_EXISTS 80U' || "0a"x ||,
    '#define ERROR_ALREADY_EXISTS 183U' || "0a"x ||,
    '#define INVALID_FILE_ATTRIBUTES 0xFFFFFFFFU' || "0a"x ||,
    '#define FILE_ATTRIBUTE_ARCHIVE 0x20U' || "0a"x ||,
    '#define FILE_ATTRIBUTE_DIRECTORY 0x10U' || "0a"x ||,
    '#define FILE_ATTRIBUTE_NORMAL 0x80U' || "0a"x ||,
    '#define FILE_READ_DATA 1U' || "0a"x || '#define FILE_WRITE_DATA 2U' || "0a"x ||,
    '#define FILE_SHARE_READ 1U' || "0a"x || '#define FILE_SHARE_WRITE 2U' || "0a"x ||,
    '#define FILE_SHARE_DELETE 4U' || "0a"x ||,
    '#define OPEN_EXISTING 3U' || "0a"x || '#define CREATE_NEW 1U' || "0a"x ||,
    '#define CREATE_ALWAYS 2U' || "0a"x || '#define OPEN_ALWAYS 4U' || "0a"x ||,
    '#define TRUNCATE_EXISTING 5U' || "0a"x || '#define FILE_TYPE_DISK 1U' || "0a"x ||,
    '#define INVALID_HANDLE_VALUE ((HANDLE)-1)' || "0a"x ||,
    '#ifndef NULL' || "0a"x || '#define NULL 0' || "0a"x || '#endif' || "0a"x ||,
    'DWORD GetFileAttributesA(char *lpFileName);' || "0a"x ||,
    'DWORD GetLastError(void);' || "0a"x ||,
    'void SetLastError(DWORD dwErrCode);' || "0a"x ||,
    'DWORD GetCurrentProcessId(void);' || "0a"x ||,
    'DWORD GetCurrentThreadId(void);' || "0a"x ||,
    'BOOL IsDebuggerPresent(void);' || "0a"x ||,
    'HANDLE CreateFileA(char *lpFileName, DWORD desiredAccess, DWORD shareMode, void *securityAttributes, DWORD creationDisposition, DWORD flagsAndAttributes, HANDLE templateFile);' || "0a"x ||,
    'BOOL CloseHandle(HANDLE hObject);' || "0a"x ||,
    'DWORD GetFileType(HANDLE hObject);' || "0a"x ||,
    'BOOL DeleteFileA(char *lpFileName);' || "0a"x ||,
    'BOOL CreateDirectoryA(char *lpPathName, void *lpSecurityAttributes);' || "0a"x ||,
    'BOOL RemoveDirectoryA(char *lpPathName);' || "0a"x ||,
    'BOOL MoveFileA(char *lpExistingFileName, char *lpNewFileName);' || "0a"x ||,
    'BOOL SetFileAttributesA(char *lpFileName, DWORD dwFileAttributes);' || "0a"x || '#endif' || "0a"x

::class DoorsSession public
::attribute apiEvents get
::attribute lastError get
::method init
  expose profile files denied handles nextHandle lastError apiEvents callCounts cppValueClass processId threadId debugger
  use strict arg profile="windows-10-x64"
  profile=translate(profile)
  if wordpos(profile,"WINDOWS-10-X64 WINDOWS-11-X64")=0 then raise syntax 93.900 additional("DOORS: unsupported Windows profile" profile)
  files=.directory~new
  denied=.directory~new
  handles=.directory~new
  nextHandle=4096
  apiEvents=.array~new
  callCounts=.directory~new
  lastError=0
  cppValueClass=.nil
  processId=4242
  threadId=1
  debugger=0
  self~addDirectory("C:\")
  self~addDirectory("C:\WINDOWS")
::method setCppValueClass
  expose cppValueClass
  use strict arg valueClass
  cppValueClass=valueClass
::method supports
  use strict arg name,arity
  select
    when name=="GetFileAttributesA" then return arity=1
    when name=="GetLastError" then return arity=0
    when name=="SetLastError" then return arity=1
    when name=="GetCurrentProcessId" then return arity=0
    when name=="GetCurrentThreadId" then return arity=0
    when name=="IsDebuggerPresent" then return arity=0
    when name=="CreateFileA" then return arity=7
    when name=="CloseHandle" then return arity=1
    when name=="GetFileType" then return arity=1
    when name=="DeleteFileA" then return arity=1
    when name=="CreateDirectoryA" then return arity=2
    when name=="RemoveDirectoryA" then return arity=1
    when name=="MoveFileA" then return arity=2
    when name=="SetFileAttributesA" then return arity=2
    otherwise return 0
  end
::method addDirectory
  expose files denied
  use strict arg path,attributes=16
  key=self~normalizePath(path)
  if key=="" then raise syntax 93.900 additional("DOORS: empty virtual path")
  files[key]=attributes
  if denied~hasIndex(key) then denied~remove(key)
  return self
::method addFile
  expose files denied
  use strict arg path,attributes=32
  key=self~normalizePath(path)
  if key=="" then raise syntax 93.900 additional("DOORS: empty virtual path")
  parent=self~parentPath(key)
  if parent\=="" & \files~hasIndex(parent) then self~addDirectory(parent)
  files[key]=attributes
  if denied~hasIndex(key) then denied~remove(key)
  return self
::method denyPath
  expose denied
  use strict arg path
  key=self~normalizePath(path)
  if key=="" then raise syntax 93.900 additional("DOORS: empty denied path")
  denied[key]=1
  return self
::method configureProcess
  expose processId threadId debugger
  use strict arg pid,tid,debuggerPresent=0
  if \datatype(pid,"W") | pid<1 | pid>4294967295 then raise syntax 93.900 additional("DOORS: invalid process id")
  if \datatype(tid,"W") | tid<1 | tid>4294967295 then raise syntax 93.900 additional("DOORS: invalid thread id")
  if debuggerPresent\=0 & debuggerPresent\=1 then raise syntax 93.900 additional("DOORS: debugger flag must be 0 or 1")
  processId=pid; threadId=tid; debugger=debuggerPresent
  return self
::method removePath
  expose files denied
  use strict arg path
  key=self~normalizePath(path)
  if files~hasIndex(key) then files~remove(key)
  if denied~hasIndex(key) then denied~remove(key)
  return self
::method dispatchC
  expose lastError processId threadId debugger
  use strict arg name,args
  shown=.array~new
  select
    when name=="GetFileAttributesA" then do
      path=self~cString(args[1])
      shown~append(path)
      value=self~fileAttributes(path)
    end
    when name=="GetLastError" then value=lastError
    when name=="SetLastError" then do
      code=self~uint32(self~cNumber(args[1]))
      shown~append(code)
      lastError=code
      value=0
    end
    when name=="GetCurrentProcessId" then value=processId
    when name=="GetCurrentThreadId" then value=threadId
    when name=="IsDebuggerPresent" then value=debugger
    when name=="CreateFileA" then do
      path=self~cString(args[1])
      shown~append(path)
      value=self~createFile(path,self~cNumber(args[5]),self~cNumber(args[3]),self~cNumber(args[2]))
    end
    when name=="CloseHandle" then do
      shown~append(self~cNumber(args[1]))
      value=self~closeHandle(self~cNumber(args[1]))
    end
    when name=="GetFileType" then do
      shown~append(self~cNumber(args[1]))
      value=self~fileType(self~cNumber(args[1]))
    end
    when name=="DeleteFileA" then do
      path=self~cString(args[1]); shown~append(path)
      value=self~deleteFile(path)
    end
    when name=="CreateDirectoryA" then do
      path=self~cString(args[1]); shown~append(path)
      value=self~createDirectory(path)
    end
    when name=="RemoveDirectoryA" then do
      path=self~cString(args[1]); shown~append(path)
      value=self~removeDirectory(path)
    end
    when name=="MoveFileA" then do
      source=self~cString(args[1]); target=self~cString(args[2])
      shown~append(source); shown~append(target)
      value=self~moveFile(source,target)
    end
    when name=="SetFileAttributesA" then do
      path=self~cString(args[1]); attributes=self~uint32(self~cNumber(args[2]))
      shown~append(path); shown~append(attributes)
      value=self~setFileAttributes(path,attributes)
    end
    otherwise raise syntax 93.900 additional("DOORS: unsupported C API" name)
  end
  self~record(name,shown,value)
  return value
::method dispatchCpp
  expose lastError processId threadId debugger cppValueClass
  use strict arg name,args
  shown=.array~new
  select
    when name=="GetFileAttributesA" then do
      path=args[1]~toString
      shown~append(path)
      value=self~fileAttributes(path)
      type="unsigned int"
    end
    when name=="GetLastError" then do; value=lastError; type="unsigned int"; end
    when name=="SetLastError" then do
      shown~append(args[1]~toString)
      lastError=self~uint32(args[1]~value)
      value=0; type="void"
    end
    when name=="GetCurrentProcessId" then do; value=processId; type="unsigned int"; end
    when name=="GetCurrentThreadId" then do; value=threadId; type="unsigned int"; end
    when name=="IsDebuggerPresent" then do; value=debugger; type="int"; end
    when name=="CreateFileA" then do
      path=args[1]~toString
      shown~append(path)
      value=self~createFile(path,args[5]~value,args[3]~value,args[2]~value)
      type="long long"
    end
    when name=="CloseHandle" then do
      shown~append(args[1]~toString)
      value=self~closeHandle(args[1]~value)
      type="int"
    end
    when name=="GetFileType" then do
      shown~append(args[1]~toString)
      value=self~fileType(args[1]~value)
      type="unsigned int"
    end
    when name=="DeleteFileA" then do
      path=args[1]~toString; shown~append(path)
      value=self~deleteFile(path); type="int"
    end
    when name=="CreateDirectoryA" then do
      path=args[1]~toString; shown~append(path)
      value=self~createDirectory(path); type="int"
    end
    when name=="RemoveDirectoryA" then do
      path=args[1]~toString; shown~append(path)
      value=self~removeDirectory(path); type="int"
    end
    when name=="MoveFileA" then do
      source=args[1]~toString; target=args[2]~toString
      shown~append(source); shown~append(target)
      value=self~moveFile(source,target); type="int"
    end
    when name=="SetFileAttributesA" then do
      path=args[1]~toString; attributes=self~uint32(args[2]~value)
      shown~append(path); shown~append(attributes)
      value=self~setFileAttributes(path,attributes); type="int"
    end
    otherwise raise syntax 93.900 additional("DOORS: unsupported C++ API" name)
  end
  self~record(name,shown,value)
  return cppValueClass~new(type,value)
::method cNumber
  use strict arg value
  if \datatype(value,"W") then value=value~value
  return value+0
::method uint32
  use strict arg value
  numeric digits 30
  modulus=4294967296
  value=value-trunc(value/modulus)*modulus
  if value<0 then value+=modulus
  return value
::method createFile
  expose files denied handles nextHandle lastError
  use strict arg path,disposition,shareMode=0,desiredAccess=0
  key=self~normalizePath(path)
  if key=="" then do; lastError=87; return -1; end
  if denied~hasIndex(key) then do; lastError=5; return -1; end
  do openHandle over handles~allItems
    if openHandle["path"]==key then do
      if bitand(desiredAccess,openHandle["share"])\=desiredAccess | bitand(openHandle["access"],shareMode)\=openHandle["access"] then do
        lastError=32
        return -1
      end
    end
  end
  exists=files~hasIndex(key)
  parent=self~parentPath(key)
  parentExists=(parent=="" | files~hasIndex(parent))
  select
    when disposition=1 then do
      if exists then do; lastError=80; return -1; end
      if \parentExists then do; lastError=3; return -1; end
      files[key]=32; lastError=0
    end
    when disposition=2 then do
      if \parentExists & \exists then do; lastError=3; return -1; end
      if exists then lastError=183
      else do; files[key]=32; lastError=0; end
    end
    when disposition=3 then do
      if \exists then do
        if \parentExists then lastError=3
        else lastError=2
        return -1
      end
    end
    when disposition=4 then do
      if exists then lastError=183
      else if \parentExists then do; lastError=3; return -1; end
      else do; files[key]=32; lastError=0; end
    end
    when disposition=5 then do
      if \exists then do
        if \parentExists then lastError=3
        else lastError=2
        return -1
      end
    end
    otherwise do; lastError=87; return -1; end
  end
  handle=nextHandle
  nextHandle+=1
  entry=.directory~new
  entry["path"]=key; entry["share"]=shareMode; entry["access"]=desiredAccess
  handles[handle]=entry
  return handle
::method closeHandle
  expose handles lastError
  use strict arg handle
  key=handle||""
  if \handles~hasIndex(key) then do; lastError=6; return 0; end
  handles~remove(key)
  return 1
::method fileType
  expose handles lastError
  use strict arg handle
  if handles~hasIndex(handle||"") then return 1
  lastError=6
  return 0
::method deleteFile
  expose files denied handles lastError
  use strict arg path
  key=self~normalizePath(path)
  if key=="" then do; lastError=87; return 0; end
  if denied~hasIndex(key) then do; lastError=5; return 0; end
  if \files~hasIndex(key) then do; self~fileAttributes(path); return 0; end
  if bitand(files[key],16)=16 then do; lastError=5; return 0; end
  do openHandle over handles~allItems
    if openHandle["path"]==key & bitand(openHandle["share"],4)\=4 then do
      lastError=5
      return 0
    end
  end
  files~remove(key)
  return 1
::method createDirectory
  expose files denied lastError
  use strict arg path
  key=self~normalizePath(path)
  if key=="" then do; lastError=87; return 0; end
  if denied~hasIndex(key) then do; lastError=5; return 0; end
  if files~hasIndex(key) then do; lastError=183; return 0; end
  parent=self~parentPath(key)
  if parent\=="" & \files~hasIndex(parent) then do; lastError=3; return 0; end
  files[key]=16
  lastError=0
  return 1
::method removeDirectory
  expose files denied lastError
  use strict arg path
  bs="5C"x
  key=self~normalizePath(path)
  if key=="" then do; lastError=87; return 0; end
  if key==("C:"||bs) | denied~hasIndex(key) then do; lastError=5; return 0; end
  if \files~hasIndex(key) then do; self~fileAttributes(path); return 0; end
  if bitand(files[key],16)\=16 then do; lastError=267; return 0; end
  prefix=key||bs
  do child over files~allIndexes
    if left(child,length(prefix))==prefix then do; lastError=145; return 0; end
  end
  files~remove(key)
  return 1
::method moveFile
  expose files denied lastError handles
  use strict arg source,target
  src=self~normalizePath(source); dst=self~normalizePath(target)
  if src=="" | dst=="" then do; lastError=87; return 0; end
  if denied~hasIndex(src) | denied~hasIndex(dst) then do; lastError=5; return 0; end
  if \files~hasIndex(src) then do; self~fileAttributes(source); return 0; end
  if files~hasIndex(dst) then do; lastError=183; return 0; end
  parent=self~parentPath(dst)
  if parent\=="" & \files~hasIndex(parent) then do; lastError=3; return 0; end
  files[dst]=files[src]; files~remove(src)
  do h over handles~allIndexes
    if handles[h]["path"]==src then handles[h]["path"]=dst
  end
  return 1
::method setFileAttributes
  expose files denied lastError
  use strict arg path,attributes
  key=self~normalizePath(path)
  if key=="" then do; lastError=87; return 0; end
  if denied~hasIndex(key) then do; lastError=5; return 0; end
  if \files~hasIndex(key) then do; self~fileAttributes(path); return 0; end
  files[key]=attributes
  return 1
::method fileAttributes
  expose files denied lastError
  use strict arg path
  key=self~normalizePath(path)
  if key=="" then do; lastError=87; return 4294967295; end
  if denied~hasIndex(key) then do; lastError=5; return 4294967295; end
  if files~hasIndex(key) then return files[key]
  parent=self~parentPath(key)
  if parent=="" | \files~hasIndex(parent) then lastError=3
  else lastError=2
  return 4294967295
::method cString
  use strict arg pointer
  if pointer==.nil then return ""
  if \pointer~nonnull then return ""
  out=""
  do i=0 to 32767
    cell=pointer~shift(i)~deref
    byte=cell~value~value
    if byte=0 then return out
    out=out||d2c(byte//256)
  end
  return ""
::method normalizePath
  use strict arg path
  bs="5C"x
  path=strip(path)
  if path=="" | length(path)>32767 then return ""
  path=translate(path,bs,"/")
  path=translate(path)
  double=bs||bs
  do while pos(double,path)>0; path=changestr(double,path,bs); end
  do while length(path)>3 & right(path,1)==bs; path=left(path,length(path)-1); end
  return path
::method parentPath
  use strict arg path
  bs="5C"x
  p=lastpos(bs,path)
  if p=0 then return ""
  if p=3 then return left(path,3)
  if p=1 then return bs
  return left(path,p-1)
::method record
  expose apiEvents callCounts lastError
  use strict arg name,shown,value
  ordinal=1
  if callCounts~hasIndex(name) then ordinal=callCounts[name]+1
  callCounts[name]=ordinal
  event=.directory~new
  event["api"]=name; event["ordinal"]=ordinal; event["arguments"]=shown
  event["result"]=value; event["lastError"]=lastError
  apiEvents~append(event)
