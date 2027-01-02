/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesSiteReport.cls: the report of a job of Site Testing as a PDF.      */
/* It says what the model condition report of BS 7671:2018+A4:2026 asks for,  */
/* in a layout of our own, without anybody's logo, scheme or numbers.  It is  */
/* made from a Certificate: signed by who inspected, authorised by another.   */
::class NotNotesSiteReport public
::constant NOTICE "DEMONSTRATION. Not a certificate of any scheme. To be checked by a competent person before it is used."

::method init
  expose workspace nodeId certificate job site documents
  use strict arg workspace, nodeId, certificate
  job = certificate~relatedDocument("CertJob")
  site = .nil
  if job \== .nil then site = job~relatedDocument("JobSite")
  documents = .directory~new
  node = workspace~node(nodeId)
  do documentId over node~documentIds~sort
    document = node~document(documentId)
    if \self~isOfJob(document) then iterate
    if \documents~hasIndex(document~formName) then documents[document~formName] = .array~new
    documents[document~formName]~append(document)
  end

/* Up from an outlet to its circuit, its board, its job.                      */
::method isOfJob private
  expose job
  use strict arg document
  if job == .nil then return .false
  do name over .array~of("BoardJob", "ApplianceJob", "SeenJob", "VisitJob")
    target = document~relatedDocument(name)
    if target \== .nil then return target~documentId == job~documentId
  end
  do name over .array~of("OutletCircuit", "TestCircuit", "CircuitBoard")
    target = document~relatedDocument(name)
    if target \== .nil then return self~isOfJob(target)
  end
  return .false
::method all private                 -- by their names
  expose documents
  use strict arg form, sorted
  if \documents~hasIndex(form) then return .array~new
  return documents[form]~stableSortWith(.NotNotesByField~new(sorted))

::method text private
  expose workspace
  use strict arg document, name
  if document == .nil then return ""
  return workspace~pdfText(workspace~displayText(document~field(name)))
/* A number as it is read: four figures after the point at most, so */
/* that a limit is not rounded to the reading that is over it.                */
::method number private
  use strict arg document, name
  value = self~text(document, name)
  if \value~datatype("N") then return value
  value = value~format( , 4)~strip
  if value~pos(".") > 0 then value = value~strip("T", "0")~strip("T", ".")
  return value
::method or private                  -- an empty one is said, not left out
  use strict arg text, other = "not recorded"
  if text~strip == "" then return other
  return text
::method withUnit private
  use strict arg document, name, unit
  value = self~number(document, name)
  if value == "" then return "not recorded"
  if value == "N/A" | value == "LIM" then return value
  return value unit
::method label private
  expose workspace
  use strict arg document, reference
  target = document~relatedDocument(reference)
  if target == .nil then return ""
  return workspace~pdfText(workspace~documentLabel(target))

::method head private
  use strict arg report, text
  report~addParagraph(text, 11, .true, 4)

::method table private               -- headers, widths, rows; or a sentence when there are none
  use strict arg report, headers, widths, rows, none
  if rows~items = 0 then do
    report~addParagraph(none, 9, .false, 8)
    return
  end
  table = .PdfTable~new(headers, widths)
  table~fontSize = 7
  table~addRows(rows)
  report~addTable(table)
  report~addParagraph(" ", 6, .false, 4)

/* C1 or C2 among the observations, as the 2026 form has it: C3 and FI are    */
/* advice and do not change the assessment.                                   */
::method assessment
  do seen over self~all("Observation", "Code")
    code = self~text(seen, "Code")
    if code == "C1" | code == "C2" then return "UNSATISFACTORY"
  end
  /* it is never called satisfactory by silence                               */
  tested = 0
  do test over self~all("Circuit Test", "TestName")
    tested += self~wasRead(test)
  end
  if tested = 0 then return "NOT YET DECIDED, no circuit was tested"
  if self~outOfLimits~items > 0 & self~all("Observation", "Code")~items = 0 then return "NOT YET DECIDED, readings are out of limits and no observation says why"
  return "SATISFACTORY"
/* Did anybody read an instrument for this test?  N/A and LIM are no reading. */
::method wasRead private
  use strict arg test
  do name over .array~of("R1R2", "LiveLive", "LiveEarth", "MeasuredZs", "RcdTime")
    if .NotNotesReading~isRead(self~text(test, name)) then return .true
  end
  return .false
/* "ok", "OUT", "not tested", or "not decided" when a rule could not tell.    */
::method verdictOf private
  use strict arg test
  failed = self~text(test, "Failed")
  if failed > 0 then return "OUT"
  if \self~wasRead(test) then return "not tested"
  if failed == "" then return "not decided"
  return "ok"
/* What was not tested as agreed: "DB1/02 (Zs measured (ohm))".               */
::method limited
  expose workspace
  found = .array~new
  do pair over .array~of("Board BoardName", "Test TestName", "Outlet OutletName", "Appliance ApplianceName")
    parse var pair form name
    if form == "Test" then form = "Circuit Test"
    do document over self~all(form, name)
      do field over workspace~application~design~form(form)~fields
        if field~type == "READING" then if self~text(document, field~name) == "LIM" then found~append(self~text(document, name) || ":" workspace~pdfText(field~label))
      end
    end
  end
  return found
/* How many circuits of the job have a reading, and how many there are.       */
::method coverage
  tested = .set~new
  do test over self~all("Circuit Test", "TestName")
    if self~wasRead(test) then tested~put(test~relatedDocument("TestCircuit")~documentId)
  end
  return .array~of(tested~items, self~all("Circuit", "CircuitName")~items)
::method outOfLimits                 -- sentences
  found = .array~new
  do test over self~all("Circuit Test", "TestName")
    verdict = self~verdictOf(test)
    if verdict == "OUT" then found~append(self~text(test, "TestName") || ": a reading is out of limits, or does not show that it is within.")
    if verdict == "not decided" then found~append(self~text(test, "TestName") || ": it could not be decided.")
  end
  do outlet over self~all("Outlet", "OutletName")
    spare = self~text(outlet, "OutletSpare")
    if spare~datatype("N") then if spare < 0 then found~append(self~text(outlet, "OutletName") || ": Zs is over 80 % of the most allowed.")
    if self~text(outlet, "OutletFailed") > 0 & \spare~datatype("N") then found~append(self~text(outlet, "OutletName") || ": Zs is not shown to be within the limit.")
    if self~text(outlet, "Sound") == "No" then found~append(self~text(outlet, "OutletName") || ": not in good condition.")
    if self~text(outlet, "OutletPolarity") == "No" then found~append(self~text(outlet, "OutletName") || ": polarity is wrong.")
  end
  do thing over self~all("Appliance", "ApplianceName")
    if self~text(thing, "Outcome") > 0 then found~append(self~text(thing, "ApplianceName") || ": out of limits or not sound.")
    if self~text(thing, "Outcome") == "" then found~append(self~text(thing, "ApplianceName") || ": it could not be decided.")
  end
  return found

::method render
  expose workspace nodeId certificate job site
  use strict arg file
  kind = self~text(certificate, "Kind")
  report = .PdfFlowReport~new
  report~landscape
  select case kind
    when "Minor works" then report~title = "Minor electrical installation works"
    when "Appliance report" then report~title = "In-service inspection and testing of appliances"
    otherwise report~title = "Electrical installation condition report"
  end
  allowed = workspace~approvalGiven(certificate)
  state = "NOT YET AUTHORISED FOR ISSUE"
  if allowed \== "" then state = "Authorised for issue"
  report~subtitle = "No." self~text(certificate, "CertNumber") "   " state || ".   " self~NOTICE
  report~footer = "notNotes, Site Testing." self~NOTICE
  self~head(report, "The job")
  report~addField("Ordered by", self~or(self~text(job, "OrderedBy")))
  report~addField("Reason", self~or(self~text(job, "Purpose")))
  report~addField("Site", self~or(self~text(site, "SiteName")) || "," self~text(site, "Address")~translate(" ", "0a0d"x))
  report~addField("Premises", self~or(self~text(site, "Premises")))
  when = ""
  do visit over self~all("Visit", "Arrived")
    when = when self~text(visit, "Arrived") "to" self~or(self~text(visit, "LeftAt"), "?") || ","
  end
  report~addField("On site", self~or(when~strip("B", ",")~strip))
  report~addField("Extent", self~or(self~text(job, "Extent")))
  report~addField("Limitations", self~or(self~text(job, "Limits"), "none agreed"))
  limited = self~limited
  if limited~items > 0 then do
    text = limited~makeString("L", "; ")
    if self~text(job, "Limits") == "" then text = text || ".  NO LIMITATION WAS AGREED IN THE JOB"
    report~addField("Not tested, LIM", text)
  end
  if kind == "Minor works" then report~addField("Work done", self~or(self~text(certificate, "WorkDone")))
  failed = self~outOfLimits
  if kind == "Condition report" then do
    self~head(report, "Summary")
    report~addParagraph("Assessment for continued service:" self~assessment || ".", 12, .true, 4)
    parse value self~coverage~makeString("L", " ") with tested there
    report~addField("Circuits tested", tested "of" there)
  end
  if failed~items > 0 then do
    report~addParagraph("Readings out of limits. Each needs an observation, or a reason in its remarks:", 9, .true, 2)
    do one over failed
      report~addParagraph("-" one, 9, .false, 1)
    end
  end
  report~addField("Next inspection", self~or(self~text(certificate, "NextDue")) || "  " self~text(certificate, "WhyThen"))
  self~head(report, "Declaration")
  report~addField("Inspected and tested by", self~text(certificate, "InspectedBy") || ", " || self~or(self~text(certificate, "Position"), "position not given") || ", " || self~text(certificate, "InspectedOn"))
  report~addField("Authorised for issue", self~or(workspace~pdfText(allowed), "not yet"))
  if kind == "Appliance report" then self~appliances(report)
  else do
    if kind == "Condition report" then self~observations(report)
    self~circuits(report)
    if kind == "Condition report" then do
      self~outlets(report)
      if self~all("Appliance", "ApplianceName")~items > 0 then self~appliances(report)
    end
  end
  return report~render(file)

::method observations private
  use strict arg report
  self~head(report, "Observations")
  rows = .array~new
  do seen over self~all("Observation", "Code")
    rows~append(.array~of(self~text(seen, "Code"), self~text(seen, "Seen"), self~text(seen, "SeenAt"), self~text(seen, "ToDo")~translate(" ", "0a0d"x), self~or(self~text(seen, "SeenPhoto"), "-")))
  end
  self~table(report, .array~of("Code", "What was seen", "Where", "What is to be done", "Photo"), .array~of(36, 210, 130, 282, 100), rows, "No remedial action is needed.")
  report~addParagraph("C1 danger present. C2 potentially dangerous. C3 improvement recommended. FI further investigation.", 7, .false, 8)
::method circuits private
  use strict arg report
  do board over self~all("Board", "BoardName")
    self~head(report, "Board" self~text(board, "BoardName") || "," self~text(board, "Place"))
    report~addParagraph("Main switch" self~withUnit(board, "MainSwitch", "A") || ".  Ze" self~withUnit(board, "Ze", "ohm") || ".  Prospective fault current" self~withUnit(board, "Ipf", "kA") || ".  Surge protection:" self~or(self~text(board, "Surge")) || ".  Circuits labelled:" self~or(self~text(board, "Labelled")) || ".", 9, .false, 6)
    rows = .array~new
    tests = self~all("Circuit Test", "TestName")
    do circuit over self~all("Circuit", "CircuitName")
      if circuit~relatedDocument("CircuitBoard")~documentId \== board~documentId then iterate
      first = .array~of(self~text(circuit, "CircuitName"), self~text(circuit, "Supplies"), self~text(circuit, "Curve") || self~text(circuit, "Rating"), (self~number(circuit, "LiveSize") || "/" || self~number(circuit, "CpcSize"))~strip("B", "/"), self~number(circuit, "RcdRating"), self~number(circuit, "MaxZs"), self~number(circuit, "LimitZs"))
      found = .false
      do test over tests
        if test~relatedDocument("TestCircuit")~documentId \== circuit~documentId then iterate
        found = .true
        verdict = self~verdictOf(test)
        rows~append(first~copy~~appendAll(.array~of(self~number(test, "R1R2"), self~number(test, "LiveLive"), self~number(test, "LiveEarth"), self~text(test, "Polarity"), self~number(test, "MeasuredZs"), self~number(test, "RcdTime"), verdict)))
      end
      if \found then rows~append(first~copy~~appendAll(.array~of("", "", "", "", "", "", "not tested")))
    end
    self~table(report, .array~of("Circuit", "Supplies", "Type", "Live/cpc", "RCD mA", "Most Zs", "80 %", "R1+R2", "L-L Mohm", "L-E Mohm", "Polarity", "Zs", "RCD ms", ""), .array~of(58, 110, 38, 52, 46, 48, 44, 48, 54, 54, 50, 44, 50, 62), rows, "No circuits were written down.")
    report~addParagraph("> and < : beyond what the instrument shows. N/A: not applicable. LIM: not tested, by agreement. OUT: out of limits, or not shown to be within. ok: every reading that was taken is within its limits; an empty box was not tested.", 7, .false, 8)
  end
::method outlets private
  use strict arg report
  self~head(report, "Outlets")
  rows = .array~new
  do outlet over self~all("Outlet", "OutletName")
    rows~append(.array~of(self~text(outlet, "OutletName"), self~text(outlet, "Room"), self~text(outlet, "OutletKind"), self~label(outlet, "OutletCircuit"), self~text(outlet, "Barcode"), self~number(outlet, "OutletZs"), self~text(outlet, "OutletPolarity"), self~text(outlet, "Sound")))
  end
  self~table(report, .array~of("Outlet", "Room", "Kind", "Circuit", "Barcode", "Zs", "Polarity", "Sound"), .array~of(130, 120, 90, 80, 130, 60, 74, 74), rows, "No outlets were written down.")
::method appliances private
  use strict arg report
  self~head(report, "Appliances")
  rows = .array~new
  do thing over self~all("Appliance", "ApplianceName")
    most = self~number(thing, "EarthLimit")
    if self~text(thing, "Protection") == "Class II" then most = "-"
    verdict = "PASS"
    if self~text(thing, "Outcome") > 0 then verdict = "FAIL"
    if self~text(thing, "Outcome") == "" then verdict = "not decided"
    rows~append(.array~of(self~text(thing, "ApplianceName"), self~text(thing, "Found"), self~text(thing, "ApplianceCode"), self~text(thing, "Protection"), self~number(thing, "Fuse"), self~number(thing, "EarthReading"), most, self~number(thing, "ApplianceInsulation"), self~number(thing, "LeastInsulation"), self~text(thing, "LooksSound"), self~or(self~text(thing, "Sticker"), "-"), verdict))
  end
  self~table(report, .array~of("Appliance", "Where", "Barcode", "Class", "Fuse", "Earth", "most", "Insul.", "least", "Sound", "Sticker photo", "Result"), .array~of(106, 92, 92, 46, 34, 42, 42, 46, 38, 42, 100, 78), rows, "No appliances were tested.")
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2027-01-01"

::class NotNotesByField subclass Comparator
::method init
  expose name
  use strict arg name
::method compare
  expose name
  use strict arg first, second
  return self~key(first)~compareTo(self~key(second))
::method key private
  expose name
  use strict arg document
  value = document~field(name)
  if value == .nil then return ""
  return value~string

::requires "PdfCore.cls"
::requires "NotNotesReading.cls"
