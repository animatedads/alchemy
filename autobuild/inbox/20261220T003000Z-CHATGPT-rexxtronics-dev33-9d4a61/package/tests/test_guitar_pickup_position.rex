/* dev23: pickup placement must observe string mode geometry, not canned EQ. */
numeric digits 50
s=.GuitarIdealStringReference~new('0.648 m')
neck='0.486 m'    /* 75% of scale: deliberately illustrative design point */
bridge='0.567 m'  /* 87.5% of scale */
/* At x=3L/4, mode 4 is a node; at 7L/8 it is not. */
n4=abs(s~modeShapeAt(4,neck))
b4=abs(s~modeShapeAt(4,bridge))
if n4>1e-35 then do; say 'FAIL neck mode-4 node expected near zero got' n4; exit 1; end
if b4<0.9 then do; say 'FAIL bridge mode-4 response expected strong got' b4; exit 1; end
/* A finite sensing aperture must attenuate a sufficiently short wavelength. */
point=abs(s~apertureModeResponse(12,bridge,'0 m'))
wide=abs(s~apertureModeResponse(12,bridge,'0.040 m'))
if wide>=point then do; say 'FAIL finite pickup aperture did not attenuate mode 12' point wide; exit 1; end
say 'REXX-TRONICS GUITAR PICKUP POSITION: OK neck4='n4 'bridge4='b4 'point12='point 'wide12='wide
exit 0
::requires 'RexxTronicsGuitar.cls'
