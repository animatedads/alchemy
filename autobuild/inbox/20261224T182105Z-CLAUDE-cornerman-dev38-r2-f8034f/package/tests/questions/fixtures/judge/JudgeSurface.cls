/* JudgeSurface.cls -- a test plugin for Cornerman v0.1-dev36 (tests only): decisions that ask an LLM.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24. */
::requires "CornermanPlugins.cls"

::class JudgeSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-24"
::method ran class
  /* how often a method ran: passes, seen from inside */
  expose n
  if \var("n") then n = 0
  if arg() > 0 then n = n + 1
  return n
::method ASKIT protected
  x = self~class~ran(1)
  v = arg(1, "A")
  a = self~toolArgs("judge.askit", v)
  q = .directory~new
  q["question"] = "tool"
  q["prompt"] = a["prompt"]
  return self~ok(self~said(self~context(v)~ask(q)), "DONE")
::method SILENT protected
  /* no "asks" in the manifest */
  v = arg(1, "A")
  q = .directory~new
  q["question"] = "tool"
  q["prompt"] = "may I?"
  return self~ok(self~said(self~context(v)~ask(q)), "DONE")
::method doorJudge protected
  x = self~class~ran(1)
  v = arg(1, "A")
  a = self~toolArgs("judge.door_judge", v)
  ctx = self~context(v)
  parse value a["path"] with "/api/judge/" what
  body = a["body"]
  if body == "" then body = "{}"
  d = .json~fromJson(body)
  out = .array~new
  select
    when what == "raw" then out~append(self~said(ctx~ask(d)))
    when what == "one" then out~append(self~said(ctx~ask(self~q("danger", d["prompt"]))))
    when what == "two" then do
      out~append(self~said(ctx~ask(self~q("first", d["prompt"] "A"))))
      out~append(self~said(ctx~ask(self~q("second", d["prompt"] "B"))))
    end
    when what == "chain" then do
      /* each question needs the answer before it */
      p = d["prompt"]
      do i = 1 to d["n"]
        r = ctx~ask(self~q("link" || i, p))
        if r["state"] \== "ANSWERED" then do
          out~append(self~said(r))
          leave
        end
        out~append(self~said(r))
        p = "after" r["text"]~left(20) i
      end
    end
    when what == "many" then do i = 1 to d["n"]
      out~append(self~said(ctx~ask(self~q("m" || i, d["prompt"] i))))
    end
    otherwise nop
  end
  if what == "fail" then do
    /* work that is metered, a question, and then a refusal: free */
    x = ctx~meter("judge.decisions", 5)
    x = ctx~ask(self~q("fails", d["prompt"]))
    return self~failed("CONFLICT", "state" x["state"])
  end
  /* what leaves traces: a store, a meter, an event */
  st = ctx~store("log")
  n = st~get("count")
  if n == .nil then n = 0
  x = st~put("count", n + 1)
  x = ctx~meter("judge.decisions", 1)
  x = ctx~record("judge.done", what)
  r = .directory~new
  r["status"] = 200
  z = .directory~new
  z["answers"] = out
  z["count"] = .JsonString~new(st~get("count"))
  r["body"] = .CmJson~canon(z)
  return self~ok(r, "ANSWERED")
::method q private
  use strict arg name, prompt
  d = .directory~new
  d["question"] = name
  d["prompt"] = prompt
  return d
::method said private
  use strict arg r
  d = .directory~new
  do k over .array~of("state", "why", "detail", "text", "by")
    d[k] = .JsonString~new(r[k])
  end
  return d
