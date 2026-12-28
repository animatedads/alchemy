/* test_cics.rex - host-side CICS offworld checks.
   Run:
     REXX_PATH=~/workspace/mvs-cics/host:~/workspace/mvs-mq/mas/HOST/src:~/workspace/oorexx-local/bin \
       ~/workspace/oorexx-local/bin/rexx ~/workspace/mvs-cics/host/tests/test_cics.rex
   (socket.cls lives with the local ooRexx install, hence the third
   REXX_PATH entry.) Prints ALL PASS <count>, exit 0; else FAIL lines
   and exit 1. Stores are under /tmp and removed on success.
   Architecture: Tom Dyer. Code: Muse. */
parse arg storeBase
home = value('HOME', , 'ENVIRONMENT')
if storeBase = '' then storeBase = '/tmp/cics-test-' || date('S') || time('S')
address system 'rm -rf' storeBase
call SysMkDir storeBase
.local~checks = 0
.local~fails = 0

gw = .CicsGateway~new(37098, storeBase'/store', 'CICS')
c = .TestClient~new(gw, 7)
c2 = .TestClient~new(gw, 8)

/* --- wire and session --- */
r = c~call(1)                                  /* HELLO */
call check 'hello accept', r['resp'] = 0 & r['data']~pos('REGION=CICS') > 0
r = c~call(3, '', 'pingdata')                  /* PING, DATA not ECHO */
r = c~call(4610, 'CUST', '', '000001')
call check 'op before connect refused', r['resp'] = 16 & r['resp2'] = 99
r = c~call(9999)
call check 'unknown op refused by name', r['resp'] = 16 & r['data']~pos('UNKNOWN_OPERATION_9999') > 0
r = c~call(4608, 'NOSUCH')
call check 'unknown region refused', r['resp'] = 16 & r['resp2'] = 98
r = c~call(4608, 'CICS')
call check 'connect', r['resp'] = 0 & r['data']~pos('REGION=CICS') > 0
call check 'screen wire trimmed', r['screen']~length < 1920
call check 'eib present', r['eib']~pos('EIBTRNID=') > 0 & r['eib']~pos('EIBFN=4608') > 0
r = c2~call(4610, 'CUST', '', '000001')
call check 'second session not connected', r['resp2'] = 99
r = c2~call(4608, 'CICS')
call check 'second session connects', r['resp'] = 0

/* --- INQ1 pseudo-conversational flow --- */
r = c~call(4609, 'INQ1')
call check 'inq1 start prompt', r['resp'] = 0 & r['data']~pos('ENTER CUSTNO') > 0
call check 'inq1 screen title', r['screen']~pos('CUSTOMER INQUIRY/UPDATE') > 0
call check 'inq1 eib trnid/taskn', r['eib']~pos('EIBTRNID=INQ1') > 0 & r['eib']~pos('EIBTASKN=1') > 0
r = c~call(4628, '', 'CUSTNO=000001' || '0A'x || 'ACTION=I' || '0A'x)
call check 'inq1 inquire alice', r['resp'] = 0 & r['data']~pos('NAME=ALICE EXAMPLE') > 0 -
  & r['data']~pos('BALANCE=125.50') > 0
call check 'inq1 screen shows name', r['screen']~pos('ALICE EXAMPLE') > 0
r = c~call(4628, '', 'CUSTNO=000003' || '0A'x || 'ACTION=U' || '0A'x || -
             'NAME=CAROL NEW' || '0A'x || 'BALANCE=7.25' || '0A'x)
call check 'inq1 update creates', r['resp'] = 0 & r['data']~pos('CREATED') > 0
r = c~call(4628, '', 'CUSTNO=000003' || '0A'x || 'ACTION=U' || '0A'x || -
             'NAME=CAROL NEW' || '0A'x || 'BALANCE=9.00' || '0A'x)
call check 'inq1 update rewrites', r['resp'] = 0 & r['data']~pos('UPDATED') > 0
r = c~call(4628, '', 'CUSTNO=000003' || '0A'x || 'ACTION=I' || '0A'x)
call check 'inq1 inquire updated', r['data']~pos('BALANCE=9.00') > 0
r = c~call(4628, '', 'CUSTNO=999999' || '0A'x || 'ACTION=I' || '0A'x)
call check 'inq1 not found resp', r['resp'] = 13 & r['data']~pos('NOT FOUND') > 0
r = c~call(4628, '', '')
call check 'inq1 blank input mapfail', r['resp'] = 36
r = c~call(4628, '', 'CUSTNO=ABC' || '0A'x || 'ACTION=I' || '0A'x)
call check 'inq1 bad custno invreq', r['resp'] = 16 & r['resp2'] = 12
r = c~call(4628, '', 'CUSTNO=000001' || '0A'x, '', 3)   /* PF3 */
call check 'inq1 pf3 ends', r['resp'] = 0 & r['data']~pos('SESSION ENDED') > 0 -
  & r['eib']~pos('EIBAID=PF3') > 0

/* --- file control --- */
r = c~call(4630, '', 'DEFINE FILE(TESTF) KEYLEN(4) RECLEN(20)')
call check 'ceda define file', r['resp'] = 0 & r['data']~pos('DEFINED') > 0
r = c~call(4611, 'TESTF', '0001REC-ONE', '0001')
call check 'write', r['resp'] = 0
r = c~call(4610, 'TESTF', '', '0001')
call check 'read own uncommitted', r['resp'] = 0 & r['data'] = '0001REC-ONE'
r = c2~call(4610, 'TESTF', '', '0001')
call check 'uncommitted invisible to other session', r['resp'] = 13
r = c~call(4611, 'TESTF', 'dupe', '0001')
call check 'duprec', r['resp'] = 14
r = c~call(4625)
call check 'syncpoint', r['resp'] = 0
r = c2~call(4610, 'TESTF', '', '0001')
call check 'committed visible to other session', r['resp'] = 0
r = c~call(4610, 'TESTF', '', '9999')
call check 'read notfnd', r['resp'] = 13
r = c~call(4612, 'TESTF', '0001REC-TWO', '0001')
call check 'rewrite', r['resp'] = 0
r = c~call(4626)
call check 'rollback', r['resp'] = 0
r = c~call(4610, 'TESTF', '', '0001')
call check 'rollback undid rewrite', r['data'] = '0001REC-ONE'
r = c~call(4612, 'TESTF', 'x', '9999')
call check 'rewrite notfnd', r['resp'] = 13
r = c~call(4611, 'TESTF', copies('x', 21), '0002')
call check 'record too long lengerr', r['resp'] = 22
r = c~call(4611, 'TESTF', 'x', '00002')
call check 'key too long lengerr', r['resp'] = 22 & r['resp2'] = 3
r = c~call(4610, 'NOFILE', '', '0001')
call check 'undefined file notopen', r['resp'] = 19 & r['resp2'] = 1
r = c~call(4613, 'TESTF', '', '0001')
call check 'delete', r['resp'] = 0
r = c~call(4613, 'TESTF', '', '0001')
call check 'delete again notfnd', r['resp'] = 13
r = c~call(4626)
r = c~call(4610, 'TESTF', '', '0001')
call check 'rollback undid delete', r['resp'] = 0

/* browse */
r = c~call(4611, 'TESTF', '0003THREE', '0003')
r = c~call(4611, 'TESTF', '0002TWO', '0002')
r = c~call(4625)
r = c~call(4615, 'TESTF')
call check 'readnext without browse invreq', r['resp'] = 16 & r['resp2'] = 9
r = c~call(4614, 'TESTF', '', '0002')
call check 'startbr', r['resp'] = 0
r = c~call(4615, 'TESTF')
call check 'readnext from key', r['resp'] = 0 & r['key'] = '0002' & r['data'] = '0002TWO'
r = c~call(4615, 'TESTF')
call check 'readnext next', r['key'] = '0003'
r = c~call(4615, 'TESTF')
call check 'readnext endfile', r['resp'] = 20
r = c~call(4616, 'TESTF')
call check 'endbr', r['resp'] = 0
r = c~call(4614, 'TESTF')
r = c~call(4615, 'TESTF')
call check 'browse from start', r['key'] = '0001'
r = c~call(4616, 'TESTF')

/* --- TS queues --- */
r = c~call(4617, 'QMAIN', 'first')
call check 'writeqts append item1', r['resp'] = 0 & r['item'] = 1 & r['numitems'] = 1
r = c~call(4617, 'QMAIN', 'second')
call check 'writeqts append item2', r['item'] = 2
r = c~call(4618, 'QMAIN', '', '', 2)
call check 'readqts item2', r['data'] = 'second' & r['numitems'] = 2
r = c~call(4618, 'QMAIN')
call check 'readqts sequential first', r['data'] = 'first' & r['item'] = 1
r = c~call(4618, 'QMAIN')
call check 'readqts sequential second', r['data'] = 'second'
r = c~call(4618, 'QMAIN')
call check 'readqts past end itemerr', r['resp'] = 47
r = c~call(4617, 'QMAIN', 'FIRST-REWRITTEN', '', 1)
call check 'writeqts rewrite item', r['resp'] = 0 & r['item'] = 1
r = c~call(4618, 'QMAIN', '', '', 1)
call check 'readqts rewritten', r['data'] = 'FIRST-REWRITTEN'
r = c~call(4617, 'QMAIN', 'too far', '', 9)
call check 'writeqts itemerr', r['resp'] = 47
r = c~call(4630, '', 'DEFINE TSQUEUE(QAUX) STORAGE(AUXILIARY)')
call check 'define aux tsqueue', r['resp'] = 0
r = c~call(4617, 'QAUX', 'durable-item')
call check 'writeqts aux', r['resp'] = 0
r = c~call(4619, 'QMAIN')
call check 'deleteqts', r['resp'] = 0
r = c~call(4618, 'QMAIN', '', '', 1)
call check 'readqts deleted qiderr', r['resp'] = 44
r = c~call(4619, 'QMAIN')
call check 'deleteqts missing qiderr', r['resp'] = 44

/* --- TD queues --- */
r = c~call(4620, 'NOTDQ', 'x')
call check 'writeqtd undefined qiderr', r['resp'] = 44
r = c~call(4630, '', 'DEFINE TDQUEUE(TDQ1)')
call check 'define tdqueue', r['resp'] = 0
r = c~call(4620, 'TDQ1', 'td-one')
r = c~call(4620, 'TDQ1', 'td-two')
call check 'writeqtd numitems', r['resp'] = 0 & r['numitems'] = 2
r = c~call(4621, 'TDQ1')
call check 'readqtd fifo', r['data'] = 'td-one'
r = c~call(4621, 'TDQ1')
call check 'readqtd destructive', r['data'] = 'td-two' & r['numitems'] = 0
r = c~call(4621, 'TDQ1')
call check 'readqtd empty qzero', r['resp'] = 23
r = c~call(4620, 'CSMT', 'hello csmT')
call check 'csmt predefined', r['resp'] = 0
r = c~call(4621, 'CSMT')

/* --- program hook, LINK/XCTL/RETURN --- */
region = gw~region
r0 = region~registerProgram('ECHO', .EchoProgram~new)
call check 'register program hook', r0['resp'] = 0
r = c~call(4622, 'ECHO', 'hello-commarea')
call check 'link echo', r['resp'] = 0 & r['data']~pos('ECHO=hello-commarea') > 0
call check 'eibcalen', r['eib']~pos('EIBCALEN=14') > 0
r = c~call(4622, 'NOPGM', 'x')
call check 'link pgmiderr', r['resp'] = 27
r = c~call(4630, '', 'DEFINE PROGRAM(PLACEH)')
r = c~call(4622, 'PLACEH', 'x')
call check 'link placeholder pgmiderr2', r['resp'] = 27 & r['resp2'] = 2
r = c~call(4623, 'ECHO', 'xctl-data')
call check 'xctl wire', r['resp'] = 0 & r['data']~pos('ECHO=xctl-data') > 0
r = c~call(4609, 'NOTR')
call check 'start transiderr', r['resp'] = 28
r0 = region~registerProgram('NEXTPGM', .NextProgram~new)
r = c~call(4630, '', 'DEFINE TRANSACTION(NEXT) PROGRAM(NEXTPGM)')
call check 'define transaction', r['resp'] = 0
r = c~call(4624, 'NEXT', 'armed-comm')
call check 'return transid arms', r['resp'] = 0 & r['data']~pos('NEXTTRANS=NEXT') > 0
r = c~call(4628, '', 'FIELD1=abc' || '0A'x)
call check 'receivemap runs armed trans', r['resp'] = 0 -
  & r['data']~pos('COMM=armed-comm') > 0 & r['data']~pos('FIELD1=abc') > 0
r = c~call(4624, 'NOTR', 'x')
call check 'return unknown transiderr', r['resp'] = 28
r0 = region~registerProgram('LINKER', .LinkerProgram~new)
r0 = region~registerTransaction('LINK', 'LINKER')
r = c~call(4609, 'LINK')
call check 'linker links and rolls back', r['resp'] = 0 & r['data']~pos('LINKED=ECHO=from-linker') > 0
r = c~call(4610, 'TESTF', '', '7777')
call check 'linker write rolled back', r['resp'] = 13
r0 = region~registerProgram('XCTLER', .XctlerProgram~new)
r0 = region~registerTransaction('XCTL', 'XCTLER')
r = c~call(4609, 'XCTL')
call check 'xctl from program replaces', r['resp'] = 0 & r['data']~pos('ECHO=via-xctl') > 0
r0 = region~registerProgram('DICTRET', .DictReturnProgram~new)
r = c~call(4622, 'DICTRET', 'x')
call check 'program directory return', r['resp'] = 0 & r['data'] = 'DICT-RETURN-DATA'

/* --- BMS maps --- */
r = c~call(4630, '', 'DEFINE MAP(M1) FIELD(TITLE,1,2,10,PROT,My Title) FIELD(NAME,3,2,10,UNPROT)')
call check 'define map', r['resp'] = 0
r = c~call(4627, 'M1', 'NAME=ZED' || '0A'x)
call check 'sendmap screen positions', r['resp'] = 0 -
  & r['screen']~pos('My Title') > 0 & r['screen']~pos('ZED') > 0
r = c~call(4628, '', 'NAME=ANN' || '0A'x)
call check 'receivemap fields no pending', r['resp'] = 0 & r['data']~pos('NAME=ANN') > 0
scr = copies(' ', 1920)
scr = overlay('BOB', scr, 2*80+2)
r = c~call(4628, 'M1', scr)
call check 'receivemap from screen bytes', r['resp'] = 0 & r['data']~pos('NAME=BOB') > 0
r = c~call(4627, 'NOMAP', 'X=1' || '0A'x)
call check 'sendmap unknown mapfail', r['resp'] = 36 & r['resp2'] = 1
r = c~call(4628, '', '')
call check 'receivemap blank mapfail', r['resp'] = 36

/* --- CEMT / CEDA / ADMIN --- */
r = c~call(4629, '', 'CEMT INQUIRE FILE(CUST)')
call check 'cemt inquire file', r['resp'] = 0 & r['data']~pos('KEYLEN=6') > 0
r = c~call(4629, '', 'CEMT INQUIRE FILE')
call check 'cemt inquire all files', r['data']~pos('FILE=CUST') > 0 & r['data']~pos('FILE=TESTF') > 0
r = c~call(4629, '', 'CEMT INQUIRE TRANSACTION(INQ1)')
call check 'cemt inquire transaction', r['data']~pos('PROGRAM=INQ1') > 0
r = c~call(4629, '', 'CEMT INQUIRE PROGRAM(INQ1)')
call check 'cemt inquire program', r['data']~pos('LOADED') > 0
r = c~call(4629, '', 'CEMT INQUIRE SYSTEM')
call check 'cemt inquire system', r['data']~pos('REGION=CICS') > 0
r = c~call(4629, '', 'CEMT SET FILE(TESTF) CLOSED')
call check 'cemt set file closed', r['resp'] = 0 & r['data']~pos('CLOSED') > 0
r = c~call(4610, 'TESTF', '', '0001')
call check 'read closed file notopen', r['resp'] = 19 & r['resp2'] = 2
r = c~call(4629, '', 'CEMT SET FILE(TESTF) OPEN ENABLED')
r = c~call(4610, 'TESTF', '', '0001')
call check 'read reopened file', r['resp'] = 0
r = c~call(4629, '', 'CEMT SET TRANSACTION(INQ1) DISABLED')
r = c~call(4609, 'INQ1')
call check 'start disabled transaction', r['resp'] = 16 & r['resp2'] = 5
r = c~call(4629, '', 'CEMT SET TRANSACTION(INQ1) ENABLED')
r = c~call(4629, '', 'CEMT SET PROGRAM(ECHO) DISABLED')
r = c~call(4622, 'ECHO', 'x')
call check 'link disabled program', r['resp'] = 27 & r['resp2'] = 3
r = c~call(4629, '', 'CEMT SET PROGRAM(ECHO) ENABLED')
r = c~call(4629, '', 'FROBNICATE THING')
call check 'admin unknown command refused', r['resp'] = 16 & r['data']~pos('UNKNOWN_COMMAND') > 0
r = c~call(4629, '', 'CEMT PERFORM SHUTDOWN')
call check 'perform shutdown refused by name', r['resp'] = 16 & r['data']~pos('NOT_SUPPORTED') > 0
r = c~call(4629, '', 'CEDA DEFINE FILE(VIAADMIN) KEYLEN(2) RECLEN(10)')
call check 'ceda via admin', r['resp'] = 0
r = c~call(4609, 'CEMT', 'INQUIRE FILE(CUST)')
call check 'cemt as transaction', r['resp'] = 0 & r['data']~pos('FILE=CUST') > 0
r = c~call(4609, 'CEDA', 'DEFINE TDQUEUE(VIACEDA)')
call check 'ceda as transaction', r['resp'] = 0

/* --- abend and HANDLE ABEND --- */
r0 = region~registerProgram('ABENDER', .AbenderProgram~new)
r0 = region~registerTransaction('ABND', 'ABENDER')
r0 = region~registerProgram('HANDLER', .HandlerProgram~new)
r = c~call(4629, '', 'HANDLE ABEND PROGRAM(HANDLER)')
call check 'handle abend program registered', r['resp'] = 0
r = c~call(4609, 'ABND')
call check 'abend code and handler', r['resp'] = 16 & r['resp2'] = 7 -
  & r['data']~pos('ABEND=AEY9') > 0 & r['data']~pos('HANDLER-RAN') > 0
r = c~call(4610, 'TESTF', '', '8888')
call check 'abend rolled back write', r['resp'] = 13
r0 = region~registerProgram('LBLPGM', .LabelProgram~new)
r0 = region~registerTransaction('LBLT', 'LBLPGM')
r = c~call(4609, 'LBLT')
call check 'handle abend label', r['data']~pos('ABEND=ASRA') > 0 & r['data']~pos('LABEL-RAN') > 0
r0 = region~registerProgram('FAULT', .FaultProgram~new)
r0 = region~registerTransaction('FALT', 'FAULT')
r = c~call(4609, 'FALT')
call check 'program fault is asra abend', r['resp'] = 16 & r['data']~pos('ABEND=ASRA') > 0
r = c~call(4629, '', 'ABEND AICA')
call check 'admin abend', r['data']~pos('ABEND=AICA') > 0

/* --- persistence across region instances --- */
gw2 = .CicsGateway~new(37097, storeBase'/store', 'CICS')
c3 = .TestClient~new(gw2, 9)
r = c3~call(4608, 'CICS')
r = c3~call(4610, 'TESTF', '', '0002')
call check 'file definition and data persist', r['resp'] = 0 & r['data'] = '0002TWO'
r = c3~call(4610, 'CUST', '', '000003')
call check 'inq1 update persisted', r['resp'] = 0 & r['data']~pos('CAROL NEW') > 0
r = c3~call(4618, 'QAUX', '', '', 1)
call check 'aux ts queue persists', r['resp'] = 0 & r['data'] = 'durable-item'
r = c3~call(4618, 'QMAIN', '', '', 1)
call check 'main ts queue volatile', r['resp'] = 44
r = c3~call(4621, 'TDQ1')
call check 'td queue defined but items volatile', r['resp'] = 23
r = c3~call(4629, '', 'CEMT INQUIRE TRANSACTION(NEXT)')
call check 'transaction definition persists', r['resp'] = 0
r = c3~call(4627, 'M1', 'NAME=PERSIST' || '0A'x)
call check 'map definition persists', r['resp'] = 0 & r['screen']~pos('PERSIST') > 0
r = c3~call(4630, '', 'DELETE FILE(VIAADMIN)')
call check 'ceda delete file definition', r['resp'] = 0
r = c3~call(4610, 'VIAADMIN', '', '01')
call check 'deleted file notopen', r['resp'] = 19

/* --- socket loopback through the runner --- */
call socketTest storeBase, home

say 'CHECKS=' .local~checks 'FAILURES=' .local~fails
if .local~fails = 0 then do
  address system 'rm -rf' storeBase
  say 'ALL PASS' .local~checks
  exit 0
end
say 'FAILED store kept at' storeBase
exit 1

check:
  use arg label, cond
  .local~checks += 1
  if cond <> 1 then do
    .local~fails += 1
    say 'FAIL:' label
  end
  return

socketTest:
  use arg base, homeDir
  hostDir = value('CICS_HOST_DIR', , 'ENVIRONMENT')
  if hostDir = '' then hostDir = homeDir'/workspace/mvs-cics/host'
  rexxPath = value('REXX_PATH', , 'ENVIRONMENT')
  rexxBin = value('CICS_REXX', , 'ENVIRONMENT'); if rexxBin = '' then rexxBin = 'rexx'
  cmd = 'REXX_PATH='rexxPath rexxBin -
        hostDir'/cics-gateway.rex 37175' base'/sockstore CICS 1 >' base'/gateway.log 2>&1 &'
  address system cmd
  sock = .nil
  do attempt = 1 to 50
    sock = .Socket~new('AF_INET', 'SOCK_STREAM', 0)
    if sock~connect(.InetAddress~new('127.0.0.1', 37175)) >= 0 then leave
    sock~close; sock = .nil
    call SysSleep 0.1
  end
  call check 'socket gateway accepts', sock <> .nil
  if sock == .nil then return
  r = sockCall(sock, 4608, .MasWire~char('NAME', 'CICS'))
  call check 'socket connect', r['status'] = 0
  r = sockCall(sock, 4609, .MasWire~char('NAME', 'INQ1'))
  call check 'socket start inq1', r['status'] = 0 & r['data']~pos('ENTER CUSTNO') > 0
  call check 'socket screen', r['screen']~pos('CUSTOMER') > 0
  r = sockCall(sock, 4610, .MasWire~char('NAME', 'CUST') || .MasWire~bytes('KEY', '000001'))
  call check 'socket read cust', r['status'] = 0 & r['data']~pos('ALICE') > 0
  r = sockCall(sock, 19, '')
  sock~close
  return

sockCall:
  use arg sock, op, payload
  frame = .MasWire~encodeFrame(42, op, 0, op, 0, 0, 0, payload)
  .MasSocketIO~writeAll(sock, frame)
  header = .MasSocketIO~readExact(sock, .MasWire~HEADER_LENGTH)
  h = .MasWire~decodeHeader(header)
  body = ''
  if h['payload_length'] > 0 then body = .MasSocketIO~readExact(sock, h['payload_length'])
  out = .directory~new
  out['status'] = h['status']; out['reason'] = h['reason']
  out['data'] = ''; out['screen'] = ''
  do v over .MasWire~decodeValues(body)
    if v~tag = 'DATA' then out['data'] = v~value
    if v~tag = 'SCREEN' then out['screen'] = v~value
  end
  return out

/* --- test program objects (the ooRexx program hook) --- */

::class TestClient
::method init
  expose gw sid req
  use strict arg gwArg, sidArg
  gw = gwArg; sid = sidArg; req = 0
::method call
  expose gw sid req
  use strict arg op, name = '', data = '', key = '', options = 0
  payload = ''
  if name <> '' then payload ||= .MasWire~char('NAME', name)
  payload ||= .MasWire~bytes('DATA', data)
  if key <> '' then payload ||= .MasWire~bytes('KEY', key)
  payload ||= .MasWire~uint32('OPTIONS', options)
  req += 1
  frame = .MasWire~encodeFrame(sid, req, 0, op, 0, 0, 0, payload)
  h = .MasWire~decodeHeader(left(frame, .MasWire~HEADER_LENGTH))
  respFrame = gw~dispatch(h, substr(frame, .MasWire~HEADER_LENGTH + 1))
  rh = .MasWire~decodeHeader(left(respFrame, .MasWire~HEADER_LENGTH))
  out = .directory~new
  out['status'] = rh['status']; out['reason'] = rh['reason']
  out['resp'] = rh['status']; out['resp2'] = rh['reason']
  out['data'] = ''; out['eib'] = ''; out['screen'] = ''
  out['item'] = -1; out['numitems'] = -1; out['key'] = ''
  do v over .MasWire~decodeValues(substr(respFrame, .MasWire~HEADER_LENGTH + 1))
    select
      when v~tag = 'DATA' then out['data'] = v~value
      when v~tag = 'EIB' then out['eib'] = v~asChar
      when v~tag = 'SCREEN' then out['screen'] = v~value
      when v~tag = 'ITEM' then out['item'] = v~asUint32
      when v~tag = 'NUMITEMS' then out['numitems'] = v~asUint32
      when v~tag = 'KEY' then out['key'] = v~value
      otherwise nop
    end
  end
  return out

::class EchoProgram
::method run
  use strict arg task
  task~dataOut = 'ECHO='task~commarea
  task~setResp(0, 0)
  return ''

::class NextProgram
::method run
  use strict arg task
  f = task~fields
  v = ''
  if f~hasIndex('FIELD1') then v = f['FIELD1']
  task~dataOut = 'COMM='task~commarea' FIELD1='v
  task~setResp(0, 0)
  return ''

::class LinkerProgram
::method run
  use strict arg task
  task~write('TESTF', '7777', '7777LINKER')
  linked = task~link('ECHO', 'from-linker')
  task~rollback
  task~dataOut = 'LINKED='linked['data']
  task~setResp(0, 0)
  return ''

::class XctlerProgram
::method run
  use strict arg task
  task~xctl('ECHO', 'via-xctl')
  return ''

::class DictReturnProgram
::method run
  use strict arg task
  d = .directory~new
  d['data'] = 'DICT-RETURN-DATA'; d['resp'] = 0; d['resp2'] = 0
  return d

::class AbenderProgram
::method run
  use strict arg task
  task~write('TESTF', '8888', '8888ABENDER')
  task~abend('AEY9')
  return ''

::class HandlerProgram
::method run
  use strict arg task
  task~dataOut = 'HANDLER-RAN 'task~commarea
  task~setResp(0, 0)
  return ''

::class LabelProgram
::method run
  use strict arg task
  task~handleAbendLabel('OOPS')
  task~abend('ASRA')
  return ''
::method oops
  use strict arg task
  task~dataOut = 'LABEL-RAN 'task~commarea
  return ''

::class FaultProgram
::method run
  use strict arg task
  x = 1 / 0
  return ''

::requires 'CicsGateway.cls'
::requires 'MasWire.cls'
::requires 'socket.cls'
