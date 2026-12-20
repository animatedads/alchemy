def=.CommonParts~transistor2N2222
x=.RexxTronicsManufacturingBridge~project(def,'Q1','0.0002','0.005','0.005','0.005')
say 'catalogue:' x~partId
say 'electrical:' x~component~kind x~component~polarity
say 'physical mass:' x~physicalProjection~mass
::requires 'RexxTronicsManufacturing.cls'
