/* RpgTests.cls -- what programs should do, kept beside them as text (NAME.rpgtest):

     test  net pay                a test and its name
     of    PAYROLL                the program it runs
     expect 41.00 hours: 415.00   a line it prints, in order; none: it prints nothing
     value TOTAL = 107            a field when it has ended
     refused DIVIDE_BY_ZERO       it ends in this error
     from  kept                   how it came about: kept (from a run here), typed, or real (IBM's own system)

   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                          */

::class RpgTest public
::attribute name
::attribute program
::attribute expect get
::attribute values get                     -- .Array of .Array(field, value)
::attribute refused
::attribute from
::attribute line                           -- where it stands in the document
::attribute said                           -- after a run: PASS, or what differs
::method init
  expose expect values
  use strict arg name
  expect = .array~new; values = .array~new
  self~name = name; self~program = ""; self~refused = ""; self~from = "typed"; self~line = 0; self~said = ""
::method judge                             -- an RpgResult against it
  expose expect values
  use strict arg r
  self~said = self~verdict(r)
  return self~said
::method verdict private
  expose expect values
  use strict arg r
  if r~status == "UNAVAILABLE" then return "NOT RUN:" r~message
  if self~refused \== "" then do
    if r~status \== "REFUSED" then return "FAIL: it should end in" self~refused", and it ended well"
    if r~code \== self~refused then return "FAIL: it should end in" self~refused", and it ended in" r~code
  end
  else if r~status == "REFUSED" then return "FAIL:" r~code "at" r~member "line" r~line":" r~message
  else if r~status == "LIMIT" then return "FAIL:" r~message
  do i = 1 to max(expect~items, r~output~items)
    a = "(nothing)"; b = "(nothing)"
    if i <= expect~items then a = expect[i]
    if i <= r~output~items then b = r~output[i]~strip("T")
    if a \== b then return "FAIL: line" i "should be '" || a || "' and is '" || b || "'"
  end
  if values~items > 0 then do
    if r~session == .nil then return "NOT RUN: this engine shows no fields"
    have = .directory~new
    do v over r~session~values; have[v[1]] = v[3]; end
    do v over values
      h = have[v[1]~upper]
      if h == .nil then return "FAIL: the program has no field" v[1]
      if h \== v[2] then do
        same = .false
        if h~datatype("N") & v[2]~datatype("N") then if h = v[2] then same = .true
        if \same then return "FAIL:" v[1] "should be" v[2] "and is" h
      end
    end
  end
  return "PASS"

::class RpgTests public
::method read class                        -- .Array of RpgTest from a document's text; refused with the line
  use strict arg text
  out = .array~new; t = .nil; n = 0
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    n += 1
    if l~strip == "" | l~strip~left(2) == "--" then iterate
    parse var l key rest
    rest = rest~strip("T")
    if key \== "test" & t == .nil then raise syntax 93.900 array("Line" n":" "'"key"' stands before the first test.")
    select case key
      when "test" then do; t = .RpgTest~new(rest~strip); t~line = n; out~append(t); end
      when "of" then t~program = rest~strip~upper
      when "expect" then t~expect~append(rest)
      when "value" then do
        parse var rest f "=" v
        if v == "" then raise syntax 93.900 array("Line" n": a value is FIELD = VALUE.")
        t~values~append(.array~of(f~strip~upper, v~strip))
      end
      when "refused" then t~refused = rest~strip~upper
      when "from" then t~from = rest~strip
      otherwise raise syntax 93.900 array("Line" n": '"key"' is none of test, of, expect, value, refused, from.")
    end
  end
  do t over out; if t~program == "" then raise syntax 93.900 array("Line" t~line": the test '"t~name"' names no program (of NAME)."); end
  return out
::method keep class                        -- a run as a test, to be read before it is trusted
  use strict arg name, program, r
  o = .array~of("test" name, "of" program, "from kept")
  if r~status == "REFUSED" then o~append("refused" r~code)
  do l over r~output; o~append(("expect" l)~strip("T")); end
  return o~makeString("L", "0a"x) || "0a"x
