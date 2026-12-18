#!/usr/bin/env rexx
/* Hercules resident ooRexx agent -- live qualification cut.
 * This script runs inside Hercules' integrated Rexx environment.
 * The host publishes *.req atomically and this agent responds with *.rsp.
 * Native evidence is retained in requestDir/agent-native.log; host-side
 * structured acceptance evidence is emitted through ooRexx Logging v0.7.
 */
call RxFuncAdd 'SysLoadFuncs', 'rexxutil', 'SysLoadFuncs'
call SysLoadFuncs

parse arg requestDir
if requestDir = '' then requestDir = value('HERCULES_SERVICES_REQUEST_DIR',, 'ENVIRONMENT')
if requestDir = '' then do
  say 'HerculesResidentAgent: request directory is required'
  exit 78
end

ready = requestDir || '/agent.ready'
stopFile = requestDir || '/STOP'
nativeLog = requestDir || '/agent-native.log'
call stream ready, 'C', 'CLOSE'
call SysFileDelete ready
call stream stopFile, 'C', 'CLOSE'
call SysFileDelete stopFile
call nativeEvent 'AGENT_START', '', '', 'requestDir=' || requestDir
call lineout ready, 'READY ' || date('S') || 'T' || time('L')
call lineout ready
say 'HerculesResidentAgent: READY requestDir='requestDir

do forever
  if stream(stopFile, 'C', 'QUERY EXISTS') \= '' then do
    call nativeEvent 'AGENT_STOP', '', '', 'stop sentinel observed'
    call SysFileDelete ready
    call SysFileDelete stopFile
    say 'HerculesResidentAgent: STOPPED requestDir='requestDir
    exit 0
  end

  requests. = ''
  call SysFileTree requestDir || '/*.req', 'requests.', 'FO'
  do i = 1 to requests.0
    req = requests.i
    command = linein(req)
    call stream req, 'C', 'CLOSE'
    base = req~left(req~length - 4)
    requestId = base~substr(requestDir~length + 2)
    rspTmp = base || '.rsp.tmp'
    rsp = base || '.rsp'

    call nativeEvent 'AGENT_REQUEST_RECEIVED', requestId, command, ''
    response. = ''
    call nativeEvent 'HERCULES_COMMAND_BEGIN', requestId, command, ''
    nativeRc = AWSCMD(command, 'response', 'SYSTEM')
    responseCount = 0
    if symbol('response.0') = 'VAR' then responseCount = response.0
    call nativeEvent 'HERCULES_COMMAND_RESULT', requestId, command, 'rc=' || nativeRc || ';lines=' || responseCount

    call lineout rspTmp, 'RC=' || nativeRc
    if symbol('response.0') = 'VAR' then do j = 1 to response.0
      call lineout rspTmp, response.j
    end
    call lineout rspTmp
    call SysFileMove rspTmp, rsp
    call SysFileDelete req
    call nativeEvent 'AGENT_RESPONSE_SENT', requestId, command, 'rc=' || nativeRc
  end
  call SysSleep 0.05
end

nativeEvent: procedure expose nativeLog
  use strict arg phase, requestId, command, details
  stamp = date('S') || 'T' || time('L')
  line = stamp || '|phase=' || phase || '|request_id=' || requestId || '|command=' || command || '|details=' || details
  call lineout nativeLog, line
  call lineout nativeLog
  return
