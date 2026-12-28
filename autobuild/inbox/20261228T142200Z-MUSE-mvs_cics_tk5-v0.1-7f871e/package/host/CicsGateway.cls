/* CicsGateway.cls - the CICS personality on the MAS wire.
 *
 * Wire: mvs.alchemy/1 frames (MasWire), CICS range 4608-4630.
 * One TCP connection is one terminal session; the frame session_id
 * keys the session state (unit of work, browse cursors, armed
 * RETURN TRANSID, screen), so distinct session_ids are distinct
 * terminals even on one connection. CONNECT must come first.
 *
 *   4608 CONNECT    NAME=region
 *   4609 START      NAME=transid, DATA=commarea, OPTIONS=0
 *   4610 READ       NAME=file, KEY=key bytes
 *   4611 WRITE      NAME=file, KEY, DATA=record
 *   4612 REWRITE    NAME=file, KEY, DATA=record
 *   4613 DELETE     NAME=file, KEY
 *   4614 STARTBR    NAME=file, KEY=start key (optional)
 *   4615 READNEXT   NAME=file            -> DATA=record, KEY=key
 *   4616 ENDBR      NAME=file
 *   4617 WRITEQTS   NAME=queue, DATA=item, OPTIONS=item (0=append)
 *   4618 READQTS    NAME=queue, OPTIONS=item (0=next in sequence)
 *   4619 DELETEQTS  NAME=queue
 *   4620 WRITEQTD   NAME=queue, DATA=item
 *   4621 READQTD    NAME=queue           (destructive FIFO)
 *   4622 LINK       NAME=program, DATA=commarea
 *   4623 XCTL       NAME=program, DATA=commarea
 *   4624 RETURN     NAME=transid (optional), DATA=commarea,
 *                   OPTIONS bit0=rollback instead of syncpoint
 *   4625 SYNCPOINT
 *   4626 ROLLBACK
 *   4627 SENDMAP    NAME=map, DATA=field k=v lines
 *   4628 RECEIVEMAP DATA=field k=v lines or 1920-byte screen,
 *                   OPTIONS=AID (0 ENTER, 1-12 PF1-PF12, 13 CLEAR),
 *                   NAME=map (optional)
 *   4629 ADMIN      DATA=text (CEMT/CEDA subset, HANDLE ABEND, ABEND)
 *   4630 DEFINE     DATA=text (CEDA DEFINE/DELETE subset)
 *
 * Every response: header status=RESP (DFHRESP), reason=RESP2, and
 * typed values DATA (bytes), RESP (uint32), RESP2 (uint32),
 * EIB (char, k=v lines: EIBTRNID/EIBTASKN/EIBCALEN/EIBRESP/
 * EIBRESP2/EIBFN/EIBAID/EIBDATE/EIBTIME), SCREEN (bytes, the
 * session 24x80 screen, 1920 bytes), plus ITEM/NUMITEMS/KEY where
 * the operation produces them. Refusals are by name in DATA.
 *
 * Architecture: Tom Dyer. Code: Muse.
 */
::class CicsGateway public
::constant OP_CONNECT 4608
::constant OP_START 4609
::constant OP_READ 4610
::constant OP_WRITE 4611
::constant OP_REWRITE 4612
::constant OP_DELETE 4613
::constant OP_STARTBR 4614
::constant OP_READNEXT 4615
::constant OP_ENDBR 4616
::constant OP_WRITEQTS 4617
::constant OP_READQTS 4618
::constant OP_DELETEQTS 4619
::constant OP_WRITEQTD 4620
::constant OP_READQTD 4621
::constant OP_LINK 4622
::constant OP_XCTL 4623
::constant OP_RETURN 4624
::constant OP_SYNCPOINT 4625
::constant OP_ROLLBACK 4626
::constant OP_SENDMAP 4627
::constant OP_RECEIVEMAP 4628
::constant OP_ADMIN 4629
::constant OP_DEFINE 4630

::method init public
  expose port region listener
  use strict arg portArg = 37075, storeRoot = '/tmp/mas-cics', regionName = 'CICS'
  port = portArg
  region = .CicsRegion~new(storeRoot, regionName)
  listener = .nil
::attribute port get
::attribute region get

::method serve public
  /* Serve clients one at a time, forever (or maxClients if given),
     loopback only, like the MQ gateway. A region stays up. */
  expose port listener region
  use strict arg maxClients = 0
  listener = .Socket~new('AF_INET', 'SOCK_STREAM', 0)
  listener~setOption('SO_REUSEADDR', 1)
  addr = .InetAddress~new('127.0.0.1', port)
  if listener~bind(addr) = -1 then raise syntax 88.900 array('CICS_BIND_FAILED:' listener~errno)
  if listener~listen(4) = -1 then raise syntax 88.900 array('CICS_LISTEN_FAILED:' listener~errno)
  say 'CICS GATEWAY region='region~regionName 'port='port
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
  say 'CICS GATEWAY client error:' condition('O')~message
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
    say 'CICS GATEWAY op='h['operation'] 'req='h['request_id'] 'plen='h['payload_length']
    .MasSocketIO~writeAll(socket, response)
    if h['operation'] = .MasWire~OP_DISCONNECT then leave
  end

::method _char private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return ''
  if v~type = .MasWire~TYPE_CHAR then return v~asChar~strip
  return v~value~strip

::method _bytes private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return ''
  if v~type = .MasWire~TYPE_CHAR then return v~asChar
  return v~value

::method _u32 private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return 0
  return v~asUint32

::method _screenWire private
  /* 24 rows, trailing blanks trimmed, LF joined: fits guest reply
     buffer (full 1920 + EIB + DATA would exceed it). Pad rows to 80
     to reconstruct. */
  use strict arg scr
  out = ''
  do r = 0 to 23
    row = substr(scr, r*80+1, 80)~strip('T')
    if r > 0 then out ||= '0A'x
    out ||= row
  end
  return out~strip('T', '0A'x)

::method dispatch public
  expose region
  use strict arg h, payload
  op = h['operation']
  sid = h['session_id']
  vals = .array~new
  if payload <> '' then vals = .MasWire~decodeValues(payload)
  name = self~_char(vals, 'NAME')
  data = self~_bytes(vals, 'DATA')
  key = self~_bytes(vals, 'KEY')
  options = self~_u32(vals, 'OPTIONS')
  out = .nil
  signal on syntax name dispatchTrap
  select
    when op = .MasWire~OP_HELLO then do
      op = .MasWire~OP_ACCEPT
      out = .directory~new
      out['resp'] = 0; out['resp2'] = 0
      out['data'] = 'REGION='region~regionName' CICS=ALCHEMY/1'
      out['hello'] = 1
    end
    when op = .MasWire~OP_PING then do
      out = .directory~new
      out['resp'] = 0; out['resp2'] = 0
      out['data'] = self~_bytes(vals, 'ECHO')
    end
    when op = .MasWire~OP_DISCONNECT then
      out = region~disconnect(sid)
    when op = self~OP_CONNECT then
      out = region~connect(sid, name)
    when op < 4608 | op > 4630 then do
      out = .directory~new
      out['resp'] = 16; out['resp2'] = 1
      out['data'] = 'REFUSED UNKNOWN_OPERATION_'op
    end
    when \region~isConnected(sid) then do
      out = .directory~new
      out['resp'] = 16; out['resp2'] = 99
      out['data'] = 'REFUSED NOT_CONNECTED CONNECT_FIRST'
    end
    when op = self~OP_START then out = region~start(sid, name, data, options)
    when op = self~OP_READ then out = region~fileRead(sid, name, key)
    when op = self~OP_WRITE then out = region~fileWrite(sid, name, key, data)
    when op = self~OP_REWRITE then out = region~fileRewrite(sid, name, key, data)
    when op = self~OP_DELETE then out = region~fileDelete(sid, name, key)
    when op = self~OP_STARTBR then out = region~startBrowse(sid, name, key)
    when op = self~OP_READNEXT then out = region~readNext(sid, name)
    when op = self~OP_ENDBR then out = region~endBrowse(sid, name)
    when op = self~OP_WRITEQTS then out = region~writeqts(sid, name, data, options)
    when op = self~OP_READQTS then out = region~readqts(sid, name, options)
    when op = self~OP_DELETEQTS then out = region~deleteqts(sid, name)
    when op = self~OP_WRITEQTD then out = region~writeqtd(sid, name, data)
    when op = self~OP_READQTD then out = region~readqtd(sid, name)
    when op = self~OP_LINK then out = region~link(sid, name, data)
    when op = self~OP_XCTL then out = region~xctl(sid, name, data)
    when op = self~OP_RETURN then out = region~returnTransid(sid, name, data, options)
    when op = self~OP_SYNCPOINT then out = region~syncpoint(sid)
    when op = self~OP_ROLLBACK then out = region~rollback(sid)
    when op = self~OP_SENDMAP then out = region~sendMap(sid, name, data)
    when op = self~OP_RECEIVEMAP then out = region~receiveMap(sid, data, options, name)
    when op = self~OP_ADMIN then out = region~admin(sid, data)
    when op = self~OP_DEFINE then out = region~define(sid, data)
    otherwise do
      out = .directory~new
      out['resp'] = 16; out['resp2'] = 1
      out['data'] = 'REFUSED UNKNOWN_OPERATION_'op
    end
  end
  signal off syntax
  signal encodeIt
  dispatchTrap:
  cond = condition('O')
  signal off syntax
  out = .directory~new
  out['resp'] = 17; out['resp2'] = 99
  out['data'] = 'REFUSED INTERNAL 'cond~code' 'cond~message
  encodeIt:
  body = .MasWire~bytes('DATA', out['data']) || -
         .MasWire~uint32('RESP', out['resp']) || -
         .MasWire~uint32('RESP2', out['resp2']) || -
         .MasWire~char('EIB', region~eib(sid, h['operation'])) || -
         .MasWire~bytes('SCREEN', self~_screenWire(region~screen(sid)))
  if out~hasIndex('item') then body ||= .MasWire~uint32('ITEM', out['item'])
  if out~hasIndex('numitems') then body ||= .MasWire~uint32('NUMITEMS', out['numitems'])
  if out~hasIndex('key') then body ||= .MasWire~bytes('KEY', out['key'])
  if out~hasIndex('hello') then
    body ||= .MasWire~uint32('MAX_FRAME', .MasWire~MAX_FRAME) || -
             .MasWire~uint32('GUEST_CCSID', 37)
  return .MasWire~encodeFrame(sid, h['request_id'], 0, op, 0, -
           out['resp'], out['resp2'], body)

::requires 'MasWire.cls'
::requires 'CicsRegion.cls'
::requires 'socket.cls'
