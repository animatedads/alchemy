/* IBM Open XL C for AIX 17.1.2, explicit -m64 selectable char scalar subset.
   Architecture: Tom Dyer. Code: Luna (ChatGPT).
   Reference: IBM Open XL C/C++ for AIX 17.1.2 User's Guide, chapter 8,
   tables 15-20, pp. 103-109. No compiler is invoked. Not a native AIX ABI:
   integer/pointer representations and basic LP64 layout only. */
::requires "CInterpreter.cls"
::class CDialectAix public subclass CDialect
::method init
  expose settings
  use strict arg given=.nil
  settings=.directory~new
  settings["STD"]="c17"; settings["MODE"]="64"; settings["CHAR"]="signed"
  settings["CPU"]="pwr8"; settings["HOSTED"]="1"; settings["PTF"]="0"
  if given\==.nil then do
    if \given~isA(.directory) then raise syntax 93.900 additional("DIALECT: AIX options directory required")
    do k over given~allIndexes
      if \settings~hasIndex(k) then raise syntax 93.900 additional("DIALECT: unsupported AIX option" k)
      if \given[k]~isA(.string) then raise syntax 93.900 additional("DIALECT: AIX scalar option required" k)
      settings[k]=given[k]
    end
  end
  if settings["MODE"]\=="64" then raise syntax 93.900 additional("ABI_UNSUPPORTED: AIX requires explicit 64-bit mode for this subset")
  if wordpos(settings["CHAR"],"signed unsigned")==0 then raise syntax 93.900 additional("DIALECT: invalid AIX plain char setting")
  if wordpos(settings["STD"],"c90 c99 c11 c17")=0 then raise syntax 93.900 additional("DIALECT: AIX unsupported standard")
  if wordpos(settings["CPU"],"pwr7 pwr8 pwr9 pwr10")=0 then raise syntax 93.900 additional("DIALECT: AIX CPU")
  if settings["HOSTED"]\=="1" then raise syntax 93.900 additional("DIALECT: AIX hosted subset only")
  if length(settings["PTF"])>3 | verify(settings["PTF"],"0123456789")\=0 | settings["PTF"]=="" then raise syntax 93.900 additional("DIALECT: AIX PTF must be decimal")
  settings["PTF"]=settings["PTF"]+0
  self~init:super(settings["STD"])
::method name
  return "aix-openxl"
::method abi
  return "aix-power64-integer"
::method byteOrder
  return "big"
::method plainCharType
  expose settings
  if settings["CHAR"]=="unsigned" then return "uplainchar"
  return "char"
::method options
  expose settings
  return settings~copy
::method predefined
  expose settings
  t=self~predefined:super
  do k over "_BIG_ENDIAN __BIG_ENDIAN__ __THW_BIG_ENDIAN__ __HOS_AIX__ __TOS_AIX__ __powerpc __powerpc__ __PPC __PPC__ __THW_PPC__ __unix __unix__ __64BIT__ __clang__ __llvm__ __open_xl__ _LONG_LONG _ARCH_PPC _ARCH_PPC64 _ARCH_PPCGR _ARCH_PPCSQ _ARCH_PWR4 _ARCH_PWR5 _ARCH_PWR5X _ARCH_PWR6 _ARCH_PWR7"~makeArray(" ")
    t[k]="1"
  end
  if wordpos(settings["CPU"],"pwr8 pwr9 pwr10")>0 then t["_ARCH_PWR8"]="1"
  if wordpos(settings["CPU"],"pwr9 pwr10")>0 then t["_ARCH_PWR9"]="1"
  if settings["CPU"]=="pwr10" then t["_ARCH_PWR10"]="1"
  t["__open_xl_version__"]="17"; t["__open_xl_release__"]="1"; t["__open_xl_modification__"]="2"
  t["__open_xl_ptf_fix_level__"]=settings["PTF"]; t["__open_xl_vrm__"]="0x11010200U"
  t["__clang_major__"]="17"; t["__clang_minor__"]="0"; t["__clang_patchlevel__"]="0"
  t["__VERSION__"]='"IBM Open XL C/C++ for AIX 17.1.2 (5765-J18; 5725-C72), Clang 17.0.0"'
  if settings["CHAR"]=="unsigned" then t["__CHAR_UNSIGNED__"]="1"
  t["__SIZE_TYPE__"]="unsigned long"; t["__STDC_HOSTED__"]="1"
  if settings["STD"]=="c11" then do
    t["__STDC_NO_ATOMICS__"]="1"; t["__STDC_NO_THREADS__"]="1"
  end
  return t
