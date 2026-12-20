/* Common Parts dev10 + Materials dev5 + Physics dev16 + Rexx-tronics.
 * Qualification data supplies the missing electrical slope and emission curve;
 * they are not claims about the generic catalogue laser.
 */
numeric digits 50
failures=0

part=.CommonParts~laserDiodeRed
if part~family <> 'LASER_DIODE' then call fail 'laser part family'
roles=.array~of('SEMICONDUCTOR','LEADS','WINDOW')
do role over roles
  binding=.RexxTronicsMaterialResolver~bindPartRole(part,role)
  if binding~materialDefinition==.nil then call fail 'unresolved laser material' role
end

/* Explicit qualification transfer curve.  The 30 mA / 5 mW point is the
 * catalogue reference point; the intermediate point is test-model input. */
pts=.array~new
pts~append(.CurrentOpticalPowerPoint~new('0 mA','0 mW'))
pts~append(.CurrentOpticalPowerPoint~new('20 mA','2 mW'))
pts~append(.CurrentOpticalPowerPoint~new('30 mA','5 mW'))
curve=.CurrentOpticalPowerCurve~new(pts)
binding=.RexxTronicsCatalogLaserFactory~bindDiode(part,'LD1',curve,'10 Ohm')
laser=binding~component

/* 5 V source, R chosen so the PWL junction is exactly at 30 mA when
 * Vf(reference)=2.2 V and qualification Ron=10 ohm. */
c=.Circuit~new
v=c~add(.DCVoltageSource~new('V1','5 V'))
r=c~add(.Resistor~new('R1','83.333333333333333333333333333333333333333333333333 Ohm'))
c~add(laser)
c~connect('VCC',.array~of(v~positive,r~pin('A')))
c~connect('LD',.array~of(r~pin('B'),laser~anode))
c~connectGround(laser~cathode)
c~connectGround(v~negative)
s=c~solveDC
call near laser~current~in(.Units~milliampere),30,'laser drive current mA','0.000001'
call near laser~opticalPower~in(.Units~milliwatt),5,'laser optical output mW','0.000001'

/* Direct Physics central ray.  Full capture is explicit qualification input;
 * no finite Gaussian-beam/divergence law is being invented. */
ctx=.MathContext~decimal(40)
world=.PhysicalWorld~new(.OpticalMedium~air)
sourcePose=.PhysicalPose~new(.MathVector3~new(0,0,0,ctx),.nil,ctx)
sensorPose=.PhysicalPose~new(.MathVector3~new(0,0,1,ctx),.nil,ctx)
probe=.OpticalBeamProbe~new(world,sourcePose,sensorPose,0.01,0.01,650,1,'laser-detector-aperture')
optics=.PhysicsCollimatedLaserAdapter~new(probe,laser,1,'1 nm')

/* Explicit qualification detector responsivity: 0.4 A/W.  A 1 kohm load on
 * the anode therefore converts 5 mW received optical power to 2 V. */
pd=.PhotodiodeCurrentSensor~new('PD1',.Units~q('0.4',.Units~ampere/.Units~watt))
obs=optics~sampleAndApply(pd,'1 ms','direct collimated path')
call near obs~opticalPower~in(.Units~milliwatt),5,'received optical power mW','0.000001'

rcv=.Circuit~new
bias=rcv~add(.DCVoltageSource~new('VB','5 V'))
load=rcv~add(.Resistor~new('RL','1 kohm'))
rcv~add(pd)
rcv~connect('BIAS',.array~of(bias~positive,pd~cathode))
rcv~connect('OUT',.array~of(pd~anode,load~pin('A')))
rcv~connectGround(load~pin('B'))
rcv~connectGround(bias~negative)
rs=rcv~solveDC
call near pd~current~in(.Units~milliampere),2,'photocurrent mA','0.000001'
call near rs~voltageQuantity('OUT')~in(.Units~volt),2,'detector output V','0.000001'

/* Physics occlusion, not Rexx-tronics, removes the received beam. */
block=.OpticalBody~new('blocker',.BoxShape~new(0.02,0.02,0.01,ctx),.PhysicsMaterials~blackAbsorber,-
  .PhysicalPose~new(.MathVector3~new(0,0,0.5,ctx),.nil,ctx))
world~addBody(block)
blocked=optics~sampleAndApply(pd,'2 ms','opaque blocker')
call near blocked~opticalPower~in(.Units~watt),0,'blocked optical power W','0.000000001'
rs2=rcv~solveDC
call near rs2~voltageQuantity('OUT')~in(.Units~volt),0,'blocked detector output V','0.000001'

/* Mismatched probe wavelength must fail closed. */
bad=.OpticalBeamProbe~new(.PhysicalWorld~new(.OpticalMedium~air),sourcePose,sensorPose,0.01,0.01,555,1,'bad-wave')
badAdapter=.PhysicsCollimatedLaserAdapter~new(bad,laser,1,'1 nm')
signal on syntax name expectedMismatch
x=badAdapter~sample
signal mismatchFailed
expectedMismatch:
signal off syntax
signal mismatchDone
mismatchFailed:
call fail 'laser/probe wavelength mismatch did not fail closed'
mismatchDone:

if failures=0 then do
  say 'REXX-TRONICS CATALOG LASER -> PHYSICS -> PHOTODIODE: OK'
  say 'laser current mA:' laser~current~in(.Units~milliampere)
  say 'laser optical mW:' laser~opticalPower~in(.Units~milliwatt)
  say 'received optical mW:' obs~opticalPower~in(.Units~milliwatt)
  say 'photodiode current mA:' .Units~q('0.002',.Units~ampere)~in(.Units~milliampere)
  say 'detector OUT V:' rs~voltageQuantity('OUT')~in(.Units~volt)
  say 'blocked OUT V:' rs2~voltageQuantity('OUT')~in(.Units~volt)
  exit 0
end
say 'FAIL laser integration failures='failures
exit 1

near: procedure expose failures
  use arg actual,expected,label,tol='0.0001'
  if abs(actual-expected)>tol then do
    say 'FAIL:' label 'actual='actual 'expected='expected
    failures+=1
  end
  return
fail: procedure expose failures
  parse arg msg
  say 'FAIL:' msg
  failures+=1
  return

::requires 'RexxTronicsParts.cls'
::requires 'RexxTronicsMaterials.cls'
::requires 'RexxTronicsPhysics.cls'
