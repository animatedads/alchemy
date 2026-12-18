numeric digits 30
w=.CommonMaterials~water20C
fm=.PhysicsMaterialProjection~fluid(w)
if fm~density <> w~value('DENSITY') then do; say 'FAIL: fluid density projection'; exit 1; end
cu=.CommonMaterials~copper
tm=.PhysicsMaterialProjection~thermal(cu)
if tm~specificHeatCapacity <> 385 then do; say 'FAIL: thermal copper projection'; exit 1; end
g=.CommonMaterials~glass
om=.PhysicsMaterialProjection~optical(g)
if om~medium~refractiveIndex(550) < 1.5 then do; say 'FAIL: optical glass projection'; exit 1; end
say 'COMMON MATERIALS -> PHYSICS WORLD PROJECTION: OK'
say 'water density:' fm~density 'kg/m^3'
say 'copper Cp:' tm~specificHeatCapacity 'J/(kg K)'
say 'glass n(550nm):' om~medium~refractiveIndex(550)
exit 0
::requires 'PhysicsMaterialProjection.cls'
