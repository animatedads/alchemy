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
bad = 0
bad += check("gcc", .nil, source, "gnu 5531" || "9")
bad += check("ile", .CppDialectIle~new, source, "os400 750 1310 ext uchar nortti 55319")
bad += check("ile ansi", .CppDialectIle~new(.directory~new~~put("*ANSI", "LANGLVL")~~put("*SIGNED", "DFTCHAR")), source, "os400 750 1310 ansi nortti 55319")
bad += check("ile 0x", .CppDialectIle~new(.directory~new~~put("*EXTENDED0X", "langlvl")~~put("*ALL", "RTTI")~~put(40, "OPTIMIZE")~~put(730, "TGTVRM")), source, "os400 730 1310 ext 0x uchar opt4 55319")
say "dialects:" 4 - bad "ok," bad "fail"
exit bad > 0
check: procedure
  use arg label, dialect, source, want
  engine = .CppEngine~new
  if dialect \= .nil then engine~dialect = dialect
  engine~run(source, "")
  got = strip(engine~output)
  if got == want then return 0
  say "FAIL" label "want ["want"] got ["got"]" "(" || engine~dialect~name engine~dialect~featureSets || ")"
  return 1
::requires "CppDialectIle.cls"
