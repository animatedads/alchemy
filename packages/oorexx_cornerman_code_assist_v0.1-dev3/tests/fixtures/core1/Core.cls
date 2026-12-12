::class Base public
::method init
  return
::method act class
  use strict arg v
  return v
::method act
  use strict arg v
  return v
::method local
  return self~act(1)
::attribute tag get
  return "core"
::constant VERSION "1"
::class Child public subclass Base
::method local
  return self~act(2)
::class Other public
::method act class
  return 9
