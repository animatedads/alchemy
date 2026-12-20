numeric digits 50
bindings=.RexxTronicsPartsBridge~standardBenchBindings
if bindings~items <> 13 then do; say 'FAIL: expected 13 Common Parts bench bindings' bindings~items; exit 1; end

q=bindings['2N2222']
if q~catalogPartId <> '2N2222-GENERIC' then do; say 'FAIL: BJT part identity'; exit 1; end
if q~component~polarity <> 'NPN' then do; say 'FAIL: BJT electrical projection'; exit 1; end

d=bindings['7SEG_RED_CC']
if d~component~commonType <> 'COMMON_CATHODE' then do; say 'FAIL: display projection'; exit 1; end

l=bindings['L_10MH']
if abs(l~component~inductance~in(.Units~millihenry)-10) > 0.0000001 then do; say 'FAIL: inductor projection'; exit 1; end

sw=bindings['SW_SPST']
if sw~component~closed then do; say 'FAIL: SPST default state'; exit 1; end

say 'REXX-TRONICS COMMON PARTS DEV2 BRIDGE: OK'
say 'bench bindings:' bindings~items
say 'BJT:' q~catalogPartId q~component~polarity
say 'display:' d~component~commonType
exit 0
::requires 'RexxTronicsParts.cls'
