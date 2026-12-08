/* Trusted-host adapter, NOT a browser-facing or standalone application.
 * The host constructs an exact per-session Builder application and admits
 * this object to Secured Dispatch. Neither the raw Builder nor this object
 * is handed to a gateway. Protected methods name finite authoring actions;
 * the existing Wire Server owns the rendered-revision/action checks.
 */
::requires "AlchemyObject.cls"
::requires "WireUIBuilderApplication.cls"

::class WireUIBuilderSecuredSurface subclass AlchemyObject public
::method init
  expose app
  use strict arg app,sealer,authority
  if app~class \== .WireUIBuilderApplication then raise syntax 88.900 array("Exact Builder application required")
  md = .directory~new
  md["PURPOSE"] = "Trusted, finite Builder authoring surface"
  md["PACKAGE_VERSION"] = "0.12-dev6-estate"
  md["AUTHORSHIP"] = .array~of("CHATGPT")
  md["STANDARDS"] = .array~of("ALCHEMY_OBJECT","WIRE-UI/0.1")
  md["DESIGN_LIMITATIONS"] = .array~of("Host must bind credential, session, project and zonal evidence; no bootstrap admission here")
  self~init:super(md,sealer,authority)

::method draftComponent protected
  use strict arg renderedRevision,artifactId,publishVersion,primitive
  d = .table~new
  d["artifactId"] = artifactId
  d["publishVersion"] = publishVersion
  d["primitive"] = primitive
  return self~receiveAuthoring("DESIGN.COMPONENT.DRAFT","component-editor",renderedRevision,d)

::method publishRelease protected
  use strict arg renderedRevision,releaseId,releaseVersion
  d = .table~new
  d["releaseId"] = releaseId
  d["releaseVersion"] = releaseVersion
  return self~receiveAuthoring("DESIGN.PUBLISH","publish",renderedRevision,d)

::method receiveAuthoring private
  expose app
  use strict arg action,instance,renderedRevision,detail
  out = .table~new
  if renderedRevision~class \== .String | \datatype(renderedRevision,"W") then do
    out["ok"] = .false
    out["code"] = "INVALID_RENDERED_REVISION"
    return out
  end
  /* Host-owned application, session, access point, view and element.
   * Do not substitute the current revision for the client's rendered one.
   * Re-enter the Server's receive boundary, not dispatchSemanticAction.
   */
  f = .directory~new
  f["applicationId"] = app~applicationId
  f["sessionId"] = app~sessionId
  f["accessPointId"] = app~accessPointId
  f["viewRef"] = app~view~viewRef
  f["elementInstance"] = instance
  f["action"] = action
  f["renderedRevision"] = renderedRevision
  f["detail"] = detail
  r = app~receive(.WireUIProtocol~message(.WireUIProtocol~UI_ACTION,f))
  /* Secured Dispatch projects detached data. Never return a Builder
   * domain object, result instance, package, definition or source.
   * Outer success means checkpoint accepted; inner ok is business outcome.
   */
  out["ok"] = r~ok
  out["code"] = r~code
  return out
