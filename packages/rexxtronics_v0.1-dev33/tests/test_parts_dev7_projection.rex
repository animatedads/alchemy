numeric digits 50
/* Common Parts dev7 has grown far beyond electronics.  Prove that an explicit
 * electrical subset projects completely while mixed mechanical definitions are
 * retained as unsupported peer objects rather than coerced or lost. */
electrical=.RexxTronicsPartsBridge~standardElectricalProjection
if electrical~sourceCount<>13 then do; say 'FAIL: expected 13 electrical bench definitions, got' electrical~sourceCount; exit 1; end
if electrical~bindingCount<>13 | electrical~unsupportedCount<>0 | \electrical~complete then do; say 'FAIL: electrical bench projection incomplete'; exit 1; end

mixed=.directory~new
mixed['R1']=.CommonParts~resistor('1 kohm')
mixed['BEARING']=.CommonParts~bearingDeepGroove('608','2RS')
mixed['MOTOR']=.CommonParts~dcMotorSmall
mixed['BALL']=.CommonParts~rugbyLeagueBall
p=.RexxTronicsPartsBridge~projectDefinitions(mixed)
if p~sourceCount<>4 | p~bindingCount<>1 | p~unsupportedCount<>3 | \p~complete then do; say 'FAIL: mixed catalogue accounting'; exit 1; end
if p~unsupported['MOTOR']~family<>'DC_MOTOR' then do; say 'FAIL: motor identity lost'; exit 1; end
if p~unsupported['BEARING']~id<>'BEARING-608-2RS' then do; say 'FAIL: bearing identity lost'; exit 1; end
if p~unsupported['BALL']~family<>'SPORTS_BALL' then do; say 'FAIL: sports-ball identity lost'; exit 1; end

say 'REXX-TRONICS PARTS DEV7 MIXED CATALOGUE: OK'
say 'electrical projected:' electrical~bindingCount
say 'mixed projected:' p~bindingCount 'unsupported retained:' p~unsupportedCount
exit 0
::requires 'RexxTronicsParts.cls'
