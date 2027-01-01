/* CsvReader.cls -- one record of a comma separated file at a time, by the name of the column. Quotes, doubled quotes and line ends inside quotes.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::class CsvReader public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::method init
  expose in names fields
  use strict arg file
  in = .Stream~new(file); if in~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" file)
  names = .StringTable~new; fields = self~record
  do i = 1 to fields~items; names[fields[i]] = i; end
::method next
  expose fields
  fields = self~record
  return fields \== .nil
::method "[]"
  expose names fields
  use strict arg name
  return fields[names[name]]
::method record private
  expose in
  if in~lines = 0 then return .nil
  line = in~lineIn~strip("T", "0D"x)
  do while line~countStr('"') // 2 = 1 & in~lines > 0; line = line || "0A"x || in~lineIn~strip("T", "0D"x); end
  return self~class~fields(line)
/* the fields of one line */
::method fields class
  use strict arg line
  out = .Array~new
  do forever
    if line~left(1) == '"' then do
      at = 2
      do forever; q = line~pos('"', at); if q = 0 then do; q = line~length + 1; leave; end; if line~subChar(q + 1) \== '"' then leave; at = q + 2; end
      out~append(line~substr(2, q - 2)~changeStr('""', '"')); rest = line~substr(q + 1)
      if rest == "" then leave; line = rest~substr(2)
    end
    else do
      c = line~pos(","); if c = 0 then do; out~append(line); leave; end
      out~append(line~left(c - 1)); line = line~substr(c + 1)
    end
  end
  return out
