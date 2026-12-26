/* dialect_check.rex - the flavours of C++: g++ where nothing is given, ILE C++ as a module that is plugged in.
   Architecture: Tom Dyer. Code: Claude (Fable 5.2). */
numeric digits 40
source = '#include <iostream>' || '0a'x ,
  || 'int main(){' || '0a'x ,
  || '#ifdef __OS400__' || '0a'x || '  std::cout<<"os400 "<<__OS400_TGTVRM__<<" "<<__IBMCPP__<<" ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __EXTENDED__' || '0a'x || '  std::cout<<"ext ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __ANSI__' || '0a'x || '  std::cout<<"ansi ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __IBMCPP_NULLPTR' || '0a'x || '  std::cout<<"0x ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __GNUC__' || '0a'x || '  std::cout<<"gnu ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __CHAR_UNSIGNED__' || '0a'x || '  std::cout<<"uchar ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __NO_RTTI__' || '0a'x || '  std::cout<<"nortti ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __OPTIMIZE__' || '0a'x || '  std::cout<<"opt"<<__OPTIMIZE__<<" ";' || '0a'x || '#endif' || '0a'x ,
  || '  int v = 1; unsigned u = 1; std::cout<<__sync_add_and_fetch(&v, 4)<<__sync_fetch_and_sub(&v, 2)<<v<<__sync_bool_compare_and_swap(&u, 1u, 9u)<<u;' || '0a'x || '}' || '0a'x
aix = '#include <iostream>' || '0a'x || 'int main(){' || '0a'x ,
  || '#if defined(__open_xl__) && defined(_AIX) && __open_xl_vrm__ >= __open_xl_ver__(17,1,0)' || '0a'x || '  std::cout<<"openxl "<<__open_xl_version__<<__open_xl_release__<<__open_xl_modification__<<" "<<__clang_major__<<" ";' || '0a'x || '#endif' || '0a'x ,
  || '#ifdef __64BIT__' || '0a'x || '  std::cout<<"64 ";' || '0a'x || '#endif' || '0a'x ,
  || '#if defined(_ARCH_PWR9) && !defined(_ARCH_PWR10)' || '0a'x || '  std::cout<<"p9 ";' || '0a'x || '#endif' || '0a'x ,
  || '#if defined(__GNUC__) || defined(__OS400__)' || '0a'x || '  std::cout<<"other ";' || '0a'x || '#endif' || '0a'x ,
  || '  int v = 1; std::cout<<__cntlz4(1u)<<" "<<__cntlz8(1ull)<<" "<<__popcnt4(255u)<<" "<<__poppar4(7u)<<" "<<__mulhw(-3, 5)<<" "<<__mulhwu(4000000000u, 4u)<<" "<<__mulhd(1L << 62, 8L)<<" "<<__abs(-4)<<" "<<__sync_add_and_fetch(&v, 4)<<" "<<__cplusplus;' || '0a'x || '}' || '0a'x
bad = 0
bad += check("aix", .CppDialectOpenXlAix~new(.directory~new~~put("pwr9", "MCPU")), aix, "openxl 1712 17 64 p9 31 63 8 1 -1 3 2 4 5 201703")
bad += check("aix c++20", .CppDialectOpenXlAix~new(.directory~new~~put("202002L", "STD")), aix, "openxl 1712 17 64 31 63 8 1 -1 3 2 4 5 202002")
bad += made("aix 32 is refused", "AIX", .directory~new~~put(32, "BITS"))
bad += made("aix unsigned char is refused", "AIX", .directory~new~~put("unsigned", "CHAR"))
bad += made("ile unsigned char is refused", "ILE", .directory~new~~put("*UNSIGNED", "DFTCHAR"))
bad += made("ile 16-byte pointers are refused", "ILE", .directory~new~~put("*P128", "DTAMDL"))
bytes = 'int main(){ int i = 1; char* p = reinterpret_cast<char*>(&i); return p[0]; }'
bad += check("bytes on ile are refused", .CppDialectIle~new, bytes, "")
bad += check("bytes on aix are refused", .CppDialectOpenXlAix~new, bytes, "")
bad += check("long double on ile is refused", .CppDialectIle~new, 'int main(){ long double d = 1; return d > 0; }', "")
bad += check("bytes on gcc", .nil, '#include <iostream>' || '0a'x || 'int main(){ int i = 1; char* p = reinterpret_cast<char*>(&i); std::cout<<int(p[0]); }', "1")
bad += check("gcc has no XL names", .nil, 'int main(){ return __cntlz4(1u); }', "")
bad += check("gcc", .nil, source, "gnu 5531" || "9")
bad += check("ile", .CppDialectIle~new, source, "os400 750 1310 ext nortti 55319")
bad += check("ile ansi", .CppDialectIle~new(.directory~new~~put("*ANSI", "LANGLVL")~~put("*SIGNED", "DFTCHAR")), source, "os400 750 1310 ansi nortti 55319")
bad += check("ile 0x", .CppDialectIle~new(.directory~new~~put("*EXTENDED0X", "langlvl")~~put("*ALL", "RTTI")~~put(40, "OPTIMIZE")~~put(730, "TGTVRM")), source, "os400 730 1310 ext 0x opt4 55319")
say "dialects:" 15 - bad "ok," bad "fail"
exit bad > 0
made: procedure                           /* making this flavour with these options must be refused */
  use arg label, which, options
  signal on syntax name saidNo
  if which = "AIX" then d = .CppDialectOpenXlAix~new(options); else d = .CppDialectIle~new(options)
  say "FAIL" label "- it was made"
  return 1
  saidNo:
    if pos("ABI_UNSUPPORTED", condition("O")~message) > 0 then return 0
    say "FAIL" label condition("O")~message
    return 1
check: procedure
  use arg label, dialect, source, want
  engine = .CppEngine~new
  if dialect \= .nil then engine~dialect = dialect
  signal on syntax name refused
  engine~run(source, "")
  got = strip(engine~output)
  signal off syntax
  if got == want then return 0
  say "FAIL" label "want ["want"] got ["got"]" "(" || engine~dialect~name engine~dialect~featureSets || ")"
  return 1
  refused:
    if want == "" then return 0                       /* a refusal was wanted */
    say "FAIL" label "refused:" condition("O")~message
    return 1
::requires "CppDialectIle.cls"
::requires "CppDialectOpenXlAix.cls"
