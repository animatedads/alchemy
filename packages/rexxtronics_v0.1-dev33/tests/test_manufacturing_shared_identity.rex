numeric digits 30
def=.CommonParts~transistor2N2222
joined=.RexxTronicsManufacturingBridge~project(def,'Q1','0.0002','0.005','0.005','0.005','PAYLOAD')
if joined~definition \== def then do; say 'FAIL: Common Parts definition identity drift'; exit 1; end
if joined~electricalBinding~definition \== joined~physicalProjection~definition then do; say 'FAIL: projections do not share definition object'; exit 1; end
if joined~component~polarity <> 'NPN' then do; say 'FAIL: electrical behaviour projection'; exit 1; end
if joined~physicalProjection~partId <> '2N2222-GENERIC' then do; say 'FAIL: manufacturing part identity'; exit 1; end

carDef=.PartDefinition~new('TEST-CARRIAGE','MACHINE_CARRIAGE','qualification carriage')
car=.MachinePartFactory~project(carDef,'bed-1',1.0,0.20,0.20,0.03,'CARRIAGE')
rig=.RexxTronicsManufacturingBridge~movingAxisExperiment(car,.array~of(joined),800,45,80)
rig~command('0.05')
rig~runFor('0.02','0.001')
if rig~servo~position <= 0 then do; say 'FAIL: manufacturing machine did not move'; exit 1; end

say 'REXX-TRONICS / COMMON PARTS / PHYSICAL MANUFACTURING IDENTITY: OK'
say 'part:' joined~partId 'instance:' joined~instanceId
say 'component polarity:' joined~component~polarity
say 'machine position after 20 ms:' rig~servo~position 'm'
exit 0
::requires 'RexxTronicsManufacturing.cls'
