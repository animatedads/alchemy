numeric digits 40
ctx=.Maths~defaultContext
world=.PhysicalWorld~new
zero=.MathVector3~new(0,0,0,ctx)
axis=.MathVector3~new(0,0,1,ctx)
rotorBody=.PhysicalBody~new('catalog-motor-rotor',.SphereShape~new(.05),.PhysicalPose~identity(ctx))
world~addBody(rotorBody)
rotor=.RigidBodyState~new(rotorBody,.MechanicsMassProperties~new(1,.01,.01,.01))
mechanics=.MechanicsSolver~new(world,zero)
mechanics~addBody(rotor)

def=.CommonParts~dcMotorSmall
/* Motor constant and inductance are explicit qualification model inputs because
 * the generic Parts definition deliberately does not claim those values. */
k=.Units~q('0.05',.Units~newton*.Units~metre/.Units~ampere)
binding=.RexxTronicsCatalogMotorFactory~bindBrushedDC(def,'M1',rotor,.PhysicalPose~identity(ctx),axis,k,'10 mH')
if abs(binding~effectiveArmatureResistance~in(.Units~ohm)-3)>'0.0000000001' then do; say 'FAIL: effective stall resistance'; exit 1; end
if binding~resistanceEvidence<>'DERIVED_EFFECTIVE_STALL_R=VNOM/ISTALL' then do; say 'FAIL: resistance evidence'; exit 1; end

c=.Circuit~new
v=c~add(.DCVoltageSource~new('V1','6 V'))
c~connectGround(v~negative)
c~connect('VCC',v~positive)
binding~install(c,'VCC','GND')
clock=.SimulationClock~new
coupler=.TransientElectromechanicalCoupler~new(c,mechanics,clock,'1 ms')
coupler~addBridge(binding~driveBridge)
coupler~begin
first=coupler~step
firstI=first~electricalSolution~current(binding~backEmfSource)
do 199
  last=coupler~step
end
finalI=last~electricalSolution~current(binding~backEmfSource)
if firstI<=0 | firstI>=2 then do; say 'FAIL: R-L motor first current should ramp below stall current' firstI; exit 1; end
if finalI<=0 | finalI>=2 then do; say 'FAIL: moving motor current should be positive and below 2 A stall' finalI; exit 1; end
if rotor~angularVelocity~z<=0 then do; say 'FAIL: catalog motor did not accelerate rotor'; exit 1; end
if binding~backEmfSource~backEmfVolts<=0 then do; say 'FAIL: catalog motor did not develop back EMF'; exit 1; end
if binding~definition \== def then do; say 'FAIL: part definition identity lost'; exit 1; end

say 'REXX-TRONICS COMMON-PARTS DC MOTOR / PHYSICS: OK'
say 'part:' def~id
say 'effective armature R ohm:' binding~effectiveArmatureResistance~in(.Units~ohm)
say 'first current A:' firstI
say 'current at 200 ms A:' finalI
say 'omega rad/s:' rotor~angularVelocity~z
say 'back EMF V:' binding~backEmfSource~backEmfVolts
exit 0
::requires 'RexxTronicsMotors.cls'
