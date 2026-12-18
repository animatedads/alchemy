numeric digits 50
cu=.CommonMaterials~copper
wire=.MaterialResistiveConductor~new('W1',cu,'1 m',.Units~q('0.000001',.Units~squareMetre))
expected='0.0168'
if abs(wire~resistance~in(.Units~ohm)-expected) > '0.0000000000001' then do; say 'FAIL: copper wire resistance' wire~resistance~in(.Units~ohm); exit 1; end

c=.Circuit~new
v=c~add(.DCVoltageSource~new('V1','0.168 V'))
w=c~add(wire)
c~connectGround(v~negative); c~connectGround(w~pin('B')); c~connect('SUPPLY',.array~of(v~positive,w~pin('A')))
s=c~solveDC
if abs(w~current~in(.Units~ampere)-10) > '0.0000001' then do; say 'FAIL: material conductor current' w~current~in(.Units~ampere); exit 1; end

p=.CommonParts~diode1N4148
semi=.RexxTronicsMaterialResolver~bindPartRole(p,'SEMICONDUCTOR')
lead=.RexxTronicsMaterialResolver~bindPartRole(p,'LEAD')
if semi~materialDefinition~id <> 'SI-INTRINSIC-REFERENCE' then do; say 'FAIL: silicon role mapping'; exit 1; end
if lead~materialDefinition~id <> 'CU-C110-REFERENCE' then do; say 'FAIL: copper role mapping'; exit 1; end

alloy=.RexxTronicsMaterialResolver~tryResolveToken('copper-alloy')
if alloy == .nil | alloy~id <> 'CU-ALLOY-GENERIC' then do; say 'FAIL: explicit copper-alloy mapping' alloy; exit 1; end

signal on syntax name expectedUnmapped
dummy=.RexxTronicsMaterialResolver~resolveToken('copper-alloy-unproven')
say 'FAIL: unknown material token did not fail closed'
exit 1
expectedUnmapped:
say 'REXX-TRONICS MATERIALS BOUNDARY: OK'
say '1 m copper, 1 mm^2 R:' wire~resistance~in(.Units~ohm) 'Ohm'
say '0.168 V current:' wire~current~in(.Units~ampere) 'A'
say '1N4148 semiconductor material:' semi~materialDefinition~id
say '1N4148 lead material:' lead~materialDefinition~id
say 'explicit copper-alloy material:' alloy~id
exit 0
::requires 'RexxTronicsMaterials.cls'
::requires 'PartsCatalog.cls'
