/* Aaa.cls - optional AAA/RADIUS overloadable class set, v1.9.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   RadiusProvider is a network endpoint you can accidentally
   disconnect: via NetworkConnector to a switch port,
   disconnect()/varyOff/cable pull, faults. Duplicate providers
   same IP/MAC/name flap ARP and race answers deterministically. */

::class RadiusProvider public subclass NetworkEndpoint
::method init
  expose users secret alive deadUntil disconnectedFlag privLvl
  use arg name, mac, ip, secret
  self~init:super(name, mac, ip, 1, "RADIUS provider", "AAA")
  users = .directory~new; alive = .true; deadUntil = -1
  disconnectedFlag = .false; privLvl = 15
::method addUser
  expose users; use arg user, pass
  users[user] = pass
  return "radius user" user
::method secret; expose secret; return secret
::method setSecret; expose secret; use arg secret
::method disconnect
  expose disconnectedFlag alive
  disconnectedFlag = .true; alive = .false
  if self~connector \= .nil then self~connector~disconnect
  return "% RADIUS provider" self~name "accidentally disconnected (cable pull)"
::method reconnect
  expose disconnectedFlag alive
  disconnectedFlag = .false; alive = .true
  return "RADIUS provider" self~name "reconnected"
::method isReachable
  expose disconnectedFlag alive
  if disconnectedFlag | \alive then return .false
  if self~variedOff then return .false
  if self~connector \= .nil, -
     (self~connector~faultSummary~pos("link-down") > 0 | -
      self~connector~faultSummary~pos("cable-break") > 0) then return .false
  return .true
::method authenticate
  expose users secret privLvl
  use arg user, pass, presentedSecret, nasIp, expectedNasIp
  if \self~isReachable then return "unreachable"
  if expectedNasIp \= "", nasIp \= expectedNasIp then -
    return "silent-drop nas-mismatch (ping reachable, RADIUS dropped)"
  if presentedSecret \= secret then -
    return "reject wrong-shared-secret"
  if users~hasIndex(user), users[user] = pass then -
    return "accept priv-lvl="privLvl
  return "reject Access-Reject"

::class AaaService public
::method init
  expose newModel servers fallbackLocal deadtime timeoutTicks -
    sourceInterface nasIp expectedNasIp sessions tick seed -
    duplicateDetected arpFlaps tacacsEnabled
  newModel = .false; servers = .array~new
  fallbackLocal = .false; deadtime = 0; timeoutTicks = 5
  sourceInterface = ""; nasIp = ""; expectedNasIp = ""
  sessions = .directory~new; tick = 0; seed = 1
  duplicateDetected = ""; arpFlaps = 0; tacacsEnabled = .false
::method addServer
  expose servers duplicateDetected arpFlaps
  use arg provider
  do s over servers
    if s~ipAddress = provider~ipAddress, -
       s~macAddress = provider~macAddress, s~name = provider~name then do
      duplicateDetected = "duplicate RADIUS provider" provider~name -
        provider~ipAddress provider~macAddress "detected (ARP flap)"
      arpFlaps = arpFlaps + 1
    end
  end
  servers~append(provider)
  return "radius-server host" provider~ipAddress
::method setFallbackLocal
  expose fallbackLocal; use arg fallbackLocal
::method setDeadtime; expose deadtime; use arg deadtime
::method setTimeout; expose timeoutTicks; use arg timeoutTicks
::method setSource
  expose sourceInterface nasIp expectedNasIp
  use arg sourceInterface, nasIp, expectedNasIp
::method setTacacs; expose tacacsEnabled; use arg tacacsEnabled
::method advanceTick
  expose tick; tick = tick + 1; return tick
::method pickServer
  expose servers seed
  /* deterministic seeded race between duplicates */
  seed = seed + 1
  idx = (seed // servers~items) + 1
  return servers[idx]
::method authenticate
  expose newModel servers fallbackLocal deadtime timeoutTicks -
    nasIp expectedNasIp tick duplicateDetected
  use arg user, pass, sw, presentedSecret
  if \newModel then return "local (aaa new-model off)"
  if servers~items = 0 then -
    return "% aaa new-model lockout: no RADIUS server, no local fallback"
  provider = self~pickServer
  if presentedSecret = "" | presentedSecret = .nil then -
    presentedSecret = provider~secret
  verdict = provider~authenticate(user, pass, presentedSecret, -
    nasIp, expectedNasIp)
  if verdict = "unreachable" then do
    wait = timeoutTicks
    if deadtime > 0 then wait = wait + deadtime
    tick = tick + wait
    if fallbackLocal then -
      return "fallback-local after" wait "ticks hang (server DEAD, unreachable only)"
    return "% aaa lockout: RADIUS DEAD after" wait -
      "ticks, no local fallback configured"
  end
  if verdict~pos("Access-Reject") > 0 then -
    return "% Access-Reject: no fallback (fallback only on unreachable)"
  if verdict~pos("silent-drop") > 0 then -
    return "%" verdict
  if verdict~pos("wrong-shared-secret") > 0 then -
    return "% reject wrong shared secret (duplicate provider?)"
  return verdict "via" provider~name
::method testAaa
  use arg user, pass, sw
  return "test aaa:" self~authenticate(user, pass, sw, "")
::method dot1xAuthenticate
  expose sessions
  use arg mac, user, pass, sw, portName, vlan
  verdict = self~authenticate(user, pass, sw, "")
  if verdict~pos("accept") > 0 then do
    sessions[mac] = "802.1X authenticated vlan" vlan "port" portName
    return sessions[mac]
  end
  if user = mac then do
    sessions[mac] = "MAB authenticated vlan" vlan "port" portName
    return sessions[mac]
  end
  sessions[mac] = "802.1X failed" verdict
  return sessions[mac]
::method providerDisconnectedDuringSession
  expose sessions
  use arg provider
  out = provider~disconnect
  do mac over sessions~allIndexes
    sessions[mac] = sessions[mac] "reauth-failed: provider disconnected during 802.1X session"
  end
  return out || "0a"x || "% 802.1X sessions reauth-failed (accidental disconnect named)"
::method tacacsCommand
  expose tacacsEnabled
  use arg user, cmd
  if \tacacsEnabled then -
    return "% TACACS+ per-command authorization not configured (RADIUS is login-only contrast)"
  if cmd~pos("reload") > 0 then -
    return "% TACACS+ command denied for" user ":" cmd
  return "TACACS+ command permitted for" user ":" cmd
::method handle
  expose newModel fallbackLocal
  use arg pat, toks, sw
  select
    when pat = "aaa new-model" then do
      newModel = .true
      return "aaa new-model enabled (local login no longer fallback unless configured)"
    end
    when pat = "no aaa new-model" then do
      newModel = .false; return "aaa new-model disabled"
    end
    when pat = "radius-server host *" | pat = "radius-server host * key *" then -
      return "radius-server host" toks[3] "(provider object must be added; key hashed in config)"
    when pat = "aaa authentication login default group * local" then do
      fallbackLocal = .true
      return "aaa authentication login default group" toks[6] "local (fallback on unreachable only)"
    end
    when pat = "aaa authorization exec default group * local" then -
      return "aaa authorization exec default group" toks[6] "local"
    when pat = "test aaa * * *" then -
      return self~testAaa(toks[3], toks[4], sw)
    otherwise return "% AAA unhandled" pat
  end
::method showAaa
  expose servers newModel duplicateDetected arpFlaps sessions
  o = "AAA new-model" newModel
  if duplicateDetected \= "" then -
    o = o || "0a"x || "%" duplicateDetected "arp-flaps" arpFlaps
  do s over servers
    state = "ALIVE"; if \s~isReachable then state = "DEAD"
    o = o || "0a"x || "RADIUS server" s~name s~ipAddress state
  end
  do mac over sessions~allIndexes~sort
    o = o || "0a"x || "dot1x" mac sessions[mac]
  end
  return o

::requires "NetworkEndpoint.cls"
