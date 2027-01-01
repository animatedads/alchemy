/* witness_gen.rex SEED COUNT MODEL OUT.cpp OUT.exp - whole-number arithmetic witnesses for the two data models (lp64, ilp32).
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.
   The answers come from this program's own model of the usual arithmetic conversions of C++; it shares no code with the
   interpreter. Check the model itself: make the lp64 witnesses, compile them with g++ -fsanitize=undefined, compare. */
numeric digits 60
parse arg seed count model outc oute .
if oute = "" then do; say "usage: rexx witness_gen.rex SEED COUNT lp64|ilp32 OUT.cpp OUT.exp"; exit 2; end
lb = 64; if model = "ilp32" then lb = 32
names = .array~of("int", "unsigned", "long", "unsigned long", "long long", "unsigned long long")
w. = 0; s. = 0; r. = 0
w.["int"] = 32; s.["int"] = 1; r.["int"] = 1;  w.["unsigned"] = 32; s.["unsigned"] = 0; r.["unsigned"] = 1
w.["long"] = lb; s.["long"] = 1; r.["long"] = 2;  w.["unsigned long"] = lb; s.["unsigned long"] = 0; r.["unsigned long"] = 2
w.["long long"] = 64; s.["long long"] = 1; r.["long long"] = 3;  w.["unsigned long long"] = 64; s.["unsigned long long"] = 0; r.["unsigned long long"] = 3
small = "0 1 2 3 7 100 255 65535 65536 1000000 2147483646 2147483647 -1 -2 -3 -100 -65536 -2147483647 -2147483648"
uns = "0 1 2 3 7 255 65536 2147483647 2147483648 4294967294 4294967295"
wideS = "4294967296 1099511627776 9223372036854775807 -4294967297 -9223372036854775807"; wideU = "4294967296 1099511627776 9223372036854775807 18446744073709551615"
ops = "+ - * / % & | ^ << >> < == >="
call random 1, 2, seed
lines = .array~new; wants = .array~new
do while lines~items < count
  ta = names[random(1, 6)]; tb = names[random(1, 6)]; a = pick(ta); b = pick(tb); op = word(ops, random(1, 13))
  if op == "<<" | op == ">>" then do
    rt = ta; tb = "int"; b = random(0, w.rt - 1)
    if s.rt, a < 0 then iterate
    if op == "<<" then r = a * 2 ** b; else r = a % 2 ** b
    if op == "<<", s.rt, \fits(r, rt) then iterate
    r = conv(r, rt); kind = rt
  end
  else do
    ct = common(ta, tb); x = conv(a, ct); y = conv(b, ct)
    if (op == "/" | op == "%"), y = 0 then iterate
    select
      when op == "+" then r = x + y
      when op == "-" then r = x - y
      when op == "*" then r = x * y
      when op == "/" then r = x % y
      when op == "%" then r = x // y
      when op == "&" then r = bits(x, y, "A")
      when op == "|" then r = bits(x, y, "O")
      when op == "^" then r = bits(x, y, "X")
      when op == "<" then r = x < y
      when op == "==" then r = x = y
      otherwise r = x >= y
    end
    if wordpos(op, "< == >=") > 0 then kind = "bool"
    else do
      kind = ct
      if wordpos(op, "& | ^") > 0 then r = conv(r, ct)
      else do; if s.ct, \fits(r, ct) then iterate; r = conv(r, ct); end
    end
  end
  shown = "r"; if kind == "bool" then shown = "int(r)"
  lines~append("  {" ta "a =" lit(a, ta)";" tb "b =" lit(b, tb)"; auto r = a" op "b; std::cout <<" shown '<< " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }')
  if kind == "bool" then wants~append(r "1u"); else wants~append(r (w.kind % 8) || word("u s", 1 + s.kind))
end
call put outc, "#include <iostream>" || "0a"x || "#include <type_traits>" || "0a"x || "int main(){" || "0a"x || lines~toString("L", "0a"x) || "0a"x || "}" || "0a"x
call put oute, wants~toString("L", "0a"x) || "0a"x
exit 0
put: procedure
  use arg file, text
  call SysFileDelete file; o = .stream~new(file); o~open("write replace"); o~charout(text); o~close
  return
pick: procedure expose w. s. small uns wideS wideU
  use arg t
  if random(1, 10) <= 3 then do; v = random(0, 999999999) * 2 + random(0, 147483647); if s.t, random(0, 1) then v = -v; return v; end
  if w.t = 64, pos("long long", t) > 0, random(1, 10) <= 4 then do; if s.t then return word(wideS, random(1, words(wideS))); return word(wideU, random(1, words(wideU))); end
  if s.t then return word(small, random(1, words(small)))
  return word(uns, random(1, words(uns)))
common: procedure expose w. s. r.
  use arg a, b
  if a == b then return a
  if s.a = s.b then do; if r.a > r.b then return a; return b; end
  if s.a then do; u = b; g = a; end; else do; u = a; g = b; end
  if r.u >= r.g then return u
  if w.g > w.u then return g
  if g == "int" then return "unsigned"
  return "unsigned" g
conv: procedure expose w. s.
  use arg v, t
  m = 2 ** w.t; v = v // m; if v < 0 then v = v + m
  if s.t, v >= m / 2 then v = v - m
  return v
fits: procedure expose w. s.
  use arg v, t
  if s.t then return v >= -(2 ** (w.t - 1)) & v < 2 ** (w.t - 1)
  return v >= 0 & v < 2 ** w.t
bits: procedure
  use arg x, y, how
  m = 2 ** 64; if x < 0 then x = x + m; if y < 0 then y = y + m
  out = 0; bit = 1
  do 64
    p = x // 2; q = y // 2
    select
      when how == "A" then z = p & q
      when how == "O" then z = p | q
      otherwise z = p \= q
    end
    if z then out = out + bit
    x = x % 2; y = y % 2; bit = bit * 2
  end
  return out
lit: procedure
  use arg v, t
  suffix = word(". u L UL LL ULL", wordpos(translate(t, "_", " "), "int unsigned long unsigned_long long_long unsigned_long_long")); if suffix == "." then suffix = ""
  if v = -2147483648, (t == "int" | t == "long") then return "(-2147483647" || suffix "- 1)"
  if v < 0 then return "("v || suffix")"
  return v || suffix
