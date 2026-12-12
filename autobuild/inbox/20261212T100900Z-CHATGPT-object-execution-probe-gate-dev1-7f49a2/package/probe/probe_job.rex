cells = .ClusterArray~new(2, .ProbeCell)
cells~external
say 'PROBE_RESULT' cells~values~makeString('L',' ')
say 'PROBE_DIGEST' cells~digest
exit
::class ProbeCell inherit ClusterObject
::method init
  use arg id
  self~value = id
::method placementRequirements class
  use strict arg roundName
  if roundName = 'EXTERNAL' then return 'ProbeGate.cls:ProbeGate'
  return ''
::method external
  return self~value + 10
