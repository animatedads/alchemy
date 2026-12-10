/* PairFixture.cls - test fixtures for alchemy_rto_pair: a part that sums
 * k*k one k a step, and a wire the test drives by hand (lose, repeat,
 * alter, deliver).  Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
 */
::class SquaresPart subclass AlchemyClusteredApp public
::attribute cDone get
::attribute cSum get
::method init
  expose lo hi done sum cDone cSum journal
  use strict arg partId, nodeId, role, lo, hi, journal
  done = 0; sum = 0; cDone = 0; cSum = 0
  forward class (super) array (partId, nodeId, role, .nil)
::method finished
  expose lo hi cDone
  return lo + cDone > hi
::method proposeNext
  expose lo cDone cSum
  k = lo + cDone
  d = .Directory~new
  d["done"] = cDone + 1
  d["sum"] = cSum + k * k
  return d
::method commitMirrored
  expose done sum journal
  use strict arg state, seq
  done = state["done"]; sum = state["sum"]
  ok = self~commitMirroredState("STEP-" || seq, seq)
  if ok then journal~append(self~activationEpoch || ":" || seq || ":" || sum)
  return ok
::method commitLocal
  expose done sum journal
  use strict arg state
  done = state["done"]; sum = state["sum"]
  seq = self~commitState("STEP-" || done)
  journal~append(self~activationEpoch || ":" || seq || ":" || sum)
  return seq
::method rtoExportState
  expose done sum
  d = .Directory~new; d["done"] = done; d["sum"] = sum
  return d
::method rtoImportState
  expose done sum
  use strict arg d
  done = d["done"]; sum = d["sum"]
::method rtoCommitLocalState
  expose done sum cDone cSum
  cDone = done; cSum = sum
::method rtoCommitReplayState
  expose done sum cDone cSum
  cDone = done; cSum = sum
::method rtoRollbackToCommitted
  expose done sum cDone cSum
  done = cDone; sum = cSum
::method rtoBind; return .true
::method rtoActivate; return .true

/* the wire: messages wait in order until the test delivers them */
::class TestWire public
::attribute trace get
::attribute lost get
::method init
  expose waitingMessages holders drops alter trace lost
  waitingMessages = .array~new
  holders = .Directory~new
  drops = .Directory~new
  alter = ""
  trace = .array~new
  lost = 0
::method hold
  expose holders
  use strict arg role, handler
  holders[role] = handler
::method vacate
  expose holders
  use strict arg role
  ignore = holders~remove(role)
::method drop            /* lose the next n messages of a type */
  expose drops
  use strict arg type, n = 1
  drops[type] = n
::method alterNext       /* change one character of the next image's envelope */
  expose alter
  use strict arg type
  alter = type
::method clear
  expose waitingMessages
  waitingMessages = .array~new
::method depth
  expose waitingMessages
  return waitingMessages~items
::method pairSend
  expose waitingMessages drops lost
  use strict arg toRole, type, partId, d
  if drops~hasIndex(type) then if drops[type] > 0 then do
    drops[type] = drops[type] - 1
    lost += 1
    return .true
  end
  waitingMessages~append(.array~of(toRole, type, d~copy))
  return .true
/* deliver the oldest message; answers what its handler said, or "" */
::method deliverOne
  expose waitingMessages holders alter trace lost
  if waitingMessages~items = 0 then return ""
  m = waitingMessages~remove(1)
  /* remove leaves a gap in an Array: rebuild */
  rest = .array~new
  do x over waitingMessages
    rest~append(x)
  end
  waitingMessages = rest
  role = m[1]; type = m[2]; d = m[3]
  h = holders[role]
  if h == .nil then do
    lost += 1
    trace~append(type "-> nobody")
    return "NOBODY"
  end
  if type == alter then do
    alter = ""
    e = d["env"]
    spot = e~length % 2
    c = e~subchar(spot)
    if c == "1" then c = "2"; else c = "1"
    d["env"] = e~left(spot - 1) || c || e~substr(spot + 1)
  end
  said = "UNHANDLED"
  select
    when type == "DELTA" | type == "BASELINE" then if h~hasMethod("ONIMAGE") then said = h~onImage(type, d["env"])
    when type == "COMMIT" then if h~hasMethod("ONCOMMIT") then said = h~onCommit(d["seq"], d["epoch"])
    when type == "ACK" then if h~hasMethod("ONACK") then said = h~onAck(d["seq"], d["epoch"])
    when type == "BASELINE_ACK" then if h~hasMethod("ONBASELINEACK") then said = h~onBaselineAck(d["seq"], d["epoch"])
    otherwise nop
  end
  trace~append(type "->" said)
  return said
::method drain
  n = 0
  do while self~depth > 0 & n < 1000
    ignore = self~deliverOne
    n += 1
  end
  return n

::requires "AlchemyClusteredApp.cls"
