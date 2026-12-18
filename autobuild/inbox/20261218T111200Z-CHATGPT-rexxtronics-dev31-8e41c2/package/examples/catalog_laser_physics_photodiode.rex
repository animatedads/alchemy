/* Rexx-tronics v0.1-dev19
 * Common Parts laser -> Rexx-tronics electrical drive -> Physics optical path
 * -> photodiode -> ordinary electrical load.
 *
 * This example deliberately supplies the transfer data that the generic
 * catalogue does not claim: an emission curve, junction slope resistance,
 * detector responsivity and full-capture qualification geometry.
 *
 * Run with Common Parts v0.1-dev10 and Materials v0.1-dev5 on REXX_PATH.
 */
numeric digits 50

part=.CommonParts~laserDiodeRed

points=.array~new
points~append(.CurrentOpticalPowerPoint~new('0 mA','0 mW'))
points~append(.CurrentOpticalPowerPoint~new('20 mA','2 mW'))
points~append(.CurrentOpticalPowerPoint~new('30 mA','5 mW'))
curve=.CurrentOpticalPowerCurve~new(points)

binding=.RexxTronicsCatalogLaserFactory~bindDiode(part,'LD1',curve,'10 Ohm')
laser=binding~component

drive=.Circuit~new
source=drive~add(.DCVoltageSource~new('V1','5 V'))
series=drive~add(.Resistor~new('R1','83.333333333333333333333333333333333333333333333333 Ohm'))
drive~add(laser)
drive~connect('VCC',.array~of(source~positive,series~pin('A')))
drive~connect('LD',.array~of(series~pin('B'),laser~anode))
drive~connectGround(laser~cathode)
drive~connectGround(source~negative)
drive~solveDC

ctx=.MathContext~decimal(40)
world=.PhysicalWorld~new(.OpticalMedium~air)
sourcePose=.PhysicalPose~new(.MathVector3~new(0,0,0,ctx),.nil,ctx)
detectorPose=.PhysicalPose~new(.MathVector3~new(0,0,1,ctx),.nil,ctx)
probe=.OpticalBeamProbe~new(world,sourcePose,detectorPose,0.01,0.01,650,1,'laser-detector-aperture')
optics=.PhysicsCollimatedLaserAdapter~new(probe,laser,1,'1 nm')

detector=.PhotodiodeCurrentSensor~new('PD1',.Units~q('0.4',.Units~ampere/.Units~watt))
received=optics~sampleAndApply(detector,'1 ms','direct collimated path')

receiver=.Circuit~new
bias=receiver~add(.DCVoltageSource~new('VB','5 V'))
load=receiver~add(.Resistor~new('RL','1 kohm'))
receiver~add(detector)
receiver~connect('BIAS',.array~of(bias~positive,detector~cathode))
receiver~connect('OUT',.array~of(detector~anode,load~pin('A')))
receiver~connectGround(load~pin('B'))
receiver~connectGround(bias~negative)
solution=receiver~solveDC

say 'catalogue part:' part~id
say 'laser drive:' laser~current~in(.Units~milliampere) 'mA'
say 'emitted optical power:' laser~opticalPower~in(.Units~milliwatt) 'mW'
say 'received optical power:' received~opticalPower~in(.Units~milliwatt) 'mW'
say 'photodiode current:' detector~current~in(.Units~milliampere) 'mA'
say 'receiver OUT:' solution~voltageQuantity('OUT')~in(.Units~volt) 'V'

::requires 'PartsCatalog.cls'
::requires 'RexxTronicsParts.cls'
::requires 'RexxTronicsMaterials.cls'
::requires 'RexxTronicsPhysics.cls'
