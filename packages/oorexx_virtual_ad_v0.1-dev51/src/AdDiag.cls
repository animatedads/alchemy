/* AdDiag.cls - what an administrator types when something is wrong: repadmin,
   dcdiag, nltest, klist, w32tm, whoami /groups, and the replication cmdlets.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.

   Each answer is fetched from the controllers over the virtual network, at the
   moment it is asked for. A controller that cannot be reached is missing from
   the answer, as it would be. The shapes follow Microsoft's examples; blank
   columns may differ. Add this module BEFORE AdCmdlets: that one says of the
   same names "not modelled". */
::options digits 20

::class AdDiag subclass AdCmdlets public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2027-01-01"
::method init
  expose list gaps
  use strict arg client
  self~init:super(client)
  list = .directory~new; gaps = .directory~new; who = "authtype credential"
  list["get-adforest"] = "identity current server"; gaps["get-adforest"] = who
  list["get-adreplicationfailure"] = "target scope server"; gaps["get-adreplicationfailure"] = who "enumerationserver filter"
  list["get-adreplicationpartnermetadata"] = "target scope server"; gaps["get-adreplicationpartnermetadata"] = who "enumerationserver filter partition partnertype"
  list["get-adreplicationattributemetadata"] = "object server properties showalllinkedvalues!"; gaps["get-adreplicationattributemetadata"] = who "filter includedeletedobjects!"
::method cmdlets
  expose list
  return list
::method unmodelled
  expose gaps
  use strict arg name
  if gaps~hasIndex(name~lower) then return gaps[name~lower]
  return ""
::method natives; return "repadmin dcdiag nltest klist w32tm whoami"
::method refuses; use strict arg name; return .false
::method family; return "adrep"
::method text
  use strict arg shell, o
  if o~type = "adrepforest" then return o~get("Name")
  if o~type = "adreplink" then return o~get("Partner")
  if o~type = "adrepattr" then return o~get("AttributeName")
  return .nil

/* ------------------------------------------------------------ asking */
/* "name ip" of each controller that DNS knows */
::method servers private
  out = self~client~discover; a = self~client~askRpc("READONES"); if a == .nil then return out
  a~delete(a~items); do r over a; if \out~hasItem(r) then out~append(r); end
  return out
::method nameOnly private
  use strict arg text
  parse upper var text name "."
  return name~strip("L", "\")
/* the controller that is meant when none is named: this machine if it is one,
   else the one it is working with */
::method home private
  me = self~client~computer~upper
  do s over self~servers; if s~word(1) = me then return me; end
  c = self~client~controller~word(1); if c <> "" then return c~upper
  all = self~servers; if all~items > 0 then return all[1]~word(1)
  return ""
::method ticketHex private
  s = self~client~session; if s == .nil then return "-"
  if s~ticket = "" then return "-"
  return c2x(s~ticket)
/* what one controller says of itself: a directory, or a Windows error number */
::method stateOf private
  use strict arg name
  a = self~client~askRpc("STATE" self~ticketHex, name); if a == .nil then return 1722
  if a[a~items] <> "END OK" then return 8453
  d = .directory~new; d["links"] = .array~new; d["holders"] = .array~new
  do row over a
    parse var row verb rest
    select
      when verb = "DC" then do; parse var rest n g s t u q rn re; d["name"] = n; d["guid"] = g; d["site"] = s; d["time"] = t; d["usn"] = u; d["quarantined"] = q; d["ridNext"] = rn; d["ridEnd"] = re; end
      when verb = "LINK" then do
        parse var rest p g s attempt success failures outcome first; l = .directory~new
        l["partner"] = p; l["guid"] = g; l["site"] = s; l["attempt"] = attempt; l["success"] = success; l["failures"] = failures; l["result"] = outcome; l["first"] = first; d["links"]~append(l)
      end
      when verb = "HOLDER" then d["holders"]~append(rest~makeArray(" "))
      otherwise nop
    end
  end
  return d
::method why class
  use strict arg code
  select
    when code = 0 then return "The operation completed successfully."
    when code = 1722 then return "The RPC server is unavailable."
    when code = 8453 then return "Replication access was denied."
    when code = 8456 then return "The source server is currently rejecting replication requests."
    otherwise return "error" code
  end
::method hex private; use strict arg code; return code "(0x" || d2x(code)~lower || ")"
::method when private
  use strict arg t
  if t = "-" then return "(never)"
  return .AdClock~iso(t)
::method done private
  use strict arg shell, lines, code = 0
  shell~exitOf(code); return lines
::method runNative
  use strict arg shell, exe, words
  select
    when exe = "repadmin" then return self~repadmin(shell, words)
    when exe = "dcdiag" then return self~dcdiag(shell, words)
    when exe = "nltest" then return self~nltest(shell, words)
    when exe = "w32tm" then do; out = .AdTime~new(self~client)~w32tm(shell, words); code = out[1]; out~delete(1); return self~done(shell, out, code); end
    when exe = "klist" then return self~klist(shell, words)
    when words~items = 1 then if words[1]~caselessEquals("/groups") then return self~groups(shell)
    otherwise nop
  end
  if words~items > 0 then shell~nm("whoami" words[1])
  return self~runNative:super(shell, exe, words)

/* ------------------------------------------------------------ repadmin */
::method repadmin private
  use strict arg shell, words
  if words~items = 0 then return self~done(shell, .array~of("Usage: repadmin <cmd> <args>. Here: /replsummary /showrepl /syncall /replicate /showobjmeta /queue /options /prp /rodcpwdrepl"), 1)
  cmd = words[1]~lower; plain = .array~new; flags = ""
  do i = 2 to words~items
    w = words[i]; if w~left(1) = "/" then flags = flags w; else plain~append(w)
  end
  flags = flags~strip
  select
    when cmd = "/replsummary" | cmd = "/replsum" then do
      do f over flags~lower~makeArray(" "); if f <> "", wordpos(f, "/bysrc /bydest /errorsonly") = 0 then shell~nm("repadmin /replsummary" f); end
      return self~summary(shell, flags~lower)
    end
    when cmd = "/showrepl" | cmd = "/showreps" then do
      do f over flags~lower~makeArray(" "); if f <> "", wordpos(f, "/errorsonly /verbose /all") = 0 then shell~nm("repadmin /showrepl" f); end
      return self~showrepl(shell, plain, flags~lower)
    end
    when cmd = "/syncall" then return self~syncall(shell, plain, flags)
    when cmd = "/replicate" then return self~replicate(shell, plain)
    when cmd = "/showobjmeta" | cmd = "/showmeta" then return self~objmeta(shell, plain, cmd)
    when cmd = "/options" then return self~dcOptions(shell, words)
    when cmd = "/prp" then return self~prp(shell, plain)
    when cmd = "/rodcpwdrepl" then return self~prepare(shell, plain)
    when cmd = "/queue" then return self~done(shell, .array~of("", "Queue contains 0 items."))
    when wordpos(cmd, "/kcc /bind /bridgeheads /istg /latency /showbackup /showconn /showutdvec /showsig /removelingeringobjects /showattr /showchanges /showvalue /failcache /viewlist /rehost /add /delete") > 0 then shell~nm("repadmin" cmd)
    otherwise return self~done(shell, .array~of("Invalid arguments."), 1)
  end
/* 05m:10s, 02h:05m:10s, 3d.02h:05m:10s */
::method delta private
  use strict arg s
  if s > 60 * 86400 then return ">60 days"
  out = right(s // 60, 2, 0)"s"; if s < 60 then return ":"out
  out = right(s // 3600 % 60, 2, 0)"m:"out; if s >= 3600 then out = right(s // 86400 % 3600, 2, 0)"h:"out
  if s >= 86400 then out = s % 86400"d."out
  return out
::method summary private
  use strict arg shell, flags
  all = self~servers; if all~items = 0 then return self~done(shell, .array~of("Repadmin can't connect to a ""home server"", because of the following error."), 1)
  start = self~client~time; out = .array~of("Replication Summary Start Time:" .AdClock~iso(start), "", "Beginning data collection for replication summary, this may take awhile:", "  "copies(".", all~items + 3), "")
  source = .directory~new; dest = .directory~new; lost = .array~new
  do s over all
    d = self~stateOf(s~word(1))
    if \d~isA(.directory) then do; lost~append(s~word(1) d); iterate; end
    do l over d["links"]
      gap = "-"; if l["success"] <> "-" then gap = d["time"] - l["success"]
      row = gap (l["result"] <> 0) l["result"]
      if \source~hasIndex(l["partner"]) then source[l["partner"]] = .array~new
      if \dest~hasIndex(d["name"]) then dest[d["name"]] = .array~new
      source[l["partner"]]~append(row); dest[d["name"]]~append(row)
    end
  end
  both = flags~pos("/bysrc") = 0 & flags~pos("/bydest") = 0
  if both | flags~pos("/bysrc") > 0 then self~table(out, "Source DSA", source, flags~pos("/errorsonly") > 0)
  if both | flags~pos("/bydest") > 0 then self~table(out, "Destination DSA", dest, flags~pos("/errorsonly") > 0)
  if lost~items > 0 then do
    out~append("Experienced the following operational errors trying to retrieve replication information:")
    do x over lost; code = x~word(2); if code = 1722 then code = 58; out~append(right(code, 12) "-" x~word(1) || "." || self~client~dnsName); end
  end
  return self~done(shell, out)
::method table private
  use strict arg out, title, rows, bad
  out~append(title~left(18) "largest delta    fails/total %%   error")
  do name over rows~allIndexes~sort
    n = rows[name]~items; fails = 0; most = 0; code = 0; never = .false
    do r over rows[name]
      parse var r gap f c; if gap = "-" then never = .true; else most = max(most, gap)
      fails = fails + f; if c <> 0 then code = c
    end
    if bad, fails = 0 then iterate
    t = self~delta(most); if never then t = "(unknown)"
    line = " "name~left(17) right(t, 13) right(fails, 4) "/" right(n, 3) right(format(100 * fails / n, , 0), 4)
    if code <> 0 then line = line " ("code")" self~class~why(code)
    out~append(line)
  end
  out~append("")
::method showrepl private
  use strict arg shell, plain, flags
  names = .array~new
  if plain~items = 0 then names~append(self~home)
  else if plain[1] = "*" then do s over self~servers; names~append(s~word(1)); end
  else names~append(self~nameOnly(plain[1]))
  out = .array~new; rc = 0
  do n over names
    if names~items > 1 then do; out~append(""); out~append("Repadmin: running command /showrepl against full DC" n"."self~client~dnsName); end
    d = self~stateOf(n)
    if \d~isA(.directory) then do; out~append("DsBindWithCred to" n "failed with status" self~hex(d)":"); out~append("    "self~class~why(d)); rc = d; iterate; end
    out~append(d["site"]"\"d["name"]); out~append("DSA Options:" self~optionsOf(n)); out~append("Site Options: (none)"); out~append("DSA object GUID:" d["guid"])
    if d["quarantined"] = 1 then out~append("DSA Options: DISABLE_INBOUND_REPL DISABLE_OUTBOUND_REPL   (it was put back to an old copy: USN rollback)")
    out~append(""); out~append("==== INBOUND NEIGHBORS ======================================"); out~append(""); shown = 0
    do l over d["links"]
      if flags~pos("/errorsonly") > 0, l["result"] = 0 then iterate
      if shown = 0 then out~append(self~base); shown = shown + 1
      out~append("    "l["site"]"\"l["partner"] "via RPC"); out~append("        DSA object GUID:" l["guid"])
      if l["attempt"] = "-" then do; out~append("        Last attempt @ (never) was successful."); iterate; end
      if l["result"] = 0 then out~append("        Last attempt @" self~when(l["attempt"]) "was successful.")
      else do
        out~append("        Last attempt @" self~when(l["attempt"]) "failed, result" self~hex(l["result"])":"); out~append("            "self~class~why(l["result"]))
        out~append("        "l["failures"] "consecutive failure(s)."); out~append("        Last success @" self~when(l["success"])".")
      end
    end
  end
  return self~done(shell, out, rc)
/* /syncall [DC] with e (other sites too), P (push: the partners fetch), A, d, q */
::method syncall private
  use strict arg shell, plain, flags
  letters = flags~changestr("/", "")~space(0); if letters~verify("AdepPqj") > 0 then shell~nm("repadmin /syncall" flags)
  dc = self~home; if plain~items > 0 then dc = self~nameOnly(plain[1])
  d = self~stateOf(dc); if \d~isA(.directory) then return self~done(shell, .array~of("DsBindWithCred to" dc "failed with status" self~hex(d)":", "    "self~class~why(d)), d)
  out = .array~of("CALLBACK MESSAGE: Syncing partition:" self~base); bad = .array~new; n = 0; push = letters~pos("P") > 0
  do l over d["links"]
    if letters~pos("e") = 0, l["site"] <> d["site"] then iterate
    n = n + 1; from = l["partner"]; to = dc; if push then do; from = dc; to = l["partner"]; end
    out~append("CALLBACK MESSAGE: The following replication is in progress:"); out~append("    From:" from"."self~client~dnsName); out~append("    To  :" to"."self~client~dnsName)
    code = self~sync(to, from)
    if code <> 0 then do; if code = 1722 then bad~append("Error contacting server" from "(network error):" self~hex(code)":"); else bad~append("Error issuing replication:" self~hex(code)":"); bad~append("    "self~class~why(code)); bad~append("    From:" from); bad~append("    To  :" to); end
    else out~append("CALLBACK MESSAGE: The following replication completed successfully.")
  end
  if n = 0, d["links"]~items > 0 then out~append("CALLBACK MESSAGE: There is no partner in the site" d["site"]"; /e takes the other sites too.")
  out~append("CALLBACK MESSAGE: SyncAll Finished.")
  if bad~items = 0 then out~append("SyncAll terminated with no errors."); else do; out~append(""); out~append("SyncAll reported the following errors:"); out~appendAll(bad); end
  return self~done(shell, out, min(bad~items, 1))
::method sync private
  use strict arg to, from
  a = self~client~askRpc("SYNC" self~ticketHex from, to); if a == .nil then return 1722
  parse value a[1] with . yes code
  if yes = "OK" then return code
  if code = "ACCESS" then return 8453
  return 8452
::method replicate private
  use strict arg shell, plain
  if plain~items < 3 then return self~done(shell, .array~of("Invalid arguments. repadmin /replicate DESTINATION SOURCE """self~base""""), 1)
  if plain[3]~pos(" ") > 0, plain[3]~pos(",") = 0 then return self~done(shell, .array~of("Invalid arguments.", self~QUOTES), 1)
  if \plain[3]~caselessEquals(self~base) then shell~nm("another partition than" self~base)
  to = self~nameOnly(plain[1]); from = self~nameOnly(plain[2]); code = self~sync(to, from)
  if code = 0 then return self~done(shell, .array~of("Sync from" from"."self~client~dnsName "to" to"."self~client~dnsName "completed successfully."))
  text = self~class~why(code); if code = 8452 then text = "The naming context is in the process of being removed or is not replicated from the specified server."
  return self~done(shell, .array~of("DsReplicaSync() failed with status" self~hex(code)":", "    "text), code)
::method metaOf private
  use strict arg dc, dn
  a = self~client~askRpc("META" self~ticketHex c2x(dn), dc); if a == .nil then return 1722
  if a[a~items] = "END OK" then return a
  if a[a~items] = "END NO OBJECT" then return 8333
  return 8453
::method objmeta private
  use strict arg shell, plain, cmd
  dc = self~home; if plain~items = 2 then do; dc = self~nameOnly(plain[1]); dn = plain[2]; end
  else if plain~items = 1 then dn = plain[1]; else return self~done(shell, .array~of("Invalid arguments. repadmin" cmd "DC ""DN"""), 1)
  a = self~metaOf(dc, dn)
  if \a~isA(.array) then do; t = self~class~why(a); if a = 8333 then do; t = "Directory object not found."; if dn~pos(",") = 0, dn~pos("=") > 0 then t = t self~QUOTES; end; return self~done(shell, .array~of("DsReplicaGetInfo() failed with status" self~hex(a)":", "    "t), a); end
  rows = .array~new; links = .array~new
  do r over a; if r~word(1) = "ATTR" then rows~append(r); if r~word(1) = "LINKED" then links~append(r); end
  out = .array~of("", rows~items "entries.", " Loc.USN      Originating DSA  Org.Time/Date          Ver Attribute", " =======      ===============  =============          === =========")
  do r over rows; parse var r . name version when origin at; out~append(right(at, 8) right(origin, 20) " "self~when(when) right(version, 5) name); end
  out~append(links~items "entries."); out~append("Type      Attribute          Last Mod Time          Originating DSA   Loc.USN  Ver"); out~append("========  =========          =============          ===============   =======  ===")
  do r over links
    parse var r . sign name version when origin at hex
    out~append(sign~left(9) name~left(18) self~when(when) "  "origin~left(15) right(at, 8) right(version, 4)); out~append("    Distinguished Name:" x2c(hex))
  end
  return self~done(shell, out)

/* ------------------------------------------------------------ dcdiag */
::constant TESTS "connectivity advertising knowsofroleholders netlogons replications ridmanager locatorcheck fsmocheck"
::method dcdiag private
  use strict arg shell, words
  dc = ""; only = ""; every = .false; quiet = .false
  do w over words
    low = w~lower
    select
      when low~left(3) = "/s:" then dc = self~nameOnly(w~substr(4))
      when low~left(6) = "/test:" then do
        only = low~substr(7)
        if wordpos(only, self~TESTS) = 0 then do
          if wordpos(only, "checksdrefdom checksecurityerror crossrefvalidation cutoffservers dcpromo dns frsevent dfsrevent sysvolcheck intersite kccevent machineaccount ncsecdesc objectsreplicated outboundsecurechannels registerindns services systemlog topology verifyenterprisereferences verifyreferences verifyreplicas") > 0 then shell~nm("dcdiag" w)
          return self~done(shell, .array~of("Test not found. Please re-enter a valid test name."), 1)
        end
      end
      when low = "/e" | low = "/a" then every = .true
      when low = "/q" then quiet = .true
      when low = "/v" | low = "/c" then nop
      otherwise shell~nm("dcdiag" w)
    end
  end
  if dc = "" then dc = self~home
  out = .array~of("Directory Server Diagnosis", "", "Performing initial setup:", "   Trying to find home server...")
  if dc = "" then return self~done(shell, out~~append("   ***Error: no domain controller could be found. Use /s:<DC>"), 1)
  out~append("   Home Server =" dc); names = .array~of(dc)
  if every then do; names = .array~new; do s over self~servers; names~append(s~word(1)); end; end
  out~append("   Done gathering initial info."); out~append(""); out~append("Doing initial required tests"); up = .directory~new; bad = .array~new
  do n over names
    where = self~client~askRpc("WHERE", n); site = "(unknown)"; if where \== .nil then parse value where[1] with . . . site .
    up[n] = .directory~new; up[n]["site"] = site
    out~append(""); out~append("   Testing server:" site"\"n)
    t = self~connects(n); up[n]["ok"] = t~items = 0; self~verdict(out, bad, n, "Connectivity", t)
  end
  if only <> "connectivity" then do
    out~append(""); out~append("Doing primary tests")
    do n over names
      out~append(""); out~append("   Testing server:" up[n]["site"]"\"n)
      if \up[n]["ok"] then do; out~append("      Skipping all tests, because server" n "is not responding to directory service requests."); iterate; end
      d = self~stateOf(n)
      do test over .array~of("Advertising", "KnowsOfRoleHolders", "NetLogons", "Replications", "RidManager")
        if only <> "", \only~caselessEquals(test) then iterate
        self~verdict(out, bad, n, test, self~send("TEST_"test, n, d))
      end
    end
    if only = "" | wordpos(only, "locatorcheck fsmocheck") > 0 then do
      dom = self~client~dnsName; out~append(""); out~append("   Running enterprise tests on :" dom)
      if only = "" | only = "locatorcheck" then self~verdict(out, bad, dom, "LocatorCheck", self~test_locator)
      if only = "" | only = "fsmocheck" then self~verdict(out, bad, dom, "FsmoCheck", self~test_locator)
    end
  end
  if quiet then out = bad
  else if only = "" then do; out~append(""); out~append("(Not modelled, and left out: DFSREvent, SysVolCheck, KccEvent, MachineAccount, NCSecDesc, ObjectsReplicated, Services, SystemLog, VerifyReferences, Intersite.)"); end
  return self~done(shell, out)
::method verdict private
  use strict arg out, bad, who, test, faults
  out~append("      Starting test:" test); do f over faults; out~append("         "f); bad~append("         "f); end
  word = "passed"; if faults~items > 0 then word = "failed"
  line = "         ........................." who word "test" test; out~append(line); if faults~items > 0 then bad~append(line)
/* is a port open? */
::method open private
  use strict arg name, port
  do s over self~servers
    if s~word(1) <> name then iterate
    c = self~client~net~open(s~word(2), port); if c~isA(.String) then return .false
    c~close; return .true
  end
  return .false
::method connects private
  use strict arg n
  known = .false; do s over self~servers; if s~word(1) = n then known = .true; end
  if \known then return .array~of("The host" n"."self~client~dnsName "could not be resolved to an IP address. Check the DNS server, DHCP, server name, etc.")
  if self~open(n, 389), self~open(n, 135), self~open(n, 49667) then return .array~new
  return .array~of("Got error while checking LDAP and RPC connectivity. Please check your firewall settings.")
::method test_advertising private
  use strict arg n, d
  if self~open(n, 88) then return .array~new
  return .array~of("Warning:" n "is not advertising as a Key Distribution Center.", "Check that the port 88 is open and that the service has started.")
::method test_netlogons private
  use strict arg n, d
  if self~open(n, 445) then return .array~new
  return .array~of("Unable to connect to the NETLOGON share! (\\"n"\netlogon)", "["n"] An net use or LsaPolicy operation failed with error 67, The network name cannot be found.")
::method test_knowsofroleholders private
  use strict arg n, d
  out = .array~new; if \d~isA(.directory) then return .array~of("["n"] DsBindWithSpnEx() failed with error" d"," self~class~why(d))
  do h over d["holders"]; role = "PDC"; if h[1] = "fsmoRid" then role = "Rid"; if h[3] <> 0 then out~append("Warning:" h[2] "is the" role "Owner, but is not responding to DS RPC Bind."); end
  return out
::method test_ridmanager private
  use strict arg n, d
  if \d~isA(.directory) then return .array~of("["n"] DsBindWithSpnEx() failed with error" d"," self~class~why(d))
  do h over d["holders"]; if h[1] = "fsmoRid", h[3] <> 0 then return .array~of("The RID master" h[2] "cannot be reached from" n"." n "has" max(0, d["ridEnd"] - d["ridNext"] + 1) "account numbers left."); end
  return .array~new
::method test_replications private
  use strict arg n, d
  out = .array~new; if \d~isA(.directory) then return .array~of("["n"] DsReplicaGetInfo() failed, error" self~hex(d), self~class~why(d))
  do l over d["links"]
    if l["result"] = 0 then iterate
    out~append("[Replications Check,"n"] A recent replication attempt failed:"); out~append("   From" l["partner"] "to" n); out~append("   Naming Context:" self~base)
    out~append("   The replication generated an error ("l["result"]"):"); out~append("  " self~class~why(l["result"]))
    out~append("   The failure occurred at" self~when(l["attempt"])"."); out~append("   The last success occurred at" self~when(l["success"])"."); out~append("  " l["failures"] "failures have occurred since the last success.")
  end
  return out
::method test_locator private
  a = self~client~askRpc("WHERE"); pdc = ""; if a \== .nil then parse value a[1] with . . . . pdc .
  if pdc <> "" then if self~open(pdc~upper, 88) then return .array~new
  return .array~of("Warning: DcGetDcName(PDC_REQUIRED) call failed, error 1355", "A Primary Domain Controller could not be located.")

/* repadmin /options DC1 [+IS_GC | -IS_GC]: is this controller a global catalog? */
::method dcOptions private
  use strict arg shell, words
  who = self~home; op = ""
  do i = 2 to words~items
    w = words[i]~upper
    if w = "+IS_GC" | w = "-IS_GC" then op = w~left(1)
    else if wordpos(w~left(1), "+ -") > 0 then shell~nm("repadmin /options" words[i])
    else who = self~nameOnly(w)
  end
  a = self~client~askRpc("OPTIONS" self~ticketHex who, who); if a == .nil then return self~done(shell, .array~of("DsBindWithCred to" who "failed with status 1722 (0x6ba):", "    The RPC server is unavailable."), 1722)
  ro = ""; if a[1]~word(4) = 1 then ro = " DISABLE_OUTBOUND_REPL IS_RODC"
  out = .array~of("Current DC Options:" self~optionText(a[1]~word(3), ro))
  if op = "" then return self~done(shell, out)
  a = self~client~askRpc("OPTIONS" self~ticketHex who (op = "+"), who); if a == .nil then return self~done(shell, .array~of("The RPC server is unavailable."), 1722)
  if a[1]~word(2) <> "OK" then return self~done(shell, .array~of("DsReplicaModify failed with status 8453 (0x2105):", "    Replication access was denied."), 8453)
  return self~done(shell, out~~append("New DC Options:" self~optionText(a[1]~word(3), ro)))
::method optionsOf private
  use strict arg name
  a = self~client~askRpc("OPTIONS" self~ticketHex name, name); if a == .nil then return "(unknown)"
  ro = ""; if a[1]~word(4) = 1 then ro = " DISABLE_OUTBOUND_REPL IS_RODC"
  return self~optionText(a[1]~word(3), ro)
::method optionText private
  use strict arg gc, ro
  t = ""; if gc = 1 then t = "IS_GC"
  t = (t || ro)~strip; if t = "" then t = "(none)"
  return t

/* repadmin /prp view|add|delete RODC list [who]: whose password may a read-only
   controller keep, whose has it, who signed on through it. The headings are ours */
::method prp private
  use strict arg shell, plain
  usage = .array~of("Invalid arguments. repadmin /prp view RODC {allow | deny | reveal | auth2}, or add | delete RODC allow USER_OR_GROUP")
  if plain~items < 3 then return self~done(shell, usage, 1)
  op = plain[1]~lower; name = self~nameOnly(plain[2]); list = plain[3]~lower; if list~abbrev("reveal") then list = "reveal"
  if op = "move" then shell~nm("repadmin /prp move")
  if wordpos(op, "view add delete") = 0 then return self~done(shell, usage, 1)
  at = wordpos(list, "allow deny reveal auth2"); if at = 0 then do; if op = "view" then shell~nm("repadmin /prp view of one person; Get-ADAccountResultantPasswordReplicationPolicy says it"); return self~done(shell, usage, 1); end
  link = self~client~directory; if link~isA(.String) then return self~done(shell, .array~of("LDAP error 81 (Server Down)."), 81)
  r = link~search(self~base, "SUB", "(&(msDS-isRODC=TRUE)(cn="name"))"); n = 0; if r~ok then n = r~value~items
  if n = 0 then do; link~unbind; return self~done(shell, .array~of("Cannot find a read-only domain controller" name"."), 1); end
  e = r~value[1]; attr = word("msDS-RevealOnDemandGroup msDS-NeverRevealGroup msDS-RevealedList msDS-AuthenticatedToAccountList", at)
  if op = "view" then do
    out = .array~of("RODC """e~dn""":", attr":"); rows = e~attributes~get(attr)
    do dn over rows; out~append("    "dn); end; if rows~items = 0 then out~append("    (nobody)")
    link~unbind; return self~done(shell, out)
  end
  if list <> "allow" then do; link~unbind; shell~nm("repadmin /prp" op "for the list" plain[3]); end
  if plain~items < 4 then do; link~unbind; return self~done(shell, usage, 1); end
  who = plain[4]; if who~pos("\") > 0 then parse var who . "\" who
  safe = .LdapFilter~escapeAssertionValue(who); r = link~search(self~base, "SUB", "(|(distinguishedName="safe")(sAMAccountName="safe")(sAMAccountName="safe"$))"); n = 0; if r~ok then n = r~value~items
  if n = 0 then do; link~unbind; return self~done(shell, .array~of("Cannot find" plain[4]"."), 1); end
  word = "ADD"; if op = "delete" then word = "DELETE"
  r = link~modify(e~dn, .array~of(.LdapModification~new(word, attr, .array~of(r~value[1]~dn)))); link~unbind
  if r~ok then return self~done(shell, .array~of("The list" attr "of" name "was changed:" op who"."))
  text = "Access is denied."; if r~detail~abbrev("AD_READ_ONLY") then text = "A referral was returned from the server."; else if r~code <> "LDAP_RESULT_50" then text = who "is not in that list."
  return self~done(shell, .array~of(text), 1)
/* repadmin /rodcpwdrepl RODC HUB DN...: the password comes before the person does */
::method prepare private
  use strict arg shell, plain
  if plain~items < 3 then return self~done(shell, .array~of("Invalid arguments. repadmin /rodcpwdrepl RODC HUB_DC ""CN=...""", self~QUOTES), 1)
  to = self~nameOnly(plain[1]); hub = self~nameOnly(plain[2]); out = .array~new; last = 0
  do i = 3 to plain~items
    dn = plain[i]; a = self~client~askRpc("PREPOP" self~ticketHex hub c2x(dn), to); code = 1722
    if a \== .nil then do
      parse value a[1] with . yes why
      select
        when yes = "OK" then code = 0
        when why = "ACCESS" then code = 8453
        when why = "NAME" then code = 8439
        when why = "WRITABLE" | why = "PARTNER" then code = 8452
        otherwise code = why
      end
    end
    if code = 0 then do; out~append("Successfully replicated secrets for user" dn "to read-only domain controller" to"."); iterate; end
    text = self~class~why(code); if code = 8439 then text = "The distinguished name specified for this replication operation is invalid."; if code = 8452 then text = "The naming context is in the process of being removed or is not replicated from the specified server."
    out~append("Unable to replicate secrets for user" dn "to read-only domain controller" to"."); out~append("DsReplicaSync() failed with status" self~hex(code)":"); out~append("    "text); last = code
  end
  return self~done(shell, out, last)

/* ------------------------------------------------------------ nltest */
::method nltest private
  use strict arg shell, words
  if words~items = 0 then return self~done(shell, .array~of("Usage: nltest [/OPTIONS]"), 1)
  c = self~client; dom = c~dnsName; parse upper var dom short "."; parse value words[1] with what ":" name; what = what~lower; ok = "The command completed successfully"
  if wordpos(what, "/dsgetsite /dsgetdc /dclist /sc_verify /sc_query /domain_trusts") = 0 then shell~nm("nltest" what)
  if what = "/domain_trusts" then do
    a = c~askRpc("TRUSTS"); if a == .nil then return self~done(shell, .array~of("Enumerating domain trusts failed: Status = 1722 0x6ba RPC_S_SERVER_UNAVAILABLE"), 1)
    out = .array~of("List of domain trusts:"); n = 0; kin = c~askRpc("DOMAINS"); family = .set~new
    if kin \== .nil then if kin~items > 2 then do
      place = .directory~new; do i = 1 to kin~items - 1; place[kin[i]~word(1)] = i - 1; end
      do i = 1 to kin~items - 1
        parse value kin[i] with dns flat . up; family~put(dns); t = "    "n":" flat dns "(NT 5)"; if up = "-" then t = t "(Forest Tree Root)"; else t = t "(Forest:" place[up]")"
        if dns = dom then t = t "(Primary Domain) (Native)"
        do row over a; if row~word(1) = "TRUST", row~word(2) = dns then do; if row~word(5) >= 2 then t = t "(Direct Outbound)"; if row~word(5) // 2 = 1 then t = t "(Direct Inbound)"; t = t "( Attr: withinforest )"; end; end
        out~append(t); n = n + 1
      end
    end
    do row over a; if row~word(1) <> "TRUST" then iterate
      parse var row . dns flat sid dir attr .; if family~hasIndex(dns) then iterate; t = "    "n":" flat dns "(NT 5)"; if dir >= 2 then t = t "(Direct Outbound)"; if dir // 2 = 1 then t = t "(Direct Inbound)"
      if attr % 4 // 2 = 1 then t = t "( Attr: quarantined )"; out~append(t); n = n + 1
    end
    if family~items = 0 then out~append("    "n":" short dom "(NT 5) (Forest Tree Root) (Primary Domain) (Native)"); return self~done(shell, out~~append(ok))
  end
  /* the way to a domain that this one trusts: asked for at a controller */
  if wordpos(what, "/sc_verify /sc_query") > 0, name <> "", \name~caselessEquals(dom), \name~caselessEquals(short) then do
    a = c~askRpc("TRUST" self~ticketHex "TEST" name); s = "1722 0x6ba RPC_S_SERVER_UNAVAILABLE"
    if a \== .nil then do
      parse value a[1] with . yes code
      select
        when yes = "OK" then s = "0 0x0 NERR_Success"
        when code = "NOTRUST" then s = "1355 0x54b ERROR_NO_SUCH_DOMAIN"
        when code = "XTRUST" then s = "1790 0x6fe ERROR_TRUSTED_DOMAIN_FAILURE"
        when code = "NO-PEER" then s = "1311 0x51f ERROR_NO_LOGON_SERVERS"
        when code = "SKEW" then s = "1398 0x576 ERROR_TIME_SKEW"
        otherwise s = "5 0x5 ERROR_ACCESS_DENIED"
      end
    end
    out = .array~of("Flags: 0", "Trusted DC Name", "Trusted DC Connection Status Status =" s); if what = "/sc_verify" then out~append("Trust Verification Status =" s)
    return self~done(shell, out~~append(ok))
  end
  if what = "/dsgetsite" then do
    c~whereNow
    if c~site = "" then return self~done(shell, .array~of("Getting DC name failed: Status = 1919 0x77f ERROR_NO_SITENAME"), 1)
    return self~done(shell, .array~of(c~site, ok))
  end
  if name = "" then return self~done(shell, .array~of("Usage: nltest" what":<DomainName>"), 1)
  lost = .array~of("Status = 1355 0x54b ERROR_NO_SUCH_DOMAIN"); root = dom; kin = c~askRpc("DOMAINS")
  if kin \== .nil then do row over kin; if row~word(4) = "-" then root = row~word(1); if kin~items > 2 then if row~word(2)~caselessEquals(name) then name = row~word(1); end
  if what = "/dsgetdc", \name~caselessEquals(dom), \name~caselessEquals(short) then do ip over c~peersOf(name~lower)
    w = c~askAt(ip, "WHERE"); if w == .nil then iterate
    parse value w[1] with . . who site . gc .; far = name~lower; if far~right(root~length + 1) <> "."root, far <> root then root = far
    flags = "DS LDAP KDC TIMESERV WRITABLE DNS_DC DNS_DOMAIN DNS_FOREST"; if gc = 1 then flags = "GC" flags
    return self~done(shell, .array~of("           DC: \\"who"."far, "      Address: \\"ip, "     Dom Name:" far, "  Forest Name:" root, " Dc Site Name:" site, "        Flags:" flags, ok))
  end
  if \name~caselessEquals(dom), \name~caselessEquals(short) then do; if what = "/dsgetdc" then lost[1] = "Getting DC name failed:" lost[1]; return self~done(shell, lost, 1); end
  rest = ""; do i = 2 to words~items; rest = rest words[i]~lower; end
  if what = "/dsgetdc" then do
    do f over rest~makeArray(" "); if f <> "", wordpos(f, "/force /pdc /gc") = 0 then shell~nm("nltest /dsgetdc" f); end
    if rest~pos("/force") > 0 then c~forget
    c~whereNow
    want = ""; a = c~askRpc("WHERE"); if a \== .nil then parse value a[1] with . . . . pdc .; else pdc = ""
    if rest~pos("/pdc") > 0 then want = pdc~upper
    rows = self~servers; if c~controller <> "" then rows~insert(c~controller, .nil)
    do s over rows
      if want <> "", s~word(1) <> want then iterate
      if rest~pos("/pdc") > 0, want = "" then leave
      if \self~open(s~word(1), 389) then iterate
      w = c~askRpc("WHERE", s~word(1)); site = ""; gc = 0; if w \== .nil then parse value w[1] with . . . site . gc ro .
      if rest~pos("/gc") > 0, gc <> 1 then iterate
      flags = "DS LDAP KDC TIMESERV WRITABLE DNS_DC DNS_DOMAIN DNS_FOREST"; if gc = 1 then flags = "GC" flags; if ro = 1 then flags = flags~changestr("WRITABLE", "PARTIAL_SECRET"); if s~word(1) = pdc~upper then flags = "PDC" flags; if site = c~site | (s~word(1) = c~controller~word(1) & c~near = 1) then flags = flags "CLOSE_SITE"
      out = .array~of("           DC: \\"s~word(1)"."dom, "      Address: \\"s~word(2), "     Dom Name:" dom, "  Forest Name:" root, " Dc Site Name:" site)
      if c~site <> "" then out~append("Our Site Name:" c~site)
      return self~done(shell, out~~append("        Flags:" flags)~~append(ok))
    end
    return self~done(shell, .array~of("Getting DC name failed:" lost[1]), 1)
  end
  if what = "/dclist" then do
    a = c~askRpc("WHERE"); if a == .nil then return self~done(shell, .array~of("Cannot find DC to get DC list from." || lost[1]), 1)
    parse value a[1] with . . me . pdc .; out = .array~of("Get list of DCs in domain '"name"' from '\\"me"."dom"'.")
    do s over self~servers~sort
      w = c~askRpc("WHERE", s~word(1)); t = "    "s~word(1)"."dom; if s~word(1) = pdc~upper then t = t "[PDC]"; t = t " [DS]"
      if w \== .nil then do; parse value w[1] with . . . site .; t = t "Site:" site; end; out~append(t)
    end
    return self~done(shell, out~~append(ok))
  end
  /* the secure channel of this machine */
  t = c~trusted
  select
    when t = "OK" then s = "0 0x0 NERR_Success"
    when t = "NO-DC" then s = "1311 0x51f ERROR_NO_LOGON_SERVERS"
    when t = "NOT-JOINED" then return self~done(shell, .array~of("I_NetLogonControl failed:" lost[1]), 1)
    when t = "525" then s = "1787 0x6fb ERROR_NO_TRUST_SAM_ACCOUNT"
    when t = "SKEW" then s = "1398 0x576 ERROR_TIME_SKEW"
    otherwise s = "5 0x5 ERROR_ACCESS_DENIED"
  end
  at = ""; if t = "OK" then at = "\\"c~controller~word(1)"."dom
  out = .array~of("Flags: 0", "Trusted DC Name" at, "Trusted DC Connection Status Status =" s); if what = "/sc_verify" then do; if t = "OK" then out[1] = "Flags: b0 HAS_IP  HAS_TIMESERV"; out~append("Trust Verification Status =" s); end
  return self~done(shell, out~~append(ok))

/* ------------------------------------------------------------ the ticket */
::method klist private
  use strict arg shell, words
  c = self~client; what = "tickets"; if words~items > 0 then what = words[1]~lower
  if what = "purge", words~items = 3 then do
    if \words[2]~caselessEquals("-li") | wordpos(words[3]~lower, "0x3e7 999") = 0 then shell~nm("klist purge" words[2] words[3])
    if c~local~rules <> "" then return self~done(shell, .array~of("Error calling API LsaCallAuthenticationPackage (Purge substatus): 0xc0000022", "", "klist failed with 0xc0000022/-1073741790: A process has requested access to an object, but has not been granted those access rights."), 1)
    c~forgive; return self~done(shell, .array~of("", "Current LogonId is 0:0x3e7", "        Deleting all tickets:", "        Ticket(s) purged!"))
  end
  if what = "purge" then do; c~purge; return self~done(shell, .array~of("        Deleting all tickets:", "        Ticket(s) purged!")); end
  if what <> "tickets" & what <> "tgt" then shell~nm("klist" what)
  s = c~session; held = ""; if s \== .nil then do; held = s~ticket; if s~network then held = c~forwarded; if held = "" then s = .nil; end
  if s == .nil then return self~done(shell, .array~of("", "Cached Tickets: (0)"))
  realm = c~dnsName~upper; parse value held with . from until .; u = s~user; if u~pos("\") > 0 then parse var u . "\" u; parse var u u "@"
  return self~done(shell, .array~of("", "Cached Tickets: (1)", "", "#0>     Client:" u "@" c~homeDns~upper, "        Server: krbtgt/"realm "@" realm, "        Start Time:" .AdClock~iso(from), "        End Time:  " .AdClock~iso(until), "        Kdc Called:" s~controller))
/* the groups that stand in the ticket: those of the moment it was issued */
::method groups private
  use strict arg shell
  c = self~client; s = c~session; if s \== .nil then if s~network then shell~nm("whoami /groups for somebody who came over the network"); if s \== .nil then if s~code = "LOCAL" then shell~nm("whoami /groups for an account of the machine itself")
  if s \== .nil then if s~ticket = "" then s = .nil
  if s == .nil then return self~done(shell, .array~of("ERROR: Unable to get group membership information."), 1)
  link = c~directory(389); if link~isA(.String) then return self~done(shell, .array~of("ERROR: Unable to get group membership information."), 1)
  parse upper value c~dnsName with short "."; rows = .array~new; ids = s~ticket~word(4); if s~ticket~words < 5 then ids = ""
  do id over s~ticket~subWord(4, max(0, s~ticket~words - 4))~translate(" ", ",")~makeArray(" ")
    if id~left(4) = "S-1-" then do                /* a group of another domain of the forest */
      w = c~askRpc("WHOIS" c2x(id)); name = "(unknown)"; if w \== .nil then if w[1]~word(2) = "OK" then name = w[1]~subWord(6)
      rows~append(name~left(max(34, name~length)) "Group" id); iterate
    end
    r = link~search(self~base, "SUB", "(objectGUID=" || id || ")"); if \r~ok then iterate; if r~value~items <> 1 then iterate
    a = r~value[1]~attributes; rows~append((short"\"a~first("sAMAccountName"))~left(34) "Group" a~first("objectSid"))
  end
  link~unbind; out = .array~of("", "GROUP INFORMATION", "-----------------", "", "Group Name"~left(34) "Type  SID", copies("=", 34) "===== ====================")
  return self~done(shell, out~~appendAll(rows~sort))

/* ------------------------------------------------------------ cmdlets */
::method run
  use strict arg shell, name, b
  server = ""; if b["named"]~hasIndex("server") then server = self~nameOnly(shell~str(b["named"]["server"]))
  if name = "get-adforest" then return self~forest(shell, b)
  if name = "get-adreplicationattributemetadata" then return self~attributes(shell, b, server)
  /* -Target: a controller, several, or the whole domain */
  t = shell~p(b, "target", 1); if t == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Target.")
  scope = ""; if b["named"]~hasIndex("scope") then scope = shell~str(b["named"]["scope"])~lower
  if scope <> "", wordpos(scope, "server domain forest") = 0 then shell~nm("-Scope" scope)
  names = .array~new; all = .array~new; do s over self~servers; all~append(s~word(1)); end
  if psKind(t) \== "arr" then t = .array~of(t)
  do x over t
    x = shell~str(x); if x = "*" | x~caselessEquals(self~client~dnsName) | wordpos(scope, "domain forest") > 0 then names~appendAll(all)
    else names~append(self~nameOnly(x))
  end
  out = .array~new
  do n over names
    d = self~stateOf(n)
    if \d~isA(.directory) then do; text = "Unable to contact the server '"n"'."; if d = 8453 then text = "Access is denied"; shell~cmdErr(b, "Get-ADReplication:" text); iterate; end
    do l over d["links"]
      if name = "get-adreplicationfailure", l["failures"] = 0 then iterate
      o = .PsObj~new("adreplink")
      if name = "get-adreplicationfailure" then do
        o~set("FailureCount", .PsN~new(l["failures"])); o~set("FailureType", "Link"); o~set("FirstFailureTime", self~stamp(l["first"])); o~set("LastError", .PsN~new(l["result"])); o~set("Partner", l["partner"]); o~set("Server", n"."self~client~dnsName)
      end
      else do
        o~set("ConsecutiveReplicationFailures", .PsN~new(l["failures"])); o~set("LastReplicationAttempt", self~stamp(l["attempt"])); o~set("LastReplicationResult", .PsN~new(l["result"])); o~set("LastReplicationSuccess", self~stamp(l["success"]))
        o~set("Partition", self~base); o~set("Partner", l["partner"]); o~set("PartnerType", "Inbound"); o~set("Server", n"."self~client~dnsName)
      end
      out~append(o)
    end
  end
  return out
::method stamp private
  use strict arg t
  if t = "-" then return .PsNull
  return .PsDate~new(t)
::method forest private
  use strict arg shell, b
  if shell~p(b, "identity", 1) \== .nil then if \shell~str(shell~p(b, "identity", 1))~caselessEquals(self~client~dnsName) then shell~perr("Cannot find an object with identity.")
  all = self~servers~sort; if all~items = 0 then shell~perr("Unable to contact the server.")
  dom = self~client~dnsName; kin = self~client~askRpc("DOMAINS"); names = .array~new
  if kin \== .nil then do row over kin; if row~word(1) = "END" then iterate; names~append(row~word(1)); if row~word(4) = "-" then dom = row~word(1); end
  named = .array~new; w = self~client~askRpc("SITES"); if w \== .nil then do row over w; if row <> "END OK" then named~append(row); end
  named = named~sort
  o = .PsObj~new("adrepforest"); gcs = .array~new
  g = self~client~net~lookup("_ldap._tcp.gc._msdcs."dom, "SRV"); if g~isA(.Array) then do row over g~sort; gcs~append(row~word(4)~strip("T", ".")); end
  o~set("Domains", names); o~set("GlobalCatalogs", gcs); o~set("Name", dom); o~set("RootDomain", dom); o~set("Sites", named)
  return .array~of(o)
::method attributes private
  use strict arg shell, b, server
  what = shell~p(b, "object", 1); if what == .nil | server = "" then shell~perr("Cannot process command because of one or more missing mandatory parameters: Object Server.")
  if psKind(what) == "obj" then dn = what~get("DistinguishedName")
  else do
    link = self~client~directory(9389, server); if link~isA(.String) then shell~perr("Unable to contact the server.")
    text = self~esc(shell~str(what)); r = link~search(self~base, "SUB", "(|(distinguishedName="text")(objectGUID="text")(sAMAccountName="text"))"); link~unbind
    n = 0; if r~ok then n = r~value~items; if n <> 1 then shell~perr("Cannot find an object with identity: '"shell~str(what)"' under: '"self~base"'.")
    dn = r~value[1]~dn
  end
  want = .array~new; if b["named"]~hasIndex("properties") then do p over shell~enum(b["named"]["properties"]); want~append(shell~str(p)~lower); end
  a = self~metaOf(server, dn); if a = 8453 then shell~perr("Access is denied"); if \a~isA(.array) then shell~perr("Unable to contact the server.")
  out = .array~new
  do row over a
    parse var row type rest; value = .PsNull
    if type = "LINKED" then do; if \shell~has(b, "showalllinkedvalues") then iterate; parse var rest sign name version when origin at hex; value = x2c(hex); end
    else if type = "ATTR" then parse var rest name version when origin at
    else iterate
    if want~items > 0, \want~hasItem("*"), \want~hasItem(name~lower) then iterate
    o = .PsObj~new("adrepattr"); o~set("AttributeName", name); if type = "LINKED" then do; o~set("AttributeValue", value); o~set("IsLinkValue", .PsTrue); o~set("LinkIsPresent", psB(sign = "PRESENT")); end
    o~set("LastOriginatingChangeDirectoryServerIdentity", origin); o~set("LastOriginatingChangeTime", .PsDate~new(when)); o~set("LocalChangeUsn", .PsN~new(at)); o~set("Object", dn); o~set("Server", server"."self~client~dnsName); o~set("Version", .PsN~new(version))
    out~append(o)
  end
  return out

::requires "AdCmdlets.cls"
::requires "AdTime.cls"
::requires "AdSchema.cls"
::requires "PsShell.cls"
