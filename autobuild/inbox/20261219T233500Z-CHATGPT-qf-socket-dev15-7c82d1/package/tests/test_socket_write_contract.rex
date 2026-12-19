/* Queue socket write contract across ooRexx builds. */
checks=0
framer=.QueueSocketFramer~new(1024)
do mode over .array~of('remaining','written')
  stream=.TestStream~new(mode)
  outcome=framer~sendFrame(stream,'00ff'x)
  call check outcome~ok
  call check stream~calls=1
  call check stream~bytes=='00000002' || '00ff'x
end
do mode over .array~of('notready','syntax','error')
  stream=.TestStream~new(mode)
  outcome=framer~sendFrame(stream,'abc')
  call check \outcome~ok
  call check outcome~code=='SOCKET_WRITE_FAILED'
  call check stream~calls=1
end
stream=.TestStream~new('written')
outcome=framer~sendFrame(stream,'x'~copies(1025))
call check \outcome~ok
call check stream~calls=0
say 'PASS socket write contract checks='||checks
exit 0
check: procedure expose checks
  use strict arg condition
  if \condition then do; say 'FAIL socket write contract' checks+1; exit 1; end
  checks+=1
  return
::class TestStream subclass StreamSocket
::attribute calls get
::attribute bytes get
::method init
  expose mode calls bytes
  use strict arg mode
  calls=0; bytes=''
::method charOut
  expose mode calls bytes
  use strict arg data
  calls+=1; bytes=data
  select
    when mode=='notready' then raise notready array('Socket')
    when mode=='syntax' then raise syntax 88.900 array('write failure')
    when mode=='remaining' then return 0
    otherwise return data~length
  end
::method description
  expose mode
  if mode=='error' then return 'ERROR: failed'
  return 'READY:'
::requires 'streamsocket.cls'
::requires 'ObjectQueueSocketTransport.cls'
