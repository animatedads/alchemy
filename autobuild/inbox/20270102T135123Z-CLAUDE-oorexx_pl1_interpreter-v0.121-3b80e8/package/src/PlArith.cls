/* PlArith.cls - conversion and arithmetic of the Rexxmas PL/I interpreter.  */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/* The precision rules are those of the PL/I language reference: the result   */
/* of a fixed-point operation has a precision worked out from its operands,   */
/* and a value that does not fit it raises FIXEDOVERFLOW.                     */
::options digits 80 novalue error
::requires "PlRuntime.cls"
::requires "PlMaths.cls"

::class PlArith public mixinclass Object
::attribute datesOn unguarded        -- a variable with DATE is honoured
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* binary digits that hold p decimal digits: CEIL(p*3.32) */
::method ceil332
  use arg p
  if p < 0 then return -((-p * 332 + 99) % 100)
  return (p * 332 + 99) % 100

/* decimal digits that hold p binary digits: CEIL(p/3.32) */
::method decDigits
  use arg p
  if p < 0 then return -((-p * 100 + 331) % 332)
  return (p * 100 + 331) % 332

::method maxP
  use arg base
  if base == "BIN" then return self~dialect~maxFixedBin
  return self~dialect~maxFixedDec

/* the most digits of a result whose operands have these precisions */
::method calcP
  use arg base, p1, p2 = 0
  if base == "BIN" then do
    n = self~dialect~calcFixedBin
    if p1 > n | p2 > n then return self~dialect~maxFixedBin
    return n
  end
  n = self~dialect~calcFixedDec
  if p1 > n | p2 > n then return self~dialect~maxFixedDec
  return n

::method truncScale
  use arg v, base, q
  if base == "DEC" then do
    if q >= 0 then return v~trunc(q)
    f = 10 ** (-q)
    return (v / f)~trunc * f
  end
  if q = 0 then return v~trunc
  if q > 0 then do
    f = 2 ** q
    return (v * f)~trunc / f
  end
  f = 2 ** (-q)
  return (v / f)~trunc * f

/* round to d significant digits: the multiplication does the rounding */
::method roundSig
  use arg v, d
  numeric digits d
  return v * 1

/* decimal digits that a floating-point value is printed with: its precision */
::method floatDigits
  use arg t
  if t~base == "BIN" then return max(1, self~decDigits(t~p))
  return t~p

/* decimal digits that a floating-point value is kept with: short, long or   */
/* extended storage, whatever smaller precision was asked for                 */
::method storeDigits
  use arg t
  select case self~dialect~floatBytes(t)
    when 4 then return 7
    when 8 then return 16
    otherwise return 33
  end

/* ------------------------------------------------------ to arithmetic */
::method bitToNum
  use arg bits
  v = 0
  do ch over bits~makeArray("")
    v = v * 2 + ch
  end
  return v

::method charToNum
  use arg s
  do forever
    t = s~strip
    if t == "" then return 0
    /* no blank between the sign and the number (LR, Source-to-target rules, CHARACTER); Rexx would take it */
    if t~pos(" ") = 0 then if t~datatype("N") then if t~verify("0123456789+-.Ee") = 0 then return t * 1
    u = t~upper
    /* -101.1B, 1D3: the other forms of a constant, with a sign */
    sign = 1
    if u \== "" then if "+-"~pos(u~left(1)) > 0 then do
      if u~left(1) == "-" then sign = -1
      u = u~substr(2)
    end
    c = plNumber(u)
    if c \== .nil then return sign * c[1]
    u = t~upper
    if u~right(1) == "I" then do
      /* a complex number in a string: a real target takes its real part (LR, CHARACTER as source) */
      pair = self~cplxText(t)
      if pair \== .nil then do
        self~note("IMAGINARY_LOST", "the character string '"s"' is a complex number and a real one is wanted: the imaginary part is ignored")
        return pair[1]
      end
    end
    bad = t~verify("0123456789+-.E")
    if bad = 0 then bad = 1
    extra = .directory~new
    extra~onsource = s
    extra~onchar = t~subchar(bad)
    r = self~raiseCond("CONVERSION", 612, "the character string '"s"' is not a number", extra)
    s = r~onsource
  end

::method arithOf
  use arg val, toTarget = .false
  t = val~t
  k = t~kind
  if k == "FIXED" | k == "FLOAT" then return val
  if k == "PIC" then do
    if t~pic~isFloat then return .PlVal~new(val~v, .PlType~float("DEC", t~p))
    if t~pic~numeric then return .PlVal~new(val~v * 1, .PlType~fixed("DEC", t~p, t~q))
    return self~arithOf(.PlVal~new(val~v, .PlType~char(val~v~length)))
  end
  if k == "CHAR" then do
    n = self~charToNum(val~v)
    mp = self~dialect~maxFixedDec
    tn = n~trunc
    if tn \= n then self~note("FRACTION_LOST", "the character string '"val~v"' used in arithmetic becomes FIXED DECIMAL("mp",0): its fraction is cut off")
    tt = .PlType~fixed("DEC", mp, 0)
    return .PlVal~new(self~fitFixed(tn, tt, "expr"), tt)
  end
  if k == "BIT" then do
    /* the bits that are too many on the left are ignored; SIZE when one of them is 1 (LR, Source-to-target rules, BIT) */
    mb = self~dialect~maxFixedBin
    /* PL/I (F) reads a bit string that is assigned to a number as an integer of 56 bits (Reference Manual, section F) */
    if toTarget then if self~dialect~name == "f" then mb = 56
    tt = .PlType~fixed("BIN", mb, 0)
    bits = val~v
    if bits~length > mb then do
      if bits~left(bits~length - mb)~pos("1") > 0 then do
        if self~isEnabled("SIZE") then self~raiseCond("SIZE", 340, "a bit string of" bits~length "bits does not fit" tt~text)
        self~note("SIZE_LOST", "a bit string of" bits~length "bits is used as a number: only its last" mb "bits count, and a 1 before them is lost; SIZE is not enabled, so nothing is said")
      end
      bits = bits~right(mb)
    end
    return .PlVal~new(self~bitToNum(bits), tt)
  end
  if k == "ORD" then self~refuse("TYPE", "an" t~text "value is no number: use BINARYVALUE(x)")
  if k == "CPLX" then self~refuse("TYPE", "a" t~text "value cannot be used here; take REAL(...) or IMAG(...) of it")
  self~refuse("TYPE", (t~kind == "ENTRY" | t~kind == "OFFSET")~?("an", "a") t~text "value cannot be used in arithmetic")

/* ------------------------------------------------------------- COMPLEX */
::method cplxOf
  use arg re, im, partType
  return .PlVal~new(re im, .PlType~complexOf(partType))

::method realPart
  use arg val
  if val~t~kind == "CPLX" then return .PlVal~new(val~v~word(1), val~t~partType)
  return self~arithOf(val)

/* a real value gets an imaginary part of zero of the same type */
::method imagPart
  use arg val
  if val~t~kind == "CPLX" then return .PlVal~new(val~v~word(2), val~t~partType)
  return .PlVal~new(0, self~arithOf(val)~t)

/* the real part, for a target that is real: the imaginary part is ignored */
::method dropImag
  use arg val, target
  if val~v~word(2) \= 0 then self~note("IMAGINARY_LOST", "a COMPLEX value becomes" target": its imaginary part" self~plain(val~v~word(2)) "is ignored")
  return self~realPart(val)

/* LR, REAL and COMPLEX: the formulas for product and quotient */
::method cplxArith
  use arg op, a, b
  ar = self~realPart(a)
  ai = self~imagPart(a)
  br = self~realPart(b)
  bi = self~imagPart(b)
  if op == "+" | op == "-" then do
    x = self~arith2(op, ar, br)
    y = self~arith2(op, ai, bi)
    return self~cplxOf(x~v, y~v, x~t)
  end
  if op == "*" then do
    ac = self~arith2("*", ar, br)
    bd = self~arith2("*", ai, bi)
    bc = self~arith2("*", ai, br)
    ad = self~arith2("*", ar, bi)
    x = self~fitType(ac~v - bd~v, ac~t)
    y = self~fitType(bc~v + ad~v, ac~t)
    return self~cplxOf(x~v, y~v, x~t)
  end
  if br~v = 0 & bi~v = 0 then do
    if \self~isEnabled("ZERODIVIDE") then self~refuse("UNDEFINED", "division by zero with ZERODIVIDE disabled: the result is undefined")
    self~raiseCond("ZERODIVIDE", 320, "division by zero")
  end
  if ar~t~kind == "FIXED" & br~t~kind == "FIXED" then,
    self~refuse("UNSUPPORTED", "division of" a~t~text "by" b~t~text": the manual gives the formula and not the precision of its steps for fixed point. Make one operand FLOAT")
  t = self~arith2("*", ar, br)~t
  c = self~toFloat(br~v, t)
  d = self~toFloat(bi~v, t)
  p = self~toFloat(ar~v, t)
  q = self~toFloat(ai~v, t)
  den = self~toFloat(self~toFloat(c * c, t) + self~toFloat(d * d, t), t)
  /* the squares of small numbers may be too small for the machine */
  if den = 0 | den < 1E-70 then self~refuse("UNSUPPORTED", "the divisor" c d"I is so small that its square may not be held by the machine")
  x = self~toFloat(self~toFloat(self~toFloat(p * c, t) + self~toFloat(q * d, t), t) / den, t)
  y = self~toFloat(self~toFloat(self~toFloat(q * c, t) - self~toFloat(p * d, t), t) / den, t)
  return self~cplxOf(x, y, t)

/* x ** n with x COMPLEX and n a real whole number of FIXED type */
::method cplxPower
  use arg a, b, constExp
  whole = .false
  if b~t~kind \== "CPLX" then do
    b = self~arithOf(b)
    whole = (b~t~kind == "FIXED" & b~t~q = 0)
  end
  if \whole | a~t~kind \== "CPLX" then do
    /* x ** y is EXP(y * LOG(x)), with the principal value of LOG (LR, table of special cases) */
    numeric digits 40
    ar = self~realPart(a)
    ai = self~imagPart(a)
    br = self~realPart(b)
    bi = self~imagPart(b)
    ct = self~commonArith(.array~of(ar, br))
    t = .PlType~float(ct~base, max(self~floatPrec(ar~t, ct~base), self~floatPrec(br~t, ct~base)))
    if ar~v = 0 & ai~v = 0 then do
      if br~v > 0 & bi~v = 0 then return self~cplxOf(0, 0, t)
      self~raiseError(1550, "zero raised to a COMPLEX power whose real part is not above zero, or whose imaginary part is not zero")
    end
    parse value self~complexMath("LOG", ar~v, ai~v, t) with lr li
    parse value self~complexMath("EXP", lr * br~v - li * bi~v, lr * bi~v + li * br~v, t) with re im
    return self~cplxOf(self~toFloat(re, t), self~toFloat(im, t), t)
  end
  re = a~v~word(1)
  im = a~v~word(2)
  n = b~v
  ta = a~t~partType
  if re = 0 & im = 0 & n <= 0 then self~raiseError(1550, "zero raised to the power" self~plain(n) "has no value")
  exact = .false
  if constExp & ta~kind == "FIXED" & n > 0 then do
    p = (ta~p + 1) * n - 1
    if p <= self~calcP(ta~base, ta~p) then do
      exact = .true
      t = .PlType~fixed(ta~base, p, ta~q * n)
    end
  end
  if \exact then t = .PlType~float(ta~base, ta~p)
  x = 1
  y = 0
  k = n~abs
  do while k > 0
    if k // 2 = 1 then do
      z = x * re - y * im
      y = x * im + y * re
      x = z
    end
    k = k % 2
    if k > 0 then do
      z = re * re - im * im
      im = 2 * re * im
      re = z
      if \exact then do
        re = self~toFloat(re, t)
        im = self~toFloat(im, t)
      end
    end
  end
  if n < 0 then do
    den = x * x + y * y
    x = x / den
    y = -y / den
  end
  x = self~fitType(x, t)
  y = self~fitType(y, t)
  return self~cplxOf(x~v, y~v, t)

/* "38+27I" as (real, imaginary), each an array (value, type), or .nil. */
::method cplxText
  use arg s
  s = s~strip~upper
  if s == "" | s~verify("0123456789+-.EBI") > 0 then return .nil
  re = "0"
  im = "0"
  if s~right(1) \== "I" then re = s
  else do
    s = s~left(s~length - 1)
    cut = 0
    do i = s~length to 2 by -1
      if "+-"~pos(s~subchar(i)) > 0 then if s~subchar(i - 1) \== "E" then do
        cut = i
        leave
      end
    end
    if cut = 0 then im = s
    else do
      re = s~left(cut - 1)
      im = s~substr(cut)
    end
  end
  re = self~partText(re)
  im = self~partText(im)
  if re == .nil | im == .nil then return .nil
  return .array~of(re, im)

::method partText
  use arg s
  if s~datatype("N") then return s * 1
  sign = 1
  if "+-"~pos(s~left(1)) > 0 & s \== "" then do
    if s~left(1) == "-" then sign = -1
    s = s~substr(2)
  end
  c = plNumber(s)
  if c == .nil then return .nil
  return sign * c[1]

::method convertCplx
  use arg val, t
  s = val~t
  pt = t~partType
  if s~kind == "CHAR" | (s~kind == "PIC" & \s~isArith) then do
    text = val~v
    do forever
      if text~strip == "" then return "0 0"
      pair = self~cplxText(text)
      if pair \== .nil then leave
      extra = .directory~new
      extra~onsource = text
      bad = text~upper~verify("0123456789+-.EBI ")
      if bad = 0 then bad = 1
      extra~onchar = text~subchar(bad)
      r = self~raiseCond("CONVERSION", 612, "the character string '"text"' is not a complex expression", extra)
      text = r~onsource
    end
    if pt~kind == "FLOAT" then return self~toFloat(pair[1], pt) self~toFloat(pair[2], pt)
    return self~fitFixed(pair[1], pt, "assign") self~fitFixed(pair[2], pt, "assign")
  end
  return self~convert(self~realPart(val), pt) self~convert(self~imagPart(val), pt)

/* make v a value of the fixed type t; ctx is expr (FIXEDOVERFLOW), assign (SIZE), */
/* decimal (a FIXED DECIMAL value is assigned) or given (MULTIPLY(x, y, p, q) and its like) */
::method fitFixed
  use arg v, t, ctx
  base = t~base
  v = self~truncScale(v, base, t~q)
  lim = t~limit
  if t~unsigned == 1 then do
    if v >= 0 & v < lim then return v
  end
  else if v~abs < lim then return v
  d = self~dialect
  if ctx == "given" then do
    /* LR, MULTIPLY: too big for p, and yet within the most digits there are: it is cut, and only SIZE says so */
    if base == "BIN" | d~givenOverflowRaises | v~abs >= 10 ** (self~maxP("DEC") - t~q) then ctx = "expr"
  end
  if ctx == "expr" then if base == "BIN" & \d~binaryOverflowRaises then do
    /* LR, FIXEDOVERFLOW: "not raised for FIXED BINARY operations". The register holds its low bits */
    if "31 32 63 64"~wordPos(t~p) = 0 then,
      self~refuse("UNDEFINED", "a binary result" self~plain(v) "needs more than" t~text", and FIXEDOVERFLOW is not raised for FIXED BINARY: what the real program holds now is undefined")
    if self~isEnabled("SIZE") then self~raiseCond("SIZE", 340, self~plain(v) "does not fit" t~text)
    w = self~wrapped(v, t)
    self~note("BINARY_OVERFLOW", "the binary result" self~plain(v) "does not fit" t~text "and becomes" self~plain(w)": FIXEDOVERFLOW is raised for FIXED DECIMAL only, so the program is not told. Write (SIZE): before the block to have it found")
    return w
  end
  if ctx == "expr" then do
    if \self~isEnabled("FIXEDOVERFLOW") then,
      self~refuse("UNDEFINED", "a fixed-point result" self~plain(v) "needs more than" t~text "and FIXEDOVERFLOW is disabled: what the real program holds now is undefined")
    self~raiseCond("FIXEDOVERFLOW", 310, "the fixed-point result" self~plain(v) "does not fit the precision ("t~p","t~q") that the language rules give it")
  end
  if d~assignOverflowRaises then self~raiseCond("FIXEDOVERFLOW", 310, self~plain(v) "does not fit" t~text": high-order digits would be lost")
  if self~isEnabled("SIZE") then self~raiseCond("SIZE", 340, self~plain(v) "does not fit" t~text)
  else if ctx == "decimal" & base == "DEC" & d~decimalAssignRaises then if self~isEnabled("FIXEDOVERFLOW") then,
    self~raiseCond("FIXEDOVERFLOW", 310, self~plain(v) "does not fit" t~text": high-order digits would be lost, and the compiler option DECIMAL(FOFLONASGN), which is the default, has that found")
  if base == "DEC" then do
    a = v~abs
    w = a - (a / lim)~trunc * lim
    if v < 0 then w = -w
  end
  else w = self~wrapped(v, t)
  if base == "DEC" then self~note("SIZE_LOST", self~plain(v) "does not fit" t~text"; SIZE is not enabled, so the leading digits go silently and" self~plain(w) "is kept (some compilers raise FIXEDOVERFLOW here)")
  else self~note("SIZE_LOST", self~plain(v) "does not fit" t~text"; SIZE is not enabled, so the number wraps round silently and" self~plain(w) "is kept")
  return w

/* the low bits of a binary number, as storage or a register keeps them */
/* UNSIGNED keeps them as a number that is not negative                 */
::method wrapped
  use arg v, t
  numeric digits 45
  bits = self~dialect~fixedBinBits(t~p - (t~unsigned == 1))
  f = 2 ** t~q
  m = 2 ** bits
  w = (v * f) // m
  if t~unsigned == 1 then do
    if w < 0 then w = w + m
  end
  else if w >= m / 2 then w = w - m
  else if w < -(m / 2) then w = w + m
  return w / f

/* a number without padding zeros, for messages */
::method plain
  use arg v
  if v~pos(".") > 0 & v~pos("E") = 0 then do
    v = v~strip("T", "0")
    if v~right(1) == "." then v = v~left(v~length - 1)
    if v == "" | v == "-" then v = 0
  end
  return v

::method toFloat
  use arg v, t
  r = self~roundSig(v, self~storeDigits(t))
  if r = 0 then return r
  /* the greatest and the least magnitude of each form, with the digits that values are kept with */
  size = self~dialect~floatBytes(t)
  top = self~dialect~floatMax
  least = 0
  normal = 0
  if self~dialect~floatForm \== "IEEE" then select case size
    when 4 then do
      top = 7.237005E+75
      least = 5.397605E-79
    end
    when 8 then do
      top = 7.237005577332262E+75
      least = 5.397605346934028E-79
    end
    otherwise
      top = 7.23700557733226221397318656304299E+75
      least = 5.39760534693402789086646991425025E-79
  end
  else if size = 4 then do
    top = 3.402823E+38
    least = 7.006493E-46                     -- half of 2 ** -149: nothing nearer to 0 has a form
    normal = 1.175494E-38
  end
  else if size = 8 then do
    top = 1.797693134862316E+308
    least = 2.470328229206233E-324           -- half of 2 ** -1074
    normal = 2.225073858507201E-308
  end
  if normal > 0 then if r~abs < normal then do
    if self~dialect~subsetG then least = normal
    else if r~abs >= least then self~note("FLOAT_TINY", "the value" r "is below the least normal one of" t~text", about" normal": such values are held with fewer and fewer digits on the machine, and are shown here with all of them")
  end
  if r~abs > top then self~raiseCond("OVERFLOW", 300, "the floating-point value" r "is beyond what" t~text "can hold")
  if r~abs < least then do
    /* in the IEEE form there are values below the least normal one, and the manual leaves them open */
    if self~isEnabled("UNDERFLOW") then self~raiseCond("UNDERFLOW", 330, "the floating-point value" r "is nearer to 0 than" t~text "can hold, and becomes 0")
    return 0
  end
  return r

/* a fixed value seen in the base of the operation: (value, p, q) */
::method toBase
  use arg val, base
  t = val~t
  if t~base == base then return .array~of(val~v, t~p, t~q)
  mp = self~maxP(base)
  if base == "BIN" then do
    p2 = min(mp, 1 + self~ceil332(t~p))
    q2 = self~ceil332(t~q)
    v2 = self~truncScale(val~v, "BIN", q2)
    if v2 \= val~v then self~note("DECIMAL_AS_BINARY", "the decimal value" self~plain(val~v) "meets a binary operand and becomes FIXED BINARY("p2","q2"):" self~plain(v2))
    return .array~of(v2, p2, q2)
  end
  p2 = min(mp, 1 + self~decDigits(t~p))
  q2 = self~decDigits(t~q)
  return .array~of(self~truncScale(val~v, "DEC", q2), p2, q2)

::method floatPrec
  use arg t, base
  top = self~dialect~floatLimit(base)
  if t~base == base then return min(top, t~p)
  if base == "BIN" then return min(top, self~ceil332(t~p))
  return min(top, self~decDigits(t~p))

/* ----------------------------------------------------------- operators */
/* (type, limit, scale factor, DECIMAL) of + - * with these two FIXED types, kept for the next time; */
/* the type is .nil where the operands are converted first or a rule of their own holds              */
::method resultType
  expose resultTypes
  use arg op, ta, tb
  at = .array~of(.nil, 0, 0, .false)
  decimal = (ta~base == "DEC")
  if (ta~base == tb~base | (ta~q = 0 & tb~q = 0)) & ta~unsigned \== 1 & tb~unsigned \== 1 then,
    if (decimal & tb~base == "DEC") | (ta~q = 0 & tb~q = 0) then do
    t = self~arith2(op, .PlVal~new(0, ta), .PlVal~new(0, tb))~t
    at = .array~of(t, t~limit, t~q, t~base == "DEC")
    if t~q < 0 then at[1] = .nil
  end
  if resultTypes[op][ta] == .nil then resultTypes[op][ta] = .IdentityTable~new
  resultTypes[op][ta][tb] = at
  return at

/* before the first statement: nothing is kept from a run in another flavour */
::method arithBegin
  expose resultTypes bitOne
  resultTypes = .directory~new
  do op over .array~of("+", "-", "*")
    resultTypes[op] = .IdentityTable~new
  end
  bitOne = .PlType~bit(1)

::method binop
  expose resultTypes bitOne
  use arg op, a, b, constExp = .false
  /* the short way for the common case: FIXED with FIXED */
  ta = a~t
  tb = b~t
  if ta~kind == "FIXED" then if tb~kind == "FIXED" then select case op
    when "+", "-", "*" then do
      /* the type of the result is worked out once for two types: (type, limit, scale factor, DECIMAL) */
      at = resultTypes[op][ta]
      if at \== .nil then at = at[tb]
      if at == .nil then at = self~resultType(op, ta, tb)
      if at[1] \== .nil then do
        select case op
          when "+" then r = a~v + b~v
          when "-" then r = a~v - b~v
          otherwise r = a~v * b~v
        end
        /* what does not fit is a matter for arith2 */
        if r < at[2] then if r > -at[2] then do
          if at[4] then r = r~trunc(at[3])
          return .PlVal~new(r, at[1])
        end
      end
      return self~arith2(op, a, b)
    end
    when "/" then return self~arith2(op, a, b)
    when "=", "<", ">", "^=", "<=", ">=" then return .PlVal~new(self~compare(op, a, b), bitOne)
    otherwise nop
  end
  if a~t~kind == "CPLX" | b~t~kind == "CPLX" then do
    if "+-*/"~pos(op) > 0 then return self~cplxArith(op, a, b)
    if op == "**" then do
      return self~cplxPower(a, b, constExp)
    end
  end
  if self~dialect~subsetG then self~subsetOperands(op, a~t, b~t)
  if a~t~kind == "PTR" | b~t~kind == "PTR" then do
    moved = self~pointerOp(op, a, b)
    if moved \== .nil then return moved
  end
  select
    when op == "||" then do
      /* bit strings and binary numbers are joined as bits, everything else as characters */
      if self~bitLike(a~t) & self~bitLike(b~t) then do
        s = self~toBit(a) || self~toBit(b)
        return .PlVal~new(s, .PlType~bit(s~length))
      end
      s = self~toChar(a) || self~toChar(b)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when op == "&" | op == "|" | op == "^" then do
      if self~dialect~subsetG then if a~t~kind \== "BIT" | b~t~kind \== "BIT" then,
        self~refuse("FLAVOUR", "the operands of" op "must be bit strings in this flavour (SC09-1156 p. 9-9);" a~t~text "and" b~t~text "are given")
      if a~t~kind == "FIXED" | b~t~kind == "FIXED" | a~t~kind == "FLOAT" | b~t~kind == "FLOAT" then,
        self~note("BITS_OF_NUMBER", "an operand of" op "is a number, and its bits are taken: X = 1 | 2 does not ask whether X is 1 or 2. Write X = 1 | X = 2")
      x = self~toBit(a)
      y = self~toBit(b)
      l = max(x~length, y~length)
      x = x~left(l, "0")
      y = y~left(l, "0")
      if op == "^" then r = (x~bitOr(y))~bitAnd((x~bitAnd(y))~translate("10", "01"))
      else if op == "&" then r = x~bitAnd(y)
      else r = x~bitOr(y)
      return .PlVal~new(r, .PlType~bit(l))
    end
    when op == "**" then return self~power(a, b, constExp)
    when "+-*/"~pos(op) > 0 then return self~arith2(op, a, b)
    otherwise return .PlVal~new(self~compare(op, a, b), .PlType~bit(1))
  end

/* SC09-1156 chapter 9: the operands of arithmetic are arithmetic (p. 9-5), those of || are */
/* both character or both bit (p. 9-14); the other conversions are for an assignment or a   */
/* built-in function (p. 5-31)                                                              */
::method subsetOperands
  use arg op, ta, tb
  if "+ - * / **"~wordPos(op) > 0 then do t over .array~of(ta, tb)
    if t~kind == "CHAR" | t~kind == "BIT" | (t~kind == "PIC" & \t~isArith) then,
      self~refuse("FLAVOUR", "the operands of" op "must be arithmetic in this flavour (SC09-1156 p. 9-5), and one is" t~text": write DECIMAL(x) or BINARY(x)")
  end
  if op == "||" then do
    if (ta~kind == "BIT") \= (tb~kind == "BIT") | ta~kind == "FIXED" | ta~kind == "FLOAT" | tb~kind == "FIXED" | tb~kind == "FLOAT" then,
      self~refuse("FLAVOUR", "the operands of || must be both character or both bit in this flavour (SC09-1156 p. 9-14);" ta~text "and" tb~text "are given: write CHARACTER(x)")
  end

::method bitLike
  use arg t
  if t~kind == "BIT" then return .true
  if self~dialect~subsetG then return .false
  return (t~kind == "FIXED" | t~kind == "FLOAT") & t~base == "BIN"

::method unop
  use arg op, a
  if self~dialect~subsetG then do
    if op == "^" & a~t~kind \== "BIT" then self~refuse("FLAVOUR", "the operand of the not sign must be a bit string in this flavour (SC09-1156 p. 9-9), and it is" a~t~text)
    if op \== "^" & (a~t~kind == "CHAR" | a~t~kind == "BIT") then self~refuse("FLAVOUR", "the operand of the sign" op "must be arithmetic in this flavour (SC09-1156 p. 9-5), and it is" a~t~text)
  end
  if op == "^" then do
    if a~t~kind == "FIXED" | a~t~kind == "FLOAT" then self~note("BITS_OF_NUMBER", "the operand of ^ is a number, and its bits are turned over: ^X = 3 is (^X) = 3. Write X ^= 3 or ^(X = 3)")
    x = self~toBit(a)
    return .PlVal~new(x~translate("10", "01"), .PlType~bit(x~length))
  end
  if a~t~kind == "CPLX" then do
    if op == "+" then return a
    return self~cplxOf(-a~v~word(1), -a~v~word(2), a~t~partType)
  end
  a = self~arithOf(a)
  if op == "+" then return a
  /* minus an UNSIGNED value is a signed one */
  if a~t~unsigned == 1 then return .PlVal~new(-a~v, .PlType~fixed("BIN", min(a~t~p, self~calcP("BIN", a~t~p)), 0))
  return .PlVal~new(-a~v, a~t)

::method arith2
  use arg op, a, b
  a = self~arithOf(a)
  b = self~arithOf(b)
  ta = a~t
  tb = b~t
  base = (ta~base == "BIN" | tb~base == "BIN")~?("BIN", "DEC")
  if op == "/" then if b~v = 0 then do
    if \self~isEnabled("ZERODIVIDE") then self~refuse("UNDEFINED", "division by zero with ZERODIVIDE disabled: the result is undefined")
    self~raiseCond("ZERODIVIDE", 320, "division by zero")
  end
  if ta~kind == "FLOAT" | tb~kind == "FLOAT" then do
    p = max(self~floatPrec(ta, base), self~floatPrec(tb, base))
    t = .PlType~float(base, p)
    x = a~v
    y = b~v
    select
      when op == "+" then r = x + y
      when op == "-" then r = x - y
      when op == "*" then r = x * y
      otherwise r = x / y
    end
    return .PlVal~new(self~toFloat(r, t), t)
  end
  if self~dialect~subsetG then if ta~base \== tb~base then do
    /* SC09-1156 figure 9-2, note 4: a decimal operand beside a binary one must have the scale factor zero */
    if (ta~base == "DEC" & ta~q \= 0) | (tb~base == "DEC" & tb~q \= 0) then,
      self~refuse("FLAVOUR", "a FIXED DECIMAL value with a fraction meets a FIXED BINARY one: in this flavour its scale factor must be zero. Use DECIMAL(...) or BINARY(...) to say which arithmetic is meant")
  end
  if (ta~unsigned == 1 & ta~p > self~maxP("BIN")) | (tb~unsigned == 1 & tb~p > self~maxP("BIN")) then,
    self~refuse("UNSUPPORTED", "arithmetic on an UNSIGNED FIXED BINARY of precision" max(ta~p, tb~p)", more than a signed one can have: what the compiler does with it is not modelled")
  xa = self~toBase(a, base)
  xb = self~toBase(b, base)
  x = xa[1]
  y = xb[1]
  pa = xa[2]
  qa = xa[3]
  pb = xb[2]
  qb = xb[3]
  mp = self~calcP(base, pa, pb)
  select
    when op == "+" | op == "-" then do
      q = max(qa, qb)
      p = min(mp, max(pa - qa, pb - qb) + q + 1)
      if op == "+" then r = x + y
      else r = x - y
    end
    when op == "*" then do
      q = qa + qb
      p = min(mp, pa + pb + 1)
      r = x * y
    end
    otherwise
      p = mp
      q = mp - pa + qa - qb
      r = x / y
      if self~dialect~subsetG & base == "BIN" then do
        /* SC09-1156 figure 9-2, note 5: the result of binary fixed division is an integer */
        q = 0
        r = r~trunc
      end
  end
  t = .PlType~fixed(base, p, q)
  kept = self~fitFixed(r, t, "expr")
  /* a quotient whose rule gives a scale factor below zero holds no units: 7 / 2.0 with a FIXED BINARY(31) 7 is 0 */
  /* remembered for the assignment, which knows whether the place has room for a fraction */
  if op == "/" then if q = 0 & base == "BIN" then if kept \= r then self~lostQuotient = self~plain(x) "/" self~plain(y)
  /* with the scale factor 0 in DECIMAL its fraction goes; in BINARY that is the usual whole division  */
  if op == "/" then if q = 0 & base == "DEC" then if kept \= r then,
    self~note("QUOTIENT_SCALE", "the quotient" self~plain(x) "/" self~plain(y) "has no places after the point by the rule (FIXED DEC("p",0)): it is kept as" self~plain(kept)". Use DIVIDE(...) or a FLOAT operand to say what is meant")
  if op == "/" then if q < 0 then if kept \= r~trunc then,
    self~note("QUOTIENT_SCALE", "the quotient" self~plain(x) "/" self~plain(y) "has the scale factor" q "by the rule (FIXED" base"("p","q")): it is kept as" self~plain(kept)", not" self~plain(r~trunc)". Use DIVIDE(...) or a FLOAT operand to say what is meant")
  return .PlVal~new(kept, t)

::method power
  use arg a, b, constExp
  a = self~arithOf(a)
  b = self~arithOf(b)
  ta = a~t
  tb = b~t
  x = a~v
  y = b~v
  base = (ta~base == "BIN" | tb~base == "BIN")~?("BIN", "DEC")
  yInt = (y = y~trunc)
  if x = 0 & y <= 0 then self~raiseError(1550, "zero raised to the power" self~plain(y) "has no value")
  if constExp & ta~kind == "FIXED" & tb~kind == "FIXED" & yInt & y > 0 then do
    p = (ta~p + 1) * y - 1
    if p <= self~calcP(ta~base, ta~p) then do
      t = .PlType~fixed(ta~base, p, ta~q * y)
      return .PlVal~new(self~fitFixed(x ** y, t, "expr"), t)
    end
  end
  p = max(self~floatPrec(ta, base), self~floatPrec(tb, base))
  if tb~kind == "FIXED" & tb~q = 0 then do
    /* FLOAT ** FIXED(p,0) keeps the base and precision of the first operand (LR, special case C) */
    if ta~kind == "FLOAT" then do
      base = ta~base
      p = ta~p
    end
    /* (F): a whole-number exponent does not widen the result: 2**10 is FLOAT of */
    /* precision 1 and prints as one thousand (witness W1.07)                     */
    else if self~dialect~name == "f" then p = self~floatPrec(ta, base)
  end
  t = .PlType~float(base, p)
  if yInt then do
    if y~abs > 999999999 then self~raiseCond("OVERFLOW", 300, "the exponent" y "is too large")
    r = x ** y
  end
  else do
    if x < 0 then self~raiseError(1552, "a negative number," self~plain(x)", raised to the power" self~plain(y)", which is not whole, has no real value")
    r = rxCalcPower(x, y, self~storeDigits(t) + 2)
    if \r~datatype("N") then self~raiseError(1552, "the power" self~plain(x) "**" self~plain(y) "cannot be worked out")
  end
  return .PlVal~new(self~toFloat(r, t), t)

/* 1 or 0 */
::method compare
  expose datesOn
  use arg op, a, b
  if datesOn then if a~t~datePat \== .nil | b~t~datePat \== .nil then do
    pair = self~datesFor(op, a, b)
    if pair \== .nil then do
      a = pair[1]
      b = pair[2]
    end
  end
  ta = a~t
  tb = b~t
  ka = ta~kind
  kb = tb~kind
  /* the short way for the common case: two FIXED values of one base, or both without a fraction */
  if ka == "FIXED" then if kb == "FIXED" then if ta~base == tb~base | (ta~q = 0 & tb~q = 0) then do
    x = a~v
    y = b~v
    select case op
      when "=" then return (x = y)
      when "<" then return (x < y)
      when ">" then return (x > y)
      when "^=" then return (x \= y)
      when "<=" then return (x <= y)
      otherwise return (x >= y)
    end
  end
  if ka == "ORD" | kb == "ORD" then do
    if ta~sig \== tb~sig then self~refuse("TYPE", "a comparison of" ta~text "with" tb~text": an ORDINAL is compared only with one of its own type; BINARYVALUE(x) gives its number")
    select
      when op == "=" then return (a~v = b~v)
      when op == "^=" then return (a~v \= b~v)
      when op == "<" then return (a~v < b~v)
      when op == ">" then return (a~v > b~v)
      when op == "<=" then return (a~v <= b~v)
      otherwise return (a~v >= b~v)
    end
  end
  if ka == "AREA" | kb == "AREA" then self~refuse("TYPE", "an AREA cannot be compared")
  if ka == "CPLX" | kb == "CPLX" then do
    if op \== "=" & op \== "^=" then self~refuse("TYPE", "COMPLEX values are compared by = and ^= only")
    if "PTR LABEL ENTRY FILE OFFSET"~wordPos(ka) > 0 | "PTR LABEL ENTRY FILE OFFSET"~wordPos(kb) > 0 then self~refuse("TYPE", "a" ta~text "cannot be compared with a" tb~text)
    same = self~compare("=", self~realPart(a), self~realPart(b))
    if same then same = self~compare("=", self~imagPart(a), self~imagPart(b))
    if op == "=" then return same
    return \same
  end
  if ka == "OFFSET" | kb == "OFFSET" then do
    ok = (ka == "OFFSET" | (ka == "PTR" & a~v~isA(.String))) & (kb == "OFFSET" | (kb == "PTR" & b~v~isA(.String)))
    if \ok | (op \== "=" & op \== "^=") then self~refuse("TYPE", "an OFFSET is compared with an OFFSET or NULL(), by = or ^=")
    same = (a~v == b~v | (ka == "PTR" & b~v == "NULL") | (kb == "PTR" & a~v == "NULL"))
    if op == "=" then return same
    return \same
  end
  if ka == "PTR" | kb == "PTR" then do
    later = \(self~dialect~name == "f" | self~dialect~subsetG)
    /* a null string stands for NULL (LR, Pointer operations) */
    if later then do
      if (kb == "CHAR" | kb == "BIT") & b~v == "" then do
        b = .PlVal~new(self~nullOfText, ta)
        kb = ka
      end
      else if (ka == "CHAR" | ka == "BIT") & a~v == "" then do
        a = .PlVal~new(self~nullOfText, tb)
        ka = kb
      end
    end
    if ka == kb then if ta~handleOf \== tb~handleOf then if ta~isNull \= 1 & tb~isNull \= 1 then,
      self~refuse("TYPE", ta~text "is compared with" tb~text": a handle is compared only with handles of its own structure type")
    if ka \== kb | (op \== "=" & op \== "^=" & \later) then self~refuse("TYPE", "a POINTER can only be compared with a POINTER" || (later)~?("", ", by = or ^="))
    if op \== "=" & op \== "^=" then do
      n = self~pointerDistance(a, b, "POINTER" op "POINTER")
      select case op
        when "<" then return (n < 0)
        when ">" then return (n > 0)
        when "<=" then return (n <= 0)
        otherwise return (n >= 0)
      end
    end
    same = self~samePointer(a~v, b~v)
    if op == "=" then return same
    return \same
  end
  if "LABEL ENTRY FILE"~wordPos(ka) > 0 | "LABEL ENTRY FILE"~wordPos(kb) > 0 then do
    if self~dialect~name == "f" then self~refuse("FLAVOUR", "comparison of" ta~text "with" tb~text": PL/I (F) compares no LABEL, ENTRY or FILE data, as I know it")
    if op \== "=" & op \== "^=" then self~refuse("TYPE", "a comparison of" ta~text "with" tb~text "by" op": only = and ^= are there for LABEL, ENTRY and FILE data")
    same = self~sameControl(ta, tb, a~v, b~v)
    if op == "=" then return same
    return \same
  end
  if self~dialect~subsetG then do
    /* SC09-1156 p. 9-10: both arithmetic, or both character, or both bit */
    ca = (ta~isArith)~?("A", (ka == "BIT")~?("B", "C"))
    cb = (tb~isArith)~?("A", (kb == "BIT")~?("B", "C"))
    if ca \== cb then self~refuse("FLAVOUR", "a comparison of" ta~text "with" tb~text": in this flavour both sides must be arithmetic, or both character, or both bit")
  end
  if ta~isArith | tb~isArith then do
    a = self~arithOf(a)
    b = self~arithOf(b)
    ta = a~t
    tb = b~t
    base = (ta~base == "BIN" | tb~base == "BIN")~?("BIN", "DEC")
    if ta~kind == "FLOAT" | tb~kind == "FLOAT" then do
      d = self~storeDigits(.PlType~float(base, max(self~floatPrec(ta, base), self~floatPrec(tb, base))))
      x = self~roundSig(a~v, d)
      y = self~roundSig(b~v, d)
    end
    else do
      x = self~toBase(a, base)[1]
      y = self~toBase(b, base)[1]
    end
    c = 0
    if x < y then c = -1
    else if x > y then c = 1
  end
  else if ka == "BIT" & kb == "BIT" then do
    l = max(a~v~length, b~v~length)
    x = a~v~left(l, "0")
    y = b~v~left(l, "0")
    c = 0
    if x << y then c = -1
    else if x >> y then c = 1
  end
  else do
    x = self~toChar(a)
    y = self~toChar(b)
    l = max(x~length, y~length)
    sx = x
    sy = y
    x = self~dialect~collate(x~left(l))
    y = self~dialect~collate(y~left(l))
    c = 0
    if x << y then c = -1
    else if x >> y then c = 1
    if op \== "=" & op \== "^=" & ka \== "BIT" & kb \== "BIT" then do
      sx = sx~strip
      sy = sy~strip
      if sx~length \= sy~length then if sx~verify("0123456789") = 0 & sy~verify("0123456789") = 0 & sx \== "" & sy \== "" then if sign(sx - sy) \= c then,
        self~note("DIGITS_AS_TEXT", "'"sx"' and '"sy"' are compared as characters, from the left, and not as numbers: '"sx"' comes" (c < 0)~?("before", (c > 0)~?("after", "level with")) "'"sy"'. To compare numbers write DECIMAL(x) or a picture with leading zeros")
    end
  end
  select
    when op == "=" then return (c = 0)
    when op == "^=" then return (c \= 0)
    when op == "<" then return (c < 0)
    when op == ">" then return (c > 0)
    when op == "<=" then return (c <= 0)
    otherwise return (c >= 0)
  end

/* ------------------------------------------------------- to character */
::method fixedDecToChar
  use arg v, p, q
  neg = (v < 0)
  a = v~abs
  if q < 0 | q > p then do
    /* a scale factor outside 0 to p: the digits that are held, and the factor after F */
    if q < 0 then s = (a / 10 ** (-q))~trunc
    else s = (a * 10 ** q)~trunc
    k = q~abs
    s = s"F" || (q < 0)~?("+", "-") || k
    if neg then s = "-"s
    return s~right(max(p + k~length + 3, s~length))
  end
  if q = 0 then s = a~trunc
  else s = a~format(, q)
  if neg then s = "-"s
  return s~right(max(p + 3, s~length))

::method floatToChar
  use arg v, pd
  if v = 0 then do
    m = "0"
    if pd > 1 then m = "0." || "0"~copies(pd - 1)
    e = 0
  end
  else do
    x = self~roundSig(v~abs, pd)
    numeric digits max(pd, 9)      -- x is rounded already; the exponent needs its own digits
    parse value x~format(1, pd - 1, 9, 0) with m "E" e
    m = m~strip
    if e == "" then e = 0
  end
  return self~dialect~floatPad(pd) || (v < 0)~?("-", " ") || m || (pd = 1)~?(self~dialect~floatPoint, "") || "E" || (e < 0)~?("-", "+") || self~dialect~exponentText(e~abs)

::method toChar
  use arg val
  t = val~t
  k = t~kind
  select
    when k == "CHAR" | k == "BIT" then return val~v
    when k == "PIC" then do
      if t~pic~numeric then do
        if val~isA(.PlPicVal) then return val~text
        return t~pic~edit(val~v)
      end
      return val~v
    end
    when k == "FIXED" then do
      if t~base == "DEC" then return self~fixedDecToChar(val~v, t~p, t~q)
      p2 = 1 + self~decDigits(t~p)
      q2 = self~decDigits(t~q)
      return self~fixedDecToChar(self~truncScale(val~v, "DEC", q2), p2, q2)
    end
    when k == "FLOAT" then return self~floatToChar(val~v, self~floatDigits(t))
    when k == "CPLX" then do
      /* the real part as a real value, then the imaginary part with its sign and I, no blanks between */
      re = self~toChar(self~realPart(val))
      im = self~toChar(self~imagPart(val))~strip
      if im~left(1) \== "-" then im = "+"im
      n = re~length + im~length + 1
      if t~partType~kind == "FIXED" then n = max(2 * re~length + 1, n)
      return (re || im || "I")~right(n)
    end
    when k == "ORD" then self~refuse("TYPE", "an" t~text "value has no character form: use ORDINALNAME(x)")
    otherwise self~refuse("TYPE", "a" t~text "value has no character form")
  end

/* --------------------------------------------------------------- to bit */
::method toBit
  use arg val
  t = val~t
  k = t~kind
  if k == "BIT" then return val~v
  if k == "CHAR" | (k == "PIC" & \t~isArith) then do
    s = val~v
    do forever
      if s~verify("01") = 0 then return s
      extra = .directory~new
      extra~onsource = s
      extra~onchar = s~subchar(s~verify("01"))
      r = self~raiseCond("CONVERSION", 615, "the character string '"s"' is not a string of 0 and 1", extra)
      s = r~onsource
    end
  end
  a = self~arithOf(val)
  ta = a~t
  mb = self~dialect~maxFixedBin
  select
    when ta~kind == "FIXED" & ta~base == "BIN" then l = min(mb, max(ta~p - ta~q, 0))
    when ta~kind == "FIXED" then l = min(mb, max(self~ceil332(ta~p - ta~q), 0))
    when ta~base == "BIN" then l = min(mb, ta~p)
    otherwise l = min(mb, self~ceil332(ta~p))
  end
  n = a~v~abs~trunc
  bits = ""
  do while n > 0
    bits = (n // 2) || bits
    n = n % 2
  end
  return bits~right(l, "0")

::method blankSign
  use arg pic, n
  self~note("SIGN_AS_BLANK", self~plain(n) "is stored in PICTURE '"pic~spec"': the picture character + shows + or a blank and never -. The variable keeps its sign here. Where the characters alone come back, from a record, GET or an overlay, the blank is read as no sign; the manual does not say how the compiler reads it. S shows both signs")

/* ----------------------------------------------- to the type of a target */
::method convert
  expose datesOn
  use arg val, t
  k = t~kind
  s = val~t
  /* a value of the very type already fits it */
  if s == t then if k == "FIXED" | k == "CHAR" | k == "BIT" then return val~v
  /* whole numbers of either base that fit */
  if k == "FIXED" then if s~kind == "FIXED" then if \datesOn then if t~q = 0 then if s~q = 0 then if t~unsigned \= 1 then do
    v = val~v
    if v < t~limit then if v > -t~limit then return v
  end
  if datesOn then if t~datePat \== .nil & s~datePat \== .nil then if t~datePat \== s~datePat then return self~convert(self~dateFor(val, t), t)
  if k == "PTR" then if s~kind == "PTR" then if t~handleOf \== s~handleOf then do
    if t~handleOf == .nil then self~refuse("TYPE", s~text "is assigned to a POINTER: PTRVALUE(handle) gives the pointer (LR, HANDLE attribute)")
    if s~handleOf \== .nil then self~refuse("TYPE", s~text "is assigned to" t~text": a handle goes only to handles of its own structure type")
    if s~isNull \= 1 then self~refuse("TYPE", "a POINTER is assigned to" t~text": BIND(:" t~handleOf~name", pointer :) makes a handle of it (LR, HANDLE attribute)")
  end
  if k == "PTR" then if s~kind == "CHAR" | s~kind == "BIT" then if \(self~dialect~name == "f" | self~dialect~subsetG) then if val~v == "" then return self~nullOfText
  select
    when k == "ORD" | s~kind == "ORD" then do
      if s~sig \== t~sig then self~refuse("TYPE", "an assignment of" s~text "to" t~text": an ORDINAL takes only values of its own type, and goes only into them")
      return val~v
    end
    when k == "CPLX" & "PTR LABEL ENTRY FILE OFFSET AREA"~wordPos(s~kind) = 0 then return self~convertCplx(val, t)
    when s~kind == "CPLX" & (k == "FIXED" | k == "FLOAT" | k == "BIT" | t~isArith) then return self~convert(self~dropImag(val, t~text), t)
    when k == "AREA" & s~kind == "AREA" then do
      /* the value of a function: an AREA of the size in RETURNS, with a copy of the contents */
      st = .PlVar~new(t, "the returned value")
      st~v = .PlAreaData~new(t~len)
      self~areaTarget = ""
      self~assignArea(st, val)
      return st~v
    end
    when k == "AREA" | s~kind == "AREA" then self~refuse("TYPE", "an AREA can only be assigned to an AREA of its own size; it has no value of another type")
    when k == "OFFSET" then do
      if s~kind == "OFFSET" then return val~v
      if s~kind \== "PTR" then self~refuse("TYPE", s~text "cannot be assigned to an OFFSET")
      if val~v~isA(.String) then return "NULL"
      area = self~areaOfType(t)
      if area == .nil then self~refuse("TYPE", "a POINTER is assigned to an OFFSET with no area: use OFFSET(pointer, area)")
      if val~v~areaData \== area then self~refuse("TYPE", "a POINTER is assigned to an OFFSET whose area does not hold what it points to")
      return val~v~areaOff
    end
    when k == "PTR" & s~kind == "OFFSET" then return self~offsetTarget(val, "a POINTER")
    when k == "FIXED" then do
      if s~kind == "CHAR" | (s~kind == "PIC" & \s~isArith) then n = self~charToNum(val~v)
      else n = self~arithOf(val, .true)~v
      if s~kind == "FIXED" | s~kind == "PIC" then if s~base == "DEC" then return self~fitFixed(n, t, "decimal")
      return self~fitFixed(n, t, "assign")
    end
    when k == "FLOAT" then do
      if s~kind == "CHAR" | (s~kind == "PIC" & \s~isArith) then n = self~charToNum(val~v)
      else n = self~arithOf(val, .true)~v
      return self~toFloat(n, t)
    end
    when k == "CHAR" then do
      sv = self~toChar(val)
      l = t~len
      /* a VARYINGZ string ends before its first '00'x (LR, VARYINGZ) */
      if t~varKind == "Z" then if sv~pos("00"x) > 0 then sv = sv~left(sv~pos("00"x) - 1)
      if sv~length > l then do
        if self~isEnabled("STRINGSIZE") then self~raiseCond("STRINGSIZE", 150, "'"sv"' is longer than" t~text)
        else if sv~substr(l + 1)~strip \== "" then self~note("STRING_CUT", "'"sv"' is cut to the" l "characters of" t~text "and nothing is said (STRINGSIZE is not enabled)")
        return sv~left(l)
      end
      if t~varying = 1 then return sv
      return sv~left(l)
    end
    when k == "BIT" then do
      sv = self~toBit(val)
      l = t~len
      if s~isArith then if sv~left(l, "0")~verify("0") = 0 then if self~arithOf(val)~v \= 0 then,
        self~note("BIT_FROM_NUMBER", "the number" self~plain(self~arithOf(val)~v) "becomes the bit string '" || sv || "'B and" t~text "takes its first" l "bit(s): '" || sv~left(l, "0") || "'B. Assign a bit constant ('1'B) to set a flag")
      if sv~length > l then do
        if self~isEnabled("STRINGSIZE") then self~raiseCond("STRINGSIZE", 150, "'" || sv || "'B is longer than" t~text)
        return sv~left(l)
      end
      if t~varying = 1 then return sv
      return sv~left(l, "0")
    end
    when k == "PIC" then do
      pic = t~pic
      if pic~numeric then do
        if s~kind == "CHAR" | (s~kind == "PIC" & \s~isArith) then n = self~charToNum(val~v)
        else n = self~arithOf(val, .true)~v
        was = n
        if pic~isFloat then do
          n = self~roundSig(n, t~p)
          /* the exponent has the digits its field gives it, and a sign only where the field has one */
          ef = pic~exponent
          e = pic~parted(n)~word(2)
          e2 = e
          if e < 0 & \ef~signed then do
            self~note("EXPONENT_SIGN", self~plain(n) "is stored in PICTURE '"pic~spec"', whose exponent has no place for a sign: the exponent" e "is kept as" e~abs", which is another number")
            e2 = e~abs
          end
          e2 = self~fitFixed(e2, .PlType~fixed("DEC", ef~p, 0), "assign")
          if e2 \= e then n = n * 10 ** (e2 - e)
          if e2 < 0 & ef~plusOnly then self~blankSign(pic, n)
        end
        else n = self~fitFixed(n, .PlType~fixed("DEC", t~p, t~q), "assign")
        if n < 0 & \pic~signed then do
          self~note("SIGN_LOST", self~plain(n) "is stored in PICTURE '"pic~spec"', which has no place for a sign: it is kept as" self~plain(n~abs))
          n = n~abs
        end
        if n < 0 then if (pic~isFloat)~?(pic~mantissa, pic)~plusOnly then self~blankSign(pic, n)
        /* the sign is that of the value before its fraction was cut off (LR, Drifting use) */
        if n = 0 & was < 0 & pic~signed & self~dialect~name \== "f" then return "-0"
        return n
      end
      sv = self~toChar(val)~left(t~len)
      do while \pic~fits(sv)
        extra = .directory~new
        extra~onsource = sv
        extra~oncharAt = pic~firstBad(sv)
        extra~onchar = sv~subchar(extra~oncharAt)
        r = self~raiseCond("CONVERSION", 621, "'"sv"' does not fit PICTURE '"pic~spec"'", extra)
        sv = r~onsource~left(t~len)
      end
      return sv
    end
    otherwise
      if s~kind \== k then self~refuse("TYPE", "a" s~text "value cannot be assigned to a" t~text "variable")
      if k == "LABEL" then if t~labelNames \== .nil then if val~v~isA(.PlLabel) then do
        nm = val~v~name
        if nm~pos("(") > 0 then parse var nm nm "("
        if t~labelNames~wordPos(nm) = 0 then self~note("LABEL_NOT_LISTED", "the label" nm "is assigned to a variable declared LABEL("t~labelNames~strip~changeStr(" ", ", ")"): the list says which labels it can have, and the compiler may count on that")
      end
      return val~v
  end
