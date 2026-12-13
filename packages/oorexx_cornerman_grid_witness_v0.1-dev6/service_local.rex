/* service_local.rex -- the CORNERMAN service outside the grid (GW23, GW24, GW25).  Host test code, not an MI.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 12 Dec 2026.
 * Usage: rexx service_local.rex SERVICE requests.txt   -- the service class over an in-memory world
 *        rexx service_local.rex DIRECT  requests.txt   -- ShCornermanBroker over one ordinary store folder
 * Prints one line per request: "r<k> <reply> | state=<sha256 of the state string>" (DIRECT prints no state). */
parse arg mode file
reqs = .array~new
do l over .stream~new(file)~arrayIn
  l = l~strip
  if l \== "" & l~left(1) \== "#" then reqs~append(l)
end
select
  when mode = "SERVICE" then do
    svc = .CornermanGridService~new
    world = .LocalWorld~new
    do k = 1 to reqs~items
      /* dev6: a second opinion's send is EXTERNAL; every other request stays NONE (GW42) */
      e = svc~effects(reqs[k])
      if e \== "NONE" & .CgwWorkspace~parse(reqs[k])~op \== "OPINION.SEND" then do; say "r"k "EFFECTS" e; exit 1; end
      /* dev6 (GW45): CGW_SKIP names requests to leave out, as the emulator's reference leaves an UNCERTAIN one out */
      if wordpos("r"k, value("CGW_SKIP", , "ENVIRONMENT")) > 0 then do; say "r"k "SKIPPED (left out, as an UNCERTAIN request is)"; iterate; end
      reply = svc~handle(reqs[k], world)
      say "r"k reply "| state=" || .CgwWorkspace~sha(svc~state)~left(16) "objects=" || world~objects "effects=" || world~sentNames~words
    end
  end
  when mode = "DIRECT" then do
    root = .CgwWorkspace~scratchFolder
    store = root"store/"
    do k = 1 to reqs~items
      req = .CgwWorkspace~parse(reqs[k])
      side = .CgwWorkspace~scratchFolder
      say "r"k .CgwWorkspace~run(req, store, side)~reply
      .CgwWorkspace~removeFolder(side)
    end
    .CgwWorkspace~removeFolder(root)
  end
  when mode = "TAMPER" then do
    /* GW22: three requests, then one byte of one stored file changed in the world; the fourth must refuse it */
    svc = .CornermanGridService~new
    world = .LocalWorld~new
    do k = 1 to 3
      reply = svc~handle(reqs[k], world)
    end
    parse value svc~state~makeArray("0a"x)[1] with obj .
    data = world~read(obj)
    last = "00"
    if data~right(2) == "00" then last = "01"
    world~write(obj, data~left(data~length - 2) || last)
    signal on syntax name tampered
    reply = svc~handle(reqs[4], world)
    say "FAIL GW22 a changed object was used:" reply
    exit 1
  end
  otherwise do; say "usage: service_local.rex SERVICE|DIRECT|TAMPER requests.txt"; exit 2; end
end
exit 0

tampered:
  m = condition("O")~message
  if m~pos("does not match its SHA-256") > 0 then do
    say "PASS GW22 a changed object is refused:" m~left(100)
    exit 0
  end
  say "FAIL GW22 unexpected error:" m
  exit 1

::class LocalWorld
::method init
  expose objs
  objs = .directory~new
::method read
  expose objs
  use strict arg name
  if objs~hasIndex(name) then return objs[name]
  return ""
::method write
  expose objs
  use strict arg name, data
  objs[name] = data
::method send
  /* dev6 (GW42): an effect is recorded, and it never carries a provider key or a header */
  expose sent
  use strict arg name, text
  if symbol("sent") \== "VAR" then sent = .array~new
  low = text~lower
  if low~pos("testkey") > 0 | low~pos("authorization") > 0 | low~pos("x-api-key") > 0 | low~pos("bearer ") > 0 then
    raise syntax 93.900 array("GW42: effect" name "carries a key or a header")
  sent~append(name)
::method sentNames
  expose sent
  if symbol("sent") \== "VAR" then return ""
  return sent~makeString("L", " ")
::method objects
  expose objs
  return objs~items

::requires "CornermanGridService.cls"
