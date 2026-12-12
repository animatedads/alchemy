/* A first NotNotes document-browser layout authored using the accepted
 * ooDialog Designer model; it generates plain upstream ooDialog source.
 * Architecture Tom Dyer. Consumer integration ChatGPT, 12 December 2026.
 * No authentication, signing or application mutation is present here. */
::class NotNotesBrowserDesign public
::method build class
  d=.OodDesign~new("NotNotesBrowser")
  d~setProp("form","title","NotNotes - Documents")
  d~setProp("form","w",400)
  d~setProp("form","h",230)
  d~setProp("form","resizable",1)
  /* This is a presentation-side reference, not an authenticated credential. */
  d~setVar("uiModel",".nil")
  n=d~addControl("STATIC",8,6)
  d~setProp(n,"name","heading")
  d~setProp("heading","text","Documents")
  d~setGeometry("heading",8,6,156,12)
  n=d~addControl("LISTBOX",8,22)
  d~setProp(n,"name","documents")
  d~setGeometry("documents",8,22,157,174)
  d~setProp("documents","anchor","LEFT TOP BOTTOM")
  n=d~addControl("STATIC",174,6)
  d~setProp(n,"name","detailHeading")
  d~setProp("detailHeading","text","Selected document")
  d~setGeometry("detailHeading",174,6,216,12)
  n=d~addControl("EDIT",174,22)
  d~setProp(n,"name","detail")
  d~setProp("detail","opts","READONLY MULTILINE")
  d~setGeometry("detail",174,22,216,174)
  d~setProp("detail","anchor","LEFT TOP RIGHT BOTTOM")
  n=d~addControl("STATIC",8,200)
  d~setProp(n,"name","status")
  d~setProp("status","text","No authenticated read session")
  d~setGeometry("status",8,200,380,10)
  d~setProp("status","anchor","LEFT RIGHT BOTTOM")
  n=d~addControl("PUSHBUTTON",8,212)
  d~setProp(n,"name","refreshButton")
  d~setProp("refreshButton","text","Refresh")
  d~setGeometry("refreshButton",8,212,70,14)
  d~setProp("refreshButton","anchor","LEFT BOTTOM")
  n=d~addControl("PUSHBUTTON",320,212)
  d~setProp(n,"name","closeButton")
  d~setProp("closeButton","text","Close")
  d~setProp("closeButton","role","CANCEL")
  d~setGeometry("closeButton",320,212,70,14)
  d~setProp("closeButton","anchor","RIGHT BOTTOM")

  d~setEventCode("form","INIT", -
    'self~uiModel=.local["NOTNOTES.UI.MODEL"]' || "0a"x || -
    'self~reloadPage')
  d~setEventCode("refreshButton","CLICKED","self~reloadPage")
  d~setEventCode("documents","SELCHANGE","self~showSelected")

  d~setMethod("reloadPage", -
    'self~documents~deleteAll' || "0a"x || -
    'self~detail~setText("")' || "0a"x || -
    'if self~uiModel==.nil then do' || "0a"x || -
    '  self~status~setText("No authenticated read session")' || "0a"x || -
    '  return' || "0a"x || -
    'end' || "0a"x || -
    'if \self~uiModel~refresh(0,50) then do' || "0a"x || -
    '  self~status~setText(self~uiModel~state)' || "0a"x || -
    '  return' || "0a"x || -
    'end' || "0a"x || -
    'do row over self~uiModel~entries' || "0a"x || -
    '  self~documents~add(row["TITLE"] || " [" || row["STATUS"] || "]")' || "0a"x || -
    'end' || "0a"x || -
    'self~status~setText("Ready - " || self~uiModel~total || " documents")')
  d~setMethod("showSelected", -
    'if self~uiModel==.nil then return' || "0a"x || -
    'index=self~documents~selectedIndex' || "0a"x || -
    'rows=self~uiModel~entries' || "0a"x || -
    'if index<1 | index>rows~items then return' || "0a"x || -
    'row=rows[index]' || "0a"x || -
    'if \self~uiModel~choose(row["KEY"],row["IDENTITY"]) then do' || "0a"x || -
    '  self~detail~setText("")' || "0a"x || -
    '  self~status~setText(self~uiModel~state)' || "0a"x || -
    '  return' || "0a"x || -
    'end' || "0a"x || -
    'doc=self~uiModel~current' || "0a"x || -
    'self~detail~setText("Title: " || doc["TITLE"] || "0a"x || "Status: " || doc["STATUS"] || "0a"x || "Form: " || doc["FORM"] || "0a"x || "Identity: " || doc["IDENTITY"])')
  return d
::requires "OodDesigner.cls"
