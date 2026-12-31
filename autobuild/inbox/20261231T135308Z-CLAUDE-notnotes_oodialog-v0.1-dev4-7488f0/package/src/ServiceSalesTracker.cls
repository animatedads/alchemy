/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* ServiceSalesTracker.cls: the Service Sales Tracker of notNotes' own demo   */
/* (alchemy_notnotes demo/service_sales_tracker_app.rex: the same document    */
/* and view definitions), given forms and first documents for a front end.    */

::class ServiceSalesTracker public subclass NotNotesApplication
::method init
  expose definition
  definition = .ApplicationDefinition~new("Service Sales Tracker", "1")

  customer = .DocumentDefinition~new("Customer", "1")
  customer~field("CompanyName")
  customer~field("ContactName")
  customer~field("Phone")
  customer~field("Status")
  definition~addDocumentDefinition(customer)

  order = .DocumentDefinition~new("Sales Order", "1")
  order~field("OrderNumber")
  order~field("Customer", .FromReference~new(.Document~type("Customer")))
  order~field("TotalSales")
  definition~addDocumentDefinition(order)

  visit = .DocumentDefinition~new("Service Visit", "1")
  visit~field("VisitDate")
  visit~field("Customer", .FromReference~new(.Document~type("Customer")))
  visit~field("VisitType")
  visit~field("Summary")
  visit~field("FollowUpRequired")
  definition~addDocumentDefinition(visit)

  customers = .ViewDefinition~new("All Customers", "1", .Document~type("Customer"))
  customers~column("Company", "CompanyName")
  customers~column("Contact", "ContactName")
  customers~column("Status")
  customers~column("Phone")
  customers~sortBy("CompanyName")
  definition~addViewDefinition(customers)

  orders = .ViewDefinition~new("Sales Orders by Customer", "1", .Document~type("Sales Order"))
  orders~column("Customer", "Customer.CompanyName")
  orders~column("Order", "OrderNumber")
  orders~column("Total", "TotalSales")
  orders~sortBy("Customer.CompanyName")
  definition~addViewDefinition(orders)

  visits = .ViewDefinition~new("Service Visits by Customer", "1", .Document~type("Service Visit"))
  visits~column("Customer", "Customer.CompanyName")
  visits~column("Date", "VisitDate")
  visits~column("Type", "VisitType")
  visits~column("FollowUp", "FollowUpRequired")
  visits~sortBy("Customer.CompanyName")
  definition~addViewDefinition(visits)

  definition~seal

::method readsUnnamedFiles
  return .true

::method definition
  expose definition
  return definition

::method forms
  forms = .array~new
  forms~append(.NotNotesForm~new("Customer/1", "Customer")~~field("CompanyName", "Company")~~field("ContactName", "Contact")~~field("Phone")~~field("Status"))
  forms~append(.NotNotesForm~new("Sales Order/1", "Sales Order")~~field("OrderNumber", "Order number")~~field("Customer")~~field("TotalSales", "Total"))
  forms~append(.NotNotesForm~new("Service Visit/1", "Service Visit")~~field("VisitDate", "Date")~~field("Customer")~~field("VisitType", "Type")~~field("Summary")~~field("FollowUpRequired", "Follow up"))
  return forms

::method approvalFor                -- a sales order asks for a manager's approval
  use strict arg definitionIdentity
  if definitionIdentity == "Sales Order/1" then return "Manager"
  return ""

::method composeFor
  use strict arg viewIdentity
  made = .directory~new
  made~put("Customer/1", "All Customers/1")
  made~put("Sales Order/1", "Sales Orders by Customer/1")
  made~put("Service Visit/1", "Service Visits by Customer/1")
  identity = made~at(viewIdentity)
  if identity == .nil then return ""
  return identity

/* Two customers made on the first node and one order made on the second,     */
/* not yet replicated: the first Replicate has something to carry both ways.  */
::method seed
  use strict arg workspace
  ids = workspace~nodeIds
  firstId = ids[1]
  edit = workspace~beginEdit(firstId, "", "Customer/1")
  edit~entry("CompanyName")~value = "Acme Engineering"
  edit~entry("ContactName")~value = "Alice Smith"
  edit~entry("Phone")~value = "0161 555 0100"
  edit~entry("Status")~value = "Active"
  workspace~commitEdit(edit)
  edit = workspace~beginEdit(firstId, "", "Customer/1")
  edit~entry("CompanyName")~value = "Central Hydraulics"
  edit~entry("ContactName")~value = "Chris Green"
  edit~entry("Phone")~value = "0161 555 0200"
  edit~entry("Status")~value = "Active"
  workspace~commitEdit(edit)
  if ids~items < 2 then return self
  edit = workspace~beginEdit(ids[2], "", "Customer/1")
  edit~entry("CompanyName")~value = "Northern Pumps"
  edit~entry("ContactName")~value = "Nadia Khan"
  edit~entry("Phone")~value = "0141 555 0300"
  edit~entry("Status")~value = "Prospect"
  workspace~commitEdit(edit)
  return self

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesFrontEnd.cls"
