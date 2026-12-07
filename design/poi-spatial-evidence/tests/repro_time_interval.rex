numeric digits 30
clock=.TimeClockInterval~new(1859284820,1859284825,'fixture-clock','POLICY_AUTHORISED')
if clock~lower \== 1859284820 | clock~upper \== 1859284825 then exit 1
say 'PASS TimeClockInterval construction and getters'
exit 0
::requires 'TimeValidityWindow.cls'
