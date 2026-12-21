/* CmPluginContextDouble.cls -- a stand-in for Cornerman's CmPluginContext, built only from the plugin contract
 * (sphere cornerman-plugins, DESIGN.md v0.1, section 2.5). Published so core dev23 can check that its real context
 * answers what Teach calls. Teach calls only: account, tenant, client, requestId, log~info, settings(name).
 * Everything else in 2.5 is here so a call to it is recorded, not answered by guesswork.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026.                                           */
::options digits 20

::class CmPluginContextDouble public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-21"
::attribute tenant
::attribute account
::attribute company
::attribute zone
::attribute scopes
::attribute entitlement
::attribute client
::attribute requestId
::attribute log
::attribute calls get
::attribute settingsBook

::method init
  expose tenant account company zone scopes entitlement client requestId log calls settingsBook
  use strict arg account, client = "test-client"
  account = account~lower
  tenant = "t-" || .SHA256~new(account)~digest~lower~left(12)
  company = ""
  zone = "UKEU"
  scopes = "teach.read teach.write"
  entitlement = "STANDARD"
  requestId = "req-" || random(100000, 999999)
  log = .CmLoggerDouble~new("cornerman.teach")
  calls = .Array~new
  settingsBook = .Directory~new

::method settings
  /* G4 interim: the per-client plugin settings the core would keep; .nil when none */
  expose calls settingsBook
  use strict arg name
  calls~append("settings" name)
  if settingsBook~hasIndex(name) then return settingsBook[name]
  return .nil

::method clock
  expose calls
  calls~append("clock")
  return .DateTime~new~toTimeZone(0)

::method store
  expose calls
  use strict arg name
  calls~append("store" name)
  raise syntax 93.900 array("context~store is not used by Teach dev2 (G1/G2 interim)")

::method unknown
  expose calls
  use arg name, args
  calls~append(name)
  raise syntax 93.900 array("context~" || name~lower "is not used by Teach dev2")

::class CmLoggerDouble public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-21"
::attribute name get
::attribute lines get
::method init
  expose name lines
  use strict arg name
  lines = .Array~new
::method info
  expose lines
  use strict arg text
  lines~append("INFO" text)
  return .true
::method warn
  expose lines
  use strict arg text
  lines~append("WARN" text)
  return .true

::requires "crypto.cls"
