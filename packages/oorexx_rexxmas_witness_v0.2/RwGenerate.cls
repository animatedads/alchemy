/* RwGenerate.cls -- random C programs, the same for the same seed everywhere.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *  .RwGenerate~new(kind, seed)~program
 *    INT    int only: precedence, loops, calls, arrays, a pointer
 *    TYPED  unsigned, long, short and char beside int, casts and shifts
 *  cout: print with std::cout, for C++
 *  live: half of the constants have a volatile 0 added, so that an optimiser
 *  cannot work the program out while compiling. For machine code.
 *  Every program prints what it works out and returns 0. Many hold undefined
 *  behaviour; that is wanted.
 */
::options digits 20
::class RwGenerate public
::constant module_version "0.2"
::constant module_lastChanged "2026-12-24"
::constant plainTypes "int unsigned long unsigned_long short char unsigned_char"
::constant suffixless "0 1 2 7 13 100 255 1000"

::method init
  expose kind state vars suffixes cout live
  use strict arg kind, seed, suffixes = .true, cout = .false, live = .false
  kind = kind~upper
  state = (seed * 7919 + 104729) // 2147483647
  if state = 0 then state = 1
  vars = .array~new
  do 5; self~next(2); end

::method next private                      /* 0 .. n-1 (Lehmer) */
  expose state
  use strict arg n
  state = state * 48271 // 2147483647
  return state * n % 2147483647
::method pick private
  use strict arg words
  a = words~makeArray(" ")
  return a[self~next(a~items) + 1]
::method chance private
  use strict arg percent
  return self~next(100) < percent

::method program
  expose kind
  if kind == "INT" then return self~intProgram
  if kind == "TYPED" then return self~typedProgram
  raise syntax 93.900 array("kind must be INT or TYPED")

::method head private
  expose cout live
  h = "#include <stdio.h>"; if cout then h = "#include <iostream>"
  if live then h = h || "0a"x || "static volatile int vz = 0;"
  return h

/* ---- INT ---- */
::method intExpr private
  use strict arg d
  if d <= 0 | self~chance(20) then return self~pick("a b c a b c 0 1 2 3 7 10 100 46341 2147483647 t[0] t[1] t[2] t[i]")
  k = self~next(100)
  select
    when k < 55 then return "(" || self~intExpr(d - 1) self~pick("+ - * / % + -") self~intExpr(d - 1) || ")"
    when k < 75 then return "(" || self~intExpr(d - 1) self~pick("< > <= >= == != && ||") self~intExpr(d - 1) || ")"
    when k < 83 then return "(" || self~intExpr(d - 1) "?" self~intExpr(d - 1) ":" self~intExpr(d - 1) || ")"
    when k < 90 then return "(!" || self~intExpr(d - 1) || ")"
    when k < 95 then return "(- " || self~intExpr(d - 1) || ")"
    otherwise return "f(" || self~intExpr(d - 2) || "," self~intExpr(d - 2) || ")"
  end
::method flat private                      /* no brackets: precedence */
  r = self~intExpr(0)
  do self~next(5) + 1; r = r self~pick("+ - * / % < > == != && ||") self~intExpr(0); end
  return r
::method intStatement private
  use strict arg d, loop
  k = self~next(100)
  select
    when k < 40 then do
      if self~chance(50) then x = self~intExpr(2); else x = self~flat
      return self~pick("a b c") self~pick("= = += -= *=") x || ";"
    end
    when k < 50 then return "t[" || self~pick("0 1 2 i") || "] =" self~intExpr(2) || ";"
    when k < 60 then do
      v = self~pick("a b c")
      select case self~next(3)
        when 0 then return v || "++;"
        when 1 then return "--" || v || ";"
        otherwise return "{ int *p = &" || v || "; *p = *p + 1; }"
      end
    end
    when k < 80 & d > 0 then return "if (" || self~intExpr(2) || ") {" self~intBlock(d - 1, loop) "} else {" self~intBlock(d - 1, loop) "}"
    when k < 92 & d > 0 then return "for (int j" || d "= 0; j" || d "<" self~next(4) + 1 || "; j" || d || "++) {" self~intBlock(d - 1, .true) "}"
    when loop then return "if (" || self~intExpr(1) || ") {" self~pick("break continue") || "; }"
    otherwise return "a = f(b, c);"
  end
::method intBlock private
  use strict arg d, loop
  r = ""
  do self~next(3) + 1; r = r self~intStatement(d, loop); end
  return r~strip
::method intProgram private
  expose cout live
  nl = "0a"x
  r = self~head || nl || "int f(int a, int b) { int c = 1; int i = 0; int t[3] = {1, 2, 3}; if (a < b) { c = a - b; } return c * 2 + b; }" || nl || "int main() {" || nl
  if live then r = r || "int a = 3 + vz; int b = vz - 4; int c = 5 + vz; int i = 1 + vz; int t[3] = {4 + vz, vz - 5, 6 + vz};" || nl
  else r = r || "int a = 3; int b = -4; int c = 5; int i = 1; int t[3] = {4, -5, 6};" || nl
  do self~next(5) + 3; r = r || self~intStatement(2, .false) || nl; end
  if cout then r = r || 'std::cout << a << " " << b << " " << c << "\n";' || nl || 'std::cout << t[0] << " " << t[1] << " " << t[2] << "\n";' || nl
  else r = r || 'printf("%d %d %d\n", a, b, c);' || nl || 'printf("%d %d %d\n", t[0], t[1], t[2]);' || nl
  return r || "return 0;" || nl || "}" || nl

/* ---- TYPED ---- */
::method literal private
  expose suffixes live
  if suffixes then lit = self~pick(self~suffixless "3u 40L 5UL 'a'")
  else lit = self~pick(self~suffixless "3 40 5")
  if live then if self~chance(50) then return "(" || lit "+ vz)"
  return lit
::method expr private
  expose vars
  use strict arg d
  if d <= 0 | self~chance(20) then do
    if vars~items > 0 & self~chance(70) then return vars[self~next(vars~items) + 1][1]
    return self~literal
  end
  k = self~next(100)
  select
    when k < 45 then return "(" || self~expr(d - 1) self~pick("+ - *") self~expr(d - 1) || ")"
    when k < 55 then return "(" || self~expr(d - 1) self~pick("/ %") "(" || self~expr(d - 1) "| 1))"
    when k < 65 then return "(" || self~expr(d - 1) self~pick("& | ^") self~expr(d - 1) || ")"
    when k < 75 then return "(" || self~expr(d - 1) self~pick("< > == != <= >=") self~expr(d - 1) || ")"
    when k < 80 then return "(" || self~expr(d - 1) self~pick("&& ||") self~expr(d - 1) || ")"
    when k < 86 then return "(" || self~expr(d - 1) "?" self~expr(d - 1) ":" self~expr(d - 1) || ")"
    when k < 90 then return "(" || self~pick("- !") || self~expr(d - 1) || ")"
    when k < 93 then return "(~" || self~expr(d - 1) || ")"
    when k < 96 then return "((" || self~pick("int unsigned short unsigned_char long")~changeStr("_", " ") || ")" || self~expr(d - 1) || ")"
    otherwise return "(" || self~expr(d - 1) self~pick("<< >>") "(" || self~expr(d - 1) "& 7))"
  end
::method show private
  expose cout
  use strict arg v
  if cout then do
    x = v[1]; if v[2]~pos("char") > 0 then x = "(int)" || x
    return 'std::cout <<' x '<< "\n";'
  end
  f = "%d"
  select case v[2]
    when "unsigned" then f = "%u"
    when "long" then f = "%ld"
    when "unsigned long" then f = "%lu"
    otherwise nop
  end
  return 'printf("' || f || '\n",' v[1] || ');'
::method typedProgram private
 expose vars
  nl = "0a"x
  r = self~head || nl || "int main() {" || nl
  do i = 0 to 5
    t = self~pick(self~plainTypes)~changeStr("_", " "); x = self~expr(2)
    r = r || t "v" || i "=" x || ";" || nl
    vars~append(.array~of("v" || i, t)); r = r || self~show(vars~lastItem) || nl
  end
  do 8
    v = vars[self~next(6) + 1]; k = self~next(100)
    select
      when k < 30 then s = v[1] "=" self~expr(3) || ";"
      when k < 50 then s = v[1] self~pick("+= -= *=") self~expr(2) || ";"
      when k < 60 then s = v[1] || self~pick("++ --") || ";"
      when k < 80 then s = "if (" || self~expr(2) || ")" v[1] "=" self~expr(2) || "; else" v[1] "=" self~expr(1) || ";"
      otherwise s = "for (int i = 0; i <" self~next(5) + 1 || "; i++) {" v[1] "+=" self~pick("i 1 2") || "; if (" || self~expr(1) || ") break; }"
    end
    r = r || s || nl || self~show(v) || nl
  end
  return r || "return 0;" || nl || "}" || nl
