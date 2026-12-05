/* LearnerKit.cls - shared plumbing for the performance_slam Learner.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * HostCommand   runs a command line, keeps rc/stdout/stderr as objects
 * LearnerFiles  JSON in/out (ooRexx json.cls), directories, existence
 * LearnerHasher SHA-256 provenance: the estate crypto package (Foreign
 *               Runtime when installed) when cryptoHome is configured;
 *               otherwise coreutils sha256sum, and the log says so.
 * LearnerPy     the Python side, through Josep Maria Blasco's python.cls
 *               (the estate's ooRexx/Python bridge).  No Python source.
 */

::class HostCommand public
::attribute command get
::attribute rc get
::attribute out get
::attribute err get

::method init
  expose command rc out err
  use strict arg command
  rc = -1
  out = .array~new
  err = .array~new

::method run
  expose command rc out err
  out = .array~new
  err = .array~new
  /* a failing command is an outcome to report, not a trace line */
  trace off
  address system command with output using (out) error using (err)
  rc = RC
  return self

::method ok
  expose rc
  return rc = 0

::method lastErr
  expose err
  if err~items = 0 then return ""
  return err[err~items]

::method runLine class
  use strict arg command
  return self~new(command)~run

::method quote class
  /* single-quote for the shell: a'b -> 'a'\''b' */
  use strict arg text
  return "'" || text~changeStr("'", "'\''") || "'"

::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"


::class LearnerFiles public

::method readJson class
  use strict arg path
  if \self~exists(path) then raise syntax 88.900 array("JSON file not found:" path)
  return .json~fromJsonFile(path)

::method writeJson class
  use strict arg path, object
  where = self~foreignPath(object, "$")
  if where \== "" then raise syntax 88.900 array("a Python object (not a scalar) would be written to" path "at" where "- convert it with LearnerPy~toArray")
  tmp = path || ".tmp"
  .json~toJsonFile(tmp, object)
  /* rename into place so a reader never sees half a file (mv -f is an
     atomic rename on one filesystem; SysFileMove will not replace) */
  mv = .HostCommand~runLine("mv -f" .HostCommand~quote(tmp) .HostCommand~quote(path))
  if \mv~ok then raise syntax 88.900 array("could not write" path mv~lastErr)
  return path

/* Python scalars (int, float, bool, str and numpy's) inside a Rexx
 * structure become Rexx values in place (NaN/inf -> .nil); the path of
 * the first non-scalar Python object is returned, or "" when none. */
::method foreignPath class
  use strict arg o, here
  if o == .nil then return ""
  if o~isA(.Directory) then do
    do k over o~allIndexes
      v = o[k]
      if v \== .nil then if v~isA(.PyObject) then do
        r = self~scalar(v)
        if r == .false then return here || "." || k
        o[k] = r~value
        iterate
      end
      w = self~foreignPath(v, here || "." || k)
      if w \== "" then return w
    end
    return ""
  end
  if o~isA(.Array) then do
    last = o~last
    if last == .nil then return ""
    do i = 1 to last
      v = o[i]
      if v \== .nil then if v~isA(.PyObject) then do
        r = self~scalar(v)
        if r == .false then return here || "[" || i || "]"
        o[i] = r~value
        iterate
      end
      w = self~foreignPath(v, here || "[" || i || "]")
      if w \== "" then return w
    end
    return ""
  end
  if o~isA(.PyObject) then return here
  return ""

/* .false, or a box (a one-item Directory under "VALUE") with the value */
::method scalar class
  use strict arg v
  np = .LearnerPy~np
  if .py~isinstance(v, .py~tuple(.array~of(.py~eval("int"), .py~eval("float"), .py~eval("bool"), .py~eval("str"), np~generic))) then do
    if np~ndim(v) \= 0 then return .false
    box = .directory~new
    text = .py~str(v)
    if "nan inf -inf"~wordPos(text~lower) > 0 then box["VALUE"] = .nil
    else if text == "True" then box["VALUE"] = 1
    else if text == "False" then box["VALUE"] = 0
    else box["VALUE"] = text
    return box
  end
  return .false

::method exists class
  use strict arg path
  return SysFileExists(path)

::method isDir class
  use strict arg path
  return SysIsFileDirectory(path)

::method mkdirs class
  use strict arg path
  if SysIsFileDirectory(path) then return path
  cmd = .HostCommand~runLine("mkdir -p" .HostCommand~quote(path))
  if \cmd~ok then raise syntax 88.900 array("mkdir failed:" path cmd~lastErr)
  return path

::method remove class
  use strict arg path
  if SysFileExists(path) then call SysFileDelete path
  return .true

/* delete a folder and everything in it, only inside the folder named */
::method removeTree class
  use strict arg path, under
  under = under~strip("T", "/")
  if path~left(under~length + 1) \== under || "/" | path~pos("/../") > 0 then raise syntax 88.900 array("refusing to delete" path "- not inside" under)
  if \SysIsFileDirectory(path) then return .false
  r = .HostCommand~runLine("rm -rf --" .HostCommand~quote(path))
  if \r~ok then raise syntax 88.900 array("rm failed:" path r~lastErr)
  return .true

::method size class
  use strict arg path
  return .stream~new(path)~query("size")

::method join class
  use strict arg a, b
  if a~right(1) == "/" then return a || b
  return a || "/" || b

::method module_version class
  return "0.2.1"
::method module_lastChanged class
  return "2026-12-05"
::method module_version
  return "0.2.1"
::method module_lastChanged
  return "2026-12-05"


::class LearnerHasher public

::method setup class
  expose cryptoHome sha256Class method
  use strict arg cryptoHomeValue = ""
  cryptoHome = cryptoHomeValue
  sha256Class = .nil
  method = "coreutils sha256sum"
  if cryptoHome == "" then return method
  signal on syntax name noCrypto
  pkg = .context~package~loadPackage(.LearnerFiles~join(cryptoHome, "src/CryptoForeignRuntimeProvider.cls"))
  installer = pkg~findClass("CryptoForeignRuntimeInstaller")
  sha256Class = pkg~findClass("SHA256")
  method = "estate crypto SHA256 (native ooRexx)"
  if installer \== .nil then do
    signal on syntax name noForeign
    if installer~install then method = "estate crypto SHA256 (Foreign Runtime)"
  end
  return method
noForeign:
  say "LearnerHasher: Foreign Runtime install failed rc=" || rc "line" sigl condition("C") condition("D")
  return method
noCrypto:
  say "LearnerHasher: estate crypto not loaded rc=" || rc "line" sigl condition("C") condition("D")
  sha256Class = .nil
  method = "coreutils sha256sum (estate crypto failed to load)"
  return method

::method method class
  expose method
  if var("method") = 0 then return self~setup
  return method

::method fileSha256 class
  expose sha256Class
  use strict arg path
  if var("sha256Class") = 0 then ignore = self~setup
  if sha256Class \== .nil then do
    s = .stream~new(path)
    s~open("read")
    content = s~charin(1, s~chars)
    s~close
    return sha256Class~new(content)~digest~lower
  end
  cmd = .HostCommand~runLine("sha256sum" .HostCommand~quote(path))
  if \cmd~ok then raise syntax 88.900 array("sha256sum failed:" path cmd~lastErr)
  return cmd~out[1]~word(1)

::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"


/* One place that imports Python modules through python.cls, so a
 * missing module is reported once, by name, with the interpreter used. */
::class LearnerPy public

::method module class
  expose cache
  use strict arg name
  if var("cache") = 0 then cache = .directory~new
  if cache~hasIndex(name) then return cache[name]
  m = .py~import(name)
  cache[name] = m
  return m

::method np class
  return self~module("numpy")

::method kw class
  /* .py~kw passes its arguments through as keyword/value pairs */
  return .py~sendWith("kw", arg(1, "A"))

/* A Rexx number from a Python/numpy scalar or a Rexx number.  (.py~int
 * and .py~float BOX a value as a Python object; they do not convert.)
 * NaN comes back as the string "nan": test with datatype(x, "N"). */
::method num class
  use strict arg x
  if x == .nil then return .nil
  if x~isA(.PyObject) then return x~item
  return x

/* numpy array -> Rexx Array (nested for 2-D and up), numbers rounded,
 * NaN and infinities as .nil so the JSON stays valid. */
::method toArray class
  use strict arg nd, digits = 4
  np = self~np
  return self~listToArray(np~round(np~asarray(nd, .py~kw("dtype", np~float64)), digits)~tolist)

::method listToArray class
  use strict arg pyList
  out = .array~new
  do x over pyList
    if x == .nil then out~append(.nil)
    else if x~isA(.PyObject) then out~append(self~listToArray(x))
    else if datatype(x, "N") then out~append(x)
    else if "nan inf -inf infinity -infinity"~wordPos(x~lower) > 0 then out~append(.nil)
    else out~append(x)
  end
  return out

/* Rexx Array of numbers or strings -> Python list */
::method pyList class
  use strict arg rexxArray
  l = .py~list(.py~range(0))
  do x over rexxArray
    l~append(x)
  end
  return l

::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"

::requires "json.cls"
::requires "python.cls"
