/* OcReal.cls -- the doubles that are no ordinary number: infinity, NaN, -0.
 *  A value is held as an exact decimal, or as INF, -INF, NAN or -0.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-25.
 */
::requires "OcMirror.cls"
::options digits 60

::class OcReal public subclass OcMirror
::constant module_version "0.31"
::constant module_lastChanged "2026-12-26"

::constant oneNames "fabs floor ceil round trunc rint nearbyint sqrt exp exp2 expm1 log log2 log10 log1p sin cos tan asin acos atan sinh cosh tanh asinh acosh atanh cbrt"
::constant twoNames "pow fmod remainder atan2 hypot fmin fmax fdim copysign"
::constant askNames "isnan isinf isfinite isnormal signbit"
::constant otherNames "ldexp scalbn modf frexp fma lround llround lrint llrint nan"
::constant realNames "INFINITY=INF HUGE_VAL=INF HUGE_VALF=INF HUGE_VALL=INF NAN=NAN"

::constant limitReals "DBL_MAX=1.7976931348623157081E308 DBL_MIN=2.2250738585072013831E-308 DBL_EPSILON=2.2204460492503130808E-16 DBL_TRUE_MIN=4.9406564584124654418E-324 M_E=2.7182818284590452354 M_LN2=0.69314718055994530942 M_LN10=2.30258509299404568402 M_LOG2E=1.4426950408889634074 M_LOG10E=0.43429448190325182765 M_PI_2=1.57079632679489661923 M_PI_4=0.78539816339744830962 M_1_PI=0.31830988618379067154 M_2_PI=0.63661977236758134308 M_2_SQRTPI=1.12837916709551257390 M_SQRT2=1.41421356237309504880 M_SQRT1_2=0.70710678118654752440 CGFLOAT_MAX=1.7976931348623157081E308 CGFLOAT_MIN=2.2250738585072013831E-308"
::constant limitFloats "FLT_MAX=3.40282346638528859812E38 FLT_MIN=1.17549435082228750797E-38 FLT_EPSILON=1.1920928955078125E-7"
::constant limitInts "INT8_MAX=int:127 INT8_MIN=int:-128 UINT8_MAX=int:255 INT16_MAX=int:32767 INT16_MIN=int:-32768 UINT16_MAX=int:65535 INT32_MAX=int:2147483647 INT32_MIN=int:-2147483648 UINT32_MAX=uint:4294967295 INT64_MAX=long:9223372036854775807 INT64_MIN=long:-9223372036854775808 UINT64_MAX=ulong:18446744073709551615 INTPTR_MAX=long:9223372036854775807 INTPTR_MIN=long:-9223372036854775808 UINTPTR_MAX=ulong:18446744073709551615 INTMAX_MAX=long:9223372036854775807 SIZE_MAX=ulong:18446744073709551615 LLONG_MAX=long:9223372036854775807 LLONG_MIN=long:-9223372036854775808 ULLONG_MAX=ulong:18446744073709551615 PTRDIFF_MAX=long:9223372036854775807 DBL_DIG=int:15 FLT_DIG=int:6 DBL_MANT_DIG=int:53 FLT_MANT_DIG=int:24 DBL_MAX_EXP=int:1024 DBL_MAX_10_EXP=int:308 CHAR_BIT=int:8 FLT_RADIX=int:2 SCHAR_MAX=int:127 SCHAR_MIN=int:-128 NSPropertyListXMLFormat_v1_0=ulong:100 NSPropertyListBinaryFormat_v1_0=ulong:200 NSPropertyListOpenStepFormat=ulong:1 NSPropertyListImmutable=ulong:0 NSPropertyListMutableContainers=ulong:1 NSPropertyListMutableContainersAndLeaves=ulong:2 NSPointerFunctionsStrongMemory=ulong:0 NSPointerFunctionsWeakMemory=ulong:5 NSPointerFunctionsObjectPersonality=ulong:0 NSPointerFunctionsObjectPointerPersonality=ulong:512 NSPointerFunctionsCopyIn=ulong:65536 NSMapTableStrongMemory=ulong:0 NSMapTableWeakMemory=ulong:5 NSMapTableCopyIn=ulong:65536 NSMapTableObjectPointerPersonality=ulong:512 NSHashTableStrongMemory=ulong:0 NSHashTableWeakMemory=ulong:5 NSHashTableObjectPointerPersonality=ulong:512 NSOperationQueuePriorityVeryLow=long:-8 NSOperationQueuePriorityLow=long:-4 NSOperationQueuePriorityNormal=long:0 NSOperationQueuePriorityHigh=long:4 NSOperationQueuePriorityVeryHigh=long:8 NSQualityOfServiceUserInteractive=long:33 NSQualityOfServiceUserInitiated=long:25 NSQualityOfServiceUtility=long:17 NSQualityOfServiceBackground=long:9 NSQualityOfServiceDefault=long:-1 NSAttributedStringEnumerationReverse=ulong:2 NSAttributedStringEnumerationLongestEffectiveRangeNotRequired=ulong:1048576 NSDiacriticInsensitiveSearch=ulong:128 NSOperationQueueDefaultMaxConcurrentOperationCount=long:-1"
::method moreConstant unguarded
  use strict arg w
  p = (" "self~limitReals" ")~pos(" "w"="); if p > 0 then return .OcV~new("double", .OcFloat~round(self~limitReals~substr(p + w~length + 1)~word(1)))
  p = (" "self~limitFloats" ")~pos(" "w"="); if p > 0 then return .OcV~new("float", .OcFloat~round(self~limitFloats~substr(p + w~length + 1)~word(1), 24))
  p = (" "self~limitInts" ")~pos(" "w"="); if p > 0 then do; parse value self~limitInts~substr(p + w~length + 1)~word(1) with t ":" v; return .OcV~new(t, v); end
  return self~moreConstant:super(w)

::method odd private unguarded                    /* INF -INF NAN -0 */
  use strict arg v
  return wordpos(v, "INF -INF NAN -0") > 0
::method below private unguarded                  /* the sign bit */
  use strict arg v
  return v~left(1) == "-"
::method size2 private unguarded                  /* so that Rexx can compare it */
  use strict arg v
  if v == "INF" then return "1E+400"
  if v == "-INF" then return "-1E+400"
  return v
::method isReal private unguarded
  use strict arg w
  if wordpos(w, self~oneNames self~twoNames self~otherNames) > 0 then return w
  if w~right(1) == "f" | w~right(1) == "l" then if w \== "modf" then do
    b = w~left(w~length - 1); if wordpos(b, self~oneNames self~twoNames self~otherNames) > 0 then return b
  end
  return ""
::constant builtins "__builtin_popcount __builtin_popcountl __builtin_popcountll __builtin_clz __builtin_clzl __builtin_clzll __builtin_ctz __builtin_ctzl __builtin_ctzll __builtin_parity __builtin_ffs ffs __builtin_expect __builtin_unreachable __builtin_trap abort __builtin_bswap16 __builtin_bswap32 __builtin_bswap64 llabs __assert_here"
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~builtins) > 0 then return .true
  if wordpos(w, self~askNames) > 0 then return .true
  if self~isReal(w) \== "" then return .true
  return self~cFunction:super(w)

/* the four sums, and comparing, when a value is not ordinary: "" says it is */
::method oddSum unguarded
  use strict arg op, x, y
  select case op
    when "+", "-" then do
      if op == "-" then y = self~turned(y)
      if x == "NAN" | y == "NAN" then return "NAN"
      if x~right(3) == "INF" & y~right(3) == "INF" then do; if x == y then return x; return self~nan("infinity less infinity"); end
      if x~right(3) == "INF" then return x
      if y~right(3) == "INF" then return y
      if x == "-0" & y == "-0" then return "-0"
      return ""
    end
    when "*" then do
      if x == "NAN" | y == "NAN" then return "NAN"
      s = ""; if self~below(x) \= self~below(y) then s = "-"
      if x~right(3) == "INF" | y~right(3) == "INF" then do
        if x~right(3) \== "INF" then if x = 0 then return self~nan("0 times infinity")
        if y~right(3) \== "INF" then if y = 0 then return self~nan("infinity times 0")
        return s"INF"
      end
      if x = 0 | y = 0 then do; if s == "" then return 0; return "-0"; end
      return ""
    end
    otherwise do                                            /* / */
      if x == "NAN" | y == "NAN" then return "NAN"
      s = ""; if self~below(x) \= self~below(y) then s = "-"
      if x~right(3) == "INF" then do; if y~right(3) == "INF" then return self~nan("infinity by infinity"); return s"INF"; end
      if y~right(3) == "INF" then do; if s == "" then return 0; return "-0"; end
      if y = 0 then do
        if x = 0 then return self~nan("0.0 by 0.0")
        self~note("DIVISION_BY_ZERO", "a double divided by 0.0 is" s || "inf: it does not stop the program"); return s"INF"
      end
      if x = 0 then do; if s == "" then return 0; return "-0"; end
      return ""
    end
  end
::method turned private unguarded
  use strict arg v
  if v == "NAN" then return v
  if self~below(v) then return v~substr(2)
  if v = 0 then return "-0"
  return "-"v
::method negative unguarded
  use strict arg v
  return self~turned(v)
::method nan private unguarded
  use strict arg what
  self~note("NOT_A_NUMBER", what "is NaN, and every sum with it is NaN too")
  return "NAN"
::method oddCompare unguarded
  use strict arg op, x, y
  if x == "NAN" | y == "NAN" then return op == "!="
  numeric digits 420
  x = self~size2(x); y = self~size2(y)
  select case op
    when "==" then return x = y
    when "!=" then return x \= y
    when "<" then return x < y
    when ">" then return x > y
    when "<=" then return x <= y
    otherwise return x >= y
  end

/* ---- the functions ---- */
::method callC unguarded
  use strict arg w, nodes
  if wordpos(w, self~askNames) > 0 then do
    v = self~convert(self~eval(nodes[1]), "double"); r = 0
    select case w
      when "isnan" then r = v == "NAN"
      when "isinf" then do; r = v~right(3) == "INF"; if v == "-INF" then r = 1; end
      when "isfinite" then r = v \== "NAN" & v~right(3) \== "INF"
      when "isnormal" then do; r = 0; if v \== "NAN" & v~right(3) \== "INF" then do; numeric digits 420; r = abs(v) >= 2.2250738585072014E-308; end; end
      otherwise r = self~below(v)
    end
    return .OcV~new("int", r)
  end
  if wordpos(w, self~builtins) > 0 then return self~builtC(w, nodes)
  b = self~isReal(w)
  if b == "" then return self~callC:super(w, nodes)
  a = .array~new; do n over nodes; a~append(self~eval(n)); end
  need = 1; if wordpos(b, self~twoNames "ldexp scalbn modf frexp") > 0 then need = 2; if b == "fma" then need = 3
  if a~items \= need then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  if wordpos(b, "modf frexp nan") > 0 then return self~sendWith("r_" || b, .array~of(a))
  t = "double"; if b \== w & w~right(1) == "f" then t = "float"
  x = self~convert(a[1], "double"); if need > 1 then y = self~convert(a[2], "double"); else y = 0
  if wordpos(b, "lround llround lrint llrint") > 0 then do
    if x == "NAN" | x~right(3) == "INF" then self~refuse("UB_CONVERSION", w "of" .OcFloat~shortest(x) || ": C does not say what happens")
    numeric digits 420; i = x % 1; d = abs(x - i)
    if b~right(5) == "round" then do; if d >= 0.5 then i = i + x~sign; end
    else if d > 0.5 | (d = 0.5 & i // 2 \= 0) then i = i + x~sign
    return .OcV~new("long", self~convert(.OcV~new("double", i), "long"))
  end
  if b == "fma" then v = self~fma(x, y, self~convert(a[3], "double"))
  else v = self~worked(b, x, y)
  if v == "" then do                                      /* an ordinary case */
    if b == "nearbyint" then b = "rint"
    k = .array~of(.OcN~new("ready", 0, .OcV~new("double", x))); if need > 1 then k~append(.OcN~new("ready", 0, .OcV~new("double", y)))
    v = self~callC:super(b, k)~v
  end
  if v = 0 & v \== "-0" then v = 0
  if t == "float" then v = .OcFloat~round(v, 24)
  return .OcV~new(t, v)
::method builtC private unguarded
  use strict arg w, nodes
  if w == "abort" | w == "__builtin_trap" then self~refuse("ABORT", "the program stops itself with" w)
  if w == "__builtin_unreachable" then self~refuse("UNREACHABLE", "a place the program promised never to reach")
  if w == "__assert_here" then do
    if \self~truth(self~eval(nodes[1])) then self~refuse("ASSERT", "assert(" || nodes[2]~a || ") does not hold: the program stops here with abort")
    return .OcV~new("void", .nil)
  end
  x = self~eval(nodes[1])
  if w == "__builtin_expect" then do; if nodes~items > 1 then self~eval(nodes[2]); return .OcV~new("long", self~convert(x, "long")); end
  if w == "llabs" then do; v = self~convert(x, "long"); if v = -9223372036854775808 then self~refuse("UB_OVERFLOW", "llabs of the smallest number"); return .OcV~new("long", abs(v)); end
  n = 32; if w~right(1) == "l" | w~right(2) == "64" then n = 64; if w~right(2) == "16" then n = 16
  t = "uint"; if n = 64 then t = "ulong"; if n = 16 then t = "ushort"
  v = self~convert(x, t); b = v~d2x(n % 4)~x2b
  if w~pos("bswap") > 0 then return .OcV~new(t, v~d2c(n % 8)~reverse~c2d)
  if v = 0 & (w~pos("clz") > 0 | w~pos("ctz") > 0) then self~refuse("UB_SHIFT", w "of 0: C does not say what it gives")
  select
    when w~pos("popcount") > 0 then r = b~countStr("1")
    when w~pos("parity") > 0 then r = b~countStr("1") // 2
    when w~pos("clz") > 0 then r = b~pos("1") - 1
    when w~pos("ctz") > 0 then r = n - b~lastPos("1")
    otherwise do; r = 0; if v \= 0 then r = n - b~lastPos("1") + 1; end
  end
  return .OcV~new("int", r)
::method worked private unguarded                 /* the value, or "" for the plain case */
  use strict arg f, x, y
  numeric digits 80
  if wordpos(f, self~oneNames) > 0 then do
    if x == "NAN" then return x
    inf = x~right(3) == "INF"; low = self~below(x)
    if x = 0 then do                                    /* 0 or -0 */
      if wordpos(f, "floor ceil round trunc rint nearbyint sqrt expm1 log1p sin tan asin atan sinh tanh asinh atanh cbrt") > 0 then return x
      if f == "fabs" | f == "acosh" then if f == "fabs" then return 0; else return self~nan("acosh of 0")
      if wordpos(f, "exp exp2 cos cosh") > 0 then return 1
      if wordpos(f, "log log2 log10") > 0 then do; self~note("DIVISION_BY_ZERO", f "of 0 is -inf"); return "-INF"; end
      return ""                                          /* acos */
    end
    if inf then do
      if wordpos(f, "sin cos tan asin acos atanh") > 0 then return self~nan(f "of infinity")
      if \low then do; if f == "atan" then return .OcFloat~round(self~PI / 2); if f == "tanh" then return 1; return "INF"; end
      if wordpos(f, "sqrt log log2 log10 log1p acosh") > 0 then return self~nan(f "of -infinity")
      if wordpos(f, "exp exp2") > 0 then return 0
      if f == "expm1" | f == "tanh" then return -1
      if f == "atan" then return .OcFloat~round(-self~PI / 2)
      if f == "fabs" | f == "cosh" then return "INF"
      return x
    end
    select
      when wordpos(f, "sqrt log log2 log10") > 0 & low then return self~nan(f "of a number below 0")
      when wordpos(f, "asin acos") > 0 then do; if abs(x) > 1 then return self~nan(f "of a number beyond 1"); return ""; end
      when wordpos(f, "floor ceil round trunc rint nearbyint") > 0 then do
        numeric digits 1100; i = x % 1; d = abs(x - i)
        select case f
          when "floor" then if low & d > 0 then i = i - 1
          when "ceil" then if \low & d > 0 then i = i + 1
          when "round" then if d >= 0.5 then i = i + x~sign
          when "trunc" then nop
          otherwise if d > 0.5 | (d = 0.5 & i // 2 \= 0) then i = i + x~sign
        end
        if i = 0 & low then return "-0"
        return i
      end
      when wordpos(f, "exp sinh cosh") > 0 & abs(x) > 745.2 then do
        if f == "exp" then do; if low then return 0; return "INF"; end
        if f == "sinh" & low then return "-INF"; return "INF"
      end
      when f == "exp" then return .OcFloat~round(self~e2(x))
      when f == "sinh" & abs(x) < 0.01 then do; s = x; t = x; do i = 1 to 20; t = t * x * x / ((2 * i) * (2 * i + 1)); s = s + t; end; return .OcFloat~round(s); end
      when f == "sinh" then return .OcFloat~round((self~e2(x) - self~e2(-x)) / 2)
      when f == "cosh" then return .OcFloat~round((self~e2(x) + self~e2(-x)) / 2)
      when f == "exp2" then do
        if x > 1100 then return "INF"; if x < -1100 then return 0
        numeric digits 420; k = x % 1; if k >= 0 then p = 2 ** k; else p = 1 / 2 ** (-k)
        return .OcFloat~round(p * self~e2((x - k) * self~LN2))
      end
      when f == "expm1" then do
        if x > 745.2 then return "INF"; if x < -100 then return -1
        if abs(x) > 0.5 then return .OcFloat~round(self~e2(x) - 1)
        s = x; t = x; do i = 2 to 80; t = t * x / i; s = s + t; end; return .OcFloat~round(s)
      end
      when f == "log1p" then do
        if x = -1 then return "-INF"; if x < -1 then return self~nan("log1p below -1")
        if abs(x) > 0.1 then return .OcFloat~round(self~ln(1 + x))
        z = x / (2 + x); q = z * z; s = 0; t = z; do i = 1 by 2 to 120; s = s + t / i; t = t * q; end; return .OcFloat~round(2 * s)
      end
      when f == "asinh" then do; r = self~worked("log1p", .OcFloat~round(0), 0); u = abs(x); if u < 1e-8 then return x; return .OcFloat~round(x~sign * self~ln(u + self~sqrt2(u * u + 1))); end
      when f == "acosh" then do; if x < 1 then return self~nan("acosh below 1"); if x = 1 then return 0; return .OcFloat~round(self~ln(x + self~sqrt2(x * x - 1))); end
      when f == "atanh" then do
        if abs(x) > 1 then return self~nan("atanh beyond 1"); if abs(x) = 1 then do; if low then return "-INF"; return "INF"; end
        return .OcFloat~round(self~ln((1 + x) / (1 - x)) / 2)
      end
      otherwise return ""
    end
  end
  /* two numbers */
  lx = self~below(x); ly = self~below(y); ix = x~right(3) == "INF"; iy = y~right(3) == "INF"; nx = x == "NAN"; ny = y == "NAN"
  select case f
    when "fmin", "fmax" then do
      if nx then return y; if ny then return x
      more = self~oddCompare(">", x, y); if f == "fmin" then more = self~oddCompare("<", x, y)
      if more then return x; if self~oddCompare("==", x, y) then do; if (f == "fmax") = lx then return y; return x; end
      return y
    end
    when "copysign" then do; if nx then return x; if lx \= ly then return self~turned(x); return x; end
    when "hypot" then do; if ix | iy then return "INF"; if nx | ny then return "NAN"; if x = 0 & y = 0 then return 0; return ""; end
    when "fdim" then do; if nx | ny then return "NAN"; if self~oddCompare("<=", x, y) then return 0; return self~sum("-", x, y); end
    when "pow" then do
      if \ny & \iy then if y = 0 then return 1
      if \nx & \ix then if x = 1 then return 1
      if nx | ny then return "NAN"
      whole = 0; odd = 0; numeric digits 1100; if \iy then do; whole = y = y % 1; if whole then odd = (y % 1) // 2 \= 0; end
      if iy then do
        if ix then do; if ly then return 0; return "INF"; end
        if abs(x) = 1 then return 1
        if (abs(x) > 1) \= ly then return "INF"; return 0
      end
      if ix | x = 0 then do
        big = ix \= ly; s = ""; if lx & odd then s = "-"
        if big then do; if \ix then self~note("DIVISION_BY_ZERO", "0 to a negative power is" s || "inf"); return s"INF"; end
        if s == "" then return 0; return "-0"
      end
      if lx & \whole then return self~nan("a number below 0 to a fraction")
      numeric digits 80
      k = y * self~ln(abs(x)); s = 1; if lx & odd then s = -1
      if k > 720 then do; if s = 1 then return "INF"; return "-INF"; end
      if k < -760 then do; if s = 1 then return 0; return "-0"; end
      if whole & abs(y) <= 1000 then do; numeric digits 1100; if y > 0 then return .OcFloat~round(x ** (y % 1)); return .OcFloat~round(1 / x ** (-(y % 1))); end
      return .OcFloat~round(s * self~e2(k))
    end
    when "fmod", "remainder" then do
      if nx | ny then return "NAN"
      if ix then return self~nan(f "of infinity")
      if \iy then if y = 0 then return self~nan(f "by 0")
      if iy then return x
      numeric digits 1100; r = x // y
      if f == "remainder" then do; q = (x - r) / y; if abs(r) * 2 > abs(y) | (abs(r) * 2 = abs(y) & q // 2 \= 0) then r = r - x~sign * abs(y); end
      if r = 0 then do; if lx then return "-0"; return 0; end
      return .OcFloat~round(r)
    end
    when "atan2" then do
      if nx | ny then return "NAN"
      p = self~PI; s = 1; if lx then s = -1
      select                                              /* here x is the first argument, the height */
        when ix & iy then do; if ly then return .OcFloat~round(s * 3 * p / 4); return .OcFloat~round(s * p / 4); end
        when ix then return .OcFloat~round(s * p / 2)
        when iy & \ly then do; if lx then return "-0"; return 0; end
        when iy then return .OcFloat~round(s * p)
        when x = 0 then do; if ly then return .OcFloat~round(s * p); return x; end
        otherwise return ""
      end
    end
    when "ldexp", "scalbn" then do
      if nx | ix then return x; if x = 0 then return x
      n = y % 1; if n > 2200 then n = 2200; if n < -2200 then n = -2200
      numeric digits 1100; if n >= 0 then return .OcFloat~round(x * 2 ** n); return .OcFloat~round(x / 2 ** (-n))
    end
    otherwise return ""
  end
::method e2 private unguarded                     /* e to the x, for any x that is not absurd */
  use strict arg x
  numeric digits 80
  k = (x / self~LN2)~format(, 0); r = x - k * self~LN2; s = 1; t = 1
  do i = 1 to 90; t = t * r / i; s = s + t; if abs(t) < 1e-75 then leave; end
  if k < 0 then return s / 2 ** (-k)
  return s * 2 ** k
::method sum private unguarded
  use strict arg op, x, y
  v = self~oddSum(op, x, y); if v \== "" then return v
  numeric digits 1100
  select case op
    when "+" then v = x + y
    when "-" then v = x - y
    otherwise v = x * y
  end
  return .OcFloat~round(v)
::method fma private unguarded
  use strict arg x, y, z
  if self~odd(x) | self~odd(y) | self~odd(z) | x = 0 | y = 0 then return self~sum("+", self~sum("*", x, y), z)
  numeric digits 2200; return .OcFloat~round(x * y + z)
::method r_modf private unguarded
  use strict arg a
  x = self~convert(a[1], "double"); p = a[2]
  select
    when x == "NAN" then do; i = x; f = x; end
    when x~right(3) == "INF" then do; i = x; f = 0; if self~below(x) then f = "-0"; end
    otherwise do; numeric digits 1100; i = x % 1; f = x - i; if self~below(x) then do; if i = 0 then i = "-0"; if f = 0 then f = "-0"; end; end
  end
  self~store(self~pointed(p), .OcV~new("double", i)); return .OcV~new("double", f)
::method r_frexp private unguarded
  use strict arg a
  x = self~convert(a[1], "double"); e = 0
  if \self~odd(x) then if x \= 0 then do
    numeric digits 1100
    do while abs(x) >= 1; x = x / 2; e = e + 1; end
    do while abs(x) < 0.5; x = x * 2; e = e - 1; end
    x = .OcFloat~round(x)
  end
  self~store(self~pointed(a[2]), .OcV~new("int", e)); return .OcV~new("double", x)
::method r_nan private unguarded
  use strict arg a
  return .OcV~new("double", "NAN")
