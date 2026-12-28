/* EngUnits.cls -- unit words for SLAM's engineering sector, on oorexx_units.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * oorexx_units v0.1-dev4 is used as it stands, not changed. Its parser does
 * not name some units the engineering requests use (MOhm as written, kJ, kN,
 * GPa, mol, 1/K, and K inside a compound such as J/(kg K)). Those are built
 * here from Units' own definitions with Units~prefixed and UnitDefinition
 * arithmetic. The gaps are reported to the library's owner.
 *
 * A bare K is read as a kelvin difference (deltaK). Its scale is the same
 * as absolute kelvin, and Units only lets delta units into compounds.
 * Absolute Celsius or Fahrenheit inputs are refused by the laws that need
 * an absolute temperature (see EngSkill).
 */
::requires "Units.cls"

::class EngUnits public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method one class
  return .UnitDefinition~new("one", "1", 1, .UnitDimension~new, 0, "")

/* text -> UnitDefinition, or raises syntax 93.900 */
::method parse class
  use strict arg text
  numeric digits 50
  t = text~strip
  /* a/(b c) means a/b/c */
  do while t~pos("/(") > 0
    a = t~pos("/(")
    b = t~pos(")", a)
    if b = 0 then raise syntax 93.900 array("unclosed bracket in unit:" text)
    inner = t~substr(a + 2, b - a - 2)~space(1)~changestr(" ", "/")~changestr("*", "/")
    t = t~left(a) || inner || t~substr(b + 1)
  end
  if t~pos(" ") > 0 then raise syntax 93.900 array("space in unit:" text)
  factors = .array~new; ops = .array~new; tok = ""
  do i = 1 to t~length
    ch = t~substr(i, 1)
    if ch == "*" | ch == "/" then do
      if tok == "" then raise syntax 93.900 array("bad unit:" text)
      factors~append(tok); ops~append(ch); tok = ""
    end
    else tok = tok || ch
  end
  if tok == "" then raise syntax 93.900 array("bad unit:" text)
  factors~append(tok)
  u = self~factor(factors[1])
  do i = 2 to factors~items
    f = self~factor(factors[i])
    if ops[i - 1] == "*" then u = u * f
    else u = u / f
  end
  return u

/* one factor: a name with an optional power, mm2, m^3, s2 */
::method factor class
  use strict arg token
  numeric digits 50
  t = token; p = 1
  c = t~pos("^")
  if c > 0 then do
    p = t~substr(c + 1); t = t~left(c - 1)
    if \datatype(p, "W") then raise syntax 93.900 array("unit power must be whole:" token)
  end
  else if t~length > 1 then do
    last = t~right(1)
    if datatype(last, "W"), \datatype(t, "N") then do
      p = last; t = t~left(t~length - 1)
    end
  end
  u = self~named(t)
  if p \= 1 then u = u~power(p)
  return u

::method named class
  use strict arg t
  numeric digits 50
  select
    when t == "1" | t~caselessEquals("dimensionless") then return self~one
    when t~caselessEquals("turns") | t~caselessEquals("turn") then return self~one
    when t~caselessEquals("Ohm") then return .Units~ohm
    when t == "kOhm" then return .Units~kiloohm
    when t == "MOhm" then return .Units~megaohm
    when t == "mOhm" then return .Units~milliohm
    when t == "K" then return .Units~deltaKelvin
    when t == "kJ" then return .Units~prefixed(.Units~joule, "kilo", "k", 1000)
    when t == "MJ" then return .Units~prefixed(.Units~joule, "mega", "M", 1000000)
    when t == "kN" then return .Units~prefixed(.Units~newton, "kilo", "k", 1000)
    when t == "MN" then return .Units~prefixed(.Units~newton, "mega", "M", 1000000)
    when t == "GPa" then return .Units~prefixed(.Units~pascal, "giga", "G", 1000000000)
    when t == "mol" then return .UnitDefinition~new("mole", "mol", 1, .UnitDimension~amount, 0, "AMOUNT")
    when t == "mmol" then return .UnitDefinition~new("millimole", "mmol", "0.001", .UnitDimension~amount, 0, "AMOUNT")
    otherwise return .Units~unit(t)
  end

/* .true when text names a unit */
::method isUnit class
  use strict arg text
  signal on syntax name no
  u = self~parse(text)
  return .true
no:
  return .false
