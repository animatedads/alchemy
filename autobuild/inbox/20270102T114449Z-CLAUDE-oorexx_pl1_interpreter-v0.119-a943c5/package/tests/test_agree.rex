#!/usr/bin/env rexx
/* test_agree.rex - what the doors show against the run itself: the trace, the */
/* listener, the coverage, the watch, the stops, the steps and the injections  */
/* must tell the same story, and looking must change nothing.                   */
/*   rexx tests/test_agree.rex [name ...]                                       */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                             */
/* The package folder src must be on REXX_PATH. Exit 0 only if all pass.        */
signal on syntax name failed
parse source . . me
dir = me~left(me~lastPos("/")) || "programs/"
names = "payroll_weekly loan_table parts_explosion sales_report card_edit master_union words_f solve_f as400_orders whole_parts_as400 db_numbers_as400 as400_invoices",
        "debt_ageing table_query macro_tables macro_layout calculator word_tree_area on_unit_model procedure_model storage_model flow_model"
if .sysCArgs~items > 0 then names = .sysCArgs~makeString("L", " ")
bad = 0
do n over names~makeArray(" ")
  said = agree(dir, n)
  if said == "" then call progress "PASS" n
  else do
    bad = bad + 1
    call progress "FAIL" n":" said
  end
end
call progress (bad = 0)~?("PASS", "FAIL") "agree"
exit (bad > 0)

failed:
  call progress "FAIL agree: error" condition("O")~code condition("O")~message "line" sigl
  exit 1

::requires "PlEngine.cls"
::requires "PlBench.cls"
::requires "PlProgress.cls"

/* an engine for the program, as its directives say */
::routine engineFor
  use arg dir, source, in
  e = .PlEngine~new
  do line over source~makeArray("0A"x)
    parse var line "/*#" key ":" value "*/"
    if line~pos("/*#") = 0 then iterate
    key = key~strip
    value = value~strip
    select case key
      when "flavour" then do
        if value == "zos" then e~dialect = .PlDialectEnterpriseZos~new
        else if value == "f" then e~dialect = .PlDialectF~new
        else if value == "as400" then e~dialect = .PlDialectAs400~new
      end
      when "limits" then do
        if value~wordPos("dec31") > 0 then e~dialect~maxFixedDec = 31
        if value~wordPos("bin63") > 0 then e~dialect~maxFixedBin = 63
      end
      when "input" then in~text = readAll(dir || value)
      when "dd" then do
        parse var value dd "=" path
        recs = readAll(dir || path~strip)~makeArray("0A"x)
        if path~strip~right(4) == ".hex" then do
          bytes = .array~new
          do h over recs
            if h~strip \== "" then bytes~append(h~strip~x2c)
          end
          recs = bytes
        end
        e~datasets[dd~strip~upper] = recs
      end
      when "key" then do
        parse var value dd "=" start "," len "," fields
        if fields == "" then fields = .nil
        else fields = fields~space(0)~makeArray(",")
        e~keyed(dd~strip, start~strip, len~strip, fields)
      end
      otherwise nop
    end
  end
  return e

::routine readAll
  use arg name
  s = .stream~new(name)
  if s~query("exists") == "" then return ""
  t = s~charIn(1, s~chars)
  s~close
  return t

/* all that a run leaves behind, as one text */
::routine result
  use arg r
  t = r["outcome"] r["name"] r["line"] r["steps"] || "0A"x || r["output"]
  do fn over r["files"]~allIndexes~sort
    x = r["files"][fn]
    t = t || "0A"x || fn || "0A"x
    if x~isA(.String) then t = t || x
    else do rec over x
      t = t || rec~c2x || "0A"x
    end
  end
  return t

::routine agree
  use arg dir, n
  source = readAll(dir || n".pli")
  if source == "" then return "no such program"
  in = .directory~new
  in~text = ""
  e = engineFor(dir, source, in)
  plain = e~run(source, in~text)
  want = result(plain)
  steps = plain["steps"]
  if steps >= 20000 then return "more statements than the trace holds"
  /* 1. trace, listener and watch: nothing changes, and they count the same statements */
  e = engineFor(dir, source, in)
  e~traceOn = .true
  ear = .PlEar~new
  e~listener = ear
  do v over plain["vars"]~allIndexes
    e~watch(v)
  end
  r = e~run(source, in~text)
  if result(r) \== want then return "a run that is watched gives another result"
  if r["trace"]~items \= steps then return "the trace has" r["trace"]~items "lines and the run" steps "statements"
  if ear~heard~items \= steps then return "the listener heard" ear~heard~items "statements of" steps
  tally = .directory~new
  i = 0
  do t over r["trace"]
    i = i + 1
    ln = t~word(1)
    if ear~heard[i] \== ln t~word(2) then return "statement" i": the trace says" t", the listener" ear~heard[i]
    tally[ln] = (tally[ln] == .nil)~?(1, 1 + (tally[ln] == .nil)~?(0, tally[ln]))
  end
  do ln over plain["coverage"]~allIndexes
    if plain["coverage"][ln] \== tally[ln] then return "line" ln": the coverage is" plain["coverage"][ln] "and the trace has it" tally[ln] "times"
  end
  lines = r["trace"]
  /* 2. stops after a number of statements: the line that is next is the one the trace has next */
  b = .PlBench~new(engineFor(dir, source, in), source, in~text)
  do part over .array~of(0, 7, 31, 50, 77, 100)
    k = (steps - 1) * part % 100
    r = b~goto(k)
    if r["outcome"] \== "PAUSED" then return "no stop after" k "statements:" r["outcome"]
    if r["steps"] \= k then return "asked to stop after" k "statements, stopped after" r["steps"]
    if r["line"] \= lines[k + 1]~word(1) then return "after" k "statements line" r["line"] "is said to be next, and the trace has" lines[k + 1]
    soFar = r["output"]~strip("T", "0A"x)
    if plain["output"]~left(soFar~length) \== soFar then return "after" k "statements the output is not the beginning of the whole output"
  end
  r = b~continue
  if result(r) \== want then return "a run that was stopped and went on gives another result"
  /* 3. a breakpoint stops at the arrival it names */
  do part over .array~of(13, 45, 90)
    k = steps * part % 100 + 1
    ln = lines[k]~word(1)
    e = engineFor(dir, source, in)
    e~breakAt(ln, 1)
    r = .PlBench~new(e, source, in~text)~continue
    if r["outcome"] \== "PAUSED" then return "no stop at line" ln":" r["outcome"]
    if r["line"] \= ln then return "the breakpoint is at line" ln "and the stop at" r["line"]
    first = 0
    do j = 1 to lines~items while first = 0
      if lines[j]~word(1) = ln then first = j
    end
    if r["steps"] + 1 \= first then return "the first arrival at line" ln "is statement" first "and the stop is before" (r["steps"] + 1)
  end
  /* 4. a null statement put in before a line that runs changes nothing but the count */
  k = steps * 60 % 100 + 1
  e = engineFor(dir, source, in)
  e~injectAt(lines[k]~word(1), ";", 1)
  r = e~run(source, in~text)
  r["steps"] = steps
  if result(r) \== want then return "a null statement injected before line" lines[k]~word(1) "changes the result"
  return ""

::class PlEar
::attribute heard
::method init
  expose heard
  heard = .array~new
::method statement
  expose heard
  use arg engine, line, kind, frame
  heard~append(line kind)
