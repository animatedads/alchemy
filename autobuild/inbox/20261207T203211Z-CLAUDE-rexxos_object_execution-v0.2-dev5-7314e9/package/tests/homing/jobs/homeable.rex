/* Same application on local and distributed runtimes. No nodes or roles. */
items = .ClusterArray~new(3, .Example)
items~prepare
items~external
items~finish
say 'values' items~values~makeString('L',' ')
say 'rounds' items~rounds 'digest' items~digest

::class Example inherit ClusterObject
::method placementRequirements class
  use strict arg message
  if translate(message) == 'EXTERNAL' then return 'Homeable.cls:Homeable'
  return ''

::method init
  use strict arg id
  self~value = id
::method prepare
  self~value = self~value + 10
::method external
  -- Lazy resolution only when this method runs on the admitted executor.
  c = .Dependency~require('Homeable.cls:Homeable')
  self~value = c~new~transform(self~value)
::method finish
  self~value = self~value + 100

::requires 'Dependency.cls'
