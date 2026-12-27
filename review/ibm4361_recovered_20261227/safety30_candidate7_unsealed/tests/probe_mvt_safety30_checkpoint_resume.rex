/* Safety30 candidate7: resume an exact-Jay whole-machine checkpoint. */
numeric digits 30
parse arg mediaDir checkpointPath runTicks progressEvery
if mediaDir='' then mediaDir='/mnt/data/mvt_full_media'
if checkpointPath='' then checkpointPath='evidence/mvt_safety30_checkpoint.state'
if runTicks='' then runTicks=25000
if progressEvery='' then progressEvery=25000
if \datatype(runTicks,'W') | runTicks<0 then do; say 'runTicks must be nonnegative integer'; exit 2; end

resolver=.directory~new
call addMedia 'mvtres.350','MVTRES','095B44517A85BFDD65764D22AF8378E30C1437CD8539ED582E1EB45FEA7C5B49'
call addMedia 'sysres.150','SYSRES','27A78B1408545B2A021E3C7F11A9AB309B3E73BEC2BC090F4540DF63656A68'
call addMedia 'work01.151','WORK01','92C6E32081959A9ECD3F5C76181A05CAAE213B8DCF1A73BB25E0F65CB9C8E4B5'
call addMedia 'herc01.152','HERC01','B94F7D797920F1460E217225EF5847F99F3CE834808A6C39DBAB1928A5677A24'
call addMedia 'spool1.153','SPOOL1','D32E6589139CFA2310F2542D4EE4526AB820C8F155B8574DF1951F478D292FBF'
call addMedia 'dlib01.351','DLIB01','F0154182D3EDDD80A343B323197A5CB70288728365A1D86C306320DE2BA99A65'
call addMedia 'work02.352','WORK02','B10F01CEC8F09E091AB09E33721966118B3590FF1DC3CDACA9BF021EA79A173B'

cp=.IBM4361Checkpoint~new
m=cp~load(checkpointPath,resolver)
startIC=m~cpu~instructionCount
say 'CHECKPOINT_RESUME_START schema=IBM4361_CHECKPOINT/2 IC='startIC 'IA='d2x(m~cpu~psw~instructionAddress,6) 'PSW='m~cpu~psw~rawHex
nextProgress=((startIC%progressEvery)+1)*progressEvery
reason='LIMIT'
do n=1 to runTicks
  st=m~tick
  if progressEvery>0 & m~cpu~instructionCount>=nextProgress then do
    say 'PROGRESS tick='n 'IC='m~cpu~instructionCount 'IA='d2x(m~cpu~psw~instructionAddress,6) 'PSW='m~cpu~psw~rawHex 'status='st
    nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery
  end
  if st<>'OK' & st<>'WAIT' then do; reason=st; leave; end
end
say 'CHECKPOINT_RESUME_END reason='reason 'ticks='n 'startIC='startIC 'IC='m~cpu~instructionCount 'IA='d2x(m~cpu~psw~instructionAddress,6) 'PSW='m~cpu~psw~rawHex
exit 0

addMedia: procedure expose mediaDir resolver
  use arg fileName,identity,digest
  media=.IBM370CCKDMedia~new(mediaDir||'/'||fileName,identity,digest)
  resolver[identity]=media
  return

::requires 'IBM4361Checkpoint.cls'
