/* CppDialectOpenXlAix.cls - IBM Open XL C/C++ for AIX 17.1.2 (Clang 17) as a flavour of the Rexxmas C++ interpreter.
   Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
   Use:   engine = .CppEngine~new; engine~dialect = .CppDialectOpenXlAix~new(options); engine~run(source, input)
   options: .nil, or a directory, name -> value: BITS (64), MCPU (pwr7 pwr8 pwr9 pwr10; pwr8 where nothing is given), STD (the value of __cplusplus, 201703L where
            nothing is given), CHAR (SIGNED or UNSIGNED), EXCEPTIONS (YES NO), RTTI (YES NO), OPTIMIZE (0, 2, 3, S, Z), ALTIVEC (YES NO),
            LONGDOUBLE64 (YES NO), VERSION, RELEASE, MODIFICATION, FIXLEVEL, CLANG (17.0.0).
   The macros are those of the User's Guide, chapter 8, "Compiler predefined macros" (tables 15 to 20).  The built-in functions are the
   feature sets "sync" (the GCC atomic memory access functions, that Clang has) and "power" (the XL names of chapter 9 that only count
   and multiply: __cntlz4, __cntlz8, __popcnt4, __popcnt8, __poppar4, __poppar8, __abs, __labs, __llabs, __mulhw, __mulhwu, __mulhd, __mulhdu).
   What is modelled: the bytes of a number are most significant byte first (AIX on Power is big-endian); plain char has a sign or not,
   by CHAR. Where nothing is given it has no sign: that is what the compiler has (-funsigned-char; XL C/C++ for AIX language reference,
   "By default, char behaves like an unsigned char"). CHAR SIGNED is -fsigned-char. Of the char macros only __CHAR_UNSIGNED__ is
   defined: the migration guide of 17.1.2 says that _CHAR_SIGNED, __CHAR_SIGNED__ and _CHAR_UNSIGNED of XL 16.1 are gone.
   BITS 32 is -m32 (v38.3): long, unsigned long, size_t and pointers have 4 bytes; long long and int64_t have 8. size_t is unsigned int
   there (User's Guide, table 15, __SIZE_TYPE__); ptrdiff_t and intptr_t are long, which is this interpreter's choice, the documents do not say.
   ALIGN POWER (where nothing is given, as the compiler) or NATURAL, the two rules of #pragma align (User's Guide, chapter 7). With POWER
   a double that is a member of a class is aligned to 4 bytes, and the class is aligned to 8 only where its first member is a double.
   #pragma align and #pragma pack in the source are refused: the rule is fixed for the whole run.
   Fail closed: std::chrono is refused with BITS 32. long double is refused (64 bits on AIX; 80 in the engine). */
::requires "CppInterpreter.cls"

::class CppPowerBuiltins public mixinclass Object   /* feature set "power": XL names for built-in functions of chapter 9 */
::constant module_version "38.4"
::constant module_lastChanged "2026-12-26"
::method powerBuiltin
  numeric digits 40
  use strict arg engine, name, args, scope, thisObject
  same = "__cntlz4 __builtin_clz __cntlz8 __builtin_clzll __popcnt4 __builtin_popcount __popcnt8 __builtin_popcountll __abs std::abs __labs std::abs __llabs std::abs"
  at = wordpos(name, same)
  if at > 0, at // 2 = 1 then do
    if args~items \= 1 then raise syntax 93.900 additional (name "with" args~items "arguments - does not compile")
    self~lastBuilt = engine~callNamed(word(same, at + 1), args, thisObject); return 1
  end
  if wordpos(name, "__poppar4 __poppar8") > 0, args~items = 1 then do      /* 1 where the number of 1 bits is odd */
    bits = 32; if name == "__poppar8" then bits = 64
    v = args[1]~value // 2 ** bits; if v < 0 then v += 2 ** bits
    ones = 0; do while v > 0; ones += v // 2; v = v % 2; end
    self~lastBuilt = .CppValue~new("int", ones // 2); return 1
  end
  if wordpos(name, "__mulhw __mulhwu __mulhd __mulhdu") > 0, args~items = 2 then do      /* the high half of the product */
    bits = 32; if pos("hd", name) > 0 then bits = 64
    a = args[1]~value; b = args[2]~value
    if right(name, 1) == "u" then do
      a = a // 2 ** bits; if a < 0 then a += 2 ** bits; b = b // 2 ** bits; if b < 0 then b += 2 ** bits
      self~lastBuilt = .CppValue~new(word("unsigned unsigned_long", 1 + (bits = 64))~translate(" ", "_"), (a * b) % 2 ** bits); return 1
    end
    product = a * b; high = product % 2 ** bits; if product < 0, product // 2 ** bits \= 0 then high -= 1      /* toward minus infinity */
    self~lastBuilt = .CppValue~new(word("int long", 1 + (bits = 64)), high); return 1
  end
  return .nil

::class CppDialectOpenXlAix public subclass CppDialect inherit CppSyncBuiltins CppPowerBuiltins
::constant module_version "38.4"
::constant module_lastChanged "2026-12-26"
::method init                              /* fail closed: what the engine cannot do the AIX way is refused here, not answered the Linux way */
  numeric digits 40
  use strict arg options = .nil
  self~init:super(options)
  if wordpos(self~option("BITS", 64), "32 64") = 0 then self~refuse("BITS" self~option("BITS", ""))
  if wordpos(self~option("ALIGN", "POWER"), "POWER NATURAL") = 0 then self~refuse("ALIGN" self~option("ALIGN", ""))
  if wordpos(self~option("CHAR", "UNSIGNED"), "SIGNED UNSIGNED") = 0 then self~refuse("CHAR" self~option("CHAR", ""))
  if wordpos(self~option("MCPU", "PWR8"), "PWR7 PWR8 PWR9 PWR10") = 0 then self~refuse("-mcpu=" || self~option("MCPU", ""))
::method optionNames
  numeric digits 40
  return "ALIGN ALTIVEC BITS CHAR CLANG EXCEPTIONS FIXLEVEL LONGDOUBLE64 MCPU MODIFICATION OPTIMIZE RELEASE RTTI STD VERSION"
::method name
  numeric digits 40
  return "aix-openxl"
::method abi
  numeric digits 40
  if self~option("BITS", 64) = 32 then return "aix-power32-integer"
  return "aix-power64-integer"
::method byteOrder
  numeric digits 40
  return "big"
::method doubleFieldAlign                  /* ALIGN POWER, the default of the compiler: a double member is aligned to 4 bytes (#pragma align, User's Guide) */
  numeric digits 40
  if self~option("ALIGN", "POWER") == "NATURAL" then return 8
  return 4
::method longBits                          /* -m32: long, unsigned long and size_t have 32 bits (migration guide, chapter 4, table 13) */
  numeric digits 40
  return self~option("BITS", 64) + 0
::method pointerBytes
  numeric digits 40
  return self~option("BITS", 64) % 8
::method plainCharSigned
  numeric digits 40
  return self~option("CHAR", "UNSIGNED") == "SIGNED"
::method longDoubleBits
  numeric digits 40
  if self~option("LONGDOUBLE64", "YES") == "YES" then return 64
  return 128
::method featureSets
  numeric digits 40
  return "sync power"
::method builtin
  numeric digits 40
  use strict arg engine, name, args, scope, thisObject
  if self~syncBuiltin(engine, name, args, scope, thisObject) \= .nil then return 1
  return self~powerBuiltin(engine, name, args, scope, thisObject)
::method predefined                        /* only what the User's Guide says the compiler defines, for the options in force */
  numeric digits 40
  made = .directory~new
  bits = self~option("BITS", 64); cpu = self~option("MCPU", "PWR8")
  on = "__clang__ __llvm__ __open_xl__ _BIG_ENDIAN __BIG_ENDIAN__ __HOS_AIX__ __powerpc __powerpc__ __PPC __PPC__ __THW_BIG_ENDIAN__ __THW_PPC__ __TOS_AIX__ __unix __unix__ _LONG_LONG _ARCH_PPC _ARCH_PPC64 _ARCH_PPCGR _AIX"
  level = wordpos(cpu, "PWR7 PWR8 PWR9 PWR10")
  if level > 0 then on = on "_ARCH_PPCSQ _ARCH_PWR4 _ARCH_PWR5 _ARCH_PWR5X _ARCH_PWR6 _ARCH_PWR7"
  if level >= 2 then on = on "_ARCH_PWR8"; if level >= 3 then on = on "_ARCH_PWR9"; if level >= 4 then on = on "_ARCH_PWR10"
  if bits = 64 then on = on "__64BIT__"
  if self~option("CHAR", "UNSIGNED") == "UNSIGNED" then on = on "__CHAR_UNSIGNED__"
  if self~option("EXCEPTIONS", "YES") == "YES" then on = on "__EXCEPTIONS"
  if self~option("RTTI", "YES") == "YES" then on = on "__GXX_RTTI"
  if self~option("LONGDOUBLE64", "YES") == "YES" then on = on "__LONGDOUBLE64"
  how = self~option("OPTIMIZE", 0); if how \== "0" then on = on "__OPTIMIZE__"; if how == "S" | how == "Z" then on = on "__OPTIMIZE_SIZE__"
  if self~option("ALTIVEC", "NO") == "YES" then do; on = on "__ALTIVEC__"; made["__VEC__"] = 10206; end
  do name over on~makeArray(" "); made[name] = 1; end
  v = self~option("VERSION", 17); r = self~option("RELEASE", 1); m = self~option("MODIFICATION", 2); f = self~option("FIXLEVEL", 0)
  clang = self~option("CLANG", "17.0.0"); parse var clang major "." minor "." patch
  made["__open_xl_version__"] = v; made["__open_xl_release__"] = r; made["__open_xl_modification__"] = m; made["__open_xl_ptf_fix_level__"] = f
  made["__open_xl_vrm__"] = "0x" || d2x(v * 16777216 + r * 65536 + m * 256, 8)
  made["__clang_major__"] = major; made["__clang_minor__"] = minor; made["__clang_patchlevel__"] = patch; made["__clang_version__"] = '"'clang'"'
  made["__open_xl_ver__(v,r,m)"] = "(((v) << 24)|((r) << 16)|((m) << 8))"       /* the manual writes it with a cast to unsigned int; a cast cannot stand in #if, so it is left out */
  made["__VERSION__"] = '"IBM Open XL C/C++ for AIX' v"."r"."m "(5765-J18; 5725-C72), Clang" clang'"'
  made["__SIZE_TYPE__"] = word("unsigned_int unsigned_long", 1 + (bits = 64))~translate(" ", "_")
  made["__cplusplus"] = self~option("STD", "201703L"); made["__STDC_HOSTED__"] = 1; made["__BASE_FILE__"] = '"main.cpp"'
  return made
