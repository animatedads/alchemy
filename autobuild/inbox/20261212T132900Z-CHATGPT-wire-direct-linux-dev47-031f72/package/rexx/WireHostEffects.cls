/* Application-owned projection effects. The native host consumes these after
 * synchronous semantic dispatch; it never owns application/source policy. */
::class WireHostEffects public
::method init
  expose pending
  pending = .array~new
::method setElementProperty
  expose pending
  use strict arg id, name, value
  pending~append(.array~of("property", id, name, value))
  return value
::method requestRange
  expose pending
  use strict arg id, start, count
  pending~append(.array~of("range", id, start, count))
  return .true
::method takeEffects
  expose pending
  effects = pending
  pending = .array~new
  return effects
