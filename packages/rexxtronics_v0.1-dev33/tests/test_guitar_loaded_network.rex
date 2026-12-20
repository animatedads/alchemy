/* dev24: real selector/pickup/pot/cable/amplifier AC loading. */
numeric digits 50
neck=.GuitarMagneticPickup~new('NECK',7600,'5.8 kohm','2.2 H','85 pF')
bridge=.GuitarMagneticPickup~new('BRIDGE',8200,'6.4 kohm','2.6 H','95 pF')
sel=.GuitarPickupSelector~new('NECK')
net=.GuitarLoadedNetwork~new('500 kohm','500 kohm','22 nF','470 pF','1 Mohm',1,1)

vn=net~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','1 kHz')
sel~select('BRIDGE')
vb=net~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','1 kHz')
sel~select('BOTH')
vboth=net~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','1 kHz')
if vn<=0 | vb<=0 | vboth<=0 then do; say 'FAIL loaded selector produced non-positive output'; exit 1; end
/* BOTH is a genuine parallel electrical solve, not the dev23 arithmetic mean. */
ideal=(vn+vb)/2
if abs(vboth-ideal)<0.000000001 then do; say 'FAIL BOTH still behaves like ideal average'; exit 1; end

/* A loaded pot is not an ideal post-network x0.5 multiplier. */
net~setVolume(1)
full=net~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','2 kHz')
net~setVolume(0.5)
half=net~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','2 kHz')
if abs(half-full*0.5)<0.000000001 then do; say 'FAIL loaded volume pot collapsed to ideal divider'; exit 1; end
if half<=0 | half>=full then do; say 'FAIL loaded volume position expected 0 < half < full' half full; exit 1; end

/* Cable capacitance must participate at the output node. */
shortCable=.GuitarLoadedNetwork~new('500 kohm','500 kohm','22 nF','100 pF','1 Mohm',1,1)
longCable=.GuitarLoadedNetwork~new('500 kohm','500 kohm','22 nF','1000 pF','1 Mohm',1,1)
hiShort=shortCable~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','10 kHz')
hiLong=longCable~outputMagnitudeForSelector(sel,neck,'100 mV',bridge,'80 mV','10 kHz')
if hiLong>=hiShort then do; say 'FAIL extra cable capacitance should reduce 10 kHz output' hiLong hiShort; exit 1; end

say 'REXX-TRONICS GUITAR LOADED NETWORK: OK'
say 'neck1k='vn 'bridge1k='vb 'both1k='vboth 'full2k='full 'half2k='half 'short10k='hiShort 'long10k='hiLong
exit 0
::requires 'RexxTronicsGuitar.cls'
