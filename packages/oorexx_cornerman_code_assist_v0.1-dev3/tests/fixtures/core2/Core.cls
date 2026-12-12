::class Base public
::method init
  return
::method act
  use strict arg v,w
  return v+w
::method local
  return self~act(1)
::attribute tag get
  return "core"
::constant VERSION "2"
::class Child public subclass Base
::method local
  return self~act(2)
::class Other public
::method act class
  return 9
