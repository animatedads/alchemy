#!/usr/bin/env rexx
/* journal_tags.rex - what a Queue Fabric queue.journal is made of: records
 * and bytes per record tag, from a byte offset on (so the growth over a
 * period can be told apart from what was written at startup).  Each record
 * is one line, TAG|field|field..., the fields hex-encoded.  For the tags
 * that carry a queue or topic name as their first field, the counts are
 * also split by that name.
 *
 * Usage: rexx tests/journal_tags.rex JOURNAL [fromByte]
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  10 Dec 2026.
 */
parse arg path fromByte .
if path == "" then do
  say "usage: rexx tests/journal_tags.rex JOURNAL [fromByte]"
  exit 2
end
if fromByte == "" then fromByte = 0
numeric digits 20
s = .stream~new(path)
if s~open("read") \= "READY:" then do
  say "cannot read" path
  exit 2
end
if fromByte > 0 then do
  ignore = s~seek("=" || (fromByte + 1) "CHAR")
  /* skip the partial record the offset may fall in */
  if fromByte > 0 then ignore = s~lineIn
end
records = .table~new
bytes = .table~new
byName = .table~new
nested = .table~new
nestedBytes = .table~new
total = 0
totalBytes = 0
do while s~lines > 0
  l = s~lineIn
  parse var l tag "|" first "|" .
  n = l~length + 1
  records[tag] = valueOr(records, tag, 0) + 1
  bytes[tag] = valueOr(bytes, tag, 0) + n
  name = ""
  if first \== "" & first~verify("0123456789ABCDEF") = 0 & first~length // 2 = 0 then name = x2c(first)
  if name \== "" & name~verify(xrange("20"x, "7E"x)) = 0 then do
    k = tag name
    byName[k] = valueOr(byName, k, 0) + n
  end
  total += 1
  totalBytes += n
  /* a UOWCOMMIT carries the unit's operations as a hex-encoded QGRAPH1
     graph: each operation is a NODE line whose first string field is the
     operation's own tag (PPUT, PSTATE, ...); count those too */
  if tag == "UOWCOMMIT" & first \== "" then do
    g = x2c(first)
    do while g \== ""
      parse var g line "0A"x g
      if line~left(5) \== "NODE|" then iterate
      parse var line "NODE|" . "|A||S" inner "," .
      if inner == "" | inner~verify("0123456789ABCDEF") \= 0 then iterate
      op = "UOW:" || x2c(inner)
      nested[op] = valueOr(nested, op, 0) + 1
      nestedBytes[op] = valueOr(nestedBytes, op, 0) + line~length
    end
  end
end
s~close
say "records" total "bytes" totalBytes "from byte" fromByte "of" path
say "   records       bytes  share  tag"
do tag over sortedBy(bytes)
  say right(records[tag], 10) right(bytes[tag], 11) right(format(bytes[tag] * 100 / max(1, totalBytes), , 1), 5) || "%  " tag
end
if nested~items > 0 then do
  say "operations inside UOWCOMMIT records (decoded bytes):"
  do op over sortedBy(nestedBytes)
    say right(nested[op], 10) right(nestedBytes[op], 11) "        " op
  end
end
say "largest by tag and first field (queue, topic or identity):"
i = 0
do k over sortedBy(byName)
  i += 1
  if i > 15 then leave
  say right(byName[k], 11) right(format(byName[k] * 100 / max(1, totalBytes), , 1), 5) || "%  " k
end
exit 0

valueOr: procedure
  use arg t, k, d
  if t~hasIndex(k) then return t[k]
  return d

/* the table's indexes, largest value first */
sortedBy: procedure
  use arg t
  keys = t~allIndexes
  pairs = .array~new
  do key over keys
    pairs~append(right(t[key], 15, "0") || "09"x || key)
  end
  pairs = pairs~sort
  out = .array~new
  do i = pairs~items to 1 by -1
    parse value pairs[i] with . "09"x key
    out~append(key)
  end
  return out
