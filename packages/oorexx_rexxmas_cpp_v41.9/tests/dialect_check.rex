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
bad += made("aix with BITS 16 is refused", "AIX", .directory~new~~put(16, "BITS"))
bad += made("ile 16-byte pointers are refused", "ILE", .directory~new~~put("*P128", "DTAMDL"))
bad += made("aix: an option that is not known is refused", "AIX", .directory~new~~put("1", "FASTMATH"))
bad += made("ile: an option that is not known is refused", "ILE", .directory~new~~put("1", "DFTCHR"))
bad += made("aix: CHAR must be signed or unsigned", "AIX", .directory~new~~put("ebcdic", "CHAR"))
nl = "0a"x; head = '#include <bits/stdc++.h>' || nl
bytes = head || 'union U { std::uint32_t i; unsigned char c[4]; }; struct S { std::uint16_t a; std::uint16_t b; };' || nl ,
  || 'int main(){ int i = 0x41424344; char* p = reinterpret_cast<char*>(&i); std::cout<<p[0]<<p[3]<<" "; U u; u.i = 0x01020304; std::cout<<int(u.c[0])<<int(u.c[3])<<" ";' || nl ,
  || 'std::uint32_t n = 0x11223344; unsigned char b[4]; std::memcpy(b, &n, 4); std::cout<<std::hex<<int(b[0])<<int(b[3])<<std::dec<<" "; unsigned char raw[4] = {0, 0, 1, 2}; std::uint32_t m; std::memcpy(&m, raw, 4); std::cout<<m<<" ";' || nl ,
  || 'S s{0x0102, 0x0304}; unsigned char* q = reinterpret_cast<unsigned char*>(&s); std::cout<<int(q[0])<<int(q[1])<<int(q[2])<<int(q[3])<<" "; float f = 1.0f; std::cout<<std::bit_cast<std::uint32_t>(f)<<" "<<int(reinterpret_cast<unsigned char*>(&f)[0])<<" "<<(std::endian::native == std::endian::big); }'
bad += check("bytes on gcc: least byte first", .nil, bytes, "DA 41 4411 33619968 2143 1065353216 0 0")
bad += check("bytes on aix: greatest byte first", .CppDialectOpenXlAix~new, bytes, "AD 14 1144 258 1234 1065353216 63 1")
bad += check("bytes on ile: greatest byte first", .CppDialectIle~new, bytes, "AD 14 1144 258 1234 1065353216 63 1")
chars = head || 'void f(char){std::cout<<"c";} void f(signed char){std::cout<<"s";} void f(unsigned char){std::cout<<"u";}' || nl ,
  || 'int main(){ char c = static_cast<char>(200); int w = c; std::cout<<w<<" "<<(c > 0)<<" "<<CHAR_MIN<<" "<<CHAR_MAX<<" "<<int(std::numeric_limits<char>::max())<<std::is_signed_v<char><<std::is_unsigned_v<char><<" ";' || nl ,
  || 'std::string t = "\xe9"; std::cout<<int(t[0])<<" "<<(t[0] == 0xe9)<<" "; signed char sc = static_cast<signed char>(200); unsigned char uc = 200; std::cout<<int(sc)<<int(uc)<<" "; char k = 127; ++k; std::cout<<int(k)<<" ";' || nl ,
  || 'char z = 0; --z; std::cout<<int(z)<<" "<<int(char(0x1ff))<<" "; f(c); f(sc); f(uc); std::cout<<std::is_same_v<char, unsigned char>; }'
signedWant = "-56 0 -128 127 12710 -23 0 -56200 -128 -1 -1 csu0"; plainWant = "200 1 0 255 25501 233 1 -56200 128 255 255 csu0"
bad += check("char on gcc has a sign", .nil, chars, signedWant)
bad += check("char on aix has no sign where nothing is given", .CppDialectOpenXlAix~new, chars, plainWant)
bad += check("char on aix, CHAR signed", .CppDialectOpenXlAix~new(.directory~new~~put("signed", "CHAR")), chars, signedWant)
macro = head || 'int main(){' || nl || '#ifdef __CHAR_UNSIGNED__' || nl || 'std::cout<<"u";' || nl || '#endif' || nl || '#if defined(_CHAR_UNSIGNED) || defined(_CHAR_SIGNED) || defined(__CHAR_SIGNED__)' || nl || 'std::cout<<"old";' || nl || '#endif' || nl || 'std::cout<<"."; }'
bad += check("aix macros where nothing is given", .CppDialectOpenXlAix~new, macro, "u.")
bad += check("aix macros, CHAR signed", .CppDialectOpenXlAix~new(.directory~new~~put("signed", "CHAR")), macro, ".")
bad += check("char on ile has no sign where nothing is given", .CppDialectIle~new, chars, plainWant)
bad += check("char on ile, DFTCHAR(*SIGNED)", .CppDialectIle~new(.directory~new~~put("*SIGNED", "DFTCHAR")), chars, signedWant)
bad += check("ile says so in its macros", .CppDialectIle~new, head || 'int main(){' || nl || '#ifdef __CHAR_UNSIGNED__' || nl || 'std::cout<<"u";' || nl || '#endif' || nl || '#ifdef __CHAR_SIGNED__' || nl || 'std::cout<<"s";' || nl || '#endif' || nl || '}', "u")
bad += check("long double on ile is refused", .CppDialectIle~new, 'int main(){ long double d = 1; return d > 0; }', "")
bad += check("gcc has no XL names", .nil, 'int main(){ return __cntlz4(1u); }', "")
bad += check("gcc", .nil, source, "gnu 5531" || "9")
bad += check("ile", .CppDialectIle~new, source, "os400 750 1310 ext uchar nortti 55319")
bad += check("ile ansi", .CppDialectIle~new(.directory~new~~put("*ANSI", "LANGLVL")~~put("*SIGNED", "DFTCHAR")), source, "os400 750 1310 ansi nortti 55319")
bad += check("ile 0x", .CppDialectIle~new(.directory~new~~put("*EXTENDED0X", "langlvl")~~put("*ALL", "RTTI")~~put(40, "OPTIMIZE")~~put(730, "TGTVRM")), source, "os400 730 1310 ext 0x uchar opt4 55319")
parse source . . me; here = left(me, lastpos("/", me)) || "bigendian/"
do name over .array~of("b1", "b2")                 /* whole programs on the big-endian flavour, against the kept answers */
  bad += check("bigendian/" || name, .CppDialectOpenXlAix~new, charin(here || name || ".cpp", 1, chars(here || name || ".cpp")), strip(charin(here || name || ".exp", 1, chars(here || name || ".exp")), "B", "0a"x))
end
say "dialects:" 26 - bad "ok," bad "fail"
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
  got = strip(strip(engine~output), "B", "0a"x)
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
