/* EstateCountApp.cls - the framework's own qualification application.
 *
 * Counts lines, words and bytes of one text material across many units,
 * then reduces the counts to one total. It exercises every part of the
 * EstateApp contract that a real application (Knowledge Field, the Learner)
 * relies on:
 *   plan    byte ranges whose edges are moved to the next newline, so no
 *           line is cut (the boundaryProof says so)
 *   run     a bounded read of the unit's core range, one staged output
 *   split   a unit that ran out of memory is halved at a newline
 *   reduce  one REDUCE unit sums the per-unit counts
 *   commit  answers the total
 * and, for the qualification only, request switches that make units fail
 * on purpose: crashOnce (SIGKILL on the first attempt), failInput (always
 * an INPUT failure), oomAbove (the out-of-memory verdict when a range is
 * larger than N bytes), slowMs (a pause per read). A real kernel OOM kill
 * is told apart from a crash by the MI (EstateRunner.cls), not by the app.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
::class EstateCountApp public subclass EstateApp

::method appId
  return "estate.count"

::method unitKinds
  return .array~of(.EstateUnitKind~new("COUNT", .array~new, 32, 64, "", .true), .EstateUnitKind~new("REDUCE", .array~new, 32, 64, "", .false))

/* request: input (objectId), units, and the qualification switches */
::method plan
  use strict arg planId, request, pctx
  ref = pctx~describe(request["input"])
  n = max(1, valueOr(request, "units", 4))
  size = ref~sizeBytes
  cuts = .array~of(0)
  do i = 1 to n - 1
    cut = self~lineStart(pctx, ref, (size * i) % n)
    if cut > cuts[cuts~items] & cut < size then cuts~append(cut)
  end
  cuts~append(size)
  units = .array~new
  do i = 1 to cuts~items - 1
    units~append(self~countUnit(planId, "count-" || i, ref, cuts[i], cuts[i + 1] - 1, request))
  end
  return units

::method countUnit private
  use strict arg planId, unitId, ref, first, last, request
  p = .table~new
  do k over .array~of("crashOnce", "failInput", "oomAbove", "slowMs")
    if request~hasIndex(k) then p[k] = request[k]
  end
  range = .EstateRange~new("BYTES", first, last, first, last, "newline-aligned")
  return .EstateUnit~new(planId, unitId, self~appId, "COUNT", .array~of(ref), range, p)

/* the first byte of the line that contains offset (0 stays 0) */
::method lineStart private
  use strict arg pctx, ref, offset
  if offset <= 0 then return 0
  pos = offset
  do while pos < ref~sizeBytes
    block = pctx~peek(ref, pos, 4096)
    if block == "" then return ref~sizeBytes
    nl = block~pos("0a"x)
    if nl > 0 then return pos + nl
    pos += block~length
  end
  return ref~sizeBytes

::method run
  use strict arg unit, ctx
  if unit~kind == "REDUCE" then return self~runReduce(unit, ctx)
  p = unit~params
  me = SysQueryProcess("PID")
  if valueOr(p, "failInput", "") == unit~unitId then return .EstateUnitResult~failed("INPUT", "this unit's input is refused on purpose (failInput)")
  if valueOr(p, "crashOnce", "") == unit~unitId & ctx~attempt = 1 then ignore = SysKill(me, 9)
  r = unit~range
  /* qualification: a range above oomAbove bytes answers the verdict a unit
     gives when it runs out of memory, so the decider's split is exercised
     without starving the test machine */
  if valueOr(p, "oomAbove", 0) > 0 then if r~coreLast - r~coreFirst + 1 > p["oomAbove"] then return .EstateUnitResult~failed("ENVIRONMENT", "MEMORY: range of" r~coreLast - r~coreFirst + 1 "bytes is above oomAbove" p["oomAbove"])
  slow = valueOr(p, "slowMs", 0)
  reader = ctx~open(unit~inputs[1])
  lines = 0
  words = 0
  bytes = 0
  carry = ""
  do until reader~atEnd
    data = reader~read(65536)
    bytes += data~length
    lines += data~countStr("0a"x)
    text = carry || data
    /* a word cut by the block edge is carried to the next block */
    last = text~lastPos(" ")~max(text~lastPos("0a"x))~max(text~lastPos("09"x))
    select
      when reader~atEnd then carry = ""
      when last > 0 then do
        carry = text~substr(last + 1)
        text = text~left(last)
      end
      otherwise do
        /* no separator yet: the whole block is part of one word */
        carry = text
        text = ""
      end
    end
    words += text~translate("  ", "0a09"x)~words
    if slow > 0 then call SysSleep slow / 1000
  end
  words += carry~translate("  ", "0a09"x)~words
  reader~close
  out = ctx~output("counts")
  out~write(lines words bytes)
  out~close
  c = .table~new
  c["lines"] = lines
  c["words"] = words
  c["bytes"] = bytes
  return .EstateUnitResult~ok(c)

::method runReduce private
  use strict arg unit, ctx
  lines = 0
  words = 0
  bytes = 0
  do ref over unit~inputs
    reader = ctx~open(ref)
    text = ""
    do until reader~atEnd
      text = text || reader~read(4096)
    end
    reader~close
    parse var text l w b .
    lines += l
    words += w
    bytes += b
  end
  out = ctx~output("total")
  out~write(lines words bytes)
  out~close
  c = .table~new
  c["lines"] = lines
  c["words"] = words
  c["bytes"] = bytes
  return .EstateUnitResult~ok(c)

/* halve at a newline; a range of one line cannot be split */
::method split
  use strict arg unit, pctx
  if unit~kind \== "COUNT" then return .nil
  r = unit~range
  ref = unit~inputs[1]
  mid = self~lineStart(pctx, ref, (r~coreFirst + r~coreLast + 1) % 2)
  if mid <= r~coreFirst | mid > r~coreLast then return .nil
  request = unit~params
  a = self~countUnit(unit~planId, unit~unitId || ".1", ref, r~coreFirst, mid - 1, request)
  b = self~countUnit(unit~planId, unit~unitId || ".2", ref, mid, r~coreLast, request)
  return .array~of(a, b)

::method reduceUnit
  use strict arg planId, results, pctx
  inputs = .array~new
  do id over results~allIndexes~sort
    do ref over results[id]~outputs
      inputs~append(ref)
    end
  end
  return .EstateUnit~new(planId, "reduce", self~appId, "REDUCE", inputs)

::method commit
  use strict arg planId, outputs, pctx
  if outputs~items = 0 then return "no output"
  path = pctx~material~localPath(outputs[1])
  text = charin(path, 1, outputs[1]~sizeBytes)
  call stream path, "c", "close"
  parse var text l w b .
  return "lines" l "words" w "bytes" b

::routine valueOr
  use arg t, k, default
  if t~hasIndex(k) then return t[k]
  return default

::requires "EstateApp.cls"
::requires "rxunixsys" LIBRARY
