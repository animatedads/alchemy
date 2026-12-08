/* EstateApps.cls - the applications this estate can run, from the "apps"
 * section of config/estate.json: appId -> class and the package file that
 * holds it. The package must be a component in config/components.json, so
 * it is resolved, hashed and locked like everything else.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
::class EstateApps public

::method init
  expose registry loaded
  use strict arg config
  registry = config~setting("apps")
  if registry == .nil then registry = .table~new
  registry = .EstateFiles~plain(registry)
  loaded = .table~new

::method app
  expose registry loaded
  use strict arg appId
  if loaded~hasIndex(appId) then return loaded[appId]
  if \registry~hasIndex(appId) then raise syntax 88.900 array("no application" appId "in config/estate.json apps")
  e = registry[appId]
  pkg = .context~package~loadPackage(e["package"])
  cls = pkg~findClass(e["class"])
  if cls == .nil then raise syntax 88.900 array("application" appId || ": class" e["class"] "not in" e["package"])
  app = cls~new
  if app~appId \== appId then raise syntax 88.900 array("application class" e["class"] "says it is" app~appId || ", not" appId)
  loaded[appId] = app
  return app

/* Outputs carry their inputs' zone policy. Inputs under different
   policies need StorageZonePolicy~derive (stage 3b), so until then such a
   unit is refused rather than given a policy nobody computed. */
::method outputZone class
  use strict arg unit
  zone = .nil
  do r over unit~inputs
    if zone == .nil then zone = r~zonePolicyRef
    else if r~zonePolicyRef \== zone then raise syntax 88.900 array("INPUT inputs under different zone policies; deriving their intersection is stage 3b")
  end
  if zone == .nil then return ""
  return zone

::requires "EstateKit.cls"
::requires "EstateApp.cls"
::requires "EstateMaterial.cls"
