/* MqGateway.cls - the MQ personality on the MAS wire.
 *
 * MVS never had a queue manager. This gives it the shape of one, the way
 * a latest MVS (z/OS) machine presents IBM MQ: MQCONN/MQOPEN/MQPUT/
 * MQGET/MQCLOSE/MQDISC, completion and reason codes (2033 no message
 * available, 2085 unknown object name, 2018 hconn error, 2019 hobj
 * error), and MQSC-shaped administration (DEFINE QLOCAL, DISPLAY
 * QUEUE, DELETE QLOCAL, DISPLAY QMGR).
 *
 * No queue manager is manufactured: messages live in Queue Fabric
 * (MasQueueFabricProvider over ObjectQueueManager), durable under the
 * store root. The same queues are therefore reachable from the other
 * side - an AlchemyOS4 MQ personality, or any ooRexx program - which is
 * the point: an emulated S/370 talking to an emulated OS/400 via QF.
 *
 * Wire: mvs.alchemy/1 frames (MasWire), MAS/MQ range 1000-10FF.
 * Existing ChatGPT ops 4096-4100 (QOPEN/QPUT/QGET/QDEPTH/QCLOSE) keep
 * working, now durable. MQ ops:
 *   4112 MQCONN   NAME=qmgr            -> HANDLE hconn
 *   4113 MQOPEN   HANDLE, NAME, OPTIONS-> HANDLE hobj
 *   4114 MQPUT    HANDLE, DATA         -> DEPTH
 *   4115 MQGET    HANDLE, WAIT(ms), OPTIONS(bit0=browse) -> DATA
 *   4116 MQCLOSE  HANDLE
 *   4117 MQDISC   HANDLE
 *   4118 DEFINE   NAME, MAXDEPTH       -> CREATED(0/1)
 *   4119 DELETE   NAME
 *   4120 DISPLAY  NAME                 -> DEPTH, MAXDEPTH, EXISTS
 *   4121 DISPLAYQMGR                   -> NAME, QUEUES(count)
 * Header status = MQCC (0 ok, 1 warning, 2 failed), reason = MQRC.
 * Refusals are by name: unknown op, bad handle, unknown queue on
 * MQOPEN with MQOO_FAIL_IF_QUIESCING-style strictness is NOT assumed;
 * MQOPEN of an undefined queue is 2085, as on the real thing. Queues
 * come into existence by DEFINE, not by opening them.
 *
 * Architecture: Tom Dyer. Code: Muse.
 */
::class MqGateway public
::constant OP_MQCONN 4112
::constant OP_MQOPEN 4113
::constant OP_MQPUT 4114
::constant OP_MQGET 4115
::constant OP_MQCLOSE 4116
::constant OP_MQDISC 4117
::constant OP_DEFINE 4118
::constant OP_DELETE 4119
::constant OP_DISPLAY 4120
::constant OP_DISPLAYQMGR 4121

::method init public
  expose port provider qmgrName listener nextHandle handles
  use strict arg portArg = 37075, storeRoot = '/tmp/mas-mq', qmgrNameArg = 'ALCH'
  port = portArg; qmgrName = qmgrNameArg
  provider = .MasQueueFabricProvider~new(storeRoot)
  listener = .nil; nextHandle = 0; handles = .directory~new
::attribute port get
::attribute provider get
::attribute qmgrName get

::method serve public
  /* Serve clients one at a time, forever (or maxClients if given).
     The old gateway served once; a queue manager stays up. */
  expose port listener
  use strict arg maxClients = 0
  listener = .Socket~new('AF_INET', 'SOCK_STREAM', 0)
  listener~setOption('SO_REUSEADDR', 1)
  addr = .InetAddress~new('127.0.0.1', port)
  if listener~bind(addr) = -1 then raise syntax 88.900 array('MQ_BIND_FAILED:' listener~errno)
  if listener~listen(4) = -1 then raise syntax 88.900 array('MQ_LISTEN_FAILED:' listener~errno)
  say 'MQ GATEWAY qmgr='self~qmgrName 'port='port
  served = 0
  do forever
    client = listener~accept
    if client == .nil then leave
    self~serveOne(client)
    served += 1
    if maxClients > 0 & served >= maxClients then leave
  end
  listener~close
  return served

::method serveOne private
  use strict arg client
  signal on syntax name clientError
  self~serveClient(client)
  signal off syntax
  client~close
  return
  clientError:
  say 'MQ GATEWAY client error:' condition('O')~message
  client~close
  return

::method serveClient private
  use strict arg socket
  do forever
    header = .MasSocketIO~readExact(socket, .MasWire~HEADER_LENGTH)
    if header == .nil then leave
    h = .MasWire~decodeHeader(header)
    payload = ''
    if h['payload_length'] > 0 then do
      payload = .MasSocketIO~readExact(socket, h['payload_length'])
      if payload == .nil then leave
    end
    response = self~dispatch(h, payload)
    say 'MQ GATEWAY op='h['operation'] 'req='h['request_id'] 'plen='h['payload_length']
    .MasSocketIO~writeAll(socket, response)
    if h['operation'] = .MasWire~OP_DISCONNECT then leave
  end

::method _newHandle private
  expose nextHandle handles
  use strict arg kind, value
  nextHandle += 1
  handles[nextHandle] = .array~of(kind, value)
  return nextHandle

::method _handle private
  expose handles
  use strict arg id, kind
  if \handles~hasIndex(id) then return .nil
  if handles[id][1] <> kind then return .nil
  return handles[id][2]

::method _char private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return ''
  return v~asChar~strip

::method _bytes private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return ''
  return v~value

::method _u32 private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return 0
  return v~asUint32

::method dispatch public
  expose provider qmgrName handles
  use strict arg h, payload
  op = h['operation']
  status = 0; reason = 0; out = ''
  vals = .array~new
  if payload <> '' then vals = .MasWire~decodeValues(payload)
  select
    when op = .MasWire~OP_HELLO then do
      op = .MasWire~OP_ACCEPT
      out = .MasWire~uint32('MAX_FRAME', .MasWire~MAX_FRAME) || .MasWire~uint32('GUEST_CCSID', 37)
    end
    when op = .MasWire~OP_PING then
      out = .MasWire~bytes('ECHO', self~_bytes(vals, 'ECHO'))
    when op = .MasWire~OP_DISCONNECT then nop
    /* ChatGPT's original queue ops, now durable via Queue Fabric */
    when op = .MasWire~OP_QOPEN then do
      name = self~_char(vals, 'NAME')
      provider~define(name)
      out = .MasWire~handle('HANDLE', self~_newHandle('QUEUE', name))
    end
    when op = .MasWire~OP_QPUT then do
      q = self~_handle(self~_u32(vals, 'HANDLE'), 'QUEUE')
      if q == .nil then do; status = 2; reason = 2019; end
      else out = .MasWire~uint32('DEPTH', provider~put(q, self~_bytes(vals, 'DATA')))
    end
    when op = .MasWire~OP_QGET then do
      q = self~_handle(self~_u32(vals, 'HANDLE'), 'QUEUE')
      if q == .nil then do; status = 2; reason = 2019; end
      else do
        b = provider~get(q)
        if b == .nil then b = ''
        out = .MasWire~bytes('DATA', b)
      end
    end
    when op = .MasWire~OP_QDEPTH then do
      q = self~_handle(self~_u32(vals, 'HANDLE'), 'QUEUE')
      if q == .nil then do; status = 2; reason = 2019; end
      else out = .MasWire~uint32('DEPTH', provider~depth(q))
    end
    when op = .MasWire~OP_QCLOSE then do
      id = self~_u32(vals, 'HANDLE')
      if handles~hasIndex(id) then handles~remove(id)
    end
    /* MQ personality */
    when op = self~OP_MQCONN then do
      name = self~_char(vals, 'NAME')
      if name <> '' & name~translate <> qmgrName~translate then do
        status = 2; reason = 2058 /* MQRC_Q_MGR_NAME_ERROR */
      end
      else out = .MasWire~handle('HANDLE', self~_newHandle('HCONN', qmgrName))
    end
    when op = self~OP_MQOPEN then do
      hc = self~_handle(self~_u32(vals, 'HANDLE'), 'HCONN')
      name = self~_char(vals, 'NAME')
      if hc == .nil then do; status = 2; reason = 2018; end
      else if \provider~exists(name) then do; status = 2; reason = 2085; end
      else out = .MasWire~handle('HANDLE', self~_newHandle('HOBJ', name))
    end
    when op = self~OP_MQPUT then do
      q = self~_handle(self~_u32(vals, 'HANDLE'), 'HOBJ')
      if q == .nil then do; status = 2; reason = 2019; end
      else out = .MasWire~uint32('DEPTH', provider~put(q, self~_bytes(vals, 'DATA')))
    end
    when op = self~OP_MQGET then do
      q = self~_handle(self~_u32(vals, 'HANDLE'), 'HOBJ')
      if q == .nil then do; status = 2; reason = 2019; end
      else do
        waitMs = self~_u32(vals, 'WAIT')
        browse = self~_u32(vals, 'OPTIONS') // 2
        b = .nil; waited = 0
        do forever
          if browse = 1 then b = provider~browse(q)
          else b = provider~get(q)
          if b <> .nil then leave
          if waited >= waitMs then leave
          call SysSleep 0.05
          waited += 50
        end
        if b == .nil then do; status = 2; reason = 2033; out = .MasWire~bytes('DATA', ''); end
        else out = .MasWire~bytes('DATA', b)
      end
    end
    when op = self~OP_MQCLOSE | op = self~OP_MQDISC then do
      id = self~_u32(vals, 'HANDLE')
      if handles~hasIndex(id) then handles~remove(id)
      else do; status = 2; reason = 2019; end
    end
    when op = self~OP_DEFINE then do
      created = provider~define(self~_char(vals, 'NAME'), self~_u32(vals, 'MAXDEPTH'))
      out = .MasWire~uint32('CREATED', created)
    end
    when op = self~OP_DELETE then do
      if \provider~delete(self~_char(vals, 'NAME')) then do; status = 2; reason = 2085; end
    end
    when op = self~OP_DISPLAY then do
      name = self~_char(vals, 'NAME')
      if \provider~exists(name) then do; status = 2; reason = 2085; end
      else out = .MasWire~uint32('DEPTH', provider~depth(name)) || -
            .MasWire~uint32('MAXDEPTH', provider~maxDepth(name)) || -
            .MasWire~uint32('EXISTS', 1)
    end
    when op = self~OP_DISPLAYQMGR then
      out = .MasWire~char('NAME', qmgrName) || .MasWire~uint32('QUEUES', provider~list~items)
    otherwise do
      status = 2; reason = 2008 /* MQRC_UNKNOWN_OBJECT_NAME is 2085; 2008 = MQRC_NOT_OPEN_FOR_INPUT... use 2085 below */
      reason = 2085
      out = .MasWire~char('REFUSED', 'UNKNOWN_OPERATION_'op)
    end
  end
  return .MasWire~encodeFrame(h['session_id'], h['request_id'], 0, op, 0, status, reason, out)

::requires 'MasWire.cls'
::requires 'MasQueueFabricProvider.cls'
::requires 'socket.cls'
