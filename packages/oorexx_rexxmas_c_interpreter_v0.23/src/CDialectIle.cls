/* IBM ILE C flavour. Architecture: Tom Dyer. Implementation: ChatGPT.
   Macro compatibility on the existing Linux LP64 execution ABI.
   An actual IBM i target is deliberately not represented as Linux.
   Source: IBM ILE C/C++ Compiler Reference, predefined macro chapter;
   IBM i 7.5 Programmer's Guide, pp. 396-401, pointer/storage models. */
::requires "CInterpreter.cls"
::class CDialectIle public subclass CDialect
::method init
  expose settings
  use strict arg settingsIn=.nil
  settings=.directory~new
  settings["LANGLVL"]="EXTENDED"; settings["DFTCHAR"]="UNSIGNED"
  settings["TGTVRM"]="750"; settings["IBMC"]="750"
  settings["SYSIFCOPT"]="IFS64IO"; settings["TERASPACE"]="NO"
  if settingsIn\==.nil then do
    if \settingsIn~isA(.directory) then raise syntax 93.900 additional("DIALECT: ILE options must be a directory")
    do k over settingsIn~allIndexes
      if \settings~hasIndex(k) then raise syntax 93.900 additional("DIALECT: unsupported ILE option" k)
      if \settingsIn[k]~isA(.string) then raise syntax 93.900 additional("DIALECT: ILE option must be scalar" k)
      settings[k]=strip(settingsIn[k],"L","*")
    end
  end
  if wordpos(settings["LANGLVL"],"ANSI EXTENDED")==0 then raise syntax 93.900 additional("DIALECT: ILE LANGLVL")
  if wordpos(settings["DFTCHAR"],"SIGNED UNSIGNED")==0 then raise syntax 93.900 additional("DIALECT: ILE DFTCHAR")
  if wordpos(settings["SYSIFCOPT"],"IFSIO IFS64IO NOIFSIO")==0 then raise syntax 93.900 additional("DIALECT: ILE SYSIFCOPT")
  if wordpos(settings["TERASPACE"],"NO YES")==0 then raise syntax 93.900 additional("DIALECT: ILE TERASPACE")
  do k over .array~of("TGTVRM","IBMC")
    if length(settings[k])\=3 | verify(settings[k],"0123456789")\=0 then raise syntax 93.900 additional("DIALECT: ILE version requires three decimal digits" k)
    if left(settings[k],1)=="0" then raise syntax 93.900 additional("DIALECT: ILE version must not start with zero" k)
  end
  if settings["LANGLVL"]=="ANSI" then self~init:super("c95")
  else self~init:super("c99")
::method name
  return "ile"
::method options
  expose settings
  return settings~copy
::method plainCharType
  expose settings
  if settings["DFTCHAR"]=="UNSIGNED" then return "uplainchar"
  return "char"
::method predefined
  expose settings
  t=.table~new
  t["__ILEC400__"]="1"; t["__OS400__"]="1"
  t["__IBMC__"]=settings["IBMC"]
  t["__ILEC400_TGTVRM__"]=settings["TGTVRM"]
  t["__OS400_TGTVRM__"]=settings["TGTVRM"]
  t["__TOS_OS400__"]="1"; t["__THW_AS400__"]="1"
  if settings["LANGLVL"]=="ANSI" then do
    t["__ANSI__"]="1"; t["__STDC__"]="1"; t["__STDC_VERSION__"]="199409L"
  end
  else do
    t["__EXTENDED__"]="1"; t["__C99_CPLUSCMT"]="1"
  end
  if settings["DFTCHAR"]=="SIGNED" then t["__CHAR_SIGNED__"]="1"
  else t["__CHAR_UNSIGNED__"]="1"
  if settings["SYSIFCOPT"]\=="NOIFSIO" then t["__IFS_IO__"]="1"
  if settings["SYSIFCOPT"]=="IFS64IO" then t["__IFS64_IO__"]="1"
  if settings["TERASPACE"]=="YES" then t["__TERASPACE__"]="1"
  return t
