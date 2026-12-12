/* Estate Grid JOB contract. Architecture: Alchemy; columnar algorithm: NoSQLServer.
 * Emulator manages MIs, replication, epoch fencing and residency. No host writes.
 */
::class ColumnarJob public
::method module_version class
  return "0.93-dev5"
::method module_lastChanged class
  return "2026-12-12"
::method init
  expose lines chunkRows
  use strict arg data, chunkRows
  lines = .array~new
  do l over data~makeArray(x2c("0A"))
    l = l~strip("T", x2c("0D"))
    if l \= "" then lines~append(l)
  end
::method steps
  expose lines chunkRows
  return (lines~items + chunkRows - 1) % chunkRows
::method zero
  return "0 0"
::method add
  use strict arg a, b
  numeric digits 40
  return (word(a,1) + word(b,1)) (word(a,2) + word(b,2))
::method compute
  expose lines chunkRows
  use strict arg k
  numeric digits 40
  stations = .array~new
  measures = .array~new
  do i = (k-1)*chunkRows+1 to min(k*chunkRows,lines~items)
    line = lines[i]
    parse var line station value
    if \datatype(station,"W") | \datatype(value,"W") then ,
      raise syntax 93.900 additional("Columnar grid fixture row is not INTEGER")
    stations~append(station)
    measures~append(value)
  end
  storedStation = .NoSQLColumnarCodec~encode(stations)
  storedValue = .NoSQLColumnarCodec~encode(measures)
  restoredStation = .NoSQLColumnarCodec~decode(storedStation)
  restoredValue = .NoSQLColumnarCodec~decode(storedValue)
  if restoredStation~items \= stations~items | restoredValue~items \= measures~items then ,
    raise syntax 93.900 additional("Columnar grid segment cardinality mismatch")
  -- Exercise the virtual relation itself, not just its physical codec.
  -- Each step is deterministic and replayable with no external side effects.
  raw = .table~new
  raw["name"] = "GRID_SEGMENT"
  raw["columns"] = .array~new
  do nameAndType over .array~of("station INTEGER", "amount INTEGER")
    column = .table~new
    column["name"] = nameAndType~word(1)
    column["type"] = nameAndType~word(2)
    raw["columns"]~append(column)
  end
  definition = .TableDefinition~new(raw)
  rows = .array~new
  do i = 1 to restoredStation~items
    if restoredStation[i] \== stations[i] | restoredValue[i] \== measures[i] then ,
      raise syntax 93.900 additional("Columnar grid codec mismatch")
    values = .table~new
    values["station"] = restoredStation[i]
    values["amount"] = restoredValue[i]
    rows~append(.DatabaseRow~new(values))
  end
  port = .NoSQLColumnarMemoryPort~new
  engine = .NoSQLColumnarEngine~new(port)
  ignore = engine~register("GRID_SEGMENT", definition, rows, 4)
  result = engine~selectColumnar("GRID_SEGMENT", ,
    .SQLComparisonPredicate~new("station", "=", "17"), "amount", "")
  if result~status \= .Error~SUCCESS then ,
    raise syntax 93.900 additional("Columnar grid query failed")
  if result~accessPath \= "COLUMNAR_PROJECT_LATE" then ,
    raise syntax 93.900 additional("Columnar grid query selected row path")
  matched = result~rows~items
  total = 0
  do match over result~rows
    total += match["amount"]
  end
  return matched total
::method report
  use strict arg total
  return "matching=" || word(total,1) "sum=" || word(total,2)
::requires "NoSQLServerColumnar.cls"
