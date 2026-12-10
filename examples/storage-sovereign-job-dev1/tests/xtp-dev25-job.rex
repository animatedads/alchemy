/* Synthetic loopback only; actual XTP carrier, NOT protected dev38. */
parse arg root digest size mode
install=witnessNative()
transport=.XtpDev25WitnessTransport~new
call lineout root'/job.ready','ready'; call lineout root'/job.ready'
do node over .array~of('ED209F','ED209A')
  do 400 while \SysFileExists(root'/'node'.ready'); call SysSleep 0.05; end
  if \SysFileExists(root'/'node'.ready') then exit 12
end
rcRun=witnessRun(root,digest,size,mode,transport)
ignore=transport~close
exit rcRun
::requires 'WitnessFixture.cls'
::requires 'WitnessRun.cls'
::requires 'XtpDev25WitnessTransport.cls'
