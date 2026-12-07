/* Actual MiniNotesApp, live document objects, no storage benchmark claim. */
root = value("MININOTES_DB_ROOT",,"ENVIRONMENT")
if root = "" then raise syntax 93.900 array("isolated root required")
app = .MiniNotesApp~new(root)
do i = 1103 to 1 by -1
  key = "NN-" || i~right(4,"0")
  ignore = app~createDocument("Purchase Request",key,"Document " || key)
end
call time "R"
ui = .MiniNotesCliUi~new(app)
elapsed = time("E")
if ui~screen~table~count \= 50 then raise syntax 93.900 array("initial window not 50")
seen = .Directory~new
expected = 1
do page = 1 to 23
  table = ui~screen~table
  if table~count > 50 then raise syntax 93.900 array("unbounded projection")
  do i = 1 to table~count
    row = table~row(i)
    identity = row[1]
    if seen~hasIndex(identity) then raise syntax 93.900 array("duplicate page identity")
    seen[identity] = .true
    key = row[2][1]
    if key \== "NN-" || expected~right(4,"0") then raise syntax 93.900 array("page gap/order")
    expected += 1
  end
  if page < 23 then ui~executeCommand("page next")
end
if seen~items \= 1103 then raise syntax 93.900 array("incomplete corpus traversal")
say "BOUNDED_CLI_CORPUS_PASS documents="seen~items "pages=23 first_page_seconds="elapsed
exit 0
::requires "MiniNotesCliUi.cls"
