/* unset_check.rex - reading a value that was never set is refused for every arithmetic type (v38.0).
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026. */
numeric digits 40
bad = 0; n = 0
do type over .array~of("int", "short", "long", "long long", "unsigned long", "unsigned long long", "unsigned char", "signed char", "unsigned short", "double", "float", "bool")
  do form over .array~of(type "x; std::cout << x + 1;", type "a[2]; a[0] = 1; std::cout << a[1] + 1;", "struct S {" type "m; }; S s; std::cout << s.m + 1;")
    n += 1; bad += one(form)
  end
end
say "unset values:" n - bad "ok," bad "fail"
exit bad > 0
one: procedure
  use arg form
  engine = .CppEngine~new
  signal on syntax name refused
  engine~run("#include <iostream>" || "0a"x || "int main(){" form "}", "")
  say "FAIL" form "- answered" engine~output
  return 1
  refused:
    if pos("UB refused", condition("O")~message) > 0 then return 0
    say "FAIL" form "-" condition("O")~message
    return 1
::requires "CppInterpreter.cls"
