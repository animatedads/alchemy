/* BrowserService.cls - the browser as a resident service of a grid's MI, for the
   grid emulator. Architecture: Tom Dyer (24 Dec 2026: "the network via an mi, and
   the processing of the page and javascript all on a umi"). Code: Claude (Opus 5.6),
   lane cornerman-browser. A request is FETCH address, CLICK label or READ. The
   state is the address of the open page: an MI that takes over opens it again. The
   transport and the µMI's parent are platform work, granted: BrowserServiceHost. */
::class BrowserService public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method init
  expose open host
  open = ""
  host = .nil
::attribute state get
  expose open
  return open
::attribute state set
  expose open host
  use strict arg open
  host = .nil
::method effects
  use strict arg request
  return "NONE"                   /* it reads; what sends waits for a person */
::method handle
  expose open host
  use strict arg request, world
  if host == .nil then host = .BrowserServiceHost~new(open)
  reply = host~do(request)
  open = host~address
  return reply
::requires "BrowserServiceHost.cls"
