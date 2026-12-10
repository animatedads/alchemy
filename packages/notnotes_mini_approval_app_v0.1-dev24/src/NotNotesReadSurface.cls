/* Server-side, application-scoped NotNotes read surface. Never hand app/node or
 * a live Document to Wire, HTTP or MCP. Authenticated admission and role
 * compilation are owned by Alchemy Secured Dispatch, not this class.
 * Mutation/approval methods deliberately absent until actor attribution is
 * bound to the authenticated principal instead of the demo reviewer.
 */
::class NotNotesReadSurface public subclass AlchemyObject
::method init
  expose app
  use strict arg app, sealer, authority
  if app == .nil then raise syntax 93.900 array("NotNotes application required")
  metadata = .Directory~new
  metadata["PURPOSE"] = "Authenticated NotNotes document reads"
  metadata["PACKAGE_VERSION"] = "0.1-dev19"
  metadata["AUTHORSHIP"] = .Array~of("CHATGPT")
  metadata["STANDARDS"] = .Array~of("SECURE_READY")
  metadata["DESIGN_LIMITATIONS"] = .Array~of("One isolated store; no mutation, production document ACL or approval attribution")
  self~init:super(metadata, sealer, authority)

::method readPage protected
  expose app
  use strict arg start, count
  /* Fixed collection and bounded count. No caller-selected member or method. */
  return app~semanticCollectionRange("documents", start, count)

::method readDocument protected
  expose app
  use strict arg key
  document = app~byKey(key)
  if document == .nil then return .nil
  out = .Directory~new
  out["KEY"] = document~DocKey~string
  out["IDENTITY"] = document~documentId~string
  out["FORM"] = document~formName~string
  out["TITLE"] = document~Title~string
  out["STATUS"] = document~ApprovalStatus~string
  return out

::requires "AlchemyObject.cls"
