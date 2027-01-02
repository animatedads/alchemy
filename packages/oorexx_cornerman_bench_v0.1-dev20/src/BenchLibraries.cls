/* BenchLibraries.cls - the libraries that a program may call, and on which platform it runs.
 * Architecture: Tom Dyer (independently selectable library connectors, shared by C, C++ and Objective-C; host-only registry).
 * Connector core and C adapter: Luna / ChatGPT.  OpenSSL contract and C++ adapter: Claude (Fable 5.2).
 * This registry: Claude (Opus 5.6), 27 December 2026.
 *
 * What is not in this file cannot be asked for.  A caller names a library by a word; which files, contract and provider that
 * word stands for is written here and nowhere else.  The operator's line bench.libraries= says which of them this MI offers.
 * The provider goes along with the run into the µMI.  No native library is loaded here or there.                       */
::requires "BenchCore.cls"

::class BenchLibraries public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-27"
::constant ALL "openssl"
/* a word -> what engines tells of it */
::method about class
  use strict arg name
  if name\=="openssl" then call benchRefuse "PLUGIN_UNAVAILABLE","bench.libraries: no library" name
  d=.directory~new
  d["library"]="openssl"; d["contract"]="openssl 0.1"; d["provider"]="MODELLED"
  d["functions"]=.array~of("SHA256","SHA512","MD5"); d["headers"]=.array~of("openssl/sha.h","openssl/md5.h","openssl/evp.h")
  d["note"]="Digests in one call. They are computed by the estate's crypto package, not by OpenSSL. No SHA1, no Init, Update and Final."
  return d
::method functions class                   /* of some libraries, as words */
  use strict arg names
  t=""
  do n over names~space~makearray(" "); t=t self~about(n)["functions"]~makestring("L"," "); end
  return t~strip
/* text for a guest: the files of the core are joined to the engine's; what needs a package of its own goes along as a resource */
::method guestText class
  use strict arg names,adapter,forC
  if names=="" then return ""
  t=benchGuestText(.array~of("RexxmasConnector.cls",adapter,"RunLibraries.cls"))
  if forC then t=t||benchGuestText(.array~of("RunLibrariesC.cls"))
  extra=.array~of("RexxmasOpenSslConnector.cls")
  if forC then extra~append("COpenSslLibrary.cls")
  t=t||"::resource BENCHCRYPTO end '::BENCHEND'"||"0a"x||self~whole("crypto.cls")||"::BENCHEND"||"0a"x
  return t||"::resource BENCHOPENSSL end '::BENCHEND'"||"0a"x||benchGuestText(extra)||"::BENCHEND"||"0a"x
::constant SINE "::routine sin; use arg x; numeric digits 60; t=x; s=x; do k=2 by 2 until abs(t)<1e-40; t=-t*x*x/(k*(k+1)); s=s+t; end; return s"
::method whole class private               /* with its own ::options; a guest has no files and no rxmath */
  use strict arg file
  path=SysSearchPath("REXX_PATH",file)
  if path=="" then call benchRefuse "PLUGIN_UNAVAILABLE","this bench was installed without" file
  s=.stream~new(path)
  if s~open("read")\=="READY:" then call benchRefuse "PLUGIN_UNAVAILABLE","cannot read" file
  t=s~charin(1,s~chars)~changestr("0d"x,""); s~close
  out=.mutablebuffer~new
  do l over t~makearray("0a"x)
    w=l~space~lower
    if w~word(1)=="::requires" then iterate
    if w~pos('external "library rxmath rxcalcsin"')>0 then l=self~SINE      /* MD5 makes its table of constants with it */
    out~append(l,"0a"x)
  end
  return out~string

/* An engine as a place sees it when a run needs libraries: another text under another name, the same routine. */
::class BenchKit public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-27"
::attribute id get
::attribute entry get
::attribute guestText get
::attribute heap get
::attribute room get
::method init
  expose id entry guestText heap room
  use strict arg engine,names,more
  id=engine~id"+"names~translate("+"," "); entry=engine~entry; guestText=engine~guestText||more; heap=engine~heap; room=engine~room

::class BenchPlatforms public              /* word, what it is.  An engine says which it has, and may say more */
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-27"
::constant ALL "linux ibmi aix64 aix32"
