/* Same electrical solver, with reusable Common Parts identity and Common Materials data. */
p=.CommonParts~diode1N4148
b=.RexxTronicsPartsBridge~instantiate(p,'D1')
say b~catalogPartId b~family

cu=.CommonMaterials~copper
w=.MaterialResistiveConductor~new('WIRE1',cu,'1 m',.Units~q('0.000001',.Units~squareMetre))
say '1 m / 1 mm^2 copper resistance:' w~resistance~in(.Units~ohm) 'Ohm'
::requires 'RexxTronicsParts.cls'
::requires 'RexxTronicsMaterials.cls'
