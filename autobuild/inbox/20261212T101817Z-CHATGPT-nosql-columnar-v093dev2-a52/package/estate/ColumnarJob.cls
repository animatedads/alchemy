/* Estate Grid JOB contract. Architecture: Alchemy; columnar algorithm: NoSQLServer.
 * Emulator manages MIs, replication, epoch fencing and residency. No host writes.
 */
::class ColumnarJob public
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
  matched = 0
  total = 0
  do i = 1 to restoredStation~items
    if restoredStation[i] \== stations[i] | restoredValue[i] \== measures[i] then ,
      raise syntax 93.900 additional("Columnar grid codec mismatch")
    if restoredStation[i] = "17" then do
      matched += 1
      total += restoredValue[i]
    end
  end
  return matched total
::method report
  use strict arg total
  return "matching=" || word(total,1) "sum=" || word(total,2)
::requires "NoSQLServerColumnar.cls"
