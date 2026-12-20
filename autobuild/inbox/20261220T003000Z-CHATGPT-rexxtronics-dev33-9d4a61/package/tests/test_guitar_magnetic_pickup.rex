/* Faraday transduction boundary for an electric-guitar magnetic pickup. */
numeric digits 50
p=.GuitarMagneticPickup~new('NECK',8000,'6.2 kohm','2.4 H','90 pF')
a=.MagneticFluxObservation~new('0 s','0 Wb','string-1',.nil,'start')
b=.MagneticFluxObservation~new('0.001 s','0.000000001 Wb','string-1',.nil,'moving ferromagnetic string')
v=p~inducedVoltageBetween(a,b)
/* -8000 * 1e-9 / 1e-3 = -8 mV */
if abs(v+0.008)>0.000000000001 then do
  say 'FAIL pickup Faraday voltage expected -0.008 V got' v
  exit 1
end
if p~resistanceOhms<>6200 then do; say 'FAIL pickup resistance'; exit 1; end
say 'REXX-TRONICS GUITAR MAGNETIC PICKUP: OK'
exit 0
::requires 'RexxTronicsGuitar.cls'
