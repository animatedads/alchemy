/* GNU C flavour on x86-64 Linux. Architecture: Tom Dyer. Implementation: Claude (Fable 5.2), v0.36.
   The default flavour refuses what ISO C does not define. This flavour is asked for by name and takes the
   extensions of GCC that are listed in extensionNames. Each one is a feature the parser or the engine asks
   for by name (dialect~extension(name)), so another flavour can take a different set by subclassing.
   Source: Using the GNU Compiler Collection (GCC 13), chapter 6 "Extensions to the C Language Family". */
::requires "CInterpreter.cls"
::class CDialectGnu public subclass CDialect
::method init
  expose off
  use strict arg standard="c17", without=""
  self~init:super(standard)
  off=without
  do name over without~makearray(" ")
    if wordpos(name,self~extensionNames)==0 then raise syntax 93.900 additional("DIALECT: unknown GNU extension" name)
  end
::method name
  return "gnu"
::method extensionNames
  return "attribute forward-enum statement-expression builtin-expect void-conditional packed-struct empty-struct function-pointer-void flexible-array zero-length-array range-designator posix-library"
::method extension
  expose off
  use strict arg name
  return wordpos(name,self~extensionNames)>0 & wordpos(name,off)==0
::method options
  expose off
  d=.directory~new; d["WITHOUT"]=off
  return d
::method predefined
  t=self~predefined:super
  t["__LP64__"]="1"; t["_LP64"]="1"
  t["__GNUC__"]="13"; t["__GNUC_MINOR__"]="3"; t["__x86_64__"]="1"; t["__linux__"]="1"; t["_GNU_SOURCE"]="1"
  return t
