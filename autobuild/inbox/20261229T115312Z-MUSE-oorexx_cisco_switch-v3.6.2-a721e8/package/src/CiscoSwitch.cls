/* CiscoSwitch.cls - deterministic Cisco IOS-style switch emulator.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Clean room: CLI shapes from general knowledge, no Cisco code or
   manual text. The emulator holds state; unknown or ambiguous
   commands are refused by name, never improvised. */

::class CiscoSwitch public
::method init
  expose hostname secretHash vlans ifaces macs acls startupFile framesIn journal recording segments delivering connections tick delayed connectors cliSession users bannerMotd bannerLogin loginLocal -
    bridgePriority bridgeMacExplicit stpVlanPriority stpState stpSignature stpTcCount bpduJournal bpduCount -
    vtpDomain vtpMode vtpVersion vtpPasswordHash vtpRevision vtpEvents vtpCounters vtpConflictSig vtpPasswordSig vtpSyncSig -
    loadBalance errRecoveryInterval controlSyncing captureSink -
    defaultGateway startupText logBuffer vlanDat vlanDatOnly debugAll -
    reloadAtTick domainLookup logSync ipRouting macFormat -
    vtyAccessClass vtyTransport rsaKeys servicePwEnc enablePassword -
    domainName rsaModulus sshVersion hwMac consoleBaud consoleExecTimeout consoleCable consoleFormat -
    clockBase clockSetAtTick configRegister poeBudget flashImage -
    bootConfigRegister rommon bootloop bootImage natRule aaaConfig httpConfig tftpServers dhcpOption150 bootTftp flashFiles tftpSeed -
    stpMode arpEntries dhcpSnoop dhcpSnoopVlans dhcpBindings -
    daiVlans spanSource spanDest spanSink cefEnabled cefTable -
    timestampsVerbose vrfs igmpGroups igmpQuerierTick -
    igmpSnooping mroutes mlsQos policyMaps policyCounters -
    vtyRanges sessions nextSessionId configExclusive -
    configLockSession maxVtySessions cmeModule aaaModule model webGuiModule ipv6Module snmpModule snmpConfig snmpPending arpPending haModule redundancyMode stackPriority stackMember hsrpHellos hsrpSeen hsrpSyncing localPending stpFingerprint stpDirty
  hostname = "Switch"; secretHash = ""; startupFile = ""; framesIn = 0
  users = .directory~new; bannerMotd = ""; bannerLogin = ""; loginLocal = .false
  journal = .array~new; recording = .true; segments = .directory~new; delivering = .false
  connections = .directory~new; tick = 0; delayed = .array~new
  connectors = .directory~new; cliSession = .nil
  vlans = .directory~new; vlans[1] = "default"
  macs = .directory~new; acls = .directory~new
  bridgePriority = 32768; bridgeMacExplicit = ""
  stpVlanPriority = .directory~new; stpState = .directory~new
  stpSignature = ""; stpTcCount = 0; bpduJournal = .array~new; bpduCount = 0
  stpFingerprint = ""; stpDirty = .true
  vtpDomain = ""; vtpMode = "server"; vtpVersion = 2; vtpPasswordHash = ""
  vtpRevision = 0; vtpEvents = .array~new; vtpConflictSig = ""; vtpPasswordSig = ""; vtpSyncSig = ""
  vtpCounters = self~dirOf("sent",0,"received",0,"applied",0,"conflicts",0,"passwordMismatch",0)
  loadBalance = "src-dst-mac"; errRecoveryInterval = 0; controlSyncing = .false; captureSink = .nil
  defaultGateway = ""; startupText = ""; logBuffer = .array~new
  vlanDat = .directory~new; vlanDatOnly = .directory~new
  debugAll = .false; reloadAtTick = -1; domainLookup = .true
  logSync = .false; ipRouting = .false; macFormat = "dot"
  vtyAccessClass = ""; vtyTransport = "all"; rsaKeys = .false
  domainName = ""; rsaModulus = 0; sshVersion = 0
  consoleBaud = 9600; consoleExecTimeout = 0; consoleCable = .nil
  consoleFormat = "8N1/none"
  if .local["CISCO_HW_COUNTER"] = .nil then .local["CISCO_HW_COUNTER"] = 0
  .local["CISCO_HW_COUNTER"] = .local["CISCO_HW_COUNTER"] + 1
  hwMac = "0011.2233."right((.local["CISCO_HW_COUNTER"])~d2x,4,"0")
  servicePwEnc = .false; enablePassword = ""
  clockBase = ""; clockSetAtTick = -1
  configRegister = "0x2102"; bootConfigRegister = "0x2102"
  rommon = .false; bootloop = .false; bootImage = ""
  natRule = ""; aaaConfig = .directory~new; httpConfig = .directory~new
  tftpServers = .array~new; dhcpOption150 = ""; bootTftp = ""
  flashFiles = .directory~new; flashFiles["c2960-lanbase.bin"] = "IOS-IMAGE-TOKEN c2960"
  tftpSeed = 1
  poeBudget = 370
  flashImage = "cisco-switch-emulator-v2.7.bin"
  stpMode = "pvst"; arpEntries = .directory~new
  dhcpSnoop = .false; dhcpSnoopVlans = .directory~new
  dhcpBindings = .directory~new; daiVlans = .directory~new
  spanSource = ""; spanDest = ""; spanSink = .nil
  cefEnabled = .true; cefTable = ""
  timestampsVerbose = .false
  vrfs = .directory~new; igmpGroups = .directory~new
  igmpQuerierTick = -9999; igmpSnooping = .true
  mroutes = .directory~new; mlsQos = .false
  policyMaps = .directory~new; policyCounters = .directory~new
  vtyRanges = .directory~new
  vtyRanges["0-4"] = self~dirOf("execTimeout",0,"transport","","accessClass","","loginLocal",.false)
  vtyRanges["5-15"] = self~dirOf("execTimeout",0,"transport","","accessClass","","loginLocal",.false)
  sessions = .array~new; nextSessionId = 1
  configExclusive = .false; configLockSession = .nil
  maxVtySessions = 16; cmeModule = .nil; aaaModule = .nil
  model = "3560"; webGuiModule = .nil; ipv6Module = .nil
  snmpModule = .nil; snmpPending = .nil; arpPending = .nil
  haModule = .nil; redundancyMode = "sso"; stackPriority = 1; stackMember = 1
  hsrpHellos = .directory~new; hsrpSeen = .directory~new; hsrpSyncing = .false
  localPending = .nil; stpFingerprint = ""; stpDirty = .true
  snmpConfig = .directory~new
  snmpConfig["communities"] = .directory~new
  snmpConfig["hosts"] = .array~new
  snmpConfig["location"] = ""; snmpConfig["contact"] = ""
  snmpConfig["trapsEnabled"] = .false
  ifaces = .array~new
  do i = 1 to 24
    ifaces[i] = self~newIface("GigabitEthernet0/"i, "Gi0/"i, "access", 1)
  end
  ifaces[25] = self~newIface("Vlan1", "Vl1", "svi", 1)
  do f over ifaces; connections[f["name"]] = .NetworkConnection~new(f["name"], f["mode"]); end
::method newIface
  use arg name, short, mode, vlan
  return self~dirOf("name",name, "short",short, "desc","", "mode",mode, -
    "vlan",vlan, "trunk","all", "up",.true, "portfast",.false, -
    "ip","", "mask","", "aclIn","", "aclOut","", -
    "stpPortPriority",128, "stpCost",0, "bpduGuard",.false, "rootGuard",.false, -
    "channelGroup",0, "channelMode","", "dtpNonegotiate",.false, -
    "psEnabled",.false, "psMax",1, "psSticky",.false, -
    "psViolation","shutdown", "psMacs",.directory~new, -
    "psViolations",0, "errDisabled",.false, "errReason","", "errTick",-1, -
    "nativeVlan",1, "duplex","auto", "speed","auto", -
    "poeMode","auto", "poeWatts",0, "mtu",1500, -
    "dhcpTrust",.false, "daiTrust",.false, -
    "hsrpGroup",0, "hsrpVip","", "hsrpPriority",100, -
    "hsrpPreempt",.false, "hsrpProto","hsrp", "hsrpTrack","", -
    "hsrpTrackDecrement",10, "hsrpHello",3, "hsrpHold",10, -
    "hsrpPreemptDelay",0, "hsrpState","Init", "hsrpPeerHost","", -
    "hsrpPeerPri",-1, "hsrpPeerState","", "hsrpHelloTx",0, "hsrpHelloRx",0, -
    "hsrpGarps",0, "hsrpPreemptSince",-1, "hsrpLastActiveTick",-1, "vrf","", -
    "stormLevel",0, "stormAction","", "stormCount",0, -
    "servicePolicy","", "qosTrust","", "sfpMedia","", -
    "voiceVlan",0, "cdpEnabled",.true, "natRole","")
::method dirOf
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = arg(i+1); end
  return d
::method hostname; expose hostname; return hostname
::method name; expose hostname; return hostname
::method setHostname; expose hostname; use arg hostname
::method defaultGateway; expose defaultGateway; return defaultGateway
::method setDefaultGateway; expose defaultGateway; use arg defaultGateway
::method vlanDat; expose vlanDat; return vlanDat
::method vlanDatOnly; expose vlanDatOnly; return vlanDatOnly
::method debugAll; expose debugAll; return debugAll
::method setDebugAll; expose debugAll; use arg debugAll
::method reloadAtTick; expose reloadAtTick; return reloadAtTick
::method setReloadAtTick; expose reloadAtTick; use arg reloadAtTick
::method domainLookup; expose domainLookup; return domainLookup
::method setDomainLookup; expose domainLookup; use arg domainLookup
::method logSync; expose logSync; return logSync
::method setLogSync; expose logSync; use arg logSync
::method ipRouting; expose ipRouting; return ipRouting
::method setIpRouting; expose ipRouting; use arg ipRouting
::method macFormat; expose macFormat; return macFormat
::method setMacFormat; expose macFormat; use arg macFormat
::method vtyAccessClass; expose vtyAccessClass; return vtyAccessClass
::method setVtyAccessClass; expose vtyAccessClass; use arg vtyAccessClass
::method vtyTransport; expose vtyTransport; return vtyTransport
::method setVtyTransport; expose vtyTransport; use arg vtyTransport
::method rsaKeys; expose rsaKeys; return rsaKeys
::method setRsaKeys; expose rsaKeys; use arg rsaKeys
::method domainName; expose domainName; return domainName
::method setDomainName; expose domainName; use arg domainName
::method rsaModulus; expose rsaModulus; return rsaModulus
::method setRsaModulus; expose rsaModulus; use arg rsaModulus
::method sshVersion; expose sshVersion; return sshVersion
::method setSshVersion; expose sshVersion; use arg sshVersion
::method registerTftp
  expose tftpServers; use arg server
  dup = ""
  do s over tftpServers
    if s~ipAddress = server~ipAddress, s~macAddress = server~macAddress then -
      dup = "% Duplicate TFTP server" server~ipAddress server~macAddress "ARP flap; transfers race seeded"
  end
  tftpServers~append(server)
  if dup \= "" then return dup
  return "tftp server" server~name server~ipAddress "registered; no authentication"
::method tftpServers; expose tftpServers; return tftpServers
::method pickTftp
  expose tftpServers tftpSeed; use arg host
  cands = .array~new
  do s over tftpServers
    if host = "" | s~ipAddress = host | s~name = host then cands~append(s)
  end
  if cands~items = 0 then return .nil
  tftpSeed = tftpSeed + 1
  return cands[(tftpSeed // cands~items) + 1]
::method dhcpOption150; expose dhcpOption150; return dhcpOption150
::method setDhcpOption150; expose dhcpOption150; use arg dhcpOption150
::method setBootTftp; expose bootTftp; use arg bootTftp
::method bootTftp; expose bootTftp; return bootTftp
::method flashFiles; expose flashFiles; return flashFiles
::method natRule; expose natRule; return natRule
::method setNatRule; expose natRule; use arg natRule
::method aaaConfig; expose aaaConfig; return aaaConfig
::method httpConfig; expose httpConfig; return httpConfig
::method importConfig
  /* config import parser: apply line by line, unknown/refused
     lines collected by name, never silently dropped */
  expose recording
  use arg text
  wasRec = recording; recording = .false
  sess = .CiscoSession~new(self); sess~mode = "enable"; sess~setPrivilege(15)
  sess~exec("configure terminal")
  applied = 0; refused = .array~new
  do raw over text~makeArray("0a"x)
    line = raw~strip
    if line = "" | line = "!" | line = "end" then iterate
    if line~left(1) = "!" then iterate
    if line~left(16) = "enable secret 5 " then do
      self~setSecretHash(line~word(4)); applied = applied + 1; iterate
    end
    out = sess~exec(line)
    if out~left(1) = "%" then refused~append(line "=>" out)
    else applied = applied + 1
  end
  recording = wasRec
  self~controlSync("import config")
  o = "Config import: applied" applied "refused" refused~items
  do r over refused; o = o || "0a"x || "REFUSED" r; end
  return o
::method importConfigFile
  use arg path
  if stream(path,"c","query exists") = "" then -
    return "% Config import: file not found" path
  st = .stream~new(path)
  text = st~charin(, st~chars); st~close
  return self~importConfig(text)
::method hwMac; expose hwMac; return hwMac
::method setHwMac; expose hwMac; use arg hwMac
::method managementMac; expose hwMac; return hwMac
::method managementIp
  f = self~ifaceByName("Vlan1")
  if f = .nil then return ""
  if \f["up"] then return ""
  return f["ip"]
::method consoleBaud; expose consoleBaud; return consoleBaud
::method setConsoleBaud; expose consoleBaud; use arg consoleBaud
::method consoleExecTimeout; expose consoleExecTimeout; return consoleExecTimeout
::method setConsoleExecTimeout; expose consoleExecTimeout; use arg consoleExecTimeout
::method consoleCable; expose consoleCable; return consoleCable
::method consoleFormat; expose consoleFormat; return consoleFormat
::method setConsoleFormat; expose consoleFormat; use arg consoleFormat
::method bootConfigRegister; expose bootConfigRegister; return bootConfigRegister
::method setBootState
  expose bootConfigRegister rommon bootloop; use arg bootConfigRegister, rommon, bootloop
::method rommon; expose rommon; return rommon
::method bootloop; expose bootloop; return bootloop
::method bootImage; expose bootImage; return bootImage
::method setBootImage; expose bootImage; use arg bootImage
::method configRegisterValue
  expose configRegister
  return configRegister~substr(3)~x2d
::method regBit
  /* exact 16-bit config-register bit test, mask = 2^bit */
  use arg bit
  numeric digits 20
  return (self~configRegisterValue // (2 ** (bit + 1))) >= (2 ** bit)
::method breakDisabled
  /* bit 8 (0x0100): break key ignored during boot */
  return self~regBit(8)
::method ignoreNvram
  /* bit 6 (0x0040): ignore NVRAM/startup-config, e.g. 0x2142 */
  return self~regBit(6)
::method bootFallback
  /* bit 13 (0x2000): fall back if boot image fails */
  return self~regBit(13)
::method bootField
  /* bits 0-3 */
  return self~configRegisterValue // 16
::method configRegisterDecode
  use arg reg
  if arg(1,"O") then reg = self~configRegister
  saved = self~configRegister
  self~setConfigRegister(reg)
  baud = self~baudForConfigRegister(reg)
  out = reg "boot-field" self~bootField -
    "ignore-NVRAM(bit6)" self~ignoreNvram -
    "break-disable(bit8)" self~breakDisabled -
    "baud-bits12/11/5" self~regBit(12)"/"self~regBit(11)"/"self~regBit(5) -
    "=" baud "fallback(bit13)" self~bootFallback
  self~setConfigRegister(saved)
  return out
::method enterRommon
  expose rommon
  rommon = .true
  self~logMsg("%SYS-5-ROMMON: break interrupt to ROMMON")
  return "Break interrupt: ROMMON (boot/confreg/reset only)"
::method showVersionText
  expose hostname configRegister bootConfigRegister consoleBaud consoleFormat hwMac rommon bootloop
  o = "Cisco IOS emulator v2.7 (ooRexx, clean room)" || "0a"x || -
    hostname "uptime deterministic, 24x GigabitEthernet, digest" self~digest || "0a"x || -
    "Configuration register is" bootConfigRegister
  if configRegister \= bootConfigRegister then -
    o = o "(will be" configRegister "at next reload; no write memory needed)"
  o = o "(console baud" consoleBaud "format" consoleFormat "hw" hwMac")"
  o = o || "0a"x || "Active register decode:" self~configRegisterDecode(bootConfigRegister)
  if configRegister \= bootConfigRegister then -
    o = o || "0a"x || "Pending register decode:" self~configRegisterDecode(configRegister)
  if rommon then o = o || "0a"x || "% In ROMMON (boot field 0 or break interrupt)"
  if bootloop then o = o || "0a"x || "% Bootloop: bad image, break disabled (bit 8), cannot interrupt"
  return o
::method baudForConfigRegister
  /* baud bits 12/11/5 table:
     0/0/0=9600 0/0/1=4800 0/1/0=2400 0/1/1=1200
     1/0/0=19200 1/0/1=38400 1/1/0=57600 1/1/1=115200
     e.g. 0x2102=9600, 0x3922=115200 */
  use arg reg
  v = reg~substr(3)~x2d
  numeric digits 20
  b12 = (v // 8192) >= 4096
  b11 = (v // 4096) >= 2048
  b5 = (v // 64) >= 32
  select
    when \b12 & \b11 & \b5 then return 9600
    when \b12 & \b11 & b5 then return 4800
    when \b12 & b11 & \b5 then return 2400
    when \b12 & b11 & b5 then return 1200
    when b12 & \b11 & \b5 then return 19200
    when b12 & \b11 & b5 then return 38400
    when b12 & b11 & \b5 then return 57600
    otherwise return 115200
  end
::method attachConsoleCable
  expose consoleCable; use arg cable
  if consoleCable \= .nil then -
    return "% Console port in use by" consoleCable~adminName -
      "(only one console session; disconnect it first)"
  consoleCable = cable
  return "console attached"
::method detachConsoleCable
  expose consoleCable; use arg cable
  if consoleCable == cable then consoleCable = .nil
  return "console detached"
::method reachableSwitches
  seen = .directory~new; queue = .array~of(self)
  seen[self~hwMac] = self
  do while queue~items > 0
    cur = queue[1]; queue~delete(1)
    do pname over cur~connectors~allIndexes
      conn = cur~connectors[pname]
      if \cur~linkUp(conn) then iterate
      peer = conn~peerOf(cur, pname)
      if peer = .nil then iterate
      if peer~kind \= "switch-port" then iterate
      psw = peer~switch
      if \seen~hasIndex(psw~hwMac) then do
        seen[psw~hwMac] = psw; queue~append(psw)
      end
    end
  end
  out = .array~new
  do k over seen~allIndexes~sort; out~append(seen[k]); end
  return out
::method duplicateMgmtPeers
  ip = self~managementIp
  out = .array~new
  if ip = "" then return out
  do psw over self~reachableSwitches
    if psw == self then iterate
    if psw~managementIp = ip then out~append(psw)
  end
  return out
::method checkDuplicateMgmt
  ip = self~managementIp
  peers = self~duplicateMgmtPeers
  if peers~items = 0 then return ""
  msg = "%IP-4-DUPADDR: Duplicate address" ip "on Vlan1, sourced by" -
    peers[1]~managementMac "(this box" self~managementMac")"
  self~logMsg(msg)
  return msg
::method removeStaticArp
  expose arpEntries; use arg ip
  if \arpEntries~hasIndex(ip) then return "% No ARP entry for" ip
  wasStatic = arpEntries[ip]["type"] = "ARPA-static"
  arpEntries~remove(ip)
  if wasStatic then return "static arp" ip "removed (no arp)"
  return "arp" ip "removed"
::method vtyRangeKeys
  /* config-line range -> canonical ranges it covers: 0-15 is both
     the 0-4 and 5-15 ranges; anything else is itself. This is the
     accidental-telnet hole: hardening 0-4 leaves 5-15 untouched. */
  use arg curLine
  if curLine = "0-15" then return .array~of("0-4","5-15")
  return .array~of(curLine)
::method effectiveTransport
  expose vtyRanges; use arg rangeKey
  t = ""
  if vtyRanges~hasIndex(rangeKey) then t = vtyRanges[rangeKey]["transport"]
  if t = "" then return "all"
  return t
::method rangeForVtyLine
  use arg n
  if n <= 4 then return "0-4"
  return "5-15"
::method showIpSsh
  expose sshVersion rsaKeys rsaModulus domainName hostname
  if \rsaKeys then return "SSH Disabled - version 1.99 (no RSA keys; crypto key generate rsa required)" || "0a"x || -
    "Authentication timeout: 120 secs; Authentication retries: 3"
  v = sshVersion; if v = 0 then v = "1.99"
  return "SSH Enabled - version" v || "0a"x || -
    "Authentication timeout: 120 secs; Authentication retries: 3" || "0a"x || -
    "RSA modulus" rsaModulus "key" hostname"."domainName
::method hardeningAudit
  /* deterministic audit: flags telnet left open on any VTY range,
     including the default transport input all nobody typed */
  expose vtyRanges users sessions sshVersion rsaKeys rsaModulus domainName
  o = .array~new; fails = 0; warns = 0
  o~append("Hardening audit (telnet -> SSH):")
  do r over .array~of("0-4","5-15")
    e = vtyRanges[r]; t = self~effectiveTransport(r)
    if t = "all" | t = "telnet" then do
      fails = fails + 1
      src = "transport input" t
      if e["transport"] = "" then src = "default transport input all (never configured)"
      o~append("FAIL telnet open on line vty" r "("src")")
    end
    else o~append("ok   telnet closed on line vty" r "(transport input" t")")
    if \e["loginLocal"] then do
      fails = fails + 1
      o~append("FAIL line vty" r "has no login local")
    end
    else o~append("ok   line vty" r "login local")
    if e["execTimeout"] = 0 then do
      warns = warns + 1
      o~append("WARN line vty" r "exec-timeout 0 0 (sessions never idle out)")
    end
  end
  if domainName = "" then do; fails = fails + 1; o~append("FAIL no ip domain-name (RSA keys cannot be generated)"); end
  else o~append("ok   ip domain-name" domainName)
  if \rsaKeys then do; fails = fails + 1; o~append("FAIL no RSA keys (SSH cannot start)"); end
  else if rsaModulus < 2048 then do; warns = warns + 1; o~append("WARN RSA modulus" rsaModulus "below 2048"); end
  else o~append("ok   RSA modulus" rsaModulus)
  if sshVersion \= 2 then do; fails = fails + 1; o~append("FAIL ip ssh version is not 2 (current" sshVersion")"); end
  else o~append("ok   ip ssh version 2")
  priv15 = .false
  do uname over users~allIndexes; if users[uname]["priv"] = 15 then priv15 = .true; end
  if \priv15 then do; fails = fails + 1; o~append("FAIL no local username privilege 15 secret (SSH lockout risk)"); end
  else o~append("ok   local privilege 15 user exists")
  do sess over sessions
    if \sess~disconnected, sess~protocol = "telnet" then do
      fails = fails + 1
      o~append("FAIL lingering telnet session" sess~lineName "user" sess~username "(clear line" sess~lineName")")
    end
  end
  if fails = 0 then o~append("AUDIT PASS ("warns" warnings)")
  else o~append("AUDIT FAIL" fails "failures," warns "warnings")
  return o~makeString("L")
::method servicePwEnc; expose servicePwEnc; return servicePwEnc
::method setServicePwEnc; expose servicePwEnc; use arg servicePwEnc
::method enablePassword; expose enablePassword; return enablePassword
::method setEnablePassword; expose enablePassword; use arg enablePassword
::method clockBase; expose clockBase; return clockBase
::method configRegister; expose configRegister; return configRegister
::method setConfigRegister; expose configRegister; use arg configRegister
::method stpMode; expose stpMode; return stpMode
::method setStpMode; expose stpMode; use arg stpMode
::method arpEntries; expose arpEntries; return arpEntries
::method dhcpBindings; expose dhcpBindings; return dhcpBindings
::method showArp
  expose arpEntries
  o = "Protocol  Address          Age (min)  Hardware Addr   Type   Interface"
  do ip over arpEntries~allIndexes~sort
    e = arpEntries[ip]
    o = o || "0a"x || "Internet  "ip~left(17) "0" -
      self~formatMac(e["mac"])~left(16) e["type"]~left(7) e["interface"]
  end
  if arpEntries~items = 0 then o = o || "0a"x || "% ARP table empty"
  return o
::method clearArp
  expose arpEntries
  kept = .directory~new
  do ip over arpEntries~allIndexes
    if arpEntries[ip]["type"] = "ARPA-static" then kept[ip] = arpEntries[ip]
  end
  n = arpEntries~items - kept~items
  arpEntries = kept
  return "ARP cache cleared ("n "dynamic entries; static retained)"
::method showDhcpSnooping
  expose dhcpSnoop dhcpSnoopVlans dhcpBindings ifaces
  o = "DHCP snooping is" dhcpSnoop
  o = o || "0a"x || "DHCP snooping is configured on following VLANs:"
  vl = ""
  do v over dhcpSnoopVlans~allIndexes~sort; vl = vl v; end
  o = o vl
  do f over ifaces
    if f["dhcpTrust"] then o = o || "0a"x || f["name"] "trusted"
  end
  o = o || "0a"x || "Binding table:"
  do mac over dhcpBindings~allIndexes~sort
    b = dhcpBindings[mac]
    o = o || "0a"x || mac b["ip"] "vlan" b["vlan"] b["interface"] b["type"]
  end
  return o
::method showDai
  expose daiVlans ifaces
  o = "Dynamic ARP Inspection:"
  vl = ""
  do v over daiVlans~allIndexes~sort; vl = vl v; end
  o = o || "0a"x || "DAI enabled on VLANs:" vl
  do f over ifaces
    if f["daiTrust"] then o = o || "0a"x || f["name"] "arp-inspection trusted"
  end
  return o
::method showSpan
  expose spanSource spanDest spanSink
  if spanSource = "" then return "No monitor sessions configured"
  o = "Session 1"
  o = o || "0a"x || "  Source Ports: RX/TX" spanSource
  o = o || "0a"x || "  Destination Ports:" spanDest -
    "(normal traffic stopped on destination)"
  if spanSink \= .nil then -
    o = o || "0a"x || "  Mirrored capture file:" spanSink~file -
      "frames" spanSink~count
  return o
::method showCef
  expose cefEnabled cefTable
  if \cefEnabled then return "% CEF is disabled (ip cef off); process switching"
  current = self~showIpRoute
  if cefTable = "" then cefTable = current
  o = "CEF table (cached adjacency/FIB):" || "0a"x || cefTable
  if cefTable \= current then -
    o = o || "0a"x || "% CEF diverged from routing table (stale; clear ip cef to refresh)"
  return o
::method clearCef
  expose cefTable
  cefTable = self~showIpRoute
  return "CEF table refreshed from routing table"
::method setCefEnabled
  expose cefEnabled cefTable; use arg cefEnabled
  if cefEnabled then cefTable = self~showIpRoute
  return cefEnabled
::method cefEnabled; expose cefEnabled; return cefEnabled
::method timestampsVerbose; expose timestampsVerbose; return timestampsVerbose
::method setTimestampsVerbose
  expose timestampsVerbose; use arg timestampsVerbose
::method hsrpEnsure
  use arg f
  if f["hsrpState"] = .nil then do
    f["hsrpState"] = "Init"; f["hsrpPeerHost"] = ""; f["hsrpPeerPri"] = -1
    f["hsrpPeerState"] = ""; f["hsrpHelloTx"] = 0; f["hsrpHelloRx"] = 0
    f["hsrpGarps"] = 0; f["hsrpPreemptSince"] = -1
  end
  if f["hsrpLastActiveTick"] = .nil then f["hsrpLastActiveTick"] = -1
  return f
::method hsrpVlanFor
  use arg f
  if f["mode"] = "svi" | f["mode"] = "access" then return f["vlan"]
  if self~effectiveMode(f) = "trunk" then return f["nativeVlan"]
  return f["vlan"]
::method hsrpEligible
  use arg f
  self~hsrpEnsure(f)
  if f["hsrpGroup"] = 0 then return .false
  if \f["up"] | f["errDisabled"] then return .false
  if self~hsrpDownFor(f) then return .false
  return .true
::method hsrpTieKey
  /* HSRP tie-break: higher interface IP, then higher MAC */
  use arg ip, mac
  key = ""
  if ip = "" | ip = .nil then ip = "0.0.0.0"
  do part over ip~makeArray(".")
    if part~datatype("W") then key = key || right(part,3,"0")
    else key = key || "000"
  end
  return key || mac~upper
::method hsrpHelloDst
  use arg proto, group
  g = right(group~d2x,2,"0")
  if proto = "vrrp" then return .array~of("0100.5e00.0012","224.0.0.18",112)
  return .array~of("0100.0c07.ac"g,"224.0.0.2",1985)
::method nextHsrpRound
  if .local["FHRP_ROUND"] = .nil then .local["FHRP_ROUND"] = 0
  .local["FHRP_ROUND"] = .local["FHRP_ROUND"] + 1
  return .local["FHRP_ROUND"]
::method hsrpEgressPorts
  /* actual ports a hello for f leaves by: the interface itself
     for a physical/routed port, every forwarding port carrying
     the VLAN for an SVI. No connector/segment, no hello. */
  expose connectors segments
  use arg f, vlan
  out = .array~new
  cands = .array~new
  if f["mode"] = "svi" then do
    do pf over self~ifaces
      if pf["mode"] = "svi" then iterate
      if \self~isLogical(pf), pf["channelGroup"] > 0 then iterate
      cands~append(pf)
    end
  end
  else cands~append(f)
  do pf over cands
    if \pf["up"] | pf["errDisabled"] then iterate
    if f["mode"] = "svi", \self~portCarriesVlan(pf, vlan) then iterate
    if self~stpRoleFor(pf, vlan)["state"] = "blocking" then iterate
    portName = pf["name"]
    if self~isLogical(pf) then do
      member = self~chooseChannelMember(pf["channelGroup"], -
        self~hwMac, "0100.0c07.ac01", vlan, "udp", "", "", 1985)
      if member = .nil then iterate
      portName = member["name"]
    end
    if \connectors~hasIndex(portName), \segments~hasIndex(portName) then iterate
    out~append(.array~of(pf, portName))
  end
  return out
::method sendHsrpHello
  /* One hello frame out every eligible port. It traverses the
     port connection and the connector (faults live there), is
     flooded in its VLAN by receivers, and is recorded only by
     switches it actually reaches. Returns delivery strings. */
  expose connectors segments tick
  use arg f, proto, group, vip, priority, state, round, token
  if token = .nil then token = 0
  self~hsrpEnsure(f)
  vlan = self~hsrpVlanFor(f)
  dst = self~hsrpHelloDst(proto, group)
  srcIp = f["ip"]; if srcIp = "" then srcIp = "0.0.0.0"
  host = self~hostname~translate("____"," /|=")
  payload = "FHRP-HELLO proto="proto "group="group "vip="vip -
    "pri="priority "state="state "host="host "iface="f["name"] -
    "ip="srcIp "mac="self~hwMac "vlan="vlan "round="round "token="token
  out = .array~new
  do ep over self~hsrpEgressPorts(f, vlan)
    pf = ep[1]; portName = ep[2]
    if pf["aclOut"] \= "", -
       \self~aclCheck(pf["aclOut"], "udp", srcIp, dst[2], dst[3]) then do
      out~append(portName "DROP acl-out" pf["aclOut"] "hello not sent")
      iterate
    end
    verdict = self~connectionFor(portName)~traverse("out", -
      self~hwMac, dst[1], vlan, 64, tick)
    parse var verdict action rest
    if action = "DROP" then do
      out~append(portName "DROP" rest)
      iterate
    end
    f["hsrpHelloTx"] = f["hsrpHelloTx"] + 1
    egressVlan = vlan
    if self~effectiveMode(pf) = "trunk", pf["nativeVlan"] = vlan then -
      egressVlan = 0
    if connectors~hasIndex(portName) then do
      peer = connectors[portName]~deliver(self, portName, self~hwMac, -
        dst[1], egressVlan, "udp", srcIp, dst[2], dst[3], 64, payload)
      out~append(portName "->" peer)
    end
    if segments~hasIndex(portName) then do
      peer = segments[portName]~deliver(self, portName, self~hwMac, -
        dst[1], egressVlan, "udp", srcIp, dst[2], dst[3], 64, payload)
      out~append(portName "->vnet" peer)
    end
  end
  return out
::method receiveHsrpHello
  /* Called from injectFrameRaw after ingress/STP/ACL checks, so a
     hello that was dropped on the wire is never recorded. The
     frame still floods onward; duplicates are dropped by seq. */
  expose hsrpHellos hsrpSeen tick
  use arg payload, ingressName, vlan, srcMac
  info = .directory~new
  do tok over payload~makeArray(" ")
    parse var tok k "=" v
    if v \= "" then info[k] = v
  end
  if info["mac"] = .nil then return "DROP fhrp-hello malformed"
  seenKey = info["mac"]"|"info["proto"]"|"info["group"]"|"info["round"]
  if hsrpSeen~hasIndex(seenKey) then -
    return "DROP duplicate-fhrp-hello" info["host"] "round" info["round"]
  hsrpSeen[seenKey] = tick
  if hsrpSeen~items > 500 then hsrpSeen = .directory~new
  info["ingress"] = ingressName; info["rxVlan"] = vlan
  info["rxTick"] = tick; info["srcMac"] = srcMac
  key = info["proto"]"|"info["group"]"|"info["vip"]"|"info["mac"]
  hsrpHellos[key] = info
  do f over self~ifaces
    if f["hsrpGroup"] = info["group"], f["hsrpProto"] = info["proto"], -
       f["hsrpVip"] = info["vip"], info["mac"] \= self~hwMac then do
      self~hsrpEnsure(f)
      f["hsrpHelloRx"] = f["hsrpHelloRx"] + 1
    end
  end
  return ""
::method hsrpHeardPeers
  use arg f, round
  return self~hsrpHeardFor(f["hsrpProto"], f["hsrpGroup"], f["hsrpVip"], round)
::method hsrpHeardFor
  expose hsrpHellos
  use arg proto, group, vip, round
  out = .array~new
  do key over hsrpHellos~allIndexes
    info = hsrpHellos[key]
    if info["proto"] \= proto then iterate
    if info["group"] \= group then iterate
    if info["vip"] \= vip then iterate
    if info["mac"] = self~hwMac then iterate
    if round \= "", info["round"] \= round then iterate
    out~append(info)
  end
  return out
::method hsrpElect
  /* Directed election from hellos actually received this round.
     Two Actives resolve to the higher priority/tie-break even
     without preempt; a lone lower Active is only displaced by a
     preempting higher priority (after its delay). */
  expose tick
  use arg f, round
  self~hsrpEnsure(f)
  if \self~hsrpEligible(f) then do
    f["hsrpState"] = "Init"; f["hsrpPeerHost"] = ""
    f["hsrpPeerPri"] = -1; f["hsrpPeerState"] = ""
    return "Init"
  end
  myPri = self~hsrpEffectivePriority(f)
  myTie = self~hsrpTieKey(f["ip"], self~hwMac)
  peers = self~hsrpHeardPeers(f, round)
  bestPeer = .nil; activePeer = .nil
  do info over peers
    if bestPeer = .nil then bestPeer = info
    else if info["pri"] > bestPeer["pri"] then bestPeer = info
    else if info["pri"] = bestPeer["pri"], -
        self~hsrpTieKey(info["ip"], info["mac"]) > -
        self~hsrpTieKey(bestPeer["ip"], bestPeer["mac"]) then -
      bestPeer = info
    if info["state"] = "Active" then do
      if activePeer = .nil then activePeer = info
      else if info["pri"] > activePeer["pri"] then activePeer = info
      else if info["pri"] = activePeer["pri"], -
          self~hsrpTieKey(info["ip"], info["mac"]) > -
          self~hsrpTieKey(activePeer["ip"], activePeer["mac"]) then -
        activePeer = info
    end
  end
  if bestPeer = .nil then do
    f["hsrpPeerHost"] = ""; f["hsrpPeerPri"] = -1; f["hsrpPeerState"] = ""
  end
  else do
    f["hsrpPeerHost"] = bestPeer["host"]
    f["hsrpPeerPri"] = bestPeer["pri"]
    f["hsrpPeerState"] = bestPeer["state"]
  end
  newState = "Standby"
  if activePeer \= .nil then f["hsrpLastActiveTick"] = tick
  if activePeer = .nil then do
    /* No Active heard. Best candidate takes it immediately only
       on initial election (never heard an Active), when a peer
       is heard alive but not Active (resigned/stepped down), or
       on direct link loss to the peer. Otherwise the typed hold
       timer counts: standby waits hsrpHold ticks since the last
       Active hello before taking over (REQ-00016545 item 4:
       timers 1 8 means still Standby after 2 ticks). */
    iAmBest = .false
    if bestPeer = .nil then iAmBest = .true
    else if myPri > bestPeer["pri"] then iAmBest = .true
    else if myPri = bestPeer["pri"], -
        myTie > self~hsrpTieKey(bestPeer["ip"], bestPeer["mac"]) then -
      iAmBest = .true
    if iAmBest then do
      if f["hsrpState"] = "Active" then newState = "Active"
      else if bestPeer \= .nil then newState = "Active"
      else if f["hsrpLastActiveTick"] < 0 then newState = "Active"
      else if self~physicalDownFor(f) then newState = "Active"
      else if tick - f["hsrpLastActiveTick"] >= f["hsrpHold"] then -
        newState = "Active"
    end
  end
  else if myPri > activePeer["pri"] | (myPri = activePeer["pri"] & -
      myTie > self~hsrpTieKey(activePeer["ip"], activePeer["mac"])) then do
    if f["hsrpState"] = "Active" then newState = "Active"
    else if f["hsrpPreempt"] then do
      if f["hsrpPreemptSince"] < 0 then f["hsrpPreemptSince"] = tick
      if tick - f["hsrpPreemptSince"] >= f["hsrpPreemptDelay"] then -
        newState = "Active"
    end
  end
  if newState = "Active" then f["hsrpPreemptSince"] = -1
  if newState \= f["hsrpState"] then do
    old = f["hsrpState"]; f["hsrpState"] = newState
    self~logMsg("%"f["hsrpProto"]~upper"-6-STATECHANGE:" f["name"] -
      "Grp" f["hsrpGroup"] old "->" newState "pri" myPri -
      "peer" f["hsrpPeerHost"] f["hsrpPeerPri"] f["hsrpPeerState"])
    if newState = "Active" then self~hsrpGratuitousArp(f)
  end
  return f["hsrpState"]
::method hsrpGratuitousArp
  expose connectors segments tick
  use arg f
  if f["hsrpVip"] = "" then return ""
  vlan = self~hsrpVlanFor(f)
  vmac = self~hsrpVirtualMac(f)
  f["hsrpGarps"] = f["hsrpGarps"] + 1
  do ep over self~hsrpEgressPorts(f, vlan)
    pf = ep[1]; portName = ep[2]
    egressVlan = vlan
    if self~effectiveMode(pf) = "trunk", pf["nativeVlan"] = vlan then -
      egressVlan = 0
    if connectors~hasIndex(portName) then -
      connectors[portName]~deliver(self, portName, vmac, -
        "FFFF.FFFF.FFFF", egressVlan, "arp", f["hsrpVip"], -
        f["hsrpVip"], 0, 64, "arp-reply:"f["hsrpVip"]":"vmac)
    if segments~hasIndex(portName) then -
      segments[portName]~deliver(self, portName, vmac, -
        "FFFF.FFFF.FFFF", egressVlan, "arp", f["hsrpVip"], -
        f["hsrpVip"], 0, 64, "arp-reply:"f["hsrpVip"]":"vmac)
  end
  return "gratuitous-arp" f["hsrpVip"] vmac
::method hsrpSync
  /* Hello rounds over the real topology, like STP convergence:
     every switch in the reachable component sends hellos out its
     ports, receivers record only what arrives, then each elects
     from what it heard. A cut cable makes separate components,
     each electing its own Active: split brain, reproduced. On
     heal the hellos cross again and one steps down. */
  expose hsrpSyncing ifaces
  use arg reason
  if hsrpSyncing then return ""
  if .local["FHRP_SYNC_DEPTH"] = .nil then .local["FHRP_SYNC_DEPTH"] = 0
  if .local["FHRP_SYNC_DEPTH"] > 0 then return ""
  hasGroup = .false
  do f over ifaces; if f["hsrpGroup"] > 0 then hasGroup = .true; end
  nodes = self~componentSwitches
  if \hasGroup then do
    do sw over nodes
      do f over sw~ifaces; if f["hsrpGroup"] > 0 then hasGroup = .true; end
    end
  end
  if \hasGroup then return ""
  .local["FHRP_SYNC_DEPTH"] = .local["FHRP_SYNC_DEPTH"] + 1
  hsrpSyncing = .true
  do roundNo = 1 to 3
    round = self~nextHsrpRound
    do sw over nodes
      do f over sw~ifaces
        if f["hsrpGroup"] > 0, sw~hsrpEligible(f) then -
          sw~sendHsrpHello(f, f["hsrpProto"], f["hsrpGroup"], -
            f["hsrpVip"], sw~hsrpEffectivePriority(f), -
            f["hsrpState"], round)
      end
    end
    changed = .false
    do sw over nodes
      do f over sw~ifaces
        if f["hsrpGroup"] > 0 then do
          before = f["hsrpState"]
          sw~hsrpElect(f, round)
          if f["hsrpState"] \= before then changed = .true
        end
      end
    end
    if \changed then leave
  end
  hsrpSyncing = .false
  .local["FHRP_SYNC_DEPTH"] = .local["FHRP_SYNC_DEPTH"] - 1
  return "fhrp hello rounds converged ("reason")"
::method hsrpStateFor
  use arg f
  if f["hsrpGroup"] = 0 then return "disabled"
  self~hsrpEnsure(f)
  self~hsrpSync("show standby")
  return f["hsrpState"]
::method hsrpHellos; expose hsrpHellos; return hsrpHellos
::method hsrpDownFor
  /* FHRP eligibility: own shutdown/err-disable or a fault on the
     hello path. Peer shutdown is exactly the failover case, so it
     must not also disqualify the standby. */
  use arg f
  if self~connectionPhysicalDown(f["name"]) then return .true
  conn = self~connectorFor(f["name"])
  if conn \= .nil, conn~physicalDown then return .true
  return .false
::method hsrpEffectivePriority
  use arg f
  p = f["hsrpPriority"]
  if f["hsrpTrack"] \= "" then do
    tf = self~ifaceByName(f["hsrpTrack"])
    if tf = .nil | \tf["up"] | self~physicalDownFor(tf) then -
      p = p - f["hsrpTrackDecrement"]
  end
  if p < 0 then p = 0
  return p
::method hsrpVirtualMac
  use arg f
  g = right(f["hsrpGroup"]~d2x,2,"0")
  if f["hsrpProto"] = "vrrp" then return "0000.5e00.01"g
  return "0000.0c07.ac"g
::method setLocalPending
  expose localPending; use arg localPending
::method localPending; expose localPending; return localPending
::method fhrpGroupForVip
  /* HSRP/VRRP group interface owning vip in vlan, or .nil */
  use arg ip, vlan
  do f over self~ifaces
    if f["hsrpGroup"] > 0, f["hsrpVip"] = ip, f["up"], -
       self~hsrpVlanFor(f) = vlan then do
      self~hsrpEnsure(f); return f
    end
  end
  return .nil
::method fhrpGroupForVmac
  use arg mac, vlan
  do f over self~ifaces
    if f["hsrpGroup"] > 0, f["up"], self~hsrpVlanFor(f) = vlan, -
       self~hsrpVirtualMac(f)~upper = mac~upper then do
      self~hsrpEnsure(f); return f
    end
  end
  return .nil
::method localIfaceForIp
  /* addressed up SVI (in vlan) or routed port owning ip */
  use arg ip, vlan
  do f over self~ifaces
    if f["mode"] = "svi", f["ip"] = ip, ip \= "", f["up"], -
       f["vlan"] = vlan then return f
    if f["mode"] = "routed", f["ip"] = ip, ip \= "", f["up"] then -
      return f
  end
  return .nil
::method routeEgressFor
  /* longest-prefix connected route: up SVI/routed interface
     whose subnet contains ip, or .nil. No static-route CLI is
     modelled, so connected routes are the routing table. */
  use arg ip
  best = .nil; bestBits = -1
  do f over self~ifaces
    if (f["mode"] = "svi" | f["mode"] = "routed"), f["ip"] \= "", -
       f["mask"] \= "", f["up"], self~ipInIfaceSubnet(ip, f) then do
      bits = self~maskBitsOf(f["mask"])
      if bits > bestBits then do; bestBits = bits; best = f; end
    end
  end
  return best
::method egressMacFor
  /* source MAC for frames this switch originates/routes out f:
     the virtual MAC while this switch is the group's Active,
     else its hardware MAC */
  use arg f
  if f["hsrpGroup"] > 0 then do
    self~hsrpEnsure(f)
    if f["hsrpState"] = "Active" then return self~hsrpVirtualMac(f)
  end
  return self~hwMac
::method registerHa
  expose haModule; use arg haModule
  return "HA module loaded" haModule~class
::method haModule; expose haModule; return haModule
::method redundancyMode; expose redundancyMode; return redundancyMode
::method setRedundancyMode
  expose redundancyMode; use arg m
  m = m~lower
  if m \= "sso" & m \= "rpr" then return "% Invalid redundancy mode" m "(sso|rpr)"
  redundancyMode = m; return ""
::method stackPriority; expose stackPriority; return stackPriority
::method setStackPriority; expose stackPriority; use arg stackPriority; return ""
::method stackMember; expose stackMember; return stackMember
::method setStackMember; expose stackMember; use arg stackMember; return ""
::method showRedundancy
  expose hostname redundancyMode haModule
  o = "Redundancy on" hostname "mode" redundancyMode -
    "(dual supervisor; SSO stateful, RPR reloads)"
  if haModule \= .nil then o = o || "0a"x || haModule~show
  else o = o || "0a"x || "Supervisor 5: Active  Supervisor 6: Standby (synced)"
  return o
::method showSwitchStack
  expose hostname stackMember stackPriority haModule
  o = "Switch/Stack on" hostname || "0a"x || -
    "Switch" stackMember "Role Master priority" stackPriority "state Ready"
  if haModule \= .nil then o = o || "0a"x || haModule~show
  return o
::method spanDestName; expose spanDest; return spanDest
::method spanSourceName; expose spanSource; return spanSource
::method setSpan
  expose spanSource spanDest spanSink; use arg what, value
  if what = "source" then spanSource = value
  if what = "dest" then spanDest = value
  if what = "file" then spanSink = .PcapCapture~new(value)
  return "monitor session 1" what value
::method stopSpan
  expose spanSource spanDest spanSink
  out = "Monitor session 1 removed"
  if spanSink \= .nil then out = out";" spanSink~stop
  spanSource = ""; spanDest = ""; spanSink = .nil
  return out
::method spanMirror
  expose spanSource spanSink tick
  use arg ing, decision, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload
  if spanSink = .nil | spanSource = "" then return ""
  if ing["name"] = spanSource | self~decisionEgresses(decision, spanSource) then -
    spanSink~recordEgress(tick, src, dst, vlan, proto, srcIp, dstIp, -
      dstPort, size, payload, .false)
  return ""
::method learnArp
  expose arpEntries; use arg ip, mac, ifName
  if arpEntries~hasIndex(ip), arpEntries[ip]["type"] = "ARPA-static" then -
    return ""
  arpEntries[ip] = self~dirOf("mac",mac~upper,"type","ARPA","interface",ifName)
  return ""
::method addStaticArp
  expose arpEntries; use arg ip, mac
  arpEntries[ip] = self~dirOf("mac",mac~upper,"type","ARPA-static","interface","static")
  return "static arp" ip mac~upper
::method dhcpSnoopOn
  expose dhcpSnoop dhcpSnoopVlans; use arg vlan
  return dhcpSnoop & dhcpSnoopVlans~hasIndex(vlan)
::method daiOn
  expose daiVlans; use arg vlan
  return daiVlans~hasIndex(vlan)
::method learnDhcpBinding
  expose dhcpBindings; use arg payload, dstMac, vlan, ifName
  parse var payload . ":" offered ":" .
  dhcpBindings[dstMac~upper] = self~dirOf("ip",offered,"vlan",vlan, -
    "interface",ifName,"type","dhcp-snooping")
  return ""
::method addDhcpBinding
  expose dhcpBindings; use arg mac, ip, vlan, ifName
  dhcpBindings[mac~upper] = self~dirOf("ip",ip,"vlan",vlan, -
    "interface",ifName,"type","static")
  return "arp inspection binding" mac ip "vlan" vlan ifName
::method arpBindingValid
  expose dhcpBindings; use arg mac, ip, vlan
  if \dhcpBindings~hasIndex(mac~upper) then return .false
  b = dhcpBindings[mac~upper]
  return b["ip"] = ip & b["vlan"] = vlan
::method setDhcpSnoop
  expose dhcpSnoop dhcpSnoopVlans; use arg on, vlan
  if vlan = "" then dhcpSnoop = on
  else if on then dhcpSnoopVlans[vlan] = 1
  else if dhcpSnoopVlans~hasIndex(vlan) then dhcpSnoopVlans~remove(vlan)
  return "dhcp snooping" on vlan
::method setDai
  expose daiVlans; use arg on, vlan
  if on then daiVlans[vlan] = 1
  else if daiVlans~hasIndex(vlan) then daiVlans~remove(vlan)
  return "arp inspection" on vlan
::method vrfs; expose vrfs; return vrfs
::method addVrf
  expose vrfs; use arg name
  vrfs[name] = 1; return "ip vrf" name
::method showIpRouteVrf
  expose ifaces vrfs; use arg name
  if \vrfs~hasIndex(name) then return "% VRF" name "not configured"
  o = "Routing Table:" name
  do f over ifaces
    if f["vrf"] = name, f["ip"] \= "" then -
      o = o || "0a"x || "C    "self~networkOf(f["ip"],f["mask"])"/"self~maskBitsOf(f["mask"]) "is directly connected," f["name"]
  end
  return o
::method pingVrf
  expose ifaces vrfs; use arg name, ip
  if \vrfs~hasIndex(name) then return "% VRF" name "not configured"
  do f over ifaces
    if f["vrf"] = name, f["ip"] = ip then -
      return "PING vrf" name ip "success (own SVI)"
  end
  return "PING vrf" name ip "failed (isolated: no route in VRF" name")"
::method showIgmpGroups
  expose igmpGroups igmpQuerierTick tick
  o = "IGMP snooping groups (querier last tick" igmpQuerierTick "now" tick")"
  do g over igmpGroups~allIndexes~sort
    e = igmpGroups[g]
    o = o || "0a"x || g "vlan" e["vlan"] "ports" e["ports"] "age-ticks" (tick-e["tick"])
  end
  if igmpGroups~items = 0 then o = o || "0a"x || "% no groups (multicast silently dies)"
  return o
::method showMroute
  expose mroutes
  o = "IP multicast routing table"
  do g over mroutes~allIndexes~sort
    o = o || "0a"x || "("mroutes[g]["src"]"," g") RPF interface" mroutes[g]["rpf"]
  end
  return o
::method addMroute
  expose mroutes; use arg group, src, rpf
  mroutes[group] = self~dirOf("src",src,"rpf",rpf)
  return "ip mroute" group src rpf
::method setMlsQos; expose mlsQos; use arg mlsQos
::method mlsQos; expose mlsQos; return mlsQos
::method showMlsQos
  expose mlsQos ifaces
  o = "QoS is" mlsQos
  do f over ifaces
    if f["qosTrust"] \= "" then do
      eff = f["qosTrust"]; if \mlsQos then eff = "untrusted (mls qos off: trust ignored)"
      o = o || "0a"x || f["name"] "trust" f["qosTrust"] "effective" eff
    end
  end
  return o
::method addPolicyMap
  expose policyMaps; use arg name
  policyMaps[name] = 1; return "policy-map" name
::method showPolicyMapInterface
  expose policyCounters; use arg ifName
  f = self~ifaceByName(ifName)
  if f = .nil then return "% Invalid interface" ifName
  n = 0
  if policyCounters~hasIndex(f["name"]) then n = policyCounters[f["name"]]
  return "Interface" f["name"] "service-policy input" f["servicePolicy"] -
    "packets" n "bytes" (n*64)
::method showInventory
  expose ifaces connectors
  o = "NAME: "Cisco switch emulator", DESCR: "deterministic""
  do f over ifaces
    media = f["sfpMedia"]
    connMedia = ""
    if connectors~hasIndex(f["name"]) then -
      connMedia = connectors[f["name"]]~medium
    if media \= "" | connMedia \= "" then do
      o = o || "0a"x || "NAME:" f["name"] "SFP media" media "connector" connMedia
      if media \= "", connMedia \= "", media \= connMedia then -
        o = o "MISMATCH (SFP media does not match connector)"
    end
  end
  return o
::method registerSession
  expose sessions nextSessionId; use arg sess
  sess~setSessionId(nextSessionId); nextSessionId = nextSessionId + 1
  sessions~append(sess)
  return sess~sessionId
::method sessions; expose sessions; return sessions
::method vtyRanges; expose vtyRanges; return vtyRanges
::method showSessions
  expose sessions
  o = "Sessions:"
  do sess over sessions
    o = o || "0a"x || sess~sessionId sess~username sess~mode -
      "line" sess~lineName "suspended" sess~suspended -
      "disconnected" sess~disconnected
  end
  return o
::method igmpJoin
  expose igmpGroups tick; use arg grp, vlan, ifName
  ports = ifName
  if igmpGroups~hasIndex(grp) then ports = igmpGroups[grp]["ports"] ifName
  igmpGroups[grp] = self~dirOf("vlan",vlan,"ports",ports,"tick",tick)
  return ""
::method igmpQuerySeen
  expose igmpQuerierTick tick; igmpQuerierTick = tick; return ""
::method multicastVerdict
  expose igmpGroups igmpQuerierTick tick mroutes; use arg group, ing
  if mroutes~hasIndex(group) then do
    if ing["name"] \= mroutes[group]["rpf"] then -
      return "DROP mroute-rpf-fail" group "ingress" ing["name"] -
        "expected RPF" mroutes[group]["rpf"]
  end
  if tick - igmpQuerierTick > 10 then -
    return "DROP igmp-querier-aged-out" group "(silent multicast death)"
  if \igmpGroups~hasIndex(group) then -
    return "DROP igmp-no-group" group "no snooping members"
  if tick - igmpGroups[group]["tick"] > 10 then -
    return "DROP igmp-group-aged-out" group
  return ""
::method policyCount
  expose policyCounters; use arg ifName
  if policyCounters~hasIndex(ifName) then -
    policyCounters[ifName] = policyCounters[ifName] + 1
  else policyCounters[ifName] = 1
  return ""
::method setConfigExclusive
  expose configExclusive; use arg configExclusive
::method configExclusive; expose configExclusive; return configExclusive
::method setMaxVtySessions
  expose maxVtySessions; use arg maxVtySessions
::method freeVtyLine
  /* lowest free vty number 0-15, or -1; preferred if given/free */
  expose sessions maxVtySessions; use arg preferred
  used = .set~new; active = 0
  do sess over sessions
    if sess~lineName~left(3) = "vty", \sess~disconnected then do
      used~put(sess~lineName~substr(4)); active = active + 1
    end
  end
  if active >= maxVtySessions then return -1
  if preferred \= "", preferred \= .nil then do
    if used~hasIndex(preferred) then return -2
    return preferred
  end
  do n = 0 to 15
    if \used~hasIndex(n) then return n
  end
  return -1
::method newVtySession
  expose sessions maxVtySessions; use arg username, protocol, srcIp
  n = self~freeVtyLine("")
  if n < 0 then -
    return "% Connection refused: VTY exhaustion (all" maxVtySessions "lines in use)"
  sess = .CiscoSession~new(self)
  sess~setLineName("vty"||n)
  sess~setUsername(username)
  sess~setPrivilege(15)
  if protocol \= .nil, protocol \= "" then sess~setProtocol(protocol)
  if srcIp \= .nil then sess~setSrcIp(srcIp)
  return sess
::method connectRemote
  /* telnet/ssh in from the network: allocates a real VTY line and
     obeys that line range's transport input / login local. The
     accidental hole: transport input ssh on vty 0-4 only leaves
     5-15 at default transport input all, so telnet landing on
     vty5+ (lines 0-4 busy, or explicitly) still succeeds.
     Returns a session, or a "% Connection refused..." string. */
  expose sessions vtyRanges users rsaKeys; use arg proto, username, password, srcIp, preferred
  if arg(2,"O") then username = ""
  if arg(3,"O") then password = ""
  if arg(4,"O") then srcIp = ""
  if arg(5,"O") then preferred = ""
  proto = proto~lower
  if proto \= "telnet", proto \= "ssh" then -
    return "% Invalid protocol" proto "(telnet|ssh)"
  if srcIp = .nil | srcIp = "" then srcIp = "10.0.0.99"
  n = self~freeVtyLine(preferred)
  if n = -1 then return "% Connection refused: VTY exhaustion (all lines in use)"
  if n = -2 then return "% Connection refused: line vty"preferred "already in use"
  rng = self~rangeForVtyLine(n)
  e = vtyRanges[rng]
  t = self~effectiveTransport(rng)
  if proto = "telnet", t \= "all", t \= "telnet" then -
    return "% Connection refused: telnet not permitted on line vty"n -
      "(transport input" t "on line vty" rng"); Connection refused"
  if proto = "ssh", t \= "all", t \= "ssh" then -
    return "% Connection refused: ssh not permitted on line vty"n -
      "(transport input" t "on line vty" rng"); Connection refused"
  if proto = "ssh", \rsaKeys then -
    return "% Connection refused: SSH not enabled (no RSA keys;" -
      "crypto key generate rsa required); VTY lockout"
  acl = e["accessClass"]
  if acl = "" then acl = self~vtyAccessClass
  if acl \= "" then do
    dport = 23; if proto = "ssh" then dport = 22
    if \self~aclCheck(acl, "tcp", srcIp, "0.0.0.0", dport) then -
      return "% Connection refused by access-class" acl "in on line vty"n -
        "(implicit deny); VTY lockout"
  end
  priv = 1; banner = ""
  if e["loginLocal"] | proto = "ssh" then do
    if users~items = 0 then -
      return "% Connection refused:" proto "login impossible, no local" -
        "username configured (username <name> privilege 15 secret ...);" -
        "VTY lockout"
    priv = self~checkUser(username, password)
    if priv < 0 then -
      return "% Authentication failed for" username "via" proto -
        "on line vty"n "; Connection refused"
  end
  else do
    banner = "% Warning: line vty" rng "has no login local;" -
      proto "session admitted unauthenticated at privilege 1"
    username = proto"-unauthenticated" /* supplied name was never authenticated */
  end
  sess = .CiscoSession~new(self)
  sess~setLineName("vty"||n)
  sess~setUsername(username)
  sess~setPrivilege(priv)
  sess~setProtocol(proto)
  sess~setSrcIp(srcIp)
  sess~setConnectBanner(banner)
  sess~setLoggedIn(.true)
  self~record("CONNECT" proto "line vty"n "user" username "from" srcIp)
  return sess
::method connectTelnet
  use arg username, password, srcIp, preferred
  if arg(1,"O") then username = ""
  if arg(2,"O") then password = ""
  if arg(3,"O") then srcIp = ""
  if arg(4,"O") then preferred = ""
  return self~connectRemote("telnet", username, password, srcIp, preferred)
::method connectSsh
  use arg username, password, srcIp, preferred
  if arg(1,"O") then username = ""
  if arg(2,"O") then password = ""
  if arg(3,"O") then srcIp = ""
  if arg(4,"O") then preferred = ""
  return self~connectRemote("ssh", username, password, srcIp, preferred)
::method showWho
  expose sessions; use arg current
  o = "Line       User       Host(s)              Idle    Location"
  do sess over sessions
    if sess~disconnected then iterate
    mark = " "
    if current \= .nil, sess == current then mark = "*"
    o = o || "0a"x || mark sess~lineName~left(10) sess~username~left(11) -
      sess~protocol~left(8) sess~srcIp~left(16) "idle" sess~mode
  end
  return o
::method clearLine
  expose sessions configLockSession; use arg lineName
  do sess over sessions
    if sess~lineName = lineName, \sess~disconnected then do
      sess~disconnectSession
      if configLockSession == sess then configLockSession = .nil
      return "Line" lineName "cleared; admin" sess~username "booted"
    end
  end
  return "% No session on line" lineName
::method acquireConfigLock
  expose configExclusive configLockSession; use arg sess
  if \configExclusive then return ""
  if configLockSession = .nil | configLockSession == sess then do
    configLockSession = sess; return ""
  end
  return "% Configuration locked by" configLockSession~username -
    "on" configLockSession~lineName "(exclusive; clear line to recover)"
::method releaseConfigLock
  expose configLockSession; use arg sess
  if configLockSession == sess then configLockSession = .nil
  return ""
::method showReload
  expose reloadAtTick tick
  if reloadAtTick < 0 then return "No reload scheduled"
  return "Reload scheduled at tick" reloadAtTick "(in" (reloadAtTick-tick) "ticks)"
::method registerCme
  expose cmeModule; use arg cmeModule
  return "CME module loaded" cmeModule~class
::method cmeModule; expose cmeModule; return cmeModule
::method registerAaa
  expose aaaModule; use arg aaaModule
  return "AAA module loaded" aaaModule~class
::method aaaModule; expose aaaModule; return aaaModule
::method setModel; expose model; use arg model
::method model; expose model; return model
::method poeVerdict
  expose poeBudget ifaces; use arg f, watts
  if f["poeMode"] = "never" then -
    return "POWER_DENIED power inline never" f["name"]
  used = 0
  do g over ifaces; used = used + g["poeWatts"]; end
  if used + watts > poeBudget then -
    return "POWER_DENIED PoE budget" poeBudget "used" used "requested" watts
  return "POWER_GRANTED" watts "W"
::method modelGate
  expose model; use arg pat
  if model = "2960", pat = "ip routing" then -
    return "% Wrong model: 2960 is L2 only, ip routing refused"
  if model = "2960", pat~pos("telephony") > 0 then -
    return "% Wrong model: 2960 no CME"
  if model \= "9800", pat~pos("wireless") > 0 then -
    return "% Wrong model:" model "no IOS XE wireless (9800 WLC only)"
  if model = "5508", pat~left(5) = "show " then -
    return "% Wrong model: AireOS 5508 non-IOS syntax (show wlan summary)"
  return ""
::method registerWebGui
  expose webGuiModule; use arg webGuiModule
  return "Web GUI stub loaded (no real server)"
::method webGuiModule; expose webGuiModule; return webGuiModule
::method registerIpv6
  expose ipv6Module; use arg ipv6Module
  return "IPv6 module loaded" ipv6Module~class
::method ipv6Module; expose ipv6Module; return ipv6Module
::method registerSnmp
  expose snmpModule; use arg snmpModule
  return snmpModule~attach(self)
::method snmpModule; expose snmpModule; return snmpModule
::method snmpConfig; expose snmpConfig; return snmpConfig
::method snmpNotifyLink
  expose snmpModule; use arg iface, up
  if snmpModule = .nil then return ""
  return snmpModule~notifyLink(self, iface, up)
::method snmpNotifyConfig
  expose snmpModule; use arg what
  if snmpModule = .nil then return ""
  return snmpModule~notifyConfig(self, what)
::method applyGuiBlock
  use arg block
  sess = .CiscoSession~new(self)
  sess~setLineName("gui"); sess~setPrivilege(15)
  sess~exec("enable"); sess~exec("configure terminal")
  do line over block~makeArray("0a"x)
    if line~strip \= "" then sess~exec(line~strip)
  end
  sess~exec("end")
  return "gui block applied"
::method showStandby
  expose ifaces hostname
  self~hsrpSync("show standby")
  o = "HSRP/VRRP standby brief on" hostname
  found = .false
  do f over ifaces
    if f["hsrpGroup"] > 0 then do
      found = .true
      o = o || "0a"x || f["short"] "Grp" f["hsrpGroup"] -
        "Pri" f["hsrpPriority"] "effective" self~hsrpEffectivePriority(f) -
        "State" self~hsrpStateFor(f) -
        "virtual" f["hsrpVip"] self~hsrpVirtualMac(f) "("f["hsrpProto"]")" -
        "hello" f["hsrpHello"] "hold" f["hsrpHold"] -
        "preempt" f["hsrpPreempt"] "delay" f["hsrpPreemptDelay"] -
        "peer" f["hsrpPeerHost"] f["hsrpPeerPri"] f["hsrpPeerState"] -
        "hellos tx" f["hsrpHelloTx"] "rx" f["hsrpHelloRx"]
    end
  end
  if \found then o = o || "0a"x || "% No HSRP/VRRP groups configured"
  return o
::method poeBudget; expose poeBudget; return poeBudget
::method setPoeBudget; expose poeBudget; use arg poeBudget
::method showPowerInline
  expose ifaces poeBudget connectors
  used = 0; o = "Power inline budget" poeBudget "W"
  lines = .array~new
  do f over ifaces
    if self~isLogical(f) | f["mode"] = "svi" then iterate
    demand = f["poeWatts"]
    if demand = 0 then iterate
    if f["poeMode"] = "never" then do
      lines~append(f["short"] "demand" demand "W denied power-inline-never")
      iterate
    end
    if used + demand <= poeBudget then do
      used = used + demand
      lines~append(f["short"] "demand" demand "W granted")
    end
    else lines~append(f["short"] "demand" demand "W denied PoE-budget-exceeded")
  end
  o = o || "0a"x || "Used" used "W Remaining" (poeBudget - used) "W"
  do l over lines; o = o || "0a"x || l; end
  if lines~items = 0 then o = o || "0a"x || "No PoE demand configured"
  return o
::method showEnv
  return "Environment:" || "0a"x || -
    "  Temperature: 31C (normal)" || "0a"x || -
    "  Fan 1: OK  Fan 2: OK" || "0a"x || -
    "  Power supply 1: OK  PoE budget" self~poeBudget "W" || "0a"x || -
    "  Voltage: 12.0V (normal)"
::method showProcessesCpu
  procs = .array~new
  if self~debugAll then procs~append(.array~of("Debug", 85))
  else procs~append(.array~of("Debug", 0))
  procs~append(.array~of("BGP Router", 12))
  procs~append(.array~of("OSPF Router", 7))
  procs~append(.array~of("STP", 5))
  procs~append(.array~of("VTP", 2))
  procs~append(.array~of("CLI", 1))
  do i = 1 to procs~items
    do j = i + 1 to procs~items
      if procs[j][2] > procs[i][2] then do
        tmp = procs[i]; procs[i] = procs[j]; procs[j] = tmp
      end
    end
  end
  total = 0
  do pr over procs; total = total + pr[2]; end
  o = "CPU utilization deterministic total" total "% (sorted)"
  do pr over procs
    o = o || "0a"x || pr[1]~left(16) pr[2]"%"
  end
  return o
::method showFlash
  expose flashImage vlanDat startupText
  o = "Directory of flash:/"
  o = o || "0a"x || "  1  -rwx  4096  vlan.dat" -
    " ("vlanDat~items "VLANs)"
  if startupText \= "" then -
    o = o || "0a"x || "  2  -rwx" startupText~length " config.text (startup-config)"
  else o = o || "0a"x || "  2  ----  0  config.text absent (write erase)"
  o = o || "0a"x || "  3  -rwx  1048576" flashImage
  return o
::method showBoot
  expose flashImage configRegister
  bootVar = flashImage
  if self~bootImage \= "" then bootVar = self~bootImage
  return "BOOT variable = flash:"bootVar || "0a"x || -
    "First image in flash: flash:"flashImage || "0a"x || -
    "Config register is" self~bootConfigRegister -
    "(will be" configRegister "at next reload)"
::method deleteFlashVlanDat
  expose vlanDat vlanDatOnly
  n = vlanDat~items
  vlanDat = .directory~new; vlanDatOnly = .directory~new
  self~logMsg("%SYS-5-FLASH: delete flash:vlan.dat ("n "VLANs; live VLANs remain until reload)")
  return "Delete flash:vlan.dat [OK] ("n "VLANs removed from vlan.dat; live VLANs remain until reload)"
::method archiveDifferences
  running = self~runningConfig~makeArray("0a"x)
  startup = self~startupConfigText
  if startup~left(1) = "%" then return startup
  startLines = startup~makeArray("0a"x)
  o = "Archive config differences (startup -> running):"
  diffs = 0
  do l over startLines
    found = .false
    do r over running; if r = l then found = .true; end
    if \found then do; o = o || "0a"x || "-" l; diffs = diffs + 1; end
  end
  do l over running
    found = .false
    do r over startLines; if r = l then found = .true; end
    if \found then do; o = o || "0a"x || "+" l; diffs = diffs + 1; end
  end
  if diffs = 0 then o = o || "0a"x || "No differences"
  return o
::method tdrTest
  use arg which
  f = self~ifaceByName(which)
  if f = .nil then return "% Invalid interface" which
  conn = self~connectorFor(f["name"])
  if conn = .nil then -
    return "% TDR: no cable on" f["name"] "(notconnect)"
  if conn~medium \= "copper" then -
    return "% TDR only supported on copper;" f["name"] "medium is" conn~medium
  fault = conn~faultSummary
  if fault~pos("cable-break") > 0 then do
    parse var fault . "cable-break(" dist ")"
    return "TDR" f["name"] "Pair A Open distance" dist "m (cable break)" || -
      "0a"x || "Pair B Normal"
  end
  if fault~pos("link-down") > 0 then -
    return "TDR" f["name"] "Pair A Open distance 0 m (link-down fault)"
  fname = f["name"]
  parse var fname "GigabitEthernet0/" num
  length = 10 + num * 2
  return "TDR" f["name"] "Pair A Normal length" length "m" || -
    "0a"x || "Pair B Normal length" length "m"
::method setClock
  expose clockBase clockSetAtTick tick; use arg clockBase
  clockSetAtTick = tick
  return "Clock set to" clockBase "(lost on reload; not in startup-config)"
::method showClock
  expose clockBase clockSetAtTick tick
  if clockBase = "" then -
    return "*00:00:"right(tick // 60,2,"0") "UTC tick" tick "(clock not set; deterministic epoch)"
  return clockBase "+ tick" (tick - clockSetAtTick) "seconds (set at tick" clockSetAtTick")"
::method effectiveDuplex
  use arg f
  if f["duplex"] \= "auto" then return f["duplex"]
  pf = self~peerIfaceOf(f)
  if pf = .nil then return "full"
  psw = self~peerSwitchOf(f)
  peerDuplex = pf["duplex"]
  if peerDuplex = "full" then return "half"
  if peerDuplex = "half" then return "half"
  return "full"
::method duplexMismatch
  use arg f
  pf = self~peerIfaceOf(f)
  if pf = .nil then return .false
  return self~effectiveDuplex(f) \= self~peerSwitchOf(f)~effectiveDuplex(pf)
::method type7Encode
  /* Cisco type 7 is reversible obfuscation, NOT a hash. Weak. */
  use arg plain
  key = "dsfd;kfoA,.iyewrkldJKDHSUB"
  o = "01"
  do i = 1 to plain~length
    x = plain~substr(i,1)~c2d
    k = key~substr((i // key~length) + 1, 1)~c2d
    val = (x + k) // 256
    o = o || right(val~d2x, 2, "0")
  end
  return o
::method type7Decode
  use arg coded
  key = "dsfd;kfoA,.iyewrkldJKDHSUB"
  o = ""; i = 3; n = 1
  do while i < coded~length
    v = coded~substr(i,2)~x2d
    k = key~substr((n // key~length) + 1, 1)~c2d
    o = o || ((v - k + 256) // 256)~d2c
    i = i + 2; n = n + 1
  end
  return o
::method formatMac
  expose macFormat; use arg mac
  if macFormat = "hyphen" then return mac~translate("-", ".")
  return mac
::method applyVlanDatabase
  /* modal vlan database exit: pending id->name ("" = delete) */
  expose vlans vlanDat vlanDatOnly vtpRevision
  use arg pending
  changed = 0
  do id over pending~allIndexes
    if pending[id] = "" then do
      if vlans~hasIndex(id) then do; vlans~remove(id); changed = changed + 1; end
      if vlanDat~hasIndex(id) then vlanDat~remove(id)
      if vlanDatOnly~hasIndex(id) then vlanDatOnly~remove(id)
    end
    else do
      if \vlans~hasIndex(id) | vlans[id] \= pending[id] then -
        changed = changed + 1
      vlans[id] = pending[id]
      vlanDat[id] = pending[id]
      vlanDatOnly[id] = 1
    end
  end
  if changed > 0 then vtpRevision = vtpRevision + 1
  self~logMsg("%SW_VLAN-6-VTP_DOMAIN_NAME_CHG: vlan.dat updated," changed "changes, revision" vtpRevision)
  return "APPLY completed ("changed "VLAN changes in vlan.dat; not in running-config)"
::method logMsg
  expose logBuffer tick; use arg msg
  stamp = "*tick" tick
  if self~timestampsVerbose then -
    stamp = "*Jan  1 00:00:"right(tick // 60,2,"0")"."right(tick * 7 // 1000,3,"0") "tick" tick
  if self~clockBase \= "" then stamp = stamp self~showClock
  logBuffer~append(stamp ":" msg)
  do while logBuffer~items > 200; logBuffer~delete(1); end
  return msg
::method logBuffer; expose logBuffer; return logBuffer
::method clearLog; expose logBuffer; logBuffer = .array~new; return "log cleared"
::method showLogging
  expose logBuffer
  if logBuffer~items = 0 then return "Log Buffer (deterministic, tick timestamps): empty"
  o = "Log Buffer (deterministic, tick timestamps):"
  do e over logBuffer; o = o || "0a"x || e; end
  return o
::method startupConfigText
  expose startupText startupFile
  if startupText \= "" then return startupText
  if startupFile \= "", stream(startupFile,"c","query exists") \= "" then do
    st = .stream~new(startupFile); txt = st~charin(, st~chars); st~close
    return txt~strip("T","0a"x)
  end
  return "% startup-config is not present (nvram empty; write memory to save)"
::method hexOf; use arg t; return t~c2x
::method unhexOf; use arg h; if h = "" then return ""; return h~x2c
::method trunkSetOf
  /* returns directory of vlan->1, or "all" */
  use arg f
  if f["trunk"] = "all" then return "all"
  set = .directory~new
  if f["trunk"] = "none" | f["trunk"] = "" then return set
  do part over f["trunk"]~makeArray(",")
    parse var part lo "-" hi
    lo = lo~strip; hi = hi~strip
    if hi = "" then set[lo] = 1
    else do v = lo to hi; set[v] = 1; end
  end
  return set
::method formatTrunkSet
  use arg set
  if set = "all" then return "all"
  if set~items = 0 then return "none"
  if set~items >= 4094 then return "all"
  nums = self~sortedNums(set)
  o = ""; start = nums[1]; prev = nums[1]
  do i = 2 to nums~items
    if nums[i] = prev + 1 then prev = nums[i]
    else do
      if start = prev then o = o","start; else o = o","start"-"prev
      start = nums[i]; prev = nums[i]
    end
  end
  if start = prev then o = o","start; else o = o","start"-"prev
  return o~substr(2)
::method parseVlanList
  /* returns directory or error string starting % */
  use arg spec
  set = .directory~new
  do part over spec~makeArray(",")
    parse var part lo "-" hi
    lo = lo~strip; hi = hi~strip
    if \lo~datatype("W") | lo < 1 | lo > 4094 then -
      return "% Invalid VLAN" lo "(1-4094)"
    if hi = "" then set[lo] = 1
    else do
      if \hi~datatype("W") | hi < lo | hi > 4094 then -
        return "% Invalid VLAN range" part
      do v = lo to hi; set[v] = 1; end
    end
  end
  return set
::method applyTrunkAllowed
  /* op replace|add|remove|except|none|all. Plain command replaces:
     the classic trap. add/remove adjust. Returns "" or % error. */
  use arg f, op, spec
  if op = "all" then do; f["trunk"] = "all"; return ""; end
  if op = "none" then do; f["trunk"] = "none"; return ""; end
  parsed = self~parseVlanList(spec)
  if parsed~isA(.string) then return parsed
  if op = "replace" then do
    f["trunk"] = self~formatTrunkSet(parsed); return ""
  end
  cur = self~trunkSetOf(f)
  if cur = "all" then do
    if op = "add" then return ""
    cur = .directory~new
    do v = 1 to 4094; cur[v] = 1; end
  end
  if op = "add" then do
    do v over parsed~allIndexes; cur[v] = 1; end
  end
  else if op = "remove" then do
    do v over parsed~allIndexes
      if cur~hasIndex(v) then cur~remove(v)
    end
  end
  else if op = "except" then do
    keep = .directory~new
    do v = 1 to 4094
      if \parsed~hasIndex(v) then keep[v] = 1
    end
    cur = keep
  end
  else return "% Invalid trunk allowed operation" op
  f["trunk"] = self~formatTrunkSet(cur)
  return ""
::method showIpRoute
  expose ifaces defaultGateway ipRouting
  o = "Codes: C - connected, L - local, S - static, O - OSPF, B - BGP, S* - candidate default"
  if ipRouting, defaultGateway \= "" then -
    o = o || "0a"x || "Gateway of last resort is not set (ip default-gateway" defaultGateway "ignored: ip routing enabled)"
  else if defaultGateway \= "" then -
    o = o || "0a"x || "Gateway of last resort is" defaultGateway "to network 0.0.0.0"
  else o = o || "0a"x || "Gateway of last resort is not set"
  do f over ifaces
    if f["mode"] = "svi", f["ip"] \= "" then do
      net = self~networkOf(f["ip"], f["mask"])
      o = o || "0a"x || "C    "net"/"self~maskBitsOf(f["mask"]) "is directly connected," f["name"]
      o = o || "0a"x || "L    "f["ip"]"/32 is directly connected," f["name"]
    end
  end
  if defaultGateway \= "", \ipRouting then -
    o = o || "0a"x || "S*   0.0.0.0/0 [1/0] via" defaultGateway
  return o
::method networkOf
  use arg ip, mask
  numeric digits 20
  n = self~ipNum(ip); m = self~ipNum(mask)
  net = n - n // (4294967296 - m)
  return self~ipText(net)
::method ipText
  use arg n; numeric digits 20
  a = n % 16777216; n = n // 16777216
  b = n % 65536; n = n // 65536
  c = n % 256; d = n // 256
  return a || "." || b || "." || c || "." || d
::method maskBitsOf
  use arg mask
  bits = 0
  do octet over mask~makeArray(".")
    v = octet
    do while v > 0
      if v // 2 = 1 then bits = bits + 1
      v = v % 2
    end
  end
  return bits
::method showIpInterfaceBrief
  expose ifaces
  o = "Interface              IP-Address      OK? Method Status                Protocol"
  do f over ifaces
    ip = f["ip"]; if ip = "" then ip = "unassigned"
    st = self~linkStateFor(f)
    status = "up"; proto = "up"
    if st = "disabled" then do; status = "administratively down"; proto = "down"; end
    else if st = "notconnect" | st = "err-disabled" then do
      status = "down"; proto = "down"
    end
    o = o || "0a"x || f["name"]~left(23) ip~left(16) "YES manual" -
      status~left(22) proto
  end
  return o
::method secretHash; expose secretHash; return secretHash
::method setSecret
  expose secretHash; use arg plain
  secretHash = self~hash(plain)
::method setSecretHash; expose secretHash; use arg secretHash
::method checkSecret
  expose secretHash enablePassword; use arg plain
  if secretHash \= "" then return self~hash(plain) = secretHash
  if enablePassword \= "", plain = enablePassword then return .true
  if secretHash = "", enablePassword = "" then return .true
  return .false
::method enableGateSet
  expose secretHash enablePassword
  return secretHash \= "" | enablePassword \= ""
::method hash
  use arg s; numeric digits 20; h = 2166136261
  do i = 1 to s~length
    h = ((h + s~substr(i,1)~c2d) * 16777619) // 4294967296
  end
  return right(h~d2x, 8, "0")
::method users; expose users; return users
::method addUser
  expose users; use arg name, priv, plain
  users[name~lower] = self~dirOf("name",name,"priv",priv,"hash",self~hash(plain))
::method addUserHash
  expose users; use arg name, priv, hash
  users[name~lower] = self~dirOf("name",name,"priv",priv,"hash",hash)
::method removeUser
  expose users; use arg name
  if users~hasIndex(name~lower) then users~remove(name~lower)
::method checkUser
  /* returns privilege or -1 */
  expose users; use arg name, plain
  u = users[name~lower]
  if u = .nil then return -1
  if self~hash(plain) \= u["hash"] then return -1
  return u["priv"]
::method bannerMotd; expose bannerMotd; return bannerMotd
::method setBannerMotd; expose bannerMotd; use arg bannerMotd
::method bannerLogin; expose bannerLogin; return bannerLogin
::method setBannerLogin; expose bannerLogin; use arg bannerLogin
::method loginLocal; expose loginLocal; return loginLocal
::method setLoginLocal; expose loginLocal; use arg loginLocal
::method effectiveBanner
  expose bannerMotd bannerLogin hostname loginLocal
  o = ""
  if bannerMotd \= "" then o = bannerMotd
  else o = "*** Welcome to" hostname "***"
  if bannerLogin \= "" then o = o || "0a"x || bannerLogin
  else if loginLocal then o = o || "0a"x || "Authorized access only. Please log in."
  return o
::method vlans; expose vlans; return vlans
::method ifaces; expose ifaces; return ifaces
::method macs; expose macs; return macs
/* MAC table is per-VLAN (Catalyst): key is "MAC|vlan", one entry
   per address per VLAN. Every entry directory also carries "mac"
   so display/freeze/config never parse the key back apart.
   macEntry(mac,vlan) is the lookup; macs[mac] alone is not a key. */
::method macKey
  use arg mac, vlan
  return mac~upper~strip"|"vlan
::method macEntry
  expose macs; use arg mac, vlan
  if arg(2,"O") | vlan = "" | vlan = .nil then return .nil
  key = self~macKey(mac, vlan)
  if macs~hasIndex(key) then return macs[key]
  return .nil
::method macEntries
  /* all entries for one MAC, sorted by VLAN */
  expose macs; use arg mac
  mac = mac~upper~strip; out = .array~new
  do key over macs~allIndexes
    if macs[key]["mac"] = mac then out~append(macs[key])
  end
  do i = 1 to out~items
    do j = i + 1 to out~items
      if out[j]["vlan"] < out[i]["vlan"] then do
        tmp = out[i]; out[i] = out[j]; out[j] = tmp
      end
    end
  end
  return out
::method learnMac
  /* dynamic learning in one VLAN; a static entry in that same
     VLAN is preserved, other VLANs are untouched */
  expose macs; use arg mac, portName, vlan
  mac = mac~upper~strip
  key = self~macKey(mac, vlan)
  if macs~hasIndex(key), macs[key]["static"] then return macs[key]
  macs[key] = self~dirOf("mac",mac,"port",portName,"vlan",vlan,"static",.false)
  return macs[key]
::method setStaticMac
  expose macs; use arg mac, portName, vlan
  mac = mac~upper~strip
  key = self~macKey(mac, vlan)
  macs[key] = self~dirOf("mac",mac,"port",portName,"vlan",vlan,"static",.true)
  return macs[key]
::method restoreMacEntry
  expose macs; use arg mac, portName, vlan, static
  mac = mac~upper~strip
  key = self~macKey(mac, vlan)
  macs[key] = self~dirOf("mac",mac,"port",portName,"vlan",vlan, -
    "static",(static = 1 | static = .true))
  return macs[key]
::method clearDynamicMacs
  /* clear dynamic entries, optionally only one port and/or VLAN;
     static entries always retained. Returns count removed. */
  expose macs; use arg portName, vlan
  if arg(1,"O") then portName = ""
  if arg(2,"O") then vlan = ""
  if portName \= "" then do
    f = self~ifaceByName(portName)
    if f \= .nil then portName = f["name"]
  end
  removed = 0
  do key over macs~allIndexes
    e = macs[key]
    if e["static"] then iterate
    if portName \= "", e["port"] \= portName then iterate
    if vlan \= "", e["vlan"] \= vlan then iterate
    macs~remove(key); removed = removed + 1
  end
  return removed
::method acls; expose acls; return acls
::method ensureSvi
  expose ifaces connections; use arg vnum
  f = self~ifaceByName("Vlan"vnum)
  if f \= .nil then return f
  f = self~newIface("Vlan"vnum, "Vl"vnum, "svi", vnum)
  ifaces~append(f)
  connections[f["name"]] = .NetworkConnection~new(f["name"], "svi")
  if \self~vlans~hasIndex(vnum) then self~vlans[vnum] = "VLAN"right(vnum,4,"0")
  return f
::method ifaceByName
  expose ifaces vlans connections; use arg n
  n = n~lower~space(0)
  do f over ifaces
    if f["name"]~lower = n | f["short"]~lower = n then return f
    parse var n "gigabitethernet0/" num
    if num~datatype("W"), num >= 1, num <= 24 then return ifaces[num]
    parse var n "gi0/" num
    if num~datatype("W"), num >= 1, num <= 24 then return ifaces[num]
    parse var n "port-channel" num
    if num~datatype("W") then do
      do g over ifaces; if g["name"] = "Port-channel"num then return g; end
      return .nil
    end
    parse var n "po" num
    if num~datatype("W") then do
      do g over ifaces; if g["name"] = "Port-channel"num then return g; end
      return .nil
    end
    parse var n "vlan" num
    if num~datatype("W") then do
      /* SVI: create on demand for existing vlan */
      do g over ifaces; if g["name"] = "Vlan"num then return g; end
      if vlans~hasIndex(num) then do
        svi = self~newIface("Vlan"num, "Vl"num, "svi", num)
        ifaces~append(svi)
        connections[svi["name"]] = .NetworkConnection~new(svi["name"], "svi")
        return svi
      end
    end
  end
  return .nil
::method trunkAllows
  use arg f, vlan
  if f["trunk"] = "all" then return .true
  do v over f["trunk"]~makeArray(",")
    if v~strip = vlan then return .true
    parse var v lo "-" hi
    if hi \= "", vlan >= lo, vlan <= hi then return .true
  end
  return .false
::method aclCheck
  /* returns .true permit, .false deny; counts hits */
  expose acls; use arg aclName, proto, srcIp, dstIp, dstPort, srcPort, establishedFlag
  if srcPort = "SRCPORT" then srcPort = ""
  if establishedFlag = "ESTABLISHEDFLAG" then establishedFlag = .false
  if aclName = "" then return .true
  acl = acls[aclName]; if acl = .nil then return .true
  do rule over acl["rules"]
    if self~ruleMatch(rule, proto, srcIp, dstIp, dstPort, srcPort, establishedFlag) then do
      rule["hits"] = rule["hits"] + 1
      return rule["action"] = "permit"
    end
  end
  acl["implicit"] = acl["implicit"] + 1
  return .false
::method ruleMatch
  use arg rule, proto, srcIp, dstIp, dstPort, srcPort, establishedFlag
  if srcPort = "SRCPORT" then srcPort = ""
  if establishedFlag = "ESTABLISHEDFLAG" then establishedFlag = .false
  if rule~hasIndex("established"), rule["established"], \establishedFlag then return .false
  if rule~hasIndex("srcPort"), rule["srcPort"] \= "", rule["srcPort"] \= srcPort then return .false
  if rule["proto"] \= "ip", rule["proto"] \= proto then return .false
  if \self~addrMatch(rule["src"], srcIp) then return .false
  if \self~addrMatch(rule["dst"], dstIp) then return .false
  if rule["port"] \= "", rule["port"] \= dstPort then return .false
  return .true
::method addrMatch
  use arg spec, ip
  if spec = "any" | spec = "" then return .true
  if spec~left(5) = "host " then return spec~substr(6) = ip
  parse var spec net wild
  if wild = "" then return spec = ip
  /* wildcard mask match */
  n = self~ipNum(net); w = self~ipNum(wild); a = self~ipNum(ip)
  numeric digits 20; inv = 4294967295 - w; return (a // (inv+1)) = (n // (inv+1))
::method ipNum
  use arg ip; parse var ip a "." b "." c "." d
  return ((a*256 + b)*256 + c)*256 + d

/* ---- L2 control plane (v0.6): STP, EtherChannel/LACP, DTP/VTP,
   port-security. Deterministic: same topology and config, same
   root, roles, bundle members and VLAN database. Refusals named. */
::method bridgePriority; expose bridgePriority; return bridgePriority
::method setBridgePriority
  expose bridgePriority; use arg p
  if \p~datatype("W") | p < 0 | p > 61440 | p // 4096 \= 0 then -
    return "% Invalid spanning-tree priority" p "(0-61440, multiple of 4096)"
  bridgePriority = p; return ""
::method bridgeMac
  expose bridgeMacExplicit hostname
  if bridgeMacExplicit \= "" then return bridgeMacExplicit
  h = self~hash("bridge" hostname)
  return "0200."h~left(4)"."h~right(4)
::method bridgeMacExplicit; expose bridgeMacExplicit; return bridgeMacExplicit
::method setBridgeMac
  expose bridgeMacExplicit; use arg mac
  mac = mac~upper~strip
  if mac = "" then do; bridgeMacExplicit = ""; return ""; end
  if mac~length \= 14 | mac~substr(5,1) \= "." | mac~substr(10,1) \= "." then -
    return "% Invalid bridge-address" mac "(form AAAA.BBBB.CCCC)"
  bridgeMacExplicit = mac; return ""
::method stpPriorityFor
  expose bridgePriority stpVlanPriority; use arg vlan
  if stpVlanPriority~hasIndex(vlan) then return stpVlanPriority[vlan]
  return bridgePriority
::method setStpVlanPriority
  expose stpVlanPriority; use arg vlan, p
  if \vlan~datatype("W") | vlan < 1 | vlan > 4094 then -
    return "% Invalid VLAN id" vlan
  if \p~datatype("W") | p < 0 | p > 61440 | p // 4096 \= 0 then -
    return "% Invalid spanning-tree priority" p "(0-61440, multiple of 4096)"
  stpVlanPriority[vlan] = p; return ""
::method stpVlanPriorities; expose stpVlanPriority; return stpVlanPriority
::method bridgeKey
  use arg vlan
  return right(self~stpPriorityFor(vlan),5,"0") self~bridgeMac
::method bridgeIdText
  use arg vlan
  return self~stpPriorityFor(vlan) self~bridgeMac
::method sortedNums
  use arg dir
  a = .array~new
  do k over dir~allIndexes; a~append(k); end
  do i = 1 to a~items
    do j = i + 1 to a~items
      if a[j] + 0 < a[i] + 0 then do; t = a[i]; a[i] = a[j]; a[j] = t; end
    end
  end
  return a
::method portNumberOf
  use arg f
  nm = f["name"]
  parse var nm "GigabitEthernet0/" n
  if n~datatype("W") then return n
  parse var nm "Port-channel" n
  if n~datatype("W") then return 1000 + n
  parse var nm "Vlan" n
  if n~datatype("W") then return 2000 + n
  return 9999
::method portIdKey
  use arg f
  return right(f["stpPortPriority"],3,"0")"."right(self~portNumberOf(f),4,"0")
::method isLogical
  use arg f
  return f["name"]~left(12) = "Port-channel"
::method logicalIface
  use arg group
  return self~ifaceByName("Port-channel"group)
::method ensurePortChannel
  expose ifaces connections; use arg group, template
  f = self~logicalIface(group)
  if f \= .nil then return f
  f = self~newIface("Port-channel"group, "Po"group, "trunk", 1)
  f["channelGroup"] = group; f["channelMode"] = "logical"
  if template \= .nil, template \= "" then do
    if template["mode"] = "access" | template["mode"] = "trunk" then -
      f["mode"] = template["mode"]
    f["vlan"] = template["vlan"]; f["trunk"] = template["trunk"]
    f["portfast"] = template["portfast"]
  end
  ifaces~append(f)
  connections[f["name"]] = .NetworkConnection~new(f["name"], "port-channel")
  return f
::method peerIfaceOf
  use arg f
  conn = self~connectorFor(f["name"])
  if conn = .nil then return .nil
  peer = conn~peerOf(self, f["name"])
  if peer = .nil then return .nil
  if peer~kind \= "switch-port" then return .nil
  return peer~switch~ifaceByName(peer~name)
::method peerSwitchOf
  use arg f
  conn = self~connectorFor(f["name"])
  if conn = .nil then return .nil
  peer = conn~peerOf(self, f["name"])
  if peer = .nil then return .nil
  if peer~kind \= "switch-port" then return .nil
  return peer~switch
::method storedModeOf
  /* mode as configured, resolving a bundled member to its logical */
  use arg f
  if self~isLogical(f) then return f["mode"]
  if f["channelGroup"] > 0 then do
    bs = self~bundleState(f["channelGroup"])
    do m over bs["bundled"]
      if m["name"] = f["name"] then return bs["logical"]["mode"]
    end
  end
  return f["mode"]
::method effectiveMode
  /* DTP subset: dynamic desirable/auto negotiate with the peer.
     Fixed access/trunk never negotiate. nonegotiate stops DTP. */
  use arg f
  mode = self~storedModeOf(f)
  if mode = "access" | mode = "trunk" | mode = "svi" then return mode
  if f["dtpNonegotiate"] then return "access"
  peerMode = ""
  if self~isLogical(f) then do
    bs = self~bundleState(f["channelGroup"])
    if bs["peerSwitch"] \= .nil then do
      pf = bs["peerSwitch"]~logicalIface(f["channelGroup"])
      if pf \= .nil then peerMode = pf["mode"]
    end
  end
  else do
    pf = self~peerIfaceOf(f)
    if pf \= .nil then do
      psw = self~peerSwitchOf(f)
      peerMode = psw~storedModeOf(pf)
      if pf["dtpNonegotiate"] then return "access"
    end
  end
  if mode = "dynamic-desirable" then do
    if peerMode = "trunk" | peerMode = "dynamic-desirable" | -
       peerMode = "dynamic-auto" then return "trunk"
    return "access"
  end
  if mode = "dynamic-auto" then do
    if peerMode = "trunk" | peerMode = "dynamic-desirable" then return "trunk"
    return "access"
  end
  return mode
::method dtpText
  use arg f
  peerMode = "none"
  pf = self~peerIfaceOf(f)
  if pf \= .nil then peerMode = self~peerSwitchOf(f)~storedModeOf(pf)
  return f["name"] "local" self~storedModeOf(f) "peer" peerMode -
    "negotiated" self~effectiveMode(f) "nonegotiate" f["dtpNonegotiate"]
::method channelMembers
  expose ifaces; use arg group
  out = .array~new
  do f over ifaces
    if \self~isLogical(f), f["channelGroup"] = group then out~append(f)
  end
  return out
::method channelProtocol
  use arg mode
  select
    when mode = "active" | mode = "passive" then return "lacp"
    when mode = "desirable" | mode = "auto" then return "pagp"
    when mode = "on" then return "static"
    otherwise return ""
  end
::method channelCompatible
  use arg a, b
  pa = self~channelProtocol(a); pb = self~channelProtocol(b)
  if pa = "" | pa \= pb then return .false
  if pa = "static" then return .true
  if a = "passive" & b = "passive" then return .false
  if a = "auto" & b = "auto" then return .false
  return .true
::method bundleState
  /* LACP/PAgP/static subset. A member bundles only with the same
     peer switch, same channel-group at the far end, compatible
     mode, link up, not err-disabled. Everything else is suspended
     by name, never silently forwarded. */
  use arg group
  logical = self~ensurePortChannel(group, .nil)
  members = self~channelMembers(group)
  bundled = .array~new; suspended = .array~new
  peerSwitch = .nil; protocol = ""
  do f over members
    reason = ""
    conn = self~connectorFor(f["name"])
    psw = self~peerSwitchOf(f); pf = self~peerIfaceOf(f)
    if \f["up"] then reason = "shutdown"
    else if f["errDisabled"] then reason = "err-disabled"
    else if conn = .nil then reason = "no-connector"
    else if psw = .nil then reason = "peer-not-switch"
    else if pf["channelGroup"] \= group then reason = "peer-channel-group" pf["channelGroup"]
    else if \self~channelCompatible(f["channelMode"], pf["channelMode"]) then -
      reason = "mode-incompatible" f["channelMode"]"/"pf["channelMode"]
    else if \self~linkUp(conn) | self~physicalDownFor(f) | -
       psw~physicalDownFor(pf) then reason = "link-down"
    else if peerSwitch \= .nil, psw \== peerSwitch then reason = "peer-switch-mismatch"
    if reason = "" then do
      if peerSwitch = .nil then peerSwitch = psw
      protocol = self~channelProtocol(f["channelMode"])
      bundled~append(f)
    end
    else suspended~append(f["name"]":"reason)
  end
  state = "down"
  if bundled~items > 0 then state = "bundled"
  else if members~items > 0 then state = "suspended"
  return self~dirOf("group",group,"logical",logical,"members",members, -
    "bundled",bundled,"suspended",suspended,"peerSwitch",peerSwitch, -
    "protocol",protocol,"state",state)
::method channelGroups
  expose ifaces
  groups = .directory~new
  do f over ifaces
    if f["channelGroup"] > 0 then groups[f["channelGroup"]] = 1
  end
  return self~sortedNums(groups)
::method loadBalanceMode; expose loadBalance; return loadBalance
::method setLoadBalance
  expose loadBalance; use arg mode
  mode = mode~lower
  if mode \= "src-dst-mac" & mode \= "src-dst-ip" & -
     mode \= "src-mac" & mode \= "dst-mac" & mode \= "src-ip" & mode \= "dst-ip" then -
    return "% Invalid load-balance mode" mode
  loadBalance = mode; return ""
::method hashFlow
  expose loadBalance
  use arg src, dst, vlan, proto, srcIp, dstIp, dstPort
  select
    when loadBalance = "src-mac" then key = src
    when loadBalance = "dst-mac" then key = dst
    when loadBalance = "src-ip" then key = srcIp
    when loadBalance = "dst-ip" then key = dstIp
    when loadBalance = "src-dst-ip" then key = srcIp"|"dstIp"|"proto"|"dstPort
    otherwise key = src"|"dst"|"vlan
  end
  numeric digits 20
  return self~hash(key)~x2d // 1000003
::method chooseChannelMember
  use arg group, src, dst, vlan, proto, srcIp, dstIp, dstPort
  bs = self~bundleState(group)
  if bs["bundled"]~items = 0 then return .nil
  idx = self~hashFlow(src,dst,vlan,proto,srcIp,dstIp,dstPort) // bs["bundled"]~items
  return bs["bundled"][idx + 1]
::method autoCost
  use arg speed
  select
    when speed >= 10000 then return 2000
    when speed >= 1000 then return 20000
    when speed >= 100 then return 200000
    otherwise return 2000000
  end
::method edgeCostFor
  /* cost of receiving on local iface f over connector conn */
  use arg f, conn
  if f["stpCost"] > 0 then return f["stpCost"]
  if self~isLogical(f) then do
    bs = self~bundleState(f["channelGroup"])
    speed = 0
    do m over bs["bundled"]
      mc = self~connectorFor(m["name"])
      if mc \= .nil then speed = speed + mc~properties["speed"]
    end
    if speed = 0 then speed = 1000
    return self~autoCost(speed)
  end
  if conn = .nil then return 20000
  return self~autoCost(conn~properties["speed"])
::method stpEdges
  /* eligible switch-to-switch edges from this switch: physical
     non-channel links plus one logical edge per bundled channel */
  expose ifaces
  edges = .array~new
  do group over self~channelGroups
    bs = self~bundleState(group)
    if bs["bundled"]~items = 0 then iterate
    psw = bs["peerSwitch"]
    pf = psw~ensurePortChannel(group, bs["bundled"][1])
    memberNames = ""
    do m over bs["bundled"]; memberNames = memberNames m["name"]; end
    edges~append(self~dirOf("local",bs["logical"],"localName",bs["logical"]["name"], -
      "peerSwitch",psw,"peer",pf,"peerName",pf["name"], -
      "connector",self~connectorFor(bs["bundled"][1]["name"]), -
      "members",memberNames~strip,"group",group))
  end
  do f over ifaces
    if self~isLogical(f) | f["mode"] = "svi" then iterate
    if f["channelGroup"] > 0 then iterate
    conn = self~connectorFor(f["name"])
    if conn = .nil then iterate
    psw = self~peerSwitchOf(f); pf = self~peerIfaceOf(f)
    if psw = .nil | pf = .nil then iterate
    if \f["up"] | f["errDisabled"] | \pf["up"] | pf["errDisabled"] then iterate
    if \self~linkUp(conn) then iterate
    if self~physicalDownFor(f) | psw~physicalDownFor(pf) then iterate
    if conn~faultSummary~pos("link-flap") > 0 then iterate
    edges~append(self~dirOf("local",f,"localName",f["name"], -
      "peerSwitch",psw,"peer",pf,"peerName",pf["name"], -
      "connector",conn,"members",f["name"],"group",0))
  end
  return edges
::method componentSwitches
  nodes = .array~of(self); seen = .set~new; seen~put(self)
  i = 1
  do while i <= nodes~items
    sw = nodes[i]; i = i + 1
    do e over sw~stpEdges
      if \seen~hasIndex(e["peerSwitch"]) then do
        seen~put(e["peerSwitch"]); nodes~append(e["peerSwitch"])
      end
    end
  end
  return nodes
::method edgeCarriesVlan
  use arg sw, e, vlan
  lm = sw~effectiveMode(e["local"]); pm = e["peerSwitch"]~effectiveMode(e["peer"])
  lok = .false; pok = .false
  if lm = "trunk" then lok = sw~trunkAllows(e["local"], vlan)
  if lm = "access" then lok = (e["local"]["vlan"] = vlan)
  if pm = "trunk" then pok = e["peerSwitch"]~trunkAllows(e["peer"], vlan)
  if pm = "access" then pok = (e["peer"]["vlan"] = vlan)
  return lok & pok
::method flushDynamicMacs
  self~clearDynamicMacs("", "")
  return "dynamic MAC table flushed"
::method bpduLog
  expose bpduJournal bpduCount tick; use arg entry
  bpduCount = bpduCount + 1
  bpduJournal~append("tick" tick entry)
  do while bpduJournal~items > 200; bpduJournal~delete(1); end
::method bpduJournal; expose bpduJournal; return bpduJournal
::method bpduCount; expose bpduCount; return bpduCount
::method stpTcCount; expose stpTcCount; return stpTcCount
::method stpState; expose stpState; return stpState
::method noteTopologyChange
  expose stpTcCount stpSignature stpDirty; use arg reason
  stpDirty = .true
  if stpSignature = "" then return self~stpConverge(reason)
  stpTcCount = stpTcCount + 1
  self~bpduLog("TCN topology-change" reason "tc" stpTcCount)
  return self~stpConverge(reason)
::method stpConverge
  /* Per-VLAN PVST subset by simultaneous BPDU exchange rounds:
     vector = (root BID, root path cost, sender BID, sender port,
     local port), lexicographic. Roles from the same vectors.
     Deterministic; BPDUs journalled on every switch in component. */
  expose stpState stpSignature stpTcCount stpFingerprint stpDirty
  use arg reason
  nodes = self~componentSwitches
  vlanSet = .directory~new
  do sw over nodes
    do v over sw~vlans~allIndexes; vlanSet[v] = 1; end
  end
  /* Speed (REQ-00016545 item 5): STP was recomputed for every
     hello frame. Edges are computed once per converge, and a
     topology fingerprint (nodes, bridge ids/priorities, VLANs,
     every interface's STP-relevant fields, edges and connector
     medium) lets an unchanged topology return the cached state.
     Frame-path controlSync skips even the fingerprint while
     clean; changes announce themselves via noteTopologyChange /
     non-frame controlSync, which reconverge here. */
  edgesByNode = .array~new
  do ni = 1 to nodes~items; edgesByNode[ni] = nodes[ni]~stpEdges; end
  fpParts = .array~new
  do ni = 1 to nodes~items
    sw = nodes[ni]
    part = sw~hostname sw~bridgeMac sw~stpMode
    do vlan over self~sortedNums(vlanSet)
      part = part "v"vlan":"sw~bridgeKey(vlan)
    end
    do f over sw~ifaces
      part = part f["name"]":"f["mode"]":"sw~effectiveMode(f)":" -
        f["up"]":"f["errDisabled"]":"f["vlan"]":"f["trunk"]":" -
        f["nativeVlan"]":"f["channelGroup"]":"f["channelMode"]":" -
        f["rootGuard"]":"f["stpCost"]":"f["stpPortPriority"]":" -
        sw~physicalDownFor(f)
    end
    do e over edgesByNode[ni]
      part = part ">"e["localName"]">"e["peerSwitch"]~hostname -
        ">"e["peerName"]">"e["connector"]~medium -
        ">"sw~edgeCostFor(e["local"], e["connector"])
    end
    fpParts~append(part)
  end
  fingerprint = ""
  do part over fpParts~sort; fingerprint = fingerprint "|" part; end
  if fingerprint = stpFingerprint, stpState~items > 0 then do
    stpDirty = .false
    st = stpState[1]
    if st = .nil then return "STP converged (cached) no-vlan"
    return "STP converged (cached) root" st["rootHost"] st["rootPri"] -
      st["rootMac"] "cost" st["cost"] "root-port" st["rootPort"]
  end
  newStates = .array~new; tentative = .array~new
  do ni = 1 to nodes~items
    newStates[ni] = .directory~new; tentative[ni] = .array~new
  end
  sigParts = .array~new
  do vlan over self~sortedNums(vlanSet)
    vectors = .array~new
    do ni = 1 to nodes~items
      sw = nodes[ni]
      vectors[ni] = self~dirOf("rootKey",sw~bridgeKey(vlan), -
        "rootPri",sw~stpPriorityFor(vlan),"rootMac",sw~bridgeMac, -
        "rootHost",sw~hostname,"cost",0,"rootPort","none", -
        "senderKey",sw~bridgeKey(vlan),"senderPort","none")
    end
    do round = 1 to nodes~items + 2
      offers = .array~new
      do ni = 1 to nodes~items; offers[ni] = vectors[ni]; end
      changed = .false
      do ni = 1 to nodes~items
        sw = nodes[ni]
        do e over edgesByNode[ni]
          if \sw~edgeCarriesVlan(sw, e, vlan) then iterate
          pi = 0
          do pj = 1 to nodes~items
            if nodes[pj] == e["peerSwitch"] then pi = pj
          end
          if pi = 0 then iterate
          pv = vectors[pi]
          candCost = pv["cost"] + sw~edgeCostFor(e["local"], e["connector"])
          candKey = pv["rootKey"] right(candCost,9,"0") -
            e["peerSwitch"]~bridgeKey(vlan) e["peerSwitch"]~portIdKey(e["peer"]) -
            sw~portIdKey(e["local"])
          cur = offers[ni]
          if cur["rootPort"] = "none" then -
            curKey = cur["rootKey"] right(cur["cost"],9,"0") cur["senderKey"] "999.9999 999.9999"
          else curKey = cur["rootKey"] right(cur["cost"],9,"0") -
            cur["senderKey"] cur["senderPort"] -
            sw~portIdKey(sw~ifaceByName(cur["rootPort"]))
          tentative[ni]~append("BPDU rx" e["localName"] "vlan" vlan -
            "round" round "root" pv["rootPri"] pv["rootMac"] pv["rootHost"] -
            "cost" pv["cost"] "sender" e["peerSwitch"]~hostname e["peerName"])
          if candKey < curKey then do
            offers[ni] = self~dirOf("rootKey",pv["rootKey"], -
              "rootPri",pv["rootPri"],"rootMac",pv["rootMac"], -
              "rootHost",pv["rootHost"],"cost",candCost, -
              "rootPort",e["localName"], -
              "senderKey",e["peerSwitch"]~bridgeKey(vlan), -
              "senderPort",e["peerSwitch"]~portIdKey(e["peer"]))
            changed = .true
          end
        end
      end
      vectors = offers
      if \changed then leave
    end
    do ni = 1 to nodes~items
      sw = nodes[ni]; vec = vectors[ni]
      roles = .directory~new
      do f over sw~ifaces
        if f["mode"] = "svi" then iterate
        role = "designated"; state = "forwarding"; cost = sw~edgeCostFor(f, sw~connectorFor(f["name"]))
        if \f["up"] then do; role = "disabled"; state = "disabled"; end
        else if f["errDisabled"] then do; role = "err-disabled"; state = "blocking"; end
        else if sw~stpPhysicalDown(f) then do; role = "disabled"; state = "disabled"; end
        else if \sw~isLogical(f), f["channelGroup"] > 0 then do
          bs = sw~bundleState(f["channelGroup"])
          bundled = .false
          do m over bs["bundled"]; if m["name"] = f["name"] then bundled = .true; end
          if \bundled then do; role = "suspended"; state = "blocking"; end
          else do; role = "member"; state = "forwarding"; end
        end
        else if sw~isLogical(f) then do
          bs = sw~bundleState(f["channelGroup"])
          if bs["bundled"]~items = 0 then do; role = "suspended"; state = "blocking"; end
        end
        roles[f["name"]] = self~dirOf("role",role,"state",state,"cost",cost, -
          "designated",sw~bridgeIdText(vlan),"designatedPort",f["name"])
      end
      do e over edgesByNode[ni]
        if \sw~edgeCarriesVlan(sw, e, vlan) then iterate
        pi = 0
        do pj = 1 to nodes~items
          if nodes[pj] == e["peerSwitch"] then pi = pj
        end
        pv = vectors[pi]
        localAdv = vec["rootKey"] right(vec["cost"],9,"0") -
          sw~bridgeKey(vlan) sw~portIdKey(e["local"])
        peerAdv = pv["rootKey"] right(pv["cost"],9,"0") -
          e["peerSwitch"]~bridgeKey(vlan) e["peerSwitch"]~portIdKey(e["peer"])
        if e["local"]["rootGuard"], pv["rootKey"] < sw~bridgeKey(vlan) then do
          role = "root-inconsistent"; state = "blocking"
        end
        else if vec["rootPort"] = e["localName"] then do
          role = "root"; state = "forwarding"
        end
        else if localAdv < peerAdv then do
          role = "designated"; state = "forwarding"
          if e["local"]["rootGuard"], pv["rootKey"] < sw~bridgeKey(vlan) then do
            role = "root-inconsistent"; state = "blocking"
          end
        end
        else do; role = "alternate"; state = "blocking"; end
        roles[e["localName"]] = self~dirOf("role",role,"state",state, -
          "cost",sw~edgeCostFor(e["local"], e["connector"]), -
          "designated",e["peerSwitch"]~bridgeIdText(vlan), -
          "designatedPort",e["peerName"])
        if sw~isLogical(e["local"]) then do
          bs = sw~bundleState(e["local"]["channelGroup"])
          do m over bs["bundled"]
            roles[m["name"]] = self~dirOf("role","member-"role,"state",state, -
              "cost",sw~edgeCostFor(e["local"], e["connector"]), -
              "designated",e["peerSwitch"]~bridgeIdText(vlan), -
              "designatedPort",e["peerName"])
          end
        end
      end
      newStates[ni][vlan] = self~dirOf("rootPri",vec["rootPri"], -
        "rootMac",vec["rootMac"],"rootHost",vec["rootHost"], -
        "cost",vec["cost"],"rootPort",vec["rootPort"],"roles",roles)
      part = sw~hostname sw~bridgeMac "vlan" vlan -
        vec["rootPri"] vec["rootMac"] vec["cost"] vec["rootPort"]
      /* signature covers root and switch-to-switch edge roles only:
         an access/portfast port toggling is not a topology change
         and must not flush the MAC table */
      do e over edgesByNode[ni]
        if sw~edgeCarriesVlan(sw, e, vlan) then -
          part = part e["localName"] roles[e["localName"]]["role"] -
            roles[e["localName"]]["state"]
      end
      sigParts~append(part)
    end
  end
  sig = ""
  do part over sigParts~sort; sig = sig "|" part; end
  sig = sig~strip
  /* structural change anywhere (root, root port, role state or
     designated peer) fast-ages trunk-learned MACs component-wide;
     cost-only changes keep the table */
  structural = .false
  do ni = 1 to nodes~items
    sw = nodes[ni]
    if sw~stpSignatureText = "" then iterate
    do vlan over self~sortedNums(newStates[ni])
      old = sw~stpState[vlan]; new = newStates[ni][vlan]
      if old = .nil then iterate
      if old["rootMac"] \= new["rootMac"] | old["rootPort"] \= new["rootPort"] then -
        structural = .true
      do pname over new["roles"]~allIndexes
        oldRole = old["roles"][pname]
        if oldRole \= .nil, -
           (oldRole["state"] \= new["roles"][pname]["state"] | -
            oldRole["designatedPort"] \= new["roles"][pname]["designatedPort"]) then -
          structural = .true
      end
    end
  end
  do ni = 1 to nodes~items
    sw = nodes[ni]
    if sw~stpSignatureText \= sig then do
      if sw~stpSignatureText \= "" then do
        sw~noteStpTopologyChange(reason, sw~stpState, newStates[ni], structural)
      end
      do entry over tentative[ni]; sw~bpduLog(entry); end
      sw~setStpState(newStates[ni], sig)
    end
    sw~setStpFingerprint(fingerprint)
  end
  st = stpState[1]
  if st = .nil then return "STP converged no-vlan"
  return "STP converged root" st["rootHost"] st["rootPri"] st["rootMac"] -
    "cost" st["cost"] "root-port" st["rootPort"]
::method stpSignatureText; expose stpSignature; return stpSignature
::method setStpFingerprint
  expose stpFingerprint stpDirty; use arg stpFingerprint
  stpDirty = .false
::method stpDirty; expose stpDirty; return stpDirty
::method markStpDirty
  expose stpDirty stpFingerprint; stpDirty = .true; stpFingerprint = ""
  return ""
::method setStpState
  expose stpState stpSignature; use arg stpState, stpSignature
::method noteStpTopologyChange
  /* Selective flush: MACs on ports whose STP state or root port
     changed, or all dynamic MACs if the root itself changed.
     A cost-only change (fibre swapped for copper) keeps the table. */
  expose stpTcCount macs; use arg reason, oldState, newState, structural
  stpTcCount = stpTcCount + 1
  self~bpduLog("TCN topology-change" reason "tc" stpTcCount)
  rootChanged = .false; changedPorts = .set~new
  do vlan over self~sortedNums(newState)
    old = oldState[vlan]; new = newState[vlan]
    if old = .nil then iterate
    if old["rootMac"] \= new["rootMac"] | old["rootPri"] \= new["rootPri"] then -
      rootChanged = .true
    if old["rootPort"] \= new["rootPort"] then do
      changedPorts~put(old["rootPort"]); changedPorts~put(new["rootPort"])
    end
    do pname over new["roles"]~allIndexes
      oldRole = old["roles"][pname]
      if oldRole \= .nil, oldRole["state"] \= new["roles"][pname]["state"] then -
        changedPorts~put(pname)
      if oldRole \= .nil, -
         (oldRole["designated"] \= new["roles"][pname]["designated"] | -
          oldRole["designatedPort"] \= new["roles"][pname]["designatedPort"]) then -
        changedPorts~put(pname)
    end
  end
  if structural then do
    do m over macs~allIndexes
      if macs[m]["static"] then iterate
      pf = self~ifaceByName(macs[m]["port"])
      if pf \= .nil, (self~effectiveMode(pf) = "trunk" | self~isLogical(pf)) then -
        macs~remove(m)
      else if changedPorts~hasIndex(macs[m]["port"]) then macs~remove(m)
    end
  end
  else do
    do m over macs~allIndexes
      if \macs[m]["static"], changedPorts~hasIndex(macs[m]["port"]) then -
        macs~remove(m)
    end
  end
::method flushMacsOnPort
  /* dynamic MACs learned on this port, all VLANs; static retained */
  use arg portName
  return self~clearDynamicMacs(portName, "")
::method connectionPhysicalDown
  expose connections; use arg portName
  f = self~ifaceByName(portName)
  if f = .nil then return .false
  if \connections~hasIndex(f["name"]) then return .false
  return connections[f["name"]]~physicalDown
::method physicalDownFor
  /* physical link lost at this port: link-down or cable-break
     fault on the connector or on either end's own port
     connection, peer shutdown/err-disabled, endpoint varied
     off, stub peer. No connector and no fault is not link loss
     here (injectFrame model), and an stp-blocking fault alone
     is blocking, not physical loss. A cable break is a broken
     cable: STP, link state and status all see notconnect, so
     a ring heals round the other way instead of blackholing. */
  use arg f
  if self~isLogical(f) then return .false
  if self~connectionPhysicalDown(f["name"]) then return .true
  conn = self~connectorFor(f["name"])
  if conn = .nil then return .false
  if conn~physicalDown then return .true
  peer = conn~peerOf(self, f["name"])
  if peer = .nil then return .true
  if peer~kind = "endpoint", peer~variedOff then return .true
  if peer~kind = "switch-port" then do
    if \peer~iface["up"] | peer~iface["errDisabled"] then return .true
    if peer~switch~connectionPhysicalDown(peer~name) then return .true
  end
  return .false
::method stpPhysicalDown
  use arg f
  return self~physicalDownFor(f)
::method stpRoleFor
  expose stpState; use arg f, vlan
  st = stpState[vlan]
  if st = .nil then r = .nil
  else r = st["roles"][f["name"]]
  if \f["up"] | self~stpPhysicalDown(f) then do
    cost = 0
    if r \= .nil then cost = r["cost"]
    return self~dirOf("role","disabled","state","disabled","cost",cost, -
      "designated",self~bridgeIdText(vlan),"designatedPort",f["name"])
  end
  if r = .nil then return self~dirOf("role","designated","state","forwarding","cost",0)
  return r
::method controlSync
  expose controlSyncing stpDirty stpState; use arg reason
  if controlSyncing then return ""
  /* A data/hello frame does not change topology; err-disable
     events during a frame call noteTopologyChange themselves.
     Recomputing STP per hello was the v3.6.1 speed fault. */
  if reason = "frame", \stpDirty, stpState~items > 0 then return ""
  controlSyncing = .true
  self~vtpSync
  out = self~stpConverge(reason)
  if reason \= "frame" then self~hsrpSync(reason)
  controlSyncing = .false
  return out

/* ---- VTP ---- */
::method vtpDomain; expose vtpDomain; return vtpDomain
::method vtpMode; expose vtpMode; return vtpMode
::method vtpVersion; expose vtpVersion; return vtpVersion
::method vtpRevision; expose vtpRevision; return vtpRevision
::method vtpPasswordHash; expose vtpPasswordHash; return vtpPasswordHash
::method vtpEvents; expose vtpEvents; return vtpEvents
::method vtpCounters; expose vtpCounters; return vtpCounters
::method vlanDigest
  expose vlans
  s = ""
  do v over self~sortedNums(vlans); s = s v"="vlans[v]";"; end
  return self~hash(s)
::method vtpLog
  expose vtpEvents tick; use arg entry
  vtpEvents~append("tick" tick entry)
  do while vtpEvents~items > 100; vtpEvents~delete(1); end
::method setVtpDomain
  expose vtpDomain vtpRevision; use arg domain
  domain = domain~strip
  if domain = "" then return "% Invalid VTP domain"
  if vtpDomain \= domain then do
    vtpDomain = domain; vtpRevision = 0
    self~vtpLog("VTP domain set" domain "revision reset 0")
  end
  return ""
::method setVtpMode
  expose vtpMode vtpRevision; use arg mode
  mode = mode~lower
  if mode \= "server" & mode \= "client" & mode \= "transparent" & mode \= "off" then -
    return "% Invalid VTP mode" mode "(server|client|transparent|off)"
  vtpMode = mode
  if mode = "transparent" | mode = "off" then vtpRevision = 0
  return ""
::method setVtpVersion
  expose vtpVersion; use arg v
  if v \= 1 & v \= 2 then -
    return "% VTP version" v "not implemented (subset: 1|2)"
  vtpVersion = v; return ""
::method setVtpPassword
  expose vtpPasswordHash; use arg plain
  if plain = "" then vtpPasswordHash = ""
  else vtpPasswordHash = self~hash(plain)
  return ""
::method setVtpPasswordHash; expose vtpPasswordHash; use arg vtpPasswordHash
::method setVtpRevision
  expose vtpRevision; use arg rev
  if \rev~datatype("W") | rev < 0 then return "% Invalid VTP revision" rev
  vtpRevision = rev
  self~vtpLog("VTP revision manually set" rev "(revision-trap risk)")
  return ""
::method createVlan
  expose vlans vtpMode vtpRevision; use arg id, name
  if \id~datatype("W") | id < 1 | id > 4094 then return "% Invalid VLAN id" id
  if vtpMode = "client" then -
    return "% VTP client mode: VLAN database is read-only (vlan" id "refused)"
  if name = "" then name = "VLAN"id~right(4,"0")
  if vlans~hasIndex(id), vlans[id] = name then return ""
  vlans[id] = name
  self~vlanDat[id] = name
  if vtpMode = "server" then vtpRevision = vtpRevision + 1
  return ""
::method deleteVlan
  expose vlans vtpMode vtpRevision; use arg id
  if id = 1 then return "% Default VLAN 1 may not be deleted."
  if vtpMode = "client" then -
    return "% VTP client mode: VLAN database is read-only (no vlan" id "refused)"
  if \vlans~hasIndex(id) then return "% VLAN" id "does not exist"
  vlans~remove(id)
  if self~vlanDat~hasIndex(id) then self~vlanDat~remove(id)
  if self~vlanDatOnly~hasIndex(id) then self~vlanDatOnly~remove(id)
  if vtpMode = "server" then vtpRevision = vtpRevision + 1
  return ""
::method renameVlan
  expose vlans vtpMode vtpRevision; use arg id, name
  if vtpMode = "client" then -
    return "% VTP client mode: VLAN database is read-only (name refused)"
  if \vlans~hasIndex(id) then return "% VLAN" id "does not exist"
  if vlans[id] = name then return ""
  vlans[id] = name
  self~vlanDat[id] = name
  if vtpMode = "server" then vtpRevision = vtpRevision + 1
  return ""
::method vtpSyncSigText; expose vtpSyncSig; return vtpSyncSig
::method setVtpSyncSig; expose vtpSyncSig; use arg vtpSyncSig
::method vtpSync
  /* Advertisements over trunk edges. Higher revision wins, even
     over a server: that is the revision trap, and it is named.
     Transparent relays, off does not. Equal revision with a
     different database is a conflict, never silently merged. */
  expose vtpDomain vtpMode vtpRevision vlans vtpCounters vtpConflictSig vtpPasswordSig
  if vtpDomain = "" then return "VTP no domain configured"
  nodes = self~componentSwitches
  sigParts = .array~new
  do sw over nodes
    part = sw~hostname sw~vtpDomain sw~vtpMode sw~vtpRevision -
      sw~vlanDigest sw~vtpPasswordHash
    do e over sw~stpEdges
      part = part ">" e["localName"] e["peerSwitch"]~hostname e["peerName"] -
        sw~effectiveMode(e["local"]) e["peerSwitch"]~effectiveMode(e["peer"])
    end
    sigParts~append(part)
  end
  sig = ""
  do part over sigParts~sort; sig = sig "|" part; end
  sig = sig~strip
  if sig = self~vtpSyncSigText then return "VTP already synchronised revision" vtpRevision
  adverts = .array~new
  do ni = 1 to nodes~items
    sw = nodes[ni]
    if sw~vtpMode = "server" | sw~vtpMode = "client" then -
      adverts[ni] = self~dirOf("origin",sw,"domain",sw~vtpDomain, -
        "revision",sw~vtpRevision,"digest",sw~vlanDigest, -
        "vlans",sw~vlans~copy,"passwordHash",sw~vtpPasswordHash)
    else adverts[ni] = .nil
  end
  do round = 1 to nodes~items + 2
    changed = .false
    do ni = 1 to nodes~items
      sw = nodes[ni]
      if adverts[ni] = .nil then iterate
      do e over sw~stpEdges
        if sw~effectiveMode(e["local"]) \= "trunk" then iterate
        if e["peerSwitch"]~effectiveMode(e["peer"]) \= "trunk" then iterate
        if \sw~trunkAllows(e["local"],1) | -
           \e["peerSwitch"]~trunkAllows(e["peer"],1) then iterate
        pi = 0
        do pj = 1 to nodes~items
          if nodes[pj] == e["peerSwitch"] then pi = pj
        end
        peer = nodes[pi]; adv = adverts[ni]
        sw~vtpCounters["sent"] = sw~vtpCounters["sent"] + 1
        peer~vtpCounters["received"] = peer~vtpCounters["received"] + 1
        if peer~vtpMode = "off" then iterate
        if adv["domain"] \= peer~vtpDomain then iterate
        if peer~vtpMode = "transparent" then do
          if adverts[pi] = .nil then do
            adverts[pi] = adv; changed = .true
          end
          else if adv["revision"] > adverts[pi]["revision"] then do
            adverts[pi] = adv; changed = .true
          end
          iterate
        end
        if adv["passwordHash"] \= peer~vtpPasswordHash then do
          psig = peer~hostname adv["origin"]~hostname adv["revision"]
          if peer~vtpPasswordSigText \= psig then do
            peer~setVtpPasswordSig(psig)
            peer~vtpCounters["passwordMismatch"] = peer~vtpCounters["passwordMismatch"] + 1
            peer~vtpLog("VTP advertisement refused: password mismatch from" -
              adv["origin"]~hostname "revision" adv["revision"])
          end
          iterate
        end
        if adv["revision"] > peer~vtpRevision then do
          wasMode = peer~vtpMode; oldRev = peer~vtpRevision
          peer~applyVtpDatabase(adv["vlans"], adv["revision"])
          peer~vtpCounters["applied"] = peer~vtpCounters["applied"] + 1
          if wasMode = "server" then -
            peer~vtpLog("VTP revision trap: server overwritten by" -
              adv["origin"]~hostname "revision" adv["revision"] -
              "over local" oldRev "; VLAN database replaced")
          else peer~vtpLog("VTP learned revision" adv["revision"] -
            "from" adv["origin"]~hostname)
          adverts[pi] = adv; changed = .true
        end
        else if adv["revision"] = peer~vtpRevision, -
                adv["digest"] \= peer~vlanDigest then do
          csig = peer~hostname adv["origin"]~hostname adv["revision"] adv["digest"] peer~vlanDigest
          if peer~vtpConflictSigText \= csig then do
            peer~setVtpConflictSig(csig)
            peer~vtpCounters["conflicts"] = peer~vtpCounters["conflicts"] + 1
            peer~vtpLog("VTP conflict: equal revision" adv["revision"] -
              "different VLAN database from" adv["origin"]~hostname -
              "; not merged")
          end
        end
      end
    end
    if \changed then leave
  end
  /* recompute signature after any application, stamp all nodes */
  sigParts = .array~new
  do sw over nodes
    part = sw~hostname sw~vtpDomain sw~vtpMode sw~vtpRevision -
      sw~vlanDigest sw~vtpPasswordHash
    do e over sw~stpEdges
      part = part ">" e["localName"] e["peerSwitch"]~hostname e["peerName"] -
        sw~effectiveMode(e["local"]) e["peerSwitch"]~effectiveMode(e["peer"])
    end
    sigParts~append(part)
  end
  sig2 = ""
  do part over sigParts~sort; sig2 = sig2 "|" part; end
  sig2 = sig2~strip
  do sw over nodes; sw~setVtpSyncSig(sig2); end
  return "VTP synchronised domain" vtpDomain "revision" vtpRevision
::method vtpConflictSigText; expose vtpConflictSig; return vtpConflictSig
::method setVtpConflictSig; expose vtpConflictSig; use arg vtpConflictSig
::method vtpPasswordSigText; expose vtpPasswordSig; return vtpPasswordSig
::method setVtpPasswordSig; expose vtpPasswordSig; use arg vtpPasswordSig
::method applyVtpDatabase
  expose vlans vtpRevision; use arg newVlans, rev
  vlans = newVlans~copy
  if \vlans~hasIndex(1) then vlans[1] = "default"
  vtpRevision = rev

/* ---- port-security ---- */
::method errRecoveryInterval; expose errRecoveryInterval; return errRecoveryInterval
::method setErrRecoveryInterval
  expose errRecoveryInterval; use arg n
  if \n~datatype("W") | n < 0 | n > 86400 then -
    return "% Invalid errdisable recovery interval" n
  errRecoveryInterval = n; return ""
::method psAddMac
  use arg f, mac, type
  mac = mac~upper
  if f["psMacs"]~hasIndex(mac) then return ""
  if f["psMacs"]~items >= f["psMax"] then -
    return "% Port-security maximum" f["psMax"] "reached on" f["name"]
  f["psMacs"][mac] = type
  return ""
::method psCheckIngress
  /* returns "" to pass, or a DROP decision string */
  expose tick; use arg f, src
  if f["errDisabled"] then -
    return "DROP err-disabled" f["name"] f["errReason"]
  if \f["psEnabled"] then return ""
  src = src~upper
  if f["psMacs"]~hasIndex(src) then return ""
  if f["psMacs"]~items < f["psMax"] then do
    type = "dynamic"; if f["psSticky"] then type = "sticky"
    f["psMacs"][src] = type
    return ""
  end
  f["psViolations"] = f["psViolations"] + 1
  if f["psViolation"] = "restrict" then -
    return "DROP port-security-restrict" f["name"] "mac" src -
      "violations" f["psViolations"]
  f["errDisabled"] = .true; f["errReason"] = "psecure-violation"; f["errTick"] = tick
  self~logMsg("%PM-4-ERR_DISABLE: psecure-violation error detected on" f["name"] "putting" f["name"] "in err-disable state")
  self~flushMacsOnPort(f["name"])
  self~noteTopologyChange("port-security err-disable" f["name"])
  return "DROP port-security-shutdown err-disabled" f["name"] "mac" src -
    "violations" f["psViolations"]
::method clearErrDisabled
  use arg f
  if \f["errDisabled"] then return "% Interface" f["name"] "is not err-disabled"
  f["errDisabled"] = .false; f["errReason"] = ""; f["errTick"] = -1
  self~controlSync("errdisable recovery" f["name"])
  return "Err-disabled cleared on" f["name"]
::method clearPortSecurity
  use arg f, kind
  removed = 0
  do mac over f["psMacs"]~allIndexes
    if kind = "" | f["psMacs"][mac] = kind then do
      f["psMacs"]~remove(mac); removed = removed + 1
    end
  end
  return "Cleared" removed "secure MAC(s) on" f["name"]
::method showSpanningTree
  expose hostname stpState stpTcCount bpduJournal bpduCount ifaces
  use arg detail, vlanFilter, ifaceFilter
  self~controlSync("show spanning-tree")
  o = "Spanning tree mode" self~stpMode "(per-VLAN, deterministic BPDU rounds)"
  o = o || "0a"x || "STP summary: mode" self~stpMode -
    "root bridge" hostname "blocked ports:" self~blockedPortsText
  do vlan over self~sortedNums(stpState)
    if vlanFilter \= "", vlan \= vlanFilter then iterate
    st = stpState[vlan]
    o = o || "0a"x || "VLAN"vlan~right(4,"0") -
      "root ID priority" st["rootPri"] "address" st["rootMac"] -
      "hostname" st["rootHost"]
    o = o || "0a"x || "  Bridge ID priority" self~stpPriorityFor(vlan) -
      "address" self~bridgeMac "hostname" hostname
    o = o || "0a"x || "  Root port" st["rootPort"] "root path cost" st["cost"] -
      "topology changes" stpTcCount "BPDUs journalled" bpduCount
    do f over ifaces
      if f["mode"] = "svi" then iterate
      if ifaceFilter \= "" then do
        wf = self~ifaceByName(ifaceFilter)
        if wf = .nil then return "% Invalid interface" ifaceFilter
        if f["name"] \= wf["name"] then iterate
      end
      r = self~stpRoleFor(f, vlan)
      participates = .false
      em = self~effectiveMode(f)
      if em = "trunk", self~trunkAllows(f, vlan) then participates = .true
      if em = "access", f["vlan"] = vlan then participates = .true
      if self~isLogical(f), em = "trunk", self~trunkAllows(f, vlan) then participates = .true
      if \detail, \participates then iterate
      if detail, \participates, r["role"] = "designated" then iterate
      roleText = r["role"]
      if roleText = "root-inconsistent" then roleText = "BKN* root-inconsistent"
      o = o || "0a"x || "  "f["short"]~left(10) roleText~left(24) -
        r["state"]~left(12) "cost" r["cost"] "port-priority" f["stpPortPriority"] -
        "designated" r["designated"] r["designatedPort"]
      if f["portfast"] then o = o "portfast"
      if f["errDisabled"] then o = o "err-disabled:"f["errReason"]
    end
  end
  if detail then do
    o = o || "0a"x || "BPDU journal (last" min(bpduJournal~items,20) "of" bpduCount"):"
    start = max(1, bpduJournal~items - 19)
    do i = start to bpduJournal~items
      o = o || "0a"x || "  "bpduJournal[i]
    end
  end
  return o
::method blockedPortsText
  expose ifaces stpState
  self~controlSync("blockedports")
  out = ""
  do vlan over self~sortedNums(stpState)
    do f over ifaces
      r = self~stpRoleFor(f, vlan)
      if r["state"] = "blocking" then -
        out = out f["short"]"(vlan"vlan","r["role"]")"
    end
  end
  if out = "" then return "none"
  return out~strip
::method showBlockedPorts
  return "Blocked ports:" self~blockedPortsText
::method showEtherchannel
  use arg detail
  self~controlSync("show etherchannel")
  groups = self~channelGroups
  if groups~items = 0 then return "No EtherChannel groups configured"
  o = "Channel-group load-balance" self~loadBalanceMode
  do group over groups
    bs = self~bundleState(group)
    peerHost = "none"
    if bs["peerSwitch"] \= .nil then peerHost = bs["peerSwitch"]~hostname
    o = o || "0a"x || "Group" group "Port-channel"group -
      "protocol" bs["protocol"] "state" bs["state"] -
      "bundled" bs["bundled"]~items"/"bs["members"]~items -
      "peer" peerHost "mode" self~effectiveMode(bs["logical"])
    o = o || "0a"x || "  Flags: P - bundled, I - individual, s - suspended, D - down"
    do m over bs["members"]
      st = "suspended"; flag = "s"
      do b over bs["bundled"]
        if b["name"] = m["name"] then do; st = "bundled"; flag = "P"; end
      end
      if \m["up"] | m["errDisabled"] then do; st = "down"; flag = "D"; end
      else if flag = "s", self~linkStateFor(m) = "connected" then flag = "I"
      c = self~connectionFor(m["name"])
      o = o || "0a"x || "  "m["short"]"("flag")" st "mode" m["channelMode"] -
        "in" c~inFrames "out" c~outFrames "dropped" c~dropped
      if detail then do
        pf = self~peerIfaceOf(m); psw = self~peerSwitchOf(m)
        peerText = "none"
        if pf \= .nil then peerText = psw~hostname pf["name"] "mode" pf["channelMode"] -
          "channel-group" pf["channelGroup"]
        o = o || "0a"x || "    peer" peerText "link" self~linkStateFor(m)
      end
    end
    do sline over bs["suspended"]
      o = o || "0a"x || "  suspended" sline
    end
  end
  return o
::method showLacpNeighbor
  self~controlSync("show lacp neighbor")
  o = ""; found = .false
  do group over self~channelGroups
    bs = self~bundleState(group)
    if bs["protocol"] \= "lacp" then iterate
    do m over bs["members"]
      pf = self~peerIfaceOf(m); psw = self~peerSwitchOf(m)
      if pf = .nil then iterate
      found = .true
      o = o || "0a"x || m["name"] "actor mode" m["channelMode"] -
        "system" self~bridgeMac "partner" psw~hostname pf["name"] -
        "mode" pf["channelMode"] "system" psw~bridgeMac -
        "state" bs["state"]
    end
  end
  if \found then return "No LACP neighbours (no lacp channel-group with peer)"
  return o~strip("L","0a"x)
::method showPortSecurity
  expose ifaces; use arg which
  o = "Port-security errdisable recovery interval" self~errRecoveryInterval
  found = .false
  do f over ifaces
    if which \= "" then do
      wf = self~ifaceByName(which)
      if wf = .nil then return "% Invalid interface" which
      if f["name"] \= wf["name"] then iterate
    end
    if \f["psEnabled"], \f["errDisabled"], which = "" then iterate
    found = .true
    o = o || "0a"x || f["name"] "enabled" f["psEnabled"] -
      "maximum" f["psMax"] "secure" f["psMacs"]~items -
      "sticky" f["psSticky"] "violation-mode" f["psViolation"] -
      "violations" f["psViolations"] -
      "err-disabled" f["errDisabled"] f["errReason"]
    do mac over f["psMacs"]~allIndexes~sort
      o = o || "0a"x || "  secure-mac" mac f["psMacs"][mac]
    end
  end
  if \found then o = o || "0a"x || "No port-security configured"
  return o
::method showVtp
  expose vtpDomain vtpMode vtpVersion vtpRevision vtpPasswordHash vlans vtpCounters vtpEvents
  use arg countersOnly
  self~controlSync("show vtp")
  if countersOnly then do
    o = "VTP counters sent" vtpCounters["sent"] "received" vtpCounters["received"] -
      "applied" vtpCounters["applied"] "conflicts" vtpCounters["conflicts"] -
      "password-mismatch" vtpCounters["passwordMismatch"]
  end
  else do
    o = "VTP domain" vtpDomain "mode" vtpMode "version" vtpVersion -
      "revision" vtpRevision "password-set" (vtpPasswordHash \= "") -
      "vlan-digest" self~vlanDigest
    if vtpDomain = "" then o = o || "0a"x || "% No VTP domain: advertisements not sent"
    vlanList = ""
    do v over self~sortedNums(vlans); vlanList = vlanList v":"vlans[v]; end
    o = o || "0a"x || "VLANs" vlanList~strip
    o = o || "0a"x || "Counters sent" vtpCounters["sent"] -
      "received" vtpCounters["received"] "applied" vtpCounters["applied"] -
      "conflicts" vtpCounters["conflicts"] -
      "password-mismatch" vtpCounters["passwordMismatch"]
  end
  if vtpEvents~items > 0 then do
    o = o || "0a"x || "VTP events:"
    start = max(1, vtpEvents~items - 9)
    do i = start to vtpEvents~items
      o = o || "0a"x || "  "vtpEvents[i]
    end
  end
  return o
::method showDtp
  expose ifaces; use arg which
  o = ""
  do f over ifaces
    if f["mode"] = "svi" then iterate
    if which \= "" then do
      wf = self~ifaceByName(which)
      if wf = .nil then return "% Invalid interface" which
      if f["name"] \= wf["name"] then iterate
    end
    if which = "", f["mode"] \= "dynamic-auto", -
       f["mode"] \= "dynamic-desirable", -
       self~connectorFor(f["name"]) = .nil then iterate
    o = o || "0a"x || self~dtpText(f)
  end
  if o = "" then return "No DTP negotiation (no dynamic ports or peers)"
  return o~strip("L","0a"x)
::method controlSerialise
  expose stpState stpSignature stpTcCount bpduJournal bpduCount -
    vtpEvents vtpCounters vtpConflictSig vtpPasswordSig vtpSyncSig ifaces
  use arg includeJournal
  o = .array~of("CONTROL 1", -
    "STP-TC" stpTcCount "BPDUCOUNT" bpduCount, -
    "STP-SIGNATURE" stpSignature)
  do vlan over self~sortedNums(stpState)
    st = stpState[vlan]
    o~append("STP-VLAN" vlan st["rootPri"] st["rootMac"] st["rootHost"] -
      st["cost"] st["rootPort"])
    do pname over st["roles"]~allIndexes~sort
      r = st["roles"][pname]
      o~append("STP-ROLE" vlan pname r["role"] r["state"] r["cost"] -
        r["designated"] r["designatedPort"])
    end
  end
  if includeJournal then do
    do e over bpduJournal; o~append("BPDU" e); end
  end
  o~append("VTP-COUNTERS" vtpCounters["sent"] vtpCounters["received"] -
    vtpCounters["applied"] vtpCounters["conflicts"] vtpCounters["passwordMismatch"])
  o~append("VTP-CONFLICT-SIG" vtpConflictSig)
  o~append("VTP-PASSWORD-SIG" vtpPasswordSig)
  o~append("VTP-SYNC-SIG" vtpSyncSig)
  if includeJournal then do
    do e over vtpEvents; o~append("VTP-EVENT" e); end
  end
  do f over ifaces
    dyn = ""
    do mac over f["psMacs"]~allIndexes~sort
      if f["psMacs"][mac] = "dynamic" then dyn = dyn mac","
    end
    if f["psViolations"] > 0 | f["errDisabled"] | dyn \= "" then do
      reason = f["errReason"]; if reason = "" then reason = "-"
      o~append("PS" f["name"] f["psViolations"] f["errDisabled"] -
        f["errTick"] reason dyn~strip("T",","))
    end
  end
  o~append("END-CONTROL")
  return o
::method restoreControl
  expose stpState stpSignature stpTcCount bpduJournal bpduCount -
    vtpEvents vtpCounters vtpConflictSig vtpPasswordSig vtpSyncSig
  use arg lines
  stpState = .directory~new; bpduJournal = .array~new; vtpEvents = .array~new
  self~markStpDirty
  do line over lines
    parse var line key rest
    select
      when key = "STP-TC" then do
        parse var rest stpTcCount . bpduCount
      end
      when key = "STP-SIGNATURE" then stpSignature = rest~strip
      when key = "STP-VLAN" then do
        parse var rest vlan rootPri rootMac rootHost cost rootPort
        stpState[vlan] = self~dirOf("rootPri",rootPri,"rootMac",rootMac, -
          "rootHost",rootHost,"cost",cost,"rootPort",rootPort, -
          "roles",.directory~new)
      end
      when key = "STP-ROLE" then do
        parse var rest vlan pname role state cost desPri desMac desPort
        if stpState~hasIndex(vlan) then -
          stpState[vlan]["roles"][pname] = self~dirOf("role",role, -
            "state",state,"cost",cost,"designated",desPri desMac, -
            "designatedPort",desPort)
      end
      when key = "BPDU" then bpduJournal~append(rest~strip)
      when key = "VTP-COUNTERS" then do
        parse var rest sent received applied conflicts pw
        vtpCounters = self~dirOf("sent",sent,"received",received, -
          "applied",applied,"conflicts",conflicts,"passwordMismatch",pw)
      end
      when key = "VTP-CONFLICT-SIG" then vtpConflictSig = rest~strip
      when key = "VTP-PASSWORD-SIG" then vtpPasswordSig = rest~strip
      when key = "VTP-SYNC-SIG" then vtpSyncSig = rest~strip
      when key = "VTP-EVENT" then vtpEvents~append(rest~strip)
      when key = "PS" then do
        parse var rest pname violations errDisabled errTick errReason dyn
        f = self~ifaceByName(pname)
        if f \= .nil then do
          f["psViolations"] = violations
          f["errDisabled"] = errDisabled
          f["errTick"] = errTick
          f["errReason"] = errReason
          if errReason = "-" then f["errReason"] = ""
          do mac over dyn~strip~makeArray(",")
            mac = mac~strip
            if mac \= "" then f["psMacs"][mac] = "dynamic"
          end
        end
      end
      otherwise nop
    end
  end
  return "control state restored"
::method startCapture
  expose captureSink; use arg file
  if captureSink \= .nil then return "% Capture already running to" captureSink~file
  captureSink = .PcapCapture~new(file)
  self~record("CAPTURE-START" file)
  return "Capture started to" file
::method stopCapture
  expose captureSink
  if captureSink = .nil then return "% No capture running"
  out = captureSink~stop
  self~record("CAPTURE-STOP" captureSink~file captureSink~count)
  captureSink = .nil
  return out
::method captureSink; expose captureSink; return captureSink
::method captureEgress
  expose captureSink tick
  use arg decision, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload
  if captureSink = .nil then return ""
  verb = decision~word(1)
  if verb \= "FORWARD" & verb \= "FLOOD" then return ""
  egressNames = .array~new
  if verb = "FORWARD" then egressNames~append(decision~word(2))
  else do
    rest = decision~substr(7)
    do w over rest~makeArray(" ")
      if w = "vlan" then leave
      token = w; parse var token token "(" .
      if token~left(12) = "Port-channel" then parse var token token "/" .
      if token \= "" then egressNames~append(token)
    end
  end
  do nm over egressNames
    f = self~ifaceByName(nm)
    if f = .nil then iterate
    tagged = (self~effectiveMode(f) = "trunk" & vlan > 0)
    captureSink~recordEgress(tick, src, dst, vlan, proto, srcIp, dstIp, -
      dstPort, size, payload, tagged)
  end
  return ""
::method connections; expose connections; return connections
::method connectionFor
  expose connections connectors; use arg name
  do pname over connectors~allIndexes
    c = connectors[pname]
    if c~name~lower = name~lower then return c
  end
  f = self~ifaceByName(name); if f = .nil then return .nil
  return connections[f["name"]]
::method connectors; expose connectors; return connectors
::method connectorFor
  expose connectors; use arg name
  f = self~ifaceByName(name); if f = .nil then return .nil
  if connectors~hasIndex(f["name"]) then return connectors[f["name"]]
  return .nil
::method registerConnector
  expose connectors; use arg portName, conn
  connectors[portName] = conn
::method unregisterConnector
  /* unplugging a cable clears dynamic MACs learned on the port
     (all VLANs); static entries retained */
  expose connectors; use arg portName
  if connectors~hasIndex(portName) then connectors~remove(portName)
  self~flushMacsOnPort(portName)
::method port
  /* Tom API: A~port(1) -> SwitchPort object */
  use arg n
  if \n~datatype("W") | n < 1 | n > 24 then -
    raise syntax 93.900 array("% Invalid port" n)
  return .SwitchPort~new(self, n)
::method cli
  /* A~cli(array) scripted -> array of outputs; login lines supplied
     in the array when login local is configured, or second argument
     "bypass-login" (named in output, never silent).
     A~cli alone -> friendly login + stdin loop; logout/exit at user
     level returns to login when login local, quit/EOF leaves. */
  expose cliSession
  use arg lines, opt
  if cliSession = .nil then cliSession = .CiscoSession~new(self)
  bypass = (opt~lower = "bypass-login")
  if arg(1,"E") then do
    outs = .array~new
    banner = cliSession~beginCli(bypass)
    if banner \= "" then outs~append(banner)
    do line over lines
      if cliSession~loginStage = "password" then -
        outs~append("Password: ********")
      else outs~append(cliSession~prompt line)
      out = cliSession~exec(line)
      if out \= "" then outs~append(out)
      if cliSession~disconnected then leave
    end
    return outs
  end
  banner = cliSession~beginCli(bypass)
  if banner \= "" then say banner
  do forever
    call charout , cliSession~prompt" "
    if lines() = 0 then leave
    line = linein()
    if cliSession~loginStage = "", line~strip~lower = "quit" then leave
    modeBefore = cliSession~mode
    out = cliSession~exec(line)
    if out \= "" then say out
    if cliSession~disconnected then leave
    if cliSession~justLoggedOut then do
      cliSession~clearJustLoggedOut
      if self~loginLocal then do
        say self~effectiveBanner
        iterate
      end
      leave
    end
    if cliSession~loginStage = "", line~strip~lower = "exit", -
       modeBefore = "user", \self~loginLocal then leave
  end
  return ""
::method tickNow; expose tick; return tick
::method injectFault
  expose tick
  use arg connName, type, params
  c = self~connectionFor(connName)
  if c = .nil then return "% Unknown connection" connName
  out = c~injectFault(type, params, tick)
  if out~left(1) \= "%" then do
    if type~lower = "link-down" | type~lower = "cable-break" then do
      if c~kind = "connector" then do
        do e over c~ends
          if e \= .nil, e~kind = "switch-port" then -
            e~switch~flushMacsOnPort(e~name)
        end
      end
      else self~flushMacsOnPort(connName)
    end
    self~logMsg("%LINK-3-UPDOWN: Interface" connName "fault" type "injected")
    self~controlSync("fault inject" type connName)
  end
  return out
::method clearFault
  expose tick
  use arg connName, type
  c = self~connectionFor(connName)
  if c = .nil then return "% Unknown connection" connName
  out = c~clearFault(type, tick)
  if out~left(1) \= "%" then do
    self~logMsg("%LINK-3-UPDOWN: Interface" connName "fault" type "cleared")
    self~controlSync("fault clear" type connName)
  end
  return out
::method forgetMac
  /* endpoint varied off: learned entries age out at once, relearn
     on vary on. One argument forgets the dynamic entry in every
     VLAN; forgetMac(mac, vlan) forgets only that VLAN. Static
     entries are always retained. */
  expose macs; use arg mac, vlan
  if arg(2,"O") then vlan = ""
  mac = mac~upper~strip
  do key over macs~allIndexes
    e = macs[key]
    if e["mac"] \= mac | e["static"] then iterate
    if vlan \= "", e["vlan"] \= vlan then iterate
    macs~remove(key)
  end
  if vlan \= "" then return "forgot" mac "vlan" vlan
  return "forgot" mac
::method linkStateFor
  use arg f
  if f["errDisabled"] then return "err-disabled"
  if self~isLogical(f) then do
    bs = self~bundleState(f["channelGroup"])
    if bs["bundled"]~items > 0 then return "connected"
    if bs["members"]~items > 0 then return "suspended"
    return "notconnect"
  end
  if \f["up"] then return "disabled"
  if f["mode"] = "svi" then return "connected"
  if self~physicalDownFor(f) then return "notconnect"
  conn = self~connectorFor(f["name"])
  if conn \= .nil then return "connected"
  /* no cable in the port: Catalyst says notconnect, not up (v3.4,
     Claude joint-loop finding). Forwarding/injectFrame model on
     bare ports is unchanged; this is link reporting. */
  return "notconnect"
::method showUsers
  expose users loginLocal
  o = "Console login: local" ; if \loginLocal then o = "Console login: no login (default)"
  if users~items = 0 then return o || "0a"x || "No local users configured"
  do uname over users~allIndexes~sort
    u = users[uname]
    o = o || "0a"x || "username" u["name"] "privilege" u["priv"] "secret set (hashed)"
  end
  return o
::method linkUp
  /* connector present and not faulted down, both ports up */
  use arg conn
  if conn = .nil then return .false
  ends = conn~ends
  if ends[1] = .nil | ends[2] = .nil then return .false
  if \ends[1]~up | \ends[2]~up then return .false
  if ends[1]~kind = "endpoint", ends[1]~variedOff then return .false
  if ends[2]~kind = "endpoint", ends[2]~variedOff then return .false
  if conn~physicalDown then return .false
  if conn~faultSummary~pos("stp-blocking") > 0 then return .false
  /* err-disabled switch port drops the link at both ends */
  do e over ends
    if e~kind = "switch-port", e~iface["errDisabled"] then return .false
  end
  return .true
::method stpEdgeForwarding
  use arg localName, peerSw, peerName, vlan
  lf = self~ifaceByName(localName); pf = peerSw~ifaceByName(peerName)
  if lf = .nil | pf = .nil then return .false
  if lf["channelGroup"] > 0, \self~isLogical(lf) then do
    bs = self~bundleState(lf["channelGroup"]); bundled = .false
    do m over bs["bundled"]; if m["name"] = localName then bundled = .true; end
    if \bundled then return .false
  end
  if pf["channelGroup"] > 0, \peerSw~isLogical(pf) then do
    bs = peerSw~bundleState(pf["channelGroup"]); bundled = .false
    do m over bs["bundled"]; if m["name"] = peerName then bundled = .true; end
    if \bundled then return .false
  end
  if self~stpRoleFor(lf, vlan)["state"] = "blocking" then return .false
  if peerSw~stpRoleFor(pf, vlan)["state"] = "blocking" then return .false
  return .true
::method connectorForwarding
  /* physical link up, bundled if channel member, and not STP
     blocking in any VLAN the edge carries */
  use arg localName, peerSw, peerName
  lf = self~ifaceByName(localName); pf = peerSw~ifaceByName(peerName)
  if lf = .nil then return .false
  if pf = .nil then return .false
  vlanSet = .directory~new
  do v over self~vlans~allIndexes; vlanSet[v] = 1; end
  do v over peerSw~vlans~allIndexes; vlanSet[v] = 1; end
  do vlan over self~sortedNums(vlanSet)
    lm = self~effectiveMode(lf); pm = peerSw~effectiveMode(pf)
    carries = .true
    if lm = "trunk", \self~trunkAllows(lf, vlan) then carries = .false
    if lm = "access", lf["vlan"] \= vlan then carries = .false
    if pm = "trunk", \peerSw~trunkAllows(pf, vlan) then carries = .false
    if pm = "access", pf["vlan"] \= vlan then carries = .false
    if carries, \self~stpEdgeForwarding(localName, peerSw, peerName, vlan) then -
      return .false
  end
  return .true
::method showLink
  expose ifaces connectors connections tick
  use arg which
  o = ""
  do f over ifaces
    if which \= "" then do
      wf = self~ifaceByName(which)
      if wf = .nil then return "% Invalid interface" which
      if f["name"] \= wf["name"] then iterate
    end
    conn = self~connectorFor(f["name"])
    c = connections[f["name"]]
    if conn = .nil, which = "", f["mode"] = "svi" then iterate
    if o \= "" then o = o || "0a"x
    o = o || f["name"] "is" self~linkStateFor(f) || -
      ", line protocol is" self~linkStateFor(f)
    if f["desc"] \= "" then o = o || "0a"x || "  Description:" f["desc"]
    o = o || "0a"x || "  Mode" f["mode"] "vlan" f["vlan"] -
      "trunk-allowed" f["trunk"] "portfast" f["portfast"]
    if conn = .nil then do
      o = o || "0a"x || "  Connector: none attached"
      o = o || "0a"x || "  Speed 1000 Mb/s, duplex full, MTU 1500 bytes"
    end
    else do
      p = conn~properties
      peer = conn~peerOf(self, f["name"])
      o = o || "0a"x || "  Connector:" conn~name "medium" conn~medium
      if peer = .nil then o = o || "0a"x || "  Peer: none (stub, reconnect required)"
      else if peer~kind = "endpoint" then -
        o = o || "0a"x || "  Peer:" peer~name "endpoint" peer~macAddress -
          peer~ipAddress "vlan" peer~vlan "platform" peer~platform -
          "capabilities" peer~capabilities "linkState" peer~linkState -
          "variedOff" peer~variedOff "queued" peer~queueDepth
      else o = o || "0a"x || "  Peer:" peer~switch~hostname peer~name -
        "linkState" peer~linkState
      negSpeed = min(p["speed"], 1000)
      duplex = "full"
      if conn~faultSummary~pos("duplex-mismatch") > 0 then duplex = "full/half mismatch"
      o = o || "0a"x || "  Negotiated speed" negSpeed "Mb/s, duplex" duplex || -
        ", MTU" min(p["mtu"],1500) "bytes (medium" p["mtu"] || "), latency" -
        p["latency"] "ticks, maxLength" p["maxLength"]
      o = o || "0a"x || "  Connector faults:" conn~faultSummary -
        "frames" conn~frames "dropped" conn~dropped "errors" conn~errors -
        "last-flap-tick" conn~lastFlapTick
    end
    o = o || "0a"x || "  Counters in" c~inFrames "out" c~outFrames -
      "dropped" c~dropped "errors" c~errors "collisions" c~collisions -
      "last-flap-tick" c~lastFlapTick "tick" tick
    o = o || "0a"x || "  Port faults:" c~faultSummary
    self~controlSync("show link")
    linkVlan = f["vlan"]
    if self~effectiveMode(f) = "trunk" then linkVlan = 1
    r = self~stpRoleFor(f, linkVlan)
    o = o || "0a"x || "  STP role" r["role"] r["state"] "vlan" linkVlan -
      "cost" r["cost"] "DTP" self~dtpText(f)
    if f["channelGroup"] > 0 then do
      bs = self~bundleState(f["channelGroup"])
      o = o || "0a"x || "  EtherChannel group" f["channelGroup"] -
        "mode" f["channelMode"] "protocol" bs["protocol"] -
        "state" bs["state"] "bundled" bs["bundled"]~items"/"bs["members"]~items
    end
    if f["psEnabled"] | f["errDisabled"] then -
      o = o || "0a"x || "  Port-security maximum" f["psMax"] -
        "secure" f["psMacs"]~items "violation" f["psViolation"] -
        "violations" f["psViolations"] "err-disabled" f["errDisabled"] f["errReason"]
  end
  if o = "" then return "% No links"
  return o
::method showCdp
  expose ifaces connectors
  use arg detail
  o = ""; found = 0
  do f over ifaces
    conn = self~connectorFor(f["name"])
    if conn = .nil then iterate
    peer = conn~peerOf(self, f["name"])
    if peer = .nil then do
      o = o || "0a"x || "% No CDP neighbor on" f["name"] ": connector stub, peer missing"
      iterate
    end
    if \self~linkUp(conn) then do
      o = o || "0a"x || "% No CDP neighbor on" f["name"] -
        ": link" self~linkStateFor(f) -
        "faults" conn~faultSummary
      iterate
    end
    found = found + 1
    if peer~kind = "switch-port", self~effectiveMode(f) = "trunk", -
       peer~switch~effectiveMode(peer~iface) = "trunk", -
       f["nativeVlan"] \= peer~iface["nativeVlan"] then -
      o = o || "0a"x || "%CDP-4-NATIVE_VLAN_MISMATCH: Native VLAN mismatch discovered on" -
        f["name"] "("f["nativeVlan"]"), with" peer~switch~hostname -
        peer~name "("peer~iface["nativeVlan"]"); untagged traffic crosses VLANs"
    if detail then do
      if peer~kind = "endpoint" then do
        o = o || "0a"x || "Device ID:" peer~name
        o = o || "0a"x || "  IP address:" peer~ipAddress
        o = o || "0a"x || "  Platform:" peer~platform || -
          ",  Capabilities:" peer~capabilities
        o = o || "0a"x || "  Interface:" f["name"] -
          ",  Port ID (outgoing port):" peer~name "endpoint" peer~macAddress
      end
      else do
        o = o || "0a"x || "Device ID:" peer~switch~hostname
        o = o || "0a"x || "  IP address:" peer~switch~sviIp
        o = o || "0a"x || "  Platform: Cisco IOS emulator v0.5,  Capabilities: Switch IGMP"
        o = o || "0a"x || "  Interface:" f["name"] ",  Port ID (outgoing port):" peer~name
      end
      o = o || "0a"x || "  Holdtime : 180 sec, medium" conn~medium -
        "speed" min(conn~properties["speed"],1000) "duplex full"
    end
    else if peer~kind = "endpoint" then -
      o = o || "0a"x || peer~name~left(16) f["short"]~left(12) -
        "180        H       endpoint" peer~name
    else o = o || "0a"x || peer~switch~hostname~left(16) f["short"]~left(12) -
      "180        S I     emulator" peer~short
  end
  if found = 0 then do
    if o = "" then return "% No CDP neighbors: no connector link up"
    return "% No CDP neighbors" || o
  end
  if \detail then o = "Device ID        Local Intrfce  Holdtme  Capability  Platform  Port ID" || o
  return o~strip("L","0a"x)
::method isSviIp
  expose ifaces; use arg ip
  do f over ifaces
    if f["mode"] = "svi", f["ip"] = ip, ip \= "" then return .true
  end
  return .false
::method sviForIp
  /* addressed, up SVI owning ip in vlan, or .nil */
  expose ifaces; use arg ip, vlan
  do f over ifaces
    if f["mode"] = "svi", f["ip"] = ip, ip \= "", f["up"], -
       f["vlan"] = vlan then return f
  end
  return .nil
::method setArpPending
  expose arpPending; use arg arpPending
::method arpPending; expose arpPending; return arpPending
::method setSnmpPending
  expose snmpPending; use arg snmpPending
::method snmpPending; expose snmpPending; return snmpPending
::method sviIp
  expose ifaces
  do f over ifaces
    if f["mode"] = "svi", f["ip"] \= "" then return f["ip"]
  end
  return "none"
::method topologyPath
  /* BFS over connector graph to switch owning targetIp.
     Returns array: pathSwitches, totalLatency, or .nil */
  use arg targetIp
  if self~ownsIp(targetIp) then return .array~of(.array~of(self), 0)
  visited = .set~new; visited~put(self)
  queue = .array~of(.array~of(self, .array~of(self), 0))
  do while queue~items > 0
    item = queue[1]; queue~delete(1)
    sw = item[1]; path = item[2]; lat = item[3]
    do pname over sw~connectors~allIndexes~sort
      conn = sw~connectors[pname]
      if \sw~linkUp(conn) then iterate
      peer = conn~peerOf(sw, pname)
      if peer = .nil then iterate
      if peer~kind = "endpoint" then iterate
      psw = peer~switch
      if \sw~connectorForwarding(pname, psw, peer~name) then iterate
      if visited~hasIndex(psw) then iterate
      visited~put(psw)
      npath = path~copy; npath~append(psw)
      nlat = lat + conn~properties["latency"] + 1
      if psw~ownsIp(targetIp) then return .array~of(npath, nlat)
      queue~append(.array~of(psw, npath, nlat))
    end
  end
  return .nil
::method endpointPath
  /* BFS to an endpoint owning targetIp. Returns path, latency, endpoint, finalConnector */
  use arg targetIp
  visited = .set~new; visited~put(self)
  queue = .array~of(.array~of(self, .array~of(self), 0))
  do while queue~items > 0
    item = queue[1]; queue~delete(1)
    sw = item[1]; path = item[2]; lat = item[3]
    do pname over sw~connectors~allIndexes~sort
      conn = sw~connectors[pname]
      if \sw~linkUp(conn) then iterate
      peer = conn~peerOf(sw, pname)
      if peer = .nil then iterate
      nlat = lat + conn~properties["latency"] + 1
      if peer~kind = "endpoint" then do
        if peer~ipAddress = targetIp then -
          return .array~of(path, nlat, peer, conn, pname)
        iterate
      end
      psw = peer~switch
      if \sw~connectorForwarding(pname, psw, peer~name) then iterate
      if visited~hasIndex(psw) then iterate
      visited~put(psw)
      npath = path~copy; npath~append(psw)
      queue~append(.array~of(psw, npath, nlat))
    end
  end
  return .nil
::method ownsIp
  expose ifaces; use arg ip
  do f over ifaces
    if f["mode"] = "svi", f["ip"] = ip, f["up"] then return .true
  end
  return .false
::method addressedIfaces
  /* SVIs and routed ports that can source IP traffic */
  expose ifaces
  out = .array~new
  do f over ifaces
    if (f["mode"] = "svi" | f["mode"] = "routed"), f["ip"] \= "", f["up"] then -
      out~append(f)
  end
  return out
::method ipInIfaceSubnet
  use arg ip, f
  if f["mask"] = "" then return .false
  return self~networkOf(ip, f["mask"]) = self~networkOf(f["ip"], f["mask"])
::method portCarriesVlan
  use arg f, vlan
  if f = .nil then return .false
  if \f["up"] | f["errDisabled"] then return .false
  mode = self~effectiveMode(f)
  if mode = "access" then return f["vlan"] = vlan
  if mode = "trunk" then return self~trunkAllows(f, vlan)
  if mode = "svi" then return f["vlan"] = vlan
  if mode = "routed" then return .true
  return .false
::method describePortVlan
  use arg f
  mode = self~effectiveMode(f)
  if mode = "access" then return f["name"] "access vlan" f["vlan"]
  if mode = "trunk" then -
    return f["name"] "trunk allowed vlan" f["trunk"] "native" f["nativeVlan"]
  return f["name"] mode "vlan" f["vlan"]
::method linkPortBetween
  /* forwarding connector port on sw toward peerSw, or "" */
  use arg sw, peerSw
  do pname over sw~connectors~allIndexes~sort
    conn = sw~connectors[pname]
    if \sw~linkUp(conn) then iterate
    peer = conn~peerOf(sw, pname)
    if peer = .nil | peer~kind = "endpoint" then iterate
    if peer~switch == peerSw, -
       sw~connectorForwarding(pname, peerSw, peer~name) then return pname
  end
  return ""
::method pingDestination
  /* where ip lives, before any source/route judgement */
  expose ifaces
  use arg ip
  do f over ifaces
    if (f["mode"] = "svi" | f["mode"] = "routed"), f["ip"] = ip then do
      if f["up"] then -
        return self~dirOf("kind","local","path",.array~of(self),"lat",0, -
          "destVlan",f["vlan"],"destMac",self~hwMac,"attachPort",f["name"], -
          "destSwitch",self,"destIface",f,"endpoint",.nil,"connector",.nil)
      return self~dirOf("kind","down","path",.array~of(self),"lat",0, -
        "destVlan",f["vlan"],"destMac",self~hwMac,"attachPort",f["name"], -
        "destSwitch",self,"destIface",f,"endpoint",.nil,"connector",.nil)
    end
  end
  res = self~topologyPath(ip)
  if res \= .nil, res[1]~items > 1 then do
    path = res[1]; destSw = path[path~items]; destIf = .nil
    do f over destSw~ifaces
      if (f["mode"] = "svi" | f["mode"] = "routed"), f["ip"] = ip, f["up"] then -
        destIf = f
    end
    if destIf \= .nil then -
      return self~dirOf("kind","switch","path",path,"lat",res[2], -
        "destVlan",destIf["vlan"],"destMac",destSw~hwMac,"attachPort","", -
        "destSwitch",destSw,"destIface",destIf,"endpoint",.nil,"connector",.nil)
  end
  epRes = self~endpointPath(ip)
  if epRes \= .nil then do
    path = epRes[1]; destSw = path[path~items]; ep = epRes[3]
    attach = epRes[5]; vlan = ep~vlan
    if vlan = 0 then do
      af = destSw~ifaceByName(attach)
      if af \= .nil then do
        if destSw~effectiveMode(af) = "trunk" then vlan = af["nativeVlan"]
        else vlan = af["vlan"]
      end
    end
    return self~dirOf("kind","endpoint","path",path,"lat",epRes[2], -
      "destVlan",vlan,"destMac",ep~macAddress,"attachPort",attach, -
      "destSwitch",destSw,"destIface",.nil,"endpoint",ep,"connector",epRes[4])
  end
  return self~dirOf("kind","none","path",.array~new,"lat",0, -
    "destVlan",0,"destMac","","attachPort","", -
    "destSwitch",.nil,"destIface",.nil,"endpoint",.nil,"connector",.nil)
::method pingCarriageError
  /* "" if every hop and the attachment carry destVlan, else named */
  use arg dest
  vlan = dest["destVlan"]; path = dest["path"]
  do i = 1 to path~items - 1
    sw = path[i]; peerSw = path[i+1]
    pname = self~linkPortBetween(sw, peerSw)
    if pname = "" then -
      return "% No forwarding link" sw~hostname "->" peerSw~hostname -
        "for vlan" vlan "(link down, STP blocking or etherchannel suspended)"
    lf = sw~ifaceByName(pname)
    if \sw~portCarriesVlan(lf, vlan) then -
      return "% Vlan" vlan "not carried:" sw~describePortVlan(lf) -
        "on" sw~hostname
    peerName = ""
    conn = sw~connectors[pname]
    peer = conn~peerOf(sw, pname)
    if peer \= .nil then peerName = peer~name
    pf = peerSw~ifaceByName(peerName)
    if pf \= .nil, \peerSw~portCarriesVlan(pf, vlan) then -
      return "% Vlan" vlan "not carried:" peerSw~describePortVlan(pf) -
        "on" peerSw~hostname
  end
  if dest["kind"] = "endpoint" then do
    destSw = dest["destSwitch"]
    af = destSw~ifaceByName(dest["attachPort"])
    if af = .nil then return "% Destination attachment port missing" dest["attachPort"]
    if \destSw~portCarriesVlan(af, vlan) then -
      return "% Destination vlan" vlan "not carried:" -
        destSw~describePortVlan(af) "on" destSw~hostname -
        "(endpoint" dest["endpoint"]~name "is in vlan" vlan ")"
  end
  return ""
::method gatewayReachable
  /* default-gateway must itself live in the source SVI vlan */
  use arg gw, vlan
  dest = self~pingDestination(gw)
  if dest["kind"] = "none" | dest["kind"] = "down" | dest["kind"] = "local" then -
    return .false
  if dest["destVlan"] \= vlan then return .false
  return self~pingCarriageError(dest) = ""
::method pingPlan
  /* Source selection and route judgement for switch-originated
     ping/traceroute. A switch with no addressed SVI has no source
     address; a destination in another VLAN needs a routed path.
     Success is never reported across VLANs by topology alone. */
  expose hostname defaultGateway ipRouting
  use arg ip
  dest = self~pingDestination(ip)
  plan = self~dirOf("error","","dest",dest,"source",.nil,"via","")
  if dest["kind"] = "local" then do
    plan["source"] = dest["destIface"]; plan["via"] = "local"
    return plan
  end
  if dest["kind"] = "down" then do
    plan["error"] = "% Destination" ip "is" dest["attachPort"] -
      "on" hostname "but the interface is shutdown"
    return plan
  end
  addressed = self~addressedIfaces
  if dest["kind"] = "none" then do
    plan["error"] = "% Destination unreachable" ip "(no up connector path)"
    if addressed~items = 0 then -
      plan["error"] = plan["error"] || -
        "; no source address: no interface vlan (SVI) with an ip address on" hostname
    return plan
  end
  carriage = self~pingCarriageError(dest)
  if addressed~items = 0 then do
    plan["error"] = "% No source address: no interface vlan (SVI) with" -
      "an ip address on" hostname "; ping cannot be sourced"
    if carriage \= "" then plan["error"] = plan["error"] || "; " || carriage
    else plan["error"] = plan["error"] || -
      "; destination is in vlan" dest["destVlan"]
    return plan
  end
  if carriage \= "" then do; plan["error"] = carriage; return plan; end
  /* direct: addressed SVI in the destination vlan and subnet.
     With ip routing this is also the egress SVI for inter-VLAN. */
  do f over addressed
    if f["mode"] = "svi", f["vlan"] = dest["destVlan"], -
       self~ipInIfaceSubnet(ip, f) then do
      plan["source"] = f
      if ipRouting then plan["via"] = "routed egress" f["name"]
      else plan["via"] = "direct" f["name"]
      return plan
    end
    if f["mode"] = "routed", self~ipInIfaceSubnet(ip, f), -
       dest["attachPort"] = f["name"] then do
      plan["source"] = f; plan["via"] = "routed" f["name"]
      return plan
    end
  end
  /* routed path via default-gateway (L2 management model;
     ip routing ignores ip default-gateway, as show ip route says) */
  if defaultGateway \= "" then do
    if ipRouting then do
      plan["error"] = "% No route to" ip ": ip default-gateway" -
        defaultGateway "is ignored with ip routing enabled;" -
        "no addressed SVI in vlan" dest["destVlan"] "subnet for" ip
      return plan
    end
    do f over addressed
      if f["mode"] = "svi", self~ipInIfaceSubnet(defaultGateway, f), -
         self~gatewayReachable(defaultGateway, f["vlan"]) then do
        plan["source"] = f
        plan["via"] = "default-gateway" defaultGateway "via" f["name"]
        return plan
      end
    end
    plan["error"] = "% No route to" ip ": default-gateway" defaultGateway -
      "is not reachable in an addressed SVI vlan on" hostname
    return plan
  end
  do f over addressed
    if f["mode"] = "svi", f["vlan"] = dest["destVlan"] then do
      plan["error"] = "% No route to" ip ":" f["name"] f["ip"]"/"f["mask"] -
        "is in destination vlan" dest["destVlan"] -
        "but its subnet does not contain the destination;" -
        "no default-gateway or routed path"
      return plan
    end
  end
  do f over addressed
    if f["mode"] = "svi", self~ipInIfaceSubnet(ip, f) then do
      plan["error"] = "% No route to" ip ": addressed SVI" f["name"] -
        "is in vlan" f["vlan"] "but destination is in vlan" -
        dest["destVlan"] "; no routed path (ip routing with an" -
        "addressed SVI in the destination vlan, or a default-gateway)"
      return plan
    end
  end
  plan["error"] = "% No route to" ip ": no addressed SVI in vlan" -
    dest["destVlan"] "with a subnet containing the destination on" -
    hostname "; no default-gateway or routed path"
  return plan
::method learnPingReply
  /* a reply is a frame: every switch on the path learns the
     destination MAC toward it, the source MAC toward the source,
     and the source switch learns ARP. MAC table stays consistent
     with a successful ping. Static entries are preserved. */
  use arg plan, ip
  dest = plan["dest"]; path = dest["path"]
  if dest["kind"] = "local" | dest["destMac"] = "" then return ""
  srcMac = self~hwMac; dstMac = dest["destMac"]~upper
  vlan = dest["destVlan"]
  do i = 1 to path~items
    sw = path[i]
    if i < path~items then do
      pname = self~linkPortBetween(sw, path[i+1])
      if pname \= "" then sw~learnMac(dstMac, pname, vlan)
    end
    if i > 1 then do
      pname = self~linkPortBetween(sw, path[i-1])
      if pname \= "" then sw~learnMac(srcMac, pname, vlan)
    end
  end
  if dest["kind"] = "endpoint" then do
    destSw = dest["destSwitch"]
    destSw~learnMac(dstMac, dest["attachPort"], vlan)
  end
  egress = dest["attachPort"]
  if path~items > 1 then egress = self~linkPortBetween(self, path[2])
  if egress \= "" then self~learnArp(ip, dstMac, egress)
  return ""
::method ping
  use arg ip
  self~controlSync("ping")
  o = "Type escape sequence to abort." || "0a"x || -
    "Sending 5, 100-byte ICMP Echos to" ip ", timeout is 2 seconds:"
  plan = self~pingPlan(ip)
  if plan["error"] \= "" then -
    return o || "0a"x || "....." || "0a"x || -
      "Success rate is 0 percent (0/5)" || "0a"x || plan["error"]
  dest = plan["dest"]; path = dest["path"]; lat = dest["lat"]
  /* probe loss through connectors on path, deterministic */
  replies = 0
  do i = 1 to 5
    ok = self~probePath(path, dest["destVlan"])
    if ok, dest["kind"] = "endpoint" then do
      verdict = dest["connector"]~traverse("probe", self~hwMac, -
        dest["endpoint"]~macAddress, dest["destVlan"], 100, self~tickNow)
      if verdict~word(1) = "DROP" then ok = .false
    end
    if ok then replies = replies + 1
  end
  if replies > 0 then self~learnPingReply(plan, ip)
  marks = copies("!", replies) || copies(".", 5 - replies)
  pct = replies * 20
  src = plan["source"]
  return o || "0a"x || marks || "0a"x || -
    "Success rate is" pct "percent ("replies"/5), round-trip ticks" (2*lat) -
    ", source" src["name"] "("src["ip"]") via" plan["via"]
::method probePath
  use arg path, vlan
  if vlan = "" | vlan = .nil then vlan = 1
  do i = 1 to path~items - 1
    sw = path[i]
    pname = self~linkPortBetween(sw, path[i+1])
    if pname = "" then return .false
    conn = sw~connectors[pname]
    verdict = conn~traverse("probe", "0000.0000.0001", "0000.0000.0002", -
      vlan, 100, sw~tickNow)
    if verdict~word(1) = "DROP" then return .false
  end
  return .true
::method traceroute
  use arg ip
  self~controlSync("traceroute")
  o = "Type escape sequence to abort." || "0a"x || -
    "Tracing the route to" ip
  plan = self~pingPlan(ip)
  if plan["error"] \= "" then -
    return o || "0a"x || "  1  * * *" || "0a"x || plan["error"]
  dest = plan["dest"]; path = dest["path"]; lat = 0
  do i = 2 to path~items
    sw = path[i-1]
    pname = self~linkPortBetween(sw, path[i])
    if pname \= "" then -
      lat = lat + sw~connectors[pname]~properties["latency"] + 1
    o = o || "0a"x || " " (i-1) " " path[i]~hostname "("path[i]~sviIp")" lat "ticks"
  end
  if dest["kind"] = "endpoint" then -
    o = o || "0a"x || " " path~items " " dest["endpoint"]~name "("ip") endpoint" -
      dest["endpoint"]~platform lat + dest["connector"]~properties["latency"] + 1 "ticks"
  else if path~items = 1 then o = o || "0a"x || "  1  local" ip "0 ticks"
  return o
::method testLink
  expose connectors ifaces
  use arg which
  self~controlSync("test link")
  o = ""
  do f over ifaces
    conn = self~connectorFor(f["name"])
    if conn = .nil then iterate
    if which \= "" then do
      wf = self~ifaceByName(which)
      if wf = .nil then return "% Invalid interface" which
      if f["name"] \= wf["name"] then iterate
    end
    peer = conn~peerOf(self, f["name"])
    if peer = .nil then do
      o = o || "0a"x || "test link" f["name"] "FAIL peer-missing (stub)"
      iterate
    end
    if \self~linkUp(conn) then do
      o = o || "0a"x || "test link" f["name"] "->" peer~displayName -
        "FAIL link" self~linkStateFor(f) "faults" conn~faultSummary
      iterate
    end
    if peer~kind = "switch-port", -
       \self~connectorForwarding(f["name"], peer~switch, peer~name) then do
      o = o || "0a"x || "test link" f["name"] "->" peer~displayName -
        "FAIL stp-blocking-or-etherchannel-suspended"
      iterate
    end
    replies = 0
    do i = 1 to 5
      verdict = conn~traverse("probe", "0000.0000.0001", "0000.0000.0002", 1, 64, self~tickNow)
      if verdict~word(1) \= "DROP" then replies = replies + 1
    end
    rtt = 2 * (conn~properties["latency"] + 1)
    o = o || "0a"x || "test link" f["name"] "->" peer~displayName -
      "medium" conn~medium "replies" replies"/5" -
      "round-trip" rtt "ticks loss" (5-replies)
  end
  if o = "" then return "% No connector link to test"
  return o~strip("L","0a"x)
::method jsonEsc
  use arg s
  s = s~changeStr("\", "\\")
  s = s~changeStr('"', '\"')
  s = s~changeStr("0a"x, "\n")
  return s
::method showInternal
  expose hostname vlans ifaces macs acls connections connectors journal tick delayed framesIn loginLocal users
  o = .array~new
  o~append("=== INTERNAL" hostname "tick" tick "digest" self~digest -
    "stateDigest" self~stateDigest "===")
  o~append("--- CONFIG ---"); o~append(self~runningConfig)
  o~append("--- LOGIN ---")
  o~append(self~showUsers)
  o~append("banner motd:" self~effectiveBanner)
  o~append("--- SSH / HARDENING ---")
  o~append(self~showIpSsh)
  o~append(self~hardeningAudit)
  o~append("--- VLANS ---")
  do v over vlans~allIndexes~sort; o~append("vlan" v vlans[v]); end
  o~append("--- INTERFACES ---")
  do f over ifaces
    o~append(f["name"] f["mode"] "effective" self~effectiveMode(f) -
      "vlan" f["vlan"] "trunk" f["trunk"] -
      "up" f["up"] "errDisabled" f["errDisabled"] f["errReason"] -
      "portfast" f["portfast"] "channel-group" f["channelGroup"] f["channelMode"] -
      "port-security" f["psEnabled"] f["psMax"] f["psViolation"] -
      "ip" f["ip"] f["mask"] -
      "aclIn" f["aclIn"] "aclOut" f["aclOut"] "desc" f["desc"])
  end
  o~append("--- MAC TABLE ---")
  do m over macs~allIndexes~sort
    o~append(macs[m]["mac"] macs[m]["port"] "vlan" macs[m]["vlan"] "static" macs[m]["static"])
  end
  o~append("--- ACL COUNTERS ---")
  do name over acls~allIndexes~sort
    acl = acls[name]
    o~append("acl" name acl["kind"] "implicit-deny" acl["implicit"])
    do r over acl["rules"]; o~append(" " r["text"] "hits" r["hits"]); end
  end
  o~append("--- CONNECTIONS AND FAULTS ---")
  o~append(self~showConnections)
  o~append(self~showFaults)
  do name over connections~allIndexes~sort
    c = connections[name]
    o~append("conn" name "in" c~inFrames "out" c~outFrames "dropped" c~dropped -
      "errors" c~errors "rng" c~rngState "last-flap-tick" c~lastFlapTick)
  end
  o~append("--- CONNECTORS ---")
  if connectors~items = 0 then o~append("none")
  do pname over connectors~allIndexes~sort
    o~append(connectors[pname]~freezeLine(self, pname))
  end
  o~append("--- ENDPOINTS ---")
  epFound = .false
  do pname over connectors~allIndexes~sort
    peer = connectors[pname]~peerOf(self, pname)
    if peer \= .nil, peer~kind = "endpoint" then do
      epFound = .true
      o~append("endpoint" peer~name peer~macAddress peer~ipAddress -
        "vlan" peer~vlan "platform" peer~platform -
        "capabilities" peer~capabilities "variedOff" peer~variedOff -
        "linkState" peer~linkState "queued" peer~queueDepth "on" pname)
    end
  end
  if \epFound then o~append("none")
  o~append("--- SPANNING TREE ---")
  o~append(self~showSpanningTree(.true,"",""))
  o~append("--- ETHERCHANNEL ---")
  o~append(self~showEtherchannel(.true))
  o~append(self~showLacpNeighbor)
  o~append("--- PORT-SECURITY ---")
  o~append(self~showPortSecurity(""))
  o~append("--- VTP ---")
  o~append(self~showVtp(.false))
  o~append("--- DTP ---")
  o~append(self~showDtp(""))
  o~append("--- BUFFERS AND QUEUES ---")
  o~append("delayed-frames" delayed~items "framesIn" framesIn)
  do pname over connectors~allIndexes~sort
    o~append("connector" connectors[pname]~name "pending" -
      connectors[pname]~pendingCount)
  end
  o~append("--- JOURNAL ---")
  o~append("journal-length" journal~items)
  o~append("--- DIGESTS ---")
  o~append("digest" self~digest "stateDigest" self~stateDigest "tick" tick)
  return o~makeString("L")
::method showInternalJson
  expose hostname vlans ifaces macs acls connections connectors journal tick delayed framesIn loginLocal users
  j = "{"
  j = j || '"hostname":"'self~jsonEsc(hostname)'",'
  j = j || '"tick":'tick',"framesIn":'framesIn','
  j = j || '"digest":"'self~digest'","stateDigest":"'self~stateDigest'",'
  j = j || '"loginLocal":'loginLocal',"journalLength":'journal~items','
  j = j || '"delayedFrames":'delayed~items','
  j = j || '"config":"'self~jsonEsc(self~runningConfig)'",'
  j = j || '"users":['
  first = .true
  do uname over users~allIndexes~sort
    u = users[uname]
    if \first then j = j || ","
    first = .false
    j = j || '{"name":"'self~jsonEsc(u["name"])'","privilege":'u["priv"]',"secretSet":true}'
  end
  j = j || '],"vlans":['
  first = .true
  do v over vlans~allIndexes~sort
    if \first then j = j || ","
    first = .false
    j = j || '{"id":'v',"name":"'self~jsonEsc(vlans[v])'"}'
  end
  j = j || '],"interfaces":['
  first = .true
  do f over ifaces
    if \first then j = j || ","
    first = .false
    c = connections[f["name"]]
    j = j || '{"name":"'f["name"]'","mode":"'f["mode"]'","vlan":'f["vlan"] -
      ',"up":'f["up"]',"ip":"'f["ip"]'","in":'c~inFrames',"out":'c~outFrames -
      ',"dropped":'c~dropped',"errors":'c~errors',"rng":'c~rngState -
      ',"lastFlapTick":'c~lastFlapTick',"faults":"'self~jsonEsc(c~faultSummary)'"}'
  end
  j = j || '],"macs":['
  first = .true
  do m over macs~allIndexes~sort
    if \first then j = j || ","
    first = .false
    j = j || '{"mac":"'macs[m]["mac"]'","port":"'macs[m]["port"]'","vlan":'macs[m]["vlan"] -
      ',"static":'macs[m]["static"]'}'
  end
  j = j || '],"acls":['
  first = .true
  do name over acls~allIndexes~sort
    acl = acls[name]
    if \first then j = j || ","
    first = .false
    j = j || '{"name":"'self~jsonEsc(name)'","kind":"'acl["kind"] -
      '","implicitDeny":'acl["implicit"]',"rules":['
    rfirst = .true
    do r over acl["rules"]
      if \rfirst then j = j || ","
      rfirst = .false
      j = j || '{"text":"'self~jsonEsc(r["text"])'","hits":'r["hits"]'}'
    end
    j = j || "]}"
  end
  j = j || '],"connectors":['
  first = .true
  do pname over connectors~allIndexes~sort
    conn = connectors[pname]
    peer = conn~peerOf(self, pname)
    if \first then j = j || ","
    first = .false
    peerStr = "none"
    if peer \= .nil, peer~kind = "endpoint" then peerStr = "endpoint:"peer~name
    else if peer \= .nil then peerStr = peer~switch~hostname":"peer~name
    j = j || '{"name":"'conn~name'","medium":"'conn~medium || -
      '","localPort":"'pname'","peer":"'peerStr'","linkUp":'self~linkUp(conn) || -
      ',"frames":'conn~frames',"dropped":'conn~dropped',"errors":'conn~errors || -
      ',"pending":'conn~pendingCount',"faults":"'self~jsonEsc(conn~faultSummary)'"}'
  end
  j = j || '],"stp":{'
  st1 = self~stpState[1]
  if st1 = .nil then j = j || '"rootHost":"none","rootPriority":0,"rootMac":"","cost":0,"rootPort":"none"'
  else j = j || '"rootHost":"'self~jsonEsc(st1["rootHost"])'","rootPriority":'st1["rootPri"] -
    ',"rootMac":"'st1["rootMac"]'","cost":'st1["cost"]',"rootPort":"'st1["rootPort"]'"'
  j = j || ',"bridgePriority":'self~bridgePriority',"bridgeMac":"'self~bridgeMac -
    '","topologyChanges":'self~stpTcCount',"bpduJournalled":'self~bpduCount'},'
  j = j || '"vtp":{"domain":"'self~jsonEsc(self~vtpDomain)'","mode":"'self~vtpMode -
    '","version":'self~vtpVersion',"revision":'self~vtpRevision -
    ',"vlanDigest":"'self~vlanDigest'"},'
  j = j || '"etherchannels":['
  first = .true
  do group over self~channelGroups
    bs = self~bundleState(group)
    if \first then j = j || ","
    first = .false
    j = j || '{"group":'group',"protocol":"'bs["protocol"]'","state":"'bs["state"] -
      '","bundled":'bs["bundled"]~items',"members":'bs["members"]~items'}'
  end
  j = j || '],"portSecurity":['
  first = .true
  do f over ifaces
    if \f["psEnabled"], \f["errDisabled"] then iterate
    if \first then j = j || ","
    first = .false
    j = j || '{"interface":"'f["name"]'","enabled":'f["psEnabled"] -
      ',"maximum":'f["psMax"]',"secure":'f["psMacs"]~items -
      ',"violations":'f["psViolations"]',"errDisabled":'f["errDisabled"]'}'
  end
  j = j || '],"endpoints":['
  first = .true
  do pname over connectors~allIndexes~sort
    peer = connectors[pname]~peerOf(self, pname)
    if peer = .nil then iterate
    if peer~kind \= "endpoint" then iterate
    if \first then j = j || ","
    first = .false
    j = j || '{"name":"'self~jsonEsc(peer~name)'","mac":"'peer~macAddress || -
      '","ip":"'peer~ipAddress'","vlan":'peer~vlan || -
      ',"platform":"'self~jsonEsc(peer~platform)'","capabilities":"' || -
      self~jsonEsc(peer~capabilities)'","variedOff":'peer~variedOff || -
      ',"linkState":"'peer~linkState'","queued":'peer~queueDepth || -
      ',"port":"'pname'"}'
  end
  j = j || "]}"
  return j
::method showConnections
  expose connections ifaces connectors
  o = "Connection              Kind    Frames  Dropped  Faults"
  do f over ifaces
    c = connections[f["name"]]
    o = o || "0a"x || f["name"]~left(24) f["mode"]~left(8) -
      (""c~frames)~left(8) (""c~dropped)~left(9) c~faultSummary
  end
  do pname over connectors~allIndexes~sort
    c = connectors[pname]
    o = o || "0a"x || c~name~left(24) c~medium~left(8) -
      (""c~frames)~left(8) (""c~dropped)~left(9) c~faultSummary
  end
  return o
::method showFaults
  expose connections ifaces connectors
  o = ""
  do f over ifaces
    c = connections[f["name"]]
    if c~faultSummary \= "none" then -
      o = o || f["name"] c~faultSummary "dropped" c~dropped || "0a"x
  end
  do pname over connectors~allIndexes~sort
    c = connectors[pname]
    if c~faultSummary \= "none" then -
      o = o || c~name c~faultSummary "dropped" c~dropped || "0a"x
  end
  if o = "" then return "No faults injected"
  return o~strip("T","0a"x)
::method advanceTick
  /* deliver latency-queued frames whose time has come; journalled */
  expose tick delayed recording connectors
  self~record("TICK")
  tick = tick + 1
  out = .array~new; keep = .array~new
  if self~errRecoveryInterval > 0 then do
    do f over self~ifaces
      if f["errDisabled"], tick - f["errTick"] >= self~errRecoveryInterval then do
        f["errDisabled"] = .false; f["errReason"] = ""; f["errTick"] = -1
        out~append("ERRDISABLE-RECOVERED" f["name"] "tick" tick)
        self~controlSync("errdisable recovery" f["name"])
      end
    end
  end
  due = .array~new
  do item over delayed
    if item[1] <= tick then due~append(item)
    else keep~append(item)
  end
  delayed = keep
  do item over due
    out~append(self~deliverDelayed(item))
  end
  do pname over connectors~allIndexes
    delivered = connectors[pname]~advanceTick
    if delivered \= "" then out~append(delivered)
  end
  self~hsrpSync("tick")
  if self~reloadAtTick >= 0, tick >= self~reloadAtTick then do
    self~setReloadAtTick(-1)
    out~append("RELOAD parachute fired at tick" tick)
    out~append(self~reload(""))
  end
  return out
::method deliverDelayed
  use arg item
  if item[2]~isA(.array) then do
    src = item[2][1]; dst = item[2][2]; inName = item[2][3]
    vlan = item[2][4]; proto = item[2][5]; sip = item[2][6]
    dip = item[2][7]; dport = item[2][8]; size = item[2][9]
    payload = item[2][10]
  end
  else parse value item[2] with src dst inName vlan proto sip dip dport size payload
  was = self~recording; self~recording = .false
  d = self~injectFrameNow(src,dst,inName,vlan,proto,sip,dip,dport,size,"bypass-latency",payload)
  self~recording = was
  return "DELIVERED tick"self~tickNow d
::method injectFrameRaw
  /* arg: srcMac dstMac ingressName vlan(0=derive) proto srcIp dstIp dstPort
     returns "DECISION egress... reason". STP roles, EtherChannel
     bundling and port-security are enforced here, deterministically. */
  expose macs ifaces vlans framesIn
  use arg src, dst, inName, vlan, proto, srcIp, dstIp, dstPort, payload
  if payload = .nil then payload = ""
  framesIn = framesIn + 1
  src = src~upper; dst = dst~upper
  ing = self~ifaceByName(inName)
  if ing = .nil then return "DROP unknown-ingress-port" inName
  if ing["errDisabled"] then return "DROP err-disabled" ing["name"] ing["errReason"]
  if \ing["up"] then return "DROP ingress-shutdown" ing["name"]
  logical = ing; ingressName = ing["name"]
  if ing["channelGroup"] > 0, \self~isLogical(ing) then do
    bs = self~bundleState(ing["channelGroup"])
    bundled = .false
    do m over bs["bundled"]; if m["name"] = ing["name"] then bundled = .true; end
    if \bundled then -
      return "DROP etherchannel-suspended" ing["name"] -
        "channel-group" ing["channelGroup"] bs["suspended"]~makeString("L",",")
    logical = bs["logical"]; ingressName = logical["name"]
  end
  if self~isLogical(logical) then do
    bs = self~bundleState(logical["channelGroup"])
    if bs["bundled"]~items = 0 then -
      return "DROP etherchannel-no-bundled-member" logical["name"]
  end
  emode = self~effectiveMode(logical)
  if ing["name"] = self~spanDestName then -
    return "DROP span-destination" ing["name"] "normal traffic stopped"
  if proto = "arp", srcIp \= "" then -
    self~learnArp(srcIp, src, ing["name"])
  if payload~left(11) = "dhcp-offer:" | payload~left(9) = "dhcp-ack:" then do
    if self~dhcpSnoopOn(vlan), \ing["dhcpTrust"] then do
      self~logMsg("%DHCP_SNOOPING-5-DHCP_SNOOPING_DENY: server offer on untrusted" ing["name"])
      return "DROP dhcp-snooping-untrusted-server" ing["name"] "vlan" vlan
    end
    if payload~left(9) = "dhcp-ack:" then -
      self~learnDhcpBinding(payload, dst, vlan, ing["name"])
  end
  if proto = "arp", self~daiOn(vlan), \ing["daiTrust"] then do
    if \self~arpBindingValid(src, srcIp, vlan) then do
      self~logMsg("%SW_DAI-4-DHCP_SNOOPING_DENY: invalid ARP" srcIp src "on" ing["name"])
      return "DROP dai-invalid-arp" ing["name"] srcIp src -
        "(no DHCP snooping binding; static server disappears)"
    end
  end
  if payload~left(10) = "igmp-join:" then do
    parse var payload . ":" grp
    self~igmpJoin(grp, vlan, ing["name"])
  end
  if payload = "igmp-query" then self~igmpQuerySeen
  if ing["servicePolicy"] \= "" then self~policyCount(ing["name"])
  if dstIp~left(4) = "239." | (dstIp~left(4) = "224." & -
      dstIp \= "224.0.0.2" & dstIp \= "224.0.0.18") then do
    verdict = self~multicastVerdict(dstIp, ing)
    if verdict \= "" then return verdict
  end
  if dst = "FFFF.FFFF.FFFF" | dst~upper = "FFFF.FFFF.FFFF" then do
    if ing["stormLevel"] > 0 then do
      ing["stormCount"] = ing["stormCount"] + 1
      if ing["stormCount"] > ing["stormLevel"], -
          ing["stormAction"] = "shutdown" then do
        ing["errDisabled"] = .true; ing["errReason"] = "storm-control"
        ing["errTick"] = self~tickNow
        self~logMsg("%STORM_CONTROL-3-FILTERED: broadcast storm on" ing["name"] "err-disabled (action shutdown)")
        self~flushMacsOnPort(ing["name"])
        if logical["name"] \= ing["name"] then -
          self~flushMacsOnPort(logical["name"])
        self~noteTopologyChange("storm-control err-disable" ing["name"])
        return "DROP storm-control-shutdown" ing["name"] "err-disabled"
      end
    end
  end
  if emode = "routed" then -
    return "DROP routed-port-no-switchport" ingressName
  if vlan = 0 then do
    if emode = "trunk" then vlan = 1; else vlan = logical["vlan"]
  end
  if \vlans~hasIndex(vlan) then return "DROP unknown-vlan" vlan
  if emode = "access", logical["vlan"] \= vlan then -
    return "DROP access-vlan-mismatch" ingressName "vlan" vlan
  if emode = "trunk", \self~trunkAllows(logical, vlan) then -
    return "DROP trunk-vlan-not-allowed" ingressName "vlan" vlan
  if proto = "bpdu" then do
    self~bpduLog("BPDU rx" ing["name"] "vlan" vlan "from" src)
    if ing["portfast"], ing["bpduGuard"] then do
      ing["errDisabled"] = .true; ing["errReason"] = "bpdu-guard"
      ing["errTick"] = self~tickNow
      self~logMsg("%PM-4-ERR_DISABLE: bpduguard error detected on" ing["name"] "putting" ing["name"] "in err-disable state")
      self~flushMacsOnPort(ing["name"])
      self~noteTopologyChange("bpdu-guard err-disable" ing["name"])
      return "DROP bpdu-guard err-disabled" ing["name"]
    end
    r = self~stpRoleFor(logical, vlan)
    return "BPDU received" ing["name"] "vlan" vlan "role" r["role"] r["state"]
  end
  r = self~stpRoleFor(logical, vlan)
  if r["state"] = "blocking" then -
    return "DROP stp-blocking" ingressName "role" r["role"] "vlan" vlan
  if self~duplexMismatch(ing), self~effectiveDuplex(ing) = "half", -
     self~framesIn > 0 then do
    /* late collisions under load on the half-duplex fallback end:
       deterministic every 3rd frame once load is present */
    if self~framesIn // 3 = 0 then do
      self~connectionFor(ing["name"])~noteCollision
      self~logMsg("%LINK-4-ERROR: Late collision on" ing["name"] "(duplex mismatch: auto fell back to half vs hardcoded full)")
      return "DROP late-collision" ing["name"] "duplex-mismatch half-fallback frame" self~framesIn
    end
  end
  psIface = ing
  if \ing["psEnabled"], logical["psEnabled"] then psIface = logical
  psDrop = self~psCheckIngress(psIface, src)
  if psDrop \= "" then return psDrop
  if \self~aclCheck(ing["aclIn"], proto, srcIp, dstIp, dstPort) then -
    return "DROP acl-in" ing["aclIn"] ing["name"]
  if logical["name"] \= ing["name"], logical["aclIn"] \= ing["aclIn"], -
     \self~aclCheck(logical["aclIn"], proto, srcIp, dstIp, dstPort) then -
    return "DROP acl-in" logical["aclIn"] logical["name"]
  do f over ifaces
    if f["mode"] = "svi", f["vlan"] = vlan, f["aclIn"] \= "" then
      if \self~aclCheck(f["aclIn"], proto, srcIp, dstIp, dstPort) then -
        return "DROP acl-in-svi" f["aclIn"] f["name"]
  end
  if payload~left(11) = "FHRP-HELLO " then do
    verdict = self~receiveHsrpHello(payload, ingressName, vlan, src)
    if verdict \= "" then return verdict
  end
  self~learnMac(src, ingressName, vlan)
  if proto = "arp", payload~left(12) = "arp-request:" then do
    /* answer who-has for our own SVI/management address (v3.4,
       Claude joint-loop finding): a manager that knows only the
       IP must be able to learn the hardware address. Only in the
       SVI's own VLAN, only while the SVI is up; request target in
       payload must agree with dstIp when both are given. */
    parse var payload . ":" wantIp
    if wantIp = "" then wantIp = dstIp
    svi = .nil; grp = .nil
    if wantIp = dstIp | dstIp = "" then do
      svi = self~sviForIp(wantIp, vlan)
      if svi = .nil then grp = self~fhrpGroupForVip(wantIp, vlan)
    end
    if grp \= .nil, grp["hsrpState"] = "Init" then do
      self~hsrpSync("arp for vip")
      grp = self~fhrpGroupForVip(wantIp, vlan)
    end
    grpActive = .false
    if grp \= .nil, grp["hsrpState"] = "Active" then grpActive = .true
    if svi \= .nil | grpActive then do
      /* VIP: only the Active answers, with the virtual MAC.
         A Standby does not answer and does not consume: it L2
         forwards the broadcast like any switch, so an Active
         beyond it still hears the request, and in a triangle
         STP blocking stops the second copy (REQ-00016545-2). */
      replyMac = self~hwMac; via = "svi"
      if grp \= .nil then do
        replyMac = self~hsrpVirtualMac(grp)
        via = grp["hsrpProto"]" group" grp["hsrpGroup"] "active"
      end
      pend = .directory~new
      pend["dstMac"] = src; pend["dstIp"] = srcIp
      pend["srcIp"] = wantIp; pend["srcMac"] = replyMac
      pend["vlan"] = vlan; pend["ingress"] = ing["name"]
      self~setArpPending(pend)
      self~learnArp(srcIp, src, ing["name"])
      return "ARP-REPLY" ing["name"] "vlan" vlan "to" srcIp -
        wantIp "is-at" replyMac "("via")"
    end
  end
  if proto = "udp", dstPort = 161, payload~left(5) = "UDP1 ", -
     self~snmpModule \= .nil, self~isSviIp(dstIp) then do
    parse var payload . udpSrcPort udpHex
    if udpHex = "-" then reqBytes = ""; else reqBytes = udpHex~x2c
    reply = self~snmpModule~answer(reqBytes, srcIp)
    if reply = .nil then -
      return "DROP snmp-silent" ingressName "from" srcIp -
        "(wrong community or malformed; counted, no reply)"
    pend = .directory~new
    pend["bytes"] = reply; pend["dstMac"] = src; pend["dstIp"] = srcIp
    pend["dstPort"] = udpSrcPort; pend["srcIp"] = dstIp
    pend["vlan"] = vlan; pend["ingress"] = ing["name"]
    self~setSnmpPending(pend)
    return "SNMP-REPLY" ing["name"] "vlan" vlan "to" srcIp":"udpSrcPort -
      reply~length "bytes"
  end
  /* Local delivery and inter-VLAN routing (REQ-00016545 1-3):
     a frame addressed to this switch (hardware MAC, or the
     virtual MAC while Active) is taken by the switch, answered
     or routed between its VLANs -- never flooded as unknown
     unicast. A Standby receiving a virtual-MAC frame does not
     take it: it L2 forwards toward the Active like any switch. */
  if dstIp \= "", dstIp \= "255.255.255.255", -
     proto \= "bpdu", payload~left(11) \= "FHRP-HELLO " then do
    grpByMac = self~fhrpGroupForVmac(dst, vlan)
    toMe = (dst = self~hwMac)
    toVipActive = .false
    if grpByMac \= .nil, grpByMac["hsrpState"] = "Active" then -
      toVipActive = .true
    if grpByMac \= .nil, grpByMac["hsrpState"] = "Init" then do
      self~hsrpSync("frame to vip")
      grpByMac = self~fhrpGroupForVmac(dst, vlan)
      toVipActive = .false
      if grpByMac \= .nil, grpByMac["hsrpState"] = "Active" then -
        toVipActive = .true
    end
    localIf = self~localIfaceForIp(dstIp, vlan)
    vipGrp = self~fhrpGroupForVip(dstIp, vlan)
    vipActive = .false
    if vipGrp \= .nil, vipGrp["hsrpState"] = "Active" then -
      vipActive = .true
    if proto = "arp", (toMe | toVipActive) then do
      self~learnArp(srcIp, src, ing["name"])
      return "LOCAL-DELIVERY" ing["name"] "vlan" vlan -
        "arp consumed by" self~hostname "("payload")"
    end
    if toMe | toVipActive | -
       ((dst = "FFFF.FFFF.FFFF") & (localIf \= .nil | -
         vipActive)) then do
      if localIf \= .nil | -
         vipActive then do
        if proto = "icmp", payload = "echo-request" then do
          replyMac = self~hwMac
          if vipActive, dstIp = vipGrp["hsrpVip"] then -
            replyMac = self~hsrpVirtualMac(vipGrp)
          pend = .directory~new
          pend["kind"] = "icmp-reply"; pend["dstMac"] = src
          pend["dstIp"] = srcIp; pend["srcIp"] = dstIp
          pend["srcMac"] = replyMac; pend["vlan"] = vlan
          pend["ingress"] = ing["name"]
          self~setLocalPending(pend)
          self~learnArp(srcIp, src, ing["name"])
          return "LOCAL-REPLY" ing["name"] "vlan" vlan "to" srcIp -
            "echo-reply from" dstIp "mac" replyMac
        end
        if proto = "icmp" then -
          return "LOCAL-DELIVERY" ing["name"] "vlan" vlan -
            "icmp" payload "to" dstIp "consumed by" self~hostname
        /* other protocols to a local address fall through to
           their service handlers / forwarding below */
      end
      else do
        /* addressed to us as gateway, destination elsewhere */
        if \self~ipRouting then -
          return "DROP no-ip-routing" ing["name"] "vlan" vlan -
            "frame to" dst "for" dstIp -
            "dropped: ip routing not enabled on" self~hostname
        egressIf = self~routeEgressFor(dstIp)
        if egressIf = .nil then -
          return "DROP no-route" ing["name"] "vlan" vlan -
            "no connected route to" dstIp "on" self~hostname
        if egressIf["aclOut"] \= "", -
           \self~aclCheck(egressIf["aclOut"], proto, srcIp, dstIp, dstPort) then -
          return "DROP acl-out-svi" egressIf["aclOut"] egressIf["name"]
        egressVlan = egressIf["vlan"]
        if egressIf["mode"] = "routed" then egressVlan = vlan
        pend = .directory~new
        pend["kind"] = "routed"; pend["egressIface"] = egressIf["name"]
        pend["egressVlan"] = egressVlan
        pend["srcMac"] = self~egressMacFor(egressIf)
        pend["srcIp"] = srcIp; pend["dstIp"] = dstIp
        pend["proto"] = proto; pend["dstPort"] = dstPort
        pend["payload"] = payload; pend["ingress"] = ing["name"]
        pend["size"] = 64
        self~setLocalPending(pend)
        self~learnArp(srcIp, src, ing["name"])
        return "ROUTED" egressIf["name"] "vlan" egressVlan -
          "via" pend["srcMac"] "to" dstIp "from" srcIp "("proto")"
      end
    end
  end
  broadcast = (dst = "FFFF.FFFF.FFFF" | dst = "FF:FF:FF:FF:FF:FF")
  e = self~macEntry(dst, vlan)
  if \broadcast, e \= .nil then do
    eg = self~ifaceByName(e["port"])
    if eg = .nil then return "DROP mac-port-missing" e["port"]
    egLogical = eg; memberName = ""
    if eg["channelGroup"] > 0, \self~isLogical(eg) then -
      egLogical = self~ensurePortChannel(eg["channelGroup"], eg)
    if egLogical["name"] = ingressName then return "DROP hairpin" egLogical["name"]
    if egLogical["errDisabled"] then -
      return "DROP err-disabled" egLogical["name"] egLogical["errReason"]
    if \egLogical["up"] then return "DROP egress-shutdown" egLogical["name"]
    egMode = self~effectiveMode(egLogical)
    if egMode = "trunk", \self~trunkAllows(egLogical, vlan) then -
      return "DROP egress-trunk-vlan-not-allowed" egLogical["name"] "vlan" vlan
    if egMode = "access", egLogical["vlan"] \= vlan then -
      return "DROP egress-access-vlan-mismatch" egLogical["name"] "vlan" vlan
    er = self~stpRoleFor(egLogical, vlan)
    if er["state"] = "blocking" then -
      return "DROP stp-blocking" egLogical["name"] "role" er["role"] "vlan" vlan
    if self~isLogical(egLogical) then do
      member = self~chooseChannelMember(egLogical["channelGroup"], -
        src, dst, vlan, proto, srcIp, dstIp, dstPort)
      if member = .nil then -
        return "DROP etherchannel-no-bundled-member" egLogical["name"]
      memberName = member["name"]
    end
    if \self~aclCheck(egLogical["aclOut"], proto, srcIp, dstIp, dstPort) then -
      return "DROP acl-out" egLogical["aclOut"] egLogical["name"]
    if memberName \= "" then -
      return "FORWARD" egLogical["name"] "member" memberName "vlan" vlan -
        "known-unicast via-etherchannel load-balance" self~loadBalanceMode
    return "FORWARD" egLogical["name"] "vlan" vlan "known-unicast"
  end
  out = ""; blocked = ""
  do f over ifaces
    if f["mode"] = "svi" then iterate
    if f["name"] = ingressName | f["name"] = ing["name"] then iterate
    if \self~isLogical(f), f["channelGroup"] > 0 then iterate
    if self~isLogical(f), logical["name"] = f["name"] then iterate
    if \f["up"] | f["errDisabled"] then iterate
    fm = self~effectiveMode(f)
    carries = .false
    if fm = "access", f["vlan"] = vlan then carries = .true
    if fm = "trunk", self~trunkAllows(f, vlan) then carries = .true
    if \carries then iterate
    fr = self~stpRoleFor(f, vlan)
    if fr["state"] = "blocking" then do
      blocked = blocked f["name"]":"fr["role"]
      iterate
    end
    if self~isLogical(f) then do
      member = self~chooseChannelMember(f["channelGroup"], -
        src, dst, vlan, proto, srcIp, dstIp, dstPort)
      if member = .nil then do
        blocked = blocked f["name"]":no-bundled-member"
        iterate
      end
      token = f["name"]"/"member["name"]
      if fm = "trunk" then token = token"(tagged" vlan")"
      out = out token
    end
    else if fm = "access" then out = out f["name"]
    else out = out f["name"]"(tagged" vlan")"
  end
  kind = "unknown-unicast"; if broadcast then kind = "broadcast"
  if out~strip = "" then -
    return "DROP flood-no-forwarding-egress" "vlan" vlan kind -
      "stp-blocked" blocked~strip
  d = "FLOOD" out~strip "vlan" vlan kind
  if blocked \= "" then d = d "stp-blocked" blocked~strip
  return d
::method journal; expose journal; return journal
::method recording; expose recording; return recording
::method "recording="; expose recording; use arg recording
::method record
  expose journal recording; use arg entry
  if recording then journal~append(entry)
::method injectFrame
  expose tick delayed
  use arg src, dst, inName, vlan, proto, srcIp, dstIp, dstPort, size, payload
  if \size~datatype("W") then size = 64
  if payload = .nil then payload = ""
  self~record("FRAME" src dst inName vlan proto srcIp dstIp dstPort size payload~c2x)
  tick = tick + 1
  return self~injectFrameNow(src,dst,inName,vlan,proto,srcIp,dstIp,dstPort,size,.false,payload)
::method decisionEgresses
  /* token-exact egress match: Gi0/1 must not match inside Gi0/10,
     and Port-channel1/Gi0/2 matches member Gi0/2 */
  use arg decision, portName
  part = decision
  parse var part part " fault-dropped" .
  parse var part part " stp-blocked" .
  parse var part part " via-" .
  do w over part~makeArray(" ")
    token = w
    parse var token token "(" .
    if token = portName then return .true
    if token~right(portName~length + 1) = "/"portName then return .true
  end
  return .false
::method injectFrameNow
  expose segments delivering tick delayed connectors
  use arg src, dst, inName, vlan, proto, srcIp, dstIp, dstPort, size, bypass, payload
  if \size~datatype("W") then size = 64
  self~controlSync("frame")
  ing = self~ifaceByName(inName)
  if ing = .nil then return "DROP unknown-ingress-port" inName
  if vlan = 0 then do
    if self~effectiveMode(ing) \= "trunk" then vlan = ing["vlan"]
    else vlan = ing["nativeVlan"]
    if ing["channelGroup"] > 0, \self~isLogical(ing) then do
      lf = self~logicalIface(ing["channelGroup"])
      if lf \= .nil, self~effectiveMode(lf) \= "trunk" then vlan = lf["vlan"]
    end
  end
  /* ingress through its NetworkConnection: faults live there */
  conn = self~connectionFor(ing["name"])
  verdict = conn~traverse("in", src, dst, vlan, size, tick, bypass)
  parse var verdict action rest
  if action = "DROP" then return "DROP" rest
  if action = "DELAY" then do
    parse var rest ticks
    delayed~append(.array~of(tick + ticks, -
      .array~of(src, dst, inName, vlan, proto, srcIp, dstIp, -
        dstPort, size, payload)))
    return "DELAYED" ing["name"] "latency" ticks "ticks"
  end
  if action = "RETAG" then parse var rest vlan
  if action = "SPOOF" then parse var rest src
  /* port MTU enforced where a neighbour plugs in (connector-facing
     ingress); injected frames on bare ports keep the old model
     where medium MTU governs (fibre jumbo) */
  if size > ing["mtu"], self~connectorFor(ing["name"]) \= .nil then -
    return "DROP mtu-exceeded" ing["name"] "size" size "mtu" ing["mtu"]
  decision = self~injectFrameRaw(src,dst,inName,vlan,proto,srcIp,dstIp,dstPort,payload)
  self~spanMirror(ing, decision, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload)
  /* egress through each egress NetworkConnection */
  decision = self~egressFaults(decision, src, dst, vlan, size)
  self~captureEgress(decision, src, dst, vlan, proto, srcIp, dstIp, -
    dstPort, size, payload)
  /* egress to segments/connectors, never back out the arriving port;
     endpoint-originated frames must egress other connectors */
  do portName over segments~allIndexes
    if portName = ing["name"] then iterate
    egressPart = decision
    parse var egressPart egressPart " fault-dropped" .
    parse var egressPart egressPart " stp-blocked" .
    parse var egressPart egressPart " via-" .
    if decision~word(1) = "FORWARD" | decision~word(1) = "FLOOD", -
       self~decisionEgresses(decision, portName) then do
      seg = segments[portName]
      delivering = .true
      peer = seg~deliver(self, portName, src, dst, vlan, proto, srcIp, dstIp, dstPort)
      delivering = .false
      decision = decision "via-vnet:"seg~name "->" peer
    end
  end
  do portName over connectors~allIndexes
    if portName = ing["name"] then iterate
    egressPart = decision
    parse var egressPart egressPart " fault-dropped" .
    parse var egressPart egressPart " stp-blocked" .
    parse var egressPart egressPart " via-" .
    if decision~word(1) = "FORWARD" | decision~word(1) = "FLOOD", -
       self~decisionEgresses(decision, portName) then do
      conn = connectors[portName]
      egressVlan = vlan
      egIface = self~ifaceByName(portName)
      if egIface \= .nil, self~effectiveMode(egIface) = "trunk", -
         egIface["nativeVlan"] = vlan then egressVlan = 0
      peer = conn~deliver(self, portName, src, dst, egressVlan, proto, srcIp, dstIp, dstPort, size, payload)
      decision = decision "via-connector:"conn~name"("conn~medium") ->" peer
    end
  end
  if decision~word(1) = "SNMP-REPLY", self~snmpPending \= .nil then do
    pend = self~snmpPending; self~setSnmpPending(.nil)
    conn = connectors[pend["ingress"]]
    if conn \= .nil then do
      peer = conn~deliver(self, pend["ingress"], self~hwMac, -
        pend["dstMac"], pend["vlan"], "udp", pend["srcIp"], -
        pend["dstIp"], pend["dstPort"], 42 + pend["bytes"]~length, -
        "UDP1 161" pend["bytes"]~c2x)
      decision = decision "via-connector:"conn~name" ->" peer
    end
  end
  if decision~word(1) = "ARP-REPLY", self~arpPending \= .nil then do
    pend = self~arpPending; self~setArpPending(.nil)
    conn = connectors[pend["ingress"]]
    replyMac = pend["srcMac"]; if replyMac = .nil then replyMac = self~hwMac
    if conn \= .nil then do
      peer = conn~deliver(self, pend["ingress"], replyMac, -
        pend["dstMac"], pend["vlan"], "arp", pend["srcIp"], -
        pend["dstIp"], 0, 64, -
        "arp-reply:"pend["srcIp"]":"replyMac)
      decision = decision "via-connector:"conn~name" ->" peer
    end
    else decision = decision "(no connector on ingress; reply not delivered)"
  end
  if (decision~word(1) = "LOCAL-REPLY" | decision~word(1) = "ROUTED"), -
     self~localPending \= .nil then do
    pend = self~localPending; self~setLocalPending(.nil)
    pend["size"] = size
    decision = decision self~deliverLocal(pend)
  end
  return decision
::method deliverLocal
  /* Originate a local reply, or the routed frame, out real
     ports/connectors (faults traverse there). Routed: resolve
     the destination by ARP in the egress VLAN first if needed,
     exactly as a router would; no ARP reply, no delivery, and
     the drop is named in the decision. */
  expose connectors segments tick arpEntries
  use arg pend
  if pend["kind"] = "icmp-reply" then do
    conn = connectors[pend["ingress"]]
    seg = segments[pend["ingress"]]
    if conn = .nil, seg = .nil then -
      return "(no connector on ingress; reply not delivered)"
    verdict = self~connectionFor(pend["ingress"])~traverse("out", -
      pend["srcMac"], pend["dstMac"], pend["vlan"], 64, tick)
    parse var verdict action rest
    if action = "DROP" then return "DROP" rest
    out = ""
    if conn \= .nil then -
      out = out "via-connector:"conn~name" ->" conn~deliver(self, -
        pend["ingress"], pend["srcMac"], pend["dstMac"], pend["vlan"], -
        "icmp", pend["srcIp"], pend["dstIp"], 0, 64, "echo-reply")
    if seg \= .nil then -
      out = out "via-vnet:"seg~name "->" seg~deliver(self, -
        pend["ingress"], pend["srcMac"], pend["dstMac"], pend["vlan"], -
        "icmp", pend["srcIp"], pend["dstIp"], 0, 64, "echo-reply")
    return out~strip
  end
  egressIf = self~ifaceByName(pend["egressIface"])
  egressVlan = pend["egressVlan"]
  dstMac = ""
  if arpEntries~hasIndex(pend["dstIp"]) then -
    dstMac = arpEntries[pend["dstIp"]]["mac"]
  arpNote = "known-arp" dstMac
  if dstMac = "" then do
    arpNote = "arp-resolution"
    srcIpForArp = egressIf["ip"]
    if egressIf["hsrpGroup"] > 0, egressIf["hsrpState"] = "Active" then -
      srcIpForArp = egressIf["hsrpVip"]
    do ep over self~hsrpEgressPorts(egressIf, egressVlan)
      pf = ep[1]; portName = ep[2]
      ev = egressVlan
      if self~effectiveMode(pf) = "trunk", pf["nativeVlan"] = egressVlan then -
        ev = 0
      if connectors~hasIndex(portName) then -
        connectors[portName]~deliver(self, portName, pend["srcMac"], -
          "FFFF.FFFF.FFFF", ev, "arp", srcIpForArp, pend["dstIp"], -
          0, 64, "arp-request:"pend["dstIp"])
      if segments~hasIndex(portName) then -
        segments[portName]~deliver(self, portName, pend["srcMac"], -
          "FFFF.FFFF.FFFF", ev, "arp", srcIpForArp, pend["dstIp"], -
          0, 64, "arp-request:"pend["dstIp"])
    end
    if arpEntries~hasIndex(pend["dstIp"]) then -
      dstMac = arpEntries[pend["dstIp"]]["mac"]
  end
  if dstMac = "" then -
    return "DROP arp-no-reply" pend["dstIp"] "vlan" egressVlan -
      "(routed frame dropped; destination did not answer ARP)"
  /* egress ports: known unicast port if learned in egress VLAN,
     else flood the egress VLAN ports */
  ports = .array~new
  entry = self~macEntry(dstMac, egressVlan)
  if entry \= .nil then do
    pf = self~ifaceByName(entry["port"])
    if pf \= .nil, self~portCarriesVlan(pf, egressVlan), -
       self~stpRoleFor(pf, egressVlan)["state"] \= "blocking" then -
      ports~append(.array~of(pf, pf["name"]))
  end
  if ports~items = 0 then ports = self~hsrpEgressPorts(egressIf, egressVlan)
  out = arpNote
  delivered = 0
  do ep over ports
    pf = ep[1]; portName = ep[2]
    if pf["aclOut"] \= "", -
       \self~aclCheck(pf["aclOut"], pend["proto"], pend["srcIp"], -
         pend["dstIp"], pend["dstPort"]) then do
      out = out portName":DROP-acl-out-"pf["aclOut"]; iterate
    end
    verdict = self~connectionFor(portName)~traverse("out", -
      pend["srcMac"], dstMac, egressVlan, pend["size"], tick)
    parse var verdict action rest
    if action = "DROP" then do
      out = out portName":DROP-"rest; iterate
    end
    ev = egressVlan
    if self~effectiveMode(pf) = "trunk", pf["nativeVlan"] = egressVlan then -
      ev = 0
    if connectors~hasIndex(portName) then do
      peer = connectors[portName]~deliver(self, portName, -
        pend["srcMac"], dstMac, ev, pend["proto"], pend["srcIp"], -
        pend["dstIp"], pend["dstPort"], pend["size"], pend["payload"])
      out = out "via-connector:"connectors[portName]~name -
        "("portName") ->" peer
      delivered = delivered + 1
    end
    if segments~hasIndex(portName) then do
      peer = segments[portName]~deliver(self, portName, -
        pend["srcMac"], dstMac, ev, pend["proto"], pend["srcIp"], -
        pend["dstIp"], pend["dstPort"], pend["size"], pend["payload"])
      out = out "via-vnet:"segments[portName]~name "("portName") ->" peer
      delivered = delivered + 1
    end
  end
  if delivered = 0 then -
    out = out "DROP routed-no-egress vlan" egressVlan -
      "(no forwarding port carrying the egress VLAN)"
  return out
::method egressFaults
  expose tick
  use arg decision, src, dst, vlan, size
  parse var decision verb rest
  if verb = "FORWARD" then do
    egName = rest~word(1)
    names = .array~of(egName)
    if rest~word(2) = "member" then names~append(rest~word(3))
    do nm over names
      c = self~connectionFor(nm)
      if c \= .nil then do
        verdict = c~traverse("out", src, dst, vlan, size, tick)
        parse var verdict action r
        if action = "DROP" then return "DROP" r
        if action = "DELAY" then return decision "egress-latency" r
      end
    end
    return decision
  end
  if verb = "FLOOD" then do
    out = ""; dropped = ""
    do w over rest~makeArray(" ")
      if w = "vlan" then leave
      port = w; parse var port port "(" .
      names = .array~of(port)
      if port~left(12) = "Port-channel" then do
        parse var port logicalName "/" memberName
        names = .array~of(logicalName, memberName)
      end
      dropReason = ""
      do nm over names
        c = self~connectionFor(nm)
        if c \= .nil then do
          verdict = c~traverse("out", src, dst, vlan, size, tick)
          parse var verdict action r
          if action = "DROP" then dropReason = r
        end
      end
      if dropReason \= "" then dropped = dropped port":"dropReason
      else out = out w
    end
    tail = rest~substr(rest~pos(" vlan "))
    if out~strip = "" then return "DROP flood-all-egress-faulted" dropped~strip
    d = "FLOOD" out~strip tail
    if dropped \= "" then d = d "fault-dropped" dropped~strip
    return d
  end
  return decision
::method setDelivering; expose delivering; use arg delivering
::method joinSegment
  expose segments; use arg seg, portName
  f = self~ifaceByName(portName)
  segments[f["name"]] = seg
  seg~join(self, f["name"])
  return "joined" seg~name "on" f["name"]
::method freeze
  expose macs acls framesIn journal connections tick delayed connectors
  o = .array~of("CISCO-SWITCH-STATE 2", self~runningConfig, "MACS")
  do m over macs~allIndexes~sort
    o~append(macs[m]["mac"] macs[m]["port"] macs[m]["vlan"] macs[m]["static"])
  end
  o~append("COUNTERS" framesIn)
  do name over acls~allIndexes~sort
    acl = acls[name]; hits = ""
    do r over acl["rules"]; hits = hits r["hits"]; end
    o~append("ACLHITS" name acl["implicit"] hits~strip)
  end
  o~append("CONNECTIONS")
  do name over connections~allIndexes~sort
    o~append(connections[name]~serialise)
  end
  o~append("CONNECTORS")
  do pname over connectors~allIndexes~sort
    o~append(connectors[pname]~freezeLine(self, pname))
  end
  do line over self~controlSerialise(.true); o~append(line); end
  o~append("TICKSTATE" tick delayed~items)
  do item over delayed; o~append("DELAYED" item[1] item[2]); end
  o~append("JOURNAL")
  do e over journal; o~append(e); end
  o~append("END-STATE")
  if self~startupConfigText~left(1) \= "%" then -
    o~append("STARTUPHEX" self~hexOf(self~startupConfigText))
  if self~logBuffer~items > 0 then -
    o~append("LOGHEX" self~hexOf(self~logBuffer~makeString("L")))
  if self~vlanDat~items > 0 then do
    datLines = .array~new
    do v over self~vlanDat~allIndexes~sort
      only = 0; if self~vlanDatOnly~hasIndex(v) then only = 1
      datLines~append(v self~vlanDat[v] only)
    end
    o~append("VLANDATHEX" self~hexOf(datLines~makeString("L")))
  end
  if self~debugAll then o~append("DEBUGALL 1")
  if self~macFormat \= "dot" then o~append("MACFORMAT" self~macFormat)
  if self~clockBase \= "" then -
    o~append("CLOCKHEX" self~hexOf(self~clockBase))
  if self~configRegister \= "0x2102" then -
    o~append("CONFIGREG" self~configRegister)
  o~append("HWMAC" self~hwMac)
  o~append("BOOTREG" self~bootConfigRegister self~rommon self~bootloop)
  if self~bootImage \= "" then o~append("BOOTIMAGE" self~bootImage)
  return o~makeString("L")
::method thaw class
  use arg text
  sw = .CiscoSwitch~new
  lines = text~makeArray("0a"x)
  /* config between line2 and MACS */
  cfg = ""; i = 2
  do while lines[i] \= "MACS"; cfg = cfg || lines[i] || "0a"x; i = i + 1; end
  tmp = "/tmp/cisco-thaw.cfg"
  st = .stream~new(tmp); st~open("write replace"); st~lineout(cfg); st~close
  sw~recording = .false; sw~reload(tmp); sw~recording = .true
  i = i + 1
  do while lines[i]~left(8) \= "COUNTERS"
    ln = lines[i]; parse var ln m port vlan static
    sw~restoreMacEntry(m, port, vlan, static)
    i = i + 1
  end
  ln = lines[i]; parse var ln . frames
  sw~setFramesIn(frames); i = i + 1
  do while lines[i] \= "JOURNAL", lines[i] \= "CONNECTIONS"
    ln = lines[i]; parse var ln . name implicit hits
    if sw~acls~hasIndex(name) then do
      sw~acls[name]["implicit"] = implicit
      do r over sw~acls[name]["rules"]
        parse var hits h hits; r["hits"] = h
      end
    end
    i = i + 1
  end
  if lines[i] = "CONNECTIONS" then do
    i = i + 1
    do while lines[i]~left(9) \= "TICKSTATE", lines[i] \= "CONNECTORS"
      sw~restoreConnection(lines[i]); i = i + 1
    end
    if lines[i] = "CONNECTORS" then do
      i = i + 1
      do while lines[i]~left(9) \= "TICKSTATE", lines[i] \= "CONTROL 1"
        sw~restoreConnector(lines[i]); i = i + 1
      end
    end
    if lines[i] = "CONTROL 1" then do
      controlLines = .array~new
      do while lines[i] \= "END-CONTROL"
        controlLines~append(lines[i]); i = i + 1
      end
      controlLines~append(lines[i]); i = i + 1
      sw~restoreControl(controlLines)
    end
    ln = lines[i]; parse var ln . t n; sw~setTick(t); i = i + 1
    do k = 1 to n
      ln = lines[i]; parse var ln . when frame
      sw~addDelayed(when, frame); i = i + 1
    end
  end
  i = i + 1
  do while lines[i] \= "END-STATE"
    sw~journal~append(lines[i]); i = i + 1
  end
  sawStartup = .false; sawLog = .false
  do j = i + 1 to lines~items
    extraLine = lines[j]
    parse var extraLine key hex
    if key = "STARTUPHEX" then do
      sawStartup = .true
      sw~setStartupText(sw~unhexOf(hex~strip))
    end
    if key = "VLANDATHEX" then do
      do e over sw~unhexOf(hex~strip)~makeArray("0a"x)
        parse var e vid vname vonly
        sw~vlanDat[vid] = vname
        if vonly = 1 then sw~vlanDatOnly[vid] = 1
        if \sw~vlans~hasIndex(vid) then sw~vlans[vid] = vname
      end
    end
    if key = "DEBUGALL" then sw~setDebugAll(.true)
    if key = "MACFORMAT" then sw~setMacFormat(hex~strip)
    if key = "CLOCKHEX" then sw~setClock(sw~unhexOf(hex~strip))
    if key = "CONFIGREG" then sw~setConfigRegister(hex~strip)
    if key = "HWMAC" then sw~setHwMac(hex~strip)
    if key = "BOOTREG" then do
      parse var hex breg brom bloop
      sw~setBootState(breg, brom, bloop)
    end
    if key = "BOOTIMAGE" then sw~setBootImage(hex~strip)
    if key = "LOGHEX" then do
      sawLog = .true
      sw~clearLog
      do e over sw~unhexOf(hex~strip)~makeArray("0a"x)
        sw~logBuffer~append(e)
      end
    end
  end
  if \sawStartup then sw~setStartupText("")
  if \sawLog then sw~clearLog
  sw~setStartupFile("")
  return sw
::method setStartupText; expose startupText; use arg startupText
::method setStartupFile; expose startupFile; use arg startupFile
::method setFramesIn; expose framesIn; use arg framesIn
::method framesIn; expose framesIn; return framesIn
::method setTick; expose tick; use arg tick
::method addDelayed
  expose delayed; use arg when, frame
  delayed~append(.array~of(when, frame))
::method restoreConnection
  expose connections; use arg line
  parse var line . name rest
  c = self~connectionFor(name)
  if c = .nil then do
    c = .NetworkConnection~new(name, "access"); connections[name] = c
  end
  c~restore(rest)
::method restoreConnector
  expose connectors; use arg line
  parse var line . cname medium localPort peerHost peerPort rest
  conn = .NetworkConnector~new
  conn~restoreStub(cname, medium, self, localPort, peerHost, peerPort, rest)
  connectors[localPort] = conn
::method runningConfig
  expose hostname secretHash vlans ifaces acls macs
  o = .array~of("hostname" hostname, "!")
  if self~servicePwEnc then o~append("service password-encryption")
  if secretHash \= "" then do; o~append("enable secret 5" secretHash); o~append("!"); end
  if self~enablePassword \= "" then do
    if self~servicePwEnc then do
      o~append("enable password 7" self~type7Encode(self~enablePassword))
      o~append("! type 7 is reversible encoding, not a hash (weak)")
    end
    else o~append("enable password" self~enablePassword)
    o~append("!")
  end
  if self~ipRouting then o~append("ip routing")
  if self~redundancyMode \= "sso" then o~append("redundancy mode" self~redundancyMode)
  if self~stackPriority \= 1 then o~append("switch priority" self~stackPriority)
  if self~stackMember \= 1 then o~append("switch" self~stackMember "provision emulator")
  if self~stpMode \= "pvst" then o~append("spanning-tree mode" self~stpMode)
  if self~timestampsVerbose then -
    o~append("service timestamps log datetime msec")
  if \self~cefEnabled then o~append("no ip cef")
  if \self~domainLookup then o~append("no ip domain-lookup")
  if self~bootImage \= "" then o~append("boot system flash:"self~bootImage)
  if self~aaaConfig~hasIndex("newModel"), self~aaaConfig["newModel"] = 1 then -
    o~append("aaa new-model")
  if self~aaaConfig~hasIndex("radiusHost") then -
    o~append("radius-server host" self~aaaConfig["radiusHost"] -
      "key 5" self~aaaConfig["radiusKeyHash"])
  if self~aaaConfig~hasIndex("authLogin") then o~append(self~aaaConfig["authLogin"])
  if self~aaaConfig~hasIndex("authzExec") then o~append(self~aaaConfig["authzExec"])
  if self~aaaConfig~hasIndex("sourceInterface") then -
    o~append("ip radius source-interface" self~aaaConfig["sourceInterface"])
  if self~httpConfig~hasIndex("server"), self~httpConfig["server"] = 0 then -
    o~append("no ip http server")
  if self~httpConfig~hasIndex("server"), self~httpConfig["server"] = 1 then -
    o~append("ip http server")
  if self~httpConfig~hasIndex("secureServer"), self~httpConfig["secureServer"] = 1 then -
    o~append("ip http secure-server")
  if self~httpConfig~hasIndex("auth") then -
    o~append("ip http authentication" self~httpConfig["auth"])
  if self~snmpModule \= .nil then -
    do l over self~snmpModule~runningLines(self); o~append(l); end
  if self~natRule \= "" then o~append(self~natRule)
  if self~ipv6Module \= .nil then -
    do l over self~ipv6Module~runningLines; o~append(l); end
  if self~dhcpOption150 \= "" then o~append("option 150 ip" self~dhcpOption150)
  if self~bootTftp \= "" then o~append("boot system tftp" self~bootTftp)
  if self~domainName \= "" then o~append("ip domain-name" self~domainName)
  if self~rsaKeys then -
    o~append("crypto key generate rsa modulus" self~rsaModulus)
  if self~sshVersion \= 0 then o~append("ip ssh version" self~sshVersion)
  if self~bannerMotd \= "" then do; o~append("banner motd ^C" self~bannerMotd "^C"); o~append("!"); end
  if self~bannerLogin \= "" then do; o~append("banner login ^C" self~bannerLogin "^C"); o~append("!"); end
  do uname over self~users~allIndexes~sort
    u = self~users[uname]
    o~append("username" u["name"] "privilege" u["priv"] "secret 5" u["hash"])
  end
  if self~users~items > 0 then o~append("!")
  do v over vlans~allIndexes~sort
    if v = 1 then iterate
    if self~vlanDatOnly~hasIndex(v) then iterate
    o~append("vlan" v); o~append(" name" vlans[v]); o~append("exit"); o~append("!")
  end
  do name over acls~allIndexes~sort
    acl = acls[name]
    o~append("ip access-list" acl["kind"] name)
    do r over acl["rules"]; o~append(" "r["text"]); end
    o~append("exit"); o~append("!")
  end
  if self~defaultGateway \= "" then -
    o~append("ip default-gateway" self~defaultGateway)
  if self~bridgePriority \= 32768 then -
    o~append("spanning-tree priority" self~bridgePriority)
  do v over self~sortedNums(self~stpVlanPriorities)
    o~append("spanning-tree vlan" v "priority" self~stpVlanPriorities[v])
  end
  if self~bridgeMacExplicit \= "" then -
    o~append("spanning-tree bridge-address" self~bridgeMacExplicit)
  if self~vtpDomain \= "" then o~append("vtp domain" self~vtpDomain)
  if self~vtpMode \= "server" then o~append("vtp mode" self~vtpMode)
  if self~vtpVersion \= 2 then o~append("vtp version" self~vtpVersion)
  if self~vtpPasswordHash \= "" then -
    o~append("vtp password 5" self~vtpPasswordHash)
  if self~vtpRevision \= 0 then o~append("vtp revision" self~vtpRevision)
  if self~loadBalanceMode \= "src-dst-mac" then -
    o~append("port-channel load-balance" self~loadBalanceMode)
  if self~errRecoveryInterval > 0 then -
    o~append("errdisable recovery cause psecure-violation interval" -
      self~errRecoveryInterval)
  if self~bridgePriority \= 32768 | self~vtpDomain \= "" then o~append("!")
  do f over ifaces
    o~append("interface" f["name"])
    if f["desc"] \= "" then o~append(" description" f["desc"])
    if f["mode"] = "svi" | f["mode"] = "routed" then do
      if f["mode"] = "routed" then o~append(" no switchport")
      if f["ip"] \= "" then o~append(" ip address" f["ip"] f["mask"])
      if f["hsrpGroup"] > 0 then do
        kw = f["hsrpProto"]
        o~append(" "kw f["hsrpGroup"] "ip" f["hsrpVip"])
        o~append(" "kw f["hsrpGroup"] "priority" f["hsrpPriority"])
        if f["hsrpPreempt"] then do
          if f["hsrpPreemptDelay"] > 0 then -
            o~append(" "kw f["hsrpGroup"] "preempt delay minimum" f["hsrpPreemptDelay"])
          else o~append(" "kw f["hsrpGroup"] "preempt")
        end
        if f["hsrpHello"] \= 3 | f["hsrpHold"] \= 10 then -
          o~append(" "kw f["hsrpGroup"] "timers" f["hsrpHello"] f["hsrpHold"])
        if f["hsrpTrack"] \= "" then -
          o~append(" "kw f["hsrpGroup"] "track" f["hsrpTrack"] "decrement" f["hsrpTrackDecrement"])
      end
    end
    else do
      if f["mode"] = "dynamic-auto" then -
        o~append(" switchport mode dynamic auto")
      else if f["mode"] = "dynamic-desirable" then -
        o~append(" switchport mode dynamic desirable")
      else o~append(" switchport mode" f["mode"])
      if f["mode"] = "access" | f["mode"]~left(7) = "dynamic" then -
        o~append(" switchport access vlan" f["vlan"])
      if (f["mode"] = "trunk" | f["mode"]~left(7) = "dynamic"), -
         f["trunk"] \= "all" then -
        o~append(" switchport trunk allowed vlan" f["trunk"])
      if f["nativeVlan"] \= 1 then -
        o~append(" switchport trunk native vlan" f["nativeVlan"])
      if f["duplex"] \= "auto" then o~append(" duplex" f["duplex"])
      if f["speed"] \= "auto" then o~append(" speed" f["speed"])
      if f["poeWatts"] > 0 then -
        o~append(" power inline consumption" f["poeWatts"])
      if f["poeMode"] = "never" then o~append(" power inline never")
      if f["mtu"] \= 1500 then o~append(" mtu" f["mtu"])
      if f["dhcpTrust"] then o~append(" ip dhcp snooping trust")
      if f["daiTrust"] then o~append(" ip arp inspection trust")
      if f["hsrpGroup"] > 0 then do
        kw = f["hsrpProto"]
        o~append(" "kw f["hsrpGroup"] "ip" f["hsrpVip"])
        o~append(" "kw f["hsrpGroup"] "priority" f["hsrpPriority"])
        if f["hsrpPreempt"] then do
          if f["hsrpPreemptDelay"] > 0 then -
            o~append(" "kw f["hsrpGroup"] "preempt delay minimum" f["hsrpPreemptDelay"])
          else o~append(" "kw f["hsrpGroup"] "preempt")
        end
        if f["hsrpHello"] \= 3 | f["hsrpHold"] \= 10 then -
          o~append(" "kw f["hsrpGroup"] "timers" f["hsrpHello"] f["hsrpHold"])
        if f["hsrpTrack"] \= "" then -
          o~append(" "kw f["hsrpGroup"] "track" f["hsrpTrack"] "decrement" f["hsrpTrackDecrement"])
      end
      if f["dtpNonegotiate"] then o~append(" switchport nonegotiate")
      if f["portfast"] then o~append(" spanning-tree portfast")
      if f["stpPortPriority"] \= 128 then -
        o~append(" spanning-tree port-priority" f["stpPortPriority"])
      if f["stpCost"] > 0 then o~append(" spanning-tree cost" f["stpCost"])
      if f["bpduGuard"] then o~append(" spanning-tree bpduguard enable")
      if f["rootGuard"] then o~append(" spanning-tree guard root")
      if f["channelGroup"] > 0, \self~isLogical(f) then -
        o~append(" channel-group" f["channelGroup"] "mode" f["channelMode"])
      if f["psEnabled"] then do
        o~append(" switchport port-security")
        if f["psMax"] \= 1 then -
          o~append(" switchport port-security maximum" f["psMax"])
        if f["psViolation"] \= "shutdown" then -
          o~append(" switchport port-security violation" f["psViolation"])
        if f["psSticky"] then -
          o~append(" switchport port-security mac-address sticky")
        do mac over f["psMacs"]~allIndexes~sort
          if f["psMacs"][mac] = "sticky" then -
            o~append(" switchport port-security mac-address sticky" mac)
          if f["psMacs"][mac] = "static" then -
            o~append(" switchport port-security mac-address" mac)
        end
      end
    end
    if f["voiceVlan"] > 0 then o~append(" switchport voice vlan" f["voiceVlan"])
    if f["natRole"] \= "" then o~append(" ip nat" f["natRole"])
    if f["aclIn"] \= "" then o~append(" ip access-group" f["aclIn"] "in")
    if f["aclOut"] \= "" then o~append(" ip access-group" f["aclOut"] "out")
    if \f["up"] then o~append(" shutdown")
    o~append("exit"); o~append("!")
  end
  do m over macs~allIndexes~sort
    if macs[m]["static"] then -
      o~append("mac address-table static" macs[m]["mac"] "vlan" macs[m]["vlan"] "interface" macs[m]["port"])
  end
  do ip over self~arpEntries~allIndexes~sort
    e = self~arpEntries[ip]
    if e["type"] = "ARPA-static" then -
      o~append("arp" ip e["mac"] "arpa")
  end
  if self~loginLocal | self~logSync | self~consoleBaud \= 9600 | self~consoleFormat \= "8N1/none" | -
     self~consoleExecTimeout > 0 then do
    o~append("line console 0")
    if self~loginLocal then o~append(" login local")
    if self~logSync then o~append(" logging synchronous")
    if self~consoleExecTimeout > 0 then -
      o~append(" exec-timeout" (self~consoleExecTimeout % 60) (self~consoleExecTimeout // 60))
    if self~consoleBaud \= 9600 then o~append(" speed" self~consoleBaud)
    if self~consoleFormat \= "8N1/none" then -
      o~append(" console-format" self~consoleFormat)
    o~append("exit"); o~append("!")
  end
  /* per-range VTY sections, non-default only: hardening 0-4 alone
     shows no 5-15 section at all, which is how the hole hides */
  do r over .array~of("0-4","5-15")
    e = self~vtyRanges[r]
    if e["transport"] = "" & e["accessClass"] = "" & -
       \e["loginLocal"] & e["execTimeout"] = 0 then iterate
    parse var r lo "-" hi
    o~append("line vty" lo hi)
    if e["loginLocal"] then o~append(" login local")
    if e["execTimeout"] > 0 then -
      o~append(" exec-timeout" (e["execTimeout"] % 60) (e["execTimeout"] // 60))
    if e["accessClass"] \= "" then -
      o~append(" access-class" e["accessClass"] "in")
    if e["transport"] \= "" then -
      o~append(" transport input" e["transport"])
    o~append("exit"); o~append("!")
  end
  o~append("end")
  return o~makeString("L")
::method digest
  return self~hash(self~runningConfig)
::method stateDigest
  expose macs connections tick connectors
  s = self~runningConfig "tick" tick
  do name over connections~allIndexes~sort
    s = s connections[name]~serialise
  end
  do m over macs~allIndexes~sort
    s = s m macs[m]["port"] macs[m]["vlan"] macs[m]["static"]
  end
  do pname over connectors~allIndexes~sort
    s = s connectors[pname]~freezeLine(self, pname)
  end
  s = s self~controlSerialise(.false)~makeString("L")
  s = s "startup" self~startupConfigText
  do v over self~vlanDat~allIndexes~sort
    s = s "vlandat" v self~vlanDat[v] self~vlanDatOnly~hasIndex(v)
  end
  s = s "debug" self~debugAll "macfmt" self~macFormat
  return self~hash(s)
::method writeMemory
  expose startupFile startupText; use arg file
  if file \= "" then startupFile = file
  startupText = self~runningConfig
  if startupFile \= "" then do
    st = .stream~new(startupFile); st~open("write replace")
    st~lineout(startupText); st~close
  end
  self~logMsg("%SYS-5-CONFIG_I: Configured from console (write memory)")
  return "Building configuration... [OK]"
::method eraseStartup
  expose startupFile startupText; use arg file
  if file \= "" then startupFile = file
  startupText = ""
  if startupFile \= "" then call SysFileDelete startupFile
  return "Erasing the nvram filesystem will remove all configuration files! [OK]"
::method resetConfig
  /* factory defaults; connectors/segments/journal/tick/startup kept */
  expose hostname secretHash vlans ifaces macs acls framesIn delayed -
    users bannerMotd bannerLogin loginLocal bridgePriority -
    bridgeMacExplicit stpVlanPriority stpState stpSignature stpTcCount -
    bpduJournal bpduCount vtpDomain vtpMode vtpVersion vtpPasswordHash -
    vtpRevision vtpEvents vtpCounters vtpConflictSig vtpPasswordSig -
    vtpSyncSig loadBalance errRecoveryInterval connections -
    defaultGateway captureSink debugAll reloadAtTick domainLookup -
    logSync ipRouting vtyAccessClass vtyTransport rsaKeys -
    servicePwEnc enablePassword vlanDat vlanDatOnly clockBase clockSetAtTick -
    domainName rsaModulus sshVersion vtyRanges consoleBaud consoleExecTimeout arpEntries consoleFormat bootImage natRule aaaConfig httpConfig stpFingerprint stpDirty localPending
  hostname = "Switch"; secretHash = ""; framesIn = 0
  users = .directory~new; bannerMotd = ""; bannerLogin = ""
  loginLocal = .false; delayed = .array~new
  vlans = .directory~new; vlans[1] = "default"
  macs = .directory~new; acls = .directory~new
  bridgePriority = 32768; bridgeMacExplicit = ""
  stpVlanPriority = .directory~new; stpState = .directory~new
  stpSignature = ""; stpTcCount = 0; bpduJournal = .array~new; bpduCount = 0
  stpFingerprint = ""; stpDirty = .true; localPending = .nil
  vtpDomain = ""; vtpMode = "server"; vtpVersion = 2; vtpPasswordHash = ""
  vtpRevision = 0; vtpEvents = .array~new
  vtpConflictSig = ""; vtpPasswordSig = ""; vtpSyncSig = ""
  vtpCounters = self~dirOf("sent",0,"received",0,"applied",0,"conflicts",0,"passwordMismatch",0)
  loadBalance = "src-dst-mac"; errRecoveryInterval = 0
  defaultGateway = ""; captureSink = .nil
  debugAll = .false; reloadAtTick = -1; domainLookup = .true
  logSync = .false; ipRouting = .false
  vtyAccessClass = ""; vtyTransport = "all"; rsaKeys = .false
  domainName = ""; rsaModulus = 0; sshVersion = 0
  vtyRanges = .directory~new
  vtyRanges["0-4"] = self~dirOf("execTimeout",0,"transport","","accessClass","","loginLocal",.false)
  vtyRanges["5-15"] = self~dirOf("execTimeout",0,"transport","","accessClass","","loginLocal",.false)
  servicePwEnc = .false; enablePassword = ""
  consoleBaud = 9600; consoleExecTimeout = 0; consoleFormat = "8N1/none"; arpEntries = .directory~new; bootImage = ""
  natRule = ""; aaaConfig = .directory~new; httpConfig = .directory~new
  clockBase = ""; clockSetAtTick = -1
  do v over vlanDat~allIndexes
    vlans[v] = vlanDat[v]
  end
  ifaces = .array~new; connections = .directory~new
  do i = 1 to 24
    ifaces[i] = self~newIface("GigabitEthernet0/"i, "Gi0/"i, "access", 1)
  end
  ifaces[25] = self~newIface("Vlan1", "Vl1", "svi", 1)
  do f over ifaces
    connections[f["name"]] = .NetworkConnection~new(f["name"], f["mode"])
  end
  return "factory defaults"
::method applyConfigText
  expose recording; use arg text, merge
  wasRec = recording; recording = .false
  sess = .CiscoSession~new(self); sess~mode = "enable"; sess~setPrivilege(15)
  sess~exec("configure terminal")
  do line over text~makeArray("0a"x)
    line = line~strip
    if line = "" | line = "!" | line = "end" then iterate
    if line~left(16) = "enable secret 5 " then do
      self~setSecretHash(line~word(4)); iterate
    end
    sess~exec(line)
  end
  recording = wasRec
  self~controlSync("apply config")
  if merge then return "Copy startup-config running-config: merged (existing config not in startup retained)"
  return "Configure replace: running-config replaced by startup-config"
::method reload
  expose startupFile startupText recording logBuffer configRegister sessions bootConfigRegister rommon bootloop bootImage flashImage bootTftp; use arg file
  /* reload drops remote sessions; console session survives as the
     operator's own terminal in this model */
  do sess over sessions
    if sess~protocol = "telnet" | sess~protocol = "ssh" then -
      sess~disconnectSession
  end
  if file \= "" then do
    startupFile = file
    if stream(startupFile,"c","query exists") = "" then -
      return "% No startup-config"
    st = .stream~new(startupFile)
    startupText = st~charin(, st~chars)~strip("T","0a"x); st~close
  end
  wasRec = recording; recording = .false
  savedRegister = configRegister
  savedBootImage = bootImage
  self~resetConfig
  configRegister = savedRegister
  bootConfigRegister = savedRegister
  bootImage = savedBootImage
  rommon = .false; bootloop = .false
  regBaud = self~baudForConfigRegister(configRegister)
  if regBaud > 0 then self~setConsoleBaud(regBaud)
  logBuffer = .array~new
  if self~bootField = 0 then do
    rommon = .true; recording = wasRec
    self~logMsg("%SYS-5-RELOAD: config-register" configRegister "boot field 0; ROMMON")
    return "Reload stopped in ROMMON (config-register" configRegister -
      "boot field 0); rommon prompt, boot/confreg/reset only"
  end
  badImage = bootImage \= "" & bootImage~lower~pos("bad") > 0
  if bootTftp \= "" then do
    parse var bootTftp thost "/" tfile
    if tfile = "" then do; tfile = thost; thost = ""; end
    srv = self~pickTftp(thost)
    if srv = .nil then badImage = .true
    else do
      r = srv~transfer("get", tfile, "")
      if r["verdict"] = "ok" then do
        self~logMsg("%SYS-5-NETBOOT: booted tftp" bootTftp r["message"])
        badImage = .false
      end
      else badImage = .true
    end
    if badImage then bootImage = "tftp:"bootTftp
  end
  if badImage, self~bootField \= 1, self~bootFallback then -
    self~logMsg("%SYS-5-BOOTFALLBACK: bad image flash:"bootImage -
      "bit13 fallback to first image flash:"flashImage)
  if badImage, self~bootField \= 1, \self~bootFallback then do
    if self~breakDisabled then do
      bootloop = .true; recording = wasRec
      self~logMsg("%SYS-3-BOOTLOOP: bad image flash:"bootImage "break disabled bit 8; cannot interrupt")
      return "Bootloop: bad image flash:"bootImage -
        "fails, break disabled (bit 8 set in" configRegister -
        "); console break cannot interrupt"
    end
    rommon = .true; recording = wasRec
    return "Boot interrupted to ROMMON (bad image flash:"bootImage -
      ", break enabled); confreg/boot/reset only"
  end
  if self~bootField = 1 then -
    self~logMsg("%SYS-5-RELOAD: boot field 1; first image in flash:" flashImage)
  if self~ignoreNvram then do
    recording = wasRec
    self~logMsg("%SYS-5-RELOAD: config-register" configRegister "ignore NVRAM; blank boot despite write memory")
    self~controlSync("reload ignore-nvram")
    return "Reload complete (config-register" configRegister -
      "ignore NVRAM: startup-config skipped, blank boot)"
  end
  if startupText = "" then do
    recording = wasRec
    self~logMsg("%SYS-5-RELOAD: Reload requested (no startup-config; factory defaults)")
    self~controlSync("reload factory")
    return "Reload complete (no startup-config; factory defaults)"
  end
  sess = .CiscoSession~new(self); sess~mode = "enable"; sess~setPrivilege(15)
  sess~exec("configure terminal")
  do line over startupText~makeArray("0a"x)
    line = line~strip
    if line = "" | line = "!" | line = "end" then iterate
    if line~left(16) = "enable secret 5 " then do
      self~setSecretHash(line~word(4)); iterate
    end
    sess~exec(line)
  end
  recording = wasRec
  self~logMsg("%SYS-5-RELOAD: Reload requested")
  self~controlSync("reload")
  return "Reload complete"

/* CiscoSession.cls - IOS-style CLI session over CiscoSwitch.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
::class CiscoSession public
::method init
  expose sw mode curIf curIfs curVlan curAcl curLine pendingVlanDb termMonitor logCursor termLength loggedIn username privilege loginStage pendingUser attempts disconnected justLoggedOut noRecord sessionId lineName suspended lastTick protocol srcIp connectBanner
  use arg sw; mode = "user"; curIf = .nil; curIfs = .array~new
  curVlan = ""; curAcl = ""; curLine = "console"; pendingVlanDb = .directory~new
  termMonitor = .false; logCursor = -1; termLength = 0
  noRecord = .false
  loggedIn = .false; username = ""; privilege = 1
  loginStage = ""; pendingUser = ""; attempts = 0
  disconnected = .false; justLoggedOut = .false
  sessionId = 0; lineName = "console"; suspended = .false; lastTick = 0
  protocol = "console"; srcIp = ""; connectBanner = ""
  sw~registerSession(self)
::method loggedIn; expose loggedIn; return loggedIn
::method sessionId; expose sessionId; return sessionId
::method setSessionId; expose sessionId; use arg sessionId
::method lineName; expose lineName; return lineName
::method setLineName; expose lineName; use arg lineName
::method protocol; expose protocol; return protocol
::method setProtocol; expose protocol; use arg protocol
::method srcIp; expose srcIp; return srcIp
::method setSrcIp; expose srcIp; use arg srcIp
::method connectBanner; expose connectBanner; return connectBanner
::method setConnectBanner; expose connectBanner; use arg connectBanner
::method setLoggedIn; expose loggedIn; use arg loggedIn
::method suspended; expose suspended; return suspended
::method suspendSession
  expose suspended; suspended = .true
  return "Session suspended (resume with resume)"
::method resumeSession
  expose suspended disconnected
  if disconnected then return "% Session disconnected; cannot resume"
  suspended = .false; return "Session resumed"
::method disconnectSession
  expose disconnected suspended
  disconnected = .true; suspended = .false
  return "Session disconnected"
::method setLastTick; expose lastTick; use arg lastTick
::method lastTick; expose lastTick; return lastTick
::method username; expose username; return username
::method setUsername; expose username; use arg username
::method privilege; expose privilege; return privilege
::method setPrivilege; expose privilege; use arg privilege
::method loginStage; expose loginStage; return loginStage
::method disconnected; expose disconnected; return disconnected
::method justLoggedOut; expose justLoggedOut; return justLoggedOut
::method clearJustLoggedOut; expose justLoggedOut; justLoggedOut = .false
::method beginCli
  /* returns banner to display, or bypass notice, or "" */
  expose sw loggedIn privilege loginStage attempts disconnected mode username justLoggedOut
  use arg bypass
  justLoggedOut = .false; disconnected = .false
  if bypass then do
    loggedIn = .true; privilege = 15; loginStage = ""; disconnected = .false
    return "% Login bypassed for scripted session (bypass-login)"
  end
  /* console session: VTY transport input / access-class lockouts
     do not apply here; console is the recovery path */
  if sw~loginLocal, \loggedIn then do
    disconnected = .false; attempts = 0; loginStage = "username"
    privilege = 1; mode = "user"; username = ""
    return sw~effectiveBanner
  end
  return ""
::method doLogout
  expose sw loggedIn username privilege loginStage mode justLoggedOut attempts
  loggedIn = .false; username = ""; privilege = 1; mode = "user"
  attempts = 0; justLoggedOut = .true
  if sw~loginLocal then loginStage = "username"
  return "Logging out..."
::method mode; expose mode; return mode
::method "mode="; expose mode; use arg mode
::method switch; expose sw; return sw
::method curIfCount; expose curIfs; return curIfs~items
::method setCurIf; expose curIf curIfs; use arg curIf; curIfs = .array~of(curIf)
::method setCurVlan; expose curVlan; use arg curVlan
::method setCurAcl; expose curAcl; use arg curAcl
::method setCurLine; expose curLine; use arg curLine
::method prompt
  expose sw mode loginStage
  if loginStage = "username" then return "Username:"
  if loginStage = "password" then return "Password:"
  if sw~rommon then return "rommon 1 >"
  if sw~bootloop then return "bootloop>"
  h = sw~hostname
  select
    when mode = "user" then return h">"
    when mode = "enable" then return h"#"
    when mode = "config" then return h"(config)#"
    when mode = "config-if" then do
      if self~curIfCount > 1 then return h"(config-if-range)#"
      return h"(config-if)#"
    end
    when mode = "config-vlan" then return h"(config-vlan)#"
    when mode = "config-line" then return h"(config-line)#"
    when mode = "config-acl" then return h"(config-std-nacl)#"
    when mode = "config-vlandb" then return h"(vlan)#"
    otherwise return h"#"
  end
::method commands
  /* IOS: a global config command typed in a config submode is
     accepted; mode-changing ones (vlan/interface/line/acl...)
     change the mode. Pasted configs omit exit between blocks.
     config-vlandb is the exception: vlan database modal syntax. */
  expose mode
  if mode = "config-if" | mode = "config-vlan" | -
     mode = "config-line" | mode = "config-acl" then do
    out = .array~new; seen = .set~new
    do pat over self~commandsFor(mode)
      if \seen~hasIndex(pat) then do; seen~put(pat); out~append(pat); end
    end
    do pat over self~commandsFor("config")
      if \seen~hasIndex(pat) then do; seen~put(pat); out~append(pat); end
    end
    return out
  end
  return self~commandsFor(mode)
::method commandsFor
  use arg mode
  show = .array~of("show running-config","show startup-config", -
    "show vlan brief","show interfaces status","show interfaces * detail", -
    "show interfaces *","show mac address-table", -
    "show spanning-tree","show spanning-tree summary", -
    "show spanning-tree detail","show spanning-tree vlan *", -
    "show spanning-tree interface *","show etherchannel", -
    "show etherchannel summary","show etherchannel detail", -
    "show lacp neighbor","show port-security", -
    "show port-security interface *","show vtp","show vtp status", -
    "show vtp counters","show dtp","show dtp interface *", -
    "show version","show access-lists", -
    "show faults","show connections","show link","show link *", -
    "show connector","show connector *", -
    "show cdp neighbors","show cdp neighbors detail", -
    "show internal","show internal json","show tech-support", -
    "show users","show privilege","show pcap *","show logging", -
    "show logging buffered","show ip route","show ip interface brief", -
    "show debugging","show vlan database","show clock", -
    "show power inline","show env all","show processes cpu", -
    "show processes cpu sorted","dir flash:","show boot", -
    "show archive config differences", -
    "show cable-diagnostics tdr interface *","show arp","show ip arp", -
    "show spanning-tree blockedports","show ip dhcp snooping", -
    "show ip arp inspection","show monitor","show ip cef", -
    "show standby brief","show standby","show redundancy","show switch","show switch stack-ports","show ip route vrf *", -
    "show ip igmp snooping groups","show ip mroute", -
    "show policy-map interface *","show mls qos", -
    "show inventory","show sessions","show line","who", -
    "show reload","show telephony-service","show ephone", -
    "show aaa servers","show dot1x sessions","show ip ssh", -
    "show security audit","show hardening audit","show snmp", -
    "show ipv6 interface","show ipv6 interface brief","show ipv6 route", -
    "show ipv6 neighbors","show ipv6 access-list","show ipv6 dhcp pool", -
    "show ipv6 dhcp binding","show ipv6 ospf neighbor", -
    "show bgp ipv6 unicast summary","show ipv6 nat translations", -
    "show ipv6 first-hop-security")
  select
    when mode = "user" then return show~union(.array~of("enable","enable *", -
      "configure terminal","ping ipv6 *","ping *","traceroute *","test link","test link *", -
      "logout","suspend","resume","exit","?"))
    when mode = "enable" then return show~union(.array~of("disable", -
      "fault inject * *","fault clear *","fault clear * *", -
      "configure terminal","write","write memory","copy running-config startup-config", -
      "erase startup-config","write erase","reload","reload in *", -
      "reload cancel","debug all","undebug all","clock set *", -
      "terminal monitor","no terminal monitor", -
      "copy startup-config running-config","configure replace *", -
      "copy running-config tftp:","copy running-config tftp: * *", -
      "copy tftp: running-config","copy tftp: * * running-config", -
      "copy flash: * tftp:","copy flash: * tftp: * *", -
      "copy tftp: flash: *","copy tftp: * * flash: *", -
      "tftp blocksize *","enable", -
      "delete flash:vlan.dat","terminal length *", -
      "test cable-diagnostics tdr interface *","clear arp-cache","clear ip arp", -
      "clear ip cef","clear ipv6 neighbors","ping vrf * *","suspend","resume", -
      "disconnect *","clear line vty *","clear line *", -
      "ping ipv6 *","ping *","traceroute *", -
      "test link","test link *","clear errdisable interface *", -
      "clear mac address-table dynamic", -
      "clear mac address-table dynamic interface *", -
      "clear mac address-table dynamic vlan *", -
      "clear port-security sticky interface *", -
      "clear port-security dynamic interface *", -
      "clear spanning-tree topology-change", -
      "replay pcap * interface *","replay pcap * interface * *", -
      "show pcap *","capture start *","capture stop","logout","exit","?"))
    when mode = "config" | mode = "config-dhcp" then return show~union(.array~of("hostname *", -
      "boot system tftp *","boot system tftp: *", -
      "ip dhcp pool *","option 150 ip *", -
      "no hostname","no enable secret","ip default-gateway *", -
      "no ip default-gateway","no banner motd","no banner login", -
      "interface range *","logging buffered *","no logging buffered", -
      "vlan database","enable password *","enable password 7 *", -
      "enable secret 5 *","no enable password", -
      "service password-encryption","no service password-encryption", -
      "ip routing","no ip routing","redundancy mode *","switch priority *","switch * provision *","ip domain-lookup","no ip domain-lookup", -
      "crypto key generate rsa","crypto key generate rsa modulus *", -
      "crypto key zeroize rsa","ip domain-name *","no ip domain-name", -
      "ip ssh version *","no ip ssh version", -
      "line vty 0 4","line vty * *", -
      "train mac-format *","access-list * *","no access-list *", -
      "config-register *","boot system *","spanning-tree vlan * root primary", -
      "spanning-tree vlan * root secondary", -
      "ip dhcp snooping","no ip dhcp snooping", -
      "ip dhcp snooping vlan *","ip arp inspection vlan *", -
      "no ip arp inspection vlan *", -
      "ip arp inspection binding * vlan * * interface *", -
      "arp * * arpa","no arp * * arpa","no arp *", -
      "monitor session 1 source interface *", -
      "monitor session 1 destination interface *", -
      "monitor session 1 destination file *", -
      "no monitor session 1","default interface *", -
      "service timestamps log datetime msec", -
      "no service timestamps log","ip cef","no ip cef","ip vrf *","mls qos","no mls qos","policy-map *","ip mroute * * *","ip igmp snooping","configuration mode exclusive","no configuration mode exclusive","telephony-service","ephone *","ephone-dn *","create cnf-files","tftp-server *","aaa new-model","no aaa new-model","radius-server host *","radius-server host * key *", -
      "aaa authentication login default group * local", -
      "aaa authorization exec default group * local", -
      "ip radius source-interface *","test aaa * * *", -
      "ipv6 unicast-routing","no ipv6 unicast-routing", -
      "ipv6 route * * *","ipv6 route * *","ipv6 dhcp pool *", -
      "address prefix *","dns-server *", -
      "ipv6 access-list * * * * *","ipv6 router ospf *","router-id *", -
      "router bgp *","no bgp default ipv4-unicast", -
      "bgp neighbor * remote-as *","address-family ipv6", -
      "neighbor * activate","exit-address-family", -
      "ipv6 nat prefix * *", -
      "ip nat inside source list * interface * overload", -
      "ip nat inside source list * interface *", -
      "version *","service timestamps debug datetime msec", -
      "no service pad","boot-start-marker","boot-end-marker", -
      "ip subnet-zero","ip classless","no ip http server", -
      "ip http server","ip http secure-server","ip http authentication *", -
      "snmp-server community * ro","snmp-server community * rw", -
      "snmp-server community *","no snmp-server community *", -
      "snmp-server host * traps *","snmp-server host * version * *", -
      "snmp-server host * *","no snmp-server host *", -
      "snmp-server location *","snmp-server contact *", -
      "snmp-server enable traps","no snmp-server enable traps", -
      "enable secret *","username * privilege * secret *", -
      "username * privilege * secret 5 *","username * secret *", -
      "username * secret 5 *","no username *", -
      "banner motd *","banner login *","interface *","interface vlan *","vlan *","no vlan *", -
      "line console 0","ip access-list standard *", -
      "ip access-list extended *","no ip access-list standard *", -
      "no ip access-list extended *", -
      "mac address-table static * vlan * interface *", -
      "spanning-tree mode *","spanning-tree priority *", -
      "spanning-tree vlan * priority *","spanning-tree bridge-address *", -
      "vtp domain *","vtp mode *","vtp version *","vtp password *", -
      "vtp password 5 *","vtp revision *", -
      "port-channel load-balance *", -
      "errdisable recovery cause psecure-violation interval *", -
      "no errdisable recovery cause psecure-violation", -
      "end","exit","?"))
    when mode = "config-if" then return show~union(.array~of( -
      "description *","no description","switchport mode access","switchport mode trunk", -
      "no switchport mode","switchport access vlan *", -
      "no switchport access vlan", -
      "switchport trunk allowed vlan add *", -
      "switchport trunk allowed vlan remove *", -
      "switchport trunk allowed vlan except *", -
      "switchport trunk allowed vlan none", -
      "switchport trunk allowed vlan all", -
      "switchport trunk allowed vlan *", -
      "no switchport trunk allowed vlan","no ip address", -
      "no ip access-group in","no ip access-group out", -
      "no ip access-group * in","no ip access-group * out", -
      "no spanning-tree cost","no spanning-tree port-priority", -
      "no switchport","switchport","switchport trunk native vlan *", -
      "no switchport trunk native vlan","duplex *","speed *", -
      "power inline auto","power inline never", -
      "power inline consumption *","mtu *", -
      "ip dhcp snooping trust","no ip dhcp snooping trust", -
      "ip arp inspection trust","standby * ip *", -
      "standby * priority *","standby * preempt", -
      "standby * preempt delay minimum *","standby * timers * *", -
      "standby * track * decrement *","standby * track *", -
      "vrrp * ip *","vrrp * priority *","vrrp * preempt", -
      "vrrp * preempt delay minimum *","vrrp * timers * *", -
      "vrrp * track * decrement *","vrrp * track *","ip vrf forwarding *", -
      "no ip vrf forwarding","storm-control broadcast level * action shutdown", -
      "service-policy input *","mls qos trust *","sfp media *", -
      "switchport voice vlan *","no cdp enable","cdp enable", -
      "ip nat inside","ip nat outside","no ip nat inside","no ip nat outside", -
      "ipv6 enable","ipv6 address *","ipv6 address * link-local", -
      "ipv6 address autoconfig","no ipv6 address *", -
      "ipv6 nd ra suppress","no ipv6 nd ra suppress", -
      "ipv6 nd managed-config-flag","ipv6 nd other-config-flag", -
      "ipv6 nd raguard","ipv6 nd raguard trust","ipv6 nd inspection", -
      "ipv6 dhcp guard","ipv6 dhcp server *", -
      "ipv6 traffic-filter * in","ipv6 traffic-filter * out", -
      "ipv6 ospf * area *", -
      "shutdown","no shutdown","ip address * *","spanning-tree portfast", -
      "no spanning-tree portfast","spanning-tree port-priority *", -
      "spanning-tree cost *","spanning-tree bpduguard enable", -
      "no spanning-tree bpduguard","spanning-tree guard root", -
      "no spanning-tree guard","channel-group * mode *","no channel-group", -
      "switchport mode dynamic auto","switchport mode dynamic desirable", -
      "switchport nonegotiate","no switchport nonegotiate", -
      "switchport port-security","no switchport port-security", -
      "switchport port-security maximum *", -
      "switchport port-security mac-address sticky", -
      "switchport port-security mac-address sticky *", -
      "switchport port-security mac-address *", -
      "switchport port-security violation *", -
      "ip access-group * in","ip access-group * out","end","exit","?"))
    when mode = "config-vlan" then return show~union(.array~of("name *","no name","end","exit","?"))
    when mode = "config-line" then return show~union(.array~of("logging synchronous", -
      "no logging synchronous","exec-timeout * *","exec-timeout *","password *","login local","no login", -
      "access-class * in","no access-class in","transport input *","speed *", -
      "console-format *", -
      "end","exit","?"))
    when mode = "config-vlandb" then return show~union(.array~of( -
      "vlan *","vlan * name *","no vlan *","exit","abort","apply","?"))
    when mode = "config-acl" then return show~union(.array~of("permit *","deny *", -
      "* permit *","* deny *","no *","end","exit","?"))
    otherwise return .array~new
  end
::method match
  /* returns matched pattern or "" ; sets ambiguous via return "AMBIG" */
  use arg line
  toks = line~makeArray(" ")~section(1) /* placeholder replaced below */
  return ""
::method exec
  expose sw mode termMonitor logCursor termLength lastTick suspended disconnected lineName
  use arg line
  if suspended, line~strip~lower \= "resume" then -
    return "% Session suspended (type resume)"
  if line~strip~lower = "resume" then return self~resumeSession
  timeout = 0
  if lineName = "console" then timeout = sw~consoleExecTimeout
  if sw~vtyRanges~hasIndex(lineName) then -
    timeout = sw~vtyRanges[lineName]["execTimeout"]
  if timeout > 0, sw~tickNow - lastTick > timeout, lastTick > 0 then do
    disconnected = .true
    return "% Exec-timeout" timeout "ticks idle; session disconnected"
  end
  lastTick = sw~tickNow
  logBefore = sw~logBuffer~items
  if logCursor < 0 then logCursor = logBefore
  out = self~execCore(line)
  if sw~debugAll, line~strip~lower \= "undebug all", -
     line~strip~lower \= "debug all" then do
    do i = 1 to 5; sw~advanceTick; end
    out = out || "0a"x || "%DEBUG: debug all CPU pegged; CLI lag 5 ticks (tick" sw~tickNow")"
    out = out~strip("L","0a"x)
  end
  if (sw~logSync | termMonitor), sw~logBuffer~items > logCursor then do
    do i = logCursor + 1 to sw~logBuffer~items
      out = out || "0a"x || sw~logBuffer[i]
    end
    out = out~strip("L","0a"x) || "0a"x || self~prompt
  end
  logCursor = sw~logBuffer~items
  if termLength > 0 then do
    lines = out~makeArray("0a"x)
    if lines~items > termLength then do
      paged = .array~new
      do i = 1 to lines~items
        paged~append(lines[i])
        if i // termLength = 0, i < lines~items then -
          paged~append("--More--")
      end
      out = paged~makeString("L")
    end
  end
  return out
::method execCore
  expose sw mode curIf curIfs curVlan curAcl curLine pendingVlanDb loginStage pendingUser attempts loggedIn username privilege disconnected noRecord
  use arg line
  if disconnected then -
    return "% Session disconnected (login failed); start a new cli"
  if sw~bootloop then -
    return "% Bootloop: bad image, break disabled (bit 8); console cannot interrupt (power-cycle / fix image offline)"
  if sw~rommon then do
    rl = line~strip~lower
    if rl = "boot" | rl = "reset" then do
      if sw~bootField = 0 then -
        return "% ROMMON: boot field 0, set confreg 0x2102 first"
      return sw~reload("")
    end
    if rl~word(1) = "confreg" then do
      reg = rl~word(2)
      if reg~left(2) \= "0x" | reg~length \= 6 then -
        return "% ROMMON confreg <0xNNNN> (e.g. confreg 0x2102)"
      sw~setConfigRegister(reg)
      return "rommon: config-register set to" reg "(boot to apply; no write memory needed)"
    end
    if rl = "help" | rl = "?" then -
      return "rommon commands: boot, reset, confreg 0xNNNN, help"
    return "% ROMMON: IOS not running; commands are boot/reset/confreg/help (got:" line")"
  end
  if loginStage = "username" then do
    pendingUser = line~strip
    sw~record("LOGIN" pendingUser)
    loginStage = "password"
    return ""
  end
  if loginStage = "password" then do
    sw~record("LOGIN-PASSWORD ********")
    priv = sw~checkUser(pendingUser, line~strip)
    if priv >= 0 then do
      loggedIn = .true; username = pendingUser; privilege = priv
      loginStage = ""; attempts = 0; mode = "user"
      return "Welcome," username "(privilege" privilege")"
    end
    attempts = attempts + 1
    if attempts >= 3 then do
      loginStage = ""; disconnected = .true
      return "% Login failed: 3 attempts, disconnecting"
    end
    loginStage = "username"
    return "% Login failed, try again ("attempts" of 3)"
  end
  tabPos = line~pos("09"x)
  if tabPos > 0 then do
    if \noRecord then sw~record("CLI" line~left(tabPos - 1)"<TAB>")
    return self~completeLine(line~left(tabPos - 1))
  end
  line = line~strip
  if line = "" then return ""
  if \noRecord then sw~record("CLI ["self~lineName":"self~username"]" line)
  if line = "?" then return self~help
  /* Ctrl-Z token: end from any config mode */
  if line = "^Z" | line~lower = "ctrl-z" | line = "1a"x then do
    if mode~left(6) = "config" then do
      mode = "enable"; curIfs = .array~new; return ""
    end
    return "% Ctrl-Z only ends configuration mode (current" mode")"
  end
  /* ? at argument position */
  if line~right(1) = "?" then return self~helpAt(line~left(line~length - 1)~strip)
  /* output pipes on show/do */
  pipePos = line~pos(" | ")
  if pipePos > 0 then do
    leftPart = line~left(pipePos - 1)~strip
    rightPart = line~substr(pipePos + 3)~strip
    if leftPart~word(1)~lower = "show" | leftPart~word(1)~lower = "do" | -
       "show"~left(leftPart~word(1)~length) = leftPart~word(1)~lower then do
      saveNoRecord = noRecord; noRecord = .true
      out = self~execCore(leftPart)
      noRecord = saveNoRecord
      return self~applyPipe(out, rightPart)
    end
  end
  /* do prefix in config modes: exec command, stay in config */
  if line~word(1)~lower = "do" then do
    if mode~left(6) \= "config" then -
      return "% do is only valid in configuration mode (current" mode")"
    rest = line~substr(3)~strip
    if rest = "" then return "% Incomplete command: do <exec-command>"
    saveMode = mode; saveIf = curIf; saveIfs = curIfs
    saveVlan = curVlan; saveAcl = curAcl
    mode = "enable"; noRecord = .true
    out = self~execCore(rest)
    noRecord = .false
    mode = saveMode; curIf = saveIf; curIfs = saveIfs
    curVlan = saveVlan; curAcl = saveAcl
    return out
  end
  toks = .array~new
  rest = line
  do while rest \= ""
    parse var rest w rest; toks~append(w); rest = rest~strip
  end
  /* find pattern matches: pattern words prefix-matched, * eats rest/one */
  if toks~items = 1 then do
    firsts = .set~new
    do pat over self~commands
      w = pat~word(1)
      if w~left(toks[1]~length) = toks[1]~lower, w \= toks[1]~lower then firsts~put(w)
    end
    if firsts~items > 1 then return "% Ambiguous command:" line
  end
  hits = .array~new
  do pat over self~commands
    if self~patMatch(pat, toks) then hits~append(pat)
  end
  if hits~items = 0 then do
    knownHeads = .array~of("show","interface","switchport","hostname", -
      "vlan","ip","no","enable","configure","copy","reload","ping", -
      "access-list","banner","line","spanning-tree","vtp","debug", -
      "clock","terminal","transport","access-class","duplex","speed")
    do h over knownHeads
      if toks[1]~lower = h then -
        return "% Invalid arguments for" h "command:" line "(wrong args; ? for syntax)"
    end
    if (mode = "enable" | mode = "user"), toks~items = 1, -
       sw~domainLookup then do
      do i = 1 to 30; sw~advanceTick; end
      return "Translating" toks[1] "...domain server (255.255.255.255)" || -
        "0a"x || "% Unknown command or computer name, or unable to find computer address" || -
        "0a"x || "% ip domain-lookup freeze: 30 ticks (tick" sw~tickNow"); no ip domain-lookup to disable"
    end
    return "% Invalid input detected at '^' marker."
  end
  /* distinct command heads */
  heads = .set~new
  do p over hits; heads~put(p~word(1) p~word(2)); end
  if hits~items > 1 then do
    /* allow if one is exact full match */
    exact = .array~new
    do p over hits
      if p~words = toks~items, p~pos("*") = 0 then exact~append(p)
    end
    if exact~items = 1 then hits = exact
    else if self~uniqueBestPattern(hits, toks) \= "" then -
      hits = .array~of(self~uniqueBestPattern(hits, toks))
    else if heads~items > 1 then return "% Ambiguous command:" line
    else do
      /* same head, choose longest pattern */
      best = hits[1]
      do p over hits; if p~words > best~words then best = p; end
      hits = .array~of(best)
    end
  end
  pat = hits[1]
  return self~dispatch(pat, toks, line)
::method wordsOf
  use arg line
  toks = .array~new; rest = line~strip
  do while rest \= ""
    parse var rest w rest; toks~append(w); rest = rest~strip
  end
  return toks
::method nextWords
  /* candidate next words after prefixToks, filtered by partial */
  expose mode
  use arg prefixToks, partial
  cands = .set~new
  do pat over self~commands
    pw = self~wordsOf(pat)
    if pw~items <= prefixToks~items then iterate
    ok = .true
    do i = 1 to prefixToks~items
      if pw[i] = "*" then iterate
      if pw[i]~left(prefixToks[i]~length) \= prefixToks[i]~lower then ok = .false
    end
    if \ok then iterate
    cand = pw[prefixToks~items + 1]
    if cand = "*" then cand = "<argument>"
    if cand~left(partial~length) = partial~lower then cands~put(cand)
  end
  return cands
::method argHelp
  use arg prefix
  low = prefix~lower
  select
    when low = "interface" | low = "interface range" then -
      return "GigabitEthernet0/1-24  Vlan<1-4094>  Port-channel<1-64>"
    when low = "vlan" | low = "no vlan" then return "<1-4094>  VLAN id"
    when low = "hostname" then return "WORD  This system's network name"
    when low = "ip default-gateway" then return "A.B.C.D  IP address of default gateway"
    when low = "switchport trunk allowed vlan" then -
      return "add  remove  except  none  all  <vlan-list> (plain list replaces)"
    when low = "switchport access vlan" then return "<1-4094>  VLAN id of the VLAN when this port is in access mode"
    when low = "ping" | low = "traceroute" then return "WORD  Ping destination address or hostname"
    when low = "description" then return "LINE  Up to 240 characters describing this interface"
    otherwise return ""
  end
::method helpAt
  use arg prefix
  special = self~argHelp(prefix)
  if special \= "" then return special
  toks = self~wordsOf(prefix)
  cands = self~nextWords(toks, "")
  if cands~items = 0 then -
    return "% Unrecognized command or no help available at" prefix "?"
  o = ""
  do c over cands~allIndexes~sort; o = o c || "0a"x; end
  return o~strip("T","0a"x)
::method completeLine
  use arg prefix
  if prefix = "" then return self~helpAt("")
  endsSpace = (prefix~right(1) = " ")
  toks = self~wordsOf(prefix)
  if endsSpace then do
    partial = ""; before = toks
  end
  else do
    partial = toks[toks~items]
    before = toks~section(1, toks~items - 1)
    if toks~items = 1 then before = .array~new
  end
  cands = self~nextWords(before, partial)
  if cands~items = 0 then -
    return "% No completion for" prefix
  if cands~items > 1 then do
    list = ""
    do c over cands~allIndexes~sort; list = list c; end
    return "% Ambiguous completion:" list~strip
  end
  cand = cands~allIndexes[1]
  if cand = "<argument>" then -
    return "% Argument required after" prefix "(no completion)"
  done = ""
  do t over before; done = done t; end
  return (done cand)~strip || " "
::method applyPipe
  use arg out, pipe
  parse var pipe verb pat
  verb = verb~lower; pat = pat~strip
  if pat = "" then return "% Incomplete pipe:" pipe
  lines = out~makeArray("0a"x)
  kept = .array~new
  select
    when verb = "include" then do
      do l over lines
        if self~pipeMatch(l, pat) then kept~append(l)
      end
    end
    when verb = "exclude" then do
      do l over lines
        if \self~pipeMatch(l, pat) then kept~append(l)
      end
    end
    when verb = "begin" then do
      started = .false
      do l over lines
        if \started, self~pipeMatch(l, pat) then started = .true
        if started then kept~append(l)
      end
    end
    when verb = "section" then do
      inSection = .false
      do l over lines
        if l~left(1) \= " ", l \= "!" then -
          inSection = self~pipeMatch(l, pat)
        if inSection then kept~append(l)
        if l = "!" then inSection = .false
      end
    end
    otherwise return "% Invalid pipe" verb "(include|exclude|section|begin)"
  end
  return kept~makeString("L")
::method pipeMatch
  use arg line, pat
  /* regex if it parses as one, else case-insensitive substring */
  signal on syntax name pipeSub
  rx = .RegularExpression~new(pat)
  return rx~match(line) > 0
pipeSub:
  return line~lower~pos(pat~lower) > 0
::method parseRange
  /* Gi0/1-20 | GigabitEthernet0/1-3,Gi0/5 -> array of ifaces or % error */
  expose sw
  use arg spec
  spec = spec~space(0)
  out = .array~new
  do part over spec~makeArray(",")
    parse var part head "-" tail
    if tail = "" then do
      f = sw~ifaceByName(part)
      if f = .nil then return "% Invalid interface range" part
      out~append(f)
    end
    else do
      parse var head "0/" lo
      if lo = "" then parse var head "/" lo
      hi = tail
      if \lo~datatype("W") | \hi~datatype("W") | lo < 1 | hi > 24 | hi < lo then -
        return "% Invalid interface range" part "(GigabitEthernet0/1-24, low-high)"
      do n = lo to hi
        out~append(sw~ifaceByName("GigabitEthernet0/"n))
      end
    end
  end
  if out~items = 0 then return "% Invalid interface range" spec
  return out
::method uniqueBestPattern
  /* longest pattern by non-* words, if unique: interface range *
     beats interface *; switchport trunk allowed vlan none beats * */
  use arg hits, toks
  best = ""; bestScore = -1; tie = .false
  do p over hits
    score = 0; pw = self~wordsOf(p)
    do i = 1 to pw~items
      if pw[i] \= "*" then score = score + 1
      if i <= toks~items, pw[i] = toks[i]~lower then score = score + 10
    end
    if score > bestScore then do; best = p; bestScore = score; tie = .false; end
    else if score = bestScore then tie = .true
  end
  if tie then return ""
  return best
::method patMatch
  use arg pat, toks
  pw = pat~makeArray(" ")
  /* rebuild word array */
  pw = .array~new; r = pat
  do while r \= ""; parse var r w r; pw~append(w); r = r~strip; end
  do i = 1 to pw~items
    if pw[i] = "*" then do
      if i = pw~items then return toks~items >= i
      if toks~items < pw~items then return .false
      iterate
    end
    if i > toks~items then return .false
    if pw[i]~left(toks[i]~length) \= toks[i]~lower then return .false
    /* ip is a complete keyword, never an abbreviation of ipv6 */
    if toks[i]~lower = "ip", pw[i] = "ipv6" then return .false
  end
  if pw[pw~items] \= "*", toks~items > pw~items then return .false
  return .true
::method help
  o = ""
  do c over self~commands; o = o || c || "0a"x; end
  return o~strip("T","0a"x)
::method isGlobalConfigPattern
  /* pattern from global config, not an interface submode command:
     in a range it runs once (and may change mode), never per port */
  use arg pat
  if self~commandsFor("config-if")~hasItem(pat) then return .false
  return self~commandsFor("config")~hasItem(pat)
::method dispatch
  expose sw mode curIf curIfs
  use arg pat, toks, line
  if mode = "config-if", curIfs~items > 1, pat~left(5) \= "show ", -
     pat \= "end", pat \= "exit", \self~isGlobalConfigPattern(pat) then do
    outs = .array~new
    do f over curIfs
      curIf = f
      o = self~dispatchInner(pat, toks, line)
      if o \= "" then outs~append(o)
    end
    curIf = curIfs[1]
    out = outs~makeString("L")
  end
  else do
    modeBefore = mode
    out = self~dispatchInner(pat, toks, line)
    if modeBefore~left(6) = "config", pat~left(5) \= "show ", -
       pat \= "end", pat \= "exit", out~left(1) \= "%" then -
      sw~snmpConfig["lastConfig"] = pat
    if pat = "end", modeBefore~left(6) = "config", -
       sw~snmpConfig~hasIndex("lastConfig") then do
      sw~snmpNotifyConfig(sw~snmpConfig["lastConfig"])
      sw~snmpConfig~remove("lastConfig")
    end
  end
  /* any config/fault/clear change reconverges STP and resyncs VTP;
     signature checks make unchanged state a no-op */
  if pat~left(5) \= "show ", pat \= "ping *", pat \= "traceroute *", -
     pat \= "test link", pat \= "test link *" then -
    sw~controlSync("cli" pat)
  return out
::method dispatchInner
  expose sw mode curIf curIfs curVlan curAcl curLine pendingVlanDb termMonitor termLength privilege
  use arg pat, toks, line
  gate = sw~modelGate(pat)
  if gate \= "" then return gate
  select
    when pat = "who" then return sw~showWho(self)
    when pat~left(5) = "show " then return self~show(pat, toks)
    when pat = "ping vrf * *" then return sw~pingVrf(toks[3], toks[4])
    when pat = "ping ipv6 *" then do
      if sw~ipv6Module = .nil then -
        return "% IPv6 module not loaded (require Ipv6.cls, registerIpv6)"
      return sw~ipv6Module~ping6(sw, toks[3])
    end
    when pat = "clear ipv6 neighbors" then do
      if sw~ipv6Module = .nil then -
        return "% IPv6 module not loaded (require Ipv6.cls, registerIpv6)"
      return sw~ipv6Module~handle(pat, toks, sw, .nil, line)
    end
    when pat = "ping *" then return sw~ping(toks[2])
    when pat = "traceroute *" then return sw~traceroute(toks[2])
    when pat = "test link" then return sw~testLink("")
    when pat = "test link *" then return sw~testLink(toks[3])
    when pat = "logout" then return self~doLogout
    when pat = "enable" then do
      if privilege >= 15 then do; mode = "enable"; return ""; end
      if sw~enableGateSet then return "% Password required"
      privilege = 15; mode = "enable"; return ""
    end
    when pat = "enable *" then do
      if \sw~checkSecret(toks[2]) then return "% Bad secrets"
      privilege = 15; mode = "enable"; return ""
    end
    when pat = "disable" then do; mode = "user"; return ""; end
    when pat = "fault inject * *" then do
      params = ""
      do i = 5 to toks~items; params = params toks[i]; end
      return sw~injectFault(toks[3], toks[4], params~strip)
    end
    when pat = "fault clear *" then return sw~clearFault(toks[3], "")
    when pat = "fault clear * *" then return sw~clearFault(toks[3], toks[4])
    when pat = "configure terminal" then do
      if mode \= "enable" | privilege < 15 then -
        return "% Privilege level 15 required for configure terminal (current" privilege")"
      lockMsg = sw~acquireConfigLock(self)
      if lockMsg \= "" then return lockMsg
      mode = "config"; return "Enter configuration commands, one per line.  End with CNTL/Z."
    end
    when pat = "end" then do
      mode = "enable"; curIfs = .array~new
      sw~releaseConfigLock(self); return ""
    end
    when pat = "abort" then do
      pendingVlanDb = .directory~new; mode = "config"
      return "ABORT: vlan database changes discarded (vlan.dat unchanged)"
    end
    when pat = "apply" then do
      out = sw~applyVlanDatabase(pendingVlanDb)
      pendingVlanDb = .directory~new
      return out
    end
    when pat = "exit" then do
      curIfs = .array~new
      if mode = "config-vlandb" then do
        out = sw~applyVlanDatabase(pendingVlanDb)
        pendingVlanDb = .directory~new; mode = "config"
        return out
      end
      if mode = "config-if" | mode = "config-vlan" | mode = "config-line" | mode = "config-acl" | mode = "config-dhcp" then mode = "config"
      else if mode = "config" then mode = "enable"
      else if mode = "enable" then mode = "user"
      return ""
    end
    when pat = "write" | pat = "write memory" | pat = "copy running-config startup-config" then -
      return sw~writeMemory("")
    when pat = "erase startup-config" then return sw~eraseStartup("")
    when pat = "reload" then return sw~reload("")
    when pat = "hostname *" then do
      if toks~items > 2 then -
        return "% Invalid hostname arguments:" line "(hostname <name>)"
      sw~setHostname(toks[2]); return ""
    end
    when pat = "username * privilege * secret *" then do
      if \toks[4]~datatype("W") | toks[4] < 0 | toks[4] > 15 then -
        return "% Invalid privilege level" toks[4]
      sw~addUser(toks[2], toks[4], toks[6]); return ""
    end
    when pat = "username * privilege * secret 5 *" then do
      sw~addUserHash(toks[2], toks[4], toks[7]); return ""
    end
    when pat = "username * secret *" then do
      sw~addUser(toks[2], 1, toks[4]); return ""
    end
    when pat = "username * secret 5 *" then do
      sw~addUserHash(toks[2], 1, toks[5]); return ""
    end
    when pat = "no username *" then do; sw~removeUser(toks[3]); return ""; end
    when pat = "banner motd *" | pat = "banner login *" then do
      rest = line~substr(line~pos(toks[3]))
      if rest~left(2) = "^C" then delim = "^C"
      else delim = rest~left(1)
      if delim~datatype("A") then do
        if pat = "banner motd *" then sw~setBannerMotd(rest)
        else sw~setBannerLogin(rest)
        return ""
      end
      closePos = rest~pos(delim, delim~length + 1)
      if closePos = 0 then -
        return "% Banner delimiter" delim "not closed; banner not set"
      bannerText = rest~substr(delim~length + 1, closePos - delim~length - 1)~strip
      tail = rest~substr(closePos + delim~length)~strip
      if pat = "banner motd *" then sw~setBannerMotd(bannerText)
      else sw~setBannerLogin(bannerText)
      if tail = "" then return ""
      out = self~execCore(tail)
      return "% Banner truncated at delimiter" delim "; executing rest:" tail || -
        "0a"x || out
    end
    when pat = "login local" then do
      if curLine = "console" then sw~setLoginLocal(.true)
      else do r over sw~vtyRangeKeys(curLine); sw~vtyRanges[r]["loginLocal"] = .true; end
      return ""
    end
    when pat = "no login" then do
      if curLine = "console" then sw~setLoginLocal(.false)
      else do r over sw~vtyRangeKeys(curLine); sw~vtyRanges[r]["loginLocal"] = .false; end
      return ""
    end
    when pat = "enable secret *" then do; sw~setSecret(toks[3]); return ""; end
    when pat = "interface vlan *" | pat = "interface *" then do
      if pat = "interface vlan *" then do
        if \toks[3]~datatype("W") | toks[3] < 1 | toks[3] > 4094 then -
          return "% Invalid VLAN id" toks[3] "(interface vlan 1-4094)"
        f = sw~ensureSvi(toks[3])
        curIf = f; curIfs = .array~of(f); mode = "config-if"; return ""
      end
      f = sw~ifaceByName(toks[2])
      if f = .nil then do
        nm = toks[2]~lower
        parse var nm "port-channel" num
        if num~datatype("W"), num >= 1, num <= 64 then -
          f = sw~ensurePortChannel(num, .nil)
        parse var nm "vlan" vnum
        if f = .nil, vnum~datatype("W"), vnum >= 1, vnum <= 4094 then -
          f = sw~ensureSvi(vnum)
      end
      if f = .nil then return "% Invalid interface" toks[2]
      curIf = f; curIfs = .array~of(f); mode = "config-if"; return ""
    end
    when pat = "interface range *" then do
      spec = ""
      do i = 3 to toks~items; spec = spec toks[i]; end
      ifs = self~parseRange(spec)
      if ifs~isA(.string) then return ifs
      curIfs = ifs; curIf = ifs[1]; mode = "config-if"
      return "Interface range" spec "("ifs~items "interfaces)"
    end
    when pat = "vlan * name *" then do
      if mode \= "config-vlandb" then -
        return "% vlan <id> name <name> is vlan database modal syntax"
      if \toks[2]~datatype("W") | toks[2] < 1 | toks[2] > 4094 then -
        return "% Invalid VLAN id" toks[2]
      pendingVlanDb[toks[2]] = toks[4]; return ""
    end
    when pat = "vlan *" then do
      if mode = "config-vlandb" then do
        if \toks[2]~datatype("W") | toks[2] < 1 | toks[2] > 4094 then -
          return "% Invalid VLAN id" toks[2]
        pendingVlanDb[toks[2]] = "VLAN"toks[2]~right(4,"0")
        return ""
      end
      err = sw~createVlan(toks[2], "")
      if err \= "" then return err
      curVlan = toks[2]; mode = "config-vlan"; return ""
    end
    when pat = "no vlan *" then do
      if mode = "config-vlandb" then do
        pendingVlanDb[toks[3]] = ""; return ""
      end
      return sw~deleteVlan(toks[3])
    end
    when pat = "line console 0" then do
      curLine = "console"; mode = "config-line"; return ""
    end
    when pat = "line vty 0 4" | pat = "line vty * *" then do
      curLine = toks[3]"-"toks[4]; mode = "config-line"
      if \sw~vtyRanges~hasIndex(curLine) then -
        sw~vtyRanges[curLine] = sw~dirOf("execTimeout",0,"transport","","accessClass","")
      return ""
    end
    when pat = "vlan database" then do
      pendingVlanDb = .directory~new; mode = "config-vlandb"
      return "VLAN database modal (vlan.dat separate from running-config); exit applies, abort discards"
    end
    when pat = "ip access-list standard *" | pat = "ip access-list extended *" then do
      kind = toks[3]~lower
      if kind~left(1) = "s" then kind = "standard"; else kind = "extended"
      name = toks[4]
      if \sw~acls~hasIndex(name) then -
        sw~acls[name] = sw~dirOf("kind",kind,"rules",.array~new,"implicit",0)
      curAcl = name; mode = "config-acl"; return ""
    end
    when pat = "mac address-table static * vlan * interface *" then do
      mac = toks[4]~upper; vlan = toks[6]; f = sw~ifaceByName(toks[8])
      if f = .nil then return "% Invalid interface" toks[8]
      if \vlan~datatype("W") | vlan < 1 | vlan > 4094 then -
        return "% Invalid VLAN id" vlan "(mac address-table static vlan 1-4094)"
      sw~setStaticMac(mac, f["name"], vlan)
      return ""
    end
    when pat = "name *" then return sw~renameVlan(curVlan, toks[2])
    when pat = "description *" then do
      curIf["desc"] = line~substr(line~pos(" ") + 1); return ""
    end
    when pat = "switchport mode access" then do; curIf["mode"] = "access"; return ""; end
    when pat = "switchport mode trunk" then do; curIf["mode"] = "trunk"; return ""; end
    when pat = "switchport access vlan *" then do
      if \sw~vlans~hasIndex(toks[4]) then do
        err = sw~createVlan(toks[4], "")
        if err \= "" then return err
      end
      curIf["vlan"] = toks[4]; return ""
    end
    when pat = "switchport trunk allowed vlan *" then -
      return sw~applyTrunkAllowed(curIf, "replace", toks[5])
    when pat = "switchport trunk allowed vlan add *" then -
      return sw~applyTrunkAllowed(curIf, "add", toks[6])
    when pat = "switchport trunk allowed vlan remove *" then -
      return sw~applyTrunkAllowed(curIf, "remove", toks[6])
    when pat = "switchport trunk allowed vlan except *" then -
      return sw~applyTrunkAllowed(curIf, "except", toks[6])
    when pat = "switchport trunk allowed vlan none" then -
      return sw~applyTrunkAllowed(curIf, "none", "")
    when pat = "switchport trunk allowed vlan all" then -
      return sw~applyTrunkAllowed(curIf, "all", "")
    when pat = "no switchport trunk allowed vlan" then -
      return sw~applyTrunkAllowed(curIf, "all", "")
    when pat = "shutdown" then do
      wasUp = curIf["up"]
      curIf["up"] = .false
      sw~flushMacsOnPort(curIf["name"])
      sw~logMsg("%LINK-5-CHANGED: Interface" curIf["name"] "changed state to administratively down")
      sw~logMsg("%LINEPROTO-5-UPDOWN: Line protocol on Interface" curIf["name"] "changed state to down")
      if wasUp then sw~snmpNotifyLink(curIf, .false)
      return ""
    end
    when pat = "no shutdown" then do
      wasUp = curIf["up"]
      curIf["up"] = .true
      sw~logMsg("%LINK-3-UPDOWN: Interface" curIf["name"] "changed state to up")
      sw~logMsg("%LINEPROTO-5-UPDOWN: Line protocol on Interface" curIf["name"] "changed state to up")
      /* shutdown / no shutdown is the manual errdisable recovery */
      if curIf["errDisabled"] then do
        curIf["errDisabled"] = .false; curIf["errReason"] = ""; curIf["errTick"] = -1
        if \wasUp then sw~snmpNotifyLink(curIf, .true)
        return "Err-disabled cleared on" curIf["name"] "by no shutdown"
      end
      if \wasUp then sw~snmpNotifyLink(curIf, .true)
      return ""
    end
    when pat = "ip address * *" then do
      if toks[3]~countStr(".") \= 3 | toks[4]~countStr(".") \= 3 then -
        return "% Invalid IP address/mask arguments:" toks[3] toks[4]
      curIf["ip"] = toks[3]; curIf["mask"] = toks[4]
      if curIf["mode"] = "svi" then return sw~checkDuplicateMgmt
      return ""
    end
    when pat = "spanning-tree portfast" then do; curIf["portfast"] = .true; return ""; end
    when pat = "no spanning-tree portfast" then do; curIf["portfast"] = .false; return ""; end
    when pat = "ip access-group * in" then do; curIf["aclIn"] = toks[3]; return ""; end
    when pat = "ip access-group * out" then do; curIf["aclOut"] = toks[3]; return ""; end
    when pat = "permit *" | pat = "deny *" | pat = "* permit *" | pat = "* deny *" then -
      return self~aclRule(toks, line)
    when pat = "logging synchronous" then do
      if curLine = "console" then sw~setLogSync(.true)
      return ""
    end
    when pat = "password *" then return ""
    when pat = "spanning-tree mode *" then do
      m = toks[3]~lower
      if m = "pvst" | m = "rapid-pvst" then do
        sw~setStpMode(m); return "Spanning tree mode" m
      end
      return "% Spanning-tree mode" m "not implemented (subset: pvst|rapid-pvst; mst refused)"
    end
    when pat = "spanning-tree priority *" then return sw~setBridgePriority(toks[3])
    when pat = "spanning-tree vlan * priority *" then -
      return sw~setStpVlanPriority(toks[3], toks[5])
    when pat = "spanning-tree bridge-address *" then return sw~setBridgeMac(toks[3])
    when pat = "vtp domain *" then return sw~setVtpDomain(toks[3])
    when pat = "vtp mode *" then return sw~setVtpMode(toks[3])
    when pat = "vtp version *" then return sw~setVtpVersion(toks[3])
    when pat = "vtp password 5 *" then do; sw~setVtpPasswordHash(toks[4]); return ""; end
    when pat = "vtp password *" then return sw~setVtpPassword(toks[3])
    when pat = "vtp revision *" then return sw~setVtpRevision(toks[3])
    when pat = "port-channel load-balance *" then return sw~setLoadBalance(toks[3])
    when pat = "errdisable recovery cause psecure-violation interval *" then -
      return sw~setErrRecoveryInterval(toks[6])
    when pat = "no errdisable recovery cause psecure-violation" then -
      return sw~setErrRecoveryInterval(0)
    when pat = "switchport mode dynamic auto" then do
      curIf["mode"] = "dynamic-auto"; return ""
    end
    when pat = "switchport mode dynamic desirable" then do
      curIf["mode"] = "dynamic-desirable"; return ""
    end
    when pat = "switchport nonegotiate" then do
      curIf["dtpNonegotiate"] = .true; return ""
    end
    when pat = "no switchport nonegotiate" then do
      curIf["dtpNonegotiate"] = .false; return ""
    end
    when pat = "spanning-tree port-priority *" then do
      if \toks[3]~datatype("W") | toks[3] < 0 | toks[3] > 240 | toks[3] // 16 \= 0 then -
        return "% Invalid port-priority" toks[3] "(0-240, multiple of 16)"
      curIf["stpPortPriority"] = toks[3]; return ""
    end
    when pat = "spanning-tree cost *" then do
      if \toks[3]~datatype("W") | toks[3] < 1 then -
        return "% Invalid spanning-tree cost" toks[3]
      curIf["stpCost"] = toks[3]; return ""
    end
    when pat = "spanning-tree bpduguard enable" then do
      curIf["bpduGuard"] = .true; return ""
    end
    when pat = "no spanning-tree bpduguard" then do
      curIf["bpduGuard"] = .false; return ""
    end
    when pat = "spanning-tree guard root" then do
      curIf["rootGuard"] = .true; return ""
    end
    when pat = "no spanning-tree guard" then do
      curIf["rootGuard"] = .false; return ""
    end
    when pat = "channel-group * mode *" then do
      grp = toks[2]; cmode = toks[4]~lower
      if \grp~datatype("W") | grp < 1 | grp > 64 then -
        return "% Invalid channel-group" grp
      if cmode \= "active" & cmode \= "passive" & cmode \= "on" & -
         cmode \= "desirable" & cmode \= "auto" then -
        return "% Invalid channel mode" cmode "(active|passive|on|desirable|auto)"
      if sw~isLogical(curIf) then -
        return "% Channel-group is configured on member interfaces, not" curIf["name"]
      curIf["channelGroup"] = grp; curIf["channelMode"] = cmode
      logical = sw~ensurePortChannel(grp, curIf)
      return "Port-channel"grp "created/updated; member" curIf["name"] -
        "mode" cmode "protocol" sw~channelProtocol(cmode)
    end
    when pat = "no channel-group" then do
      curIf["channelGroup"] = 0; curIf["channelMode"] = ""; return ""
    end
    when pat = "switchport port-security" then do
      curIf["psEnabled"] = .true; return ""
    end
    when pat = "no switchport port-security" then do
      curIf["psEnabled"] = .false; return ""
    end
    when pat = "switchport port-security maximum *" then do
      if \toks[4]~datatype("W") | toks[4] < 1 | toks[4] > 132 then -
        return "% Invalid port-security maximum" toks[4]
      curIf["psMax"] = toks[4]; return ""
    end
    when pat = "switchport port-security mac-address sticky" then do
      curIf["psSticky"] = .true; return ""
    end
    when pat = "switchport port-security mac-address sticky *" then do
      curIf["psSticky"] = .true
      return sw~psAddMac(curIf, toks[5], "sticky")
    end
    when pat = "switchport port-security mac-address *" then -
      return sw~psAddMac(curIf, toks[5], "static")
    when pat = "switchport port-security violation *" then do
      v = toks[4]~lower
      if v \= "restrict" & v \= "shutdown" & v \= "protect" then -
        return "% Invalid violation mode" v "(restrict|shutdown|protect)"
      if v = "protect" then v = "restrict"
      curIf["psViolation"] = v; return ""
    end
    when pat = "clear mac address-table dynamic" then do
      n = sw~clearDynamicMacs("", "")
      return "Cleared" n "dynamic MAC address(es) (static retained)"
    end
    when pat = "clear mac address-table dynamic interface *" then do
      f = sw~ifaceByName(toks[6])
      if f = .nil then return "% Invalid interface" toks[6]
      n = sw~clearDynamicMacs(f["name"], "")
      return "Cleared" n "dynamic MAC address(es) on" f["name"] "(static retained)"
    end
    when pat = "clear mac address-table dynamic vlan *" then do
      if \toks[6]~datatype("W") | toks[6] < 1 | toks[6] > 4094 then -
        return "% Invalid VLAN id" toks[6] "(clear mac address-table dynamic vlan 1-4094)"
      if \sw~vlans~hasIndex(toks[6]) then -
        return "% Invalid VLAN" toks[6] "(not configured; nothing cleared)"
      n = sw~clearDynamicMacs("", toks[6])
      return "Cleared" n "dynamic MAC address(es) in vlan" toks[6] "(static retained)"
    end
    when pat = "clear errdisable interface *" then do
      f = sw~ifaceByName(toks[4])
      if f = .nil then return "% Invalid interface" toks[4]
      return sw~clearErrDisabled(f)
    end
    when pat = "clear port-security sticky interface *" then do
      f = sw~ifaceByName(toks[5])
      if f = .nil then return "% Invalid interface" toks[5]
      return sw~clearPortSecurity(f, "sticky")
    end
    when pat = "clear port-security dynamic interface *" then do
      f = sw~ifaceByName(toks[5])
      if f = .nil then return "% Invalid interface" toks[5]
      return sw~clearPortSecurity(f, "dynamic")
    end
    when pat = "capture start *" then return sw~startCapture(toks[3])
    when pat = "capture stop" then return sw~stopCapture
    when pat = "replay pcap * interface *" | pat = "replay pcap * interface * *" then do
      /* replay pcap <file> interface <port> [fast|recorded|10x] [filter <expr>] */
      file = toks[3]; portName = toks[5]
      f = sw~ifaceByName(portName)
      if f = .nil then return "% Invalid interface" portName
      fname = f["name"]
      parse var fname "GigabitEthernet0/" pnum
      if \pnum~datatype("W") then -
        return "% Pcap replay interface must be a physical port" portName
      opts = ""
      do i = 6 to toks~items; opts = opts toks[i]; end
      res = .Pcap~replay(file, sw~port(pnum), opts~strip)
      if \res["ok"] then return res["error"]
      o = res["summary"]
      do dline over res["decisions"]
        o = o || "0a"x || dline
      end
      return o
    end
    when pat = "clear spanning-tree topology-change" then do
      sw~noteTopologyChange("manual clear")
      return "Topology change noted; STP reconverged"
    end
    when pat = "no hostname" then do; sw~setHostname("Switch"); return ""; end
    when pat = "no enable secret" then do; sw~setSecretHash(""); return ""; end
    when pat = "ip default-gateway *" then do
      sw~setDefaultGateway(toks[3]); return ""
    end
    when pat = "no ip default-gateway" then do
      sw~setDefaultGateway(""); return ""
    end
    when pat = "no banner motd" then do; sw~setBannerMotd(""); return ""; end
    when pat = "no banner login" then do; sw~setBannerLogin(""); return ""; end
    when pat = "logging buffered *" then -
      return "Logging buffered (deterministic tick buffer, size" toks[3]")"
    when pat = "no logging buffered" then return "Logging buffered disabled (buffer retained)"
    when pat = "no description" then do; curIf["desc"] = ""; return ""; end
    when pat = "no switchport access vlan" then do
      curIf["vlan"] = 1; return ""
    end
    when pat = "no switchport mode" then do
      curIf["mode"] = "dynamic-auto"; return ""
    end
    when pat = "no ip address" then do
      curIf["ip"] = ""; curIf["mask"] = ""; return ""
    end
    when pat = "no ip access-group in" then do; curIf["aclIn"] = ""; return ""; end
    when pat = "no ip access-group out" then do; curIf["aclOut"] = ""; return ""; end
    when pat = "no ip access-group * in" then do
      if curIf["aclIn"] \= toks[4] then -
        return "%" toks[4] "is not the access-group applied in on" -
          curIf["name"] "(applied:" curIf["aclIn"]")"
      curIf["aclIn"] = ""; return ""
    end
    when pat = "no ip access-group * out" then do
      if curIf["aclOut"] \= toks[4] then -
        return "%" toks[4] "is not the access-group applied out on" -
          curIf["name"] "(applied:" curIf["aclOut"]")"
      curIf["aclOut"] = ""; return ""
    end
    when pat = "no ip access-list standard *" | -
         pat = "no ip access-list extended *" then do
      kind = toks[4]~lower
      if kind~left(1) = "s" then kind = "standard"; else kind = "extended"
      name = toks[5]
      if \sw~acls~hasIndex(name) then -
        return "% Access list" name "does not exist"
      if sw~acls[name]["kind"] \= kind then -
        return "% Access list" name "is" sw~acls[name]["kind"] -
          "not" kind "(not deleted)"
      n = sw~acls[name]["rules"]~items
      sw~acls~remove(name)
      if curAcl = name then curAcl = ""
      return "Access list" name "deleted whole ("n "lines)"
    end
    when pat = "no spanning-tree cost" then do; curIf["stpCost"] = 0; return ""; end
    when pat = "no spanning-tree port-priority" then do
      curIf["stpPortPriority"] = 128; return ""
    end
    when pat = "no name" then return sw~renameVlan(curVlan, "VLAN"curVlan~right(4,"0"))
    when pat = "no logging synchronous" then do
      sw~setLogSync(.false); return ""
    end
    when pat = "write erase" then return sw~eraseStartup("")
    when pat = "debug all" then do
      sw~setDebugAll(.true)
      sw~logMsg("%SYS-5-DEBUG: debug all enabled (CPU pegged; CLI lag 5 ticks/command)")
      return "All possible debugging has been turned on (CPU pegged; CLI lag 5 ticks/command; undebug all to stop)"
    end
    when pat = "undebug all" then do
      sw~setDebugAll(.false); return "All possible debugging has been turned off"
    end
    when pat = "reload in *" then do
      if \toks[3]~datatype("W") | toks[3] < 0 then -
        return "% Invalid reload delay" toks[3] "(ticks)"
      collision = ""
      if sw~reloadAtTick >= 0 then -
        collision = "% Reload collision: existing reload at tick" sw~reloadAtTick "replaced;"
      sw~setReloadAtTick(sw~tickNow + toks[3])
      return collision "Reload scheduled in" toks[3] "ticks at tick" sw~reloadAtTick "(parachute); reload cancel to abort"
    end
    when pat = "reload cancel" then do
      if sw~reloadAtTick < 0 then return "% No reload scheduled"
      sw~setReloadAtTick(-1); return "*** SHUTDOWN ABORTED *** Reload cancelled (parachute disarmed)"
    end
    when pat = "enable password 7 *" then do
      sw~setEnablePassword(sw~type7Decode(toks[4])); return ""
    end
    when pat = "enable password *" then do
      sw~setEnablePassword(toks[3]); return ""
    end
    when pat = "no enable password" then do
      sw~setEnablePassword(""); return ""
    end
    when pat = "enable secret 5 *" then do
      sw~setSecretHash(toks[4]); return ""
    end
    when pat = "service password-encryption" then do
      sw~setServicePwEnc(.true); return ""
    end
    when pat = "no service password-encryption" then do
      sw~setServicePwEnc(.false); return ""
    end
    when pat = "ip routing" then do; sw~setIpRouting(.true); return ""; end
    when pat = "no ip routing" then do; sw~setIpRouting(.false); return ""; end
    when pat = "ip domain-lookup" then do
      sw~setDomainLookup(.true); return ""
    end
    when pat = "no ip domain-lookup" then do
      sw~setDomainLookup(.false); return ""
    end
    when pat = "ip domain-name *" then do
      sw~setDomainName(toks[3]); return ""
    end
    when pat = "no ip domain-name" then do
      sw~setDomainName(""); return ""
    end
    when pat = "ip ssh version *" then do
      if toks[4] \= "1" & toks[4] \= "2" then -
        return "% Invalid ip ssh version" toks[4] "(1|2)"
      if \sw~rsaKeys then -
        return "% SSH has not been enabled (generate RSA keys first: ip domain-name, crypto key generate rsa)"
      sw~setSshVersion(toks[4]); return ""
    end
    when pat = "no ip ssh version" then do
      sw~setSshVersion(0); return ""
    end
    when pat = "crypto key zeroize rsa" then do
      sw~setRsaKeys(.false); sw~setRsaModulus(0); sw~setSshVersion(0)
      return "% All RSA keys deleted; SSH disabled"
    end
    when pat = "crypto key generate rsa" | -
         pat = "crypto key generate rsa modulus *" then do
      modulus = 512
      if toks~items >= 6 then modulus = toks[6]
      if \modulus~datatype("W") | modulus < 360 | modulus > 4096 then -
        return "% Invalid RSA modulus" modulus "(360-4096)"
      if sw~domainName = "" then -
        return "% Please define a domain-name first (ip domain-name <name>); RSA keys not generated"
      sw~setRsaKeys(.true); sw~setRsaModulus(modulus)
      out = "The name for the keys will be:" sw~hostname"."sw~domainName || "0a"x || -
        "% Generating" modulus "bit RSA keys [OK]"
      if modulus < 2048 then out = out || "0a"x || -
        "% Warning: RSA modulus" modulus "below 2048 (weak; use modulus 2048)"
      return out
    end
    when pat = "train mac-format *" then do
      f = toks[3]~lower
      if f \= "hyphen" & f \= "dot" then -
        return "% Invalid mac-format" f "(hyphen|dot; train setting)"
      sw~setMacFormat(f)
      return "MAC address-table format" f "(train setting)"
    end
    when pat = "access-class * in" then do
      if curLine = "console" then -
        return "% access-class applies to line vty (current line" curLine")"
      do r over sw~vtyRangeKeys(curLine); sw~vtyRanges[r]["accessClass"] = toks[2]; end
      if curLine = "0-4" | curLine = "0-15" then sw~setVtyAccessClass(toks[2])
      return ""
    end
    when pat = "no access-class in" then do
      do r over sw~vtyRangeKeys(curLine); sw~vtyRanges[r]["accessClass"] = ""; end
      if curLine = "0-4" | curLine = "0-15" then sw~setVtyAccessClass("")
      return ""
    end
    when pat = "speed *" then do
      if mode = "config-line" then do
        if curLine \= "console" then -
          return "% speed applies to line console 0 (current line" curLine")"
        if \toks[2]~datatype("W") then return "% Invalid console speed" toks[2]
        sw~setConsoleBaud(toks[2])
        return "console speed" toks[2] "baud (terminal must follow or output is garbage)"
      end
      curIf["speed"] = toks[2]~lower; return ""
    end
    when pat = "console-format *" then do
      if curLine \= "console" then -
        return "% console-format applies to line console 0"
      sw~setConsoleFormat(toks[2])
      return "console format" toks[2] "(default 8N1/none; terminal must match)"
    end
    when pat = "transport input *" then do
      if curLine = "console" then -
        return "% transport input applies to line vty (current line console)"
      wantSsh = .false; wantTelnet = .false
      do i = 3 to toks~items
        t = toks[i]~lower
        select
          when t = "ssh" then wantSsh = .true
          when t = "telnet" then wantTelnet = .true
          when t = "all" then do; wantSsh = .true; wantTelnet = .true; end
          when t = "none" then nop
          otherwise return "% Invalid transport input" t "(ssh|telnet|all|none)"
        end
      end
      if wantSsh & wantTelnet then t = "all"
      else if wantSsh then t = "ssh"
      else if wantTelnet then t = "telnet"
      else t = "none"
      do r over sw~vtyRangeKeys(curLine); sw~vtyRanges[r]["transport"] = t; end
      if curLine = "0-4" | curLine = "0-15" then sw~setVtyTransport(t)
      if t = "ssh" then do
        missing = ""
        if sw~domainName = "" then missing = missing "ip domain-name;"
        if \sw~rsaKeys then missing = missing "crypto key generate rsa;"
        if sw~users~items = 0 then missing = missing "username privilege 15 secret;"
        if missing \= "" then -
          return "% Warning: transport input ssh on line vty" curLine -
            "but missing" missing "VTY will refuse connections (lockout)"
      end
      return ""
    end
    when pat = "no switchport" then do
      curIf["mode"] = "routed"; curIf["vlan"] = 1; curIf["trunk"] = "all"
      curIf["portfast"] = .false; curIf["psEnabled"] = .false
      curIf["channelGroup"] = 0; curIf["channelMode"] = ""
      curIf["dtpNonegotiate"] = .false
      return "Interface" curIf["name"] "converted to routed port; L2 config wiped (access vlan/trunk/portfast/port-security/channel)"
    end
    when pat = "clock set *" then do
      rest = line~substr(line~pos(toks[3]))
      return sw~setClock(rest)
    end
    when pat = "terminal monitor" then do
      termMonitor = .true
      return "Terminal monitor on (console logs copied to this VTY session)"
    end
    when pat = "no terminal monitor" then do
      termMonitor = .false; logCursor = -1; return "Terminal monitor off"
    end
    when pat = "ip dhcp pool *" then do
      mode = "config-dhcp"; return "DHCP pool" toks[4] "(option 150 phone config here)"
    end
    when pat = "option 150 ip *" then do
      sw~setDhcpOption150(toks[4])
      return "option 150 ip" toks[4] "phones fetch config via TFTP; no authentication"
    end
    when pat = "tftp blocksize *" then do
      srv = sw~pickTftp("")
      if srv = .nil then return "% No TFTP server registered"
      return srv~setBlockSize(toks[3])
    end
    when pat = "boot system tftp *" | pat = "boot system tftp: *" then do
      sw~setBootTftp(toks[4])
      return "boot system tftp" toks[4] "netboot at reload; fallback bit13" -
        sw~regBit(13) "; no authentication"
    end
    when pat~left(5) = "copy ", pat~pos("tftp") > 0 | pat~pos("flash") > 0 then do
      return self~copyTftp(pat, toks, line)
    end
    when pat = "copy startup-config running-config" then do
      txt = sw~startupConfigText
      if txt~left(1) = "%" then return txt
      return sw~applyConfigText(txt, .true)
    end
    when pat = "configure replace *" then do
      txt = sw~startupConfigText
      if txt~left(1) = "%" then return txt
      sw~resetConfig
      return sw~applyConfigText(txt, .false)
    end
    when pat = "access-list * *" then do
      num = toks[2]
      if \num~datatype("W") then -
        return "% Invalid numbered ACL" num "(1-199)"
      kind = "extended"; if num < 100 then kind = "standard"
      if \sw~acls~hasIndex(num) then -
        sw~acls[num] = sw~dirOf("kind",kind,"rules",.array~new,"implicit",0)
      saveAcl = curAcl; curAcl = num
      ruleToks = toks~section(3)
      ruleLine = ""
      do t over ruleToks; ruleLine = ruleLine t; end
      out = self~aclRule(ruleToks, ruleLine~strip)
      curAcl = saveAcl
      return out
    end
    when pat = "no access-list *" then do
      num = toks[3]
      if \sw~acls~hasIndex(num) then return "% Access list" num "does not exist"
      n = sw~acls[num]["rules"]~items
      sw~acls~remove(num)
      return "Access list" num "deleted whole ("n "lines; numbered ACL has no per-line delete)"
    end
    when pat = "no *" then do
      if mode = "config-acl" then do
        acl = sw~acls[curAcl]
        if toks[2]~datatype("W") then do
          kept = .array~new; removed = 0
          do r over acl["rules"]
            if r["seq"] = toks[2] then removed = removed + 1
            else kept~append(r)
          end
          if removed = 0 then -
            return "% No sequence" toks[2] "in access list" curAcl
          acl["rules"] = kept
          return "Sequence" toks[2] "deleted from" curAcl "("kept~items "lines remain)"
        end
        return "% Invalid no form in ACL" curAcl ": no <sequence>"
      end
      return "% Invalid input detected at '^' marker."
    end
    when pat = "switchport trunk native vlan *" then do
      if \toks[5]~datatype("W") | toks[5] < 1 | toks[5] > 4094 then -
        return "% Invalid native VLAN" toks[5]
      curIf["nativeVlan"] = toks[5]; return ""
    end
    when pat = "no switchport trunk native vlan" then do
      curIf["nativeVlan"] = 1; return ""
    end
    when pat = "duplex *" then do
      d = toks[2]~lower
      if d \= "auto" & d \= "half" & d \= "full" then -
        return "% Invalid duplex" d "(auto|half|full)"
      curIf["duplex"] = d; return ""
    end
    when pat = "boot system *" then do
      img = toks[3]
      parse var img "flash:" imgName
      if imgName = "" then imgName = img
      sw~setBootImage(imgName)
      return "boot system flash:"imgName "(boot field 2+; 0x2101 ignores this, first image)"
    end
    when pat = "config-register *" then do
      reg = toks[2]~lower
      if reg~left(2) \= "0x" | reg~length \= 6 | -
         \reg~substr(3)~datatype("X") then -
        return "% Invalid config-register" reg "(16-bit hex, e.g. 0x2102 normal, 0x2142 ignore NVRAM, 0x2100 ROMMON, 0x2101 first image)"
      sw~setConfigRegister(reg)
      note = "config-register" reg "will be in effect at next reload" -
        "(no write memory needed); console baud" sw~baudForConfigRegister(reg)
      if sw~ignoreNvram then note = note || "0a"x || -
        "% Warning:" reg "ignores NVRAM: blank boot at reload despite write memory"
      if sw~bootField = 0 then note = note || "0a"x || -
        "% Warning:" reg "boot field 0: ROMMON at reload"
      if sw~breakDisabled then note = note || "0a"x || -
        "% Note: bit 8 set, break disabled during boot"
      return note
    end
    when pat = "delete flash:vlan.dat" then return sw~deleteFlashVlanDat
    when pat = "dir flash:" then return sw~showFlash
    when pat = "terminal length *" then do
      if \toks[3]~datatype("W") then -
        return "% Invalid terminal length" toks[3]
      termLength = toks[3]
      if termLength = 0 then return "Terminal length 0 (pagination disabled)"
      return "Terminal length" termLength "(--More-- pagination)"
    end
    when pat = "test cable-diagnostics tdr interface *" then -
      return sw~tdrTest(toks[5])
    when pat = "power inline auto" then do
      curIf["poeMode"] = "auto"; return ""
    end
    when pat = "power inline never" then do
      curIf["poeMode"] = "never"; return ""
    end
    when pat = "power inline consumption *" then do
      if \toks[4]~datatype("W") then -
        return "% Invalid PoE consumption" toks[4] "(watts)"
      curIf["poeWatts"] = toks[4]; return ""
    end
    when pat = "mtu *" then do
      if \toks[2]~datatype("W") | toks[2] < 64 then -
        return "% Invalid MTU" toks[2]
      curIf["mtu"] = toks[2]; return ""
    end
    when pat = "spanning-tree vlan * root primary" then do
      cur = sw~stpPriorityFor(toks[3])
      newPri = 24576
      if cur < 24576 then newPri = max(0, cur - 4096)
      sw~setStpVlanPriority(toks[3], newPri)
      return "VLAN" toks[3] "root primary priority" newPri -
        "(relative: a lower existing priority elsewhere still wins)"
    end
    when pat = "spanning-tree vlan * root secondary" then do
      sw~setStpVlanPriority(toks[3], 28672)
      return "VLAN" toks[3] "root secondary priority 28672"
    end
    when pat = "clear arp-cache" | pat = "clear ip arp" then return sw~clearArp
    when pat = "clear ip cef" then return sw~clearCef
    when pat = "ip dhcp snooping" then return sw~setDhcpSnoop(.true, "")
    when pat = "no ip dhcp snooping" then return sw~setDhcpSnoop(.false, "")
    when pat = "ip dhcp snooping vlan *" then -
      return sw~setDhcpSnoop(.true, toks[5])
    when pat = "ip arp inspection vlan *" then -
      return sw~setDai(.true, toks[5])
    when pat = "no ip arp inspection vlan *" then -
      return sw~setDai(.false, toks[6])
    when pat = "ip arp inspection binding * vlan * * interface *" then -
      return sw~addDhcpBinding(toks[5], toks[8], toks[7], toks[10])
    when pat = "arp * * arpa" then return sw~addStaticArp(toks[2], toks[3])
    when pat = "no arp * * arpa" | pat = "no arp *" then -
      return sw~removeStaticArp(toks[3])
    when pat = "monitor session 1 source interface *" then do
      f = sw~ifaceByName(toks[6])
      if f = .nil then return "% Invalid interface" toks[6]
      return sw~setSpan("source", f["name"])
    end
    when pat = "monitor session 1 destination interface *" then do
      f = sw~ifaceByName(toks[6])
      if f = .nil then return "% Invalid interface" toks[6]
      return sw~setSpan("dest", f["name"]) -
        "(destination stops normal traffic)"
    end
    when pat = "monitor session 1 destination file *" then -
      return sw~setSpan("file", toks[6])
    when pat = "no monitor session 1" then return sw~stopSpan
    when pat = "default interface *" then do
      f = sw~ifaceByName(toks[3])
      if f = .nil then return "% Invalid interface" toks[3]
      fresh = sw~newIface(f["name"], f["short"], "access", 1)
      do k over fresh~allIndexes; f[k] = fresh[k]; end
      return "Interface" f["name"] "set to default configuration (wiped)"
    end
    when pat = "service timestamps log datetime msec" then do
      sw~setTimestampsVerbose(.true); return ""
    end
    when pat = "no service timestamps log" then do
      sw~setTimestampsVerbose(.false); return ""
    end
    when pat = "ip cef" then do; sw~setCefEnabled(.true); return ""; end
    when pat = "no ip cef" then do; sw~setCefEnabled(.false); return ""; end
    when pat = "ip dhcp snooping trust" then do
      curIf["dhcpTrust"] = .true; return ""
    end
    when pat = "no ip dhcp snooping trust" then do
      curIf["dhcpTrust"] = .false; return ""
    end
    when pat = "ip arp inspection trust" then do
      curIf["daiTrust"] = .true; return ""
    end
    when pat = "redundancy mode *" then return sw~setRedundancyMode(toks[3])
    when pat = "switch priority *" then return sw~setStackPriority(toks[3])
    when pat = "switch * provision *" then return sw~setStackMember(toks[2])
    when pat = "standby * timers * *" | pat = "vrrp * timers * *" then do
      if toks[5] <= toks[4] then return "% Hold timer must exceed hello timer"
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpProto"] = toks[1]~lower
      curIf["hsrpHello"] = toks[4]; curIf["hsrpHold"] = toks[5]; return ""
    end
    when pat = "standby * track * decrement *" | pat = "vrrp * track * decrement *" then do
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpProto"] = toks[1]~lower
      curIf["hsrpTrack"] = toks[4]; curIf["hsrpTrackDecrement"] = toks[6]; return ""
    end
    when pat = "standby * track *" | pat = "vrrp * track *" then do
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpProto"] = toks[1]~lower
      curIf["hsrpTrack"] = toks[4]; return ""
    end
    when pat = "standby * preempt delay minimum *" | pat = "vrrp * preempt delay minimum *" then do
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpProto"] = toks[1]~lower
      curIf["hsrpPreempt"] = .true; curIf["hsrpPreemptDelay"] = toks[6]; return ""
    end
    when pat = "standby * ip *" | pat = "vrrp * ip *" then do
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpVip"] = toks[4]
      curIf["hsrpProto"] = toks[1]~lower
      return ""
    end
    when pat = "standby * priority *" | pat = "vrrp * priority *" then do
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpPriority"] = toks[4]
      curIf["hsrpProto"] = toks[1]~lower
      return ""
    end
    when pat = "standby * preempt" | pat = "vrrp * preempt" then do
      curIf["hsrpGroup"] = toks[2]; curIf["hsrpProto"] = toks[1]~lower
      curIf["hsrpPreempt"] = .true; return ""
    end
    when pat = "clear line vty *" then return sw~clearLine("vty"||toks[4])
    when pat = "clear line *" then return sw~clearLine(toks[3])
    when pat = "configuration mode exclusive" then do
      sw~setConfigExclusive(.true)
      sw~acquireConfigLock(self)
      return "Configuration mode exclusive (first config session locks others)"
    end
    when pat = "no configuration mode exclusive" then do
      sw~setConfigExclusive(.false); return ""
    end
    when pat = "suspend" then return self~suspendSession
    when pat = "disconnect *" then do
      do sess over sw~sessions
        if sess~sessionId = toks[2] then return sess~disconnectSession
      end
      return "% No session" toks[2]
    end
    when pat = "ip vrf *" then return sw~addVrf(toks[3])
    when pat = "mls qos" then do; sw~setMlsQos(.true); return "mls qos enabled (trust now effective)"; end
    when pat = "no mls qos" then do; sw~setMlsQos(.false); return "mls qos disabled (interface trust ignored)"; end
    when pat = "policy-map *" then return sw~addPolicyMap(toks[2])
    when pat = "ip mroute * * *" then -
      return sw~addMroute(toks[3], toks[4], toks[5])
    when pat = "ip igmp snooping" then return "ip igmp snooping enabled"
    when pat = "ip vrf forwarding *" then do
      oldIp = curIf["ip"]
      curIf["vrf"] = toks[4]; curIf["ip"] = ""; curIf["mask"] = ""
      sw~addVrf(toks[4])
      if oldIp \= "" then -
        return "% Interface" curIf["name"] "IP address" oldIp -
          "removed due to enabling VRF" toks[4] "(polite notice; re-enter ip address)"
      return ""
    end
    when pat = "no ip vrf forwarding" then do
      curIf["vrf"] = ""; return ""
    end
    when pat = "storm-control broadcast level * action shutdown" then do
      curIf["stormLevel"] = toks[4]; curIf["stormAction"] = "shutdown"
      return ""
    end
    when pat = "service-policy input *" then do
      curIf["servicePolicy"] = toks[3]; sw~addPolicyMap(toks[3]); return ""
    end
    when pat = "mls qos trust *" then do
      curIf["qosTrust"] = toks[4]
      if \sw~mlsQos then -
        return "% mls qos trust" toks[4] "configured but mls qos globally off (ignored)"
      return ""
    end
    when pat = "sfp media *" then do
      curIf["sfpMedia"] = toks[3]; return ""
    end
    when pat = "exec-timeout * *" | pat = "exec-timeout *" then do
      secs = toks[2] * 60
      if toks~items > 2 then secs = secs + toks[3]
      if curLine = "console" then do
        sw~setConsoleExecTimeout(secs)
        return "exec-timeout" secs "ticks on line console 0"
      end
      do r over sw~vtyRangeKeys(curLine); sw~vtyRanges[r]["execTimeout"] = secs; end
      return "exec-timeout" secs "ticks on line vty" curLine
    end
    when pat = "switchport voice vlan *" then do
      curIf["voiceVlan"] = toks[4]
      return "Voice VLAN" toks[4] "mini-trunk (phone tagged, PC untagged data)"
    end
    when pat = "no cdp enable" then do
      curIf["cdpEnabled"] = .false
      return "% CDP disabled: phone will not learn voice VLAN"
    end
    when pat = "cdp enable" then do
      curIf["cdpEnabled"] = .true; return ""
    end
    when pat~left(5) = "ipv6 " | pat = "address prefix *" | -
         pat = "dns-server *" | pat = "router bgp *" | -
         pat = "no bgp default ipv4-unicast" | -
         pat = "bgp neighbor * remote-as *" | -
         pat = "address-family ipv6" | pat = "neighbor * activate" | -
         pat = "exit-address-family" | pat = "router-id *" | -
         pat = "no ipv6 unicast-routing" | pat = "no ipv6 nd ra suppress" | -
         pat = "no ipv6 address *" then do
      if sw~ipv6Module = .nil then -
        return "% IPv6 module not loaded (require Ipv6.cls, registerIpv6)"
      return sw~ipv6Module~handle(pat, toks, sw, curIf, line)
    end
    when pat = "telephony-service" | pat = "ephone *" | -
         pat = "ephone-dn *" | pat = "create cnf-files" | -
         pat = "tftp-server *" then do
      if sw~cmeModule = .nil then -
        return "% CME module not loaded (require Cme.cls, registerCme)"
      return sw~cmeModule~handle(pat, toks, sw)
    end
    when pat = "version *" | pat = "service timestamps debug datetime msec" | -
         pat = "no service pad" | pat = "boot-start-marker" | -
         pat = "boot-end-marker" | pat = "ip subnet-zero" | -
         pat = "ip classless" then return ""
    when pat = "ip nat inside source list * interface * overload" | -
         pat = "ip nat inside source list * interface *" then do
      sw~setNatRule(line)
      if pat~pos("overload") = 0 then -
        return "% Warning: NAT without overload: first host grabs address, rest fail"
      return ""
    end
    when pat = "ip nat inside" | pat = "ip nat outside" then do
      curIf["natRole"] = toks[3]~lower; return ""
    end
    when pat = "no ip nat inside" | pat = "no ip nat outside" then do
      curIf["natRole"] = ""; return ""
    end
    when pat = "aaa new-model" | pat = "no aaa new-model" | -
         pat = "radius-server host *" | pat = "radius-server host * key *" | -
         pat = "aaa authentication login default group * local" | -
         pat = "aaa authorization exec default group * local" | -
         pat = "ip radius source-interface *" | pat = "test aaa * * *" then do
      if sw~aaaModule = .nil then -
        return "% AAA module not loaded (require Aaa.cls, registerAaa)"
      if pat = "aaa new-model" then sw~aaaConfig["newModel"] = 1
      if pat = "no aaa new-model" then sw~aaaConfig["newModel"] = 0
      if pat~left(18) = "radius-server host" then do
        sw~aaaConfig["radiusHost"] = toks[3]
        if toks~items >= 5 then sw~aaaConfig["radiusKeyHash"] = sw~hash(toks[5])
      end
      if pat~left(18) = "aaa authentication" then -
        sw~aaaConfig["authLogin"] = line
      if pat~left(17) = "aaa authorization" then -
        sw~aaaConfig["authzExec"] = line
      if pat = "ip radius source-interface *" then do
        sw~aaaConfig["sourceInterface"] = toks[4]
        f = sw~ifaceByName(toks[4])
        nasIp = ""; if f \= .nil then nasIp = f["ip"]
        sw~aaaModule~setSource(toks[4], nasIp, nasIp)
        return "ip radius source-interface" toks[4] "NAS" nasIp
      end
      return sw~aaaModule~handle(pat, toks, sw)
    end
    when pat = "ip http server" | pat = "no ip http server" | -
         pat = "ip http secure-server" | -
         pat = "ip http authentication *" then do
      if sw~webGuiModule = .nil then -
        return "% Web GUI module not loaded (require WebGui.cls, registerWebGui; no real server)"
      if pat = "ip http server" then sw~httpConfig["server"] = 1
      if pat = "no ip http server" then sw~httpConfig["server"] = 0
      if pat = "ip http secure-server" then sw~httpConfig["secureServer"] = 1
      if pat = "ip http authentication *" then sw~httpConfig["auth"] = toks[4]
      return sw~webGuiModule~handle(pat, toks, sw)
    end
    when pat~left(12) = "snmp-server " | -
         pat~left(15) = "no snmp-server " then do
      if sw~snmpModule = .nil then -
        return "% SNMP module not loaded (require SwitchSnmp.cls, registerSnmp)"
      return sw~snmpModule~handle(pat, toks, sw, line)
    end
    when pat = "switchport" then do
      if curIf["mode"] = "routed" then do
        curIf["mode"] = "access"; curIf["vlan"] = 1
        return "Interface" curIf["name"] "converted to switchport access vlan 1"
      end
      return ""
    end
    otherwise return "% Invalid input detected at '^' marker."
  end
::method copyTftp
  expose sw
  use arg pat, toks, line
  /* forms: copy running-config tftp: [host file]
            copy tftp: [host file] running-config
            copy flash: name tftp: [host file]
            copy tftp: [host file] flash: name */
  host = ""; file = ""
  if pat = "copy running-config tftp: * *" then do; host = toks[4]; file = toks[5]; end
  if pat = "copy running-config tftp:" then file = sw~hostname"-confg"
  if pat = "copy tftp: * * running-config" then do; host = toks[3]; file = toks[4]; end
  if pat = "copy tftp: running-config" then file = sw~hostname"-confg"
  if pat = "copy flash: * tftp:" then file = toks[3]
  if pat = "copy flash: * tftp: * *" then do; file = toks[3]; host = toks[5]; end
  if pat = "copy tftp: flash: *" then file = toks[4]
  if pat = "copy tftp: * * flash: *" then do; host = toks[3]; file = toks[4]; end
  srv = sw~pickTftp(host)
  if srv = .nil then -
    return "% No TFTP server registered for host" host "(registerTftp); no authentication anyway"
  if pat~pos("running-config tftp") > 0 then do
    r = srv~transfer("put", file, sw~runningConfig)
    return r["message"]
  end
  if pat~pos("flash:") > 0, toks[2] = "flash:" then do
    if \sw~flashFiles~hasIndex(file) then -
      return "% Flash file not found" file
    r = srv~transfer("put", file, sw~flashFiles[file])
    return r["message"] "(firmware copy)"
  end
  r = srv~transfer("get", file, "")
  if r["verdict"] \= "ok" then return r["message"]
  if pat~pos("running-config") > 0 then do
    rep = sw~importConfig(r["content"])
    return r["message"] || "0a"x || -
      "copy tftp running-config MERGES (existing config not in file retained; not replace)" || -
      "0a"x || rep
  end
  dest = toks[toks~items]
  sw~flashFiles[dest] = r["content"]
  return r["message"] "(firmware to flash:"dest")"
::method aclRule
  expose sw curAcl
  use arg toks, line
  acl = sw~acls[curAcl]
  seq = 0
  if toks[1]~datatype("W") then do
    seq = toks[1]
    toks = toks~section(2)
    parse var line . line
    line = line~strip
  end
  action = toks[1]~lower
  if acl["kind"] = "standard" then do
    /* permit host A | permit A wild | permit any */
    if toks[2]~lower~left(1) = "h" then src = "host" toks[3]
    else if toks[2]~lower~left(1) = "a" then src = "any"
    else src = toks[2] toks[3]
    rule = sw~dirOf("action",action,"proto","ip","src",src,"dst","any", -
      "port","","hits",0,"text",line,"seq",seq)
  end
  else do
    /* permit tcp host A host B eq 80 | permit ip any any */
    proto = toks[2]~lower; i = 3
    both = self~parseAddr(toks, i); i = both~word(both~words); src = both~subword(1, both~words - 1)
    srcPort = ""
    if i <= toks~items, toks[i]~lower = "eq" then do
      srcPort = toks[i+1]; i = i + 2
    end
    both = self~parseAddr(toks, i); i = both~word(both~words); dst = both~subword(1, both~words - 1)
    port = ""; established = .false
    do while i <= toks~items
      if toks[i]~lower = "eq" then do; port = toks[i+1]; i = i + 2; end
      else if toks[i]~lower = "established" then do
        established = .true; i = i + 1
      end
      else i = i + 1
    end
    rule = sw~dirOf("action",action,"proto",proto,"src",src,"dst",dst, -
      "port",port,"srcPort",srcPort,"established",established, -
      "hits",0,"text",line,"seq",seq)
  end
  if seq = 0 then do
    maxSeq = 0
    do r over acl["rules"]
      if r["seq"] > maxSeq then maxSeq = r["seq"]
    end
    rule["seq"] = maxSeq + 10
  end
  /* insert in sequence order */
  inserted = .false; newRules = .array~new
  do r over acl["rules"]
    if \inserted, rule["seq"] < r["seq"] then do
      newRules~append(rule); inserted = .true
    end
    newRules~append(r)
  end
  if \inserted then newRules~append(rule)
  acl["rules"] = newRules
  return ""
::method parseAddr
  use arg toks, i
  w = toks[i]~lower
  if w~left(1) = "h" then return "host" toks[i+1] i+2
  if w~left(1) = "a" then return "any" i+1
  return toks[i] toks[i+1] i+2
::method show
  expose sw privilege username
  use arg pat, toks
  select
    when pat = "show link" then return sw~showLink("")
    when pat = "show link *" then return sw~showLink(toks[3])
    when pat = "show connector" then return sw~showLink("")
    when pat = "show connector *" then return sw~showLink(toks[3])
    when pat = "show cdp neighbors" then return sw~showCdp(.false)
    when pat = "show cdp neighbors detail" then return sw~showCdp(.true)
    when pat = "show internal" then return sw~showInternal
    when pat = "show tech-support" then return sw~showInternal
    when pat = "show internal json" then return sw~showInternalJson
    when pat = "show ip ssh" then return sw~showIpSsh
    when pat = "show security audit" | pat = "show hardening audit" then -
      return sw~hardeningAudit
    when pat = "show users" then -
      return sw~showUsers || "0a"x || sw~showWho(self)
    when pat = "who" then return sw~showWho(self)
    when pat = "show reload" then return sw~showReload
    when pat~left(10) = "show ipv6 " | -
         pat = "show bgp ipv6 unicast summary" then do
      if sw~ipv6Module = .nil then -
        return "% IPv6 module not loaded (require Ipv6.cls, registerIpv6)"
      return sw~ipv6Module~showIpv6(pat, toks, sw)
    end
    when pat = "show telephony-service" | pat = "show ephone" then do
      if sw~cmeModule = .nil then -
        return "% CME module not loaded (require Cme.cls, registerCme)"
      return sw~cmeModule~showTelephony
    end
    when pat = "show aaa servers" | pat = "show dot1x sessions" then do
      if sw~aaaModule = .nil then -
        return "% AAA module not loaded (require Aaa.cls, registerAaa)"
      return sw~aaaModule~showAaa
    end
    when pat = "show privilege" then -
      return "Current privilege level is" privilege "user" username
    when pat = "show interfaces * detail" then return sw~showLink(toks[3])
    when pat = "show interfaces *" then return sw~showLink(toks[3])
    when pat = "show spanning-tree" then return sw~showSpanningTree(.false,"","")
    when pat = "show spanning-tree summary" then return sw~showSpanningTree(.false,"","")
    when pat = "show spanning-tree detail" then return sw~showSpanningTree(.true,"","")
    when pat = "show spanning-tree vlan *" then return sw~showSpanningTree(.true,toks[4],"")
    when pat = "show spanning-tree interface *" then return sw~showSpanningTree(.true,"",toks[4])
    when pat = "show etherchannel" then return sw~showEtherchannel(.false)
    when pat = "show etherchannel summary" then return sw~showEtherchannel(.false)
    when pat = "show etherchannel detail" then return sw~showEtherchannel(.true)
    when pat = "show lacp neighbor" then return sw~showLacpNeighbor
    when pat = "show port-security" then return sw~showPortSecurity("")
    when pat = "show port-security interface *" then return sw~showPortSecurity(toks[4])
    when pat = "show vtp" then return sw~showVtp(.false)
    when pat = "show vtp status" then return sw~showVtp(.false)
    when pat = "show vtp counters" then return sw~showVtp(.true)
    when pat = "show dtp" then return sw~showDtp("")
    when pat = "show dtp interface *" then return sw~showDtp(toks[4])
    when pat = "show pcap *" then return .Pcap~show(toks[3])
    when pat = "show faults" then return sw~showFaults
    when pat = "show connections" then return sw~showConnections
    when pat = "show snmp" then do
      if sw~snmpModule = .nil then -
        return "% SNMP module not loaded (require SwitchSnmp.cls, registerSnmp)"
      return sw~snmpModule~showSnmp(sw)
    end
    when pat = "show running-config" then return sw~runningConfig
    when pat = "show startup-config" then return sw~startupConfigText
    when pat = "show logging" | pat = "show logging buffered" then -
      return sw~showLogging
    when pat = "show ip route vrf *" then return sw~showIpRouteVrf(toks[5])
    when pat = "ping vrf * *" then return sw~pingVrf(toks[3], toks[4])
    when pat = "show ip igmp snooping groups" then return sw~showIgmpGroups
    when pat = "show ip mroute" then return sw~showMroute
    when pat = "show policy-map interface *" then -
      return sw~showPolicyMapInterface(toks[4])
    when pat = "show mls qos" then return sw~showMlsQos
    when pat = "show inventory" then return sw~showInventory
    when pat = "show sessions" then return sw~showSessions
    when pat = "show line" then do
      o = ""
      do r over sw~vtyRanges~allIndexes~sort
        e = sw~vtyRanges[r]
        o = o || "0a"x || "line vty" r "exec-timeout" e["execTimeout"] -
          "transport input" sw~effectiveTransport(r) -
          "login local" e["loginLocal"] "access-class" e["accessClass"]
      end
      return o~strip("L","0a"x)
    end
    when pat = "show ip route" then return sw~showIpRoute
    when pat = "show ip interface brief" then return sw~showIpInterfaceBrief
    when pat = "show clock" then return sw~showClock
    when pat = "show arp" | pat = "show ip arp" then return sw~showArp
    when pat = "show spanning-tree blockedports" then -
      return sw~showBlockedPorts
    when pat = "show ip dhcp snooping" then return sw~showDhcpSnooping
    when pat = "show ip arp inspection" then return sw~showDai
    when pat = "show monitor" then return sw~showSpan
    when pat = "show ip cef" then return sw~showCef
    when pat = "show standby brief" | pat = "show standby" then -
      return sw~showStandby
    when pat = "show redundancy" then return sw~showRedundancy
    when pat = "show switch" | pat = "show switch stack-ports" then -
      return sw~showSwitchStack
    when pat = "show power inline" then return sw~showPowerInline
    when pat = "show env all" then return sw~showEnv
    when pat = "show processes cpu" | pat = "show processes cpu sorted" then -
      return sw~showProcessesCpu
    when pat = "dir flash:" then return sw~showFlash
    when pat = "show boot" then return sw~showBoot
    when pat = "show archive config differences" then -
      return sw~archiveDifferences
    when pat = "show cable-diagnostics tdr interface *" then -
      return sw~tdrTest(toks[5])
    when pat = "show debugging" then do
      if sw~debugAll then return "debug all is on (CPU pegged; CLI lag 5 ticks/command)"
      return "No debugging is enabled"
    end
    when pat = "show vlan database" then do
      o = "vlan.dat (separate from running-config):"
      if sw~vlanDat~items = 0 then return o "empty"
      do v over sw~vlanDat~allIndexes~sort
        o = o || "0a"x || "vlan" v "name" sw~vlanDat[v]
        if sw~vlanDatOnly~hasIndex(v) then o = o " (vlan.dat only)"
      end
      return o
    end
    when pat = "show version" then return sw~showVersionText
    when pat = "show vlan brief" then do
      o = "VLAN Name                             Status    Ports"
      do v over sw~vlans~allIndexes~sort
        ports = ""
        do f over sw~ifaces
          if sw~effectiveMode(f) = "access", f["vlan"] = v then ports = ports f["short"]
        end
        o = o || "0a"x || v~left(5) sw~vlans[v]~left(32) "active   " ports~strip
      end
      return o
    end
    when pat = "show interfaces status" then do
      o = "Port      Name               Status       Vlan       Duplex  Speed Type"
      do f over sw~ifaces
        st = sw~linkStateFor(f)
        vl = f["vlan"]; if sw~effectiveMode(f) = "trunk" then vl = "trunk"
        o = o || "0a"x || f["short"]~left(10) f["desc"]~left(19) st~left(13) -
          (""vl)~left(11) sw~effectiveDuplex(f)~left(8) "1000  emulator"
      end
      return o
    end
    when pat = "show mac address-table" then do
      o = "          Mac Address Table" || "0a"x || "Vlan    Mac Address       Type        Ports"
      do m over sw~macs~allIndexes~sort
        e = sw~macs[m]; ty = "DYNAMIC"; if e["static"] then ty = "STATIC"
        o = o || "0a"x || e["vlan"]~left(8) sw~formatMac(e["mac"])~left(18) ty~left(12) e["port"]
      end
      return o
    end
    when pat = "show access-lists" then do
      o = ""
      do name over sw~acls~allIndexes~sort
        acl = sw~acls[name]
        o = o || acl["kind"] "IP access list" name || "0a"x
        do r over acl["rules"]
          o = o || "    "r["seq"] r["text"] "("r["hits"]" matches)" || "0a"x
        end
        o = o || "    implicit deny ("acl["implicit"]" matches)" || "0a"x
      end
      return o~strip("T","0a"x)
    end
    otherwise return "% Invalid input detected at '^' marker."
  end


::class NetworkConnection public
/* Every link a frame crosses: access port, trunk to vnet segment,
   SVI, peer link. Faults are injected here, deterministic, seeded,
   journalled via CLI, frozen with the switch. */
::method init
  expose name kind faults frames dropped rng bcastWindow bcastCount lastTick collisions inFrames outFrames errors lastFlapTick
  use arg name, kind
  faults = .directory~new; frames = 0; dropped = 0
  rng = 123456789; bcastWindow = -1; bcastCount = 0; lastTick = -1; collisions = 0
  inFrames = 0; outFrames = 0; errors = 0; lastFlapTick = -1
::method name; expose name; return name
::method "name="; expose name; use arg name
::method kind; expose kind; return kind
::method frames; expose frames; return frames
::method dropped; expose dropped; return dropped
::method inFrames; expose inFrames; return inFrames
::method outFrames; expose outFrames; return outFrames
::method errors; expose errors; return errors
::method collisions; expose collisions; return collisions
::method rngState; expose rng; return rng
::method lastFlapTick; expose lastFlapTick; return lastFlapTick
::method noteFlap; expose lastFlapTick; use arg t; lastFlapTick = t
::method faultTypes class
  return .array~of("link-down","link-flap","loss","loss-every","latency", -
    "corruption","corrupt-every","duplex-mismatch","mtu","storm-control", -
    "wrong-vlan","mac-spoof","stp-blocking","cable-break")
::method injectFault
  expose faults rng name lastFlapTick
  use arg type, params, atTick
  type = type~lower
  known = .false
  do t over .NetworkConnection~faultTypes; if t = type then known = .true; end
  if \known then return "% Unknown fault" type "on" name
  /* validate params by type, refuse bad by name */
  select
    when type = "loss" | type = "corruption" then do
      parse var params pct seed
      if \pct~datatype("W") | pct < 0 | pct > 100 then -
        return "% Invalid" type "percent" pct
      if seed \= "" then do
        if \seed~datatype("W") then return "% Invalid seed" seed
        rng = seed
      end
    end
    when type = "loss-every" | type = "corrupt-every" | type = "latency" | type = "mtu" | type = "storm-control" | type = "wrong-vlan" | type = "cable-break" then do
      if \params~word(1)~datatype("W") then return "% Invalid" type "parameter" params
    end
    when type = "link-flap" then do
      parse var params period down seed
      if \period~datatype("W") | \down~datatype("W") | down >= period then -
        return "% Invalid link-flap period/down" params
      if seed \= "" then rng = seed
    end
    when type = "mac-spoof" then do
      if params~word(1) = "" then return "% Invalid mac-spoof parameter"
    end
    otherwise nop
  end
  faults[type] = params
  if type = "link-down" | type = "link-flap" | type = "cable-break" then -
    if atTick~datatype("W") then lastFlapTick = atTick
  return "Fault" type "injected on" name params
::method clearFault
  expose faults name lastFlapTick; use arg type, atTick
  if atTick~datatype("W") then lastFlapTick = atTick
  if type = "" then do; faults = .directory~new; return "All faults cleared on" name; end
  type = type~lower
  if \faults~hasIndex(type) then return "% No fault" type "on" name
  faults~remove(type)
  return "Fault" type "cleared on" name
::method hasFault
  expose faults; use arg type
  return faults~hasIndex(type~lower)
::method physicalDown
  /* link-down and cable-break are both a dead physical link:
     frames drop in traverse() and STP/link state must agree */
  return self~hasFault("link-down") | self~hasFault("cable-break")
::method faultSummary
  expose faults
  if faults~items = 0 then return "none"
  o = ""
  do t over faults~allIndexes~sort; o = o t"("faults[t]")"; end
  return o~strip
::method nextRand
  expose rng; numeric digits 20
  rng = (rng * 1103515245 + 12345) // 2147483648
  return rng // 100
::method traverse
  /* returns PASS | DROP reason | DELAY ticks | RETAG vlan | SPOOF mac */
  expose faults frames dropped name bcastWindow bcastCount lastTick collisions inFrames outFrames errors lastFlapTick
  use arg dir, src, dst, vlan, size, tick, bypass
  frames = frames + 1
  if dir = "in" then inFrames = inFrames + 1
  if dir = "out" then outFrames = outFrames + 1
  if faults~hasIndex("link-down") then do
    dropped = dropped + 1; lastFlapTick = tick
    return "DROP fault-link-down" name
  end
  if faults~hasIndex("cable-break") then do
    dropped = dropped + 1; lastFlapTick = tick
    return "DROP fault-cable-break" name "distance" faults["cable-break"]~word(1) "m"
  end
  if faults~hasIndex("stp-blocking") then do
    dropped = dropped + 1; return "DROP fault-stp-blocking" name
  end
  if faults~hasIndex("link-flap") then do
    parse value faults["link-flap"] with period down .
    phase = frames // period
    if phase < down then do
      dropped = dropped + 1; lastFlapTick = tick
      return "DROP fault-link-flap" name "frame" frames
    end
  end
  if faults~hasIndex("mtu"), size > faults["mtu"]~word(1) then do
    dropped = dropped + 1
    return "DROP fault-mtu-blackhole" name "size" size "mtu" faults["mtu"]~word(1)
  end
  if faults~hasIndex("storm-control"), -
     dst = "FFFF.FFFF.FFFF" | dst = "FF:FF:FF:FF:FF:FF" then do
    window = tick % 100
    if window \= bcastWindow then do; bcastWindow = window; bcastCount = 0; end
    bcastCount = bcastCount + 1
    if bcastCount > faults["storm-control"]~word(1) then do
      dropped = dropped + 1
      return "DROP fault-storm-control" name "rate" faults["storm-control"]~word(1)
    end
  end
  if dir = "in", faults~hasIndex("duplex-mismatch") then do
    /* half-duplex end still transmitting for 2 ticks: frame arriving
       in that window collides. Tick advances 1 per injected frame. */
    if tick < lastTick + 2, lastTick > 0 then do
      collisions = collisions + 1; dropped = dropped + 1; errors = errors + 1
      return "DROP fault-duplex-collision" name "collisions" collisions
    end
  end
  if dir = "in" then lastTick = tick
  if faults~hasIndex("loss-every"), frames // faults["loss-every"]~word(1) = 0 then do
    dropped = dropped + 1; return "DROP fault-loss" name "frame" frames
  end
  if faults~hasIndex("loss"), self~nextRand < faults["loss"]~word(1) then do
    dropped = dropped + 1; return "DROP fault-loss" name "frame" frames
  end
  if faults~hasIndex("corrupt-every"), frames // faults["corrupt-every"]~word(1) = 0 then do
    dropped = dropped + 1; errors = errors + 1
    return "DROP fault-fcs-error" name "frame" frames
  end
  if faults~hasIndex("corruption"), self~nextRand < faults["corruption"]~word(1) then do
    dropped = dropped + 1; errors = errors + 1
    return "DROP fault-fcs-error" name "frame" frames
  end
  if dir = "in", bypass \= "bypass-latency", faults~hasIndex("latency") then -
    return "DELAY" faults["latency"]~word(1)
  if dir = "in", faults~hasIndex("wrong-vlan") then -
    return "RETAG" faults["wrong-vlan"]~word(1)
  if dir = "in", faults~hasIndex("mac-spoof") then -
    return "SPOOF" faults["mac-spoof"]~word(1)~upper
  return "PASS"
::method incDropped
  expose dropped; dropped = dropped + 1
::method noteCollision
  expose collisions dropped errors
  collisions = collisions + 1; dropped = dropped + 1; errors = errors + 1
::method serialise
  expose name kind faults frames dropped rng collisions bcastWindow bcastCount lastTick inFrames outFrames errors lastFlapTick
  o = "CONN" name kind frames dropped rng collisions bcastWindow bcastCount lastTick inFrames outFrames errors lastFlapTick
  do t over faults~allIndexes~sort; o = o "|" t "=" faults[t]; end
  return o
::method restore
  expose kind frames dropped rng collisions bcastWindow bcastCount lastTick faults inFrames outFrames errors lastFlapTick
  use arg rest
  parse var rest kind frames dropped rng collisions bcastWindow bcastCount lastTick inFrames outFrames errors lastFlapTick "|" faultStr
  inFrames = inFrames~strip; outFrames = outFrames~strip
  errors = errors~strip; lastFlapTick = lastFlapTick~strip
  if inFrames = "" then inFrames = 0
  if outFrames = "" then outFrames = 0
  if errors = "" then errors = 0
  if lastFlapTick = "" then lastFlapTick = -1
  kind = kind~strip; frames = frames~strip; dropped = dropped~strip
  rng = rng~strip; collisions = collisions~strip
  bcastWindow = bcastWindow~strip; bcastCount = bcastCount~strip
  lastTick = lastTick~strip
  faults = .directory~new
  do while faultStr \= ""
    parse var faultStr item "|" faultStr
    parse var item t "=" params
    if t \= "" then faults[t~strip] = params~strip
  end

::class VnetSegment public
::method init
  expose name members
  use arg name; members = .array~new
::method name; expose name; return name
::method join
  expose members; use arg sw, port
  members~append(.array~of(sw, port))
::method deliver
  expose members name
  use arg fromSw, fromPort, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload
  if size = .nil then size = 64
  if payload = .nil then payload = ""
  out = ""
  do m over members
    if m[1] == fromSw, m[2] = fromPort then iterate
    /* peer receives on its trunk port; suppress its journal for transit */
    was = m[1]~recording; m[1]~recording = .false
    m[1]~setDelivering(.true)
    d = m[1]~injectFrameNow(src, dst, m[2], vlan, proto, srcIp, dstIp, -
      dstPort, size, "", payload)
    m[1]~setDelivering(.false)
    m[1]~recording = was
    out = out m[1]~hostname":"d
  end
  return out~strip
::class CiscoStateStore public
::method init
  expose snaps
  snaps = .directory~new
::method snapshot
  expose snaps; use arg sw
  key = self~keyFor(sw~journal)
  snaps[key] = sw~freeze
  return key
::method keyFor
  use arg entries
  h = "seed"
  do e over entries; h = h "|" e; end
  /* reuse switch hash via temp */
  return .CiscoSwitch~new~hash(h) entries~items
::method replay
  /* entries: journal array. Returns "jumped N stepped M digest D switch" via array */
  expose snaps; use arg entries
  jumped = 0; sw = .nil
  do n = entries~items to 1 by -1
    prefix = entries~section(1, n)
    key = self~keyFor(prefix)
    if snaps~hasIndex(key) then do
      sw = .CiscoSwitch~thaw(snaps[key]); jumped = n; leave
    end
  end
  if sw = .nil then sw = .CiscoSwitch~new
  sess = .CiscoSession~new(sw)
  /* restore session mode by replaying mode-affecting CLI in prefix silently?
     journal CLI replay from jumped point needs mode; derive from prefix */
  do i = 1 to jumped
    e = entries[i]
    if e~left(4) = "CLI " then do
      sw~recording = .false
      /* only mode tracking: exec would duplicate config; use mode-only */
      cmd = e~substr(5)
      if cmd~left(1) = "[" then parse var cmd . "]" cmd
      self~trackMode(sess, cmd~strip)
      sw~recording = .true
    end
  end
  stepped = 0
  do i = jumped + 1 to entries~items
    e = entries[i]; stepped = stepped + 1
    if e~left(4) = "CLI " then do
      cmd = e~substr(5)
      if cmd~left(1) = "[" then parse var cmd . "]" cmd
      sess~exec(cmd~strip)
    end
    else if e = "TICK" then sw~advanceTick
    else if e~left(6) = "FRAME " then do
      parse var e . src dst port vlan proto sip dip dport size phex
      if phex = "" then pdata = ""; else pdata = phex~x2c
      sw~injectFrame(src,dst,port,vlan,proto,sip,dip,dport,size,pdata)
    end
  end
  return .array~of(jumped, stepped, sw~stateDigest, sw)
::method trackMode
  /* mode-only replay of a journal prefix: global commands typed in
     a submode change mode exactly as live dispatch does */
  use arg sess, line
  w = line~word(1)~lower; w2 = line~word(2)~lower
  select
    when w = "enable" then do; sess~mode = "enable"; sess~setPrivilege(15); end
    when w = "configure" then sess~mode = "config"
    when w = "interface" then do
      sess~mode = "config-if"
      if w2 = "vlan" then -
        sess~setCurIf(sess~switch~ensureSvi(line~word(3)))
      else if w2 \= "range" then -
        sess~setCurIf(sess~switch~ifaceByName(line~word(2)))
    end
    when w = "vlan", w2 = "database" then sess~mode = "config-vlandb"
    when w = "vlan" then do
      sess~mode = "config-vlan"; sess~setCurVlan(line~word(2))
    end
    when w = "line" then do
      sess~mode = "config-line"
      if w2 = "console" then sess~setCurLine("console")
      else sess~setCurLine(line~word(3)"-"line~word(4))
    end
    when w = "ip", w2 = "access-list" then do
      sess~mode = "config-acl"; sess~setCurAcl(line~word(4))
    end
    when w = "ip", w2 = "dhcp", line~word(3)~lower = "pool" then -
      sess~mode = "config-dhcp"
    when w = "end" then sess~mode = "enable"
    when w = "exit" then do
      if sess~mode = "config" then sess~mode = "enable"
      else if sess~mode = "enable" then sess~mode = "user"
      else sess~mode = "config"
    end
    otherwise nop
  end

::class SwitchPort public
/* Tom API port object: A~port(1) */
::method init
  expose sw number
  use arg sw, number
::method switch; expose sw; return sw
::method kind; return "switch-port"
::method displayName
  expose sw number; return sw~hostname "GigabitEthernet0/"number
::method platform; return "Cisco IOS emulator v2.7"
::method capabilities; return "Switch IGMP"
::method ipAddress; expose sw; return sw~sviIp
::method macAddress; return ""
::method variedOff; return .false
::method number; expose number; return number
::method name; expose number; return "GigabitEthernet0/"number
::method short; expose number; return "Gi0/"number
::method iface
  expose sw number
  return sw~ifaceByName("GigabitEthernet0/"number)
::method connection
  expose sw number
  return sw~connectionFor("GigabitEthernet0/"number)
::method connector
  expose sw number
  return sw~connectorFor("GigabitEthernet0/"number)
::method up
  f = self~iface; return f["up"] & \f["errDisabled"]
::method linkState
  expose sw
  return sw~linkStateFor(self~iface)
::method injectFault
  expose sw
  use arg type, params
  c = self~connector
  if c \= .nil then return c~injectFault(type, params)
  out = self~connection~injectFault(type, params)
  if out~left(1) \= "%" then do
    if type~lower = "link-down" | type~lower = "cable-break" then -
      sw~flushMacsOnPort(self~name)
    sw~controlSync("fault inject" type self~name)
  end
  return out
::method clearFault
  expose sw
  use arg type
  c = self~connector
  if c \= .nil then return c~clearFault(type)
  out = self~connection~clearFault(type)
  if out~left(1) \= "%" then sw~controlSync("fault clear" type self~name)
  return out
::method injectFrame
  expose sw number
  use arg src, dst, vlan, proto, srcIp, dstIp, dstPort, size
  if \vlan~datatype("W") then vlan = 0
  if proto = "" then proto = "ip"
  return sw~injectFrame(src, dst, "Gi0/"number, vlan, proto, srcIp, dstIp, dstPort, size)
::method string
  expose sw number
  return sw~hostname || ":GigabitEthernet0/"number

::class NetworkConnector public subclass NetworkConnection
/* Tom API:
     Bridge = .NetworkConnector~new
     Bridge~connect(A~port(1), B~port(22), .NetworkConnector~fibre)
   A connector is itself a NetworkConnection element: faults inject
   on it, frames traverse it, link state shows at both ends. */
::method fibre class; return "fibre"
::method copper class; return "copper"
::method dac class; return "dac"
::method serial class; return "serial"
::method wireless class; return "wireless"
::method properties class
  use arg medium
  select
    when medium = "fibre" then return self~propsOf("speed",10000,"mtu",9000,"latency",0,"maxLength","10000m")
    when medium = "copper" then return self~propsOf("speed",1000,"mtu",1500,"latency",1,"maxLength","100m")
    when medium = "dac" then return self~propsOf("speed",10000,"mtu",9000,"latency",0,"maxLength","5m")
    when medium = "serial" then return self~propsOf("speed",2,"mtu",1500,"latency",4,"maxLength","15m")
    when medium = "wireless" then return self~propsOf("speed",300,"mtu",1500,"latency",3,"maxLength","100m")
    otherwise return .nil
  end
::method propsOf class
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = arg(i+1); end
  return d
::method init
  expose medium endA endB props pending ctick peerHost peerPort stub
  use arg cname
  if arg(1) = "" then cname = "bridge"
  self~init:super(cname, "connector")
  medium = ""; endA = .nil; endB = .nil; props = .nil
  pending = .array~new; ctick = 0; peerHost = ""; peerPort = ""; stub = .false
  .NetworkConnector~allConnectors~append(self)
::method allConnectors class
  if .local["CISCO_CONNECTORS"] = .nil then .local["CISCO_CONNECTORS"] = .array~new
  return .local["CISCO_CONNECTORS"]
::method medium; expose medium; return medium
::method pendingCount; expose pending; return pending~items
::method properties
  expose props; return props
::method setName
  use arg newName; self~name = newName
::method ends
  expose endA endB; return .array~of(endA, endB)
::method attachEnd
  use arg end
  if end~kind = "endpoint" then return end~attachConnector(self)
  end~switch~registerConnector(end~name, self)
  return "attached" end~string
::method detachEnd
  use arg end
  if end = .nil then return "detached none"
  if end~kind = "endpoint" then return end~detachConnector(self)
  end~switch~unregisterConnector(end~name)
  return "detached" end~string
::method connect
  /* ends are SwitchPort or NetworkEndpoint (duck-typed, see ADAPTER.md) */
  expose medium endA endB props stub
  use arg portA, portB, mediumArg
  if endA \= .nil then return "% Connector already connected:" self~name
  if portA = .nil | portB = .nil then return "% Invalid port or endpoint"
  if \portA~hasMethod("connector") | \portB~hasMethod("connector") then -
    return "% Invalid port or endpoint: connector method required"
  if portA~connector \= .nil then -
    return "% Port already connected" portA~string
  if portB~connector \= .nil then -
    return "% Port already connected" portB~string
  if portA == portB then -
    return "% Cannot connect a port to itself" portA~string
  if portA~kind = "switch-port", portB~kind = "switch-port", -
     portA~switch == portB~switch, portA~number = portB~number then -
    return "% Cannot connect a port to itself" portA~string
  if portA~kind = "switch-port", \portA~up then -
    return "% Port is shutdown" portA~string
  if portB~kind = "switch-port", \portB~up then -
    return "% Port is shutdown" portB~string
  medium = mediumArg~lower
  props = .NetworkConnector~properties(medium)
  if props = .nil then return "% Unknown connector medium" mediumArg
  endA = portA; endB = portB; stub = .false
  self~attachEnd(portA); self~attachEnd(portB)
  self~notifySwitches("connect" self~name)
  note = ""
  if portA~kind = "endpoint", portA~variedOff then -
    note = note "link varied-off at" portA~name
  if portB~kind = "endpoint", portB~variedOff then -
    note = note "link varied-off at" portB~name
  return "Connected" portA~string "<-"medium"->" portB~string -
    "speed" props["speed"] "mtu" props["mtu"] "latency" props["latency"] || note
::method disconnect
  expose endA endB medium
  if endA = .nil then return "% Connector not connected:" self~name
  oldA = endA; oldB = endB
  self~detachEnd(endA); self~detachEnd(endB)
  endA = .nil; endB = .nil; medium = ""
  do e over .array~of(oldA, oldB)
    if e \= .nil, e~kind = "switch-port" then -
      e~switch~controlSync("disconnect" self~name)
  end
  return "Disconnected" self~name
::method notifySwitches
  expose endA endB; use arg reason
  do e over .array~of(endA, endB)
    if e \= .nil, e~kind = "switch-port" then do
      e~switch~logMsg("%LINK-3-UPDOWN: Interface" e~name reason)
      e~switch~controlSync(reason)
    end
  end
  return ""
::method injectFault
  use arg type, params, atTick
  out = self~injectFault:super(type, params, atTick)
  if out~left(1) \= "%" then do
    if type~lower = "link-down" | type~lower = "cable-break" then do
      do e over self~ends
        if e \= .nil, e~kind = "switch-port" then -
          e~switch~flushMacsOnPort(e~name)
      end
    end
    self~notifySwitches("fault inject" type self~name)
  end
  return out
::method clearFault
  use arg type, atTick
  out = self~clearFault:super(type, atTick)
  if out~left(1) \= "%" then self~notifySwitches("fault clear" type self~name)
  return out
::method peerOf
  expose endA endB; use arg sw, portName
  if endA \= .nil, endA~kind = "switch-port", -
     endA~switch == sw, endA~name = portName then return endB
  if endB \= .nil, endB~kind = "switch-port", -
     endB~switch == sw, endB~name = portName then return endA
  return .nil
::method peerOfEnd
  expose endA endB; use arg end
  if endA == end then return endB
  if endB == end then return endA
  return .nil
::method deliver
  use arg fromSw, fromPort, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload
  fromEnd = .nil
  ends = self~ends
  do e over ends
    if e \= .nil, e~kind = "switch-port", e~switch == fromSw, -
       e~name = fromPort then fromEnd = e
  end
  if fromEnd = .nil then return "DROP connector-no-peer" fromPort
  return self~deliverFromEnd(fromEnd, src, dst, vlan, proto, srcIp, dstIp, -
    dstPort, size, payload)
::method deliverFromEnd
  expose props pending ctick stub
  use arg fromEnd, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload
  if stub then return "DROP connector-peer-missing reconnect-required"
  peer = self~peerOfEnd(fromEnd)
  if peer = .nil then return "DROP connector-no-peer" fromEnd~string
  if fromEnd~kind = "endpoint", fromEnd~variedOff then -
    return "DROP endpoint-varied-off" fromEnd~name
  if peer~kind = "endpoint", peer~variedOff then -
    return "DROP endpoint-varied-off" peer~name
  if \size~datatype("W") then size = 64
  if size > props["mtu"] then do
    self~incDropped
    return "DROP connector-mtu" self~name "size" size "mtu" props["mtu"]
  end
  verdict = self~traverse("connector", src, dst, vlan, size, ctick)
  parse var verdict action rest
  if action = "DROP" then return "DROP" rest
  if action = "RETAG" then parse var rest vlan
  if action = "SPOOF" then parse var rest src
  latency = props["latency"]
  if action = "DELAY" then latency = latency + rest~word(1)
  if latency > 0 then do
    pending~append(.array~of(ctick + latency, peer, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload))
    return "DELAYED" self~name "latency" latency "ticks"
  end
  return self~deliverNow(peer, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload)
::method deliverNow
  use arg peer, src, dst, vlan, proto, srcIp, dstIp, dstPort, size, payload
  if peer~kind = "endpoint" then do
    frame = .directory~new
    frame["srcMac"] = src~upper; frame["dstMac"] = dst~upper
    frame["vlan"] = vlan; frame["proto"] = proto
    frame["srcIp"] = srcIp; frame["dstIp"] = dstIp
    frame["dstPort"] = dstPort; frame["size"] = size
    frame["payload"] = payload
    return peer~name":"peer~receiveFrame(frame)
  end
  psw = peer~switch
  was = psw~recording; psw~recording = .false
  psw~setDelivering(.true)
  d = psw~injectFrameNow(src, dst, peer~name, vlan, proto, srcIp, dstIp, dstPort, size, "", payload)
  psw~setDelivering(.false)
  psw~recording = was
  return psw~hostname":"d
::method advanceTick
  expose pending ctick
  ctick = ctick + 1
  out = ""; keep = .array~new; due = .array~new
  do item over pending
    if item[1] <= ctick then due~append(item)
    else keep~append(item)
  end
  pending = keep
  do item over due
    out = out self~deliverNow(item[2],item[3],item[4],item[5],item[6],item[7],item[8],item[9],item[10],item[11])
  end
  return out~strip
::method freezeLine
  expose medium endA endB stub peerHost peerPort
  use arg sw, localPort
  if stub then -
    return "CONNECTOR" self~name medium localPort peerHost peerPort self~serialise
  peer = self~peerOf(sw, localPort)
  if peer = .nil then -
    return "CONNECTOR" self~name medium localPort "none" "none" self~serialise
  if peer~kind = "endpoint" then -
    return "CONNECTOR" self~name medium localPort peer~name peer~name self~serialise
  return "CONNECTOR" self~name medium localPort peer~switch~hostname peer~name self~serialise
::method restoreStub
  expose medium endA endB props stub peerHost peerPort
  use arg cname, mediumArg, sw, localPort, peerHostArg, peerPortArg, rest
  self~setName(cname)
  medium = mediumArg; peerHost = peerHostArg; peerPort = peerPortArg
  props = .NetworkConnector~properties(medium)
  stub = .true
  parse var localPort "GigabitEthernet0/" num
  endA = sw~port(num); endB = .nil
  /* rest is serialise output: CONN name kind frames... */
  parse var rest . . connRest
  self~restore(connRest)
::method reconnect
  /* complete a thawed stub with the real peer port */
  expose endA endB stub peerPort
  use arg peer
  if \stub then return "% Connector already connected:" self~name
  if peer~connector \= .nil then return "% Port already connected" peer~string
  if peer~name \= peerPort then -
    return "% Peer port mismatch expected" peerPort "got" peer~name
  endB = peer; stub = .false
  self~attachEnd(peer)
  self~notifySwitches("reconnect" self~name)
  return "Reconnected" self~name "to" peer~string

/* ManagementHost: admin station on the management LAN. ARP
   resolution is seeded/deterministic: with a duplicate SVI IP,
   successive resolves flap between claimant MACs and sessions
   land on the wrong box. A static ARP entry pins it (wrongly)
   until no arp; clear ip arp drops only dynamic entries. */
::class ManagementHost public
::method init
  expose name attachedSwitch arpCache rngState flapLog
  use arg name, seed
  if arg(1,"O") then name = "admin"
  if arg(2,"O") then seed = 1
  attachedSwitch = .nil; arpCache = .directory~new
  rngState = seed; flapLog = .array~new
::method name; expose name; return name
::method attach
  expose attachedSwitch; use arg sw
  attachedSwitch = sw
  return name "attached to" sw~hostname sw~managementMac
::method attachedSwitch; expose attachedSwitch; return attachedSwitch
::method arpCache; expose arpCache; return arpCache
::method flapLog; expose flapLog; return flapLog
::method nextRand
  expose rngState; numeric digits 20
  rngState = (rngState * 1103515245 + 12345) // 2147483648
  return rngState
::method claimants
  expose attachedSwitch; use arg ip
  out = .array~new
  if attachedSwitch = .nil then return out
  do sw over attachedSwitch~reachableSwitches
    if sw~managementIp = ip then out~append(sw)
  end
  return out
::method resolve
  /* returns claimant switch or .nil; static ARP pins by MAC,
     dynamic re-ARPs each time (cache aged out between sessions
     in this model) so duplicates flap seeded */
  expose arpCache flapLog; numeric digits 20; use arg ip
  claims = self~claimants(ip)
  if claims~items = 0 then return .nil
  if arpCache~hasIndex(ip), arpCache[ip]["type"] = "static" then do
    do sw over claims
      if sw~managementMac = arpCache[ip]["mac"] then return sw
    end
    return .nil /* pinned MAC unreachable: blackhole, named by caller */
  end
  pick = claims[(self~nextRand // claims~items) + 1]
  if arpCache~hasIndex(ip), arpCache[ip]["mac"] \= pick~managementMac then -
    flapLog~append("ARP flap" ip arpCache[ip]["mac"] "->" pick~managementMac)
  arpCache[ip] = .directory~new
  arpCache[ip]["mac"] = pick~managementMac
  arpCache[ip]["type"] = "dynamic"
  return pick
::method connect
  expose arpCache; use arg ip, proto, username, password
  if arg(3,"O") then username = ""
  if arg(4,"O") then password = ""
  sw = self~resolve(ip)
  if sw = .nil then do
    if arpCache~hasIndex(ip), arpCache[ip]["type"] = "static" then -
      return "% Connection refused: static ARP pins" ip "to unreachable MAC" -
        arpCache[ip]["mac"] "(no arp to clear it); Connection refused"
    return "% Connection refused: no route to management IP" ip -
      "(no claimant reachable); Connection refused"
  end
  sess = sw~connectRemote(proto, username, password, "10.0.0.99")
  return sess
::method addStaticArp
  expose arpCache; use arg ip, mac
  arpCache[ip] = .directory~new
  arpCache[ip]["mac"] = mac~upper; arpCache[ip]["type"] = "static"
  return "static arp" ip mac~upper
::method removeArp
  expose arpCache; use arg ip
  if \arpCache~hasIndex(ip) then return "% No ARP entry for" ip
  wasStatic = arpCache[ip]["type"] = "static"
  arpCache~remove(ip)
  if wasStatic then return "static arp" ip "removed (no arp)"
  return "arp" ip "removed"
::method clearArp
  expose arpCache
  kept = .directory~new; n = 0
  do ip over arpCache~allIndexes
    if arpCache[ip]["type"] = "static" then kept[ip] = arpCache[ip]
    else n = n + 1
  end
  arpCache = kept
  return "ARP cache cleared ("n "dynamic entries; static retained)"
::method showArp
  expose arpCache flapLog
  o = "Internet Address      Physical Address      Type"
  do ip over arpCache~allIndexes~sort
    o = o || "0a"x || ip~left(22) arpCache[ip]["mac"]~left(22) arpCache[ip]["type"]
  end
  if arpCache~items = 0 then o = o || "0a"x || "% ARP cache empty"
  do f over flapLog; o = o || "0a"x || f; end
  return o

/* ConsoleCable: physical console lead, admin/endpoint to switch
   console port. Works when network/VTY is locked out or the
   management IP is duplicated: it is not on the network at all.
   One console session only; baud must match line console speed
   or output is garbage, named. */
::class ConsoleCable public
::method init
  expose adminName sw baud sess connected format
  use arg admin, baud
  if arg(1,"O") then admin = "admin"
  if arg(2,"O") then baud = 9600
  if admin~class = .String then adminName = admin
  else adminName = admin~name
  sw = .nil; sess = .nil; connected = .false; format = "8N1/none"
::method adminName; expose adminName; return adminName
::method baud; expose baud; return baud
::method setBaud; expose baud; use arg baud
::method format; expose format; return format
::method setFormat; expose format; use arg format
::method mismatch
  expose sw baud format
  if sw = .nil then return ""
  if format \= sw~consoleFormat then -
    return "% Console format mismatch: cable" format "vs line console" -
      sw~consoleFormat "(8N1/flow-control must match); output garbled"
  if baud \= sw~consoleBaud then -
    return "% Console baud mismatch: cable" baud "vs line console speed" -
      sw~consoleBaud "; output garbled (huntBaud or set cable baud)"
  return ""
::method connected; expose connected; return connected
::method switch; expose sw; return sw
::method session; expose sess; return sess
::method connect
  expose sw sess connected baud adminName; use arg target, baudArg
  if arg(2,"E") then baud = baudArg
  out = target~attachConsoleCable(self)
  if out~left(1) = "%" then return out
  sw = target; connected = .true
  sess = .CiscoSession~new(sw)
  sess~setLineName("console"); sess~setProtocol("console")
  sess~setUsername(adminName)
  banner = sess~beginCli(.false)
  if self~mismatch \= "" then -
    return self~garble("Console connected to" sw~hostname) || "0a"x || self~mismatch
  out = "Console connected to" sw~hostname sw~managementMac -
    "at" baud "baud"
  if banner \= "" then out = out || "0a"x || banner
  return out
::method garble
  /* deterministic garbage for a given baud/format mismatch */
  expose baud format; numeric digits 20
  use arg text
  glyphs = "�#%@&*+=~^"
  seed = baud
  do i = 1 to format~length; seed = seed + format~substr(i,1)~c2d; end
  out = ""
  do i = 1 to text~length
    c = text~substr(i,1)
    if c = " " then out = out " "
    else do
      seed = (seed * 1103515245 + 12345) // 2147483648
      out = out glyphs~substr((seed // glyphs~length) + 1, 1)
    end
  end
  return out
::method huntBaud
  /* cycle terminal baud, Enter at each, prompt resolves on match */
  expose sw baud sess connected format
  if \connected then return "% Console cable disconnected (connect first)"
  if format \= sw~consoleFormat then -
    return "% Baud hunt failed:" self~mismatch
  out = .array~new
  do candidate over .array~of(9600,115200,38400,57600,19200)
    baud = candidate
    if candidate = sw~consoleBaud then do
      out~append("baud" candidate "Enter ->" sess~prompt -
        "(prompt readable; console speed" candidate")")
      out~append("Baud hunt resolved at" candidate)
      return out~makeString("L")
    end
    out~append("baud" candidate "Enter ->" self~garble(sess~prompt))
  end
  return out~makeString("L") || "0a"x || -
    "% Baud hunt failed: no prompt at 9600/115200/38400/57600/19200"
::method exec
  expose sw sess connected baud
  use arg line
  if \connected then return "% Console cable disconnected (connect first)"
  if self~mismatch \= "" then -
    return self~garble(sess~prompt line) || "0a"x || self~mismatch -
      || "0a"x || "% command not executed"
  return sess~exec(line)
::method cli
  expose sw sess connected baud
  use arg lines
  outs = .array~new
  if \connected then do
    outs~append("% Console cable disconnected (connect first)")
    return outs
  end
  if self~mismatch \= "" then do
    outs~append(self~garble(sw~hostname">"))
    outs~append(self~mismatch)
    return outs
  end
  do line over lines
    if sess~loginStage = "password" then outs~append("Password: ********")
    else outs~append(sess~prompt line)
    out = sess~exec(line)
    if out \= "" then outs~append(out)
    if sess~disconnected then leave
  end
  return outs
::method sendBreak
  expose sw connected
  if \connected then return "% Console cable disconnected (connect first)"
  if sw~bootloop then -
    return "% Break ignored: bit 8 set in" sw~configRegister -
      "(break disabled); bootloop cannot be interrupted"
  if sw~rommon then return "Break received: already in ROMMON"
  if sw~breakDisabled then -
    return "% Break ignored: bit 8 set in" sw~configRegister "(break disabled)"
  return sw~enterRommon
::method disconnect
  expose sw sess connected
  if \connected then return "% Console cable already disconnected"
  sw~detachConsoleCable(self)
  if sess \= .nil then sess~disconnectSession
  connected = .false
  return "Console cable disconnected from" sw~hostname -
    "(console port free)"

::requires "Pcap.cls"
