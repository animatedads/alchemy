/* Pcap.cls - classic pcap read/write/replay/capture, v0.7.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Deterministic header parsing only: payloads are never executed,
   only length/digest/token carried. Corrupt or truncated records
   are refused by name with file offset; pcapng and non-Ethernet
   linktypes are refused by name in this version. */

::class Pcap public
::method hash class
  use arg s; numeric digits 20; h = 2166136261
  do i = 1 to s~length
    h = ((h + s~substr(i,1)~c2d) * 16777619) // 4294967296
  end
  return right(h~d2x, 8, "0")
::method read class
  use arg file
  resDir = .directory~new
  resDir["ok"] = .false; resDir["frames"] = .array~new; resDir["error"] = ""
  if stream(file,"c","query exists") = "" then do
    resDir["error"] = "% Pcap file not found" file
    return resDir
  end
  st = .stream~new(file); st~open("read")
  data = st~charin(,100000000); st~close
  hex = data~c2x
  if hex~length < 48 then do
    resDir["error"] = "% Pcap truncated global header at offset 0:" -
      hex~length / 2 "bytes"
    return resDir
  end
  magic = hex~left(8)
  select
    when magic = "D4C3B2A1" then do; endian = "little"; resolution = "micro"; end
    when magic = "A1B2C3D4" then do; endian = "big"; resolution = "micro"; end
    when magic = "4D3CB2A1" then do; endian = "little"; resolution = "nano"; end
    when magic = "A1B23C4D" then do; endian = "big"; resolution = "nano"; end
    when magic = "0A0D0D0A" then do
      resDir["error"] = "% Pcapng not implemented (classic pcap only) at offset 0"
      return resDir
    end
    otherwise do
      resDir["error"] = "% Pcap bad magic" magic "at offset 0"
      return resDir
    end
  end
  verMaj = self~u16(hex,5,endian); verMin = self~u16(hex,7,endian)
  snaplen = self~u32(hex,17,endian); linktype = self~u32(hex,21,endian)
  if linktype \= 1 then do
    resDir["error"] = "% Pcap linktype" linktype -
      "not implemented (LINKTYPE_ETHERNET=1 only) at offset 20"
    return resDir
  end
  resDir["endian"] = endian; resDir["resolution"] = resolution
  resDir["version"] = verMaj"."verMin; resDir["snaplen"] = snaplen
  resDir["linktype"] = linktype
  offset = 24; index = 0
  do while offset * 2 < hex~length
    if hex~length - offset * 2 < 32 then do
      resDir["error"] = "% Pcap truncated record header at offset" offset
      return resDir
    end
    recHex = hex~substr(offset * 2 + 1, 32)
    tsSec = self~u32(recHex,1,endian); tsFrac = self~u32(recHex,5,endian)
    incl = self~u32(recHex,9,endian); orig = self~u32(recHex,13,endian)
    if incl > snaplen, snaplen > 0 then do
      resDir["error"] = "% Pcap record" index + 1 "incl_len" incl -
        "exceeds snaplen" snaplen "at offset" offset
      return resDir
    end
    if incl > 262144 then do
      resDir["error"] = "% Pcap record" index + 1 "incl_len" incl -
        "implausible at offset" offset
      return resDir
    end
    if hex~length < (offset + 16 + incl) * 2 then do
      resDir["error"] = "% Pcap truncated record data at offset" offset + 16 -
        "record" index + 1 "needs" incl "bytes, file has" -
        (hex~length / 2 - offset - 16)
      return resDir
    end
    raw = hex~substr((offset + 16) * 2 + 1, incl * 2)
    index = index + 1
    frame = self~parseFrame(raw, index, offset + 16, tsSec, tsFrac, incl, orig)
    if frame~isA(.string) then do
      resDir["error"] = frame
      return resDir
    end
    resDir["frames"]~append(frame)
    offset = offset + 16 + incl
  end
  resDir["ok"] = .true
  return resDir
::method u16 class
  use arg hex, bytePos, endian
  h = hex~substr(bytePos * 2 - 1, 4)
  if endian = "little" then h = h~substr(3,2) || h~left(2)
  numeric digits 20
  return h~x2d
::method u32 class
  use arg hex, bytePos, endian
  h = hex~substr(bytePos * 2 - 1, 8)
  if endian = "little" then -
    h = h~substr(7,2) || h~substr(5,2) || h~substr(3,2) || h~left(2)
  numeric digits 20
  return h~x2d
::method p16 class
  use arg val, endian
  h = right(val~d2x,4,"0")
  if endian = "little" then h = h~substr(3,2) || h~left(2)
  return h
::method p32 class
  use arg val, endian
  numeric digits 20
  h = right(val~d2x,8,"0")
  if endian = "little" then -
    h = h~substr(7,2) || h~substr(5,2) || h~substr(3,2) || h~left(2)
  return h
::method macText class
  use arg hex12
  return hex12~left(4)"."hex12~substr(5,4)"."hex12~right(4)
::method macHex class
  use arg mac
  return mac~changeStr(".","")~changeStr(":","")~changeStr("-","")~upper
::method ipText class
  use arg hex8
  numeric digits 20
  return hex8~left(2)~x2d || "." || hex8~substr(3,2)~x2d || "." || -
    hex8~substr(5,2)~x2d || "." || hex8~right(2)~x2d
::method ipHex class
  use arg ip
  if ip = "" then return "00000000"
  parse var ip a "." b "." c "." d
  return right(a~d2x,2,"0") || right(b~d2x,2,"0") || -
    right(c~d2x,2,"0") || right(d~d2x,2,"0")
::method parseFrame class
  use arg raw, index, offset, tsSec, tsFrac, incl, orig
  f = .directory~new
  f["index"] = index; f["offset"] = offset
  f["tsSec"] = tsSec; f["tsFrac"] = tsFrac
  f["inclLen"] = incl; f["origLen"] = orig; f["rawHex"] = raw
  f["vlan"] = 0; f["proto"] = ""; f["srcIp"] = ""; f["dstIp"] = ""
  f["srcPort"] = 0; f["dstPort"] = 0; f["payloadHex"] = ""
  if incl < 14 then -
    return "% Pcap truncated Ethernet header at offset" offset -
      "record" index "incl_len" incl
  f["dstMac"] = self~macText(raw~left(12))
  f["srcMac"] = self~macText(raw~substr(13,12))
  etherType = raw~substr(25,4); pos = 15
  do while etherType = "8100" | etherType = "88A8"
    if incl < pos + 3 then -
      return "% Pcap truncated VLAN tag at offset" offset + pos - 1 -
        "record" index
    tci = raw~substr(pos * 2 - 1, 4)
    numeric digits 20
    f["vlan"] = tci~x2d // 4096
    etherType = raw~substr(pos * 2 + 3, 4)
    pos = pos + 4
  end
  f["etherType"] = etherType
  payload = raw~substr(pos * 2 - 1)
  if etherType = "0806" then do
    f["proto"] = "arp"
    if payload~length < 56 then -
      return "% Pcap truncated ARP header at offset" offset + pos - 1 -
        "record" index
    f["arpOp"] = payload~substr(13,4)~x2d
    f["arpSenderMac"] = self~macText(payload~substr(17,12))
    f["srcIp"] = self~ipText(payload~substr(29,8))
    f["arpTargetMac"] = self~macText(payload~substr(37,12))
    f["dstIp"] = self~ipText(payload~substr(49,8))
    f["payloadHex"] = payload~substr(57)
    return f
  end
  if etherType \= "0800" then do
    f["proto"] = "ethertype-"etherType~lower
    f["payloadHex"] = payload
    return f
  end
  if payload~length < 40 then -
    return "% Pcap truncated IPv4 header at offset" offset + pos - 1 -
      "record" index
  verIhl = payload~left(2)~x2d
  if verIhl % 16 \= 4 then -
    return "% Pcap invalid IPv4 version" verIhl % 16 -
      "at offset" offset + pos - 1 "record" index
  ihl = (verIhl // 16) * 4
  if ihl < 20 | payload~length < ihl * 2 then -
    return "% Pcap invalid IPv4 IHL" ihl "at offset" offset + pos - 1 -
      "record" index
  f["ipTotalLength"] = payload~substr(5,4)~x2d
  f["ipId"] = payload~substr(9,4)~x2d
  f["ttl"] = payload~substr(17,2)~x2d
  ipProto = payload~substr(19,2)~x2d
  f["srcIp"] = self~ipText(payload~substr(25,8))
  f["dstIp"] = self~ipText(payload~substr(33,8))
  l4 = payload~substr(ihl * 2 + 1)
  select
    when ipProto = 6 then do
      f["proto"] = "tcp"
      if l4~length < 40 then -
        return "% Pcap truncated TCP header at offset" offset + pos + ihl - 1 -
          "record" index
      f["srcPort"] = l4~left(4)~x2d; f["dstPort"] = l4~substr(5,4)~x2d
      f["tcpSeq"] = l4~substr(9,8)~x2d; f["tcpAck"] = l4~substr(17,8)~x2d
      dataOff = (l4~substr(25,2)~x2d % 16) * 4
      if dataOff < 20 | l4~length < dataOff * 2 then -
        return "% Pcap invalid TCP data offset" dataOff -
          "at offset" offset + pos + ihl - 1 "record" index
      flags = l4~substr(27,2)~x2d
      f["tcpFlags"] = self~tcpFlagText(flags)
      f["payloadHex"] = l4~substr(dataOff * 2 + 1)
    end
    when ipProto = 17 then do
      f["proto"] = "udp"
      if l4~length < 16 then -
        return "% Pcap truncated UDP header at offset" offset + pos + ihl - 1 -
          "record" index
      f["srcPort"] = l4~left(4)~x2d; f["dstPort"] = l4~substr(5,4)~x2d
      f["udpLength"] = l4~substr(9,4)~x2d
      f["payloadHex"] = l4~substr(17)
    end
    when ipProto = 1 then do
      f["proto"] = "icmp"
      if l4~length < 16 then -
        return "% Pcap truncated ICMP header at offset" offset + pos + ihl - 1 -
          "record" index
      f["icmpType"] = l4~left(2)~x2d; f["icmpCode"] = l4~substr(3,2)~x2d
      f["icmpId"] = l4~substr(9,4)~x2d; f["icmpSeq"] = l4~substr(13,4)~x2d
      f["payloadHex"] = l4~substr(17)
    end
    otherwise do
      f["proto"] = "ip-"ipProto
      f["payloadHex"] = l4
    end
  end
  return f
::method tcpFlagText class
  use arg flags
  o = ""
  if flags // 2 = 1 then o = o "FIN"
  if (flags % 2) // 2 = 1 then o = o "SYN"
  if (flags % 4) // 2 = 1 then o = o "RST"
  if (flags % 8) // 2 = 1 then o = o "PSH"
  if (flags % 16) // 2 = 1 then o = o "ACK"
  if (flags % 32) // 2 = 1 then o = o "URG"
  return o~strip
::method checksum class
  /* ones-complement checksum over hex string, returns 4 hex chars */
  use arg hex
  if hex~length // 4 \= 0 then hex = hex || "00"
  numeric digits 20; sum = 0
  do i = 1 to hex~length by 4
    sum = sum + hex~substr(i,4)~x2d
  end
  do while sum > 65535
    sum = (sum // 65536) + (sum % 65536)
  end
  return right((65535 - sum)~d2x,4,"0")
::method buildFrame class
  /* spec directory: srcMac dstMac vlan proto srcIp dstIp srcPort
     dstPort payload (token) or payloadHex, tcpFlags, icmpType,
     arpOp. Deterministic headers and checksums. */
  use arg spec
  src = self~macHex(spec["srcMac"]); dst = self~macHex(spec["dstMac"])
  proto = spec["proto"]~lower
  payloadHex = spec["payloadHex"]
  if payloadHex = "" | payloadHex = .nil then do
    payload = spec["payload"]
    if payload = .nil then payload = ""
    payloadHex = payload~c2x
  end
  if proto = "arp" then do
    op = spec["arpOp"]; if op = "" | op = .nil then op = 1
    body = "000108000604" || right(op~d2x,4,"0") || src || -
      self~ipHex(spec["srcIp"]) || dst || self~ipHex(spec["dstIp"]) || payloadHex
    etherType = "0806"
  end
  else do
    srcIp = spec["srcIp"]; dstIp = spec["dstIp"]
    srcPort = spec["srcPort"]; if srcPort = "" | srcPort = .nil then srcPort = 0
    dstPort = spec["dstPort"]; if dstPort = "" | dstPort = .nil then dstPort = 0
    select
      when proto = "tcp" then do
        ipProto = 6
        flags = spec["tcpFlags"]
        if flags = "" | flags = .nil then flags = 24
        if \flags~datatype("W") then flags = self~tcpFlagBits(flags)
        seq = spec["tcpSeq"]; if seq = "" | seq = .nil then seq = 1
        ackn = spec["tcpAck"]; if ackn = "" | ackn = .nil then ackn = 0
        win = spec["tcpWindow"]; if win = "" | win = .nil then win = 65535
        l4 = right(srcPort~d2x,4,"0") || right(dstPort~d2x,4,"0") || -
          right(seq~d2x,8,"0") || right(ackn~d2x,8,"0") || -
          "50" || right(flags~d2x,2,"0") || -
          right(win~d2x,4,"0") || "00000000" || payloadHex
        pseudo = self~ipHex(srcIp) || self~ipHex(dstIp) || "0006" || -
          right((l4~length / 2)~d2x,4,"0")
        csum = self~checksum(pseudo || l4)
        l4 = l4~left(32) || csum || l4~substr(37)
      end
      when proto = "udp" then do
        ipProto = 17
        udpLen = 8 + payloadHex~length / 2
        l4 = right(srcPort~d2x,4,"0") || right(dstPort~d2x,4,"0") || -
          right(udpLen~d2x,4,"0") || "0000" || payloadHex
        pseudo = self~ipHex(srcIp) || self~ipHex(dstIp) || "0011" || -
          right(udpLen~d2x,4,"0")
        csum = self~checksum(pseudo || l4)
        if csum = "0000" then csum = "FFFF"
        l4 = l4~left(12) || csum || l4~substr(17)
      end
      when proto = "icmp" then do
        ipProto = 1
        icmpType = spec["icmpType"]
        if icmpType = "" | icmpType = .nil then icmpType = 8
        l4 = right(icmpType~d2x,2,"0") || "00" || "0000" || -
          "00010001" || payloadHex
        csum = self~checksum(l4)
        l4 = l4~left(4) || csum || l4~substr(9)
      end
      otherwise do
        ipProto = 253; proto = "ip-253"; l4 = payloadHex
      end
    end
    totalLen = 20 + l4~length / 2
    ipId = spec["ipId"]; if ipId = "" | ipId = .nil then ipId = 1
    ipHdr = "4500" || right(totalLen~d2x,4,"0") || -
      right(ipId~d2x,4,"0") || "4000" || "40" || -
      right(ipProto~d2x,2,"0") || "0000" || -
      self~ipHex(srcIp) || self~ipHex(dstIp)
    ipHdr = ipHdr~left(20) || self~checksum(ipHdr) || ipHdr~substr(25)
    body = ipHdr || l4
    etherType = "0800"
  end
  vlan = spec["vlan"]
  tag = ""
  if vlan \= "" & vlan \= .nil & vlan > 0 then -
    tag = "8100" || right(vlan~d2x,4,"0")
  return dst || src || tag || etherType || body
::method tcpFlagBits class
  use arg text
  bits = 0
  if text~pos("FIN") > 0 then bits = bits + 1
  if text~pos("SYN") > 0 then bits = bits + 2
  if text~pos("RST") > 0 then bits = bits + 4
  if text~pos("PSH") > 0 then bits = bits + 8
  if text~pos("ACK") > 0 then bits = bits + 16
  if text~pos("URG") > 0 then bits = bits + 32
  return bits
::method write class
  /* frames: array of frame directories (rawHex preserved exactly,
     or spec built). options: "little micro" | "big nano" etc. */
  use arg file, frames, options
  endian = "little"; resolution = "micro"
  if options \= "" & options \= .nil then do
    if options~pos("big") > 0 then endian = "big"
    if options~pos("nano") > 0 then resolution = "nano"
  end
  select
    when endian = "little" & resolution = "micro" then magic = "D4C3B2A1"
    when endian = "big" & resolution = "micro" then magic = "A1B2C3D4"
    when endian = "little" & resolution = "nano" then magic = "4D3CB2A1"
    otherwise magic = "A1B23C4D"
  end
  hex = magic || self~p16(2,endian) || self~p16(4,endian) || -
    self~p32(0,endian) || self~p32(0,endian) || -
    self~p32(262144,endian) || self~p32(1,endian)
  do f over frames
    raw = f["rawHex"]
    if raw = "" | raw = .nil then raw = self~buildFrame(f)
    tsSec = f["tsSec"]; if tsSec = "" | tsSec = .nil then tsSec = 0
    tsFrac = f["tsFrac"]; if tsFrac = "" | tsFrac = .nil then tsFrac = 0
    incl = raw~length / 2
    orig = f["origLen"]; if orig = "" | orig = .nil then orig = incl
    hex = hex || self~p32(tsSec,endian) || self~p32(tsFrac,endian) || -
      self~p32(incl,endian) || self~p32(orig,endian) || raw
  end
  st = .stream~new(file); st~open("write replace")
  st~charout(hex~x2c); st~close
  return "Wrote" frames~items "frames to" file endian resolution
::method frameSummary class
  use arg f
  o = "#"f["index"] "ts" f["tsSec"]"."right(f["tsFrac"],6,"0") -
    f["srcMac"] "->" f["dstMac"]
  if f["vlan"] > 0 then o = o "vlan" f["vlan"]
  o = o f["proto"]
  if f["srcIp"] \= "" then o = o f["srcIp"]":"f["srcPort"] "->" f["dstIp"]":"f["dstPort"]
  if f["proto"] = "tcp" then o = o "flags" f["tcpFlags"]
  if f["proto"] = "icmp" then o = o "type" f["icmpType"]
  if f["proto"] = "arp" then o = o "op" f["arpOp"]
  o = o "len" f["inclLen"] "payload" f["payloadHex"]~length / 2 "bytes"
  return o
::method show class
  use arg file
  r = self~read(file)
  if \r["ok"] then return r["error"]
  o = "Pcap" file r["endian"] r["resolution"] "version" r["version"] -
    "linktype" r["linktype"] "frames" r["frames"]~items
  do f over r["frames"]
    o = o || "0a"x || self~frameSummary(f)
  end
  return o
/* ---- filter subset ---- */
::method filterMatch class
  use arg frame, expr
  if expr = "" | expr = .nil then return .true
  toks = self~filterTokens(expr)
  state = .directory~new; state["i"] = 1; state["toks"] = toks
  state["frame"] = frame; state["error"] = ""
  val = self~filterOr(state)
  if state["error"] \= "" then return state["error"]
  if state["i"] <= toks~items then -
    return "% Invalid pcap filter near" toks[state["i"]]
  return val
::method filterTokens class
  use arg expr
  expr = expr~changeStr("("," ( ")~changeStr(")"," ) ")
  toks = .array~new
  do w over expr~makeArray(" ")
    if w \= "" then toks~append(w)
  end
  return toks
::method filterPeek class
  use arg state
  if state["i"] > state["toks"]~items then return ""
  return state["toks"][state["i"]]~lower
::method filterOr class
  use arg state
  val = self~filterAnd(state)
  do while self~filterPeek(state) = "or"
    state["i"] = state["i"] + 1
    rhs = self~filterAnd(state)
    val = val | rhs
  end
  return val
::method filterAnd class
  use arg state
  val = self~filterNot(state)
  do while self~filterPeek(state) = "and"
    state["i"] = state["i"] + 1
    rhs = self~filterNot(state)
    val = val & rhs
  end
  return val
::method filterNot class
  use arg state
  if self~filterPeek(state) = "not" then do
    state["i"] = state["i"] + 1
    return \self~filterNot(state)
  end
  return self~filterPrimary(state)
::method filterPrimary class
  use arg state
  f = state["frame"]; tok = self~filterPeek(state)
  if tok = "(" then do
    state["i"] = state["i"] + 1
    val = self~filterOr(state)
    if self~filterPeek(state) \= ")" then state["error"] = "% Invalid pcap filter: missing )"
    state["i"] = state["i"] + 1
    return val
  end
  dir = ""
  if tok = "src" | tok = "dst" then do
    dir = tok; state["i"] = state["i"] + 1; tok = self~filterPeek(state)
  end
  select
    when tok = "host" then do
      state["i"] = state["i"] + 1
      val = state["toks"][state["i"]]; state["i"] = state["i"] + 1
      if val~pos(".") > 0 & val~words = 1 & val~length < 16 & -
         val~pos(":") = 0 & val~countStr(".") = 3 then do
        if dir = "src" then return f["srcIp"] = val
        if dir = "dst" then return f["dstIp"] = val
        return f["srcIp"] = val | f["dstIp"] = val
      end
      mac = self~macText(self~macHex(val))
      if dir = "src" then return f["srcMac"] = mac
      if dir = "dst" then return f["dstMac"] = mac
      return f["srcMac"] = mac | f["dstMac"] = mac
    end
    when tok = "ether" then do
      state["i"] = state["i"] + 1
      if self~filterPeek(state) = "src" | self~filterPeek(state) = "dst" then do
        dir = self~filterPeek(state); state["i"] = state["i"] + 1
      end
      if self~filterPeek(state) \= "host" then do
        state["error"] = "% Invalid pcap filter: ether host expected"
        return .false
      end
      state["i"] = state["i"] + 1
      val = state["toks"][state["i"]]; state["i"] = state["i"] + 1
      mac = self~macText(self~macHex(val))
      if dir = "src" then return f["srcMac"] = mac
      if dir = "dst" then return f["dstMac"] = mac
      return f["srcMac"] = mac | f["dstMac"] = mac
    end
    when tok = "port" then do
      state["i"] = state["i"] + 1
      val = state["toks"][state["i"]]; state["i"] = state["i"] + 1
      if \val~datatype("W") then do
        state["error"] = "% Invalid pcap filter port" val
        return .false
      end
      if dir = "src" then return f["srcPort"] = val
      if dir = "dst" then return f["dstPort"] = val
      return f["srcPort"] = val | f["dstPort"] = val
    end
    when tok = "vlan" then do
      state["i"] = state["i"] + 1
      val = state["toks"][state["i"]]; state["i"] = state["i"] + 1
      return f["vlan"] = val
    end
    when tok = "proto" then do
      state["i"] = state["i"] + 1
      val = self~filterPeek(state); state["i"] = state["i"] + 1
      return f["proto"] = val
    end
    when tok = "tcp" | tok = "udp" | tok = "icmp" | tok = "arp" then do
      state["i"] = state["i"] + 1
      return f["proto"] = tok
    end
    when tok = "ip" then do
      state["i"] = state["i"] + 1
      return f["etherType"] = "0800"
    end
    when tok = "broadcast" then do
      state["i"] = state["i"] + 1
      return f["dstMac"] = "FFFF.FFFF.FFFF"
    end
    otherwise do
      state["error"] = "% Invalid pcap filter token" tok
      state["i"] = state["i"] + 1
      return .false
    end
  end
/* ---- replay ---- */
::method replay class
  /* target: SwitchPort, NetworkEndpoint, or switch (port name in
     options). options: fast|recorded|10x, filter <expr>.
     Decisions journalled on the switch; digest over decisions. */
  use arg file, target, options
  resDir = .directory~new
  resDir["ok"] = .false; resDir["decisions"] = .array~new
  resDir["count"] = 0; resDir["digest"] = ""; resDir["error"] = ""
  r = self~read(file)
  if \r["ok"] then do; resDir["error"] = r["error"]; return resDir; end
  speed = "fast"; filter = ""
  if options \= "" & options \= .nil then do
    parse var options opt1 rest
    if opt1 = "fast" | opt1 = "recorded" | opt1~right(1) = "x" then do
      speed = opt1; options = rest
    end
    if options~strip~left(7) = "filter " then filter = options~strip~substr(8)
    else if options~strip \= "" then filter = options~strip
  end
  sw = .nil; portName = ""; endpoint = .nil
  if target~kind = "switch-port" then do
    sw = target~switch; portName = target~name
  end
  else if target~kind = "endpoint" then endpoint = target
  else do
    resDir["error"] = "% Pcap replay target must be a switch port or endpoint"
    return resDir
  end
  factor = 1
  if speed \= "fast" & speed \= "recorded" then do
    parse var speed factor "x"
    if \factor~datatype("W") | factor < 1 then do
      resDir["error"] = "% Invalid pcap replay speed" speed
      return resDir
    end
  end
  prevTs = .nil; digestSeed = file speed filter
  do f over r["frames"]
    match = self~filterMatch(f, filter)
    if match~left(1) = "%" then do
      resDir["error"] = match
      return resDir
    end
    if \match then iterate
    numeric digits 20
    ts = f["tsSec"] * 1000000 + f["tsFrac"]
    if r["resolution"] = "nano" then ts = f["tsSec"] * 1000000 + f["tsFrac"] % 1000
    if speed \= "fast", prevTs \= .nil, sw \= .nil then do
      deltaTicks = ((ts - prevTs) / 1000 / factor + 0.5) % 1
      if deltaTicks > 100000 then deltaTicks = 100000
      do t = 1 to deltaTicks; sw~advanceTick; end
    end
    prevTs = ts
    proto = f["proto"]
    if proto~left(3) = "ip-" | proto~left(10) = "ethertype-" then proto = "ip"
    payloadToken = "pcap"f["index"]
    if proto = "tcp", f["srcPort"] > 0 then do
      fl = f["tcpFlags"]~translate("+", " ")
      if fl = "" then fl = "-"
      hx = f["payloadHex"]; if hx = "" then hx = "-"
      payloadToken = "TCP1" f["srcPort"] f["tcpSeq"] f["tcpAck"] fl -
        8192 hx
    end
    if endpoint \= .nil then do
      frame = .directory~new
      frame["srcMac"] = f["srcMac"]; frame["dstMac"] = f["dstMac"]
      frame["vlan"] = f["vlan"]; frame["proto"] = proto
      frame["srcIp"] = f["srcIp"]; frame["dstIp"] = f["dstIp"]
      frame["dstPort"] = f["dstPort"]; frame["size"] = f["inclLen"]
      frame["payload"] = payloadToken
      decision = endpoint~receiveFrame(frame)
    end
    else do
      decision = sw~injectFrame(f["srcMac"], f["dstMac"], portName, -
        f["vlan"], proto, f["srcIp"], f["dstIp"], f["dstPort"], -
        f["inclLen"], payloadToken)
      sw~record("PCAP-REPLAY" file "frame" f["index"] decision)
    end
    resDir["decisions"]~append("#"f["index"] decision)
    resDir["count"] = resDir["count"] + 1
    digestSeed = digestSeed "|" f["rawHex"] decision
  end
  resDir["digest"] = .Pcap~hash(digestSeed)
  resDir["ok"] = .true
  resDir["summary"] = "Pcap replay" file "frames" resDir["count"] -
    "speed" speed "digest" resDir["digest"]
  if filter \= "" then resDir["summary"] = resDir["summary"] "filter" filter
  return resDir

::class PcapCapture public
/* Capture egress frames from a switch to a pcap file on stop. */
::method init
  expose file frames
  use arg file
  frames = .array~new
::method file; expose file; return file
::method frames; expose frames; return frames
::method count; expose frames; return frames~items
::method recordEgress
  expose frames
  use arg tick, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload, tagged
  spec = .directory~new
  spec["srcMac"] = src; spec["dstMac"] = dst
  spec["vlan"] = 0; if tagged then spec["vlan"] = vlan
  spec["proto"] = proto; spec["srcIp"] = srcIp; spec["dstIp"] = dstIp
  spec["srcPort"] = 0; spec["dstPort"] = dstPort
  spec["payload"] = payload
  if payload = "" | payload = .nil then spec["payload"] = "capture"
  if proto = "tcp", payload~left(5) = "TCP1 " then do
    parse var payload . sport seq ackn flags win hex
    spec["srcPort"] = sport; spec["tcpSeq"] = seq
    spec["tcpAck"] = ackn; spec["tcpWindow"] = win
    spec["tcpFlags"] = flags~translate(" ", "+")
    if hex = "-" then spec["payloadHex"] = "00"
    else spec["payloadHex"] = hex
    spec["payload"] = ""
  end
  raw = .Pcap~buildFrame(spec)
  f = .directory~new
  f["rawHex"] = raw; f["tsSec"] = tick; f["tsFrac"] = 0
  f["origLen"] = raw~length / 2
  frames~append(f)
  return "captured" frames~items
::method stop
  expose file frames
  out = .Pcap~write(file, frames, "little micro")
  return out "digest" .Pcap~hash(frames~items file)
