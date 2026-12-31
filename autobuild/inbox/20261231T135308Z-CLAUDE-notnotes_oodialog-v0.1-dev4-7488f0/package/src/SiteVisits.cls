/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.     */
/* Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                      */
/*----------------------------------------------------------------------------*/
/* SiteVisits.cls: a second notNotes application: sites, the visits made to   */
/* them and the actions a visit leaves.  The workspace and the dialogs know   */
/* nothing of it.                                                             */

::class SiteVisits public subclass NotNotesApplication
::method init
  expose definition
  definition = .ApplicationDefinition~new("Site Visits", "1")

  site = .DocumentDefinition~new("Site", "1")
  site~field("SiteName")
  site~field("Address")
  site~field("Contact")
  definition~addDocumentDefinition(site)

  visit = .DocumentDefinition~new("Visit", "1")
  visit~field("Reference")
  visit~field("Site", .FromReference~new(.Document~type("Site")))
  visit~field("VisitDate")
  visit~field("Engineer")
  visit~field("Summary")
  definition~addDocumentDefinition(visit)

  action = .DocumentDefinition~new("Action", "1")
  action~field("Title")
  action~field("Visit", .FromReference~new(.Document~type("Visit")))
  action~field("Owner")
  action~field("Due")
  action~field("Done")
  definition~addDocumentDefinition(action)

  sites = .ViewDefinition~new("All Sites", "1", .Document~type("Site"))
  sites~column("Site", "SiteName")
  sites~column("Address")
  sites~column("Contact")
  sites~sortBy("SiteName")
  definition~addViewDefinition(sites)

  visits = .ViewDefinition~new("Visits by Site", "1", .Document~type("Visit"))
  visits~column("Site", "Site.SiteName")
  visits~column("Reference")
  visits~column("Date", "VisitDate")
  visits~column("Engineer")
  visits~sortBy("Site.SiteName")
  definition~addViewDefinition(visits)

  actions = .ViewDefinition~new("Actions by Visit", "1", .Document~type("Action"))
  actions~column("Visit", "Visit.Reference")
  actions~column("Action", "Title")
  actions~column("Owner")
  actions~column("Done")
  actions~sortBy("Visit.Reference")
  definition~addViewDefinition(actions)

  definition~seal

::method definition
  expose definition
  return definition

::method forms
  forms = .array~new
  forms~append(.NotNotesForm~new("Site/1", "Site")~~field("SiteName", "Site")~~field("Address")~~field("Contact"))
  forms~append(.NotNotesForm~new("Visit/1", "Visit")~~field("Reference")~~field("Site")~~field("VisitDate", "Date")~~field("Engineer")~~field("Summary"))
  forms~append(.NotNotesForm~new("Action/1", "Action")~~field("Title", "Action")~~field("Visit")~~field("Owner")~~field("Due")~~field("Done"))
  return forms

::method composeFor
  use strict arg viewIdentity
  made = .directory~new
  made~put("Site/1", "All Sites/1")
  made~put("Visit/1", "Visits by Site/1")
  made~put("Action/1", "Actions by Visit/1")
  identity = made~at(viewIdentity)
  if identity == .nil then return ""
  return identity

/* Two sites on the first node, one on the second, so that the first          */
/* Replicate has something to carry both ways.                                */
::method seed
  use strict arg workspace
  ids = workspace~nodeIds
  self~seedSite(workspace, ids[1], "Harbour Depot", "1 Quay Road", "Morag Bell")
  self~seedSite(workspace, ids[1], "North Mast", "Hill Track", "Sam Reid")
  if ids~items > 1 then self~seedSite(workspace, ids[2], "Town Studio", "22 High Street", "Ann Low")
  return self

::method seedSite private
  use strict arg workspace, nodeId, siteName, address, contact
  edit = workspace~beginEdit(nodeId, "", "Site/1")
  edit~entry("SiteName")~value = siteName
  edit~entry("Address")~value = address
  edit~entry("Contact")~value = contact
  workspace~commitEdit(edit)

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesFrontEnd.cls"
