/* A deliberately blocked capability lookup, only on the node under test.
   The package's main code runs on .Package~new; no application work yet. */
if filespec('name',directory()) == 'Node1' then do
  call lineout 'probe.entered', 'CAPABILITY_PACKAGE_INITIALISATION'
  call lineout 'probe.entered'
  call SysSleep 60
end
::class ProbeGate public
