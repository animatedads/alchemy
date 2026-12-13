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
      if svc~effects(reqs[k]) \== "NONE" then do; say "r"k "EFFECTS" svc~effects(reqs[k]); exit 1; end
      reply = svc~handle(reqs[k], world)
      say "r"k reply "| state=" || .CgwWorkspace~sha(svc~state)~left(16) "objects=" || world~objects
    end
  end
  when mode = "DIRECT" then do
    root = .CgwWorkspace~scratchFolder
    store = root"store/"
    do k = 1 to reqs~items
      req = .CgwWorkspace~parse(reqs[k])
      side = .CgwWorkspace~scratchFolder
      say "r"k .CgwWorkspace~run(req, store, side)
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
  raise syntax 93.900 array("the CORNERMAN service has no external effects (GW21)")
::method objects
  expose objs
  return objs~items

::requires "CornermanGridService.cls"
