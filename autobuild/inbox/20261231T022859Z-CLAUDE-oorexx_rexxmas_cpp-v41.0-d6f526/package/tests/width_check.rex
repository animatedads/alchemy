/* width_check.rex - the two data models: long of 64 bits (LP64) and of 32 bits (ILP32, aix-openxl with BITS 32), v38.3.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.
   tests/width/lp64_N and ilp32_N are 300 witnesses each from witness_gen.rex; their answers come from the generator's own
   model, which agrees with g++ 13.3 (-fsanitize=undefined) on the lp64 files. tables.cpp has the cases of tables 13, 15 and 16
   of the IBM Open XL C/C++ for AIX 17.1.2 migration guide, chapter 4; long32.cpp was worked out by hand. */
numeric digits 40
parse source . . me; here = left(me, lastpos("/", me)) || "width/"; bad = 0; n = 0
do seed over .array~of(11, 12, 13)
  n += 1; bad += run("lp64_"seed "on gcc", here"lp64_"seed, .nil)
  n += 1; bad += run("lp64_"seed "on aix-openxl 64", here"lp64_"seed, .CppDialectOpenXlAix~new)
  n += 1; bad += run("ilp32_"seed "on aix-openxl 32", here"ilp32_"seed, aix32())
end
signedChar = .directory~new~~put(32, "BITS")~~put("signed", "CHAR")
n += 1; bad += run("the tables of the migration guide", here"tables", .CppDialectOpenXlAix~new(signedChar))
n += 1; bad += run("long of 32 bits", here"long32", .CppDialectOpenXlAix~new(signedChar))
head = "#include <bits/stdc++.h>" || "0a"x || "int main(){ "
n += 1; bad += refused("++ past the greatest long", head "long i = 2147483647; ++i; }", "UB refused")
n += 1; bad += refused("minus the least long", head "long i = -2147483647 - 1; i = -i; }", "UB refused")
n += 1; bad += refused("a long shifted by 40", head "long i = 1L << 40; }", "UB refused")
n += 1; bad += refused("a sum past the greatest long", head "long i = 2147483647L; i = i + 1; }", "UB refused")
n += 1; bad += refused("%ld of a 64-bit number", head 'std::int64_t v = 1; printf("%ld", v); }', "UB refused")
n += 1; bad += refused("std::chrono", head "std::chrono::milliseconds ms(5); }", "ABI_UNSUPPORTED")
/* the alignment of a double member: natural on gcc (the answers of g++ itself) and with ALIGN NATURAL; the power rule of AIX where nothing is given */
natural = .directory~new~~put("NATURAL", "ALIGN")
n += 1; bad += runAs("sizes with natural alignment on gcc", here"align_sizes", here"align_sizes_natural", .nil)
n += 1; bad += runAs("sizes on aix-openxl with ALIGN NATURAL", here"align_sizes", here"align_sizes_natural", .CppDialectOpenXlAix~new(natural))
n += 1; bad += runAs("sizes with the power rule", here"align_sizes", here"align_sizes_power", .CppDialectOpenXlAix~new)
n += 1; bad += runAs("sizes with the power rule, 32 bits", here"align_sizes", here"align_sizes_power32", aix32())
n += 1; bad += runAs("bytes with the power rule", here"align_bytes", here"align_bytes_power", .CppDialectOpenXlAix~new)
n += 1; bad += refused("#pragma align", "#pragma align(natural)" || "0a"x || "int main(){}", "#pragma align")
n += 1; bad += notMade(.directory~new~~put("PACKED", "ALIGN"))
d = aix32()
n += 1; if d~abi \== "aix-power32-integer" | d~longBits \= 32 | d~pointerBytes \= 4 | .CppDialectOpenXlAix~new~longBits \= 64 then do; say "FAIL what the flavour says of itself"; bad += 1; end
n += 1; bad += notMade(.directory~new~~put(16, "BITS"))
say "widths:" n - bad "ok," bad "fail"
exit bad > 0
aix32: procedure
  return .CppDialectOpenXlAix~new(.directory~new~~put(32, "BITS"))
run: procedure
  use arg label, stem, dialect
  return runAs(label, stem, stem, dialect)
runAs: procedure
  use arg label, stem, answers, dialect
  e = .CppEngine~new; if dialect \= .nil then e~dialect = dialect
  want = whole(answers".exp")
  signal on syntax name broke
  e~run(whole(stem".cpp"), "")
  if e~output == want then return 0
  say "FAIL" label "- the answers differ"
  return 1
  broke:
    say "FAIL" label "-" condition("O")~message
    return 1
refused: procedure
  use arg label, source, word
  e = .CppEngine~new; e~dialect = .CppDialectOpenXlAix~new(.directory~new~~put(32, "BITS"))
  signal on syntax name saidNo
  e~run(source, "")
  say "FAIL" label "- it ran"
  return 1
  saidNo:
    if pos(word, condition("O")~message) > 0 then return 0
    say "FAIL" label "-" condition("O")~message
    return 1
notMade: procedure
  use arg options
  signal on syntax name wasRefused
  d = .CppDialectOpenXlAix~new(options)
  say "FAIL a flavour with an option value that it does not have was made"
  return 1
  wasRefused: return 0
whole: procedure                              /* a file from its first byte, and closed again: it is read more than once */
  use arg file
  s = .stream~new(file); text = s~charin(1, s~chars); s~close
  return text
::requires "CppDialectOpenXlAix.cls"
