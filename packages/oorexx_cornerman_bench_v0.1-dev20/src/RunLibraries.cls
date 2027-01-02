/* RunLibraries.cls - the libraries of a run, in the µMI.  Joined to the interpreter's text when a run needs them.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 December 2026.  Core: Luna / ChatGPT; OpenSSL connector: Claude (Fable 5.2). */
::routine benchLibraryProvider              /* q, name of the library -> package with its contract, provider */
  use arg q,name
  if name\=="openssl" then raise syntax 93.900 additional("no library" name)
  here=.context~package
  crypto=.Package~new("crypto.cls",here~resource("BENCHCRYPTO"))
  kit=.Package~new("openssl",here~resource("BENCHOPENSSL"),here)
  kit~addPackage(crypto); here~addPackage(crypto)      /* the C++ interpreter hashes for its own journal */
  return .array~of(kit,.BenchProvider~new(kit~findClass("OpenSslModelledProvider")~new,q["faults"]))
/* The provider of the connector, and the fault bad_answer: the answer to call n of a function has its first bit changed. */
::class BenchProvider subclass LibraryProvider
::method init
  expose inner faults counts
  use strict arg inner,faultList
  faults=.array~new; do f over faultList; if f[2]=="bad_answer" then faults~append(f); end
  self~init:super(inner~id,inner~kind,inner~abi)
  self~fresh
::method fresh
  expose counts
  counts=.directory~new
::method invoke
  expose inner faults counts
  use strict arg name,values
  n=1; if counts[name]\==.nil then n=counts[name]+1
  counts[name]=n
  r=inner~invoke(name,values)
  do f over faults
    if f[3]\==name | f[4]\=n then iterate
    out=.directory~new
    do k over r~outputs~allIndexes; b=r~outputs[k]; out[k]=bitxor(b~left(1),"80"x)||b~substr(2); end
    r=.ConnectorResult~new(r~returnValue,out)
  end
  return r
/* rows of the recording: every call that crossed the border, in its order */
::routine benchLibraryRows
  use arg journal,out
  numeric digits 45
  counts=.directory~new
  do e over journal
    f=e["function"]; n=1; if counts[f]\==.nil then n=counts[f]+1
    counts[f]=n; site=e["site"]
    in=benchLibraryBytes(e["inputs"],"BYTES_IN"); made=benchLibraryBytes(e["outputs"],"BYTES_OUT"); abi=e["guestAbi"]; if abi~isA(.directory) then abi=abi["name"]
    out~append("A" f n site["step"] site["line"]||"0a"x)
    out~append("C" site["step"] site["line"] e["library"] f n e["providerKind"] benchText(abi) e["status"] in~length benchText(in~left(min(256,in~length))) made~length benchText(made~left(min(256,made~length)))||"0a"x)
  end
::routine benchLibraryBytes
  use arg entries,kind
  t=""
  if entries~isA(.array) then do x over entries; if x["kind"]==kind then t=t||x["data"]; end
  return t
