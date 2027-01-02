/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesSiteTesting.cls: an application: the electrical inspection and     */
/* testing of a site.  The office makes a job and signs it off; an engineer   */
/* clocks in, writes down the board, tests circuits, outlets and appliances,  */
/* and notes what is wrong; the office makes the report.                      */
/*                                                                            */
/* What the rules work out, and from what:                                    */
/*   MaxZs    U0 x Cmin / Ia = 230 x 0.95 / (5, 10 or 20 x rating) for a      */
/*            circuit-breaker of type B, C or D: the instantaneous trip.      */
/*   LimitZs  80 % of it, for a reading taken with the cable cold.            */
/*   Expected Ze + (R1+R2).                                                   */
/*   EarthLimit of an appliance: 0.1 ohm and its flexible cable's own,        */
/*            by length and size.                                             */
/* They help somebody who is competent.  They do not replace BS 7671, the     */
/* maker's data, or that person's judgement.                                  */
::class SiteTesting public subclass NotNotesTemplate
::method init
  design = .NotNotesDesign~new("Site Testing", "A job, the board, every test, and the report.")
  t = self~class
  t~form(design, "Site", "", .array~of("SiteName|Site|TEXT|required", "Address|Address|LONG|required", "Contact|Contact|TEXT|", "Telephone|Telephone|TEXT|", -
    "Premises|Premises|CHOICE|required|Dwelling,Commercial,Industrial,Other", "Earthing|Earthing|CHOICE||TN-S,TN-C-S,TT,Not known"))
  t~form(design, "Job", "Office", .array~of("JobName|Job|TEXT|required", "JobSite|Site|REFERENCE|required|Site", "OrderedBy|Ordered by|TEXT|required", "WorkDate|To be done on|DATE|", -
    "Engineer|Engineer|ASSIGNED|required", "Purpose|Reason for the report|LONG|required", "Extent|What is to be tested|LONG|required", "Limits|Agreed limitations|LONG|"))
  t~form(design, "Visit", "", .array~of("VisitJob|Job|REFERENCE|required|Job", "VisitBy|Engineer|PERSON|required", "Arrived|Arrived|TIME|required", "LeftAt|Left|TIME|", "VisitNotes|Notes|LONG|"))
  t~form(design, "Board", "", .array~of("BoardName|Board|TEXT|required", "BoardJob|Job|REFERENCE|required|Job", "Place|Where it is|TEXT|required", "Maker|Maker|TEXT|", -
    "MainSwitch|Main switch (A)|NUMBER|", "Ze|Ze measured (ohm)|READING|", "Ipf|Fault current (kA)|READING|", "Surge|Surge protection|YESNO|", "Labelled|Circuits are labelled|YESNO|", -
    "BoardPhoto|Photo|FILE|", "BoardNotes|Notes|LONG|"))
  t~form(design, "Circuit", "", .array~of("CircuitName|Circuit|TEXT|required", "CircuitBoard|Board|REFERENCE|required|Board", "Supplies|What it supplies|TEXT|", "Curve|Type|CHOICE|required|B,C,D", -
    "Rating|Rating (A)|NUMBER|required", "LiveSize|Live (mm2)|NUMBER|", "CpcSize|Earth (mm2)|NUMBER|", "RcdRating|RCD (mA)|NUMBER|", "Points|Points|NUMBER|", "MaxZs|Most Zs (ohm)|COMPUTED|", "LimitZs|80 % of it (ohm)|COMPUTED|", "SupplyZe|Ze of the board|COMPUTED|"))
  t~form(design, "Circuit Test", "", .array~of("TestName|Test|TEXT|required", "TestCircuit|Circuit|REFERENCE|required|Circuit", "R1R2|R1+R2 (ohm)|READING|", "Expected|Ze + (R1+R2)|COMPUTED|", -
    "LiveLive|Insulation L-L (Mohm)|READING|", "LiveEarth|Insulation L-E (Mohm)|READING|", "MeasuredZs|Zs measured (ohm)|READING|", "ZsSpare|Left to the limit|COMPUTED|", "RcdTime|RCD time (ms)|READING|", "Polarity|Polarity is right|YESNO|", "Failed|Out of limits|COMPUTED|", "TestNotes|Remarks|LONG|"))
  t~form(design, "Outlet", "", .array~of("OutletName|Outlet|TEXT|required", "OutletCircuit|Circuit|REFERENCE|required|Circuit", "Barcode|Barcode|CODE|", "Room|Room|TEXT|", "OutletKind|Kind|CHOICE||Socket,Double socket,Spur,Light,Switch,Other", -
    "OutletZs|Zs measured (ohm)|READING|", "OutletSpare|Left to the limit|COMPUTED|", "OutletFailed|Out of limits|COMPUTED|", "OutletPolarity|Polarity is right|YESNO|", "Sound|In good condition|YESNO|", "OutletPhoto|Photo|FILE|", "OutletNotes|Notes|LONG|"))
  t~form(design, "Appliance", "", .array~of("ApplianceName|Appliance|TEXT|required", "ApplianceJob|Job|REFERENCE|required|Job", "ApplianceCode|Barcode|CODE|", "Found|Where it is|TEXT|", "Protection|Class|CHOICE|required|Class I,Class II", "Fuse|Fuse (A)|NUMBER|", -
    "CableLength|Cable (m)|NUMBER|", "CableSize|Cable (mm2)|CHOICE||0.75,1.0,1.25,1.5,2.5", "EarthLimit|Most earth (ohm)|COMPUTED|", "EarthReading|Earth (ohm)|READING|", "LeastInsulation|Least insulation|COMPUTED|", "ApplianceInsulation|Insulation (Mohm)|READING|", -
    "LooksSound|Looks sound|YESNO|required", "Outcome|Out of limits|COMPUTED|", "Sticker|Photo of the sticker|FILE|", "ApplianceNotes|Notes|LONG|"))
  t~form(design, "Observation", "", .array~of("Seen|What was seen|TEXT|required", "SeenJob|Job|REFERENCE|required|Job", "SeenAt|Where|TEXT|required", "Code|Code|CHOICE|required|C1,C2,C3,FI", "SeenPhoto|Photo|FILE|", "ToDo|What is to be done|LONG|required"))

  t~form(design, "Certificate", "Authorised signatory", .array~of("CertNumber|Number|TEXT|required", "CertJob|Job|REFERENCE|required|Job", "Kind|Kind|CHOICE|required|Condition report,Minor works,Appliance report", -
    "WorkDone|Work done (minor works)|LONG|", "InspectedBy|Inspected and tested by|PERSON|required", "InspectedOn|Signed on|DATE|required", "Position|Position|TEXT|", "NextDue|Next inspection by|DATE|", "WhyThen|Reason for that date|TEXT|"))

  t~view(design, "Jobs", "Job", "Job=JobName|Site=JobSite.SiteName|Engineer=Engineer|Date=WorkDate", "WorkDate")
  t~view(design, "Visits", "Visit", "Job=VisitJob.JobName|Engineer=VisitBy|Arrived=Arrived|Left=LeftAt", "Arrived")
  t~view(design, "Boards", "Board", "Board=BoardName|Job=BoardJob.JobName|Where=Place", "BoardName")
  t~view(design, "Circuits", "Circuit", "Circuit=CircuitName|Type=Curve|A=Rating|Supplies=Supplies|Limit=LimitZs", "CircuitName")
  t~view(design, "Circuit tests", "Circuit Test", "Test=TestName|Zs=MeasuredZs|Left=ZsSpare|Out=Failed", "TestName")
  t~view(design, "Outlets", "Outlet", "Outlet=OutletName|Room=Room|Zs=OutletZs|Left=OutletSpare", "OutletName")
  t~view(design, "Appliances", "Appliance", "Appliance=ApplianceName|Where=Found|Barcode=ApplianceCode|Out=Outcome", "ApplianceName")
  t~view(design, "Observations", "Observation", "Code=Code|Seen=Seen|Where=SeenAt", "Code")
  t~view(design, "Certificates", "Certificate", "Number=CertNumber|Kind=Kind|Job=CertJob.JobName|By=InspectedBy", "CertNumber")
  t~view(design, "Sites", "Site", "Site=SiteName|Contact=Contact|Telephone=Telephone", "SiteName")

  multiple = "(if Curve.B = 1 then 5 else if Curve.C = 1 then 10 else 20)"
  t~rule(design, "max zs", "Circuit", "COMPUTE", "218.5 /" multiple "/ Rating", "MaxZs")
  t~rule(design, "limit zs", "Circuit", "COMPUTE", "174.8 /" multiple "/ Rating", "LimitZs")
  t~rule(design, "supply ze", "Circuit", "COMPUTE", "CircuitBoard.Ze", "SupplyZe")
  t~rule(design, "a real rating", "Circuit", "CHECK", "Rating > 0", "", "The rating must be more than 0.")
  t~rule(design, "expected zs", "Circuit Test", "COMPUTE", "TestCircuit.SupplyZe + R1R2", "Expected")
  t~rule(design, "zs spare", "Circuit Test", "COMPUTE", "TestCircuit.LimitZs - MeasuredZs", "ZsSpare")
  self~more(design, t)
::method more private                -- the rest of init
  use strict arg design, t
  /* how many readings are out of limits, or do not show that they are within */
  /* (>0.5 where at most 1.09 is asked); one not taken is not counted         */
  t~rule(design, "out of limits", "Circuit Test", "COMPUTE", "(if MeasuredZs.given = 1 then (if MeasuredZs.most <= TestCircuit.LimitZs then 0 else 1) else 0) + (if LiveLive.given = 1 then (if LiveLive.least >= 1 then 0 else 1) else 0) + (if LiveEarth.given = 1 then (if LiveEarth.least >= 1 then 0 else 1) else 0) + (if RcdTime.given = 1 then (if RcdTime.most <= 300 then 0 else 1) else 0) + (if Polarity.given = 1 then (if Polarity = 0 then 1 else 0) else 0)", "Failed")
  t~rule(design, "outlet spare", "Outlet", "COMPUTE", "OutletCircuit.LimitZs - OutletZs", "OutletSpare")
  t~rule(design, "earth limit", "Appliance", "COMPUTE", "0.1 + (if CableLength.given = 1 then CableLength else 0) * (if CableSize._0_75 = 1 then 0.026 else if CableSize._1_0 = 1 then 0.0195 else if CableSize._1_25 = 1 then 0.0156 else if CableSize._1_5 = 1 then 0.0133 else if CableSize._2_5 = 1 then 0.008 else 0)", "EarthLimit")
  t~rule(design, "least insulation", "Appliance", "COMPUTE", "if Protection.Class_I = 1 then 1 else 2", "LeastInsulation")
  t~rule(design, "appliance out of limits", "Appliance", "COMPUTE", "(if LooksSound = 1 then 0 else 1) + (if Protection.Class_I = 1 then (if EarthReading.given = 1 then (if EarthReading.most <= EarthLimit then 0 else 1) else 0) else 0) + (if ApplianceInsulation.given = 1 then (if ApplianceInsulation.least >= LeastInsulation then 0 else 1) else 0)", "Outcome")
  t~rule(design, "outlet out of limits", "Outlet", "COMPUTE", "if OutletZs.given = 1 then (if OutletZs.most <= OutletCircuit.LimitZs then 0 else 1) else 0", "OutletFailed")
  self~init:super(design)
/* The board of Tom Dyer's picture of 1 Jan 2027, left to right.  It has no   */
/* labels that can be read, so what a circuit supplies is not known.          */
::method seed
  use strict arg workspace
  first = workspace~nodeIds[1]
  self~make(workspace, first, "Site", .array~of("SiteName=Example Works", "Address=1 Example Street, Anytown", "Contact=The caretaker", "Premises=Commercial", "Earthing=TN-C-S"))
  self~make(workspace, first, "Job", .array~of("JobName=J-1001", "@JobSite=Example Works", "OrderedBy=The owner", "Engineer=FIELD", "Purpose=Due for its periodic inspection", "Extent=The main board, its circuits, the outlets, and the portable appliances", "Limits=No lifting of floors"))
  self~make(workspace, first, "Board", .array~of("BoardName=DB1", "@BoardJob=J-1001", "Place=Cupboard at the entrance", "Maker=Contactum", "MainSwitch=100", "Ze=0.2", "Surge=Yes", "Labelled=No"))
  number = 0
  do kind over "B6 B6 B6 B32 B32 B16 B16 B6 B32 B40"~makeArray(" ")
    number += 1
    self~make(workspace, first, "Circuit", .array~of("CircuitName=DB1/" || number~right(2, "0"), "@CircuitBoard=DB1", "Supplies=no label", "Curve=" || kind~left(1), "Rating=" || kind~substr(2), "RcdRating=30"))
  end
  return self
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2027-01-01"

::requires "NotNotesTemplates.cls"
