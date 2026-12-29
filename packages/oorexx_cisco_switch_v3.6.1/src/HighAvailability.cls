/* HighAvailability.cls - HSRP/VRRP, StackWise, dual supervisor.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Deterministic tick model. Hellos are real frames out the
   member ports (CiscoSwitch sendHsrpHello): a member only hears
   peers its frames actually reach, so an unplugged pair never
   elects as one group. Split brain is reproduced, not hidden:
   a partition can make two actives. Safety comes from an epoch
   fence/witness: the side that cannot renew its token may keep
   forwarding locally, but its replicated writes are refused, and
   on heal the higher epoch wins and the stale primary resyncs.
   It can never copy stale state over the new primary. */

::class HaFence public
::method init
  expose epoch holder history
  epoch = 0; holder = ""; history = .array~new
::method epoch; expose epoch; return epoch
::method holder; expose holder; return holder
::method history; expose history; return history
::method claim
  expose epoch holder history; use arg name
  if holder = name then return epoch
  epoch = epoch + 1; holder = name
  history~append("epoch" epoch "claimed by" name)
  return epoch
::method validate
  expose epoch holder; use arg name, token
  return holder = name & token = epoch & epoch > 0
::method fence
  expose epoch holder history; use arg name
  epoch = epoch + 1
  history~append("epoch" epoch "fenced" holder "by" name)
  holder = ""
  return epoch
::method show
  expose epoch holder
  return "fence epoch" epoch "holder" holder

::class HaReplicatedState public
::method init
  expose fence data writes refused
  use arg fence
  if arg(1,"O") then fence = .HaFence~new
  data = .directory~new; writes = 0; refused = 0
::method fence; expose fence; return fence
::method data; expose data; return data
::method writes; expose writes; return writes
::method refused; expose refused; return refused
::method write
  expose fence data writes refused; use arg name, token, key, value
  if \fence~validate(name, token) then do
    refused = refused + 1
    return "% FENCED stale-primary" name "token" token -
      "current epoch" fence~epoch "holder" fence~holder -
      "write refused:" key
  end
  data[key] = value; writes = writes + 1
  return "written" key "=" value "epoch" token "by" name
::method read
  expose data; use arg key
  if data~hasIndex(key) then return data[key]
  return ""
::method copyFrom
  /* Whole-state copy is the dangerous operation in the OS4 fault:
     it is allowed only to the current fence holder. */
  expose fence data writes refused; use arg name, token, other
  if \fence~validate(name, token) then do
    refused = refused + 1
    return "% FENCED stale-primary" name "token" token -
      "current epoch" fence~epoch "holder" fence~holder -
      "whole-state copy refused"
  end
  data = .directory~new
  do k over other~data~allIndexes; data[k] = other~data[k]; end
  writes = writes + 1
  return "state copied by" name "epoch" token "keys" data~items

::class FirstHopGroup public
::method init
  expose proto group vip hello hold members links events tick fence witness state garps
  use arg proto, group, vip
  proto = proto~lower
  if proto \= "hsrp" & proto \= "vrrp" then -
    raise syntax 93.900 array("% Invalid first-hop protocol" proto)
  hello = 3; hold = 10; tick = 0; garps = 0
  members = .directory~new; links = .directory~new
  events = .array~new; witness = .directory~new
  fence = .HaFence~new; state = .HaReplicatedState~new(fence)
::method proto; expose proto; return proto
::method group; expose group; return group
::method vip; expose vip; return vip
::method tickNow; expose tick; return tick
::method events; expose events; return events
::method fence; expose fence; return fence
::method garps; expose garps; return garps
::method setTimers
  expose hello hold; use arg hello, hold
  if hold <= hello then return "% Hold timer must exceed hello timer"
  return "timers hello" hello "hold" hold
::method virtualMac
  expose proto group
  g = right(group~d2x,2,"0")
  if proto = "vrrp" then return "0000.5e00.01"g
  return "0000.0c07.ac"g
::method addMember
  expose members links witness proto group; use arg sw, ifaceName, priority, preempt
  if arg(3,"O") then priority = 100
  if arg(4,"O") then preempt = .false
  name = sw~hostname
  if members~hasIndex(name) then return "% Duplicate member" name
  f = sw~ifaceByName(ifaceName)
  if f = .nil then return "% Invalid interface" ifaceName "on" name
  m = .directory~new
  m["name"] = name; m["switch"] = sw; m["iface"] = ifaceName
  m["priority"] = priority; m["preempt"] = preempt
  m["preemptDelay"] = 0; m["preemptSince"] = -1
  m["trackIface"] = ""; m["trackDecrement"] = 10
  m["state"] = "Init"; m["token"] = 0; m["lastHello"] = 0
  m["activeSince"] = -1; m["downSince"] = -1
  m["lastHeardActive"] = -1; m["heardPeers"] = ""
  members[name] = m; witness[name] = 1
  do other over members~allIndexes
    if other \= name then self~linkKey(name,other,1)
  end
  return name "joined" proto "group" group "priority" priority
::method linkKey
  expose links; use arg a, b, value
  key = a || "|" || b; if b < a then key = b"|"a
  if arg(3,"E") then links[key] = value
  if links~hasIndex(key) then return links[key]
  return 0
::method cutLink
  use arg a, b
  self~linkKey(a,b,0)
  return "hello path cut" a "<->" b "(partition; both sides may go Active)"
::method healLink
  use arg a, b
  self~linkKey(a,b,1)
  return "hello path healed" a "<->" b
::method setWitness
  /* Names that can reach the fence/witness. A partitioned stale
     active not named here cannot renew; that is the fencing. */
  expose witness members; use arg names
  witness = .directory~new
  do n over names~makeArray(" ")
    if n \= "" then witness[n] = 1
  end
  return "witness reachable:" names
::method setTrack
  expose members; use arg name, ifaceName, decrement
  if \members~hasIndex(name) then return "% Unknown member" name
  if arg(3,"O") then decrement = 10
  members[name]["trackIface"] = ifaceName
  members[name]["trackDecrement"] = decrement
  return name "tracks" ifaceName "decrement" decrement
::method setPreemptDelay
  expose members; use arg name, delay
  if \members~hasIndex(name) then return "% Unknown member" name
  members[name]["preempt"] = .true
  members[name]["preemptDelay"] = delay
  return name "preempt delay" delay "ticks"
::method memberUp
  expose members; use arg m
  f = m["switch"]~ifaceByName(m["iface"])
  if f = .nil | \f["up"] | f["errDisabled"] then return .false
  if m["switch"]~hsrpDownFor(f) then return .false
  return .true
::method effectivePriority
  expose members; use arg name
  m = members[name]; p = m["priority"]
  if m["trackIface"] \= "" then do
    f = m["switch"]~ifaceByName(m["trackIface"])
    if f = .nil | \f["up"] | m["switch"]~physicalDownFor(f) then -
      p = p - m["trackDecrement"]
  end
  if p < 0 then p = 0
  return p
::method componentOf
  expose members; use arg name
  seen = .directory~new; queue = .array~of(name); seen[name] = 1
  do while queue~items > 0
    cur = queue[1]; queue~delete(1)
    do other over members~allIndexes
      if \seen~hasIndex(other), self~linkKey(cur,other) = 1 then do
        seen[other] = 1; queue~append(other)
      end
    end
  end
  return seen
::method stateOf
  expose members; use arg name
  if \members~hasIndex(name) then return "unknown"
  return members[name]["state"]
::method tokenOf
  expose members; use arg name
  return members[name]["token"]
::method activeNames
  expose members
  out = .array~new
  do n over members~allIndexes~sort
    if members[n]["state"] = "Active" then out~append(n)
  end
  return out
::method writeState
  expose members state; use arg name, key, value
  return state~write(name, members[name]["token"], key, value)
::method readState
  expose state; use arg key
  return state~read(key)
::method advanceTick
  /* One hello round over the actual ports, then directed
     election from what each member heard. cutLink remains as an
     explicit hello-path partition override; a real unplug, fault
     or VLAN/ACL drop partitions the same way because the frames
     simply never arrive. */
  expose tick members events fence witness garps vip hold proto group
  tick = tick + 1
  out = .array~new
  do roundNo = 1 to 2
  round = .nil
  do name over members~allIndexes~sort
    m = members[name]
    if self~memberUp(m) then do
      if round = .nil then round = m["switch"]~nextHsrpRound
      f = m["switch"]~ifaceByName(m["iface"])
      m["switch"]~sendHsrpHello(f, proto, group, vip, -
        self~effectivePriority(name), m["state"], round, m["token"])
    end
  end
  do name over members~allIndexes~sort
    m = members[name]
    if \self~memberUp(m) then do
      if m["state"] = "Active" then do
        m["state"] = "Init"; m["activeSince"] = -1
        events~append("tick" tick name "Active->Init interface-down")
        out~append(name "resigned Active (interface down)")
      end
      else m["state"] = "Init"
      iterate
    end
    peers = .array~new
    if round \= .nil then do
      do info over m["switch"]~hsrpHeardFor(proto, group, vip, round)
        /* explicit cutLink partition: frame arrived, path modelled cut */
        if members~hasIndex(info["host"]), -
           self~linkKey(name, info["host"]) = 0 then iterate
        peers~append(info)
      end
    end
    heard = ""
    do info over peers; heard = heard info["host"]; end
    m["heardPeers"] = heard~strip
    myPri = self~effectivePriority(name)
    f = m["switch"]~ifaceByName(m["iface"])
    myTie = m["switch"]~hsrpTieKey(f["ip"], m["switch"]~hwMac)
    bestPeer = .nil; activePeer = .nil
    do info over peers
      if bestPeer = .nil then bestPeer = info
      else if info["pri"] > bestPeer["pri"] then bestPeer = info
      else if info["pri"] = bestPeer["pri"], -
          m["switch"]~hsrpTieKey(info["ip"], info["mac"]) > -
          m["switch"]~hsrpTieKey(bestPeer["ip"], bestPeer["mac"]) then -
        bestPeer = info
      if info["state"] = "Active" then do
        m["lastHeardActive"] = tick
        if activePeer = .nil then activePeer = info
        else if info["token"] > activePeer["token"] then activePeer = info
        else if info["token"] = activePeer["token"], -
            info["pri"] > activePeer["pri"] then activePeer = info
      end
    end
    newState = "Standby"
    if activePeer \= .nil then do
      peerToken = activePeer["token"]; if peerToken = .nil then peerToken = 0
      if m["state"] = "Active", m["token"] > peerToken then -
        newState = "Active"
      else if m["state"] = "Active", peerToken > m["token"] then -
        newState = "Standby"
      else if myPri > activePeer["pri"] | (myPri = activePeer["pri"] & -
          myTie > m["switch"]~hsrpTieKey(activePeer["ip"], -
            activePeer["mac"])) then do
        if m["state"] = "Active" then newState = "Active"
        else if m["preempt"], \(m["token"] > 0 & peerToken > m["token"]) then do
          if m["preemptSince"] < 0 then m["preemptSince"] = tick
          if tick - m["preemptSince"] >= m["preemptDelay"] then -
            newState = "Active"
        end
      end
    end
    else if m["state"] = "Active" then newState = "Active"
    else do
      iAmBest = .false
      if bestPeer = .nil then iAmBest = .true
      else if myPri > bestPeer["pri"] then iAmBest = .true
      else if myPri = bestPeer["pri"], myTie > -
          m["switch"]~hsrpTieKey(bestPeer["ip"], bestPeer["mac"]) then -
        iAmBest = .true
      if iAmBest then do
      /* takeover: immediately if no Active was ever heard or the
         local link itself is down (peer shutdown on a direct
         port), otherwise only after the hold timer expires */
      linkDown = m["switch"]~physicalDownFor(f)
      if m["lastHeardActive"] < 0 | linkDown | -
         tick - m["lastHeardActive"] >= hold then newState = "Active"
      end
    end
    if newState = "Active" then m["preemptSince"] = -1
    if newState \= m["state"] then do
      events~append("tick" tick name m["state"] "->" newState -
        "heard" m["heardPeers"] "pri" myPri)
      if newState = "Active" then do
        m["activeSince"] = tick; garps = garps + 1
        if witness~hasIndex(name) then m["token"] = fence~claim(name)
        events~append("tick" tick name "->Active vip" vip -
          "vmac" self~virtualMac "gratuitous-arp" garps)
        out~append(name "Active" vip self~virtualMac "gratuitous-ARP")
      end
      else if m["state"] = "Active" then -
        out~append(name "steps down; stale primary fenced")
      m["state"] = newState
    end
    if m["state"] = "Active", m["token"] = 0, witness~hasIndex(name) then -
      m["token"] = fence~claim(name)
  end
  end
  return out
::method show
  expose proto group vip members tick fence
  o = proto~upper "group" group "vip" vip "vmac" self~virtualMac -
    "tick" tick fence~show
  do n over members~allIndexes~sort
    m = members[n]
    o = o || "0a"x || n m["iface"] "pri" m["priority"] -
      "effective" self~effectivePriority(n) "state" m["state"] -
      "preempt" m["preempt"] "token" m["token"] "heard" m["heardPeers"]
    if m["trackIface"] \= "" then -
      o = o || " track" m["trackIface"] "-"m["trackDecrement"]
  end
  if self~activeNames~items > 1 then -
    o = o || "0a"x || "% SPLIT-BRAIN:" self~activeNames~items "actives" -
      "all Active (partition); stale writes fenced by epoch"
  return o

::class StackWiseCluster public
::method init
  expose members links events tick fence state witness
  members = .directory~new; links = .directory~new
  events = .array~new; tick = 0; witness = .directory~new
  fence = .HaFence~new; state = .HaReplicatedState~new(fence)
::method events; expose events; return events
::method fence; expose fence; return fence
::method addMember
  expose members witness; use arg sw, number, priority
  if arg(3,"O") then priority = 1
  name = sw~hostname
  if members~hasIndex(name) then return "% Duplicate stack member" name
  conflict = ""
  do n over members~allIndexes
    if members[n]["number"] = number then conflict = n
  end
  m = .directory~new
  m["name"] = name; m["switch"] = sw; m["number"] = number
  m["priority"] = priority; m["state"] = "Standalone"
  m["token"] = 0; m["up"] = .true
  members[name] = m; witness[name] = 1
  do other over members~allIndexes
    if other \= name then self~linkKey(name,other,1)
  end
  if conflict \= "" then do
    m["state"] = "Conflict"
    return "% Stack member number" number "already used by" conflict -
      ";" name "joined as Conflict (renumber on merge)"
  end
  return name "stack member" number "priority" priority
::method linkKey
  expose links; use arg a, b, value
  key = a || "|" || b; if b < a then key = b"|"a
  if arg(3,"E") then links[key] = value
  if links~hasIndex(key) then return links[key]
  return 0
::method cutLink; use arg a,b; self~linkKey(a,b,0)
  return "stack cable cut" a "<->" b
::method healLink; use arg a,b; self~linkKey(a,b,1)
  return "stack cable healed" a "<->" b
::method setWitness
  expose witness; use arg names
  witness = .directory~new
  do n over names~makeArray(" "); if n \= "" then witness[n] = 1; end
  return "witness reachable:" names
::method powerOff
  expose members; use arg name
  members[name]["up"] = .false; members[name]["state"] = "Down"
  return name "power off"
::method powerOn
  expose members; use arg name
  members[name]["up"] = .true; members[name]["state"] = "Standalone"
  return name "power on (rejoins as member, never stale master)"
::method componentOf
  expose members; use arg name
  seen = .directory~new; queue = .array~of(name); seen[name] = 1
  do while queue~items > 0
    cur = queue[1]; queue~delete(1)
    do other over members~allIndexes
      if \seen~hasIndex(other), self~linkKey(cur,other) = 1 then do
        seen[other] = 1; queue~append(other)
      end
    end
  end
  return seen
::method stateOf; expose members; use arg name
  return members[name]["state"]
::method numberOf; expose members; use arg name
  return members[name]["number"]
::method masterNames
  expose members; out = .array~new
  do n over members~allIndexes~sort
    if members[n]["state"] = "Master" then out~append(n)
  end
  return out
::method writeState
  expose members state; use arg name, key, value
  return state~write(name, members[name]["token"], key, value)
::method readState; expose state; use arg key; return state~read(key)
::method advanceTick
  expose tick members events fence witness
  tick = tick + 1; out = .array~new; done = .directory~new
  do name over members~allIndexes~sort
    if done~hasIndex(name) then iterate
    comp = self~componentOf(name)
    do n over comp~allIndexes; done[n] = 1; end
    cands = .array~new; incumbent = .nil
    do n over comp~allIndexes~sort
      m = members[n]
      if m["up"] then do
        cands~append(m)
        if m["state"] = "Master" then do
          if incumbent = .nil then incumbent = m
          else if m["token"] > incumbent["token"] then incumbent = m
        end
      end
    end
    if cands~items = 0 then iterate
    winner = incumbent
    if winner = .nil then do
      bestPri = -1
      do m over cands
        take = .false
        if m["priority"] > bestPri then take = .true
        else if m["priority"] = bestPri, winner \= .nil, -
            m["switch"]~hwMac < winner["switch"]~hwMac then take = .true
        if take then do
          bestPri = m["priority"]; winner = m
        end
      end
    end
    /* duplicate numbers in one component: lowest-priority loser
       is renumbered to the lowest free number, by name. */
    used = .directory~new
    do m over cands
      if used~hasIndex(m["number"]) then do
        old = m["number"]; n = 1
        do while used~hasIndex(n); n = n + 1; end
        m["number"] = n; used[n] = 1
        events~append("tick" tick m["name"] "renumbered" old "->" n)
        out~append(m["name"] "renumbered" old "->" n -
          "(duplicate stack number on merge)")
      end
      else used[m["number"]] = 1
    end
    do m over cands
      if m == winner then do
        if m["state"] \= "Master" then do
          events~append("tick" tick m["name"] "->Master")
          out~append(m["name"] "StackWise Master")
        end
        m["state"] = "Master"
      end
      else do
        if m["state"] = "Master" then do
          events~append("tick" tick m["name"] "Master->Member stale-token" -
            m["token"] "winner" winner["name"])
          out~append(m["name"] "stale master fenced; resyncs as Member")
        end
        m["state"] = "Member"
      end
    end
    if witness~hasIndex(winner["name"]) then -
      winner["token"] = fence~claim(winner["name"])
  end
  return out
::method show
  expose members tick fence
  o = "StackWise tick" tick fence~show
  do n over members~allIndexes~sort
    m = members[n]
    o = o || "0a"x || "Switch" m["number"] n "priority" m["priority"] -
      "state" m["state"] "token" m["token"]
  end
  if self~masterNames~items > 1 then -
    o = o || "0a"x || "% SPLIT-BRAIN stack:" -
      self~masterNames~items "masters" "both Master; stale writes fenced"
  return o

::class DualSupervisor public
::method init
  expose chassis mode sups events tick fence state witness hold downSince
  use arg chassis, mode
  if arg(2,"O") then mode = "sso"
  mode = mode~lower; hold = 3; tick = 0; downSince = -1
  sups = .directory~new; events = .array~new; witness = .directory~new
  fence = .HaFence~new; state = .HaReplicatedState~new(fence)
::method mode; expose mode; return mode
::method events; expose events; return events
::method fence; expose fence; return fence
::method addSupervisor
  expose sups witness; use arg name, priority, version
  if arg(3,"O") then version = "15.2"
  if sups~hasIndex(name) then return "% Duplicate supervisor" name
  if sups~items >= 2 then return "% Dual supervisor: exactly two slots"
  s = .directory~new
  s["name"] = name; s["priority"] = priority; s["version"] = version
  s["state"] = "Standby"; s["synced"] = .false; s["token"] = 0
  s["up"] = .true; s["heartbeat"] = .true
  sups[name] = s; witness[name] = 1
  return name "supervisor priority" priority "version" version
::method setWitness
  expose witness; use arg names
  witness = .directory~new
  do n over names~makeArray(" "); if n \= "" then witness[n] = 1; end
  return "witness reachable:" names
::method stateOf; expose sups; use arg name; return sups[name]["state"]
::method activeName
  expose sups
  do n over sups~allIndexes~sort
    if sups[n]["state"] = "Active" then return n
  end
  return ""
::method syncStandby
  expose sups mode events
  act = self~activeName
  if act = "" then return "% No active supervisor to sync from"
  do n over sups~allIndexes
    if n \= act then do
      if mode = "sso", sups[n]["version"] \= sups[act]["version"] then -
        return "% SSO refused: version mismatch" sups[act]["version"] -
          "vs" sups[n]["version"] "(RPR or upgrade standby first)"
      sups[n]["synced"] = .true
      events~append(n "state synced from" act "mode" mode)
      return n "synced ("mode") from" act
    end
  end
  return "% No standby supervisor"
::method electInitial
  expose sups fence witness
  best = .nil; bestPri = -1
  do n over sups~allIndexes~sort
    if sups[n]["priority"] > bestPri then do
      bestPri = sups[n]["priority"]; best = sups[n]
    end
  end
  if best = .nil then return "% No supervisors"
  do n over sups~allIndexes; sups[n]["state"] = "Standby"; end
  best["state"] = "Active"
  if witness~hasIndex(best["name"]) then -
    best["token"] = fence~claim(best["name"])
  return best["name"] "Active supervisor"
::method writeState
  expose sups state; use arg name, key, value
  return state~write(name, sups[name]["token"], key, value)
::method readState; expose state; use arg key; return state~read(key)
::method switchover
  expose sups mode events fence witness
  use arg force
  if arg(1,"O") then force = .false
  act = self~activeName; target = .nil
  do n over sups~allIndexes
    if n \= act, sups[n]["up"] then target = sups[n]
  end
  if target = .nil then return "% No standby supervisor available"
  if mode = "sso", \target["synced"], \force then -
    return "% Switchover refused: standby not synced (SSO); sync or force"
  if act \= "" then sups[act]["state"] = "Standby"
  target["state"] = "Active"
  if witness~hasIndex(target["name"]) then -
    target["token"] = fence~claim(target["name"])
  events~append("switchover" act "->" target["name"] "mode" mode -
    "synced" target["synced"])
  if mode = "rpr" then -
    return "switchover to" target["name"] "(RPR: standby reloads config; brief outage)"
  return "switchover to" target["name"] "(SSO: stateful, no reload)"
::method cutHeartbeat
  expose sups; use arg name
  sups[name]["heartbeat"] = .false
  return "heartbeat cut to" name "(standby will promote after hold; old active isolated)"
::method healHeartbeat
  expose sups events fence; use arg name
  sups[name]["heartbeat"] = .true
  actives = .array~new
  do n over sups~allIndexes~sort
    if sups[n]["state"] = "Active" then actives~append(sups[n])
  end
  if actives~items > 1 then do
    winner = actives[1]
    do s over actives
      if s["token"] > winner["token"] then winner = s
    end
    do s over actives
      if s \== winner then do
        s["state"] = "Standby"; s["synced"] = .false
        events~append(s["name"] "stale active fenced on heal; resync required")
        return s["name"] "stale active fenced; "winner["name"] -
          "keeps epoch" fence~epoch "; resync before SSO"
      end
    end
  end
  return "heartbeat healed to" name
::method failActive
  expose sups
  act = self~activeName
  if act = "" then return "% No active supervisor"
  sups[act]["up"] = .false; sups[act]["state"] = "Down"
  return act "failed (power/card); standby promotes on tick"
::method advanceTick
  expose tick sups hold downSince fence witness events
  tick = tick + 1; out = .array~new
  act = self~activeName
  /* heartbeat partition: standby cannot see active */
  do n over sups~allIndexes~sort
    s = sups[n]
    if s["state"] = "Standby", s["up"], \s["heartbeat"] then do
      if downSince < 0 then downSince = tick
      if tick - downSince >= hold then do
        s["state"] = "Active"
        if witness~hasIndex(n) then s["token"] = fence~claim(n)
        events~append("tick" tick n "promoted Active (heartbeat lost)")
        out~append(n "promoted Active; old active isolated (split-brain fenced)")
        downSince = -1
      end
    end
  end
  if act = "" then do
    do n over sups~allIndexes~sort
      s = sups[n]
      if s["state"] = "Standby", s["up"] then do
        s["state"] = "Active"
        if witness~hasIndex(n) then s["token"] = fence~claim(n)
        events~append("tick" tick n "promoted Active (active failed)")
        out~append(n "promoted Active after failure")
        leave
      end
    end
  end
  return out
::method show
  expose chassis mode sups tick fence
  o = "Redundancy" chassis "mode" mode "tick" tick fence~show
  do n over sups~allIndexes~sort
    s = sups[n]
    o = o || "0a"x || n "priority" s["priority"] "version" s["version"] -
      "state" s["state"] "synced" s["synced"] "token" s["token"]
  end
  return o

::requires "CiscoSwitch.cls"
