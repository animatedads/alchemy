/* RulerSurface.cls -- a test plugin for Cornerman v0.1-dev34 (tests only): doors made as the rules plugin will make them.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-23. */
::requires "CornermanPlugins.cls"

::class RulerSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-23"
::method ran class
  /* how often a door method ran: a refused call must not count */
  expose n
  if \var("n") then n = 0
  if arg() > 0 then n = n + 1
  return n
::method doorDecide protected
  x = self~class~ran(1)
  v = arg(1, "A")
  a = self~toolArgs("ruler.door_decide", v)
  ctx = self~context(v)
  parse value a["path"] with "/api/decide/" name
  d = .directory~new
  select
    when name == "missing" then return self~failed("NOT_FOUND", "no endpoint of that name")
    when name == "bad" then return self~failed("INVALID_ARGUMENT", "that will not do")
    when name == "clash" then return self~failed("CONFLICT", "released twice")
    when name == "crash" then return self~failed("INTERNAL", "SECRET-INSIDE")
    when name == "echo" then do
      d["status"] = 200
      e = .directory~new
      do k over .array~of("verb", "path", "query", "body", "headers"); e[k] = .JsonString~new(a[k]); end
      e["count"] = .JsonString~new(a~items)
      e["requestId"] = .JsonString~new(ctx~requestId)
      d["body"] = .CmJson~canon(e)
    end
    when name~left(5) == "make-" then do
      /* make-STATUS-WHAT: an answer to order, also ones that the core must refuse */
      parse var name "make-" s "-" what
      x = ctx~meter("ruler.decisions", 1)
      d["status"] = s
      d["body"] = '{"made":"' || s || '"}'
      hs = .array~new
      select
        when what == "type" then hs~append(.array~of("Content-Type", "text/html"))
        when what == "problem" then hs~append(.array~of("Content-Type", "application/problem+json"))
        when what == "cookie" then hs~append(.array~of("Set-Cookie", "a=b"))
        when what == "split" then hs~append(.array~of("decision-release", "1" || "0d0a"x || "x: y"))
        when what == "goto" then hs~append(.array~of("Location", "https://example.org/there?x=1"))
        when what == "http" then hs~append(.array~of("Location", "http://example.org/there"))
        when what == "keep" then hs~append(.array~of("Cache-Control", "max-age=60"))
        when what == "release" then hs~append(.array~of("Decision-Release", "7"))
        when what == "text" then d["headers"] = "no"
        when what == "none" then d = "nothing"
        otherwise nop
      end
      if d~isA(.directory) then if d["headers"] == .nil then d["headers"] = hs
    end
    otherwise do
      x = ctx~meter("ruler.decisions", 1)
      d["status"] = 200
      d["body"] = '{"endpoint":"' || name || '","status":"DECIDED"}'
    end
  end
  return self~ok(d, "ANSWERED")
::method doorLook protected
  x = self~class~ran(1)
  d = .directory~new
  d["status"] = 200
  d["body"] = '{"look":true}'
  return self~ok(d, "ANSWERED")
::method SAY protected
  return self~ok("said", "SAID")
