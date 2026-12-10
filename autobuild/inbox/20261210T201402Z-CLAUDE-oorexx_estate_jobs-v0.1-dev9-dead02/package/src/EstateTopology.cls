/* EstateTopology.cls - the estate's nodes, from config/estate.json.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
/* ------------------------------------------------------------------ */
/* The estate's shape, from config/estate.json                          */
/* ------------------------------------------------------------------ */
::class EstateTopology public
::attribute decider get
::attribute mis get

::method init
  expose decider mis
  use strict arg config
  decider = config~setting("decider")
  if decider == .nil then raise syntax 88.900 array("config/estate.json has no decider section")
  decider = plain(decider)
  mis = config~setting("mis")
  if mis == .nil then mis = .array~new
  mis = plain(mis)
  ids = .set~new
  do n over self~nodes
    do field over .array~of("id", "queueManager", "address", "listenPort")
      if \n~hasIndex(field) then raise syntax 88.900 array("estate node is missing" field || ":" n~makeString)
    end
    if ids~hasIndex(n["id"]~lower) then raise syntax 88.900 array("estate node id used twice:" n["id"])
    ids~put(n["id"]~lower)
  end

::method nodes
  expose decider mis
  all = .array~of(decider)
  do m over mis
    all~append(m)
  end
  return all

::method node
  use strict arg id
  do n over self~nodes
    if n["id"]~lower == id~lower then return n
  end
  return .nil

/* the decider talks to every MI; an MI talks to the decider only */
::method peersOf
  expose decider mis
  use strict arg id
  if id~lower == decider["id"]~lower then return mis
  return .array~of(decider)

/* dev9: MIs also talk to each other, LIVE to SPARE, for the parts they
   hold as RTO2 pairs */
::method meshOf
  expose decider mis
  use strict arg id
  out = .array~new
  if id~lower == decider["id"]~lower then return out
  do m over mis
    if m["id"]~lower \== id~lower then out~append(m)
  end
  return out

::method isDecider
  expose decider
  use strict arg id
  return id~lower == decider["id"]~lower

/* json.cls answers its own string and boolean subclasses. Those cannot
   travel in a Queue Fabric payload or be compared as plain addresses, so
   the topology keeps plain ooRexx strings, arrays and tables only. */
::routine plain
  use arg v
  if v~isA(.Array) then do
    a = .array~new
    do x over v
      a~append(plain(x))
    end
    return a
  end
  if v~isA(.MapCollection) then do
    t = .table~new
    do k over v~allIndexes
      t["" || k] = plain(v[k])
    end
    return t
  end
  if v == .true then return .true
  if v == .false then return .false
  return "" || v

::requires "EstateKit.cls"
