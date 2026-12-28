/* Tcp.cls - real TCP through the switch, v3.1.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Byte payloads: application data is arbitrary bytes (spaces, CRLF,
   binary); on the wire it travels hex inside the segment so every
   existing journal/freeze/pcap path stays byte-exact.
   Segment payload shape: TCP1 srcPort seq ack FLAGS window hexdata
   FLAGS is SYN/ACK/FIN/RST/PSH joined by + ("-" for none).
   State machine: CLOSED LISTEN SYN-SENT SYN-RECEIVED ESTABLISHED
   FIN-WAIT-1 FIN-WAIT-2 CLOSE-WAIT LAST-ACK TIME-WAIT.
   Retransmit: deterministic ticks, RTO 3 ticks, named timeout. */

::class TcpSegment public
::method encode class
  use arg srcPort, seq, ack, flags, window, data
  if flags = "" then flags = "-"
  hex = data~c2x; if hex = "" then hex = "-"
  return "TCP1" srcPort seq ack flags window hex
::method decode class
  /* returns directory or .nil if not a TCP1 segment */
  use arg payload
  if payload~left(5) \= "TCP1 " then return .nil
  parse var payload . srcPort seq ack flags window hex
  if \srcPort~datatype("W") | \seq~datatype("W") then return .nil
  d = .directory~new
  d["srcPort"] = srcPort; d["seq"] = seq; d["ack"] = ack
  d["flags"] = flags; d["window"] = window
  if hex = "-" | hex = "" then d["data"] = ""
  else d["data"] = hex~x2c
  return d
::method hasFlag class
  use arg flags, flag
  return ("+"flags"+")~pos("+"flag"+") > 0

::class TcpConnection public
::method init
  expose endpoint localPort remoteMac remoteIp remotePort state -
    sndUna sndNxt rcvNxt peerWindow window unacked recvBuf ooo -
    handler lastSendTick retries closeReason appData
  use arg endpoint, localPort, remoteMac, remoteIp, remotePort, handler
  state = "CLOSED"; sndUna = 0; sndNxt = 0; rcvNxt = 0
  peerWindow = 8192; window = 8192
  unacked = .array~new; recvBuf = ""; ooo = .directory~new
  lastSendTick = 0; retries = 0; closeReason = ""; appData = .directory~new
::method endpoint; expose endpoint; return endpoint
::method localPort; expose localPort; return localPort
::method remoteMac; expose remoteMac; return remoteMac
::method "remoteMac="; expose remoteMac; use arg remoteMac
::method remoteIp; expose remoteIp; return remoteIp
::method remotePort; expose remotePort; return remotePort
::method state; expose state; return state
::method "state="; expose state; use arg state
::method sndUna; expose sndUna; return sndUna
::method sndNxt; expose sndNxt; return sndNxt
::method rcvNxt; expose rcvNxt; return rcvNxt
::method window; expose window; return window
::method "window="; expose window; use arg window
::method peerWindow; expose peerWindow; return peerWindow
::method handler; expose handler; return handler
::method "handler="; expose handler; use arg handler
::method closeReason; expose closeReason; return closeReason
::method "closeReason="; expose closeReason; use arg closeReason
::method appData; expose appData; return appData
::method unackedCount; expose unacked; return unacked~items
::method key
  expose remoteIp remotePort localPort
  return remoteIp":"remotePort"->"localPort
::method describe
  expose state localPort remoteIp remotePort sndUna sndNxt rcvNxt
  return state "local" localPort "remote" remoteIp":"remotePort -
    "una" sndUna "nxt" sndNxt "rcv" rcvNxt
::method readAvailable
  expose recvBuf
  data = recvBuf; recvBuf = ""
  return data
::method peekAvailable; expose recvBuf; return recvBuf
::method send
  expose endpoint state
  use arg data
  if state \= "ESTABLISHED" & state \= "CLOSE-WAIT" then -
    return "% TCP send refused: connection" state "(not ESTABLISHED)"
  return endpoint~tcpSendData(self, data)
::method close
  expose endpoint
  return endpoint~tcpClose(self)

/* connection bookkeeping kept here so TcpConnection stays small */
::method restoreSeq
  expose sndUna sndNxt rcvNxt
  use arg una, rcv
  sndUna = una; sndNxt = una; rcvNxt = rcv
::method advanceSndNxt
  expose sndNxt; use arg nxt
  if nxt > sndNxt then sndNxt = nxt
::method setRcvNxt
  expose rcvNxt; use arg rcvNxt
::method setPeerWindow
  expose peerWindow; use arg peerWindow
::method noteSent
  expose unacked lastSendTick
  use arg seq, eats, flags, data, tick
  seg = .directory~new
  seg["seq"] = seq; seg["eats"] = eats; seg["flags"] = flags
  seg["data"] = data; seg["tick"] = tick
  unacked~append(seg); lastSendTick = tick
::method noteAck
  expose unacked sndUna retries
  use arg ack
  if ack > sndUna then do; sndUna = ack; retries = 0; end
  keep = .array~new
  do seg over unacked
    if seg["seq"] + seg["eats"] > ack then keep~append(seg)
  end
  unacked = keep
::method oldestUnacked
  expose unacked
  if unacked~items = 0 then return .nil
  return unacked[1]
::method oldestSentTick
  expose unacked lastSendTick
  if unacked~items = 0 then return lastSendTick
  return unacked[1]["tick"]
::method retries; expose retries; return retries
::method bumpRetries; expose retries; retries = retries + 1; return retries
::method unackedList; expose unacked; return unacked
::method restoreRecv
  expose recvBuf; use arg recvBuf
::method acceptData
  expose rcvNxt recvBuf ooo
  use arg seq, data
  if seq + data~length <= rcvNxt then -
    return "duplicate seq" seq "already have to" rcvNxt
  if seq > rcvNxt then do
    ooo[seq] = data
    return "out-of-order buffered seq" seq "want" rcvNxt
  end
  if seq < rcvNxt then do
    data = data~substr(rcvNxt - seq + 1)
    seq = rcvNxt
  end
  recvBuf = recvBuf || data
  rcvNxt = rcvNxt + data~length
  do while ooo~hasIndex(rcvNxt)
    chunk = ooo[rcvNxt]; ooo~remove(rcvNxt)
    recvBuf = recvBuf || chunk
    rcvNxt = rcvNxt + chunk~length
  end
  return "accepted" data~length "bytes rcvNxt" rcvNxt


::class TcpEndpoint public subclass NetworkEndpoint
::method init
  expose listeners connections isn tick journal tcpLog nextEphemeral
  use arg name, mac, ip, vlan, platform, capabilities
  if \arg(5,"E") then platform = ""
  if \arg(6,"E") then capabilities = ""
  self~init:super(name, mac, ip, vlan, platform, capabilities)
  listeners = .directory~new; connections = .directory~new
  isn = 1000; tick = 0; journal = .array~new; tcpLog = .array~new
  nextEphemeral = 49152
::method tcpTick; expose tick; return tick
::method tcpJournal; expose journal; return journal
::method tcpLog; expose tcpLog; return tcpLog
::method listen
  expose listeners; use arg port, handler
  listeners[port] = handler
  return "LISTEN" self~name "tcp" port
::method connections; expose connections; return connections
::method listeners; expose listeners; return listeners
::method unlisten
  expose listeners; use arg port
  if listeners~hasIndex(port) then listeners~remove(port)
  return "UNLISTEN" self~name "tcp" port
::method connectionList
  expose connections
  out = .array~new
  do k over connections~allIndexes~sort
    out~append(connections[k]~describe)
  end
  return out
::method pump
  /* let connector latency ticks go by until nothing pending */
  do i = 1 to 200
    pending = 0
    do c over .NetworkConnector~allConnectors
      pending = pending + c~pendingCount
    end
    if pending = 0 then leave
    do c over .NetworkConnector~allConnectors; c~advanceTick; end
  end
  return "pumped"
::method nextIsn
  expose isn
  isn = isn + 1000
  return isn
::method connect
  expose connections nextEphemeral journal
  use arg dstMac, dstIp, dstPort, srcPort, handler
  if \arg(4,"E") | srcPort = "" | \srcPort~datatype("W") then do
    srcPort = nextEphemeral; nextEphemeral = nextEphemeral + 1
  end
  conn = .TcpConnection~new(self, srcPort, dstMac~upper, dstIp, -
    dstPort, handler)
  conn~state = "SYN-SENT"
  self~initSeq(conn)
  connections[conn~key] = conn
  journal~append("CONNECT" dstIp dstPort "from" srcPort)
  d = self~sendSegment(conn, "SYN", "")
  self~pump
  return conn
::method initSeq
  use arg conn
  /* set via restore hook: sndUna/sndNxt start at ISN, SYN eats one */
  conn~restoreSeq(self~nextIsn, 0)
  return conn
::method sendSegment
  expose tick journal tcpLog
  use arg conn, flags, data, seqOverride, ackOverride
  seq = conn~sndNxt
  if arg(4,"E"), seqOverride \= "" then seq = seqOverride
  ack = conn~rcvNxt
  if arg(5,"E"), ackOverride \= "" then ack = ackOverride
  payload = .TcpSegment~encode(conn~localPort, seq, ack, flags, -
    conn~window, data)
  tcpLog~append(self~name "->" conn~remoteIp":"conn~remotePort -
    flags "seq" seq "ack" ack "len" data~length)
  journal~append("SEG" conn~localPort conn~remoteIp conn~remotePort -
    flags seq ack data~c2x)
  /* track unacked BEFORE sending: delivery is synchronous, the
     reply can arrive re-entrantly inside sendFrame */
  eats = data~length
  if .TcpSegment~hasFlag(flags, "SYN") then eats = eats + 1
  if .TcpSegment~hasFlag(flags, "FIN") then eats = eats + 1
  if eats > 0 then do
    conn~noteSent(seq, eats, flags, data, tick)
    conn~advanceSndNxt(seq + eats)
  end
  size = 54 + data~length
  d = self~sendFrame(conn~remoteMac, "tcp", self~ipAddress, -
    conn~remoteIp, conn~remotePort, size, "", payload)
  return d
::method tcpSendData
  use arg conn, data
  /* segment at MSS 512, respect peer window (bytes in flight) */
  sent = 0; out = ""
  do while sent < data~length
    inFlight = conn~sndNxt - conn~sndUna
    room = conn~peerWindow - inFlight
    if room <= 0 then do
      out = out "window-full: peer window" conn~peerWindow -
        "in-flight" inFlight "bytes held" (data~length - sent)";"
      leave
    end
    chunkLen = min(512, data~length - sent, room)
    chunk = data~substr(sent + 1, chunkLen)
    d = self~sendSegment(conn, "PSH+ACK", chunk)
    out = out d ";"
    sent = sent + chunkLen
    self~pump
  end
  return "sent" sent "of" data~length "bytes;" out
::method tcpClose
  use arg conn
  if conn~state = "ESTABLISHED" then do
    conn~state = "FIN-WAIT-1"
    d = self~sendSegment(conn, "FIN+ACK", "")
    self~pump
    return "FIN sent;" d conn~state
  end
  if conn~state = "CLOSE-WAIT" then do
    conn~state = "LAST-ACK"
    d = self~sendSegment(conn, "FIN+ACK", "")
    self~pump
    return "FIN sent;" d conn~state
  end
  return "% TCP close refused: connection" conn~state
::method advanceTick
  /* retransmit timer: RTO 3 ticks, 5 retries then named timeout */
  expose tick connections
  tick = tick + 1
  out = .array~new
  do k over connections~allIndexes
    conn = connections[k]
    if conn~state = "TIME-WAIT" then do
      conn~state = "CLOSED"; conn~closeReason = "closed normally"
      out~append("TIME-WAIT expired" conn~describe)
      iterate
    end
    if conn~unackedCount = 0 then iterate
    if tick - conn~oldestSentTick < 3 then iterate
    if conn~retries >= 5 then do
      conn~state = "CLOSED"
      conn~closeReason = "retransmit-timeout after 5 retries"
      out~append("TIMEOUT" conn~describe conn~closeReason)
      iterate
    end
    conn~bumpRetries
    seg = conn~oldestUnacked
    out~append("RETRANSMIT" conn~describe seg["flags"] -
      "seq" seg["seq"] "retry" conn~retries)
    self~resendSegment(conn, seg)
  end
  self~pump
  return out
::method resendSegment
  expose tick
  use arg conn, seg
  payload = .TcpSegment~encode(conn~localPort, seg["seq"], -
    conn~rcvNxt, seg["flags"], conn~window, seg["data"])
  seg["tick"] = tick
  return self~sendFrame(conn~remoteMac, "tcp", self~ipAddress, -
    conn~remoteIp, conn~remotePort, 54 + seg["data"]~length, "", payload)
::method receiveFrame
  expose connections listeners journal tcpLog
  use arg frame
  if frame["proto"] \= "tcp" then return self~receiveFrame:super(frame)
  seg = .TcpSegment~decode(frame["payload"])
  if seg = .nil then return self~receiveFrame:super(frame)
  /* NIC filter as parent */
  dst = frame["dstMac"]~upper
  if dst \= self~macAddress, dst \= "FFFF.FFFF.FFFF" then -
    return "FILTERED not-addressed" self~name dst
  if frame["dstIp"] \= self~ipAddress then -
    return "FILTERED not-our-ip" self~name frame["dstIp"]
  tcpLog~append(self~name "<-" frame["srcIp"]":"seg["srcPort"] -
    seg["flags"] "seq" seg["seq"] "ack" seg["ack"] -
    "len" seg["data"]~length)
  journal~append("SEG-IN" seg["srcPort"] frame["srcIp"] -
    frame["dstPort"] seg["flags"] seg["seq"] seg["ack"] -
    seg["data"]~c2x)
  key = frame["srcIp"]":"seg["srcPort"]"->"frame["dstPort"]
  conn = connections[key]
  flags = seg["flags"]
  if .TcpSegment~hasFlag(flags, "RST") then do
    if conn \= .nil then do
      conn~state = "CLOSED"
      conn~closeReason = "reset by peer"
      if conn~handler \= .nil, conn~handler~hasMethod("onClose") then -
        conn~handler~onClose(conn, "reset by peer")
    end
    return "TCP RST" self~name "connection reset by" frame["srcIp"]
  end
  if conn = .nil then do
    if .TcpSegment~hasFlag(flags, "SYN"), -
       \.TcpSegment~hasFlag(flags, "ACK") then do
      handler = listeners[frame["dstPort"]]
      if handler = .nil then do
        rst = .TcpConnection~new(self, frame["dstPort"], -
          frame["srcMac"], frame["srcIp"], seg["srcPort"], .nil)
        rst~restoreSeq(0, seg["seq"] + 1)
        self~sendSegment(rst, "RST+ACK", "")
        return "TCP RST sent: no listener on port" frame["dstPort"] -
          "of" self~name "(connection refused)"
      end
      conn = .TcpConnection~new(self, frame["dstPort"], -
        frame["srcMac"], frame["srcIp"], seg["srcPort"], handler)
      conn~state = "SYN-RECEIVED"
      conn~restoreSeq(self~nextIsn, seg["seq"] + 1)
      conn~setPeerWindow(seg["window"])
      connections[key] = conn
      self~sendSegment(conn, "SYN+ACK", "")
      return "TCP SYN-RECEIVED" conn~describe
    end
    return "DROP tcp-no-connection" key flags
  end
  conn~setPeerWindow(seg["window"])
  conn~remoteMac = frame["srcMac"]
  if .TcpSegment~hasFlag(flags, "ACK") then do
    conn~noteAck(seg["ack"])
    if conn~state = "SYN-SENT", .TcpSegment~hasFlag(flags, "SYN") then do
      conn~setRcvNxt(seg["seq"] + 1)
      conn~state = "ESTABLISHED"
      self~sendSegment(conn, "ACK", "")
      if conn~handler \= .nil, conn~handler~hasMethod("onConnect") then -
        conn~handler~onConnect(conn)
      return "TCP ESTABLISHED" conn~describe
    end
    if conn~state = "SYN-RECEIVED" then do
      conn~state = "ESTABLISHED"
      if conn~handler \= .nil, conn~handler~hasMethod("onConnect") then -
        conn~handler~onConnect(conn)
      /* fall through: segment may also carry data/FIN */
      if seg["data"] = "", \.TcpSegment~hasFlag(flags, "FIN") then -
        return "TCP ESTABLISHED" conn~describe
    end
    if conn~state = "FIN-WAIT-1", conn~unackedCount = 0 then -
      conn~state = "FIN-WAIT-2"
    if conn~state = "LAST-ACK", conn~unackedCount = 0 then do
      conn~state = "CLOSED"
      conn~closeReason = "closed normally"
      return "TCP CLOSED" conn~describe
    end
    if conn~state = "TIME-WAIT" then do
      conn~state = "CLOSED"
      conn~closeReason = "closed normally"
      return "TCP CLOSED" conn~describe
    end
  end
  out = "TCP" conn~state conn~describe
  if seg["data"] \= "" then do
    accepted = conn~acceptData(seg["seq"], seg["data"])
    out = out accepted
    self~sendSegment(conn, "ACK", "")
    if accepted~left(8) = "accepted", conn~handler \= .nil, -
       conn~handler~hasMethod("onData") then -
      conn~handler~onData(conn, conn~readAvailable)
  end
  if .TcpSegment~hasFlag(flags, "FIN") then do
    finSeq = seg["seq"] + seg["data"]~length
    if finSeq = conn~rcvNxt then do
      conn~setRcvNxt(finSeq + 1)
      self~sendSegment(conn, "ACK", "")
      select
        when conn~state = "ESTABLISHED" then do
          conn~state = "CLOSE-WAIT"
          if conn~handler \= .nil, -
             conn~handler~hasMethod("onPeerClose") then -
            conn~handler~onPeerClose(conn)
          else self~tcpClose(conn)
        end
        when conn~state = "FIN-WAIT-1" | conn~state = "FIN-WAIT-2" then -
          conn~state = "TIME-WAIT"
        otherwise nop
      end
      out = out "FIN acked state" conn~state
    end
    else out = out "FIN out-of-order seq" finSeq "rcvNxt" conn~rcvNxt
  end
  return out
::method freezeTcp
  expose connections listeners tick isn nextEphemeral journal
  o = .array~of("TCP-ENDPOINT 1", "tick" tick, "isn" isn, -
    "nextEphemeral" nextEphemeral)
  do p over listeners~allIndexes~sort
    o~append("listen" p listeners[p]~class~id)
  end
  do k over connections~allIndexes~sort
    c = connections[k]
    o~append("conn" c~localPort c~remoteMac c~remoteIp c~remotePort -
      c~state c~sndUna c~sndNxt c~rcvNxt c~peerWindow -
      c~peekAvailable~c2x)
    do seg over c~unackedList
      o~append("unacked" c~localPort seg["seq"] seg["eats"] -
        seg["flags"] seg["data"]~c2x)
    end
  end
  do j over journal; o~append("journal" j~strip("T")); end
  return o~makeString("L")
::method thawTcp
  expose connections tick isn nextEphemeral journal
  use arg text, handlerFor
  do line over text~makeArray("0a"x)
    parse var line key rest
    select
      when key = "tick" then tick = rest
      when key = "isn" then isn = rest
      when key = "nextEphemeral" then nextEphemeral = rest
      when key = "listen" then do
        parse var rest port cls
        if handlerFor \= .nil then self~listen(port, handlerFor~call(port, cls))
      end
      when key = "conn" then do
        parse var rest lp rmac rip rport state una nxt rcv pw hex
        conn = .TcpConnection~new(self, lp, rmac, rip, rport, .nil)
        conn~state = state
        conn~restoreSeq(una, rcv)
        conn~advanceSndNxt(nxt)
        conn~setPeerWindow(pw)
        if hex \= "" then conn~restoreRecv(hex~x2c)
        connections[conn~key] = conn
      end
      when key = "unacked" then do
        parse var rest lp seq eats flags hex
        do k over connections~allIndexes
          if connections[k]~localPort = lp then -
            connections[k]~noteSent(seq, eats, flags, hex~x2c, tick)
        end
      end
      when key = "journal" then journal~append(rest)
      otherwise nop
    end
  end
  return "thawed" connections~items "connections"

::class TelnetServer public
::method init
  expose banner
  use arg banner
  if banner = "" then banner = "Steel Cage telnet. Type help."
::method onConnect
  expose banner; use arg conn
  conn~appData["line"] = ""
  conn~send(banner || "0d0a"x || "login: ")
  return "telnet banner sent"
::method onData
  use arg conn, data
  buf = conn~appData["line"] || data
  do while buf~pos("0a"x) > 0
    parse var buf line "0a"x buf
    line = line~strip("T", "0d"x)~strip
    select
      when line = "help" then -
        conn~send("commands: help whoami show quit" || "0d0a"x || "> ")
      when line = "whoami" then -
        conn~send("operator via tcp" conn~remoteIp || "0d0a"x || "> ")
      when line = "show" then -
        conn~send(conn~describe || "0d0a"x || "> ")
      when line = "quit" then do
        conn~send("bye" || "0d0a"x)
        conn~close
      end
      when line = "" then conn~send("> ")
      otherwise conn~send("% Unknown command:" line || "0d0a"x || "> ")
    end
  end
  conn~appData["line"] = buf
  return "telnet handled"
::method onPeerClose
  use arg conn
  return conn~close

::class FtpServer public
::method init
  expose files
  files = .directory~new
  files["README.txt"] = "Steel Cage FTP" || "0d0a"x || -
    "orders are safe in here" || "0d0a"x
  files["orders.csv"] = "id,item,qty" || "0d0a"x || "1,widget,3" || -
    "0d0a"x || "2,gadget,5" || "0d0a"x
::method files; expose files; return files
::method onConnect
  use arg conn
  conn~appData["line"] = ""; conn~appData["user"] = ""
  conn~send("220 Steel Cage FTP ready" || "0d0a"x)
  return "ftp banner"
::method onData
  expose files
  use arg conn, data
  buf = conn~appData["line"] || data
  do while buf~pos("0a"x) > 0
    parse var buf line "0a"x buf
    line = line~strip("T", "0d"x)~strip
    parse var line verb rest
    verb = verb~upper
    select
      when verb = "USER" then do
        conn~appData["user"] = rest
        conn~send("331 Password required for" rest || "0d0a"x)
      end
      when verb = "PASS" then -
        conn~send("230 Login successful" || "0d0a"x)
      when verb = "PWD" then conn~send('257 "/" is current directory' || "0d0a"x)
      when verb = "LIST" then do
        out = "150 Here comes the directory listing" || "0d0a"x
        do f over files~allIndexes~sort
          out = out || "-rw-r--r-- 1 owner group" files[f]~length f || "0d0a"x
        end
        conn~send(out || "226 Directory send OK" || "0d0a"x)
      end
      when verb = "RETR" then do
        if files~hasIndex(rest) then -
          conn~send("150 Opening data" || "0d0a"x || files[rest] || -
            "226 Transfer complete" || "0d0a"x)
        else conn~send("550 Failed to open file" rest || "0d0a"x)
      end
      when verb = "STOR" then do
        conn~appData["storName"] = rest
        conn~send("150 Ok to send data (end with a lone dot line)" || "0d0a"x)
      end
      when verb = "QUIT" then do
        conn~send("221 Goodbye" || "0d0a"x)
        conn~close
      end
      otherwise conn~send("500 Unknown command" verb || "0d0a"x)
    end
  end
  conn~appData["line"] = buf
  return "ftp handled"
::method onPeerClose
  use arg conn
  return conn~close

::requires "NetworkEndpoint.cls"
