checks=0
codec=.QueueGraphPayloadCodec~new
do n over .array~of(0,1,1000,4000,8000,10000,13000)
  graph=codec~encode('x'~copies(n))
  cmd=.QueueRecordCodec~encode('DELIVER',.array~of('queue.transport/2',graph))
  /* Synthetic ciphertext of the same length; local codec test, not crypto. */
  cipher=c2x(cmd)~lower
  legacy=.QueueRecordCodec~encode('QFXTP',.array~of('queue.transport/2','REQ','corr','QM.A','QM.B','LINK','wire','k1','00'~copies(32),cipher,'11'~copies(64)))
  compact=.QueueXtpCompactFrame~pack(legacy)
  if n<=10000 then do
    call check compact\==.nil,'fits compact frame' n
    call check .QueueXtpCompactFrame~unpack(compact)==legacy,'exact original bytes' n
    say 'payload='n 'legacy='legacy~length 'compact='compact~length
  end
  else call check compact==.nil,'over limit refused'
end
call check .QueueXtpCompactFrame~unpack('QFXC1'||'ffffffff'x)==.nil,'invalid length'
call check .QueueXtpCompactFrame~unpack('QFXC1')==.nil,'short'
call check .QueueXtpCompactFrame~unpack('QFXC1'||'x'~copies(49152))==.nil,'oversized'
legacy=.QueueRecordCodec~encode('QFXTP',.array~of('queue.transport/2','RESP','corr','QM.A','QM.B','LINK','wire','k1','00'~copies(32),'0041ff','11'~copies(64)))
compact=.QueueXtpCompactFrame~pack(legacy)
call check .QueueXtpCompactFrame~unpack(compact)==legacy,'binary ciphertext'
call check .QueueXtpCompactFrame~unpack(compact||'x')==.nil,'trailing byte'
call check .QueueXtpCompactFrame~unpack(compact~left(compact~length-1))==.nil,'truncated'
call check .QueueXtpCompactFrame~unpack(legacy)==.nil,'no silent legacy fallback'
call check .QueueXtpCompactFrame~pack('QFXTP')==.nil,'bad legacy'
call check .QueueXtpCompactFrame~unpack(.QueueXtpCompactFrame~pack('UNAUTHENTICATED:PEER_NOT_TRUSTED'))=='UNAUTHENTICATED:PEER_NOT_TRUSTED','diagnostic'
call check .QueueXtpCompactFrame~unpack('QFXE1OK')==.nil,'not success'
say 'PASS compact frame checks='checks
exit 0
check: procedure expose checks
 use strict arg yes,label
 if \yes then do; say 'FAIL' label; exit 1; end
 checks+=1
 return
::requires 'QueueXtpCompactFrame.cls'
