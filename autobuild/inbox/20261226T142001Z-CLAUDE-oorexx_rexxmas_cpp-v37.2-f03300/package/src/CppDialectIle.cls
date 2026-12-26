/* CppDialectIle.cls - the ILE C++ compiler of IBM i as a flavour of the Rexxmas C++ interpreter.
   Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
   Use:   engine = .CppEngine~new; engine~dialect = .CppDialectIle~new(options); engine~run(source, input)
   options: .nil, or a directory of compiler options, name -> value, as on CRTCPPMOD: LANGLVL (*ANSI *EXTENDED *EXTENDED0X), DFTCHAR (*SIGNED *UNSIGNED),
            RTTI (*NO *ALL *CAST *TYPE, the RTTI words of OPTION), OPTIMIZE (10 20 30 40), TGTVRM (750 for V7R5M0), IBMCPP, SYSIFCOPT (*IFSIO *IFS64IO *NOIFSIO),
            TERASPACE (*YES *NO), STGMDL, DTAMDL (*P128 *LLP64), RTBND (*DEFAULT *LLP64), LOCALETYPE (*LOCALE *LOCALEUCS2 *LOCALEUTF *CLD), CPLUSPLUS.
   What this flavour changes: the macros that are defined before the first line (IBM i reference, "ILE C/C++ Predefined Macros"), and the
   GCC atomic memory access built-in functions (feature set "sync").
   What is modelled: plain char without a sign, as DFTCHAR(*UNSIGNED) has it and as the compiler has it where nothing is given
   (DFTCHAR(*SIGNED) gives it a sign); the bytes of a number most significant byte first (IBM i is big-endian).
   Fail closed: the flavour is the subset TERASPACE(*YES *TSIFC) STGMDL(*TERASPACE) DTAMDL(*LLP64), where pointers have 8 bytes; that is
   what it has where no option is given, although the compiler itself has DTAMDL(*P128), which is refused when the flavour is made.
   long double is refused (64 bits in ILE).  EBCDIC is not modelled: characters have their ASCII numbers. */
::requires "CppInterpreter.cls"

::class CppDialectIle public subclass CppDialect inherit CppSyncBuiltins
::constant module_version "37.2"
::constant module_lastChanged "2026-12-26"
::method init                              /* fail closed: what the engine cannot do the ILE way is refused here, not answered the Linux way */
  numeric digits 40
  use strict arg options = .nil
  self~init:super(options)
  if wordpos(self~option("DFTCHAR", "UNSIGNED"), "SIGNED UNSIGNED") = 0 then self~refuse("DFTCHAR(*" || self~option("DFTCHAR", "") || ")")
  if self~option("DTAMDL", "LLP64") \== "LLP64" then self~refuse("DTAMDL(*P128), pointers of 16 bytes: only DTAMDL(*LLP64) is modelled")
::method optionNames
  numeric digits 40
  return "CPLUSPLUS DFTCHAR DTAMDL IBMCPP LANGLVL LOCALETYPE OPTIMIZE RTBND RTTI STGMDL SYSIFCOPT TERASPACE TGTVRM"
::method name
  numeric digits 40
  return "ile"
::method abi
  numeric digits 40
  return "ibmi-llp64-integer"
::method byteOrder
  numeric digits 40
  return "big"
::method plainCharSigned
  numeric digits 40
  return self~option("DFTCHAR", "UNSIGNED") == "SIGNED"
::method longDoubleBits
  numeric digits 40
  return 64
::method featureSets
  numeric digits 40
  return "sync"
::method builtin
  numeric digits 40
  use strict arg engine, name, args, scope, thisObject
  return self~syncBuiltin(engine, name, args, scope, thisObject)
::method predefined                        /* only what ILE C++ defines, for the compiler options in force */
  numeric digits 40
  o = .directory~new
  o["LANGLVL"] = self~option("LANGLVL", "EXTENDED")
  o["DFTCHAR"] = self~option("DFTCHAR", "UNSIGNED")
  o["RTTI"] = self~option("RTTI", "NO")
  o["OPTIMIZE"] = self~option("OPTIMIZE", "10")
  o["TGTVRM"] = self~option("TGTVRM", "750")
  o["IBMCPP"] = self~option("IBMCPP", "1310")
  o["SYSIFCOPT"] = self~option("SYSIFCOPT", "IFS64IO")
  o["TERASPACE"] = self~option("TERASPACE", "YES")
  o["STGMDL"] = self~option("STGMDL", "TERASPACE")
  o["DTAMDL"] = self~option("DTAMDL", "LLP64")
  o["RTBND"] = self~option("RTBND", "DEFAULT")
  o["LOCALETYPE"] = self~option("LOCALETYPE", "LOCALE")
  o["CPLUSPLUS"] = self~option("CPLUSPLUS", "199711L")
  on = "__BOOL__ __DIGRAPHS__ __HHW_AS400__ __HOS_OS400__ __IBM__ALIGN __IBM_INCLUDE_NEXT __LONGDOUBLE64 __OS400__ __THW_AS400__ __TOS_OS400__ __wchar_t __STDC_HOSTED__"
  level = o["LANGLVL"]
  if level == "ANSI" then on = on "__ANSI__ __cplusplus98__interface__"
  if level == "EXTENDED" | level == "EXTENDED0X" then on = on "__EXTENDED__ __C99_COMPOUND_LITERAL __C99__FUNC__ __C99_HEX_FLOAT_CONST __C99_MACRO_WITH_VA_ARGS __C99_PRAGMA_OPERATOR __C99_RESTRICT __C99_VARIABLE_LENGTH_ARRAY" ,
    "__IBM_ATTRIBUTES __IBM_COMPUTED_GOTO __IBM_DFP__ __IBM_EXTENSION_KEYWORD __IBM_LABEL_VALUE __IBM_LOCAL_LABEL __IBM_MACRO_WITH_VA_ARGS __IBM_TYPEOF__ __IBMCPP_EXTERN_TEMPLATE _LONG_LONG"
  if level == "EXTENDED0X" then on = on "__C99_MAX_LINE_NUMBER __C99_MIXED_STRING_CONCAT __IBMCPP_AUTO_TYPEDEDUCTION __IBMCPP_CONSTEXPR __IBMCPP_C99_PREPROCESSOR __IBMCPP_DECLTYPE __IBMCPP_DEFAULTED_AND_DELETED_FUNCTIONS" ,
    "__IBMCPP_DELEGATING_CTORS __IBMCPP_EXPLICIT_CONVERSION_OPERATORS __IBMCPP_EXTENDED_FRIEND __IBMCPP_INLINE_NAMESPACE __IBMCPP_NULLPTR __IBMCPP_REFERENCE_COLLAPSING __IBMCPP_RIGHT_ANGLE_BRACKET __IBMCPP_RVALUE_REFERENCES" ,
    "__IBMCPP_SCOPED_ENUM __IBMCPP_STATIC_ASSERT __IBMCPP_VARIADIC_TEMPLATES"
  if o["DFTCHAR"] == "SIGNED" then on = on "_CHAR_SIGNED __CHAR_SIGNED__"; else on = on "_CHAR_UNSIGNED __CHAR_UNSIGNED__"
  if o["SYSIFCOPT"] == "IFSIO" | o["SYSIFCOPT"] == "IFS64IO" then on = on "__IFS_IO__"
  if o["SYSIFCOPT"] == "IFS64IO" then on = on "__IFS64_IO__"
  if o["DTAMDL"] == "LLP64" then on = on "__LLP64_IFC__"
  if o["RTBND"] == "LLP64" then on = on "__LLP64_RTBND__"
  if o["TERASPACE"] == "YES" then on = on "__TERASPACE__"
  if o["TERASPACE"] == "YES", o["STGMDL"] == "TERASPACE", o["DTAMDL"] == "LLP64", o["RTBND"] == "LLP64" then on = on "__ASYNC_SIG__"
  select
    when o["RTTI"] == "NO" then on = on "__NO_RTTI__"
    when o["RTTI"] == "ALL" then on = on "__RTTI_DYNAMIC_CAST__ __RTTI_TYPE_INFO__"
    when o["RTTI"] == "CAST" then on = on "__RTTI_DYNAMIC_CAST__"
    when o["RTTI"] == "TYPE" then on = on "__RTTI_TYPE_INFO__"
    otherwise nop
  end
  if wordpos(o["LOCALETYPE"], "LOCALE LOCALEUCS2 LOCALEUTF") > 0 then on = on "__POSIX_LOCALE__"
  if o["LOCALETYPE"] == "LOCALEUCS2" then on = on "__UCS2__"
  if o["LOCALETYPE"] == "LOCALEUTF" then on = on "__UTF32__"
  made = .directory~new
  do name over on~makeArray(" "); made[name] = 1; end
  if wordpos(o["OPTIMIZE"], "20 30 40") > 0 then made["__OPTIMIZE__"] = o["OPTIMIZE"] % 10
  made["__IBMCPP__"] = o["IBMCPP"]; made["__OS400_TGTVRM__"] = o["TGTVRM"]
  made["__cplusplus"] = o["CPLUSPLUS"]; made["__BASE_FILE__"] = '"main.cpp"'
  return made
