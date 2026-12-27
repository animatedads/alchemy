/* A checkpoint containing 3330 state must never silently substitute media. */
path='/tmp/ibm4361-checkpoint-media.state'
m=.IBM4361Machine~new(1048576); m~powerOn
media=.CheckpointFakeMedia2~new('JAY-FAKE-350','digest-350')
m~attachDevice(.IBM3330Device~new(x2d('0350'),media))
cp=.IBM4361Checkpoint~new; cp~save(m,path)

failed=expectFailure(cp,path,.nil)
if \failed then do; say 'FAIL checkpoint load accepted missing media resolver'; exit 1; end

bad=.directory~new; bad[media~mediaId]=.CheckpointFakeMedia2~new(media~mediaId,'WRONG-DIGEST')
failed=expectFailure(cp,path,bad)
if \failed then do; say 'FAIL checkpoint load accepted wrong media digest'; exit 1; end

call sysFileDelete path
say 'PASS test_checkpoint_media_fail_closed'
exit 0

expectFailure: procedure
  use arg checkpoint,path,resolver
  signal on syntax name caught
  ignored=checkpoint~load(path,resolver)
  signal off syntax
  return 0
caught:
  return 1

::class CheckpointFakeMedia2 public subclass IBM370CCKDMedia
::method init; expose id digest; use strict arg id,digest
::method mediaId; expose id; return id
::method mediaDigest; expose digest; return digest
::method heads; return 19
::method cylinders; return 404
::method records; return .array~new
::method recordByNumber; return .nil

::requires 'IBM4361Checkpoint.cls'
