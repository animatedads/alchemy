/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesTemplates.cls: the applications notNotes comes with, each a design */
/* that can be changed in the program, and the shelf that lists them with the */
/* applications people made.                                                  */

::class NotNotesTemplate public subclass NotNotesDesignedApplication
/* one form from lines: NAME | LABEL | TYPE | required | choices or target    */
::method form class
  use strict arg design, name, approval, lines
  form = .NotNotesFormDesign~new(name, approval)
  do line over lines
    parse var line field "|" label "|" type "|" required "|" rest
    type = type~strip
    choices = .array~new
    target = ""
    if type == "CHOICE" then choices = rest~strip~makeArray(",")
    if type == "REFERENCE" then target = rest~strip
    form~add(.NotNotesFieldDesign~new(field~strip, label~strip, type, required~strip == "required", choices, target))
  end
  design~forms~append(form)
  return form
/* one view: columns as LABEL=PATH, separated by |                            */
::method view class
  use strict arg design, name, form, columns, sortPath = ""
  list = .array~new
  do column over columns~makeArray("|")
    parse var column label "=" path
    list~append(.array~of(label~strip, path~strip))
  end
  design~views~append(.NotNotesViewDesign~new(name, form, list, sortPath))
::method rule class
  use strict arg design, id, form, kind, source, target = "", message = ""
  design~rules~append(.NotNotesRuleDesign~new(id, form, kind, source, target, message))
/* a document for the seed: FIELD=value pairs; @field=n is the nth choice     */
::method make
  use strict arg workspace, nodeId, form, values
  edit = workspace~beginEdit(nodeId, "", form || "/1")
  do pair over values
    parse var pair name "=" value
    if name~left(1) == "@" then do
      entry = edit~entry(name~substr(2))
      do choice over entry~choices
        if choice~label == value then entry~value = choice~documentId
      end
    end
    else edit~entry(name)~value = value
  end
  return workspace~commitEdit(edit)
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- notNotes' own demo (alchemy_notnotes demo/service_sales_tracker_app)  */
::class ServiceSalesTracker public subclass NotNotesTemplate
::method init
  design = .NotNotesDesign~new("Service Sales Tracker", "Customers, their orders and the visits made to them.")
  self~class~form(design, "Customer", "", .array~of("CompanyName|Company|TEXT|required", "ContactName|Contact|TEXT|", "Phone|Phone|TEXT|", "Status|Status|CHOICE||Active,Prospect,On hold,Closed", "CreditLimit|Credit limit|NUMBER|"))
  self~class~form(design, "Sales Order", "Manager", .array~of("OrderNumber|Order number|TEXT|required", "Customer|Customer|REFERENCE||Customer", "OrderDate|Order date|DATE|", "TotalSales|Total|NUMBER|", "Notes|Notes|LONG|"))
  self~class~form(design, "Service Visit", "", .array~of("VisitDate|Date|DATE|", "Customer|Customer|REFERENCE||Customer", "VisitType|Type|CHOICE||Installation,Repair,Inspection,Training", "Summary|Summary|LONG|", "FollowUpRequired|Follow up|YESNO|"))
  self~class~view(design, "All Customers", "Customer", "Company=CompanyName|Contact=ContactName|Status=Status|Phone=Phone", "CompanyName")
  self~class~view(design, "Sales Orders by Customer", "Sales Order", "Customer=Customer.CompanyName|Order=OrderNumber|Total=TotalSales", "Customer.CompanyName")
  self~class~view(design, "Service Visits by Customer", "Service Visit", "Customer=Customer.CompanyName|Date=VisitDate|Type=VisitType|FollowUp=FollowUpRequired", "Customer.CompanyName")
  self~class~rule(design, "customer on hold", "Sales Order", "CHECK", "Customer.Status.On_hold = 0", "", "This customer is on hold: no order can be taken.")
  self~class~rule(design, "within credit limit", "Sales Order", "CHECK", "if Customer.CreditLimit.given = 1 and TotalSales.given = 1 then TotalSales <= Customer.CreditLimit else true", "", "The total is over the customer's credit limit.")
  self~class~rule(design, "large order", "Sales Order", "APPROVAL", "TotalSales > 10000", "", "An order over 10000 needs a manager.")
  self~init:super(design)
/* Two customers made on the first node and one on the second, not yet        */
/* replicated: the first Replicate has something to carry both ways.          */
::method seed
  use strict arg workspace
  ids = workspace~nodeIds
  self~make(workspace, ids[1], "Customer", .array~of("CompanyName=Acme Engineering", "ContactName=Alice Smith", "Phone=0161 555 0100", "Status=Active", "CreditLimit=50000"))
  self~make(workspace, ids[1], "Customer", .array~of("CompanyName=Central Hydraulics", "ContactName=Chris Green", "Phone=0161 555 0200", "Status=Active", "CreditLimit=5000"))
  if ids~items < 2 then return self
  self~make(workspace, ids[2], "Customer", .array~of("CompanyName=Northern Pumps", "ContactName=Nadia Khan", "Phone=0141 555 0300", "Status=Prospect"))
  return self
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::class SiteVisits public subclass NotNotesTemplate
::method init
  design = .NotNotesDesign~new("Site Visits", "Sites, the visits made to them, and the actions that follow.")
  self~class~form(design, "Site", "", .array~of("SiteName|Site|TEXT|required", "Address|Address|LONG|", "Contact|Contact|TEXT|"))
  self~class~form(design, "Visit", "", .array~of("Reference|Reference|TEXT|required", "Site|Site|REFERENCE||Site", "VisitDate|Date|DATE|", "Photo|Photo|FILE|", "Engineer|Engineer|TEXT|", "Summary|Summary|LONG|"))
  self~class~form(design, "Action", "", .array~of("Title|Title|TEXT|required", "Visit|Visit|REFERENCE||Visit", "Owner|Owner|TEXT|", "Due|Due|DATE|", "Done|Done|YESNO|"))
  self~class~view(design, "All Sites", "Site", "Site=SiteName|Address=Address|Contact=Contact", "SiteName")
  self~class~view(design, "Visits by Site", "Visit", "Site=Site.SiteName|Reference=Reference|Date=VisitDate|Engineer=Engineer", "Site.SiteName")
  self~class~view(design, "Actions by Visit", "Action", "Visit=Visit.Reference|Action=Title|Owner=Owner|Due=Due", "Visit.Reference")
  self~class~rule(design, "visit not in future", "Visit", "CHECK", "if VisitDate.given = 1 then VisitDate <= today else true", "", "A visit is written up after it was made: the date is in the future.")
  self~init:super(design)
::method seed
  use strict arg workspace
  ids = workspace~nodeIds
  self~make(workspace, ids[1], "Site", .array~of("SiteName=Harbour Depot", "Address=1 Quay Road", "Contact=Hugh Bell"))
  self~make(workspace, ids[1], "Site", .array~of("SiteName=North Mast", "Address=Hill Farm", "Contact=Mary Lind"))
  if ids~items < 2 then return self
  self~make(workspace, ids[2], "Site", .array~of("SiteName=Town Studio", "Address=22 High Street", "Contact=Ravi Shah"))
  return self
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::class PurchaseRequests public subclass NotNotesTemplate
::method init
  design = .NotNotesDesign~new("Purchase Requests", "What people ask to buy, from whom, and who agreed.")
  self~class~form(design, "Supplier", "", .array~of("SupplierName|Supplier|TEXT|required", "Standing|Standing|CHOICE|required|Approved,On trial,Barred", "OrderLimit|Most for one order|NUMBER|"))
  self~class~form(design, "Request", "Manager", .array~of("Item|Item|TEXT|required", "BuyFrom|Supplier|REFERENCE|required|Supplier", "Quantity|Quantity|NUMBER|required", "UnitPrice|Price of one|NUMBER|required", "Amount|Amount|COMPUTED|", "NeededBy|Needed by|DATE|", "Urgent|Urgent|YESNO|", "Quote|Quote|FILE|", "Reason|Reason|LONG|required"))
  self~class~view(design, "Requests", "Request", "Item=Item|Supplier=BuyFrom.SupplierName|Amount=Amount|Needed=NeededBy", "Item")
  design~view("Requests")~totalPath = "Amount"
  self~class~view(design, "Suppliers", "Supplier", "Supplier=SupplierName|Standing=Standing|Limit=OrderLimit", "SupplierName")
  self~class~rule(design, "amount", "Request", "COMPUTE", "Quantity * UnitPrice", "Amount")
  self~class~rule(design, "something is bought", "Request", "CHECK", "Quantity > 0 and UnitPrice >= 0", "", "The quantity must be more than 0 and the price cannot be below 0.")
  self~class~rule(design, "supplier barred", "Request", "CHECK", "BuyFrom.Standing.Barred = 0", "", "Nothing may be bought from this supplier.")
  self~class~rule(design, "supplier limit", "Request", "CHECK", "if BuyFrom.OrderLimit.given = 1 then Amount <= BuyFrom.OrderLimit else true", "", "The amount is over the most this supplier may take in one order.")
  self~class~rule(design, "not in the past", "Request", "CHECK", "if NeededBy.given = 1 then NeededBy >= today else true", "", "The date it is needed by has passed.")
  self~class~rule(design, "large or urgent", "Request", "APPROVAL", "if Urgent.given = 1 then Amount > 1000 or Urgent = 1 or BuyFrom.Standing.On_trial = 1 else Amount > 1000 or BuyFrom.Standing.On_trial = 1", "", "Over 1000, urgent, or from a supplier on trial.")
  self~init:super(design)
::method seed
  use strict arg workspace
  first = workspace~nodeIds[1]
  self~make(workspace, first, "Supplier", .array~of("SupplierName=Caledonian Office Supply", "Standing=Approved", "OrderLimit=20000"))
  self~make(workspace, first, "Supplier", .array~of("SupplierName=Bargain Parts Direct", "Standing=On trial", "OrderLimit=500"))
  self~make(workspace, first, "Supplier", .array~of("SupplierName=Lost Shipments Ltd", "Standing=Barred"))
  self~make(workspace, first, "Request", .array~of("Item=Desk lamps", "@BuyFrom=Caledonian Office Supply", "Quantity=6", "UnitPrice=24.50", "Reason=The new desks have no light."))
  self~make(workspace, first, "Request", .array~of("Item=Build server", "@BuyFrom=Caledonian Office Supply", "Quantity=1", "UnitPrice=4200", "Reason=The old one takes an hour for each build."))
  return self
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the shelf ------------------------------------------------------------- */
::class NotNotesShelf public
::method init
  expose dataDirectory
  use strict arg dataDirectory
::method templates class
  return .array~of(.ServiceSalesTracker, .PurchaseRequests, .SiteVisits)~~append(self~siteTesting)

::method siteTesting class private   -- in a file of its own, loaded when first asked for
  found = .local~at("NOTNOTES.SITETESTING")
  if found == .nil then do
    found = .context~package~loadPackage("NotNotesSiteTesting.cls")~publicClasses~at("SITETESTING")
    .local["NOTNOTES.SITETESTING"] = found
  end
  return found

/* The titles, those notNotes comes with first.                               */
::method titles
  expose dataDirectory
  titles = .array~new
  keys = .set~new
  do template over self~class~templates
    application = template~new
    titles~append(self~titleOf(application))
    keys~put(application~fileKey)
  end
  call SysFileTree dataDirectory || "/*.design.json", "FOUND.", "FO"
  do i = 1 to found.0
    design = self~read(found.i)
    if design == .nil then iterate
    if \keys~hasIndex(design~fileKey) then titles~append(design~title)
  end
  return titles
::method titleOf private
  use strict arg application
  return application~design~title

/* The application of a title (or file key), with the design people changed.  */
/* .nil: there is none.                                                       */
::method application
  expose dataDirectory
  use strict arg wanted
  key = wanted~changeStr(" ", "")
  do template over self~class~templates
    application = template~new
    if \application~fileKey~caselessEquals(key) then iterate
    design = self~read(dataDirectory || "/" || application~fileKey || ".design.json")
    if design == .nil then return application
    return .NotNotesDesignedApplication~new(design)
  end
  call SysFileTree dataDirectory || "/*.design.json", "FOUND.", "FO"
  do i = 1 to found.0
    design = self~read(found.i)
    if design == .nil then iterate
    if design~fileKey~caselessEquals(key) | design~title == wanted then return .NotNotesDesignedApplication~new(design)
  end
  return .nil

/* Copies that were put in the folder "copies", newest name first.            */
::method copies
  expose dataDirectory
  names = .array~new
  call SysFileTree dataDirectory || "/copies/*.notnotes-copy", "FOUND.", "FO"
  do i = found.0 to 1 by -1
    names~append(found.i)
  end
  return names
/* "" or why this device cannot begin with that copy.                         */
::method whyNotJoin
  expose dataDirectory
  use strict arg join
  key = join~copy~design~fileKey
  call SysFileTree dataDirectory || "/" || key || ".*notnotes.json", "FOUND.", "FO"
  if found.0 > 0 then return "This device already has documents of" join~copy~title || "."
  return ""

/* A new application with one form and one view, ready to be changed.         */
/* Answers the design, or a text that says why not.                           */
::method make
  use strict arg title, formName
  title = title~strip
  formName = formName~strip
  if formName == "" then return "Name the first form."
  design = .NotNotesDesign~new(title)
  form = .NotNotesFormDesign~new(formName)
  form~add(.NotNotesFieldDesign~new("Title", "Title", "TEXT", .true))
  design~forms~append(form)
  design~views~append(.NotNotesViewDesign~new("All" .NotNotesDesign~plural(formName), formName, .array~of(.array~of("Title", "Title")), "Title"))
  found = design~problems
  if found~items > 0 then return found[1]
  if self~application(title) \== .nil then return "There is an application with that name."
  return design

::method read private
  use strict arg file
  stream = .stream~new(file)
  if stream~query("exists") == "" then return .nil
  signal on syntax name unreadable
  stream~open("read")
  text = stream~charIn(1, stream~chars)
  stream~close
  return .NotNotesDesign~fromText(text)
unreadable:
  notNotesLogger()~warn("the design" file "could not be read: rc" rc "line" sigl condition("C") condition("D"))
  return .nil
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesDesign.cls"
::requires "NotNotesFrontEnd.cls"
