/* CagePsSystem.cls -- what a person asks a Windows machine of a network, beside WinNet: its open ports, its DNS server, the variables of the
 * environment as a drive, what was typed, where a program stands, and a restart.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * Env: and the table of Get-History were read from PowerShell 7.4.6; what only Windows has is general knowledge.
 */
::requires "PsShell.cls"
::requires "CagePsTasks.cls"

::class CagePsSystem public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method init
  expose machine
  use strict arg machine
::method cmdlets
  expose t
  if \var("T") then do
    t = .directory~new; t["get-nettcpconnection"] = "localaddress localport remoteaddress remoteport state"; t["get-dnsclientserveraddress"] = "interfacealias addressfamily interfaceindex"
    t["set-dnsclientserveraddress"] = "interfacealias interfaceindex serveraddresses resetserveraddresses!"; t["get-history"] = "id count"; t["restart-computer"] = "force! computername wait! credential timeout delay protocol"
  end
  return t
::method positionals; t = .directory~new; t["get-nettcpconnection"] = 2; t["get-dnsclientserveraddress"] = 1; t["set-dnsclientserveraddress"] = 1; t["get-history"] = 2; t["restart-computer"] = 1; return t
::method yields; use strict arg low; return .true          /* a module of a domain that has the same comes first */
::method text; return .nil
::method natives; return "where"
::method run
  expose machine
  use strict arg shell, low, b
  n = b["named"]; host = machine~host; out = .array~new
  select
    when low == "get-nettcpconnection" then do
      /* who listens; connections that are open for the length of a command are never seen */
      state = ""; if n~hasIndex("state") then state = shell~str(n["state"])~lower; port = ""; if n~hasIndex("localport") then port = shell~str(n["localport"])
      if n~hasIndex("localaddress") | n~hasIndex("remoteaddress") | n~hasIndex("remoteport") | b["pos"]~items > 0 then shell~nm("Get-NetTCPConnection by an address or a remote port")
      if state == "" | state == "listen" then do p over host~listeners~allIndexes~sortWith(.NumericComparator~new)
        if port \== "" then if p \= port then iterate
        o = .PsObj~new("tcpconnection"); o~set("LocalAddress", "0.0.0.0"); o~set("LocalPort", .PsN~new(p + 0)); o~set("RemoteAddress", "0.0.0.0"); o~set("RemotePort", .PsN~new(0)); o~set("State", "Listen"); out~append(o)
      end
      if out~items = 0, port \== "" then shell~cmdErr(b, "No MSFT_NetTCPConnection objects found with property 'LocalPort' equal to '" || port || "'.  Verify the value of the property and retry.")
      else if out~items = 0 then shell~cmdErr(b, "No matching MSFT_NetTCPConnection objects found by CIM query for instances of the ROOT/StandardCimv2/MSFT_NetTCPConnection class on the  CIM server. Verify query parameters and retry.")
      if out~items > 0 then do; out[1]~set("_first", .PsTrue); out[out~items]~set("_last", .PsTrue); end
      return out
    end
    when low == "get-dnsclientserveraddress" | low == "set-dnsclientserveraddress" then do
      if n~hasIndex("interfaceindex") then shell~nm(b["name"] "-InterfaceIndex"); alias = shell~p(b, "interfacealias", 1)
      if alias == .nil, low~left(1) == "s" then shell~nm("asking at the keyboard for -InterfaceAlias")
      if alias \== .nil then if \shell~str(alias)~caselessEquals("Ethernet"), shell~str(alias) \== "*" then do; shell~cmdErr(b, "No MSFT_DNSClientServerAddress objects found with property 'InterfaceAlias' equal to '" || shell~str(alias) || "'.  Verify the value of the property and retry."); return out; end
      if low~left(1) == "s" then do
        if \shell~mayChange("registry", "HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces") then do; shell~cmdErr(b, "Access to a CIM resource was not available to the client."); return out; end
        if shell~has(b, "resetserveraddresses") then do; host~setDnsServer(""); return out; end
        if \n~hasIndex("serveraddresses") then shell~nm("asking at the keyboard for -ServerAddresses"); list = shell~enum(n["serveraddresses"]); if list~items > 1 then shell~nm("a second DNS server (the card of this machine asks one)")
        ip = shell~str(list[1]); p = ip~makeArray("."); good = p~items = 4; do x over p; if x == "" | x~verify("0123456789") > 0 then good = .false; else if x > 255 then good = .false; end; if \good then shell~perr(b["name"] || ": One or more of the server addresses are not valid IP addresses.")
        host~setDnsServer(ip); return out
      end
      o = .PsObj~new("custom"); o~set("InterfaceAlias", "Ethernet"); o~set("AddressFamily", "IPv4"); a = .array~new; if host~dnsServer \== .nil, host~dnsServer \== "" then a~append(host~dnsServer); o~set("ServerAddresses", a); out~append(o); return out
    end
    when low == "get-history" then do
      list = .array~new; do l over host~shellJournal; list~append(l~substr(l~pos("] ") + 2)); end
      do k = 1 to list~items - 1; o = .PsObj~new("historyinfo"); o~set("Id", .PsN~new(k)); o~set("CommandLine", list[k]); out~append(o); end          /* the line that asks is not in it yet */
      id = shell~p(b, "id", 1); if id \== .nil then do; id = shell~str(id); if \id~datatype("W") then shell~nm("Get-History -Id with more than one number"); if id < 1 | id > out~items then do; shell~cmdErr(b, "Cannot locate the history for Id" id || "."); return .array~new; end; out = .array~of(out[id]); end
      if n~hasIndex("count") then do; c = shell~str(n["count"]); if c < out~items then out = out~section(out~items - c + 1); end
      if out~items > 0 then do; out[1]~set("_first", .PsTrue); out[out~items]~set("_last", .PsTrue); end; return out
    end
    when low == "restart-computer" then do
      if n~hasIndex("computername") | b["pos"]~items > 0 then shell~nm("Restart-Computer for another machine (Invoke-Command, or Enter-PSSession, and Restart-Computer there)")
      do s over machine~world~services~allItems; type = shell~str(s~get("StartType")); if type == "Automatic" then status = "Running"; else if type == "Disabled" then status = "Stopped"; else iterate
        if shell~str(s~get("Status")) == status then iterate; s~set("Status", status); machine~world~net~serviceChanged(shell~str(s~get("Name")), status); end
      .CageTasks~started(machine); machine~restarted = .true; return out
    end
  end
  return out
::method runNative
  expose machine
  use strict arg shell, exe, words
  if words~items = 0 | words~makeString("L", " ")~verify("/*?:$", "M") > 0 then shell~nm("where.exe" words~makeString("L", " "))
  out = .array~new; st = 1; pc = machine~world
  do w over words
    f = shell~findInPath(w~lower); s = w~lower; if s~right(4) == ".exe" then s = s~left(s~length - 4)
    if f == "" then select
      when wordpos(s, "git python node npm") > 0 then nop
      when s == "powershell" then f = "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe"
      when s == "pwsh" then if pc~dialect \== "ps51" then f = "C:\Program Files\PowerShell\7\pwsh.exe"
      when s == "ssh" then f = "C:\Windows\System32\OpenSSH\ssh.exe"
      when s == "explorer" then f = "C:\Windows\explorer.exe"
      when s == "winget" then shell~nm("where.exe winget")
      when wordpos(s, shell~knownPrograms) > 0 then f = "C:\Windows\System32\" || s || ".exe"
      otherwise nop
    end
    if f == "" then out~append("INFO: Could not find files for the given pattern(s)."); else do; out~append(f); st = 0; end
  end
  shell~exitOf(st); return out
::method display
  use strict arg shell, obj
  nl = "0a"x; first = psTruthy(obj~get("_first")); last = psTruthy(obj~get("_last")); s = ""
  select
    when obj~type == "tcpconnection" then do
      if first then s = nl || "LocalAddress"~left(35) "LocalPort" "RemoteAddress"~left(35) "RemotePort" "State"~left(11) "AppliedSetting" || nl || copies("-", 12)~left(35) "---------" copies("-", 13)~left(35) "----------" "-----"~left(11) "--------------" || nl
      s = s || obj~get("LocalAddress")~left(35) shell~str(obj~get("LocalPort"))~left(9) obj~get("RemoteAddress")~left(35) shell~str(obj~get("RemotePort"))~left(10) obj~get("State") || nl
    end
    when obj~type == "historyinfo" then do
      if first then s = nl || "  Id     Duration CommandLine" || nl || "  --     -------- -----------" || nl
      s = s || shell~str(obj~get("Id"))~right(4) "       0.000" obj~get("CommandLine") || nl; last = .false
    end
    when obj~type == "envvar" then do
      if first then s = nl || "Name                           Value" || nl || "----                           -----" || nl; s = s || obj~get("Name")~left(max(30, obj~get("Name")~length)) obj~get("Value") || nl
    end
    otherwise return .nil
  end
  if last then s = s || nl; return s

/* the drive Env: */
::method drives; return "env"
::method driveCmd
  expose machine
  use strict arg shell, low, b
  env = machine~world~env; out = .array~new; paths = shell~enum(shell~p(b, "path", 1))
  do p over paths
    given = shell~str(p); parse var given ":" name; name = name~strip("L", "\")~strip("L", "/"); wild = name == "" | name~verify("*?", "M") > 0; hits = .array~new
    do k over env~allIndexes~sortWith(.CaselessComparator~new); if name == "" then hits~append(k); else if wild then do; if psTruthy(shell~binop("like", k~lower, name~lower, .false)) then hits~append(k); end; else if k~caselessEquals(name) then hits~append(k); end
    if low == "test-path" then do; out~append(psB(name == "" | hits~items > 0)); iterate; end
    if hits~items = 0, \wild then do; if low == "get-childitem" then shell~cmdErr(b, "Cannot find path '" || name || "' because it does not exist."); else shell~cmdErr(b, "Cannot find path 'Env:\" || name || "' because it does not exist."); iterate; end
    if low == "get-item", name == "" then shell~nm("Get-Item Env:")
    do k over hits
      if low == "remove-item" then do; env~remove(k); iterate; end
      o = .PsObj~new("envvar"); o~set("Name", k); o~set("Key", k); o~set("Value", env[k]); out~append(o)
    end
  end
  if low == "get-childitem" | low == "get-item", out~items > 0 then do; out[1]~set("_first", .PsTrue); out[out~items]~set("_last", .PsTrue); end
  return out
