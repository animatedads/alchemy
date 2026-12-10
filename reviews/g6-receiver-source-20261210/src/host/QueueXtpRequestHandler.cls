/* QueueXtpRequestHandler.cls: one Queue Fabric request over XTP, answered in this process.
 *
 * Architecture: Tom Dyer.
 * Coding: ChatGPT (qf-xtp-handler.rex, candidate3); Claude (Opus 5.5) (G5.3/G5.4 services, and this
 * class, 9 Dec 2026).
 *
 * This is host/qf-xtp-handler.rex as a class, so the session service can call it in its own process.
 * Before, qf-xtp-rpc forked a new program for every request (on an MI: /boot/qf-xtp-handler, then a
 * fresh rexx that loaded FAST crypto and every Queue Fabric class) and passed the request in a file.
 * The checks, the answers and the order of the checks are unchanged.  Two shell commands that the
 * registration snapshot used (mkdir, mv) are SysMkDir and SysFileMove.
 *
 * Peer manifest rows:
 *   SOURCE_MANAGER|PRINCIPAL|KEY_ID|KEY_HEX|CARRIER|ALLOWED_SOURCE|RECEIVER_CHANNEL|DEST_QUEUE|SECURITY_DOMAIN
 * handle(frame, carrier, source): carrier is the listener's ('l2', 'raw36'); source is the session's
 * peer address as libxtp reports it (a lowercase MAC on L2, the IPv4 address on raw36).
 */
::class QueueXtpRequestHandler public
::attribute managerName get
::method init
  expose managerName root manifest admin mgr codec fab
  use strict arg managerName, root, manifest, admin = 'admin'
  mgr = .nil; codec = .nil; fab = .nil
  if managerName = '' | root = '' | manifest = '' then raise syntax 88.900 array('QueueXtpRequestHandler needs manager name, root and peer manifest')

/* The receiver's Queue Fabric manager, once the first delivery has opened it (.nil before); for observation. */
::method manager
  expose mgr
  return mgr

/* The reply bytes for one request frame.  Never raises: a failure is an answer. */
::method handle
  expose managerName root manifest admin
  use strict arg frame, actualCarrier, actualSource
  actualCarrier = actualCarrier~lower; actualSource = actualSource~lower
  signal on syntax name crashed
  peek = .QueueXTPWire~parse(frame)
  if peek == .nil then return self~plainFailure('XTP_FRAME_INVALID')
  if peek['kind'] <> 'REQ' then return self~plainFailure('XTP_REQUEST_EXPECTED')
  peer = self~peerFor(peek)
  if peer == .nil then return self~plainFailure('PEER_NOT_TRUSTED')
  if actualCarrier <> peer['carrier'] then return self~failure(peek, peer, 'CARRIER_MISMATCH', actualCarrier)
  if actualSource <> peer['allowed_source'] then return self~failure(peek, peer, 'SOURCE_BINDING_MISMATCH', actualSource)
  if peek['destination_manager'] <> managerName then return self~failure(peek, peer, 'DESTINATION_MANAGER_MISMATCH', peek['destination_manager'])
  if peek['receiver_channel'] <> peer['receiver_channel'] then return self~failure(peek, peer, 'RECEIVER_CHANNEL_MISMATCH', peek['receiver_channel'])
  opened = .QueueXTPWire~open(peer['key_hex'], frame, 'REQ')
  if \opened~ok then return self~failure(peek, peer, opened~code, opened~detail)
  plain = opened~value['plaintext']
  command = .QueueRecordCodec~decode(plain)
  if command == .nil then return self~failure(peek, peer, 'TRANSPORT_COMMAND_INVALID', '')
  if command~items < 2 then return self~failure(peek, peer, 'TRANSPORT_COMMAND_INVALID', '')
  if command[2] <> .QueueXTPTransportBuild~PROTOCOL then return self~failure(peek, peer, 'TRANSPORT_COMMAND_INVALID', '')
  if command[1] = 'PROBE' then
    return self~response(peek, peer, .QueueRecordCodec~encode('HEALTH', .array~of(.QueueXTPTransportBuild~PROTOCOL, 'OK', .QueueClock~timestamp)))
  if .GridServices~handles(command[1]) then
    /* G5.4: Storage Fabric, Memory Fabric and NewShell services, by service address */
    return self~response(peek, peer, .GridServices~handle(command, peer))
  if command[1] = 'JOB-POLL' then return self~jobPoll(peek, peer)
  if command[1] <> 'DELIVER' | command~items <> 3 then return self~failure(peek, peer, 'DELIVERY_INVALID', '')
  return self~deliver(peek, peer, command, actualSource, actualCarrier)
crashed:
  /* an error in a service must not end the server; the peer gets an answer and the log the reason */
  co = condition('O'); why = ''
  if co \== .nil then why = co['CODE'] co['MESSAGE']
  call lineout 'STDERR', 'QF XTP HANDLER ERROR' why
  if var('peer') & var('peek') then if peer \== .nil then return self~failure(peek, peer, 'HANDLER_ERROR', why~left(120))
  return self~plainFailure('HANDLER_ERROR')

::method peerFor private
  expose manifest
  use strict arg peek
  f = .stream~new(manifest)
  if f~open('read') <> 'READY:' then return .nil
  peer = .nil
  do while f~lines > 0
    line = f~linein~strip
    if line = '' | line~left(1) = '#' then iterate
    parse var line sourceManager '|' principal '|' keyId '|' keyHex '|' carrier '|' allowedSource '|' receiverChannel '|' destQueue '|' securityDomain
    sourceManager = sourceManager~strip; principal = principal~strip; keyId = keyId~strip
    if sourceManager = peek['source_manager'] & principal = peek['principal'] & keyId = peek['key_id'] then do
      p = .Directory~new; p['source_manager'] = sourceManager; p['principal'] = principal; p['key_id'] = keyId; p['key_hex'] = keyHex~strip~lower
      p['carrier'] = carrier~strip~lower; p['allowed_source'] = allowedSource~strip~lower; p['receiver_channel'] = receiverChannel~strip
      p['dest_queue'] = destQueue~strip; p['security_domain'] = securityDomain~strip
      peer = p; leave
    end
  end
  f~close
  return peer

::method jobPoll private
  /* G5.3: an MI asks its MU for a job over Level 2.  The MI is named by the authenticated peer row
     (GRID.MN.<node>), never by anything in the request. */
  use strict arg peek, peer
  jobDir = value('QF_XTP_GRID_JOB_DIR', , 'ENVIRONMENT')
  if jobDir = '' then return self~response(peek, peer, .QueueRecordCodec~encode('JOB', .array~of(.QueueXTPTransportBuild~PROTOCOL, '0', 'JOB_SERVICE_ABSENT')))
  parse value peer['source_manager'] with 'GRID.MN.' pollNode
  if pollNode = '' then return self~failure(peek, peer, 'JOB_POLL_NOT_AN_MI', peer['source_manager'])
  got = .GridJobStore~new(jobDir)~lease(pollNode)
  if got == .nil then return self~response(peek, peer, .QueueRecordCodec~encode('JOB', .array~of(.QueueXTPTransportBuild~PROTOCOL, '0', 'NONE')))
  /* the JOB record's fields are sent flat (encoding them again would double their size) */
  row = .QueueRecordCodec~decode(got['record'])
  fields = .array~of(.QueueXTPTransportBuild~PROTOCOL, '1', got['token'], got['lease'], got['attempt'])
  do i = 2 to row~items; fields~append(row[i]); end
  return self~response(peek, peer, .QueueRecordCodec~encode('JOB', fields))

::method deliver private
  expose managerName root admin mgr codec fab
  use strict arg peek, peer, command, actualSource, actualCarrier
  /* The manager registers the transmission-envelope type with the codec, so it must exist before
     the envelope is decoded.  G6 Q2: one manager and one channel fabric for the receiver's life, opened on
     the first delivery (ChatGPT, REQ-00009493).  A fresh manager per request, as when each request was a new
     process, replayed the whole journal on every delivery, so each one took longer than the last.  This
     process is the root's only user. */
  /* G6 S1, stopgap for hazard H7 (Tom Dyer's ruling, 10 Dec 2026), until Queue Fabric retires transfer receipts:
     QF_XTP_RECEIPT_RENEW (0, the default, is off) is the number of receipts after which the handler opens a fresh
     manager on the same root.  The root is never deleted, and the manager is only renewed with its destination
     queues empty (this handler is their only reader).  What is lost is what a process restart loses today: the
     in-memory receipts, so a transfer sent again after the renewal is accepted as new.  A registration is then
     written twice; a job result found already complete is kept as LATE (GridJobStore). */
  if mgr \== .nil then do
    renewAt = value('QF_XTP_RECEIPT_RENEW', , 'ENVIRONMENT')
    if datatype(renewAt, 'W') then if renewAt > 0 then do
      held = mgr~trafficStatistics['TRANSFER_RECEIPTS']
      if held >= renewAt then do
        busy = 0
        d = mgr~depth(peer['dest_queue'], admin)
        if d~ok then busy = d~value['total']
        else busy = -1
        if busy = 0 then do
          call lineout 'STDERR', 'QF XTP HANDLER RENEW receipts='held 'limit='renewAt '(G6 S1, hazard H7)'
          mgr = .nil; fab = .nil; codec = .nil
        end
        else call lineout 'STDERR', 'QF XTP HANDLER RENEW DEFERRED receipts='held 'queue='peer['dest_queue'] 'depth='busy
      end
    end
  end
  if mgr == .nil then do
    codec = .QueueGraphPayloadCodec~new
    /* G6 S1: QF_XTP_RECEIVER_RECEIPTS > 0 runs the receiver in Queue Fabric's MI mode with that receipt capacity
       (ChatGPT REQ-00009493: "provision nonzero receiver capacity"): no traffic.log, 64 events / 32 KiB of traffic
       in memory, receipt identities up to 256 bytes.  The capacity fails closed when full, so QF_XTP_RECEIPT_RENEW
       must be lower.  MI mode refuses a root that already holds a traffic.log (an archive that needs an approved
       migration), so it is given a root of its own and the old one is left as it is.  Unset or 0: legacy mode. */
    cap = value('QF_XTP_RECEIVER_RECEIPTS', , 'ENVIRONMENT')
    if datatype(cap, 'W') then if cap > 0 then do
      policy = .QueueMiRetentionPolicy~new('STANDALONE', 64, 32768, cap, 256)
      mgr = .ObjectQueueManager~new(root, codec, admin, .nil, .nil, 'STRICT', .nil, policy)
    end
    if mgr == .nil then mgr = .ObjectQueueManager~new(root, codec, admin)
    fab = .QueueChannelFabric~new(managerName, mgr, .QueueInProcessTransport~new, admin)
  end
  signal on syntax name decodeFailed
  envelope = codec~decode(command[3])
  signal off syntax
  if mgr~queue(peer['dest_queue']) == .nil then do
    cr = mgr~createQueue(peer['dest_queue'], 'TEMPORARY', peer['security_domain'], 64, admin)
    if \cr~ok then return self~failure(peek, peer, cr~code, cr~detail)
    gr = mgr~grant(peer['dest_queue'], peer['principal'], .QueueAccess~PUT, admin)
    if \gr~ok then return self~failure(peek, peer, gr~code, gr~detail)
  end
  rr = fab~defineReceiverChannel(peer['receiver_channel'], peer['source_manager'], peer['principal'], 'TEMPORARY', admin)
  if \rr~ok & rr~code <> 'RECEIVER_CHANNEL_EXISTS' then return self~failure(peek, peer, rr~code, rr~detail)
  ignore = fab~startReceiverChannel(peer['receiver_channel'], admin)
  receive = fab~receiveEnvelope(envelope, peer['receiver_channel'], peer['principal'])
  if receive~ok then call updateGridRegistration envelope, peer, actualSource, actualCarrier
  if receive~ok then call recordJobResult envelope, peer, receive~value
  /* G6 Q2: this handler is the destination queue's only reader; it has taken what it needs from the envelope
     (registration snapshot, job result), so it takes the package off the queue.  With one manager for the
     receiver's life the TEMPORARY queue is no longer emptied by a fresh manager per request, and would fill at
     its depth of 64.  A duplicate (a RESULT lost and the transfer sent again) put nothing new. */
  if receive~ok then do
    dup = .false
    if receive~value <> .nil then if receive~value~hasMethod('DUPLICATE') then dup = receive~value~duplicate
    if \dup then do
      taken = mgr~get(peer['dest_queue'], admin)
      if \taken~ok then call lineout 'STDERR', 'QF XTP HANDLER QUEUE GET' taken~code taken~detail
    end
  end
  okText = '0'; if receive~ok then okText = '1'
  transferId = ''; packageId = ''; queueName = ''; acceptedAt = ''; receiptSource = ''; duplicateText = '0'
  receipt = receive~value
  if receipt <> .nil then do
    if receipt~hasMethod('TRANSFERID') then transferId = receipt~transferId
    if receipt~hasMethod('PACKAGEID') then packageId = receipt~packageId
    if receipt~hasMethod('QUEUENAME') then queueName = receipt~queueName
    if receipt~hasMethod('ACCEPTEDAT') then acceptedAt = receipt~acceptedAt
    if receipt~hasMethod('SOURCEMANAGER') then receiptSource = receipt~sourceManager
    if receipt~hasMethod('DUPLICATE') then if receipt~duplicate then duplicateText = '1'
  end
  return self~response(peek, peer, .QueueRecordCodec~encode('RESULT', .array~of(.QueueXTPTransportBuild~PROTOCOL, okText, receive~code, receive~detail, transferId, packageId, queueName, acceptedAt, receiptSource, duplicateText)))
decodeFailed:
  return self~failure(peek, peer, 'ENVELOPE_DECODE_FAILED', '')

::method response private
  expose managerName
  use strict arg h, p, plaintext
  return .QueueXTPWire~response(p['key_hex'], h['correlation'], managerName, h['source_manager'], h['receiver_channel'], h['principal'], h['key_id'], h['nonce'], plaintext)

::method failure private
  use strict arg h, p, code, detail
  return self~response(h, p, .QueueRecordCodec~encode('RESULT', .array~of(.QueueXTPTransportBuild~PROTOCOL, '0', code, detail, '', '', '', '', '', '0')))

/* Before a peer key is known no authenticated Queue Fabric response can be made. */
::method plainFailure private
  use strict arg code
  return 'UNAUTHENTICATED:'||code

::routine updateGridRegistration
  use arg env, p, observedSource, observedCarrier
  gridId = value('QF_XTP_GRID_ID', , 'ENVIRONMENT')
  muId = value('QF_XTP_GRID_MU_ID', , 'ENVIRONMENT')
  snapshotDir = value('QF_XTP_GRID_SNAPSHOT_DIR', , 'ENVIRONMENT')
  if gridId = '' | muId = '' | snapshotDir = '' then return
  payload = env~payload
  if payload == .nil then return
  if \payload~isA(.Directory) then return
  if payload['schema'] <> 'rexxos.grid.registration.message/0.1' then return
  reg = .RexxOSGridRegistration~new(gridId, muId)
  obs = .Directory~new; obs['transport'] = 'queue.transport/2-over-xtp'; obs['xtp_carrier'] = observedCarrier; obs['observed_source'] = observedSource
  obs['queue_fabric_manager'] = p['source_manager']; obs['observed_state'] = 'REACHABLE'
  registered = reg~registerProfileData(payload['profile'], p['source_manager'], obs)
  if registered['state'] <> 'REGISTERED' then return
  /* was: address system "mkdir -p" and "mv" */
  call SysMkDir snapshotDir
  nodePath = snapshotDir||'/'||payload['node_id']||'.json'
  tmp = nodePath||'.tmp'; out = .stream~new(tmp); out~open('write replace'); out~charout(.json~toJson(registered)); out~close
  call SysFileMove tmp, nodePath
  return

::routine recordJobResult
  /* G5.3: an MI returns a job's result as a Queue Fabric message; the transfer receipt is the job's receipt. */
  use arg env, p, rcpt
  jobDir = value('QF_XTP_GRID_JOB_DIR', , 'ENVIRONMENT')
  if jobDir = '' then return
  payload = env~payload
  if payload == .nil then return
  if \payload~isA(.Directory) then return
  if payload['schema'] <> .GridJobStore~SCHEMA_RESULT then return
  parse value p['source_manager'] with 'GRID.MN.' resultNode
  if resultNode = '' then return
  tid = ''; acc = ''
  if rcpt <> .nil then do
    if rcpt~hasMethod('TRANSFERID') then tid = rcpt~transferId
    if rcpt~hasMethod('ACCEPTEDAT') then acc = rcpt~acceptedAt
  end
  jobState = .GridJobStore~new(jobDir)~complete(payload, resultNode, tid, acc)
  call lineout 'STDERR', 'GRID JOB RESULT id='||payload['job_id']||' node='||resultNode||' state='||jobState
  return

::requires 'ObjectQueueXTPTransport.cls'
::requires 'RexxOSGridRegistration.cls'
::requires 'json.cls'
::requires 'GridJobStore.cls'
::requires 'GridServices.cls'
