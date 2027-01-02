/* OcClib.cls -- the C library beside Foundation: the calendar of time.h, errno and its words, files by
 *  number and by name, threads, locks and conditions of pthread.h, os_unfair_lock, signals the program
 *  raises itself, and what string.h and math.h have beyond the usual.
 *  Files, environment and other threads exist only inside the run, as everywhere here.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-28.
 *  Judges: clang with glibc; where Apple's C library says something else (numbers and words of errno), its documentation. */
::requires "OcCore.cls"
::options digits 60

::class OcClib public subclass OcCore
::constant module_version "0.39"
::constant module_lastChanged "2026-12-31"
/* name=arguments, and + where more may follow */
::constant clibNames "localtime=1 gmtime=1 localtime_r=2 gmtime_r=2 mktime=1 timegm=1 strftime=4 asctime=1 ctime=1 gettimeofday=2 clock_gettime=2 nanosleep=2 mach_absolute_time=0 mach_continuous_time=0 mach_timebase_info=1 clock_gettime_nsec_np=1 __error=0 strerror=1 strerror_r=3 perror=1 strtof=2 strcasestr=2 strnstr=3 memmem=4 bcopy=3 bcmp=3 index=2 rindex=2 stpcpy=2 isgraph=1 isblank=1 isascii=1 arc4random_buf=2 rand_r=1 posix_memalign=3 malloc_size=1 logb=1 ilogb=1 erf=1 erfc=1 tgamma=1 lgamma=1 nextafter=2 fpclassify=1 getpid=0 getppid=0 getuid=0 geteuid=0 getenv=1 setenv=3 unsetenv=1 signal=2 raise=1 access=2 unlink=1 mkdir=2 rmdir=1 stat=2 lstat=2 fstat=2 getcwd=2 basename=1 dirname=1 fileno=1 isatty=1 setvbuf=4 setbuf=2 getline=3 open=2+ read=3 write=3 close=1 lseek=3 pthread_create=4 pthread_join=2 pthread_exit=1 pthread_detach=1 pthread_self=0 pthread_equal=2 pthread_main_np=0 pthread_setname_np=1 pthread_mutex_init=2 pthread_mutex_destroy=1 pthread_mutex_lock=1 pthread_mutex_trylock=1 pthread_mutex_unlock=1 pthread_mutexattr_init=1 pthread_mutexattr_settype=2 pthread_mutexattr_destroy=1 pthread_cond_init=2 pthread_cond_destroy=1 pthread_cond_wait=2 pthread_cond_timedwait=3 pthread_cond_signal=1 pthread_cond_broadcast=1 pthread_once=2 pthread_rwlock_init=2 pthread_rwlock_destroy=1 pthread_rwlock_rdlock=1 pthread_rwlock_tryrdlock=1 pthread_rwlock_wrlock=1 pthread_rwlock_trywrlock=1 pthread_rwlock_unlock=1 pthread_key_create=2 pthread_key_delete=1 pthread_setspecific=2 pthread_getspecific=1 pthread_attr_init=1 pthread_attr_destroy=1 pthread_attr_setdetachstate=2 pthread_attr_setstacksize=2 pthread_attr_set_qos_class_np=3 pthread_set_qos_class_self_np=2 sched_yield=0 os_unfair_lock_lock=1 os_unfair_lock_unlock=1 os_unfair_lock_trylock=1 os_unfair_lock_assert_owner=1 os_unfair_lock_assert_not_owner=1 OSSpinLockLock=1 OSSpinLockUnlock=1 OSSpinLockTry=1 property_copyAttributeValue=2 property_copyAttributeList=2 method_copyReturnType=1 method_copyArgumentType=2 method_getReturnType=3 method_getArgumentType=4 class_addProtocol=2 class_getVersion=1 class_setVersion=2 object_isClass=1 objc_getRequiredClass=1 imp_getBlock=1 NSPageSize=0 NSUnionRect=2 NSIntersectionRect=2 NSIntegralRect=1 NSContainsRect=2 NSIsEmptyRect=1 NSRectFromString=1 CGRectUnion=2 CGRectIntersection=2 CGRectIntegral=1 CGRectStandardize=1 CGRectContainsRect=2 CGRectIsEmpty=1 CGRectIsNull=1 CGRectIsInfinite=1 NSPointFromString=1 NSSizeFromString=1 CGPointFromString=1 CGSizeFromString=1 CGRectFromString=1 getopt=3 getopt_long=5 getopt_long_only=5 __optarg=0 __optind=0 __opterr=0 __optopt=0 NSZoneMalloc=2 NSZoneCalloc=3 NSZoneRealloc=3 NSZoneFree=2 NSDefaultMallocZone=0 NSCreateZone=3 NSRecycleZone=1 NSZoneFromPointer=1 NSSetZoneName=2 NSZoneName=1 NSAllocateObject=3 NSDeallocateObject=1 NSCopyObject=3 NSShouldRetainWithZone=2 Block_copy=1 _Block_copy=1 Block_release=1 _Block_release=1"
::constant clibNumbers "EPERM=1 ENOENT=2 ESRCH=3 EINTR=4 EIO=5 ENXIO=6 E2BIG=7 ENOEXEC=8 EBADF=9 ECHILD=10 EDEADLK=11 ENOMEM=12 EACCES=13 EFAULT=14 ENOTBLK=15 EBUSY=16 EEXIST=17 EXDEV=18 ENODEV=19 ENOTDIR=20 EISDIR=21 EINVAL=22 ENFILE=23 EMFILE=24 ENOTTY=25 ETXTBSY=26 EFBIG=27 ENOSPC=28 ESPIPE=29 EROFS=30 EMLINK=31 EPIPE=32 EDOM=33 ERANGE=34 EAGAIN=35 EWOULDBLOCK=35 EINPROGRESS=36 EALREADY=37 ENOTSOCK=38 ENOTSUP=45 EADDRINUSE=48 EADDRNOTAVAIL=49 ENETDOWN=50 ENETUNREACH=51 ECONNABORTED=53 ECONNRESET=54 ENOBUFS=55 EISCONN=56 ENOTCONN=57 ETIMEDOUT=60 ECONNREFUSED=61 ELOOP=62 ENAMETOOLONG=63 EHOSTDOWN=64 EHOSTUNREACH=65 ENOTEMPTY=66 ENOLCK=77 ENOSYS=78 EOVERFLOW=84 ECANCELED=89 EILSEQ=92 EOPNOTSUPP=102 SEEK_SET=0 SEEK_CUR=1 SEEK_END=2 BUFSIZ=1024 _IOFBF=0 _IOLBF=1 _IONBF=2 FILENAME_MAX=1024 PATH_MAX=1024 NAME_MAX=255 O_RDONLY=0 O_WRONLY=1 O_RDWR=2 O_NONBLOCK=4 O_APPEND=8 O_CREAT=512 O_TRUNC=1024 O_EXCL=2048 O_CLOEXEC=16777216 S_IFMT=61440 S_IFDIR=16384 S_IFREG=32768 S_IFLNK=40960 S_IRWXU=448 S_IRUSR=256 S_IWUSR=128 S_IXUSR=64 S_IRWXG=56 S_IRGRP=32 S_IWGRP=16 S_IXGRP=8 S_IRWXO=7 S_IROTH=4 S_IWOTH=2 S_IXOTH=1 F_OK=0 X_OK=1 W_OK=2 R_OK=4 STDIN_FILENO=0 STDOUT_FILENO=1 STDERR_FILENO=2 CLOCK_REALTIME=0 CLOCK_MONOTONIC=6 CLOCK_MONOTONIC_RAW=4 CLOCK_UPTIME_RAW=8 CLOCK_PROCESS_CPUTIME_ID=12 CLOCK_THREAD_CPUTIME_ID=16 SIGHUP=1 SIGINT=2 SIGQUIT=3 SIGILL=4 SIGTRAP=5 SIGABRT=6 SIGFPE=8 SIGKILL=9 SIGBUS=10 SIGSEGV=11 SIGPIPE=13 SIGALRM=14 SIGTERM=15 SIGCHLD=20 SIGUSR1=30 SIGUSR2=31 PTHREAD_CREATE_JOINABLE=1 PTHREAD_CREATE_DETACHED=2 PTHREAD_MUTEX_NORMAL=0 PTHREAD_MUTEX_ERRORCHECK=1 PTHREAD_MUTEX_RECURSIVE=2 PTHREAD_MUTEX_DEFAULT=0 FP_NAN=1 FP_INFINITE=2 FP_ZERO=3 FP_NORMAL=4 FP_SUBNORMAL=5 noErr=0 paramErr=-50 memFullErr=-108 fnfErr=-43 kNilOptions=0 no_argument=0 required_argument=1 optional_argument=2"
::constant errWords "0=Undefined error: 0;1=Operation not permitted;2=No such file or directory;3=No such process;4=Interrupted system call;5=Input/output error;6=Device not configured;7=Argument list too long;8=Exec format error;9=Bad file descriptor;10=No child processes;11=Resource deadlock avoided;12=Cannot allocate memory;13=Permission denied;14=Bad address;15=Block device required;16=Resource busy;17=File exists;18=Cross-device link;19=Operation not supported by device;20=Not a directory;21=Is a directory;22=Invalid argument;23=Too many open files in system;24=Too many open files;25=Inappropriate ioctl for device;26=Text file busy;27=File too large;28=No space left on device;29=Illegal seek;30=Read-only file system;31=Too many links;32=Broken pipe;33=Numerical argument out of domain;34=Result too large;35=Resource temporarily unavailable;36=Operation now in progress;37=Operation already in progress;38=Socket operation on non-socket;45=Operation not supported;48=Address already in use;49=Can't assign requested address;50=Network is down;51=Network is unreachable;53=Software caused connection abort;54=Connection reset by peer;55=No buffer space available;56=Socket is already connected;57=Socket is not connected;60=Operation timed out;61=Connection refused;62=Too many levels of symbolic links;63=File name too long;64=Host is down;65=No route to host;66=Directory not empty;77=No locks available;78=Function not implemented;84=Value too large to be stored in data type;89=Operation canceled;92=Illegal byte sequence;102=Operation not supported on socket;"
::method clibCount unguarded
  expose counts
  use strict arg w
  if \var("counts") then do; counts = .stringTable~new; do x over self~clibNames~makeArray(" "); parse var x n "=" k; counts[n] = k; end; end
  return counts[w]
::method cFunction unguarded
  use strict arg w
  if self~clibCount(w) \== .nil then return .true; return self~cFunction:super(w)
::method moreConstant unguarded
  use strict arg w
  p = (" "self~clibNumbers" ")~pos(" "w"="); if p > 0 then return .OcV~new("int", self~clibNumbers~substr(p + w~length + 1)~word(1))
  select case w
    when "CGFLOAT_EPSILON" then return self~moreConstant:super("DBL_EPSILON")
    when "CGRectNull" then return self~rectOfSides(.array~of("INF", "INF", 0, 0))
    when "CGRectInfinite" then return self~rectOfSides(.array~of(-8.98846567431158E307, -8.98846567431158E307, 1.7976931348623157E308, 1.7976931348623157E308))
    when "MAXFLOAT" then return self~moreConstant:super("FLT_MAX")
    when "NSTimeIntervalSince1970" then return .OcV~new("double", 978307200)
    when "USEC_PER_SEC" then return .OcV~new("ulong", 1000000)
    when "NSFoundationVersionNumber" then do; self~note("SYSTEM_VERSION", "the version of Foundation is made up here"); return .OcV~new("double", 2503); end
    otherwise return self~moreConstant:super(w)
  end
::method callC unguarded
  use strict arg w, nodes
  k = self~clibCount(w); if k == .nil then return self~callC:super(w, nodes)
  if self~callsWatched then do; x = self~watched(w, "", .array~new, ""); if x \== .nil then do; do y over nodes; self~eval(y); end; return x; end; end
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  if k~right(1) == "+" then do; k = k~left(k~length - 1); if a~items < k then self~refuse("ARGUMENTS", w "takes at least" k "arguments and is given" a~items); end
  else if a~items \= k then self~refuse("ARGUMENTS", w "takes" k "argument(s) and is given" a~items)
  if self~keepJournal then do x over a; self~markTouched(x~v); end
  v = self~sendWith("u_" || w, .array~of(a))
  if self~keepJournal then do x over a; self~markTouched(x~v); end; return v
::method intOf private unguarded
  use strict arg n = 0
  return .OcV~new("int", n)

/* ---- errno: one for every thread; Apple's header makes (*__error()) of the word ---- */
::method errCell private unguarded
  expose errs
  if \var("errs") then errs = .directory~new
  i = self~taskNow~id; if \errs~hasIndex(i) then do; c = .OcCell~new("int", "errno"); self~zero(c); errs[i] = .array~of(c); end; return errs[i]
::method u___error private unguarded
  use strict arg a
  return .OcV~new("^int", .OcPtr~new(self~errCell, 1))
::method wrong private unguarded                           /* errno is set, and the answer is -1 */
  use strict arg n, back = (.OcV~new("int", -1))
  c = self~errCell[1]; c~v = n; c~set = .true; self~markTouched(c); return back
::method errSaid private unguarded
  use strict arg n
  w = self~errWords; p = (";" || w)~pos(";" || n || "="); if p = 0 then return "Unknown error:" n; return w~substr(p + n~length + 1)~makeArray(";")[1]
::method u_strerror private unguarded
  use strict arg a
  return .OcV~new("cstr", self~errSaid(self~convert(a[1], "int")))
::method u_strerror_r private unguarded
  use strict arg a
  s = self~errSaid(self~convert(a[1], "int")); n = self~convert(a[3], "ulong"); self~putText(a[2], s, n); return self~intOf(34 * (s~length >= n))
::method u_perror private unguarded
  use strict arg a
  s = self~errSaid(self~load(self~errCell[1])~v); if \self~isNull(a[1]) then if self~txt(a[1]) \== "" then s = self~txt(a[1]) || ":" s; self~errorText(s || "0a"x); return self~void
::method e_fopen unguarded
  use strict arg a
  r = self~e_fopen:super(a); if r~v \== .nil then return r
  p = self~txt(a[1]); n = 2; if self~isFolder(p) then n = 21; else if self~files~hasIndex(self~folderOf(p)) then if self~files[self~folderOf(p)]~isA(.string) then n = 20; return self~wrong(n, r)
::method toNumber unguarded                                /* strtol and its family: too large is ERANGE */
  use strict arg a, t, base
  r = self~numberAt(self~txt(a[1]), base); l = .OcInt~range(t); if r[1] \== "" then if r[1] > l[2] | (r[1] < l[1] & \(t~left(1) == "u" & -r[1] <= l[2])) then self~wrong(34); return self~toNumber:super(a, t, base)

/* ---- the calendar ---- */
::method homeZone private unguarded
  return self~specOf(self~send(.OcV~new("#", self~classNamed("NSTimeZone")), "localTimeZone", .array~new)~v)
::method tmFill private unguarded                          /* seconds since 1970 become a struct tm */
  use strict arg c, secs, z
  if z == "UTC" then do; off = 0; summer = 0; zone = "UTC"; end
  else do; off = self~offAt(z, secs); summer = self~inSummer(z, secs) + 0; zone = self~zoneWords(z, secs, .false); end
  a = self~clockOf(secs, off); s = c~v~cells; self~setField(s, "tm_year", a[1] - 1900); self~setField(s, "tm_mon", a[2] - 1); self~setField(s, "tm_mday", a[3]); self~setField(s, "tm_hour", a[4]); self~setField(s, "tm_min", a[5]); self~setField(s, "tm_sec", a[6]); self~setField(s, "tm_wday", a[7] - 1)
  self~setField(s, "tm_yday", self~dayNo(a[1], a[2], a[3]) - self~dayNo(a[1], 1, 1)); self~setField(s, "tm_isdst", summer); self~setField(s, "tm_gmtoff", off, "long"); self~setField(s, "tm_zone", zone, "cstr"); c~set = .true
::method setField private unguarded
  use strict arg s, f, v, t = "int"
  self~store(s[f], .OcV~new(t, v))
::method dayNo private unguarded                           /* the day since 1970 */
  use strict arg y, m, d
  if m <= 2 then y = y - 1; era = (y / 400)~floor; yoe = y - era * 400; mp = (m + 9) // 12; return era * 146097 + yoe * 365 + yoe % 4 - yoe % 100 + (153 * mp + 2) % 5 + d - 1 - 719468
::method tmOwn private unguarded                           /* the one struct that localtime and gmtime share */
  expose tm
  if \var("tm") then do; c = .OcCell~new("{tm}", "the struct tm of localtime and gmtime"); self~zero(c); tm = .array~of(c); end; return tm
::method secsAt private unguarded
  use strict arg x, who
  if self~isNull(x) then self~refuse("NULL_POINTER", who "is given NULL"); return self~load(self~pointed(x))~v
::method u_localtime private unguarded
  use strict arg a
  l = self~tmOwn; self~tmFill(l[1], self~secsAt(a[1], "localtime"), self~homeZone); return .OcV~new("^{tm}", .OcPtr~new(l, 1))
::method u_gmtime private unguarded
  use strict arg a
  l = self~tmOwn; self~tmFill(l[1], self~secsAt(a[1], "gmtime"), "UTC"); return .OcV~new("^{tm}", .OcPtr~new(l, 1))
::method u_localtime_r private unguarded
  use strict arg a
  self~tmFill(self~pointed(a[2]), self~secsAt(a[1], "localtime_r"), self~homeZone); return a[2]
::method u_gmtime_r private unguarded
  use strict arg a
  self~tmFill(self~pointed(a[2]), self~secsAt(a[1], "gmtime_r"), "UTC"); return a[2]
::method tmField private unguarded
  use strict arg s, f
  return self~load(s~cells[f])~v
::method tmWall private unguarded                          /* the seconds a clock on the wall would count */
  use strict arg s
  m = self~tmField(s, "tm_mon"); y = self~tmField(s, "tm_year") + 1900 + (m / 12)~floor; m = m - 12 * (m / 12)~floor
  return (self~dayNo(y, m + 1, 1) + self~tmField(s, "tm_mday") - 1) * 86400 + self~tmField(s, "tm_hour") * 3600 + self~tmField(s, "tm_min") * 60 + self~tmField(s, "tm_sec")
::method u_mktime private unguarded
  use strict arg a
  c = self~pointed(a[1]); w = self~tmWall(c~v); z = self~homeZone; k = c~v~cells["tm_isdst"]; dst = -1; if k~set then dst = k~v; else self~load(k)
  secs = w - self~offAt(z, w - self~offAt(z, w))
  if dst >= 0 then do; is = self~inSummer(z, secs); if is \= (dst > 0) then do; o = secs + 3600 * (1 - 2 * (dst > 0)); if self~inSummer(z, o) = (dst > 0) then secs = o; else secs = secs + 3600 * (1 - 2 * (dst > 0)); end; end
  self~tmFill(c, secs, z); return .OcV~new("long", secs)
::method u_timegm private unguarded
  use strict arg a
  c = self~pointed(a[1]); w = self~tmWall(c~v); self~tmFill(c, w, "UTC"); return .OcV~new("long", w)
::constant dayWords "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
::constant monthWords "January February March April May June July August September October November December"
::method tmNamed private unguarded
  use strict arg l, n, short
  if n < 0 | n >= l~words then return "?"; x = l~word(n + 1); if short then x = x~left(3); return x
::method tmSaid private unguarded
  use strict arg s, f
  r = .mutableBuffer~new; i = 1
  do while i <= f~length
    c = f~subchar(i); i = i + 1; if c \== "%" then do; r~append(c); iterate; end
    k = f~substr(i, 1); i = i + 1; pad = "0"; do while "-_^#"~pos(k) > 0 & i <= f~length; if k == "-" then pad = ""; if k == "_" then pad = " "; k = f~substr(i, 1); i = i + 1; end; if "EO"~pos(k) > 0 then do; k = f~substr(i, 1); i = i + 1; end
    select case k
      when "a", "A" then x = self~tmNamed(self~dayWords, self~tmField(s, "tm_wday"), k == "a")
      when "b", "h", "B" then x = self~tmNamed(self~monthWords, self~tmField(s, "tm_mon"), k \== "B")
      when "d" then x = self~tmPad(self~tmField(s, "tm_mday"), 2, pad)
      when "e" then x = self~tmPad(self~tmField(s, "tm_mday"), 2, pad~translate(" ", "0"))
      when "H" then x = self~tmPad(self~tmField(s, "tm_hour"), 2, pad)
      when "k" then x = self~tmPad(self~tmField(s, "tm_hour"), 2, pad~translate(" ", "0"))
      when "I" then x = self~tmPad((self~tmField(s, "tm_hour") + 11) // 12 + 1, 2, pad)
      when "l" then x = self~tmPad((self~tmField(s, "tm_hour") + 11) // 12 + 1, 2, pad~translate(" ", "0"))
      when "j" then x = self~tmPad(self~tmField(s, "tm_yday") + 1, 3, pad)
      when "m" then x = self~tmPad(self~tmField(s, "tm_mon") + 1, 2, pad)
      when "M" then x = self~tmPad(self~tmField(s, "tm_min"), 2, pad)
      when "S" then x = self~tmPad(self~tmField(s, "tm_sec"), 2, pad)
      when "p" then x = word("AM PM", 1 + (self~tmField(s, "tm_hour") >= 12))
      when "y" then x = self~tmPad((self~tmField(s, "tm_year") // 100 + 100) // 100, 2, pad)
      when "Y" then x = self~tmField(s, "tm_year") + 1900
      when "C" then x = self~tmPad((self~tmField(s, "tm_year") + 1900) % 100, 2, pad)
      when "u" then x = (self~tmField(s, "tm_wday") + 6) // 7 + 1
      when "w" then x = self~tmField(s, "tm_wday")
      when "U" then x = self~tmPad((self~tmField(s, "tm_yday") + 7 - self~tmField(s, "tm_wday")) % 7, 2, pad)
      when "W" then x = self~tmPad((self~tmField(s, "tm_yday") + 7 - (self~tmField(s, "tm_wday") + 6) // 7) % 7, 2, pad)
      when "V", "G", "g" then do; l = self~tmWeek(s); if k == "V" then x = self~tmPad(l[2], 2, pad); else if k == "G" then x = l[1]; else x = self~tmPad(l[1] // 100, 2, pad); end
      when "n" then x = "0a"x
      when "t" then x = "09"x
      when "%" then x = "%"
      when "D", "x" then x = self~tmSaid(s, "%m/%d/%y")
      when "F" then x = self~tmSaid(s, "%Y-%m-%d")
      when "T", "X" then x = self~tmSaid(s, "%H:%M:%S")
      when "R" then x = self~tmSaid(s, "%H:%M")
      when "r" then x = self~tmSaid(s, "%I:%M:%S %p")
      when "c" then x = self~tmSaid(s, "%a %b %e %H:%M:%S %Y")
      when "v" then x = self~tmSaid(s, "%e-%b-%Y")
      when "+" then x = self~tmSaid(s, "%a %b %e %H:%M:%S %Z %Y")
      when "s" then do; x = self~tmWall(s); z = self~homeZone; x = x - self~offAt(z, x - self~offAt(z, x)); end
      when "z" then do; o = 0; if s~cells["tm_gmtoff"]~set then o = s~cells["tm_gmtoff"]~v; x = word("+ -", 1 + (o < 0)) || (abs(o) % 3600)~right(2, 0) || (abs(o) // 3600 % 60)~right(2, 0); end
      when "Z" then do; x = ""; if s~cells["tm_zone"]~set then if s~cells["tm_zone"]~v \== .nil then x = self~cText(s~cells["tm_zone"]~v); end
      otherwise do; self~note("STRFTIME", "%" || k "means nothing to strftime"); x = k; end
    end
    r~append(x)
  end
  return r~string
::method tmPad private unguarded
  use strict arg n, w, pad
  if pad == "" | n~length >= w then return n; if n < 0 then return "-" || (-n)~right(w - 1, pad); return n~right(w, pad)
::method tmWeek private unguarded                          /* the year and the week of ISO 8601 */
  use strict arg s
  y = self~tmField(s, "tm_year") + 1900; d = self~tmField(s, "tm_yday"); wd = (self~tmField(s, "tm_wday") + 6) // 7; n = (d - wd + 10) % 7
  if n < 1 then do; y = y - 1; d = d + self~dayNo(y + 1, 1, 1) - self~dayNo(y, 1, 1); n = (d - wd + 10) % 7; end
  else if n = 53 then if (self~dayNo(y + 1, 1, 1) + 3) // 7 <= 3 then do; n = 1; y = y + 1; end
  return .array~of(y, n)
::method u_strftime private unguarded
  use strict arg a
  s = self~tmSaid(self~pointed(a[4])~v, self~txt(a[3])); n = self~convert(a[2], "ulong")
  if s~length >= n then do; self~note("STRFTIME", "strftime needs" s~length + 1 "characters and is given" n || ": the answer is 0, and what is in the buffer nobody says"); return .OcV~new("ulong", 0); end
  self~putText(a[1], s, n); return .OcV~new("ulong", s~length)
::method ascTime private unguarded
  use strict arg s
  return self~tmSaid(s, "%a %b") self~tmField(s, "tm_mday")~right(2) self~tmSaid(s, "%H:%M:%S %Y") || "0a"x
::method u_asctime private unguarded
  use strict arg a
  return .OcV~new("cstr", self~ascTime(self~pointed(a[1])~v))
::method u_ctime private unguarded
  use strict arg a
  l = self~tmOwn; self~tmFill(l[1], self~secsAt(a[1], "ctime"), self~homeZone); return .OcV~new("cstr", self~ascTime(l[1]~v))
::method u_gettimeofday private unguarded
  use strict arg a
  if self~isNull(a[1]) then return self~intOf; s = self~pointed(a[1]); n = self~dateNow; self~setField(s~v~cells, "tv_sec", n~floor, "long"); self~setField(s~v~cells, "tv_usec", (n - n~floor) * 1000000 % 1, "int"); s~set = .true; return self~intOf
::method u_clock_gettime private unguarded
  use strict arg a
  s = self~pointed(a[2]); if self~convert(a[1], "int") = 0 then n = self~dateNow; else if self~clockIsReal & wordpos(self~convert(a[1], "int"), "12 16") > 0 then n = self~clockWorked / 1000000; else n = self~clockRead / 1000000000; self~setField(s~v~cells, "tv_sec", n~floor, "long"); self~setField(s~v~cells, "tv_nsec", (n - n~floor) * 1000000000 % 1, "long"); s~set = .true; self~timeMade; return self~intOf
::method timeMade private unguarded
  self~clockNote
::method u_nanosleep private unguarded
  use strict arg a
  s = self~pointed(a[1])~v; n = self~tmField(s, "tv_nsec"); if n < 0 | n > 999999999 | self~tmField(s, "tv_sec") < 0 then return self~wrong(22); self~slept(self~clockRead + self~tmField(s, "tv_sec") * 1000000000 + n)
  if \self~isNull(a[2]) then do; r = self~pointed(a[2]); self~setField(r~v~cells, "tv_sec", 0, "long"); self~setField(r~v~cells, "tv_nsec", 0, "long"); end; return self~intOf
::method u_mach_absolute_time private unguarded
  use strict arg a
  self~timeMade; return .OcV~new("ulong", self~clockRead % 1)
::method u_mach_continuous_time private unguarded
  use strict arg a
  return self~u_mach_absolute_time(a)
::method u_clock_gettime_nsec_np private unguarded
  use strict arg a
  return self~u_mach_absolute_time(a)
::method u_mach_timebase_info private unguarded
  use strict arg a
  s = self~pointed(a[1]); self~setField(s~v~cells, "numer", 1); self~setField(s~v~cells, "denom", 1); s~set = .true; self~note("TIMEBASE", "one tick of mach_absolute_time is a nanosecond here, as on an Intel Mac; on Apple silicon it is 125/3"); return self~intOf

/* ---- string.h, ctype.h, stdlib.h ---- */
::method u_strtof private unguarded
  use strict arg a
  return .OcV~new("float", self~convert(self~e_strtod(a), "float"))
::method u_strcasestr private unguarded
  use strict arg a
  p = self~txt(a[1])~lower~pos(self~txt(a[2])~lower); if self~txt(a[2]) == "" then p = 1; if p = 0 then return .OcV~new("cstr", .nil); return self~onward(a[1], p)
::method u_strnstr private unguarded
  use strict arg a
  n = self~convert(a[3], "ulong"); s = self~txt(a[1]); s = s~left(min(n, s~length)); p = s~pos(self~txt(a[2])); if self~txt(a[2]) == "" then p = 1; if p = 0 then return .OcV~new("cstr", .nil); return self~onward(a[1], p)
::method u_index private unguarded
  use strict arg a
  return self~callFn(.OcFn~new("LIBRARY", "strchr"), a)
::method u_rindex private unguarded
  use strict arg a
  return self~callFn(.OcFn~new("LIBRARY", "strrchr"), a)
::method u_stpcpy private unguarded
  use strict arg a
  s = self~txt(a[2]); self~putText(a[1], s); return self~onward(.OcV~new("^char", self~convert(a[1], "^char")), s~length + 1)
::method someBytes private unguarded
  use strict arg x, n, who
  if n = 0 then return ""; if self~isNull(x) then self~refuse("NULL_POINTER", who "is given NULL"); if x~t == "cstr" then return (self~txt(x) || "00"x)~left(n); return self~takeBytes(self~byteSpot(x, who), n)
::method byteSpot private unguarded                            /* a pointer to bytes that may be written or read */
  use strict arg x, who
  if self~isNull(x) then self~refuse("NULL_POINTER", who "is given NULL"); q = x~v; if q~isA(.OcRaw) then q = self~shaped(q, "^char"); if \q~isA(.OcPtr) then self~refuse("TYPE", who "is given" self~words(x~t)); return q
::method u_memmem private unguarded
  use strict arg a
  s = self~someBytes(a[1], self~convert(a[2], "ulong"), "memmem"); t = self~someBytes(a[3], self~convert(a[4], "ulong"), "memmem"); if t == "" then return .OcV~new("^void", a[1]~v)
  p = s~pos(t); if p = 0 then return .OcV~new("^void", .nil); q = self~convert(a[1], "^char"); return .OcV~new("^void", .OcPtr~new(q~cells, q~at + p - 1))
::method u_bcopy private unguarded
  use strict arg a
  self~callFn(.OcFn~new("LIBRARY", "memmove"), .array~of(a[2], a[1], a[3])); return self~void
::method u_bcmp private unguarded
  use strict arg a
  return self~callFn(.OcFn~new("LIBRARY", "memcmp"), a)
::method u_isgraph private unguarded
  use strict arg a
  n = self~convert(a[1], "int"); return self~intOf((n > 32 & n < 127) + 0)
::method u_isblank private unguarded
  use strict arg a
  n = self~convert(a[1], "int"); return self~intOf((n = 32 | n = 9) + 0)
::method u_isascii private unguarded
  use strict arg a
  n = self~convert(a[1], "int"); return self~intOf((n >= 0 & n < 128) + 0)
::method u_arc4random_buf private unguarded
  use strict arg a
  n = self~convert(a[2], "ulong"); s = .mutableBuffer~new; do i = 1 to n; s~append(self~chance(256)~d2c); end; if n > 0 then self~putBytes(self~byteSpot(a[1], "arc4random_buf"), s~string); return self~void
::method u_rand_r private unguarded
  use strict arg a
  return .OcV~new("int", self~chance(2147483647))
::method u_posix_memalign private unguarded
  use strict arg a
  k = self~convert(a[2], "ulong"); if k < 8 | k~d2x~x2b~changeStr("0", "") \== "1" then return self~intOf(22); self~store(self~pointed(a[1]), self~grant(self~convert(a[3], "ulong"), .false, "posix_memalign")); return self~intOf
::method u_malloc_size private unguarded
  use strict arg a
  r = .nil; if \self~isNull(a[1]) then r = a[1]~v; if r == .nil then return .OcV~new("ulong", 0); if r~isA(.OcPtr) & \r~isA(.OcRaw) then r = r~cells~owner; if \r~isA(.OcRaw) then return .OcV~new("ulong", 0)
  self~note("MALLOC_ROOM", "malloc_size answers what was asked for, rounded up to 16; a Mac may give more"); return .OcV~new("ulong", (r~bytes + 15) % 16 * 16)

/* ---- math.h: worked out to 50 digits, rounded once ---- */
::method reals private unguarded
  use strict arg x
  return self~convert(x, "double")
::method u_logb private unguarded
  use strict arg a
  v = self~reals(a[1]); if v == "NAN" then return .OcV~new("double", v); if v == "INF" | v == "-INF" then return .OcV~new("double", "INF"); if v = 0 | v == "-0" then return .OcV~new("double", "-INF"); return .OcV~new("double", self~powerIn(v))
::method powerIn private unguarded                         /* the power of two in v */
  use strict arg v
  v = abs(v); n = 0; do k over .array~of(512, 256, 128, 64, 32, 16, 8, 4, 2, 1); p = 2 ** k; do while v >= p; v = v / p; n = n + k; end; end; do k over .array~of(512, 256, 128, 64, 32, 16, 8, 4, 2, 1); p = 2 ** k; do while v * p < 2; v = v * p; n = n - k; end; end; return n
::method u_ilogb private unguarded
  use strict arg a
  v = self~reals(a[1]); if v == "INF" | v == "-INF" then return self~intOf(2147483647); if v == "NAN" | v == "-0" then return self~intOf(-2147483648); if v = 0 then return self~intOf(-2147483648); return self~intOf(self~powerIn(v))
::method u_fpclassify private unguarded
  use strict arg a
  v = self~reals(a[1]); if v == "NAN" then return self~intOf(1); if v == "INF" | v == "-INF" then return self~intOf(2); if v == "-0" then return self~intOf(3); if v = 0 then return self~intOf(3)
  l = 2.2250738585072014E-308; if a[1]~t == "float" then l = 1.17549435E-38; return self~intOf(4 + (abs(v) < l * (1 - 1E-9)))
::method u_nextafter private unguarded
  use strict arg a
  x = self~reals(a[1]); y = self~reals(a[2]); if x == "NAN" | y == "NAN" then return .OcV~new("double", "NAN"); if x == y then return .OcV~new("double", y)
  b = self~bytesOf(.OcV~new("double", x))~reverse; n = b~c2d; neg = b~c2x~x2b~left(1); if x == "-0" then x = 0; if neg then n = n - 2 ** 63
  if y == "INF" then up = .true; else if y == "-INF" then up = .false; else do; if y == "-0" then y = 0; if x == "INF" then up = .false; else if x == "-INF" then up = .true; else do; if x = y then return a[2]; up = y > x; end; end
  if n = 0 then do; neg = \up; n = 1; end; else if up = neg then n = n - 1; else n = n + 1
  if neg then n = n + 2 ** 63; return .OcV~new("double", self~ofBytes(n~d2c(8)~reverse, "double"))
::method dblOf private unguarded
  use strict arg x
  return .OcV~new("double", .OcFloat~round(x))
::method expDeep private unguarded                         /* e to the x, 60 digits */
  use strict arg x
  numeric digits 70; k = (x / 0.693147180559945309417232121458176568075500134360255254120680009493393621969694715605863326996418687)~round; r = (x - k * 0.693147180559945309417232121458176568075500134360255254120680009493393621969694715605863326996418687) / 256; s = 1; t = 1; do i = 1 to 40; t = t * r / i; s = s + t; if abs(t) < 1E-68 then leave; end; do 8; s = s * s; end; return s * 2 ** k
::method u_erf private unguarded
  use strict arg a
  return self~erfs(self~reals(a[1]), .false)
::method u_erfc private unguarded
  use strict arg a
  return self~erfs(self~reals(a[1]), .true)
::method erfs private unguarded
  use strict arg x, rest
  if x == "NAN" then return .OcV~new("double", x); if x == "INF" then return .OcV~new("double", 1 - rest); if x == "-INF" then do; if rest then return .OcV~new("double", 2); return .OcV~new("double", -1); end; if x == "-0" then do; if rest then return .OcV~new("double", 1); return .OcV~new("double", x); end
  numeric digits 80; pi = 3.14159265358979323846264338327950288419716939937510582097494; rp = rxCalcSqrt50(pi)
  if abs(x) < 6 then do; t = x; s = x; x2 = x * x; do n = 1 to 2000; t = -t * x2 / n; u = t / (2 * n + 1); s = s + u; if abs(u) < 1E-75 then leave; end; e = 2 * s / rp; if rest then return self~dblOf(1 - e); return self~dblOf(e); end
  if x < 0 then do; if rest then return .OcV~new("double", 2); return .OcV~new("double", -1); end; if \rest then return .OcV~new("double", 1)
  if x > 27.3 then return .OcV~new("double", 0); f = 0; do n = 200 to 1 by -1; f = (n / 2) / (x + f); end; return self~dblOf(self~expDeep(-x * x) / (rp * (x + f)))
::method lnGamma private unguarded                         /* of a number greater than 0 */
  use strict arg x
  numeric digits 70; p = 1; do while x < 45; p = p * x; x = x + 1; end
  b = "1/12 -1/360 1/1260 -1/1680 1/1188 -691/360360 1/156 -3617/122400 43867/244188 -174611/125400 77683/5796 -236364091/1506960 657931/300 -3392780147/93960 1723168255201/2492028 -7709321041217/505920 151628697551/396"
  s = 0; w = x; do i = 1 to b~words; parse value b~word(i) with n "/" d; s = s + n / d / w; w = w * x * x; end
  return (x - 0.5) * self~lnDeep(x) - x + 0.918938533204672741780329736405617639861397473637783412817151540 + s - self~lnDeep(p)
::method lnDeep private unguarded
  use strict arg x
  numeric digits 70; k = self~powerIn(x); x = x / 2 ** k; y = (x - 1) / (x + 1); y2 = y * y; t = y; s = y; do n = 3 by 2 to 600; t = t * y2; u = t / n; s = s + u; if abs(u) < 1E-68 then leave; end; return 2 * s + k * 0.693147180559945309417232121458176568075500134360255254120680009493393621969694715605863326996418687
::method sinPi private unguarded                           /* sin(pi x), 0 <= x < 1 */
  use strict arg x
  numeric digits 70; y = 3.14159265358979323846264338327950288419716939937510582097494459230781640628620899 * x; t = y; s = y; do n = 2 by 2 to 200; t = -t * y * y / (n * (n + 1)); s = s + t; if abs(t) < 1E-68 then leave; end; return s
::method u_tgamma private unguarded
  use strict arg a
  x = self~reals(a[1]); if x == "NAN" | x == "INF" then return .OcV~new("double", x); if x == "-INF" then return .OcV~new("double", "NAN"); if x == "-0" then return .OcV~new("double", "-INF"); if x = 0 then return .OcV~new("double", "INF"); if x < 0 & x = x~trunc then return .OcV~new("double", "NAN"); if x > 171.7 then return .OcV~new("double", "INF")
  numeric digits 70; if x = x~trunc then do; f = 1; do i = 2 to x - 1; f = f * i; end; return self~dblOf(f); end
  if x > 0 then return self~dblOf(self~expDeep(self~lnGamma(x))); if x < -190 then return .OcV~new("double", 0)
  n = x~floor; s = self~sinPi(x - n); if n // 2 \= 0 then s = -s; return self~dblOf(3.14159265358979323846264338327950288419716939937510582097494459230781640628620899 / (s * self~expDeep(self~lnGamma(1 - x))))
::method u_lgamma private unguarded
  use strict arg a
  x = self~reals(a[1]); if x == "NAN" then return .OcV~new("double", x); if x == "INF" | x == "-INF" | x == "-0" then return .OcV~new("double", "INF"); if x = x~trunc & x <= 0 then return .OcV~new("double", "INF"); if x = 1 | x = 2 then return .OcV~new("double", 0)
  numeric digits 70; if x > 0 then return self~dblOf(self~lnGamma(x)); s = abs(self~sinPi(x - x~floor)); return self~dblOf(1.14472988584940017414342735135305871164729481291531157151362307 - self~lnDeep(s) - self~lnGamma(1 - x))

/* ---- the process, its environment, signals it raises itself ---- */
::method u_getpid private unguarded
  use strict arg a
  return .OcV~new("int", self~send(self~send(.OcV~new("#", self~classNamed("NSProcessInfo")), "processInfo", .array~new), "processIdentifier", .array~new)~v)
::method u_getppid private unguarded
  use strict arg a
  return self~intOf(1)
::method u_getuid private unguarded
  use strict arg a
  self~note("USER", "who runs the program is made up here: 501, the first user of a Mac"); return .OcV~new("uint", 501)
::method u_geteuid private unguarded
  use strict arg a
  return self~u_getuid(a)
::method env private unguarded
  expose env
  if \var("env") then env = .directory~new; return env
::method u_getenv private unguarded
  use strict arg a
  n = self~txt(a[1]); if self~env~hasIndex(n) then return .OcV~new("cstr", self~env[n]); return self~l_getenv(a)
::method u_setenv private unguarded
  use strict arg a
  n = self~txt(a[1]); if n == "" | n~pos("=") > 0 then return self~wrong(22); if \self~env~hasIndex(n) | self~convert(a[3], "int") \= 0 then self~env[n] = self~txt(a[2]); return self~intOf
::method u_unsetenv private unguarded
  use strict arg a
  n = self~txt(a[1]); if n == "" | n~pos("=") > 0 then return self~wrong(22); self~env~remove(n); return self~intOf
::method xi_nsprocessinfo_environment unguarded
  use strict arg o, args
  d = self~xi_nsprocessinfo_environment:super(o, args); do k over self~env~allIndexes; self~tablePut(d~v, self~strObj(k), self~strObj(self~env[k])); end; return d
::method handlers private unguarded
  expose handlers
  if \var("handlers") then handlers = .directory~new; return handlers
::method u_signal private unguarded
  use strict arg a
  n = self~convert(a[1], "int"); if n < 1 | n > 31 | n = 9 | n = 17 then return self~wrong(22, .OcV~new("!void", .nil)); was = .nil; if self~handlers~hasIndex(n) then was = self~handlers[n]
  f = a[2]~v; if a[2]~t \== "int" & \self~isNull(a[2]) then f = self~convert(a[2], "!void"); if f~isA(.OcV) then f = f~v; if f == 0 | f == .nil then self~handlers~remove(n); else self~handlers[n] = f; return .OcV~new("!void", was)
::method u_raise private unguarded
  use strict arg a
  n = self~convert(a[1], "int"); if n < 1 | n > 31 then return self~wrong(22); h = self~handlers; if \h~hasIndex(n) then do; if wordpos(n, "16 19 20 23 28 29") > 0 then return self~intOf; self~refuse("SIGNAL", "raise(" || n || ") and no handler for it: the program ends here, and a shell would say" 128 + n); end
  f = h[n]; if f~isA(.OcFn) then do; self~callFn(f, .array~of(.OcV~new("int", n))); end; return self~intOf

/* ---- files by name ---- */
::method plainPath private unguarded
  use strict arg x
  p = self~txt(x); if p~length > 1 & p~right(1) == "/" then p = p~left(p~length - 1); return p
::method pathKind private unguarded                          /* D, F, or nothing */
  use strict arg p
  if p == "" then return ""; if self~isFolder(p) then return "D"; if self~files~hasIndex(p) then return "F"; return ""
::method noSuch private unguarded                          /* 2, or 20 if a part of the way is a file */
  use strict arg p
  d = self~folderOf(p); if p~pos("/") > 0 then do while d~length > 1; if self~files~hasIndex(d) then if self~files[d]~isA(.string) then return self~wrong(20); d = self~folderOf(d); end
  self~note("FILES", "files exist only inside the run here: none from the disk can be read"); return self~wrong(2)
::method u_access private unguarded
  use strict arg a
  p = self~plainPath(a[1]); k = self~pathKind(p); if k == "" then return self~noSuch(p); if k == "F" & self~convert(a[2], "int") // 2 = 1 then return self~wrong(13); return self~intOf
::method u_unlink private unguarded
  use strict arg a
  p = self~plainPath(a[1]); k = self~pathKind(p); if k == "" then return self~noSuch(p); if k == "D" then return self~wrong(1); self~files~remove(p); return self~intOf
::method e_remove unguarded
  use strict arg a
  p = self~plainPath(a[1]); if self~pathKind(p) == "D" then return self~u_rmdir(a); return self~u_unlink(a)
::method e_rename unguarded
  use strict arg a
  p = self~plainPath(a[1]); if self~pathKind(p) == "" then return self~noSuch(p); return self~e_rename:super(a)
::method u_mkdir private unguarded
  use strict arg a
  p = self~plainPath(a[1]); if self~pathKind(p) \== "" then return self~wrong(17); if p~pos("/") > 0 then if self~pathKind(self~folderOf(p)) \== "D" then return self~noSuch(p); self~files[p] = .array~new; return self~intOf
::method u_rmdir private unguarded
  use strict arg a
  p = self~plainPath(a[1]); k = self~pathKind(p); if k == "" then return self~noSuch(p); if k == "F" then return self~wrong(20); do x over self~files~allIndexes; r = self~files~under(x, p); if r \== .nil then if r \== "" then return self~wrong(66); end; self~files~remove(p); return self~intOf
::method statFill private unguarded
  use strict arg x, k, n
  self~note("FILE_ATTRIBUTES", "of a file here only its size and kind are known; its dates are the made-up now"); c = self~pointed(x); self~zero(c); s = c~v~cells
  if k == "D" then do; self~setField(s, "st_mode", 16877); self~setField(s, "st_nlink", 2); end; else do; self~setField(s, "st_mode", 33188); self~setField(s, "st_nlink", 1); self~setField(s, "st_size", n, "long"); self~setField(s, "st_blocks", (n + 4095) % 4096 * 8, "long"); end
  self~setField(s, "st_blksize", 4096); self~setField(s, "st_uid", 501); self~setField(s, "st_gid", 20); t = self~dateNow; do f over .array~of("st_atimespec", "st_mtimespec", "st_ctimespec", "st_birthtimespec"); self~setField(s[f]~v~cells, "tv_sec", t % 1, "long"); end; return self~intOf
::method u_stat private unguarded
  use strict arg a
  p = self~plainPath(a[1]); k = self~pathKind(p); if k == "" then return self~noSuch(p); n = 0; if k == "F" then n = self~files[p]~length; return self~statFill(a[2], k, n)
::method u_lstat private unguarded
  use strict arg a
  return self~u_stat(a)
::method u_getcwd private unguarded
  use strict arg a
  s = "/home/user"; n = self~convert(a[2], "ulong"); if self~isNull(a[1]) then do; x = self~grant(max(n, s~length + 1), .false, "getcwd"); p = .OcV~new("^char", self~shaped(x~v, "^char")); self~putText(p, s); return .OcV~new("cstr", p~v); end
  if n <= s~length then return self~wrong(34, .OcV~new("cstr", .nil)); self~putText(a[1], s, n); return a[1]
::method u_basename private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("cstr", "."); s = self~txt(a[1]); if s == "" then return .OcV~new("cstr", "."); s = s~strip("T", "/"); if s == "" then return .OcV~new("cstr", "/"); return .OcV~new("cstr", s~substr(s~lastPos("/") + 1))
::method u_dirname private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("cstr", "."); s = self~txt(a[1]); t = s~strip("T", "/"); if t == "" then do; if s == "" then return .OcV~new("cstr", "."); return .OcV~new("cstr", "/"); end
  p = t~lastPos("/"); if p = 0 then return .OcV~new("cstr", "."); t = t~left(p)~strip("T", "/"); if t == "" then t = "/"; return .OcV~new("cstr", t)
::method u_setvbuf private unguarded
  use strict arg a
  return self~intOf
::method u_setbuf private unguarded
  use strict arg a
  return self~void
::method u_getline private unguarded
  use strict arg a
  self~fromInput(a[3], "getline"); s = ""; do forever; c = self~take(1); if c == "" then leave; s = s || c; if c == "0a"x then leave; end
  if s == "" then return .OcV~new("long", -1); c = self~pointed(a[1]); n = self~pointed(a[2]); had = .nil; if c~set then had = self~load(c)~v; room = 0; if had \== .nil & n~set then room = self~load(n)~v
  if room < s~length + 1 then do; room = max(120, s~length + 1); if had \== .nil then self~callFn(.OcFn~new("LIBRARY", "free"), .array~of(.OcV~new("^void", had))); x = self~grant(room, .false, "getline"); self~store(c, .OcV~new("cstr", self~shaped(x~v, "^char"))); self~store(n, .OcV~new("ulong", room)); end
  self~putText(self~load(c), s); return .OcV~new("long", s~length)

/* ---- files by number ---- */
::method numbers private unguarded
  expose fds
  if \var("fds") then fds = .directory~new; return fds
::method u_open private unguarded
  use strict arg a
  p = self~plainPath(a[1]); how = self~convert(a[2], "int"); k = self~pathKind(p); make = how % 512 // 2 = 1; if make & a~items < 3 then self~refuse("ARGUMENTS", "open with O_CREAT needs a third argument, the rights of the new file")
  if k == "" & \make then return self~noSuch(p); if k == "F" & make & how % 2048 // 2 = 1 then return self~wrong(17); if k == "D" then do; if how // 4 > 0 then return self~wrong(21); end
  else do; if k == "" then do; if p~pos("/") > 0 then if self~pathKind(self~folderOf(p)) \== "D" then return self~noSuch(p); self~files[p] = ""; end; if how % 1024 // 2 = 1 & how // 4 > 0 then self~files[p] = ""; end
  n = 3; do while self~numbers~hasIndex(n); n = n + 1; end; f = .directory~new; f["path"] = p; f["at"] = 0; f["how"] = how // 4; f["end"] = how % 8 // 2 = 1; self~numbers[n] = f; return self~intOf(n)
::method fdOf private unguarded                        /* .nil: errno is EBADF */
  use strict arg x
  n = self~convert(x, "int"); if self~numbers~hasIndex(n) then return self~numbers[n]; self~wrong(9); return .nil
::method u_close private unguarded
  use strict arg a
  n = self~convert(a[1], "int"); if n >= 0 & n < 3 then return self~intOf; if self~fdOf(a[1]) == .nil then return self~intOf(-1); self~numbers~remove(n); return self~intOf
::method u_read private unguarded
  use strict arg a
  n = self~convert(a[3], "ulong"); if self~convert(a[1], "int") = 0 then do; self~fromInput(self~moreConstant("stdin"), "read"); s = self~take(n); end
  else do; f = self~fdOf(a[1]); if f == .nil then return .OcV~new("long", -1); if f["how"] = 1 then return self~wrong(9, .OcV~new("long", -1)); t = self~files[f["path"]]; if t == .nil then t = ""; if t~isA(.array) then return self~wrong(21, .OcV~new("long", -1)); s = ""; if f["at"] < t~length then s = t~substr(f["at"] + 1, min(n, t~length - f["at"])); f["at"] = f["at"] + s~length; end
  if s \== "" then self~putBytes(self~byteSpot(a[2], "read"), s); return .OcV~new("long", s~length)
::method u_write private unguarded
  use strict arg a
  k = self~convert(a[1], "int"); s = self~someBytes(a[2], self~convert(a[3], "ulong"), "write"); if k = 1 then self~write(s); else if k = 2 then self~errorText(s)
  else do; f = self~fdOf(a[1]); if f == .nil then return .OcV~new("long", -1); if f["how"] = 0 then return self~wrong(9, .OcV~new("long", -1)); t = self~files[f["path"]]; if t == .nil then t = ""; if f["end"] then f["at"] = t~length; self~files[f["path"]] = t~left(f["at"], "00"x) || s || t~substr(f["at"] + s~length + 1); f["at"] = f["at"] + s~length; end
  return .OcV~new("long", s~length)
::method u_lseek private unguarded
  use strict arg a
  f = self~fdOf(a[1]); if f == .nil then return .OcV~new("long", -1); n = self~convert(a[2], "long"); select case self~convert(a[3], "int"); when 0 then nop; when 1 then n = n + f["at"]; when 2 then n = n + self~files[f["path"]]~length; otherwise n = -1; end; if n < 0 then return self~wrong(22, .OcV~new("long", -1)); f["at"] = n; return .OcV~new("long", n)
::method u_fstat private unguarded
  use strict arg a
  f = self~fdOf(a[1]); if f == .nil then return self~intOf(-1); t = self~files[f["path"]]; if t == .nil then t = ""; if t~isA(.array) then return self~statFill(a[2], "D", 0); return self~statFill(a[2], "F", t~length)
::method u_fileno private unguarded
  use strict arg a
  k = wordpos(self~stream(a[1], "fileno"), "stdin stdout stderr"); if k > 0 then return self~intOf(k - 1); o = self~opened(a[1], "fileno"); if o~hasIndex("number") then return self~intOf(o["number"])
  n = 3; do while self~numbers~hasIndex(n); n = n + 1; end; f = .directory~new; f["path"] = o["path"]; f["at"] = o["at"] - 1; f["how"] = 2; f["end"] = .false; self~numbers[n] = f; o["number"] = n; return self~intOf(n)
::method u_isatty private unguarded
  use strict arg a
  return self~wrong(25, self~intOf)

/* ---- pthread.h: the threads are those of GCD and NSThread, one after the other ---- */
::method pt private unguarded
  expose pt
  if \var("pt") then do; pt = .directory~new; pt["threads"] = .directory~new; pt["of"] = .directory~new; pt["locks"] = .identityTable~new; pt["keys"] = .directory~new; pt["next"] = 1; end; return pt
::method threadNo private unguarded                        /* a pthread_t: like a FILE, a pointer that nobody follows */
  use strict arg n
  l = self~pt["threads"]; if \l~hasIndex(n) then do; d = .directory~new; d["cell"] = .array~of(.OcCell~new("pthread", "thread" n)); l[n] = d; end; return .OcV~new("^pthread", .OcPtr~new(l[n]["cell"], 1))
::method threadOf private unguarded
  use strict arg x, who
  if self~isNull(x) then self~refuse("NULL_POINTER", who "is given NULL"); if \x~v~isA(.OcPtr) then self~refuse("TYPE", who "is given" self~words(x~t) || ", not a pthread_t"); return self~pt["threads"][x~v~cells[1]~name~word(2)]
::method u_pthread_create private unguarded
  use strict arg a
  f = self~convert(a[3], "!^void"); if f~isA(.OcV) then f = f~v; if f == .nil then self~refuse("NULL_CALL", "pthread_create is given a function that is NULL")
  p = self~pt; n = p["next"] + 1; p["next"] = n; v = self~threadNo(n); d = p["threads"][n]; d["group"] = .OcQueue~new("a thread", .false); d["group"]~count = 1; d["value"] = .OcV~new("^void", .nil); d["loose"] = .false
  if \self~isNull(a[2]) then do; k = self~pointed(a[2])~v~cells["__sig"]; if k~set then if k~v = 2 then d["loose"] = .true; end
  w = self~work("pthread"); w~data["f"] = f; w~data["ctx"] = .OcV~new("^void", self~convert(a[4], "^void")); w~data["no"] = n; t = self~submit(.OcQueue~new("a thread", .true), w, d["group"]); d["group"]~count = 1; p["of"][t~id] = n; self~store(self~pointed(a[1]), v); return self~intOf
::method carryWork unguarded
  use strict arg o
  d = o~data; if d["work"] \== "pthread" then return self~carryWork:super(o)
  r = self~callFn(d["f"], .array~of(d["ctx"])); self~pt["threads"][d["no"]]["value"] = r; self~keysEnd; return self~void
::method u_pthread_join private unguarded
  use strict arg a
  d = self~threadOf(a[1], "pthread_join"); if \d~hasIndex("group") then self~refuse("DEADLOCK", "pthread_join on the thread that main runs in"); if d["loose"] then do; self~note("PTHREAD", "pthread_join on a detached thread: C does not say what happens"); return self~intOf(22); end; if d~hasIndex("joined") then do; self~note("PTHREAD", "a thread is joined a second time: C does not say what happens"); return self~intOf(3); end
  if self~pt["of"]~hasIndex(self~taskNow~id) then if self~pt["of"][self~taskNow~id] = a[1]~v~cells[1]~name~word(2) then return self~intOf(11)
  g = d["group"]; do while g~count > 0; if \self~runOne then self~stuck("pthread_join waits for a thread"); end; self~join(self~taskNow~clock, g~clock); d["joined"] = .true
  if \self~isNull(a[2]) then self~store(self~pointed(a[2]), .OcV~new("^void", d["value"]~v)); return self~intOf
::method u_pthread_detach private unguarded
  use strict arg a
  self~threadOf(a[1], "pthread_detach")["loose"] = .true; return self~intOf
::method u_pthread_self private unguarded
  use strict arg a
  i = self~taskNow~id; if i = 1 then return self~threadNo(1); o = self~pt["of"]; if \o~hasIndex(i) then do; n = self~pt["next"] + 1; self~pt["next"] = n; o[i] = n; end; return self~threadNo(o[i])
::method u_pthread_equal private unguarded
  use strict arg a
  return self~intOf((self~threadOf(a[1], "pthread_equal") == self~threadOf(a[2], "pthread_equal")) + 0)
::method u_pthread_main_np private unguarded
  use strict arg a
  return self~intOf((self~taskNow~id = 1) + 0)
::method u_pthread_setname_np private unguarded
  use strict arg a
  self~txt(a[1]); return self~intOf
::method u_sched_yield private unguarded
  use strict arg a
  return self~intOf
::method sigOf private unguarded                           /* the mark that says what was made of a lock */
  use strict arg x, who
  c = self~pointed(x); s = c~v~cells["__sig"]; if \s~set then self~refuse("UNINITIALIZED", who "on what was never initialized"); return s
::method mutexOf private unguarded                          /* the lock behind a pthread_mutex_t, or .nil if nobody made it one */
  use strict arg x, who
  c = self~pointed(x); s = self~sigOf(x, who)~v; if s \= 850045863 & s \= 850045858 & s \= 850045857 then return .nil; l = self~pt["locks"]; if \l~hasIndex(c~v) then l[c~v] = .OcQueue~new("a lock", .true); return l[c~v]
::method notMade private unguarded
  use strict arg who
  self~note("PTHREAD", who "on a lock that is all zero: neither PTHREAD_MUTEX_INITIALIZER nor pthread_mutex_init; a Mac answers EINVAL and nothing is locked"); return self~intOf(22)
::method u_pthread_mutex_init private unguarded
  use strict arg a
  k = 0; if \self~isNull(a[2]) then k = self~load(self~pointed(a[2])~v~cells["__kind"])~v; c = self~pointed(a[1]); if self~pt["locks"]~hasIndex(c~v) then self~pt["locks"]~remove(c~v); self~zero(c); self~setField(c~v~cells, "__sig", word("850045863 850045857 850045858", k + 1), "long"); return self~intOf
::method u_pthread_mutex_destroy private unguarded
  use strict arg a
  q = self~mutexOf(a[1], "pthread_mutex_destroy"); if q == .nil then return self~intOf(22); if q~owner \== .nil then do; self~note("PTHREAD", "a mutex is destroyed while it is locked"); return self~intOf(16); end; self~setField(self~pointed(a[1])~v~cells, "__sig", 0, "long"); return self~intOf
::method u_pthread_mutex_lock private unguarded
  use strict arg a
  q = self~mutexOf(a[1], "pthread_mutex_lock"); if q == .nil then return self~notMade("pthread_mutex_lock"); s = self~sigOf(a[1], "")~v
  if q~owner == self~taskNow & s \= 850045858 then do; if s = 850045857 then return self~intOf(11); self~refuse("DEADLOCK", "a pthread mutex is locked a second time by the thread that holds it: it waits for itself. PTHREAD_MUTEX_RECURSIVE allows it"); end
  self~lock(q, .true); return self~intOf
::method u_pthread_mutex_trylock private unguarded
  use strict arg a
  q = self~mutexOf(a[1], "pthread_mutex_trylock"); if q == .nil then return self~notMade("pthread_mutex_trylock"); if q~owner \== .nil then if q~owner \== self~taskNow | self~sigOf(a[1], "")~v \= 850045858 then return self~intOf(16); self~lock(q, .true); return self~intOf
::method u_pthread_mutex_unlock private unguarded
  use strict arg a
  q = self~mutexOf(a[1], "pthread_mutex_unlock"); if q == .nil then return self~notMade("pthread_mutex_unlock"); if q~owner \== self~taskNow & self~sigOf(a[1], "")~v \= 850045863 then return self~intOf(1); self~unlock(q); return self~intOf
::method u_pthread_mutexattr_init private unguarded
  use strict arg a
  self~zero(self~pointed(a[1])); return self~intOf
::method u_pthread_mutexattr_settype private unguarded
  use strict arg a
  k = self~convert(a[2], "int"); if k < 0 | k > 2 then return self~intOf(22); self~setField(self~pointed(a[1])~v~cells, "__kind", k); return self~intOf
::method u_pthread_mutexattr_destroy private unguarded
  use strict arg a
  return self~intOf
::method condAt private unguarded
  use strict arg x, who
  c = self~pointed(x); s = self~sigOf(x, who)~v; if s \= 1018212795 then return .nil; l = self~pt["locks"]; if \l~hasIndex(c~v) then do; h = .OcHeld~new; h~data["waiting"] = .array~new; h~data["lock"] = .nil; l[c~v] = h; end; return l[c~v]
::method u_pthread_cond_init private unguarded
  use strict arg a
  c = self~pointed(a[1]); if self~pt["locks"]~hasIndex(c~v) then self~pt["locks"]~remove(c~v); self~zero(c); self~setField(c~v~cells, "__sig", 1018212795, "long"); return self~intOf
::method u_pthread_cond_destroy private unguarded
  use strict arg a
  if self~condAt(a[1], "pthread_cond_destroy") == .nil then return self~intOf(22); self~setField(self~pointed(a[1])~v~cells, "__sig", 0, "long"); return self~intOf
::method condWait private unguarded
  use strict arg a, until, who
  h = self~condAt(a[1], who); q = self~mutexOf(a[2], who); if h == .nil | q == .nil then return self~notMade(who); if q~owner \== self~taskNow then self~refuse("UNLOCK_NOT_HELD", who "without the mutex: C does not say what happens"); h~data["lock"] = q; if self~waitFor(h, until) then return self~intOf; return self~intOf(60)
::method u_pthread_cond_wait private unguarded
  use strict arg a
  return self~condWait(a, 10 ** 28, "pthread_cond_wait")
::method u_pthread_cond_timedwait private unguarded
  use strict arg a
  s = self~pointed(a[3])~v; t = self~tmField(s, "tv_sec") + self~tmField(s, "tv_nsec") / 1000000000 - self~dateNow; return self~condWait(a, self~clockAt + max(0, t) * 1000000000, "pthread_cond_timedwait")
::method u_pthread_cond_signal private unguarded
  use strict arg a
  h = self~condAt(a[1], "pthread_cond_signal"); if h == .nil then return self~notMade("pthread_cond_signal"); w = h~data["waiting"]; if w~items > 0 then do; w[1][1] = .true; w~delete(1); end; return self~intOf
::method u_pthread_cond_broadcast private unguarded
  use strict arg a
  h = self~condAt(a[1], "pthread_cond_broadcast"); if h == .nil then return self~notMade("pthread_cond_broadcast"); do x over h~data["waiting"]; x[1] = .true; end; h~data["waiting"]~empty; return self~intOf
::method u_pthread_once private unguarded
  use strict arg a
  s = self~sigOf(a[1], "pthread_once"); if s~v = 1 then return self~intOf; if s~v \= 816954554 then return self~notMade("pthread_once"); self~store(s, .OcV~new("long", 1)); f = self~convert(a[2], "!void"); if f~isA(.OcV) then f = f~v; if f == .nil then self~refuse("NULL_CALL", "pthread_once is given a function that is NULL"); self~callFn(f, .array~new); return self~intOf
/* a lock for one writer or many readers: d["w"] the task that writes, d["r"] who reads and how often */
::method rwOf private unguarded
  use strict arg x, who
  c = self~pointed(x); if self~sigOf(x, who)~v \= 766030772 then return .nil; l = self~pt["locks"]; if \l~hasIndex(c~v) then do; h = .OcHeld~new; h~data["w"] = .nil; h~data["r"] = .directory~new; h~data["clock"] = .directory~new; h~data["read"] = .directory~new; l[c~v] = h; end; return l[c~v]~data
::method u_pthread_rwlock_init private unguarded
  use strict arg a
  c = self~pointed(a[1]); if self~pt["locks"]~hasIndex(c~v) then self~pt["locks"]~remove(c~v); self~zero(c); self~setField(c~v~cells, "__sig", 766030772, "long"); return self~intOf
::method u_pthread_rwlock_destroy private unguarded
  use strict arg a
  if self~rwOf(a[1], "pthread_rwlock_destroy") == .nil then return self~intOf(22); self~setField(self~pointed(a[1])~v~cells, "__sig", 0, "long"); return self~intOf
::method rwTake private unguarded
  use strict arg x, who, writes, waits
  d = self~rwOf(x, who); if d == .nil then return self~notMade(who); me = self~taskNow
  if d["w"] == me | (writes & d["r"]~hasIndex(me~id)) then do; if \waits then return self~intOf(16); self~note("PTHREAD", who "by a thread that holds the lock already: EDEADLK, and it is not taken again"); return self~intOf(11); end
  do while d["w"] \== .nil | (writes & d["r"]~items > 0); if \waits then return self~intOf(16); if \self~runOne then self~stuck("a pthread_rwlock is waited for"); end
  self~join(me~clock, d["clock"]); if writes then do; d["w"] = me; self~join(me~clock, d["read"]); end; else do; n = 0; if d["r"]~hasIndex(me~id) then n = d["r"][me~id]; d["r"][me~id] = n + 1; end; return self~intOf
::method u_pthread_rwlock_rdlock private unguarded
  use strict arg a
  return self~rwTake(a[1], "pthread_rwlock_rdlock", .false, .true)
::method u_pthread_rwlock_tryrdlock private unguarded
  use strict arg a
  return self~rwTake(a[1], "pthread_rwlock_tryrdlock", .false, .false)
::method u_pthread_rwlock_wrlock private unguarded
  use strict arg a
  return self~rwTake(a[1], "pthread_rwlock_wrlock", .true, .true)
::method u_pthread_rwlock_trywrlock private unguarded
  use strict arg a
  return self~rwTake(a[1], "pthread_rwlock_trywrlock", .true, .false)
::method u_pthread_rwlock_unlock private unguarded
  use strict arg a
  d = self~rwOf(a[1], "pthread_rwlock_unlock"); if d == .nil then return self~notMade("pthread_rwlock_unlock"); me = self~taskNow
  if d["w"] == me then do; d["w"] = .nil; d["clock"] = me~clock~copy; d["read"] = .directory~new; self~tickOn; return self~intOf; end
  if \d["r"]~hasIndex(me~id) then do; self~note("UNLOCK_NOT_HELD", "a lock is opened by somebody who does not hold it"); return self~intOf(1); end; self~join(d["read"], me~clock); self~tickOn; n = d["r"][me~id] - 1; if n = 0 then d["r"]~remove(me~id); else d["r"][me~id] = n; return self~intOf
/* what every thread has for itself */
::method u_pthread_key_create private unguarded
  use strict arg a
  l = self~pt["keys"]; n = 512; do while l~hasIndex(n); n = n + 1; end; d = .directory~new; f = .nil; if \self~isNull(a[2]) then do; f = self~convert(a[2], "!void"); if f~isA(.OcV) then f = f~v; end; d["end"] = f; d["v"] = .directory~new; l[n] = d; self~store(self~pointed(a[1]), .OcV~new("ulong", n)); return self~intOf
::method u_pthread_key_delete private unguarded
  use strict arg a
  if self~pt["keys"]~remove(self~convert(a[1], "ulong")) == .nil then return self~intOf(22); return self~intOf
::method u_pthread_setspecific private unguarded
  use strict arg a
  k = self~convert(a[1], "ulong"); l = self~pt["keys"]; if \l~hasIndex(k) then return self~intOf(22); l[k]["v"][self~taskNow~id] = self~convert(a[2], "^void"); return self~intOf
::method u_pthread_getspecific private unguarded
  use strict arg a
  k = self~convert(a[1], "ulong"); l = self~pt["keys"]; v = .nil; if l~hasIndex(k) then if l[k]["v"]~hasIndex(self~taskNow~id) then v = l[k]["v"][self~taskNow~id]; return .OcV~new("^void", v)
::method keysEnd private unguarded
  i = self~taskNow~id; do 4 until \again; again = .false; do k over self~pt["keys"]~allItems; v = k["v"]~remove(i); if v \== .nil & k["end"] \== .nil then do; again = .true; self~callFn(k["end"], .array~of(.OcV~new("^void", v))); end; end; end
::method u_pthread_attr_init private unguarded
  use strict arg a
  self~zero(self~pointed(a[1])); return self~intOf
::method u_pthread_attr_destroy private unguarded
  use strict arg a
  return self~intOf
::method u_pthread_attr_setdetachstate private unguarded
  use strict arg a
  self~setField(self~pointed(a[1])~v~cells, "__sig", self~convert(a[2], "int"), "long"); return self~intOf
::method u_pthread_attr_setstacksize private unguarded
  use strict arg a
  return self~intOf(22 * (self~convert(a[2], "ulong") < 16384))
::method u_pthread_attr_set_qos_class_np private unguarded
  use strict arg a
  return self~intOf
::method u_pthread_set_qos_class_self_np private unguarded
  use strict arg a
  return self~intOf

/* ---- os_unfair_lock, and OSSpinLock before it ---- */
::method unfair private unguarded
  use strict arg x
  c = self~pointed(x); k = c; if c~v~isA(.OcStruct) then do; k = c~v; self~load(k~cells["_os_unfair_lock_opaque"]); end; else self~load(c); l = self~pt["locks"]; if \l~hasIndex(k) then l[k] = .OcQueue~new("a lock", .true); return l[k]
::method u_os_unfair_lock_lock private unguarded
  use strict arg a
  q = self~unfair(a[1]); if q~owner == self~taskNow then self~refuse("DEADLOCK", "a lock is taken a second time by the thread that holds it: with os_unfair_lock the program is stopped here"); self~lock(q, .false); return self~void
::method u_os_unfair_lock_unlock private unguarded
  use strict arg a
  q = self~unfair(a[1]); if q~owner \== self~taskNow then self~refuse("UNLOCK_NOT_HELD", "os_unfair_lock_unlock by a thread that does not hold the lock: the program is stopped here"); self~unlock(q); return self~void
::method u_os_unfair_lock_trylock private unguarded
  use strict arg a
  q = self~unfair(a[1]); if q~owner \== .nil then return .OcV~new("bool", 0); self~lock(q, .false); return .OcV~new("bool", 1)
::method u_os_unfair_lock_assert_owner private unguarded
  use strict arg a
  if self~unfair(a[1])~owner \== self~taskNow then self~refuse("UNLOCK_NOT_HELD", "os_unfair_lock_assert_owner: this thread does not hold the lock, and the program is stopped here"); return self~void
::method u_os_unfair_lock_assert_not_owner private unguarded
  use strict arg a
  if self~unfair(a[1])~owner == self~taskNow then self~refuse("UNLOCK_NOT_HELD", "os_unfair_lock_assert_not_owner: this thread holds the lock, and the program is stopped here"); return self~void
::method u_OSSpinLockLock private unguarded
  use strict arg a
  return self~u_os_unfair_lock_lock(a)
::method u_OSSpinLockUnlock private unguarded
  use strict arg a
  return self~u_os_unfair_lock_unlock(a)
::method u_OSSpinLockTry private unguarded
  use strict arg a
  return self~u_os_unfair_lock_trylock(a)

/* ---- the runtime: single attributes of a property, types of a method, protocols added ---- */
::method propParts private unguarded                       /* T, C, N, V and the rest, each with what belongs to it */
  use strict arg x
  l = .array~new; s = self~m_property_getAttributes(.array~of(x))~v; w = ""; q = .false
  do i = 1 to s~length; c = s~subchar(i); if c == '"' then q = \q; if c == "," & \q then do; l~append(w); w = ""; end; else w = w || c; end; if w \== "" then l~append(w); return l
::method givenText private unguarded                       /* a C string from malloc, for who calls to free */
  use strict arg s, who
  x = self~grant(s~length + 1, .false, who); p = .OcV~new("^char", self~shaped(x~v, "^char")); self~putText(p, s); return .OcV~new("cstr", p~v)
::method u_property_copyAttributeValue private unguarded
  use strict arg a
  n = self~txt(a[2]); do w over self~propParts(a[1]); if w~left(1) == n then return self~givenText(w~substr(2), "property_copyAttributeValue"); end; return .OcV~new("cstr", .nil)
::method u_property_copyAttributeList private unguarded
  use strict arg a
  l = self~propParts(a[1]); if \self~isNull(a[2]) then self~store(self~pointed(a[2]), .OcV~new("uint", l~items)); r = self~grant(l~items * 16, .false, "property_copyAttributeList"); p = self~shaped(r~v, "^{objc_property_attribute_t}")
  do i = 1 to l~items; c = p~cells[p~at + i - 1]; self~setField(c~v~cells, "name", l[i]~left(1), "cstr"); self~setField(c~v~cells, "value", l[i]~substr(2), "cstr"); c~set = .true; end; return .OcV~new("^{objc_property_attribute_t}", p)
::method typeAt private unguarded                          /* .nil where there is no such argument */
  use strict arg m, i, who
  l = self~typesOf(self~implOf(self~notNull(m, who))); if i < 0 | i >= l~items then return .nil; if l[i + 1] == "" then self~refuse("NOT_HERE", who "of a method of Foundation: its types are not known here"); return self~encodedAs(l[i + 1], .false)
::method u_method_copyReturnType private unguarded
  use strict arg a
  return self~givenText(self~typeAt(a[1], 0, "method_copyReturnType"), "method_copyReturnType")
::method u_method_copyArgumentType private unguarded
  use strict arg a
  x = self~typeAt(a[1], self~convert(a[2], "uint") + 1, "method_copyArgumentType"); if x == .nil then return .OcV~new("cstr", .nil); return self~givenText(x, "method_copyArgumentType")
::method u_method_getReturnType private unguarded
  use strict arg a
  self~putText(a[2], self~typeAt(a[1], 0, "method_getReturnType"), self~convert(a[3], "ulong")); return self~void
::method u_method_getArgumentType private unguarded
  use strict arg a
  x = self~typeAt(a[1], self~convert(a[2], "uint") + 1, "method_getArgumentType"); if x == .nil then x = ""; self~putText(a[3], x, self~convert(a[4], "ulong")); return self~void
::method u_class_addProtocol private unguarded
  use strict arg a
  c = self~classArg(a[1]); if a[2]~v == .nil then return self~bool(.false); if c~protocols~hasIndex(a[2]~v) then return self~bool(.false); c~protocols~put(a[2]~v); c~direct~append(a[2]~v); return self~bool(.true)
::method versionsOf private unguarded
  expose vers
  if \var("vers") then vers = .identityTable~new; return vers
::method u_class_getVersion private unguarded
  use strict arg a
  if a[1]~v == .nil then return self~intOf; if self~versionsOf~hasIndex(a[1]~v) then return self~intOf(self~versionsOf[a[1]~v]); return self~intOf
::method u_class_setVersion private unguarded
  use strict arg a
  if a[1]~v \== .nil then self~versionsOf[a[1]~v] = self~convert(a[2], "int"); return self~void
::method u_object_isClass private unguarded
  use strict arg a
  return self~bool(a[1]~v~isA(.OcClass))
::method u_objc_getRequiredClass private unguarded
  use strict arg a
  c = self~classKnown(self~txt(a[1])); if c == .nil then self~refuse("NO_CLASS", "objc_getRequiredClass: there is no class" self~txt(a[1]) || ", and the program is stopped here"); return .OcV~new("#", c)
::method u_imp_getBlock private unguarded
  use strict arg a
  if a[1]~v~isA(.OcFn) then if a[1]~v~kind == "BLOCK" then return .OcV~new("@", a[1]~v~def); return .OcV~new("@", .nil)
::method u_NSPageSize private unguarded
  use strict arg a
  return .OcV~new("ulong", 16384)

/* ---- rectangles ---- */
::method rectOfSides private unguarded
  use strict arg l
  r = self~newStruct("{CGRect}", .true); p = r~cells["origin"]~v~cells; s = r~cells["size"]~v~cells; p["x"]~v = l[1]; p["y"]~v = l[2]; s["width"]~v = l[3]; s["height"]~v = l[4]; return .OcV~new("{CGRect}", r)
::method rectOf private unguarded                          /* left, top, right, bottom, with sizes that are not negative; .nil for CGRectNull */
  use strict arg x, who
  l = self~sides(x, who); if l[1] == "INF" | l[2] == "INF" then return .nil; if l[3] < 0 then do; l[1] = l[1] + l[3]; l[3] = -l[3]; end; if l[4] < 0 then do; l[2] = l[2] + l[4]; l[4] = -l[4]; end; return .array~of(l[1], l[2], l[1] + l[3], l[2] + l[4])
::method rectBy private unguarded
  use strict arg l
  do i = 1 to 4; l[i] = .OcFloat~round(l[i]); end; return self~rectOfSides(.array~of(l[1], l[2], .OcFloat~round(l[3] - l[1]), .OcFloat~round(l[4] - l[2])))
::method u_CGRectUnion private unguarded
  use strict arg a
  p = self~rectOf(a[1], "CGRectUnion"); q = self~rectOf(a[2], "CGRectUnion"); if p == .nil then return a[2]; if q == .nil then return a[1]; return self~rectBy(.array~of(min(p[1], q[1]), min(p[2], q[2]), max(p[3], q[3]), max(p[4], q[4])))
::method u_CGRectIntersection private unguarded
  use strict arg a
  p = self~rectOf(a[1], "CGRectIntersection"); q = self~rectOf(a[2], "CGRectIntersection"); if p == .nil | q == .nil then return self~moreConstant("CGRectNull"); r = .array~of(max(p[1], q[1]), max(p[2], q[2]), min(p[3], q[3]), min(p[4], q[4])); if r[1] > r[3] | r[2] > r[4] then return self~moreConstant("CGRectNull"); return self~rectBy(r)
::method u_CGRectIntegral private unguarded
  use strict arg a
  p = self~rectOf(a[1], "CGRectIntegral"); if p == .nil then return a[1]; return self~rectBy(.array~of(p[1]~floor, p[2]~floor, p[3]~ceiling, p[4]~ceiling))
::method u_CGRectStandardize private unguarded
  use strict arg a
  p = self~rectOf(a[1], "CGRectStandardize"); if p == .nil then return a[1]; return self~rectBy(p)
::method u_CGRectContainsRect private unguarded
  use strict arg a
  p = self~rectOf(a[1], "CGRectContainsRect"); q = self~rectOf(a[2], "CGRectContainsRect"); if q == .nil then return self~bool(.true); if p == .nil then return self~bool(.false); return self~bool(p[1] <= q[1] & p[2] <= q[2] & p[3] >= q[3] & p[4] >= q[4])
::method u_CGRectIsEmpty private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectIsEmpty"); return self~bool(l[1] == "INF" | l[2] == "INF" | l[3] = 0 | l[4] = 0)
::method u_CGRectIsNull private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectIsNull"); return self~bool(l[1] == "INF" | l[2] == "INF")
::method u_CGRectIsInfinite private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectIsInfinite"); return self~bool(l[3] > 1.79E308 & l[4] > 1.79E308)
::method flat private unguarded                            /* AppKit's rule: no area, no rectangle */
  use strict arg l
  return l[3] <= 0 | l[4] <= 0
::method u_NSIsEmptyRect private unguarded
  use strict arg a
  return self~bool(self~flat(self~sides(a[1], "NSIsEmptyRect")))
::method u_NSUnionRect private unguarded
  use strict arg a
  p = self~sides(a[1], "NSUnionRect"); q = self~sides(a[2], "NSUnionRect"); if self~flat(p) & self~flat(q) then return self~rectOfSides(.array~of(0, 0, 0, 0)); if self~flat(p) then return a[2]; if self~flat(q) then return a[1]; return self~rectBy(.array~of(min(p[1], q[1]), min(p[2], q[2]), max(p[1] + p[3], q[1] + q[3]), max(p[2] + p[4], q[2] + q[4])))
::method u_NSIntersectionRect private unguarded
  use strict arg a
  p = self~sides(a[1], "NSIntersectionRect"); q = self~sides(a[2], "NSIntersectionRect"); r = .array~of(max(p[1], q[1]), max(p[2], q[2]), min(p[1] + p[3], q[1] + q[3]), min(p[2] + p[4], q[2] + q[4])); if self~flat(p) | self~flat(q) | r[1] >= r[3] | r[2] >= r[4] then return self~rectOfSides(.array~of(0, 0, 0, 0)); return self~rectBy(r)
::method u_NSIntegralRect private unguarded
  use strict arg a
  p = self~sides(a[1], "NSIntegralRect"); if self~flat(p) then return self~rectOfSides(.array~of(0, 0, 0, 0)); return self~rectBy(.array~of(p[1]~floor, p[2]~floor, (p[1] + p[3])~ceiling, (p[2] + p[4])~ceiling))
::method u_NSContainsRect private unguarded
  use strict arg a
  p = self~sides(a[1], "NSContainsRect"); q = self~sides(a[2], "NSContainsRect"); return self~bool(\self~flat(q) & p[1] <= q[1] & p[2] <= q[2] & p[1] + p[3] >= q[1] + q[3] & p[2] + p[4] >= q[2] + q[4])
/* ---- zones: there is one, and it is NULL ---- */
::method lib private unguarded
  use strict arg w, a
  return self~callFn(.OcFn~new("LIBRARY", w), a)
::method u_NSZoneMalloc private unguarded
  use strict arg a
  return self~lib("malloc", a~section(2))
::method u_NSZoneCalloc private unguarded
  use strict arg a
  return self~lib("calloc", a~section(2))
::method u_NSZoneRealloc private unguarded
  use strict arg a
  return self~lib("realloc", a~section(2))
::method u_NSZoneFree private unguarded
  use strict arg a
  self~lib("free", a~section(2)); return self~void
::method u_NSDefaultMallocZone private unguarded
  use strict arg a
  return .OcV~new("@NSZone", .nil)
::method u_NSCreateZone private unguarded
  use strict arg a
  return .OcV~new("@NSZone", .nil)
::method u_NSZoneFromPointer private unguarded
  use strict arg a
  return .OcV~new("@NSZone", .nil)
::method u_NSRecycleZone private unguarded
  use strict arg a
  return self~void
::method u_NSSetZoneName private unguarded
  use strict arg a
  return self~void
::method u_NSZoneName private unguarded
  use strict arg a
  return .OcV~new("@NSString", self~strObj(""))
::method noExtra private unguarded
  use strict arg x, who
  if self~convert(x, "ulong") > 0 then self~refuse("NOT_HERE", who "with room for more bytes than the object has")
::method u_NSAllocateObject private unguarded
  use strict arg a
  self~noExtra(a[2], "NSAllocateObject"); if a[1]~v == .nil then return .OcV~new("@", .nil); return self~xc_nsobject_alloc(a[1]~v, .array~new)
::method u_NSDeallocateObject private unguarded
  use strict arg a
  return self~xi_nsobject_dealloc(a[1]~v, .array~new)
::method u_NSShouldRetainWithZone private unguarded
  use strict arg a
  return self~bool(.true)
::method u_NSCopyObject private unguarded                  /* the bytes, and no retain: whoever calls it sees to the ivars */
  use strict arg a
  o = a[1]~v; if \o~isA(.OcObject) then self~refuse("NULL_POINTER", "NSCopyObject is given nil"); self~noExtra(a[2], "NSCopyObject"); if o~data \== .nil then self~refuse("NOT_HERE", "NSCopyObject of a" o~cls~name || ": what Foundation keeps in it cannot be copied so")
  n = self~xc_nsobject_alloc(o~cls, .array~new); do k over o~ivars~allIndexes; c = o~ivars[k]; if k \== "isa" then self~bitsOver(c, n~v~ivars[k]); end; return n
::method bitsOver private unguarded
  use strict arg c, to
  if c~t~left(1) == "[" then do; do i = 1 to c~v~items; self~bitsOver(c~v[i], to~v[i]); end; return; end; if c~set then self~store(to, self~load(c))
::method figuresIn private unguarded                       /* the numbers of a text, 0 where there are none */
  use strict arg x, n
  s = self~text(x~v); if s == .nil then s = ""; l = .array~new; do i = 1 to n; l~append(0); end; s = s~translate(" ", s~translate("", "0123456789.-+eE")); do i = 1 to min(n, s~words); if s~word(i)~datatype("N") then l[i] = .OcFloat~round(s~word(i)); end; return l
::method u_NSRectFromString private unguarded
  use strict arg a
  return self~rectOfSides(self~figuresIn(a[1], 4))
::method u_CGRectFromString private unguarded
  use strict arg a
  return self~rectOfSides(self~figuresIn(a[1], 4))
::method pairFrom private unguarded
  use strict arg x, t
  l = self~figuresIn(x, 2); r = self~newStruct(t, .true); r~cells[r~order[1]]~v = l[1]; r~cells[r~order[2]]~v = l[2]; return .OcV~new(t, r)
::method u_NSPointFromString private unguarded
  use strict arg a
  return self~pairFrom(a[1], "{CGPoint}")
::method u_CGPointFromString private unguarded
  use strict arg a
  return self~pairFrom(a[1], "{CGPoint}")
::method u_NSSizeFromString private unguarded
  use strict arg a
  return self~pairFrom(a[1], "{CGSize}")
::method u_CGSizeFromString private unguarded
  use strict arg a
  return self~pairFrom(a[1], "{CGSize}")

/* ---- getopt as BSD has it: getopt stops at the first word that is no option, getopt_long puts such words last ---- */
::method opt private unguarded
  expose opt
  if \var("opt") then do; opt = .directory~new; do x over .array~of("cstr optarg", "int optind", "int opterr", "int optopt"); c = .OcCell~new(x~word(1), x~word(2)); self~zero(c); if wordpos(x~word(2), "optind opterr") > 0 then c~v = 1; opt[x~word(2)] = .array~of(c); end; opt["rest"] = 0; opt["sorted"] = .false; end; return opt
::method u___optarg private unguarded
  use strict arg a
  return .OcV~new("^cstr", .OcPtr~new(self~opt["optarg"], 1))
::method u___optind private unguarded
  use strict arg a
  return .OcV~new("^int", .OcPtr~new(self~opt["optind"], 1))
::method u___opterr private unguarded
  use strict arg a
  return .OcV~new("^int", .OcPtr~new(self~opt["opterr"], 1))
::method u___optopt private unguarded
  use strict arg a
  return .OcV~new("^int", .OcPtr~new(self~opt["optopt"], 1))
::method u_getopt private unguarded
  use strict arg a
  return self~intOf(self~optNext(a, .array~new, .nil, .false))
::method u_getopt_long private unguarded
  use strict arg a
  return self~intOf(self~optNext(a, self~longOpts(a[4]), a[5], .false))
::method u_getopt_long_only private unguarded
  use strict arg a
  return self~intOf(self~optNext(a, self~longOpts(a[4]), a[5], .true))
::method longOpts private unguarded                        /* name, has argument, flag, value of each */
  use strict arg p
  l = .array~new; if self~isNull(p) then return l; q = p~v
  do i = q~at; if i > q~cells~items then self~refuse("OUT_OF_BOUNDS", "getopt_long looks for the end of the list of long options, an entry of zeros, and there is none"); c = q~cells[i]~v~cells; n = self~load(c["name"]); if self~isNull(n) then leave; l~append(.array~of(self~txt(n), self~load(c["has_arg"])~v, self~load(c["flag"]), self~load(c["val"])~v)); end; return l
::method longFound private unguarded                       /* the entry, 0 for none, -1 for more than one */
  use strict arg l, n
  hit = 0; do i = 1 to l~items; if l[i][1] == n then return i; if l[i][1]~startsWith(n) then do; if hit > 0 then if l[hit][2] \= l[i][2] | l[hit][4] \= l[i][4] then hit = -1; else nop; else if hit = 0 then hit = i; end; end; return hit
::method optNext private unguarded
  use strict arg a, long, index, only
  o = self~opt; n = self~convert(a[1], "int"); q = a[2]~v; f = self~txt(a[3]); quiet = f~left(1) == ":" | self~load(o["opterr"][1])~v = 0; if "+-"~pos(f~left(1)) > 0 & f \== "" then f = f~substr(2)
  at = self~load(o["optind"][1])~v; if at = 0 then at = 1; if at = 1 & o["rest"] = 0 then o["sorted"] = .false; me = ""; if n > 0 then me = self~txt(self~load(q~cells[q~at])) || ": "
  self~setOne(o["optarg"][1], .nil); isLong = long~items > 0
  if isLong & \o["sorted"] & o["rest"] = 0 then do; o["sorted"] = .true; if a[3]~v~isA(.string) then nop; if self~txt(a[3])~left(1) \== "+" then self~optSort(q, n, at, f, long, only); end
  if o["rest"] = 0 then do
    if at >= n then do; self~setOne(o["optind"][1], at); return -1; end
    w = self~txt(self~load(q~cells[q~at + at])); if w == "--" then do; self~setOne(o["optind"][1], at + 1); return -1; end
    if w~left(1) \== "-" | w == "-" then do; self~setOne(o["optind"][1], at); return -1; end
    if isLong & (w~left(2) == "--" | (only & self~longFound(long, w~substr(2)~makeArray("=")[1]) > 0)) then do
      lead = 2 + (w~left(2) == "--"); at = at + 1; self~setOne(o["optind"][1], at); parse value w~substr(lead) with name "=" given; has = w~pos("=") > 0; i = self~longFound(long, name)
      if i < 1 then do; if \quiet then self~errorText(me || word("ambiguous unrecognized", i + 2) "option `" || w~left(lead - 1) || name || "'" || "0a"x); self~setOne(o["optopt"][1], 0); return 63; end; e = long[i]
      if e[2] = 0 & has then do; if \quiet then self~errorText(me || "option `--" || e[1] || "' doesn't allow an argument" || "0a"x); self~setOne(o["optopt"][1], e[4]); return 63; end
      if has then self~setOne(o["optarg"][1], self~onward(self~load(q~cells[q~at + at - 1]), w~pos("=") + 1)~v)
      else if e[2] = 1 then do; if at >= n then do; if \quiet then self~errorText(me || "option `--" || e[1] || "' requires an argument" || "0a"x); self~setOne(o["optopt"][1], e[4]); return word("58 63", 1 + (self~txt(a[3])~left(1) \== ":")); end; self~setOne(o["optarg"][1], self~load(q~cells[q~at + at])~v); self~setOne(o["optind"][1], at + 1); end
      if index \== .nil then if \self~isNull(index) then self~store(self~pointed(index), .OcV~new("int", i - 1)); if self~isNull(e[3]) then return e[4]; self~store(self~pointed(e[3]), .OcV~new("int", e[4])); return 0
    end
    o["rest"] = 2
  end
  cell = q~cells[q~at + at]; w = self~txt(self~load(cell)); c = w~subchar(o["rest"]); o["rest"] = o["rest"] + 1; p = f~pos(c); if c == ":" then p = 0; ended = o["rest"] > w~length
  if p = 0 then do; if ended then do; o["rest"] = 0; at = at + 1; end; self~setOne(o["optind"][1], at); self~setOne(o["optopt"][1], c~c2d); if \quiet then self~errorText(me || "illegal option --" c || "0a"x); return 63; end
  if f~substr(p + 1, 1) \== ":" then do; if ended then do; o["rest"] = 0; at = at + 1; end; self~setOne(o["optind"][1], at); return c~c2d; end
  if \ended then self~setOne(o["optarg"][1], self~onward(self~load(cell), o["rest"])~v)
  else if f~substr(p + 2, 1) == ":" then nop
  else do; at = at + 1; if at >= n then do; o["rest"] = 0; self~setOne(o["optind"][1], at); self~setOne(o["optopt"][1], c~c2d); if f~left(1) == ":" then return 58; if \quiet then self~errorText(me || "option requires an argument --" c || "0a"x); return 63; end; self~setOne(o["optarg"][1], self~load(q~cells[q~at + at])~v); end
  o["rest"] = 0; self~setOne(o["optind"][1], at + 1); return c~c2d
::method setOne private unguarded
  use strict arg c, v
  c~v = v; c~set = .true; self~markTouched(c)
::method optSort private unguarded
  use strict arg q, n, at, f, long, only
  first = .array~new; last = .array~new; i = at
  do while i < n
    x = self~load(q~cells[q~at + i]); w = self~txt(x); i = i + 1; if w == "--" then do; first~append(x); do i = i to n - 1; last~append(self~load(q~cells[q~at + i])); end; leave; end
    if w~left(1) \== "-" | w == "-" then do; last~append(x); iterate; end; first~append(x); more = .false
    if w~left(2) == "--" | (only & self~longFound(long, w~substr(2)~makeArray("=")[1]) > 0) then do; k = self~longFound(long, w~substr(2 + (w~left(2) == "--"))~makeArray("=")[1]); if k > 0 then more = long[k][2] = 1 & w~pos("=") = 0; end
    else do j = 2 to w~length; p = f~pos(w~subchar(j)); if p = 0 then iterate; if f~substr(p + 1, 1) == ":" then do; more = j = w~length & f~substr(p + 2, 1) \== ":"; leave; end; end
    if more & i < n then do; first~append(self~load(q~cells[q~at + i])); i = i + 1; end
  end
  first~appendAll(last); do i = 1 to first~items; c = q~cells[q~at + at + i - 1]; if self~load(c)~v \== first[i]~v then self~store(c, first[i]); end

::routine rxCalcSqrt50 private
  use strict arg x
  numeric digits 80; r = 1.7724538509055160273; do 5; r = (r + x / r) / 2; end; return r
::class OcHeld public                                      /* a condition or a lock of C: only its data */
::constant module_version "0.39"
::attribute data unguarded
::method init unguarded
  expose data
  data = .directory~new
