/* a store as the core has it, in memory. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::class MemoryStore public
::attribute d
::attribute puts
::method init
  expose d puts
  d = .directory~new; puts = 0
::method put
  expose d puts
  use strict arg k, v
  d[k] = v~string; puts = puts + 1; return .true
::method get
  expose d
  use strict arg k
  return d[k]
::method remove
  expose d
  use strict arg k
  if \d~hasIndex(k) then return .false; x = d~remove(k); return .true
