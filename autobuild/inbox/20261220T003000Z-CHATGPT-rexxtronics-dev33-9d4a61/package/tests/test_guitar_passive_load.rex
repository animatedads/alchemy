/* Passive pickup + pots + tone capacitor + cable + amplifier loading. */
numeric digits 50
p=.GuitarMagneticPickup~new('BRIDGE',8000,'6.2 kohm','2.4 H','90 pF')
g=.GuitarPassiveLoad~new('500 kohm','500 kohm','22 nF','470 pF','1 Mohm',1,1)
low=g~transferMagnitude(p,'100 Hz')
mid=g~transferMagnitude(p,'1000 Hz')
high=g~transferMagnitude(p,'10000 Hz')
if low<=0 | low>5 | mid<=0 | mid>5 | high<=0 | high>5 then do
  say 'FAIL passive transfer unreasonable bounds' low mid high
  exit 1
end
/* Cable/tone loading must make this passive network frequency dependent. */
if abs(low-high)<0.000001 then do; say 'FAIL passive guitar network has no frequency dependence'; exit 1; end
g~setVolume(0.5)
half=g~transferMagnitude(p,'1000 Hz')
if abs(half-mid*0.5)>0.000000001 then do; say 'FAIL ideal volume divider'; exit 1; end
g~setVolume(1); g~setTone(0)
dark=g~transferMagnitude(p,'5000 Hz')
g~setTone(1)
bright=g~transferMagnitude(p,'5000 Hz')
if dark>=bright then do; say 'FAIL tone control expected darker setting to attenuate 5 kHz more' dark bright; exit 1; end
say 'REXX-TRONICS GUITAR PASSIVE LOAD: OK'
say '100Hz='low '1kHz='mid '10kHz='high 'dark5k='dark 'bright5k='bright
exit 0
::requires 'RexxTronicsGuitar.cls'
