numeric digits 50
s=.GuitarPickupSelector~new('neck')
if s~combine('0.1 V','-0.02 V')<>0.1 then do; say 'FAIL neck selector'; exit 1; end
s~select('bridge')
if s~combine('0.1 V','-0.02 V')<>-0.02 then do; say 'FAIL bridge selector'; exit 1; end
s~select('both')
if abs(s~combine('0.1 V','-0.02 V')-0.04)>1e-40 then do; say 'FAIL both selector'; exit 1; end
say 'REXX-TRONICS GUITAR PICKUP SELECTOR: OK'
exit 0
::requires 'RexxTronicsGuitar.cls'
