numeric digits 50
q=.CommonParts~transistor2N2222
roles=.RexxTronicsMaterialResolver~bindAllPartRoles(q)
if roles~items<>3 then do; say 'FAIL: 2N2222 expected 3 resolved material roles'; exit 1; end
if roles['SEMICONDUCTOR']~materialDefinition~id<>'SI-INTRINSIC-REFERENCE' then do; say 'FAIL: semiconductor id'; exit 1; end
if roles['LEAD']~materialDefinition~id<>'CU-ALLOY-GENERIC' then do; say 'FAIL: lead alloy id'; exit 1; end
if roles['PACKAGE']~materialDefinition~id<>'EPOXY-GENERIC' then do; say 'FAIL: package epoxy id'; exit 1; end

bearing=.CommonParts~bearingDeepGroove('608','2RS')
br=.RexxTronicsMaterialResolver~bindAllPartRoles(bearing)
if br~items<>3 then do; say 'FAIL: bearing material roles'; exit 1; end
if br['RINGS']~materialDefinition~id<>'STEEL-BEARING-GENERIC' then do; say 'FAIL: bearing steel id'; exit 1; end
if br['CAGE']~materialDefinition~id<>'POLYAMIDE-GENERIC' then do; say 'FAIL: bearing cage id'; exit 1; end
if br['SEAL']~materialDefinition~id<>'RUBBER-GENERIC' then do; say 'FAIL: bearing seal id'; exit 1; end

ball=.CommonParts~rugbyLeagueBall
bb=.RexxTronicsMaterialResolver~bindAllPartRoles(ball)
if bb~items<>5 then do; say 'FAIL: rugby ball layered material roles'; exit 1; end
if bb['BLADDER']~materialDefinition~id<>'BUTYL-BLADDER-GENERIC' then do; say 'FAIL: ball bladder id'; exit 1; end
if bb['INFLATION_GAS']~materialDefinition~id<>'AIR-20C' then do; say 'FAIL: ball gas id'; exit 1; end

/* The supplied dev7 legacy electrolytic definition still says merely
 * 'electrolytic' in a material role.  Materials dev4 has no exact definition
 * with that ID.  The integration must remain fail-closed rather than invent a
 * dielectric material. */
ecap=.CommonParts~capacitor('10 uF','25 V','electrolytic','C-10UF-25V')
missing=.RexxTronicsMaterialResolver~unresolvedPartRoles(ecap)
if missing~items<>1 then do; say 'FAIL: expected unresolved electrolytic material role'; exit 1; end
signal on syntax name expectedFailClosed
dummy=.RexxTronicsMaterialResolver~bindAllPartRoles(ecap)
say 'FAIL: free-text electrolytic material was silently accepted'
exit 1
expectedFailClosed:
say 'REXX-TRONICS MATERIALS DEV4 ROLE RESOLUTION: OK'
say '2N2222 roles:' roles~items 'bearing roles:' br~items 'ball roles:' bb~items
say 'legacy electrolytic unresolved role:' missing[1]
exit 0
::requires 'RexxTronicsMaterials.cls'
::requires 'PartsCatalog.cls'
