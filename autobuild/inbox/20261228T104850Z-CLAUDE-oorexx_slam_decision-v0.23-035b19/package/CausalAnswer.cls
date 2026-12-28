/* CausalAnswer.cls -- the Causal skill's decision: read the world, work
 * out the question's kind from its concept words, compute, and answer yes
 * or no with a probability, HANG_ON and evidence.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Signs. A question names values, not just variables: "Will alarm NOT set
 *  by husband increase the chance of SILENT alarm?" Each named value turns
 *  the computed effect round when it is the value 0.
 */

::class CausalAnswer public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute reader get
::attribute world get
::attribute yes get         -- .true, .false, or .nil when not computed
::attribute value get
::attribute why get
::attribute hangOn get

::method applies class
  use strict arg text
  return text~pos(" has a direct effect on ") > 0

::method init
  expose reader world yes value why hangOn
  use strict arg text
  reader = .CausalReader~new~read(text)
  world = .CausalWorld~new(reader)
  yes = .nil; value = ""; why = ""; hangOn = ""
  self~solve
  if yes == .nil then hangOn = "OUTSIDE"
  else if reader~guessed > 0 then hangOn = "BELOW_THRESHOLD"

::method sgn class
  use strict arg v
  if v = 1 then return 1
  return -1

::method solve
  expose reader world yes value why
  /* a quantity the formula needs and the text did not give (or a phrase
     bound to the wrong variable) leaves a hole: no answer, never a crash */
  signal on syntax name hole
  q = reader~question
  k = q["kind"]
  select
    when k = "marginal" then do
      y = reader~varOf(q["b"])
      if y = "" then return self~unread("outcome not bound:" q["b"])
      p = world~marginal(y)
      if p == .nil then return self~unread(world~how)
      if reader~valueOf(q["b"]) = 0 then p = 1 - p
      value = p
      yes = (p > 0.5) = q["up"]
      why = "P(" || q["b"] || ") =" format(p,, 3) "(" || world~how || ")"
    end
    when k = "correlation" then do
      x = reader~varOf(q["a"]); y = reader~varOf(q["b"])
      if x = "" | y = "" | x = y then return self~unread("variables not bound")
      d = world~association(x, y)
      if d == .nil then return self~unread(world~how)
      d = d * .CausalAnswer~sgn(reader~valueOf(q["a"])) * .CausalAnswer~sgn(reader~valueOf(q["b"]))
      value = d
      yes = (d > 0) = q["up"]
      why = "association" format(d,, 3) "(" || world~how || ")"
    end
    when k = "ate" then do
      x = reader~varOf(q["a"]); y = reader~varOf(q["b"])
      if x = "" | y = "" | x = y then return self~unread("variables not bound")
      d = world~ate(x, y)
      if d == .nil then return self~unread(world~how)
      d = d * .CausalAnswer~sgn(reader~valueOf(q["a"])) * .CausalAnswer~sgn(reader~valueOf(q["b"]))
      value = d
      yes = (d > 0) = q["up"]
      why = "ATE" format(d,, 3) "(" || world~how || ")"
    end
    when k = "ett" then do
      x = reader~varOf(q["w"]); y = reader~varOf(q["b"])
      if x = "" | y = "" | x = y then return self~unread("variables not bound")
      g = reader~valueOf(q["w"])
      d = world~ett(x, y, g)
      if d == .nil then return self~unread(world~how)
      /* moving the group from g to 1-g changes P(y=1) by -d (g=1) or +d (g=0) */
      change = d
      if g = 1 then change = -d
      change = change * .CausalAnswer~sgn(reader~valueOf(q["b"]))
      value = change
      yes = (change > 0) = q["up"]
      why = "ETT for group" g "=" format(d,, 3) "(" || world~how || ")"
    end
    when k = "nde" | k = "nie" then do
      x = reader~nameToVar(q["x"]); y = reader~nameToVar(q["y"])
      if x = "" | y = "" | x = y then return self~unread("variables not named")
      ms = .array~new
      do m over .CausalReader~conds(q["m"])
        v = reader~nameToVar(m)
        if v <> "" then ms~append(v)
      end
      if k = "nde" then d = world~nde(x, y, ms)
      else d = world~nie(x, y, ms)
      if d == .nil then return self~unread(world~how)
      value = d
      yes = (d > 0) = q["up"]
      why = k~upper format(d,, 3) "(" || world~how || ")"
    end
    when k = "exp_away" then do
      c = reader~varOf(q["w"]); x = reader~varOf(q["a"]); y = reader~varOf(q["b"])
      if c = "" | x = "" | y = "" then return self~unread("variables not bound")
      cv = reader~valueOf(q["w"])
      p1 = world~p(y, .CausalWorld~a(x, 1, c, cv)); p0 = world~p(y, .CausalWorld~a(x, 0, c, cv))
      if p1 == .nil | p0 == .nil then return self~unread("P(y|x,c) not stated")
      d = (p1 - p0) * .CausalAnswer~sgn(reader~valueOf(q["a"])) * .CausalAnswer~sgn(reader~valueOf(q["b"]))
      value = d
      yes = (d > 0) = q["up"]
      why = "within" q["w"] || ": P(y|x=1) - P(y|x=0) =" format(d,, 3)
    end
    when k = "collider_bias" then do
      x = reader~varOf(q["a"]); y = reader~varOf(q["b"])
      if x = "" | y = "" then return self~unread("variables not bound")
      path = world~hasPath(x, y)
      value = path
      yes = (path = q["affects"])
      why = "directed path" x "->" y || ":" path || "; the stated correlation is selection on a collider"
    end
    when k = "backadj" then do; self~backadj; return; end
    when k = "det" then do; self~det; return; end
    otherwise return self~unread("question kind not read")
  end
  return
hole:
  yes = .nil
  why = "a quantity the formula needs is not stated:" world~how
  return

::method unread
  expose why
  use strict arg text
  why = text
  return .false

/* which adjustment is correct: a method names a set to condition on */
::method backadj
  expose reader world yes value why
  q = reader~question
  x = reader~nameToVar(q["x"]); y = reader~nameToVar(q["y"])
  ms = reader~stmts("methods")
  if ms~items = 0 | x = "" | y = "" then return self~unread("methods not read")
  s1 = self~methodSet(ms[1]["m1"]); s2 = self~methodSet(ms[1]["m2"])
  v1 = world~validAdjustment(x, y, s1); v2 = world~validAdjustment(x, y, s2)
  m = .directory~new; m["1"] = v1; m["2"] = v2
  first = m[q["first"]]; second = m[q["second"]]
  value = v1 v2
  if first = second then do
    /* both valid or both invalid: the smaller set is the better method */
    yes = self~methodSet(ms[1]["m" || q["first"]])~items < self~methodSet(ms[1]["m" || q["second"]])~items
    why = "both methods" first~?("valid", "invalid") || "; the smaller set preferred"
    return
  end
  yes = first
  why = "back-door criterion: method 1" v1~?("valid", "invalid") || ", method 2" v2~?("valid", "invalid")

::method methodSet
  expose reader
  use strict arg text
  out = .array~new
  if text~pos("according to ") = 0 then return out
  parse var text "according to " rest
  do n over .CausalReader~conds(rest)
    v = reader~nameToVar(n)
    if v <> "" then out~append(v)
  end
  return out

/* deterministic counterfactual: rules "A or B causes C", observations;
   set the treatment to its new value and run the rules */
::method det
  expose reader world yes value why
  q = reader~question
  x = reader~varOf(q["a"]); y = reader~varOf(q["s"])
  if x = "" | y = "" then return self~unread("variables not bound")
  vals = .directory~new
  vals[x] = reader~valueOf(q["a"])
  do d over reader~stmts("observed")
    do o over .CausalReader~ruleParts(d["what"])
      v = reader~varOf(o)
      if v <> "" & v <> x then vals[v] = reader~valueOf(o)
    end
  end
  rules = reader~stmts("rule")
  changed = .true
  do pass = 1 to 8 while changed
    changed = .false
    do r over rules
      causes = .CausalReader~ruleParts(r["cause"])
      op = .CausalReader~ruleOp(r["cause"])
      known = .true; truth = (op = "and")
      if op = "one" then truth = .false
      do c over causes
        v = reader~varOf(c)
        if v = "" | \vals~hasIndex(v) then do; known = .false; leave; end
        t = (vals[v] = reader~valueOf(c))
        if op = "and" then truth = truth & t
        else truth = truth | t
      end
      if \known then iterate
      do e over .CausalReader~ruleParts(r["effect"])
        v = reader~varOf(e)
        if v = "" | v = x then iterate
        ev = reader~valueOf(e)
        if \truth then ev = 1 - ev
        if \vals~hasIndex(v) then do; vals[v] = ev; changed = .true; end
      end
    end
  end
  if \vals~hasIndex(y) then return self~unread("outcome not determined by the rules")
  value = vals[y]
  yes = (vals[y] = reader~valueOf(q["s"]))
  why = "rules give" y "=" vals[y] "with" x "=" vals[x]

::requires "CausalSkill.cls"
