/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* selftest.rex: checks of the interpreter on this device, each one a line    */
/* PASS or FAIL, and a count at the end.  It asks for no input.  The app      */
/* runs it from the menu; it also runs on any ooRexx (the ADDRESS ANDROID     */
/* checks are then skipped and said so).                                      */
test = .SelfTest~new
onAndroid = .rexxinfo~platform == 'ANDROID'
say 'Self-test on' .rexxinfo~platform', ooRexx' .rexxinfo~version', revision' .rexxinfo~revision

/* the language */
stem.1 = 'one'
stemTail = 1
test~check('compound variable', stem.stemTail == 'one')
numeric digits 50
test~check('50-digit arithmetic', 2**100 == 1267650600228229401496703205376)
numeric digits 9
test~check('string functions', 'Android'~reverse == 'diordnA' & translate('abc') == 'ABC' & word('a b c', 2) == 'b')
test~check('interpret', interpretValue('6 * 7') == 42)
test~check('syntax trap', trapped() == 42)
test~check('recursion 3000 deep', depth(3000) == 3000)
sorted = .array~of(3, 1, 2)~sort
test~check('array sort', sorted~toString(, ',') == '1,2,3')
table = .directory~new
table['k'] = 'v'
test~check('directory', table['k'] == 'v' & table~items == 1)

/* queues: the API server is inside this process */
push 'pushed'
parse pull queued1
test~check('session queue', queued1 == 'pushed')
queueName = rxqueue('create', 'SELFTESTQ')
oldQueue = rxqueue('set', queueName)
queue 'named'
namedItems = queued()
parse pull queued2
call rxqueue 'set', oldQueue
call rxqueue 'delete', queueName
test~check('named queue', namedItems == 1 & queued2 == 'named')

/* semaphores */
/* Linux keeps a named semaphore after its last close, Android does not: a  */
/* name left by an earlier run is opened and reset, so a second run passes. */
eventHandle = SysCreateEventSem('selftest_event')
if eventHandle == '' then do
  eventHandle = SysOpenEventSem('selftest_event')
  if eventHandle == 0 then eventHandle = ''
  else call SysResetEventSem eventHandle
end
test~check('named event semaphore created or opened', eventHandle \== '')
if eventHandle \== '' then do
  test~check('named semaphore refuses a second create', SysCreateEventSem('selftest_event') == '')
  poster = .Poster~new
  poster~start('post', 'selftest_event')
  test~check('another thread posts it by name', SysWaitEventSem(eventHandle, 5000) == 0)
  call SysCloseEventSem eventHandle
end
mutexHandle = SysCreateMutexSem()
test~check('mutex request and release', SysRequestMutexSem(mutexHandle) == 0 & SysReleaseMutexSem(mutexHandle) == 0)
call SysCloseMutexSem mutexHandle

/* threads */
counter = .Counter~new
workers = .array~new
do 8
  workers~append(counter~start('add', 500))
end
do worker over workers
  worker~result
end
test~check('8 threads on a guarded object', counter~total == 4000)
replier = .Replier~new
test~check('reply', replier~early == 'early')

/* files */
tempDir = value('TMPDIR', , 'ENVIRONMENT')
if tempDir == '' then tempDir = '/tmp'
tempFile = tempDir'/selftest.txt'
fileStream = .stream~new(tempFile)
fileStream~open('write replace')
fileStream~lineout('first')
fileStream~lineout('second')
fileStream~close
test~check('file write and read', linein(tempFile) == 'first' & linein(tempFile) == 'second')
call stream tempFile, 'c', 'close'
call SysFileTree tempDir'/selftest*', 'found.', 'FO'
test~check('SysFileTree', found.0 == 1)
test~check('SysFileDelete', SysFileDelete(tempFile) == 0)

/* extension libraries: each is loaded here, so one that is missing fails alone */
test~check('rxmath library', loads('rxmath'))
if loads('rxmath') then test~check('rxcalcsqrt', rxcalcsqrt(16) == 4)
test~check('rxregexp', matches())
test~check('json.cls', jsonText() == '[1,2]')
test~check('rxsock library', loads('rxsock'))
if loads('rxsock') then do
  socket = SockSocket('AF_INET', 'SOCK_STREAM', 0)
  test~check('a TCP socket can be made', socket >= 0)
  if socket >= 0 then call SockClose socket
end
test~check('rxunixsys library', loads('rxunixsys'))

/* commands to the system's shell */
shellLines = .array~new
address system 'echo from the shell' with output using (shellLines)
test~check('ADDRESS SYSTEM with output', shellLines~items == 1 & shellLines[1] == 'from the shell')

/* commands to the app */
if onAndroid then do
  address android 'toast Self-test running'
  test~check('ADDRESS ANDROID toast', rc == 0)
  test~check('ADDRESS ANDROID raises FAILURE for an unknown command', androidRefuses())
end
else say 'SKIP  ADDRESS ANDROID (this is not the Android app)'

say
say 'SELFTEST' test~passed 'passed,' test~failed 'failed'
return test~failed

androidRefuses: procedure
  signal on failure name androidFailed
  address android 'no-such-command'
  return .false
androidFailed:
  say '      (expected) FAILURE rc' rc 'sigl' sigl condition('C') condition('D')
  return .true

interpretValue: procedure
  interpret 'interpretAnswer =' arg(1)
  return interpretAnswer

trapped: procedure
  signal on syntax name trappedHere
  trappedValue = 1 / 0
  return 0
trappedHere:
  return 42

depth: procedure
  if arg(1) <= 1 then return 1
  return 1 + depth(arg(1) - 1)

loads: procedure
  signal on syntax name loadsFailed
  .context~package~loadLibrary(arg(1))
  return .true
loadsFailed:
  return .false

matches: procedure
  signal on syntax name matchesFailed
  .context~package~loadPackage('rxregexp.cls')
  expression = .RegularExpression~new('a+b')
  return expression~match('aaab')
matchesFailed:
  return .false

jsonText: procedure
  signal on syntax name jsonFailed
  .context~package~loadPackage('json.cls')
  return .json~new~toJson(.array~of(1, 2))~space(0)
jsonFailed:
  return ''

::class SelfTest
::attribute passed
::attribute failed
::method init
  expose passed failed
  passed = 0
  failed = 0
::method check
  expose passed failed
  use arg name, ok
  if ok then do
    passed += 1
    say 'PASS ' name
  end
  else do
    failed += 1
    say 'FAIL ' name
  end
::method module_version
  return '0.1-dev3'
::method module_lastChanged
  return '2026-12-30'

::class Poster
::method post
  use arg semaphoreName
  call SysSleep 0.2
  handle = SysOpenEventSem(semaphoreName)
  call SysPostEventSem handle
::method module_version
  return '0.1-dev3'
::method module_lastChanged
  return '2026-12-30'

::class Counter
::attribute total
::method init
  expose total
  total = 0
::method add
  expose total
  use arg times
  do times
    total += 1
  end
::method module_version
  return '0.1-dev3'
::method module_lastChanged
  return '2026-12-30'

::class Replier
::method early
  reply 'early'
  call SysSleep 0.01
::method module_version
  return '0.1-dev3'
::method module_lastChanged
  return '2026-12-30'
