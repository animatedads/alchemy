/* As400Types.cls - the external object types of the machine, all of them, and the commands that it has and this platform has not.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Tables: object-types.txt and other-commands.txt.  A type that is known and does not live here is refused by its name, and
 * not as if it had been mistyped. */
::requires "As400Core.cls"

::class As400Types public inherit As400Module
::method rows class                        /* .Array of .Array(type, code, default library, text), by name */
  expose rows index
  if var("ROWS") then return rows
  rows = .array~new; index = .directory~new
  do l over self~table("object-types.txt")
    parse var l t "|" c "|" b "|" x; r = .array~of(t~strip, c~strip, b~strip, x~strip); rows~append(r); index[r[1]] = r
  end
  return rows
::method table class private
  use strict arg name
  s = .stream~new(filespec("location", .context~package~name)name); out = .array~new
  do l over s~arrayIn; if l~strip \== "" & l~left(2) \== "--" then out~append(l); end
  s~close; return out
::method known class                       /* .Array of a type, or .nil */
  expose index
  use strict arg type
  ignore = self~rows; return index[type~upper]
::method code class                        /* MI type and subtype, four hexadecimal digits, or "" */
  use strict arg type
  r = self~known(type); if r == .nil then return ""; return r[2]
/* The classes of the platform say which types live here; the table does not */
::method here class
  use strict arg type
  return self~living~hasIndex(type~upper)
::method living class
  expose living
  if var("LIVING") then return living
  living = .set~new; all = .array~of(.As400Object)
  do while all~items > 0; c = all[1]; all~delete(1); do x over c~subclasses; all~append(x); if x~type \== "*OBJ" then living~put(x~type); end; end
  return living
::method must class                        /* a type that lives here, or *ALL; else a refusal that says which of the two it is */
  use strict arg type
  t = type~upper; if t == "*ALL" | self~here(t) then return t
  r = self~known(t); if r == .nil then call as400Escape "CPD0084", "'"t"' is no object type.  DSPOBJTYP shows them all."
  call as400Escape "ALC0041", "Objects of type" t "("r[4]", MI type" r[2]") are known, and not modelled here."
/* commands of the machine that are not here -> why, or .nil */
::method other class
  expose others
  use strict arg name
  if \var("OTHERS") then do; others = .directory~new; do l over self~table("other-commands.txt"); parse var l n "|" why; others[n~strip] = why~strip; end; end
  return others[name~upper]
