/* dds2bms.rex -- the AS/400's customer screen on the designer's form, and from there to MVS as BMS: examples/CUSTMNT.dspf -> CUSTSET.bms.
   Everything goes through the buttons of the two views.   usage: rexx dds2bms.rex PLUGINS OUT.bms
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg plugins out .
here = filespec("location", .context~package~name)
host = .OodPluginHost~new(plugins); host~enable("screens"); .OodUi~use("en"); pr = .OodProject~new("Custset")
s = .stream~new(here"../examples/CUSTMNT.dspf"); pr~addDoc("CUSTMNT", "CUSTMNT.dspf", s~charIn(1, s~chars)); s~close
a = host~viewOpen("screens", "as400", pr); b = host~viewOpen("screens", "mvs", pr)
do r over .array~of("CUSTREC", "CONFIRM"); say host~viewAct(a, "toform", row(host, a, r), "")~substr(3); end
d = pr~formNamed("CUSTREC")~design                                       -- on the form: the day, two keys more
call add d, "EDIT", 1, 72, 6, "DAY", "READONLY"; call add d, "STATIC", 24, 24, 9, , , "F4=Delete"; call add d, "STATIC", 24, 36, 7, , , "F8=Next"
do c over d~controls; if c~prop("text")~abbrev("whole pounds") then d~setGeometry(c~name, c~x - 4, c~y, c~w, c~h); end     -- a 3270 needs one blank here or three
do r over .array~of("CUSTREC", "CONFIRM"); say host~viewAct(b, "tosource", 1, r)~substr(3); end
do x over .array~of("CUST#|UNPROT NUM IC", "BALANCE|ASKIP", "MSG|BRT", "'Customer Maintenance'|BRT", "ANSWER|IC")     -- Set, field by field
  parse var x f "|" what; say host~viewAct(b, "set", row(host, b, f), what)~substr(3)
end
do doc over pr~docs; if doc~file~right(4) == ".bms" then do; s = .stream~new(out); s~open("write replace"); s~charOut(doc~text); s~close; end; end
do r over .array~of("CUSTREC", "CONFIRM"); say host~viewAct(b, "check", row(host, b, r), "")~substr(3); end
exit 0
row: procedure                             -- the row of a record or field in a view
  use arg host, v, name
  n = 0; do l over host~viewData(v, 1)~makeArray("0a"x); parse var l kind ("09"x) first ("09"x) .; if kind \== "row" then iterate; n += 1; if first~strip == name then return n; end
  raise syntax 93.900 array("There is no" name "in the view.")
add: procedure
  use arg d, type, line, col, w, name = "", opts = "", text = ""
  x = (col - 1) * 4; y = (line - 1) * 8; c = d~addControl(type, x, y); d~setGeometry(c, x, y, w * 4, 8)
  if text \== "" then d~setProp(c, "text", text); if opts \== "" then d~setProp(c, "opts", opts); if name \== "" then d~setProp(c, "name", name)
  return
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
