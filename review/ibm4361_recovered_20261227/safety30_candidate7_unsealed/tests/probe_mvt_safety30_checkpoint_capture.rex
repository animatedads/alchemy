/* Safety30 candidate7: capture a deterministic whole-machine checkpoint from
 * the exact Jay Maynard MVT topology.  This probe does not inject operator
 * input or asynchronous interruptions. */
numeric digits 30
parse arg mediaDir checkpointPath targetIC maxTicks progressEvery
if mediaDir='' then mediaDir='/mnt/data/mvt_full_media'
if checkpointPath='' then checkpointPath='evidence/mvt_safety30_checkpoint.state'
if targetIC='' then targetIC=250000
if maxTicks='' then maxTicks=0
if progressEvery='' then progressEvery=25000
if \datatype(targetIC,'W') | targetIC<0 then do; say 'targetIC must be nonnegative integer'; exit 2; end
if \datatype(maxTicks,'W') | maxTicks<0 then do; say 'maxTicks must be nonnegative integer (0=unlimited)'; exit 2; end

resolver=.directory~new
call addMedia '0350','mvtres.350','MVTRES','095B44517A85BFDD65764D22AF8378E30C1437CD8539ED582E1EB45FEA7C5B49'
call addMedia '0150','sysres.150','SYSRES','27A78B1408545B2A021E3C7F11A9AB309B3E73BEC2BC090F4540DF63656A68'
call addMedia '0151','work01.151','WORK01','92C6E32081959A9ECD3F5C76181A05CAAE213B8DCF1A73BB25E0F65CB9C8E4B5'
call addMedia '0152','herc01.152','HERC01','B94F7D797920F1460E217225EF5847F99F3CE834808A6C39DBAB1928A5677A24'
call addMedia '0153','spool1.153','SPOOL1','D32E6589139CFA2310F2542D4EE4526AB820C8F155B8574DF1951F478D292FBF'
call addMedia '0351','dlib01.351','DLIB01','F0154182D3EDDD80A343B323197A5CB70288728365A1D86C306320DE2BA99A65'
call addMedia '0352','work02.352','WORK02','B10F01CEC8F09E091AB09E33721966118B3590FF1DC3CDACA9BF021EA79A173B'

m=.IBM4361Machine~new(16777216); m~powerOn
call attachDasd '0350'; call attachDasd '0150'; call attachDasd '0151'; call attachDasd '0152'; call attachDasd '0153'; call attachDasd '0351'; call attachDasd '0352'
m~attachDevice(.IBM1403Device~new(x2d('000E')))
m~attachDevice(.IBM1403Device~new(x2d('001E')))
m~attachDevice(.IBM3215Device~new(x2d('001F')))
m~attachDevice(.IBM3270Device~new(x2d('00C0'),1))
m~initialProgramLoad(x2d('0350'))

say 'CHECKPOINT_CAPTURE_START schema=IBM4361_CHECKPOINT/2 targetIC='targetIC 'IC='m~cpu~instructionCount 'PSW='m~cpu~psw~rawHex
nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery
n=0; reason=''
do forever
  if m~cpu~instructionCount>=targetIC then do; reason='TARGET_IC'; leave; end
  n=n+1
  st=m~tick
  if progressEvery>0 & m~cpu~instructionCount>=nextProgress then do
    say 'PROGRESS tick='n 'IC='m~cpu~instructionCount 'IA='d2x(m~cpu~psw~instructionAddress,6) 'PSW='m~cpu~psw~rawHex 'status='st
    nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery
  end
  if st<>'OK' & st<>'WAIT' then do; reason=st; leave; end
  if maxTicks>0 & n>=maxTicks then do; reason='LIMIT'; leave; end
end

cp=.IBM4361Checkpoint~new
f=cp~freeze(m); f~save(checkpointPath)
/* Prove that the just-written file reconstructs byte-identically with the
 * exact same media identities before calling it useful evidence. */
r=cp~load(checkpointPath,resolver)
if cp~freeze(r)~encoded \== f~encoded then raise syntax 40.900 array('checkpoint immediate replay mismatch')
say 'CHECKPOINT_CAPTURED reason='reason 'tick='n 'IC='m~cpu~instructionCount 'IA='d2x(m~cpu~psw~instructionAddress,6) 'PSW='m~cpu~psw~rawHex 'records='f~recordCount 'path='checkpointPath
exit 0

addMedia: procedure expose mediaDir resolver
  use arg address,fileName,identity,digest
  media=.IBM370CCKDMedia~new(mediaDir||'/'||fileName,identity,digest)
  resolver[identity]=media
  resolver['ADDR:'||address]=media
  return
attachDasd: procedure expose m resolver
  use arg address
  m~attachDevice(.IBM3330Device~new(x2d(address),resolver['ADDR:'||address]))
  return

::requires 'IBM4361Checkpoint.cls'
