::class Target public
::method dispatch
  return 1
::class Other public
::method dispatch
  return 2
::class Door public
::method init
  expose receiver
  use strict arg receiver
::method handle
  expose receiver
  return receiver~dispatch
::class Factory public
::method make
  return .Target~new
::method newDoor
  return .Door~new(self~make)
::method direct
  chosen = .Target~new
  return chosen~dispatch
::method unrelated
  chosen = .Other~new
  return chosen~dispatch
::method overwritten
  chosen = .Target~new
  chosen = .Other~new
  return chosen~dispatch
::method unknown
  use strict arg chosen
  return chosen~dispatch
::method quoted
  return "chosen~dispatch"
::method comment
  -- chosen~dispatch
  return 0
