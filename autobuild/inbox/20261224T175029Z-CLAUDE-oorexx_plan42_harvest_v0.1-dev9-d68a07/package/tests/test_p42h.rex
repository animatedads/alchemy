#!/usr/bin/env rexx
/* test_p42h.rex -- offline tests for oorexx_plan42_harvest
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 * Run from the package root:  rexx tests/test_p42h.rex
 * Prints one line per check and a PASS/FAIL summary; exit 0 only if all pass.
 */
signal on syntax name crashed
fails = 0
checks = 0

/* T1 every class answers module_version and module_lastChanged (text) */
call SysFileTree "src/*.cls", "f.", "FO"
do i = 1 to f.0
  lines = .stream~new(f.i)~arrayIn
  cur = ""
  have = 0
  do ln over lines
    if ln~strip~left(8)~lower == "::class " then do
      if cur \== "" then call versionDone cur, have
      cur = ln~strip~word(2)
      have = 0
    end
    /* all four: instance and class side of both answers */
    l = ln~strip~lower
    if l == "::method module_version" then have = have + 1
    if l == "::method module_version class" then have = have + 2
    if l == "::method module_lastchanged" then have = have + 4
    if l == "::method module_lastchanged class" then have = have + 8
  end
  if cur \== "" then call versionDone cur, have
end

/* T2 licence identification from fixed texts */
policy = .directory~new
policy["structural_allow"] = .array~of("MIT", "BSD-3-Clause", "PSF-2.0", "0BSD", "ISC", "curl", "Apache-2.0")
policy["behaviour_only"] = .array~of("GPL-3.0", "LGPL-3.0", "MPL-2.0")
policy["deny"] = .array~of("SSPL-1.0")
lic = .P42hLicence~new(policy)
mit = "Permission is hereby granted, free of charge, to any person obtaining a copy" || "0a"x || "of this software"
call expect "MIT text", "MIT", ids(lic~identify(mit))
gpl3 = "GNU GENERAL PUBLIC LICENSE" "0a"x "Version 3, 29 June 2007" "0a"x "... use the GNU Lesser General Public License instead of this License."
call expect "GPL-3.0 naming LGPL in its last paragraph", "GPL-3.0", ids(lic~identify(gpl3))
table = "PYTHON SOFTWARE FOUNDATION LICENSE VERSION 2" "0a"x "Release  Derived  Year  GPL-compatible?" "0a"x "GNU General Public License (GPL)"
call expect "licence history table is not the GPL", "PSF-2.0", ids(lic~identify(table))
isc = "/*" "0a"x " * Permission to use, copy, modify, and/or distribute this software for any" "0a"x " * purpose with or without fee is hereby granted, provided that the above" "0a"x " * copyright notice and this permission notice appear in all copies." "0a"x " */"
call expect "ISC inside a C comment", "ISC", ids(lic~identify(isc))
curl = "COPYRIGHT AND PERMISSION NOTICE" "0a"x "Copyright (c) Daniel Stenberg" "0a"x "Permission to use, copy, modify, and distribute this software for any purpose" "0a"x "with or without fee is hereby granted, provided that the above copyright" "0a"x "notice and this permission notice appear in all copies."
call expect "curl, not ISC", "curl", ids(lic~identify(curl))
call expect "gate GPL is BEHAVIOUR", "BEHAVIOUR", lic~gate(.array~of("GPL-3.0"))["class"]
call expect "gate unknown is UNKNOWN", "UNKNOWN", lic~gate(.array~new)["class"]
call expect "file header SPDX MIT", "STRUCTURAL", lic~fileGate("# SPDX-License-Identifier: MIT")["class"]
call expect "file header SPDX GPL", "BEHAVIOUR", lic~fileGate("// SPDX-License-Identifier: GPL-3.0-or-later")["class"]
call expect "file header silent inherits", "INHERIT", lic~fileGate("import os")["class"]

/* T3 canonical form and generalisation */
raw = .P42hJson~parse('[{"op":"declare","name":"total","target":"total","value":{"op":"literal","value":0},"expr":{"op":"literal","value":0},"python_location":{"lineno":3,"end_lineno":3}},{"op":"for_each","var":"row","item":"row","in":"rows","iter_expr":"rows","body":[{"op":"if","cond":{"op":"method","obj":"seen","on":"seen","name":"__contains__","args":["row"]},"then":[{"op":"continue"}],"body":[{"op":"continue"}],"else":[]},{"op":"assign","name":"total","target":"total","value":{"op":"add","left":"total","right":{"op":"call","routine":"weight","args":["row"]}}}]},{"op":"return","expr":"total","value":"total"}]')
canon = .P42hCanon~stmts(raw)
ck = .P42hJson~encode(canon)
call expect "canon drops locations", 0, ck~pos("python_location")
call expect "canon turns __contains__ into IN", .true, ck~pos('"op":"in"') > 0
call expect "canon one spelling for if", 0, ck~pos('"then"')
ab = .P42hAbstractor~new(.array~of("rows", "seen"))
gk = .P42hJson~encode(ab~stmts(canon))
call expect "params become p1 p2", .true, gk~pos('"p1"') > 0 & gk~pos('"p2"') > 0
call expect "local becomes v1 DECLARE", .true, gk~pos('"name":"v1","op":"declare"') > 0
call expect "project call becomes f1", .true, gk~pos('"routine":"f1"') > 0
call expect "kept literal 0 stays", .true, gk~pos('"value":0') > 0
call expect "bindings record originals", "weight", ab~bindings["f1"]
/* same shape, other names: same generalised key */
raw2 = .P42hJson~parse(.P42hJson~encode(raw)~changeStr('"total"', '"acc"')~changeStr('"row"', '"r"')~changeStr('"weight"', '"cost"'))
ab2 = .P42hAbstractor~new(.array~of("rows", "seen"))
gk2 = .P42hJson~encode(ab2~stmts(.P42hCanon~stmts(raw2)))
call expect "renamed copy has the same generalised key", gk, gk2

/* T3b Plan42 dev9 vocabulary: comprehension and lambda variables are bound
 * inside the expression; structured targets are abstracted as expressions */
comp = .P42hJson~parse('[{"op":"return","expr":{"op":"list_comp","expr":{"op":"mul","left":"x","right":"x"},"var":"x","in":"items","ifs":[{"op":"gt","left":"x","right":{"op":"literal","value":0}}]}}]')
abc = .P42hAbstractor~new(.array~of("items"))
ck2 = .P42hJson~encode(abc~stmts(.P42hCanon~stmts(comp)))
call expect "comprehension var is a bound local", .true, ck2~pos('"var":"v1"') > 0 & ck2~pos('"left":{"name":"v1"') > 0
call expect "comprehension var never a free hole", 0, ck2~pos('"e1"')
lam = .P42hJson~parse('[{"op":"return","expr":{"op":"lambda","params":["v"],"body":{"op":"add","left":"v","right":"k"}}}]')
abl = .P42hAbstractor~new(.array~of("k"))
lk = .P42hJson~encode(abl~stmts(.P42hCanon~stmts(lam)))
call expect "lambda param bound, outer param p1", .true, lk~pos('"params":["v1"]') > 0 & lk~pos('"name":"p1"') > 0
st = .P42hJson~parse('[{"op":"assign","name":"self.count","target":{"op":"attribute","obj":"self","name":"count"},"value":{"op":"literal","value":5}}]')
abs2 = .P42hAbstractor~new(.array~of("self"))
sk = .P42hJson~encode(abs2~stmts(.P42hCanon~stmts(st)))
call expect "structured target kept, source name dropped", .true, sk~pos('"target":{') > 0 & sk~pos('self.count') = 0

/* T4 anti-unification */
a = .P42hJson~parse('[{"op":"output","expr":{"op":"add","left":{"op":"var","name":"p1"},"right":{"op":"var","name":"l1"}}}]')
b = .P42hJson~parse('[{"op":"output","expr":{"op":"add","left":{"op":"var","name":"p1"},"right":{"op":"call","routine":"len","args":[{"op":"var","name":"p1"}]}}}]')
u = .P42hUnify~new(2)
m = u~lgg(a, b)
call expect "lgg merges differing expressions", .true, m \== .nil
if m \== .nil then call expect "lgg hole is h1", '[{"expr":{"left":{"name":"p1","op":"var"},"op":"add","right":{"name":"h1","op":"var"}},"op":"output"}]', .P42hJson~encode(m)
c = .P42hJson~parse('[{"op":"output","expr":{"op":"method","obj":{"op":"var","name":"p1"},"name":"strip","args":[]}}]')
d = .P42hJson~parse('[{"op":"output","expr":{"op":"method","obj":{"op":"var","name":"p1"},"name":"lower","args":[]}}]')
call expect "lgg refuses differing anchors", .true, .P42hUnify~new(2)~lgg(c, d) == .nil
g = .P42hJson~parse('[{"op":"return","expr":{"op":"add","left":{"op":"var","name":"p1"},"right":{"op":"literal","value":1}}}]')
h = .P42hJson~parse('[{"op":"return","expr":{"op":"add","left":{"op":"var","name":"p1"},"right":{"op":"var","name":"e1"}}}]')
call expect "lgg: literal and free value share a hole", .true, .P42hUnify~new(2)~lgg(g, h) \== .nil
i1 = .P42hJson~parse('[{"op":"return","expr":{"op":"var","name":"v1"}}]')
i2 = .P42hJson~parse('[{"op":"return","expr":{"op":"var","name":"v2"}}]')
call expect "lgg refuses differing local bindings", .true, .P42hUnify~new(2)~lgg(i1, i2) == .nil
u2 = .P42hUnify~new(2, 3)
m2 = u2~lgg(g, h)
call expect "second merge continues hole numbering", "h4", u2~holes~makeString("L", ",")
e = .P42hJson~parse('[{"op":"break"}]')
f = .P42hJson~parse('[{"op":"continue"}]')
call expect "lgg refuses differing statements", .true, .P42hUnify~new(2)~lgg(e, f) == .nil

/* T5 canonical JSON */
x = .directory~new
x["b"] = .P42hJson~str("007")
x["a"] = 7
x["c"] = .array~of(.nil, .Json~true)
call expect "canonical JSON sorted, typed", '{"a":7,"b":"007","c":[null,true]}', .P42hJson~encode(x)

/* T6 dev2: C front-end records -- c_location spans, C keys dropped */
r1 = .P42hJson~parse('[{"op":"impl_use","name":"c.raw.0001","c_location":{"line":12,"col":5,"end_line":14,"end_col":2}},{"op":"pass","c_location":{"line":15,"col":5,"end_line":15,"end_col":7}}]')
sp = .P42hFragmenter~span(r1)
call expect "span reads c_location", "12-15", sp["first"] || "-" || sp["last"]
call expect "C keys are dropped from the canonical form", 1, .P42hCanon~dropKeys~hasIndex("c_location") & .P42hCanon~dropKeys~hasIndex("c_type")
fe = .P42hFrontEnd~new("", "")
call expect "C files are harvested (.c only)", ".c", fe~extensions("c")~makeString("L", ",")
call expect "C is a supported language", 1, fe~supports("c")

/* T7 dev3: a tree held as its JSON text writes the same bytes as the tree */
held = .P42hJsonText~new(x)
call expect "held text is the canonical encoding", .P42hJson~encode(x), held~text
y = .directory~new
y["tree"] = x
y["n"] = 1
z = .directory~new
z["tree"] = held
z["n"] = 1
call expect "a record with held text encodes like the record with the tree", .P42hJson~encode(y), .P42hJson~encode(z)
call expect "held text inside an array", '[' || .P42hJson~encode(x) || ',2]', .P42hJson~encode(.array~of(held, 2))

/* T9 dev5: \u escapes become UTF-8 (json.cls gave Latin-1 bytes or literal text) */
call expect "u00ef as UTF-8", "61C3AF7A", c2x(.P42hJson~parse('"a\u00efz"'))
call expect "u4e2d as UTF-8", "E4B8AD", c2x(.P42hJson~parse('"\u4e2d"'))
call expect "a surrogate pair as one character", "F09F9880", c2x(.P42hJson~parse('"\ud83d\ude00"'))
call expect "an escaped backslash stays text", "785C7530306539", c2x(.P42hJson~parse('"x\\u00e9"'))
call expect "ASCII escapes are json.cls's", "410A", c2x(.P42hJson~parse('"\u0041\n"'))
call expect "round trip of a non-ASCII string", '"' || 'C3AF'x || '"', .P42hJson~encode(.P42hJson~parse('"\u00ef"'))
call expect "UTF-8 check: valid", .true, .P42hJson~isUtf8("a" || "E4B8AD"x || "F09F9880"x)
call expect "UTF-8 check: Latin-1 byte", .false, .P42hJson~isUtf8("a" || "EF"x || "z")
call expect "UTF-8 check: cut short", .false, .P42hJson~isUtf8("E4B8"x)

/* T8 dev4: the C support file and the headers it writes */
parse source . . me
here = filespec("location", me)
work = here || "../.p42h_test_csupport"
call SysFileTree work, "old.", "DO"
.P42hShell~run("rm -rf" .P42hShell~q(work))
.P42hShell~run("mkdir -p" .P42hShell~q(work || "/arch/x86_64/bits") .P42hShell~q(work || "/include"))
.P42hShell~writeText(work || "/arch/x86_64/bits/alltypes.h.in", "#define _Addr long" || "0A"x || "TYPEDEF unsigned _Addr size_t;" || "0A"x || "STRUCT timespec { long tv_sec; long tv_nsec; };" || "0A"x)
.P42hShell~writeText(work || "/include/alltypes.h.in", "UNION _G_fpos64_t { char __opaque[16]; double __align; };" || "0A"x)
.P42hShell~writeText(work || "/arch/x86_64/bits/syscall.h.in", "#define __NR_read 0" || "0A"x)
.P42hShell~writeText(work || "/VERSION", "1.2.6" || "0A"x)
sup = .P42hCSupport~new(here || "../data/c_support.json")
call expect "support file read", .true, sup~source \== "none"
call expect "musl-math uses the musl profile: std", "c99", sup~forTarget("musl-math")["std"]
call expect "musl-math checks out the internal headers", .true, sup~checkoutPaths("musl-math")~hasItem("src/internal")
call expect "an unlisted target gets nothing", 0, sup~forTarget("no-such-target")["include"]~items
notes = sup~prepare("musl-math", work)
call expect "three headers written", 3, notes~items
call expect "a header is reported written", .true, notes[1]~pos("written (musl-alltypes") > 0
at = .P42hShell~readLines(work || "/p42h_generated/include/bits/alltypes.h")
want = .array~of("#define _Addr long", "#if defined(__NEED_size_t) && !defined(__DEFINED_size_t)", "typedef unsigned _Addr size_t;", "#define __DEFINED_size_t", "#endif", "", -
  "#if defined(__NEED_struct_timespec) && !defined(__DEFINED_struct_timespec)", "struct timespec { long tv_sec; long tv_nsec; };", "#define __DEFINED_struct_timespec", "#endif", "", -
  "#if defined(__NEED_union__G_fpos64_t) && !defined(__DEFINED_union__G_fpos64_t)", "union _G_fpos64_t { char __opaque[16]; double __align; };", "#define __DEFINED_union__G_fpos64_t", "#endif", "")
call expect "alltypes.h as musl's mkalltypes.sed writes it", want~makeString("L", "|"), at~makeString("L", "|")
sc = .P42hShell~readLines(work || "/p42h_generated/include/bits/syscall.h")
call expect "syscall.h adds SYS_ names", "#define __NR_read 0|#define SYS_read 0", sc~makeString("L", "|")
call expect "version.h", '#define VERSION "1.2.6"', .P42hShell~readLines(work || "/p42h_generated/src/internal/version.h")[1]
args = sup~frontEndArgs("musl-math", "/x")
want = "--std 'c99' '--clang-arg=-ffreestanding' -I '/x/arch/x86_64'"
call expect "front-end arguments", want, args~left(want~length)
call expect "jansson: two text headers written", 2, sup~prepare("jansson", work)~items
call expect "jansson_config.h written", .true, SysFileExists(work || "/p42h_generated/jansson_config.h")
.P42hShell~run("rm -f" .P42hShell~q(work || "/VERSION"))
call expect "a missing input is reported, not written", .true, sup~prepare("musl-math", work)[3]~pos("not written: missing VERSION") > 0
.P42hShell~run("rm -rf" .P42hShell~q(work))
none = .P42hCSupport~new("")
call expect "no support file: nothing", "none", none~source

/* T9 behaviour check (dev6, gap G15): the pytest report parser and the
   scope rules; no test is run here */
opts = .directory~new
opts["support"] = "data/behaviour_support.json"
beh = .P42hBehaviour~new(.nil, .P42hLogging~new("test_p42h"), opts)
rep = .array~of( -
  "PASSED tests/test_a.py::test_one", -
  "FAILED tests/test_a.py::test_two - AssertionError: assert 1 == 2", -
  "PASSED tests/test_a.py::test_two", -
  "SUBFAILED(n=9, m=2) tests/test_r.py::T::test_basic - TypeError: x", -
  "PASSED tests/test_r.py::T::test_basic", -
  "PASSED tests/test_u.py::test_path[/w/run/orig/tests/test_u.py]", -
  "ERROR tests/test_c.py - ImportError: no module", -
  "=== 2 failed, 3 passed, 1 error in 0.50s ===")
res = beh~parsePytest(rep, 1, "/w/run/orig")
call expect "a passed test", "PASSED", res["outcome"]["tests/test_a.py::test_one"]
call expect "a test keeps its worst outcome", "FAILED", res["outcome"]["tests/test_a.py::test_two"]
call expect "its message is kept", "AssertionError: assert 1 == 2", res["message"]["tests/test_a.py::test_two"]
call expect "a failed subtest marks its test", "SUBFAILED", res["outcome"]["tests/test_r.py::T::test_basic"]
call expect "the copy's path leaves the id", "PASSED", res["outcome"]["tests/test_u.py::test_path[<copy>/tests/test_u.py]"]
call expect "a collection error is counted", 1, res["errors"]
call expect "the summary line", "2 failed, 3 passed, 1 error in 0.50s", res["summary"]
call expect "no report: no summary", "no summary (rc 4)", beh~parsePytest(.nil, 4)["summary"]
v = .directory~new
v["scope"] = .array~of("src/click", "tests")
call expect "test scopes", "tests", beh~testScopes(v)~makeString("L", "+")
pp = SysTempFileName("/tmp/p42h_pp_???????")
.P42hShell~run("mkdir -p" .P42hShell~q(pp || "/src/click/sub") "&& touch" .P42hShell~q(pp || "/src/click/__init__.py") .P42hShell~q(pp || "/src/click/sub/__init__.py"))
call expect "PYTHONPATH above a package", "src", beh~pythonPath(v, pp)
v["scope"] = .array~of("src/click/sub", "tests")
call expect "PYTHONPATH walks up nested packages", "src", beh~pythonPath(v, pp)
v["scope"] = .array~of("src/click/sub/mod.py", "tests")
call expect "PYTHONPATH of a module file: its directory", "src/click/sub", beh~pythonPath(v, pp)
.P42hShell~run("rm -rf" .P42hShell~q(pp))

/* T10 the CPython runner's unittest -v parser (dev7) */
ut = .array~of( -
  "test_a (test.test_csv.T.test_a) ... ok", -
  "test_b (test.test_csv.T.test_b)", -
  "A docstring line ... FAIL", -
  "test_c (test.test_csv.T.test_c) ... printed by the test", -
  "ok", -
  "test_d (test.test_csv.T.test_d) ... skipped 'no network'", -
  "test_e (test.test_csv.T.test_e) ... expected failure", -
  "test_f (test.test_csv.T.test_f) ... ", -
  "  test_f (test.test_csv.T.test_f) (i=2) ... FAIL", -
  "testCamel (test.test_x.U.testCamel) ... ERROR", -
  "Doctest: json.encoder.JSONEncoder.encode ... ok", -
  "Doctest: json ... FAIL", -
  "Ran 9 tests in 0.100s", -
  "FAILED (failures=2, errors=1, skipped=1, expected failures=1)")
ur = beh~parseUnittest(ut, 1)
call expect "unittest: ok", "PASSED", ur["outcome"]["test.test_csv.T.test_a"]
call expect "unittest: result after a docstring line", "FAILED", ur["outcome"]["test.test_csv.T.test_b"]
call expect "unittest: result word after printed output", "PASSED", ur["outcome"]["test.test_csv.T.test_c"]
call expect "unittest: skipped", "SKIPPED", ur["outcome"]["test.test_csv.T.test_d"]
call expect "unittest: expected failure", "XFAIL", ur["outcome"]["test.test_csv.T.test_e"]
call expect "unittest: a failed subtest marks its test", "SUBFAILED", ur["outcome"]["test.test_csv.T.test_f"]
call expect "unittest: a name not starting test_", "ERROR", ur["outcome"]["test.test_x.U.testCamel"]
call expect "unittest: a doctest passes", "PASSED", ur["outcome"]["doctest:json.encoder.JSONEncoder.encode"]
call expect "unittest: a doctest fails", "FAILED", ur["outcome"]["doctest:json"]
call expect "unittest: summary", "Ran 9 tests in 0.100s; FAILED (failures=2, errors=1, skipped=1, expected failures=1)", ur["summary"]
call expect "unittest: no report", "no summary (rc 2)", beh~parseUnittest(.nil, 2)["summary"]

/* T11 the C witness (dev8): outcomes, manifest, witness source */
cw = .P42hCWitness~new(.P42hLogging~new("test_p42h"), .directory~new)
nl = "0a"x
call expect "cwitness: same", "same", cw~classify("RETURN", 0, "7", "", "7")
call expect "cwitness: silently wrong", "WRONG", cw~classify("RETURN", 0, "True", "", "1")
call expect "cwitness: a loud refusal", "refused", cw~classify("RETURN", 1, "", "Plan42 unresolved ooRexx implementation: c.raw.0001", "1")
call expect "cwitness: a refusal of the runtime", "refused", cw~classify("RETURN", 1, "", "TypeError: Plan42 pointer arithmetic needs a pointer into a list", "1")
call expect "cwitness: an error that is not a refusal", "stopped with an error", cw~classify("RETURN", 1, "", "NameError: name 'memcpy' is not defined", "1")
call expect "cwitness: ooRexx's error report on stdout", "stopped with an error", cw~classify("RETURN", 0, "Plan42 ooRexx runtime error: 98 at line 2", "", "1")
call expect "cwitness: timeout", "timeout", cw~classify("RETURN", 124, "", "", "1")
call expect "cwitness: undefined behaviour gave a value", "value", cw~classify("REFUSE", 0, "2147483648", "", .nil)
call expect "cwitness: undefined behaviour printed nothing", "nothing printed", cw~classify("REFUSE", 0, "", "", .nil)
mf = SysTempFileName("/tmp/p42h_mf_???????")
.P42hShell~writeText(mf, "fib.c" || "09"x || "RETURN" || "09"x || "610" || nl || "overflow.c" || "09"x || "REFUSE" || "09"x || "UB_OVERFLOW" || nl || nl)
rows = cw~manifest(mf)
call expect "cwitness: manifest rows", 2, rows~items
call expect "cwitness: manifest value", "610", rows[1]["expected"]
call expect "cwitness: manifest category", "UB_OVERFLOW", rows[2]["expected"]
.P42hShell~run("rm -f" .P42hShell~q(mf))
ws = cw~witnessSource("int main() { return 2; }")
call expect "cwitness: main renamed by the macro", .true, ws~pos("#define main witness") > 0 & ws~pos("#undef main") > ws~pos("int main() { return 2; }")
call expect "cwitness: the printing main", .true, ws~pos('printf("%d\n", witness())') > 0

/* T12 dev9: unreadable front-end JSON is one file's failure */
fe9 = .P42hFrontEnd~new("", "")
bad = fe9~readSpec('{"op":"literal","value":Infinity}')
call expect "readSpec: unreadable JSON gives no spec", .true, bad["spec"] == .nil
call expect "readSpec: and says why", 1, bad["error"]~pos("cannot read") > 0
good = fe9~readSpec('{"op":"literal","value":7}')
call expect "readSpec: readable JSON", 7, good["spec"]["value"]
call expect "readSpec: no error", "", good["error"]

if fails = 0 then do
  say "PASS test_p42h" checks "checks"
  exit 0
end
say "FAIL test_p42h" fails "of" checks "checks failed"
exit 1

versionDone: procedure expose fails checks
  use arg cls, have
  checks = checks + 1
  if have = 15 then say "ok   module_version/module_lastChanged:" cls
  else do
    fails = fails + 1
    say "FAIL module_version/module_lastChanged missing:" cls
  end
  return

expect: procedure expose fails checks
  use arg label, wanted, got
  checks = checks + 1
  if wanted == got then say "ok  " label
  else do
    fails = fails + 1
    say "FAIL" label "wanted=" || wanted "got=" || got
  end
  return

ids: procedure
  use arg found
  return found["ids"]~makeString("L", "+")

crashed:
  c = condition("O")
  say "test_p42h SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  if c \== .nil then say "  " c["MESSAGE"]
  exit 1

::requires "P42hSupport.cls"
::requires "P42hLicence.cls"
::requires "P42hTree.cls"
::requires "P42hHarvest.cls"
::requires "P42hCSupport.cls"
::requires "P42hBehaviour.cls"
::requires "P42hCWitness.cls"
