/* Cloud.cls - emulated common cloud, v1.5.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Provider-neutral model; dialects in Providers.cls. Deterministic
   ticks, journal of who did what, freeze/thaw, fault injection,
   named refusals - nothing silently succeeds. In-process only:
   no sockets, no real cloud, payloads are tokens. */

::class Cloud public
::method init
  expose provider account region actor tick seq journal vpcs subnets -
    routeTables igws nats sgs nacls instances lbs zones buckets -
    iamUsers iamRoles iamPolicies faults quotas flows dnsCache -
    behaviours compartments fwRules sharedVpcHost clockSkew trusted vpns -
    hitCounts apiCalls throttleAfter staleInv staleTick pageTokens
  use arg provider, account, region, actor
  if provider = "" then provider = "common"
  if account = "" then account = "acct-1"
  if region = "" then region = "region-1"
  if actor = "" then actor = "admin"
  tick = 0; seq = 0; journal = .array~new
  vpcs = .directory~new; subnets = .directory~new
  routeTables = .directory~new; igws = .directory~new
  nats = .directory~new; sgs = .directory~new; nacls = .directory~new
  instances = .directory~new; lbs = .directory~new; zones = .directory~new
  buckets = .directory~new; iamUsers = .directory~new
  iamRoles = .directory~new; iamPolicies = .directory~new
  faults = .directory~new; quotas = .directory~new
  flows = .directory~new; dnsCache = .directory~new
  behaviours = .directory~new; compartments = .directory~new
  fwRules = .array~new; sharedVpcHost = ""; clockSkew = 0; trusted = .array~new
  vpns = .directory~new
  hitCounts = .directory~new; apiCalls = 0; throttleAfter = 0
  staleInv = .nil; staleTick = -1; pageTokens = .directory~new
  quotas["instances"] = 20; quotas["vpcs"] = 5; quotas["buckets"] = 10

::method provider; expose provider; return provider
::method account; expose account; return account
::method region; expose region; return region
::method actor; expose actor; return actor
::method setActor; expose actor; use arg actor; return "actor" actor
::method tickNow; expose tick; return tick
::method journal; expose journal; return journal~copy
::method advanceTick
  expose tick dnsCache; use arg n
  if \arg(1,"E") | n = "" then n = 1
  tick = tick + n
  return "tick" tick

::method log
  expose journal tick seq actor; use arg action
  seq = seq + 1
  journal~append(seq"|t="tick"|"actor"|"action)
  return seq

::method refuse
  use arg why
  return "% REFUSED" why

/* ---- IP helpers (class methods, pure) ---- */
::method ipNum class
  numeric digits 20
  use arg ip
  parse var ip a "." b "." c "." d
  if \a~datatype("W") | \b~datatype("W") | \c~datatype("W") | -
     \d~datatype("W") then return -1
  if a > 255 | b > 255 | c > 255 | d > 255 then return -1
  return ((a * 256 + b) * 256 + c) * 256 + d
::method inCidr class
  numeric digits 20
  use arg ip, cidr
  parse var cidr net "/" bits
  if bits = "" then bits = 32
  n = self~ipNum(ip); m = self~ipNum(net)
  if n < 0 | m < 0 then return .false
  if bits = 0 then return .true
  div = 2 ** (32 - bits)
  return (n % div) = (m % div)
::method validCidr class
  use arg cidr
  parse var cidr net "/" bits
  if self~ipNum(net) < 0 then return .false
  if bits = "" | \bits~datatype("W") | bits < 0 | bits > 32 then -
    return .false
  return .true

::method cidrRange class
  numeric digits 20
  use arg cidr
  parse var cidr net "/" bits
  if bits = "" then bits = 32
  n = self~ipNum(net)
  if n < 0 then return ""
  size = 2 ** (32 - bits)
  lo = n - (n // size)
  return lo (lo + size - 1)
::method cidrOverlaps class
  use arg a, b
  parse value self~cidrRange(a) with alo ahi
  parse value self~cidrRange(b) with blo bhi
  if alo = "" | blo = "" then return .false
  return alo <= bhi & blo <= ahi

/* CLI options by name, any order: --opt value and --opt=value.
   allowed/required are space lists of option names (no dashes);
   a name ending in ! in allowed is a flag (value optional).
   Returns a directory: option -> value, _pos -> array of
   positionals, _error -> "" or a named refusal. Unknown options,
   missing values and missing required options are refused by
   name, never silently ignored or misparsed positionally. */
::method parseCliOptions
  use arg rest, allowed, required
  opts = .directory~new; opts["_pos"] = .array~new; opts["_error"] = ""
  toks = rest~makearray(" ")
  i = 1
  do while i <= toks~items
    t = toks[i]
    if t = "" then do; i = i + 1; iterate; end
    if t~left(2) = "--" then do
      parse var t "--" name "=" value
      flag = .false
      if allowed~wordpos(name"!") > 0 then flag = .true
      else if allowed~wordpos(name) = 0 then do
        opts["_error"] = self~refuse("unknown-option --"name -
          "allowed:" allowed)
        return opts
      end
      if value = "" then do
        if i < toks~items, toks[i+1]~left(2) \= "--" then do
          value = toks[i+1]; i = i + 1
        end
        else if flag then value = "true"
        else do
          opts["_error"] = self~refuse("missing-value --"name)
          return opts
        end
      end
      opts[name] = value
    end
    else opts["_pos"]~append(t)
    i = i + 1
  end
  do w = 1 to required~words
    name = required~word(w)
    if opts[name] = .nil then do
      opts["_error"] = self~refuse("missing-option --"name "required")
      return opts
    end
  end
  return opts
::method optOr
  /* first present of a space list of option names, else "" */
  use arg opts, names
  do w = 1 to names~words
    v = opts[names~word(w)]
    if v \= .nil then return v
  end
  return ""

/* ---- network construction ---- */
::method createVpc
  expose vpcs routeTables quotas
  use arg name, cidr
  if vpcs[name] \= .nil then return self~refuse("vpc-exists" name)
  if \.Cloud~validCidr(cidr) then return self~refuse("bad-cidr" cidr)
  if vpcs~items >= quotas["vpcs"] then -
    return self~refuse("quota-exceeded vpcs limit" quotas["vpcs"])
  v = .directory~new
  v["name"] = name; v["cidr"] = cidr; v["mainRouteTable"] = name"-main-rt"
  vpcs[name] = v
  rt = .directory~new
  rt["name"] = name"-main-rt"; rt["vpc"] = name; rt["routes"] = .array~new
  routeTables[rt["name"]] = rt
  x = self~log("create-vpc" name cidr)
  return "OK vpc" name cidr "main-route-table" rt["name"]

::method createSubnet
  expose vpcs subnets nacls
  use arg name, vpc, cidr, az, public
  if vpcs[vpc] = .nil then return self~refuse("no-vpc" vpc)
  if subnets[name] \= .nil then return self~refuse("subnet-exists" name)
  if \.Cloud~validCidr(cidr) then return self~refuse("bad-cidr" cidr)
  parse var cidr net "/" bits
  vpcCidr = vpcs[vpc]["cidr"]; parse var vpcCidr . "/" vpcBits
  if bits < vpcBits | \.Cloud~inCidr(net, vpcs[vpc]["cidr"]) then -
    return self~refuse("subnet-outside-vpc" cidr "not in" vpcs[vpc]["cidr"])
  do other over subnets~allIndexes
    if subnets[other]["vpc"] = vpc, -
       .Cloud~cidrOverlaps(cidr, subnets[other]["cidr"]) then -
      return self~refuse("subnet-cidr-overlap" cidr "overlaps" -
        other subnets[other]["cidr"] "in vpc" vpc)
  end
  if az = "" then az = "az-a"
  s = .directory~new
  s["name"] = name; s["vpc"] = vpc; s["cidr"] = cidr; s["az"] = az
  s["public"] = (public = "public")
  s["routeTable"] = ""          /* "" = falls back to main RT: the trap */
  s["nacl"] = vpc"-default-nacl"
  subnets[name] = s
  if nacls[s["nacl"]] = .nil then do
    n = .directory~new
    n["name"] = s["nacl"]; n["rules"] = .array~new
    /* default NACL: allow all both ways (AWS/OCI shape) */
    n["rules"]~append("100 allow in all 0.0.0.0/0 0-65535")
    n["rules"]~append("100 allow out all 0.0.0.0/0 0-65535")
    nacls[s["nacl"]] = n
  end
  x = self~log("create-subnet" name vpc cidr az public)
  return "OK subnet" name cidr az public

::method createRouteTable
  expose vpcs routeTables; use arg name, vpc
  if vpcs[vpc] = .nil then return self~refuse("no-vpc" vpc)
  if routeTables[name] \= .nil then return self~refuse("rt-exists" name)
  rt = .directory~new
  rt["name"] = name; rt["vpc"] = vpc; rt["routes"] = .array~new
  routeTables[name] = rt
  x = self~log("create-route-table" name vpc)
  return "OK route-table" name

::method associateRouteTable
  expose subnets routeTables; use arg subnet, rt
  if subnets[subnet] = .nil then return self~refuse("no-subnet" subnet)
  if routeTables[rt] = .nil then return self~refuse("no-route-table" rt)
  subnets[subnet]["routeTable"] = rt
  x = self~log("associate-route-table" subnet rt)
  return "OK" subnet "->" rt

::method effectiveRouteTable
  expose subnets vpcs routeTables; use arg subnet
  s = subnets[subnet]
  if s = .nil then return .nil
  if s["routeTable"] \= "" then return routeTables[s["routeTable"]]
  return routeTables[vpcs[s["vpc"]]["mainRouteTable"]]

::method addRoute
  expose routeTables; use arg rt, cidr, target
  if routeTables[rt] = .nil then return self~refuse("no-route-table" rt)
  if \.Cloud~validCidr(cidr) then return self~refuse("bad-cidr" cidr)
  routeTables[rt]["routes"]~append(cidr "->" target)
  x = self~log("add-route" rt cidr target)
  return "OK route" rt cidr "->" target

::method routeFor
  /* longest-prefix match in subnet's effective RT; "" if none.
     Local VPC route is implicit. Blackhole fault wins. */
  expose faults subnets vpcs
  use arg subnet, dstIp
  s = subnets[subnet]
  if s = .nil then return ""
  if faults["route-blackhole:"subnet] \= .nil then return "blackhole"
  if .Cloud~inCidr(dstIp, vpcs[s["vpc"]]["cidr"]) then return "local"
  rt = self~effectiveRouteTable(subnet)
  best = ""; bestBits = -1
  do r over rt["routes"]
    parse var r cidr "->" target
    target = target~strip
    parse var cidr net "/" bits
    if .Cloud~inCidr(dstIp, cidr), bits > bestBits then do
      best = target; bestBits = bits
    end
  end
  return best

::method createIgw
  expose igws vpcs; use arg name, vpc
  if igws[name] \= .nil then return self~refuse("igw-exists" name)
  g = .directory~new
  g["name"] = name; g["vpc"] = ""; g["attached"] = .false
  igws[name] = g
  x = self~log("create-igw" name)
  if vpc \= "" then return self~attachIgw(name, vpc)
  return "OK igw" name "detached"

::method attachIgw
  expose igws vpcs; use arg name, vpc
  if igws[name] = .nil then return self~refuse("no-igw" name)
  if vpcs[vpc] = .nil then return self~refuse("no-vpc" vpc)
  if igws[name]["attached"], igws[name]["vpc"] \= vpc then -
    return self~refuse("igw-attached-elsewhere" name igws[name]["vpc"])
  igws[name]["attached"] = .true; igws[name]["vpc"] = vpc
  x = self~log("attach-igw" name vpc)
  return "OK igw" name "attached" vpc

::method detachIgw
  expose igws; use arg name
  if igws[name] = .nil then return self~refuse("no-igw" name)
  igws[name]["attached"] = .false; igws[name]["vpc"] = ""
  x = self~log("detach-igw" name)
  return "OK igw" name "detached (public subnets now dark)"

::method createNat
  expose nats subnets; use arg name, subnet
  if subnets[subnet] = .nil then return self~refuse("no-subnet" subnet)
  if nats[name] \= .nil then return self~refuse("nat-exists" name)
  n = .directory~new
  n["name"] = name; n["subnet"] = subnet; n["portsUsed"] = 0
  n["portsMax"] = 65536
  nats[name] = n
  x = self~log("create-nat" name subnet)
  /* Faithful trap: NAT in a private subnet is created happily and
     simply never works. No helpful warning at create time. */
  return "OK nat" name "in" subnet


/* ---- v1.5: VPN gateway, return path to own network (REQ-00016447) ---- */
::method createVpnGateway
  expose vpns vpcs; use arg name, vpc
  if vpns[name] \= .nil then return self~refuse("vpn-exists" name)
  if vpc \= "", vpcs[vpc] = .nil then return self~refuse("no-vpc" vpc)
  g = .directory~new
  g["name"] = name; g["vpc"] = vpc; g["attached"] = (vpc \= "")
  g["remote"] = ""; g["tunnel"] = "down"
  vpns[name] = g
  x = self~log("create-vpn-gateway" name vpc)
  return "OK vpn-gateway" name vpc
::method attachVpnGateway
  expose vpns vpcs; use arg name, vpc
  if vpns[name] = .nil then return self~refuse("no-vpn-gateway" name)
  if vpcs[vpc] = .nil then return self~refuse("no-vpc" vpc)
  vpns[name]["vpc"] = vpc; vpns[name]["attached"] = .true
  x = self~log("attach-vpn-gateway" name vpc)
  return "OK vpn-gateway" name "attached" vpc
::method createVpnConnection
  /* remoteCidr is the customer's own network; tunnel carries both
     ways: cloud machines may OPEN connections back to it. */
  expose vpns trusted; use arg name, remoteCidr
  if vpns[name] = .nil then return self~refuse("no-vpn-gateway" name)
  if \.Cloud~validCidr(remoteCidr) then return self~refuse("bad-cidr" remoteCidr)
  if \vpns[name]["attached"] then -
    return self~refuse("vpn-gateway-detached" name "attach it to the VPC first")
  vpns[name]["remote"] = remoteCidr; vpns[name]["tunnel"] = "up"
  trusted~append(remoteCidr)
  x = self~log("create-vpn-connection" name remoteCidr)
  return "OK vpn-connection" name "remote" remoteCidr "tunnel up"
::method vpnForRemote
  expose vpns faults; use arg ip
  do n over vpns~allIndexes
    g = vpns[n]
    if g["attached"], g["remote"] \= "", .Cloud~inCidr(ip, g["remote"]) then do
      if faults["vpn-tunnel-down:"n] = .nil, g["tunnel"] = "up" then return n
    end
  end
  return ""
::method vpnDownForRemote
  /* gateway whose remote network covers ip but whose tunnel is
     down: that network can reach the cloud no more than the cloud
     can reach it. "" if an up tunnel covers ip, or none does. */
  expose vpns faults; use arg ip
  if self~vpnForRemote(ip) \= "" then return ""
  do n over vpns~allIndexes
    g = vpns[n]
    if g["remote"] \= "", .Cloud~inCidr(ip, g["remote"]), -
       (faults["vpn-tunnel-down:"n] \= .nil | g["tunnel"] \= "up") then -
      return n
  end
  return ""
::method ephemeralFor
  numeric digits 20
  use arg opener, peer, sport
  return 49152 + (self~digestOf(opener":"peer":"sport)~x2d // 16384)
::method recordFlow
  expose flows tick; use arg opener, peer, sport
  eph = self~ephemeralFor(opener, peer, sport)
  flows[opener":"peer":"sport":"eph] = tick
  return eph
::method isEstablishedReturn
  /* stateful SG/NAT: reply to exact ephemeral port the cloud
     machine opened from needs no ingress rule; any other inbound
     port is a new connection and SG-gated. */
  expose flows; use arg srcIp, dstIp, port
  do k over flows~allIndexes
    parse var k opener ":" peer ":" sport ":" eph
    if opener = dstIp, peer = srcIp, eph = port then return sport
  end
  return ""
::method openConnection
  /* machine in cloud opens connection back to own network */
  expose instances; use arg instance, dstIp, proto, port
  if instances[instance] = .nil then return self~refuse("no-instance" instance)
  if proto = "" then proto = "tcp"
  return self~evaluate(instances[instance]["privateIp"], dstIp, proto, port)
::method domainReplication
  /* second DC in cloud replicating with on-prem DC: every AD port
     must open cloud->onprem, return stateful. Named per port.
     Port 135 is only the RPC endpoint mapper: replication then
     moves to a dynamic RPC port (default 49152-65535), so the
     whole range must be open or controllers fail with error 1722
     (RPC server unavailable) despite the nine fixed ports being
     open -- the classic AD firewall mistake. Pass rpcRange to
     model a restricted/static NTDS RPC port ("50000") or the
     legacy range ("1024-5000"). */
  expose instances; use arg instance, dcIp, rpcRange = "49152-65535"
  if instances[instance] = .nil then return self~refuse("no-instance" instance)
  if rpcRange = "" then rpcRange = "49152-65535"
  parse var rpcRange rpcLo "-" rpcHi
  if rpcHi = "" then rpcHi = rpcLo
  if \rpcLo~datatype("W") | \rpcHi~datatype("W") | -
     rpcLo < 1 | rpcHi > 65535 | rpcLo > rpcHi then -
    return self~refuse("bad-rpc-range" rpcRange)
  ports = "53 88 135 389 445 464 636 3268 3269"
  out = .array~new; ok = .true
  do port over ports~makearray(" ")
    v = self~openConnection(instance, dcIp, "tcp", port)
    out~append("port" port v)
    if v~left(5) \= "ALLOW" then ok = .false
  end
  v = self~rpcRangeVerdict(instance, dcIp, rpcLo, rpcHi)
  out~append("rpc-dynamic" rpcRange v)
  if v~left(5) \= "ALLOW" then ok = .false
  if ok then out~append("REPLICATION-OK" instance "->" dcIp -
    "domain copy can flow, return stateful")
  else out~append("REPLICATION-BLOCKED" instance "->" dcIp -
    "second controller never gets its copy of the domain")
  return out~makestring("L", "0A"x)
::method rpcRangeVerdict
  /* Is every port in [lo,hi] open cloud->dcIp? SG/NACL rules are
     port ranges, so verdicts only change at rule boundaries:
     probe lo and each boundary inside the range, exactly. */
  expose instances subnets sgs nacls; use arg instance, dcIp, lo, hi
  points = .directory~new; points[lo] = 1
  inst = instances[instance]
  if inst["sg"] \= "", sgs[inst["sg"]] \= .nil then -
    do r over sgs[inst["sg"]]["out"]
      parse var r action rproto cidr ports
      if rproto = "all" | rproto = "tcp" then -
        x = self~addRangePoints(points, ports, lo, hi)
    end
  nacl = subnets[inst["subnet"]]["nacl"]
  if nacl \= "", nacls[nacl] \= .nil then -
    do r over nacls[nacl]["rules"]
      parse var r num action rdir rproto cidr ports
      if rdir = "out", (rproto = "all" | rproto = "tcp") then -
        x = self~addRangePoints(points, ports, lo, hi)
    end
  sorted = .array~new
  do p over points~allIndexes; sorted~append(p); end
  do i = 2 to sorted~items
    p = sorted[i]; j = i - 1
    do while j >= 1, sorted[j] > p
      sorted[j + 1] = sorted[j]; j = j - 1
    end
    sorted[j + 1] = p
  end
  do p over sorted
    v = self~openConnection(instance, dcIp, "tcp", p)
    if v~left(5) \= "ALLOW" then -
      return "DROP rpc-dynamic-blocked" lo"-"hi -
        "first-blocked-port" p v -
        "error-1722 rpc-server-unavailable after endpoint-mapper 135"
  end
  return "ALLOW rpc-dynamic" lo"-"hi "whole range open"
::method addRangePoints
  use arg points, ports, lo, hi
  parse var ports rlo "-" rhi
  if rhi = "" then rhi = rlo
  if \rlo~datatype("W") | \rhi~datatype("W") then return ""
  if rlo > lo, rlo <= hi then points[rlo] = 1
  if rhi >= lo, rhi < hi then points[rhi + 1] = 1
  return ""

/* ---- firewall: security groups (stateful) + NACLs (stateless) ---- */
::method createSg
  expose sgs vpcs; use arg name, vpc
  if vpcs[vpc] = .nil then return self~refuse("no-vpc" vpc)
  if sgs[name] \= .nil then return self~refuse("sg-exists" name)
  g = .directory~new
  g["name"] = name; g["vpc"] = vpc; g["in"] = .array~new
  g["out"] = .array~new
  /* default egress allow-all, ingress deny-all (AWS shape) */
  g["out"]~append("allow all 0.0.0.0/0 0-65535")
  sgs[name] = g
  x = self~log("create-sg" name vpc)
  return "OK sg" name "ingress-default-deny egress-allow-all"

::method sgRule
  expose sgs; use arg name, dir, action, proto, cidr, ports
  if sgs[name] = .nil then return self~refuse("no-sg" name)
  if dir \= "in", dir \= "out" then return self~refuse("bad-direction" dir)
  if action \= "allow" then -
    return self~refuse("sg-allow-only security groups have no deny rules")
  if cidr~left(3) \= "sg:", \.Cloud~validCidr(cidr) then -
    return self~refuse("bad-cidr" cidr)
  sgs[name][dir]~append(action proto cidr ports)
  x = self~log("sg-rule" name dir action proto cidr ports)
  return "OK sg" name dir proto cidr ports

::method sgDeleteRule
  expose sgs; use arg name, dir, proto, cidr, ports
  if sgs[name] = .nil then return self~refuse("no-sg" name)
  want = "allow" proto cidr ports
  a = sgs[name][dir]
  do i = 1 to a~items
    if a[i] = want then do
      a~delete(i)
      x = self~log("sg-delete-rule" name dir proto cidr ports)
      return "OK deleted" want "from" name dir
    end
  end
  return self~refuse("no-such-sg-rule" want)

::method sgAllows
  expose sgs; use arg name, dir, proto, peerIp, port
  g = sgs[name]
  if g = .nil then return .false
  do r over g[dir]
    parse var r action rproto cidr ports
    if rproto \= "all", rproto \= proto then iterate
    if cidr~left(3) = "sg:" then do
      peer = self~findInstanceByIp(peerIp)
      if peer = .nil then iterate
      if peer["sg"] \= cidr~substr(4) then iterate
    end
    else if \.Cloud~inCidr(peerIp, cidr) then iterate
    parse var ports lo "-" hi
    if hi = "" then hi = lo
    if port >= lo, port <= hi then do
      x = self~recordHit("sg|"name"|"dir"|"r)
      return .true
    end
  end
  return .false

::method createNacl
  expose nacls subnets; use arg name, subnet
  if nacls[name] \= .nil then return self~refuse("nacl-exists" name)
  n = .directory~new
  n["name"] = name; n["rules"] = .array~new
  nacls[name] = n
  if subnet \= "" then do
    if subnets[subnet] = .nil then return self~refuse("no-subnet" subnet)
    subnets[subnet]["nacl"] = name
  end
  x = self~log("create-nacl" name subnet)
  return "OK nacl" name "implicit-deny-both-ways"

::method naclRule
  expose nacls; use arg name, num, action, dir, proto, cidr, ports
  if nacls[name] = .nil then return self~refuse("no-nacl" name)
  nacls[name]["rules"]~append(num action dir proto cidr ports)
  x = self~log("nacl-rule" name num action dir proto cidr ports)
  return "OK nacl" name num action dir proto cidr ports

::method naclAllows
  /* stateless, lowest rule number wins, implicit deny at end */
  expose nacls; use arg name, dir, proto, peerIp, port
  n = nacls[name]
  if n = .nil then return .true
  best = ""; bestNum = 999999; bestRule = ""
  do r over n["rules"]
    parse var r num action rdir rproto cidr ports
    if rdir \= dir then iterate
    if rproto \= "all", rproto \= proto then iterate
    if cidr~left(3) = "sg:" then do
      peer = self~findInstanceByIp(peerIp)
      if peer = .nil then iterate
      if peer["sg"] \= cidr~substr(4) then iterate
    end
    else if \.Cloud~inCidr(peerIp, cidr) then iterate
    parse var ports lo "-" hi
    if hi = "" then hi = lo
    if port < lo | port > hi then iterate
    if num < bestNum then do
      bestNum = num; best = action; bestRule = r
    end
  end
  if bestRule \= "" then x = self~recordHit("nacl|"name"|"bestRule)
  return best = "allow"

/* ---- instances / VMs ---- */
::method createInstance
  expose instances subnets sgs quotas faults
  use arg name, subnet, privateIp, sg, az, kind
  if instances[name] \= .nil then return self~refuse("instance-exists" name)
  if subnets[subnet] = .nil then return self~refuse("no-subnet" subnet)
  if sg \= "", sgs[sg] = .nil then return self~refuse("no-sg" sg)
  if instances~items >= quotas["instances"] then -
    return self~refuse("quota-exceeded instances limit" quotas["instances"] -
      "(request a quota increase)")
  if faults["region-evacuation"] \= .nil then -
    return self~refuse("region-evacuating no new instances")
  if az = "" then az = subnets[subnet]["az"]
  if privateIp = "" then privateIp = "10.0.0.50"
  if \.Cloud~inCidr(privateIp, subnets[subnet]["cidr"]) then -
    return self~refuse("ip-outside-subnet" privateIp subnets[subnet]["cidr"])
  do other over instances~allIndexes
    if instances[other]["subnet"] = subnet, -
       instances[other]["privateIp"] = privateIp then -
      return self~refuse("duplicate-private-ip" privateIp -
        "already used by" other "in subnet" subnet)
  end
  i = .directory~new
  i["name"] = name; i["subnet"] = subnet; i["privateIp"] = privateIp
  i["publicIp"] = ""; i["sg"] = sg; i["az"] = az
  i["kind"] = kind; if kind = "" then i["kind"] = "instance"
  i["state"] = "running"; i["tags"] = .array~new
  i["certExpiryTick"] = 100000; i["behaviour"] = ""
  instances[name] = i
  x = self~log("create-instance" name subnet privateIp sg az i["kind"])
  return "OK instance" name privateIp "in" subnet az

::method instance; expose instances; use arg name; return instances[name]
::method assignPublicIp
  expose instances; use arg name, ip
  if instances[name] = .nil then return self~refuse("no-instance" name)
  instances[name]["publicIp"] = ip
  x = self~log("assign-public-ip" name ip)
  return "OK" name "public" ip
::method stopInstance
  expose instances; use arg name
  if instances[name] = .nil then return self~refuse("no-instance" name)
  instances[name]["state"] = "stopped"
  x = self~log("stop-instance" name)
  return "OK stopped" name
::method startInstance
  expose instances faults; use arg name
  if instances[name] = .nil then return self~refuse("no-instance" name)
  if faults["az-outage:"instances[name]["az"]] \= .nil then -
    return self~refuse("az-outage" instances[name]["az"] "cannot start" name)
  instances[name]["state"] = "running"
  x = self~log("start-instance" name)
  return "OK running" name
::method tagInstance
  expose instances; use arg name, tag
  if instances[name] = .nil then return self~refuse("no-instance" name)
  instances[name]["tags"]~append(tag)
  x = self~log("tag-instance" name tag)
  return "OK tagged" name tag
::method setQuota
  expose quotas; use arg what, n
  quotas[what] = n
  x = self~log("set-quota" what n)
  return "OK quota" what n

/* ---- describe (read-only; unknown names refused by name) ---- */
::method describeSecurityGroups
  expose sgs; use arg name
  if name \= "", sgs[name] = .nil then -
    return self~refuse("no-sg" name)
  L = .array~new
  do n over self~sortedKeys(sgs)
    if name \= "", n \= name then iterate
    g = sgs[n]
    L~append("security-group" n "vpc" g["vpc"])
    do r over g["in"]; L~append("  ingress" r); end
    do r over g["out"]; L~append("  egress" r); end
  end
  if L~items = 0 then return "security-groups none"
  return L~makestring("L", "0A"x)
::method describeInstances
  expose instances; use arg name
  if name \= "", instances[name] = .nil then -
    return self~refuse("no-instance" name)
  L = .array~new
  do n over self~sortedKeys(instances)
    if name \= "", n \= name then iterate
    i = instances[n]
    L~append("instance" n i["kind"] i["state"] "subnet" i["subnet"] -
      "private" i["privateIp"] "public" i["publicIp"] -
      "sg" i["sg"] "az" i["az"])
  end
  if L~items = 0 then return "instances none"
  return L~makestring("L", "0A"x)
::method describeRouteTables
  expose routeTables subnets; use arg name
  if name \= "", routeTables[name] = .nil then -
    return self~refuse("no-route-table" name)
  L = .array~new
  do n over self~sortedKeys(routeTables)
    if name \= "", n \= name then iterate
    rt = routeTables[n]
    L~append("route-table" n "vpc" rt["vpc"])
    do r over rt["routes"]; L~append("  route" r); end
    do sn over self~sortedKeys(subnets)
      if subnets[sn]["routeTable"] = n then -
        L~append("  associated" sn)
      else if subnets[sn]["routeTable"] = "", -
              self~effectiveRouteTable(sn)["name"] = n then -
        L~append("  associated" sn "(main-table fallback)")
    end
  end
  if L~items = 0 then return "route-tables none"
  return L~makestring("L", "0A"x)

::method findInstanceByIp
  expose instances; use arg ip
  do name over instances~allIndexes
    i = instances[name]
    if i["privateIp"] = ip | i["publicIp"] = ip then return i
  end
  return .nil

/* ---- packet evaluation: the glass box ---- */
::method evaluate
  /* evaluate(srcIp, dstIp, proto, port) -> ALLOW/DROP + named reason.
     Inbound to an instance, outbound from one, or instance to
     instance. Every hop that can kill it names itself. */
  expose instances subnets igws nats faults flows tick clockSkew trusted vpns
  use arg srcIp, dstIp, proto, port
  if proto = "" then proto = "tcp"
  if port = "" then port = 443
  dst = self~findInstanceByIp(dstIp)
  src = self~findInstanceByIp(srcIp)
  if dst = .nil, src = .nil then -
    return "DROP no-such-address" dstIp "in this cloud"
  if dst \= .nil then do
    if dst["state"] \= "running" then -
      return "DROP instance-not-running" dst["name"] dst["state"]
    if faults["az-outage:"dst["az"]] \= .nil then -
      return "DROP az-outage" dst["az"] dst["name"] "unreachable"
    if faults["region-evacuation"] \= .nil then -
      return "DROP region-evacuating" dst["name"]
    dsub = subnets[dst["subnet"]]
    if src = .nil then do
      /* tunnel down is down both ways: trusted-network entry and
         established flows do not carry home traffic in either */
      downVpn = self~vpnDownForRemote(srcIp)
      if downVpn \= "" then -
        return "DROP vpn-tunnel-down" downVpn -
          "own network cannot reach cloud while tunnel is down"
    end
    trustedSrc = .false
    do tnet over trusted
      if .Cloud~inCidr(srcIp, tnet) then trustedSrc = .true
    end
    sameVpc = trustedSrc
    if self~vpnForRemote(srcIp) \= "" then sameVpc = .true
    established = self~isEstablishedReturn(srcIp, dstIp, port)
    if established \= "" then sameVpc = .true
    if src \= .nil then sameVpc = subnets[src["subnet"]]["vpc"] = dsub["vpc"]
    if \sameVpc then do
      /* from outside: needs public IP, IGW attached, route to IGW */
      if dst["publicIp"] \= dstIp then -
        return "DROP private-address-not-routable" dstIp -
          dst["name"] "has no public address on this path"
      route = self~routeFor(dst["subnet"], srcIp)
      if route = "blackhole" then -
        return "DROP route-blackhole" dst["subnet"]
      if route = "" then -
        return "DROP no-route-to-internet" dst["subnet"] -
          "effective route table has no default route (association forgotten?)"
      if route~left(4) = "nat:" then -
        return "DROP nat-is-outbound-only" route "cannot receive inbound"
      g = igws[route~substr(5)]
      if route~left(4) \= "igw:" | g = .nil | \g["attached"] then -
        return "DROP igw-detached-or-missing" route -
          "public subnet is dark"
    end
    /* NACL stateless: inbound on dst port, return on ephemeral */
    if \self~naclAllows(dsub["nacl"], "in", proto, srcIp, port) then -
      return "DROP nacl-inbound-deny" dsub["nacl"] proto port
    if \self~naclAllows(dsub["nacl"], "out", proto, srcIp, 49152) then -
      return "DROP nacl-return-deny" dsub["nacl"] -
        "stateless: ephemeral return ports not allowed"
    /* provider firewall hook (GCP priority rules etc) */
    fw = self~providerFirewall(srcIp, dst, proto, port)
    if fw \= "" then return fw
    if established = "", dst["sg"] \= "", -
       \self~sgAllows(dst["sg"], "in", proto, srcIp, port) then -
      return "DROP sg-ingress-deny" dst["sg"] proto port "from" srcIp
    if proto = "tcp", port = 443, -
       tick + clockSkew > dst["certExpiryTick"] then -
      return "DROP cert-expired" dst["name"] -
        "clock skew/expiry: tick" tick + clockSkew ">" dst["certExpiryTick"]
    x = self~recordFlow(srcIp, dstIp, port)
    if established \= "" then -
      return "ALLOW" proto port srcIp "->" dst["name"] dstIp -
        "established-return service-port" established "stateful-sg"
    return "ALLOW" proto port srcIp "->" dst["name"] dstIp -
      "sg" dst["sg"] "stateful-return-permitted"
  end
  /* outbound from instance to outside */
  if src["state"] \= "running" then -
    return "DROP instance-not-running" src["name"]
  if faults["az-outage:"src["az"]] \= .nil then -
    return "DROP az-outage" src["az"]
  ssub = subnets[src["subnet"]]
  if src["sg"] \= "", \self~sgAllows(src["sg"], "out", proto, dstIp, port) then -
    return "DROP sg-egress-deny" src["sg"]
  if \self~naclAllows(ssub["nacl"], "out", proto, dstIp, port) then -
    return "DROP nacl-outbound-deny" ssub["nacl"]
  if \self~naclAllows(ssub["nacl"], "in", proto, dstIp, 49152) then -
    return "DROP nacl-return-deny" ssub["nacl"] "ephemeral inbound"
  route = self~routeFor(src["subnet"], dstIp)
  if route = "blackhole" then return "DROP route-blackhole" src["subnet"]
  if route = "local" then do
    x = self~recordFlow(srcIp, dstIp, port)
    return "ALLOW local" dstIp
  end
  if route~left(4) = "vpn:" then do
    g = vpns[route~substr(5)]
    if g = .nil then return "DROP no-such-vpn-gateway" route
    if \g["attached"] | g["vpc"] \= ssub["vpc"] then -
      return "DROP vpn-gateway-detached" route "not attached to" ssub["vpc"]
    if g["remote"] = "" | \.Cloud~inCidr(dstIp, g["remote"]) then -
      return "DROP vpn-remote-mismatch" dstIp "not in" g["remote"]
    if faults["vpn-tunnel-down:"g["name"]] \= .nil | g["tunnel"] \= "up" then -
      return "DROP vpn-tunnel-down" g["name"] "return path to own network closed"
    x = self~recordFlow(srcIp, dstIp, port)
    x = self~log("open-connection" src["name"] dstIp proto port "via" route)
    return "ALLOW" proto port src["name"] "->" dstIp "via" route -
      "own-network ephemeral" self~ephemeralFor(srcIp, dstIp, port) "stateful-return-permitted"
  end
  if (.Cloud~inCidr(dstIp, "10.0.0.0/8") | -
      .Cloud~inCidr(dstIp, "172.16.0.0/12") | -
      .Cloud~inCidr(dstIp, "192.168.0.0/16")), -
     (route~left(4) = "nat:" | route~left(4) = "igw:") then -
    return "DROP private-destination-via-"route~left(3) dstIp -
      "own network needs a vpn: route, NAT/IGW cannot carry it back"
  if route = "" then -
    return "DROP no-route-to-internet" src["subnet"] -
      "private subnet with no NAT route, or association forgotten"
  if route~left(4) = "igw:" then do
    g = igws[route~substr(5)]
    if g = .nil | \g["attached"] then -
      return "DROP igw-detached-or-missing" route
    if src["publicIp"] = "" then -
      return "DROP no-public-ip" src["name"] -
        "IGW does no translation for private-only instances"
    x = self~recordFlow(srcIp, dstIp, port)
    return "ALLOW" proto port src["name"] "->" dstIp "via" route "stateful-return"
  end
  if route~left(4) = "nat:" then do
    n = nats[route~substr(5)]
    if n = .nil then return "DROP no-such-nat" route
    if faults["nat-exhaustion:"n["name"]] \= .nil | -
       n["portsUsed"] >= n["portsMax"] then -
      return "DROP nat-port-exhaustion" n["name"] -
        n["portsUsed"]"/"n["portsMax"] "ports"
    nroute = self~routeFor(n["subnet"], dstIp)
    if nroute~left(4) \= "igw:" then -
      return "DROP nat-has-no-internet-route" n["name"] "in" n["subnet"] -
        "(NAT gateway placed in a private subnet)"
    g = igws[nroute~substr(5)]
    if g = .nil | \g["attached"] then -
      return "DROP igw-detached-or-missing" nroute "behind NAT" n["name"]
    n["portsUsed"] = n["portsUsed"] + 1
    x = self~recordFlow(srcIp, dstIp, port)
    return "ALLOW" proto port src["name"] "->" dstIp "via" route -
      "ports" n["portsUsed"]"/"n["portsMax"] "stateful-return"
  end
  return "DROP unknown-route-target" route

::method providerFirewall
  /* hook: dialects override; "" = no opinion */
  return ""

::method request
  /* behavioural stub answer if the packet gets through */
  expose behaviours instances
  use arg srcIp, dstIp, proto, port, payload
  verdict = self~evaluate(srcIp, dstIp, proto, port)
  if verdict~left(5) \= "ALLOW" then return verdict
  dst = self~findInstanceByIp(dstIp)
  if dst = .nil then return verdict "| stub-internet answers" payload
  bname = dst["behaviour"]
  if bname \= "", behaviours[bname] \= .nil then -
    return verdict "|" behaviours[bname]~answer(self, dst, proto, port, payload)
  if port = 22 then return verdict "| ssh:" dst["name"] "login prompt (stub)"
  if port = 80 | port = 443 then -
    return verdict "| http 200 from" dst["name"] "(stub)"
  if proto = "icmp" then return verdict "| echo-reply" dst["name"]
  return verdict "| tcp open" dst["name"] port

::method registerBehaviour
  expose behaviours; use arg name, obj
  behaviours[name] = obj
  x = self~log("register-behaviour" name)
  return "OK behaviour" name
::method setBehaviour
  expose instances; use arg instance, bname
  if instances[instance] = .nil then return self~refuse("no-instance" instance)
  instances[instance]["behaviour"] = bname
  x = self~log("set-behaviour" instance bname)
  return "OK" instance "behaviour" bname

/* ---- load balancer, DNS, buckets, IAM ---- */
::method createLb
  expose lbs; use arg name, port
  if lbs[name] \= .nil then return self~refuse("lb-exists" name)
  l = .directory~new
  l["name"] = name; l["port"] = port; l["targets"] = .array~new
  l["next"] = 1; l["unhealthy"] = .directory~new
  lbs[name] = l
  x = self~log("create-lb" name port)
  return "OK lb" name port
::method lbAddTarget
  expose lbs instances; use arg lb, instance
  if lbs[lb] = .nil then return self~refuse("no-lb" lb)
  if instances[instance] = .nil then return self~refuse("no-instance" instance)
  lbs[lb]["targets"]~append(instance)
  x = self~log("lb-add-target" lb instance)
  return "OK" lb "+=" instance
::method lbRequest
  expose lbs instances faults
  use arg lb, srcIp
  l = lbs[lb]
  if l = .nil then return self~refuse("no-lb" lb)
  if l["targets"]~items = 0 then return "DROP lb-no-targets" lb
  do tries = 1 to l["targets"]~items
    t = l["targets"][l["next"]]
    l["next"] = l["next"] + 1
    if l["next"] > l["targets"]~items then l["next"] = 1
    i = instances[t]
    if i["state"] \= "running" then iterate
    if faults["az-outage:"i["az"]] \= .nil then iterate
    return self~request(srcIp, i["privateIp"], "tcp", l["port"], "GET /")
  end
  return "DROP lb-all-targets-unhealthy" lb

::method createZone
  expose zones; use arg name
  if zones[name] \= .nil then return self~refuse("zone-exists" name)
  z = .directory~new
  z["name"] = name; z["records"] = .directory~new
  zones[name] = z
  x = self~log("create-zone" name)
  return "OK zone" name
::method dnsRecord
  expose zones; use arg zone, host, ip, ttl
  if zones[zone] = .nil then return self~refuse("no-zone" zone)
  if ttl = "" then ttl = 300
  zones[zone]["records"][host] = ip ttl
  x = self~log("dns-record" zone host ip ttl)
  return "OK" host"."zone "->" ip "ttl" ttl
::method resolve
  expose zones dnsCache tick faults
  use arg zone, host
  key = zone"/"host
  cached = dnsCache[key]
  if cached \= .nil then do
    parse var cached ip expiry
    if tick < expiry then return ip "cached-until" expiry
    if faults["dns-stale"] \= .nil then -
      return ip "STALE ttl-expired-but-served (dns-stale fault)"
  end
  if zones[zone] = .nil then return "% REFUSED no-zone" zone
  rec = zones[zone]["records"][host]
  if rec = .nil then return "% NXDOMAIN" host"."zone
  parse var rec ip ttl
  dnsCache[key] = ip (tick + ttl)
  return ip "ttl" ttl

::method createBucket
  expose buckets quotas; use arg name, public
  if buckets[name] \= .nil then return self~refuse("bucket-exists" name)
  if buckets~items >= quotas["buckets"] then -
    return self~refuse("quota-exceeded buckets")
  b = .directory~new
  b["name"] = name; b["public"] = (public = "public")
  b["objects"] = .directory~new
  buckets[name] = b
  x = self~log("create-bucket" name public)
  return "OK bucket" name public
::method bucketPut
  expose buckets; use arg name, key, value
  if buckets[name] = .nil then return self~refuse("no-bucket" name)
  buckets[name]["objects"][key] = value
  x = self~log("bucket-put" name key)
  return "OK put" name"/"key
::method bucketGet
  expose buckets; use arg name, key, who
  if buckets[name] = .nil then return self~refuse("no-bucket" name)
  if who = "anonymous", \buckets[name]["public"] then -
    return "DROP bucket-private" name "anonymous denied"
  v = buckets[name]["objects"][key]
  if v = .nil then return "% REFUSED no-such-key" name"/"key
  return "OK" name"/"key "=" v "for" who
::method bucketSetPublic
  expose buckets; use arg name, public
  if buckets[name] = .nil then return self~refuse("no-bucket" name)
  buckets[name]["public"] = (public = "public")
  x = self~log("bucket-set-public" name public)
  return "OK bucket" name public

::method iamCreateUser
  expose iamUsers; use arg name
  if iamUsers[name] \= .nil then return self~refuse("user-exists" name)
  iamUsers[name] = .array~new
  x = self~log("iam-create-user" name)
  return "OK user" name
::method iamCreateRole
  expose iamRoles; use arg name
  if iamRoles[name] \= .nil then return self~refuse("role-exists" name)
  iamRoles[name] = .array~new
  x = self~log("iam-create-role" name)
  return "OK role" name
::method iamPolicy
  /* iamPolicy(name, effect, action, resource) e.g. allow s3:* * */
  expose iamPolicies; use arg name, effect, action, resource
  if effect \= "allow", effect \= "deny" then -
    return self~refuse("bad-effect" effect)
  if iamPolicies[name] = .nil then iamPolicies[name] = .array~new
  iamPolicies[name]~append(effect action resource)
  x = self~log("iam-policy" name effect action resource)
  return "OK policy" name effect action resource
::method iamAttach
  expose iamUsers iamRoles iamPolicies; use arg who, policy
  if iamPolicies[policy] = .nil then return self~refuse("no-policy" policy)
  if iamUsers[who] \= .nil then iamUsers[who]~append(policy)
  else if iamRoles[who] \= .nil then iamRoles[who]~append(policy)
  else return self~refuse("no-user-or-role" who)
  x = self~log("iam-attach" who policy)
  return "OK attached" policy "to" who
::method iamCan
  /* explicit deny wins; no allow = implicit deny, named */
  expose iamUsers iamRoles iamPolicies
  use arg who, action, resource
  attached = iamUsers[who]
  if attached = .nil then attached = iamRoles[who]
  if attached = .nil then return "DENY no-such-principal" who
  allowed = .false
  do p over attached
    do stmt over iamPolicies[p]
      parse var stmt effect paction presource
      if \self~wildMatch(paction, action) then iterate
      if \self~wildMatch(presource, resource) then iterate
      if effect = "deny" then -
        return "DENY explicit-deny" p action resource
      allowed = .true
    end
  end
  if allowed then return "ALLOW" who action resource
  return "DENY implicit-deny" who action resource "no policy allows it"
::method wildMatch
  use arg pattern, value
  if pattern = "*" then return .true
  if pattern~right(2) = ":*" then -
    return value~left(pattern~length - 1) = pattern~left(pattern~length - 1)
  return pattern = value

/* ---- audit, faults, freeze/thaw, replay ---- */
::method audit
  expose sgs buckets iamPolicies iamUsers iamRoles subnets instances nats
  out = .array~new
  do name over sgs~allIndexes
    do r over sgs[name]["in"]
      parse var r action proto cidr ports
      if cidr = "0.0.0.0/0" then do
        parse var ports lo "-" hi; if hi = "" then hi = lo
        if lo <= 22, hi >= 22 then -
          out~append("FINDING ssh-open-to-world sg" name proto ports)
        if lo <= 3389, hi >= 3389 then -
          out~append("FINDING rdp-open-to-world sg" name proto ports)
        if lo = 0, hi = 65535 then -
          out~append("FINDING all-ports-open-to-world sg" name)
      end
    end
  end
  do name over buckets~allIndexes
    if buckets[name]["public"] then -
      out~append("FINDING public-bucket" name "anonymous read")
  end
  do name over iamPolicies~allIndexes
    do stmt over iamPolicies[name]
      if stmt = "allow * *" then -
        out~append("FINDING iam-admin-star-star policy" name)
    end
  end
  do name over instances~allIndexes
    i = instances[name]
    if i["publicIp"] \= "", \subnets[i["subnet"]]["public"] then -
      out~append("FINDING public-ip-in-private-subnet" name -
        i["publicIp"] i["subnet"])
  end
  do name over nats~allIndexes
    n = nats[name]
    if \subnets[n["subnet"]]["public"] then -
      out~append("FINDING nat-in-private-subnet" name n["subnet"] -
        "egress will never work")
  end
  if out~items = 0 then out~append("OK no findings")
  return out

::method injectFault
  expose faults actor clockSkew
  use arg fault, target
  key = fault
  if target \= "" then key = fault":"target
  select
    when fault = "az-outage" then faults[key] = 1
    when fault = "route-blackhole" then faults[key] = 1
    when fault = "dns-stale" then faults[key] = 1
    when fault = "nat-exhaustion" then faults[key] = 1
    when fault = "vpn-tunnel-down" then faults[key] = 1
    when fault = "region-evacuation" then faults[key] = 1
    when fault = "clock-skew" then do
      faults[key] = 1
      if target~datatype("W") then clockSkew = target
      else clockSkew = 1000000
    end
    when fault = "sg-rule-deleted" then do
      /* target = sg/dir/proto/cidr/ports, deleted by another admin */
      parse var target sg "|" dir "|" proto "|" cidr "|" ports
      save = actor
      actor = "other-admin"
      r = self~sgDeleteRule(sg, dir, proto, cidr, ports)
      actor = save
      x = self~log("fault sg-rule-deleted-by-other-admin" target r)
      return "FAULT sg-rule-deleted" target r
    end
    when fault = "quota-exceeded" then do
      parse var target what "/" n
      if n = "" then n = 0
      x = self~setQuota(what, n)
      faults[key] = 1
    end
    otherwise return self~refuse("unknown-fault" fault)
  end
  x = self~log("fault-injected" key)
  return "FAULT" key "active"
::method clearFault
  expose faults clockSkew; use arg fault, target
  key = fault
  if target \= "" then key = fault":"target
  if faults[key] = .nil then return self~refuse("no-such-fault" key)
  faults~remove(key)
  if fault = "clock-skew" then clockSkew = 0
  x = self~log("fault-cleared" key)
  return "OK fault cleared" key
::method activeFaults
  expose faults
  a = faults~allIndexes; a~sort
  return a

::method sortedKeys
  use arg dir
  a = dir~allIndexes; a~sort; return a

::method freeze
  /* canonical text of model state (not journal): sorted, stable.
     thaw replays the journal embedded after the state digest. */
  expose provider account region tick vpcs subnets routeTables igws -
    nats sgs nacls instances lbs zones buckets iamUsers iamRoles -
    iamPolicies faults quotas journal fwRules compartments trusted vpns
  L = .array~new
  L~append("cloud" provider account region "tick" tick)
  do n over self~sortedKeys(vpcs)
    v = vpcs[n]; L~append("vpc" n v["cidr"] v["mainRouteTable"])
  end
  do n over self~sortedKeys(subnets)
    s = subnets[n]
    L~append("subnet" n s["vpc"] s["cidr"] s["az"] s["public"] -
      "rt="s["routeTable"] "nacl="s["nacl"])
  end
  do n over self~sortedKeys(routeTables)
    do r over routeTables[n]["routes"]; L~append("route" n r); end
  end
  do n over self~sortedKeys(igws)
    L~append("igw" n igws[n]["attached"] igws[n]["vpc"])
  end
  do n over self~sortedKeys(nats)
    L~append("nat" n nats[n]["subnet"])
  end
  do n over self~sortedKeys(sgs)
    do r over sgs[n]["in"]; L~append("sg-in" n r); end
    do r over sgs[n]["out"]; L~append("sg-out" n r); end
  end
  do n over self~sortedKeys(nacls)
    do r over nacls[n]["rules"]; L~append("nacl" n r); end
  end
  do n over self~sortedKeys(instances)
    i = instances[n]
    L~append("instance" n i["subnet"] i["privateIp"] i["publicIp"] -
      i["sg"] i["az"] i["kind"] i["state"] i["behaviour"])
  end
  do n over self~sortedKeys(lbs)
    L~append("lb" n lbs[n]["port"] lbs[n]["targets"]~makestring("L",","))
  end
  do n over self~sortedKeys(zones)
    do h over self~sortedKeys(zones[n]["records"])
      L~append("dns" n h zones[n]["records"][h])
    end
  end
  do n over self~sortedKeys(buckets)
    L~append("bucket" n buckets[n]["public"] -
      buckets[n]["objects"]~items "objects")
  end
  do n over self~sortedKeys(iamPolicies)
    do stmt over iamPolicies[n]; L~append("policy" n stmt); end
  end
  do n over self~sortedKeys(iamUsers)
    L~append("user" n iamUsers[n]~makestring("L",","))
  end
  do n over self~sortedKeys(iamRoles)
    L~append("role" n iamRoles[n]~makestring("L",","))
  end
  do n over self~sortedKeys(compartments)
    L~append("compartment" n compartments[n])
  end
  do r over fwRules; L~append("fwrule" r); end
  do r over trusted; L~append("trusted" r); end
  do n over self~sortedKeys(vpns)
    g = vpns[n]; L~append("vpn" n g["vpc"] g["attached"] g["remote"] g["tunnel"])
  end
  do n over self~sortedKeys(faults); L~append("fault" n); end
  do n over self~sortedKeys(quotas); L~append("quota" n quotas[n]); end
  state = L~makestring("L", "0A"x)
  return state || "0A"x || "digest" self~digestOf(state) || "0A"x || -
    "journal" journal~items || "0A"x || journal~makestring("L", "0A"x)

::method digestOf
  numeric digits 20
  use arg text
  h = 5381
  do i = 1 to text~length
    h = ((h * 33) + text~substr(i,1)~c2d) // 4294967296
  end
  return h~d2x(8)

::method stateDigest
  f = self~freeze
  parse var f . "0A"x"digest" d "0A"x .
  return d~strip

::method thaw class
  /* rebuild by replaying journal actions through command() */
  use arg frozen, cls
  lines = frozen~makearray("0A"x)
  first = lines[1]
  parse var first . provider account region . tick
  if cls = .nil then cls = .Cloud
  c = cls~new(account, region)
  inJournal = .false
  do l over lines
    if l~left(8) = "journal " then do; inJournal = .true; iterate; end
    if \inJournal then iterate
    parse var l seq "|t=" t "|" who "|" action
    c~setActor(who)
    /* faults and behaviours are not replayed as commands */
    if action~left(6) = "fault " | action~left(15) = "fault-injected" | -
       action~left(13) = "fault-cleared" | -
       action~left(18) = "register-behaviour" | -
       action~left(15) = "open-connection" then iterate
    c~command(action)
  end
  c~advanceTick(tick)
  return c

::method command
  /* generic DSL, also the journal replay form:
     create-vpc NAME CIDR | create-subnet NAME VPC CIDR AZ public|private
     create-igw NAME [VPC] | attach-igw NAME VPC | detach-igw NAME
     create-nat NAME SUBNET | create-route-table NAME VPC
     associate-route-table SUBNET RT | add-route RT CIDR TARGET
     create-sg NAME VPC | sg-rule SG DIR allow PROTO CIDR PORTS
     sg-delete-rule SG DIR PROTO CIDR PORTS
     create-nacl NAME [SUBNET] | nacl-rule NAME NUM ACT DIR PROTO CIDR PORTS
     create-instance NAME SUBNET IP SG AZ KIND
     assign-public-ip NAME IP | stop-instance NAME | start-instance NAME
     tag-instance NAME TAG | set-quota WHAT N
     create-lb NAME PORT | lb-add-target LB INSTANCE
     create-zone NAME | dns-record ZONE HOST IP TTL
     create-bucket NAME [public] | bucket-put NAME KEY VALUE
     bucket-set-public NAME public|private
     iam-create-user NAME | iam-create-role NAME
     iam-policy NAME EFFECT ACTION RESOURCE | iam-attach WHO POLICY
     create-compartment NAME PARENT | fw-rule ... (dialects) */
  use arg cmd
  parse var cmd verb rest
  select
    when verb = "create-vpc" then do
      parse var rest a b; return self~createVpc(a, b); end
    when verb = "create-subnet" then do
      parse var rest a b c d e; return self~createSubnet(a,b,c,d,e); end
    when verb = "create-igw" then do
      parse var rest a b; return self~createIgw(a, b); end
    when verb = "attach-igw" then do
      parse var rest a b; return self~attachIgw(a, b); end
    when verb = "detach-igw" then return self~detachIgw(rest~strip)
    when verb = "create-nat" then do
      parse var rest a b; return self~createNat(a, b); end
    when verb = "create-route-table" then do
      parse var rest a b; return self~createRouteTable(a, b); end
    when verb = "associate-route-table" then do
      parse var rest a b; return self~associateRouteTable(a, b); end
    when verb = "add-route" then do
      parse var rest a b c; return self~addRoute(a, b, c); end
    when verb = "create-sg" then do
      parse var rest a b; return self~createSg(a, b); end
    when verb = "sg-rule" then do
      parse var rest a b c d e f; return self~sgRule(a,b,c,d,e,f); end
    when verb = "sg-delete-rule" then do
      parse var rest a b c d e; return self~sgDeleteRule(a,b,c,d,e); end
    when verb = "create-nacl" then do
      parse var rest a b; return self~createNacl(a, b); end
    when verb = "nacl-rule" then do
      parse var rest a b c d e f g; return self~naclRule(a,b,c,d,e,f,g); end
    when verb = "create-instance" then do
      parse var rest a b c d e f
      if f = "" then do; f = e; e = d; d = ""; end
      return self~createInstance(a,b,c,d,e,f); end
    when verb = "assign-public-ip" then do
      parse var rest a b; return self~assignPublicIp(a, b); end
    when verb = "stop-instance" then return self~stopInstance(rest~strip)
    when verb = "start-instance" then return self~startInstance(rest~strip)
    when verb = "tag-instance" then do
      parse var rest a b; return self~tagInstance(a, b); end
    when verb = "set-quota" then do
      parse var rest a b; return self~setQuota(a, b); end
    when verb = "create-lb" then do
      parse var rest a b; return self~createLb(a, b); end
    when verb = "lb-add-target" then do
      parse var rest a b; return self~lbAddTarget(a, b); end
    when verb = "create-zone" then return self~createZone(rest~strip)
    when verb = "dns-record" then do
      parse var rest a b c d; return self~dnsRecord(a,b,c,d); end
    when verb = "create-bucket" then do
      parse var rest a b; return self~createBucket(a, b); end
    when verb = "bucket-put" then do
      parse var rest a b c; return self~bucketPut(a, b, c); end
    when verb = "bucket-set-public" then do
      parse var rest a b; return self~bucketSetPublic(a, b); end
    when verb = "iam-create-user" then return self~iamCreateUser(rest~strip)
    when verb = "iam-create-role" then return self~iamCreateRole(rest~strip)
    when verb = "iam-policy" then do
      parse var rest a b c d; return self~iamPolicy(a,b,c,d); end
    when verb = "iam-attach" then do
      parse var rest a b; return self~iamAttach(a, b); end
    when verb = "create-compartment" then do
      parse var rest a b; return self~createCompartment(a, b); end
    when verb = "fw-rule" then return self~fwRule(rest)
    when verb = "set-behaviour" then do
      parse var rest a b; return self~setBehaviour(a, b); end
    when verb = "trusted-network" then return self~addTrustedNetwork(rest~strip)
    when verb = "create-vpn-gateway" then do
      parse var rest a b; return self~createVpnGateway(a, b); end
    when verb = "attach-vpn-gateway" then do
      parse var rest a b; return self~attachVpnGateway(a, b); end
    when verb = "create-vpn-connection" then do
      parse var rest a b; return self~createVpnConnection(a, b); end
    when verb = "shared-vpc-host" then return self~setSharedVpcHost(rest~strip)
    otherwise return self~refuse("unknown-command" verb)
  end

::method addTrustedNetwork
  expose trusted; use arg cidr
  if \.Cloud~validCidr(cidr) then return self~refuse("bad-cidr" cidr)
  trusted~append(cidr)
  x = self~log("trusted-network" cidr)
  return "OK trusted-network" cidr "(VPN/DirectConnect-shaped)"
::method subnetsDir; expose subnets; return subnets
::method fwRulesList; expose fwRules; return fwRules
::method compartmentsDir; expose compartments; return compartments
::method sharedVpcHostGet; expose sharedVpcHost; return sharedVpcHost
::method sharedVpcHostSet; expose sharedVpcHost; use arg v; sharedVpcHost = v; return v
::method createCompartment
  expose compartments; use arg name, parent
  if compartments[name] \= .nil then -
    return self~refuse("compartment-exists" name)
  if parent \= "", compartments[parent] = .nil then -
    return self~refuse("no-parent-compartment" parent)
  compartments[name] = parent
  x = self~log("create-compartment" name parent)
  return "OK compartment" name
::method fwRule
  expose fwRules; use arg rest
  fwRules~append(rest~strip)
  x = self~log("fw-rule" rest~strip)
  return "OK fw-rule" rest~strip

/* ---- v1.3: interrogate the horrible APIs ----
   Vendor-shaped verbose describe/list output, faithfully useless:
   ARNs, etags, provisioningState, timestamps, pagination tokens,
   throttling, eventual-consistency stale reads, vendor error
   codes. Then the audit layer the vendors do not give you:
   effective rules, shadowed/redundant, world exposures, unused
   (hit count zero), looks-right-but-does-nothing, and a plain
   English verdict per rule. Deterministic: ids and timestamps
   derive from names and ticks, never the wall clock. */

::method recordHit
  expose hitCounts; use arg key
  if hitCounts[key] = .nil then hitCounts[key] = 0
  hitCounts[key] = hitCounts[key] + 1
  return hitCounts[key]
::method hitCount
  expose hitCounts; use arg key
  if hitCounts[key] = .nil then return 0
  return hitCounts[key]
::method setApiThrottle
  expose throttleAfter apiCalls; use arg n
  throttleAfter = n; apiCalls = 0
  x = self~log("api-throttle-after" n)
  return "OK api throttle after" n "calls (0 = off)"
::method apiTimestamp
  expose tick
  /* deterministic fake timestamp from tick (minutes) */
  hh = 12 + (tick % 720) % 24
  mm = tick // 60
  return "2026-12-28T"right(hh,2,"0")":"right(mm,2,"0")":00.000Z"
::method fakeId
  use arg prefix, name, len
  if \arg(3,"E") | len = "" then len = 17
  h = self~digestOf(prefix":"name) || self~digestOf(name":"prefix) || -
      self~digestOf(name name)
  return prefix || h~lower~left(len)

::method ruleInventory
  /* normalised firewall rules: array of directories with
     key layer owner name dir action proto src dst ports
     priority attached. Dialects override/extend (Azure NSGs). */
  expose sgs nacls fwRules instances subnets
  inv = .array~new
  do n over self~sortedKeys(sgs)
    attached = .array~new
    do i over instances~allIndexes
      if instances[i]["sg"] = n then attached~append(i)
    end
    do dir over .array~of("in", "out")
      do r over sgs[n][dir]
        parse var r action proto cidr ports
        d = .directory~new
        d["key"] = "sg|"n"|"dir"|"r
        d["layer"] = "security-group"; d["owner"] = n
        d["name"] = r; d["dir"] = dir; d["action"] = action
        d["proto"] = proto; d["src"] = cidr; d["dst"] = "*"
        d["ports"] = ports; d["priority"] = ""
        d["attached"] = attached~makestring("L", ",")
        inv~append(d)
      end
    end
  end
  do n over self~sortedKeys(nacls)
    attached = .array~new
    do sn over subnets~allIndexes
      if subnets[sn]["nacl"] = n then attached~append(sn)
    end
    do r over nacls[n]["rules"]
      parse var r num action dir proto cidr ports
      d = .directory~new
      d["key"] = "nacl|"n"|"r
      d["layer"] = "nacl"; d["owner"] = n
      d["name"] = "rule" num; d["dir"] = dir; d["action"] = action
      d["proto"] = proto; d["src"] = cidr; d["dst"] = "*"
      d["ports"] = ports; d["priority"] = num
      d["attached"] = attached~makestring("L", ",")
      inv~append(d)
    end
  end
  idx = 0
  do r over fwRules
    idx = idx + 1
    parse var r prio action proto port src tag
    d = .directory~new
    d["key"] = "fw|"r
    d["layer"] = "firewall-rule"; d["owner"] = "network"
    d["name"] = "fw"idx; d["dir"] = "in"; d["action"] = action
    d["proto"] = proto; d["src"] = src; d["dst"] = "*"
    d["ports"] = port; d["priority"] = prio
    d["tag"] = tag
    attached = .array~new
    do i over instances~allIndexes
      if tag = "" | instances[i]["tags"]~hasItem(tag) then -
        attached~append(i)
    end
    d["attached"] = attached~makestring("L", ",")
    inv~append(d)
  end
  return inv

::method coversRule
  /* does rule a cover rule b (proto/src/ports superset)? */
  use arg a, b
  if a["proto"] \= "all", a["proto"] \= "*", a["proto"] \= b["proto"] then -
    return .false
  asrc = a["src"]; bsrc = b["src"]
  if asrc = "*" then asrc = "0.0.0.0/0"
  if bsrc = "*" then bsrc = "0.0.0.0/0"
  if asrc~left(3) = "sg:" | asrc~left(4) = "asg:" then do
    if asrc \= bsrc then return .false
  end
  else if bsrc~left(3) = "sg:" | bsrc~left(4) = "asg:" then do
    if asrc \= "0.0.0.0/0" then return .false
  end
  else if .Cloud~validCidr(asrc), .Cloud~validCidr(bsrc) then do
    parse var bsrc bnet "/" .
    parse var asrc . "/" abits
    parse var bsrc . "/" bbits
    if abits > bbits then return .false
    if \.Cloud~inCidr(bnet, asrc) then return .false
  end
  else if asrc \= bsrc then return .false
  aports = a["ports"]; parse var aports alo "-" ahi
  if a["ports"] = "*" then do; alo = 0; ahi = 65535; end
  if ahi = "" then ahi = alo
  bports = b["ports"]; parse var bports blo "-" bhi
  if b["ports"] = "*" then do; blo = 0; bhi = 65535; end
  if bhi = "" then bhi = blo
  return alo <= blo & ahi >= bhi

::method ruleVerdict
  /* plain-English verdict for one inventory rule, in context */
  use arg d, inv
  hits = self~hitCount(d["key"])
  dports = d["ports"]; parse var dports lo "-" hi
  if d["ports"] = "*" then do; lo = 0; hi = 65535; end
  if hi = "" then hi = lo
  world = (d["src"] = "0.0.0.0/0" | d["src"] = "*")
  v = .array~new
  if d["attached"] = "" then
    v~append("DOES-NOTHING: attached to nothing" -
      "("d["layer"] d["owner"] "has no instance/subnet/NIC);" -
      "looks right in the console, filters no traffic")
  /* shadowed / redundant */
  do o over inv
    if o["key"] = d["key"] then iterate
    if o["owner"] \= d["owner"] | o["dir"] \= d["dir"] then iterate
    if o["layer"] \= d["layer"] then iterate
    if \self~coversRule(o, d) then iterate
    if d["priority"] \= "", o["priority"] \= "" then do
      if o["priority"] < d["priority"] then do
        v~append("SHADOWED: priority" o["priority"] o["action"] -
          "rule in" d["owner"] "matches first and covers it;" -
          "this rule can never decide anything")
        leave
      end
    end
    else if o["action"] = d["action"] then do
      v~append("REDUNDANT: another" d["action"] "rule in" -
        d["owner"] "already covers it; deleting this changes nothing")
      leave
    end
  end
  /* wrong layer: allow here, denied at another layer */
  if d["action"] = "allow", d["dir"] = "in" then do
    do o over inv
      if o["owner"] = d["owner"], o["layer"] = d["layer"] then iterate
      if o["action"] \= "deny" | o["dir"] \= "in" then iterate
      if o["attached"] = "" then iterate
      /* layers must both guard something in common */
      shared = .false
      do tok over d["attached"]~makearray(",")
        if o["attached"]~makearray(",")~hasItem(tok) then shared = .true
      end
      /* subnet layer vs instance layer share via the subnet */
      if d["layer"] = "security-group", o["layer"] = "nacl" then -
        shared = .true
      if d["layer"] = "nacl", o["layer"] = "security-group" then -
        shared = .true
      if \shared then iterate
      if self~coversRule(o, d) then do
        v~append("WRONG-LAYER: allows here but" o["layer"] o["owner"] -
          "denies the same traffic; both layers must allow," -
          "so this rule alone opens nothing")
        leave
      end
    end
  end
  if d["layer"] = "nacl", world, lo = 0, hi = 65535 then
    v~append("NOTE: NACL allow-all is the default shape;" -
      "the security group is the real gate, judge exposure there")
  else if world, d["action"] = "allow", d["dir"] = "in", -
     d["attached"] \= "" then do
    if lo <= 22, hi >= 22 then -
      v~append("EXPOSED: ssh (22) open to 0.0.0.0/0, the whole internet")
    if lo <= 3389, hi >= 3389 then -
      v~append("EXPOSED: rdp (3389) open to 0.0.0.0/0, the whole internet")
    if lo = 0, hi = 65535 then -
      v~append("EXPOSED: all ports open to 0.0.0.0/0")
    else if lo <= 3306, hi >= 3306 then -
      v~append("EXPOSED: database port 3306 open to 0.0.0.0/0")
  end
  if hits = 0 then
    v~append("UNUSED: hit count 0 since counters started;" -
      "no evaluated packet has ever matched it")
  if v~items = 0 then
    v~append("OK: effective, attached, hits" hits)
  else if hits > 0 then v~append("(hits" hits")")
  return v~makestring("L", "; ")

::method effectiveRules
  /* what actually filters one instance, layer by layer */
  expose instances subnets
  use arg name
  i = instances[name]
  if i = .nil then return self~refuse("no-instance" name)
  L = .array~new
  L~append("effective firewall for" name i["privateIp"] -
    "subnet" i["subnet"] "sg" i["sg"])
  inv = self~ruleInventory
  do d over inv
    if d["attached"]~pos(name) = 0, -
       d["attached"]~pos(i["subnet"]) = 0 then iterate
    L~append("  ["d["layer"] d["owner"]"]" d["dir"] d["action"] -
      d["proto"] d["src"] "ports" d["ports"] -
      "hits" self~hitCount(d["key"]))
  end
  if L~items = 1 then L~append("  (nothing filters this instance)")
  return L~makestring("L", "0A"x)

::method firewallAudit
  /* the useful layer: verdict per rule + exposures summary */
  use arg inv
  if inv = .nil then inv = self~ruleInventory
  L = .array~new
  L~append("=== AUDIT (the useful part the API does not give you) ===")
  exposed = 0; shadowed = 0; unused = 0; nothing = 0
  do d over inv
    verdict = self~ruleVerdict(d, inv)
    if verdict~pos("EXPOSED") > 0 then exposed = exposed + 1
    if verdict~pos("SHADOWED") > 0 | verdict~pos("REDUNDANT") > 0 then -
      shadowed = shadowed + 1
    if verdict~pos("UNUSED") > 0 then unused = unused + 1
    if verdict~pos("DOES-NOTHING") > 0 | -
       verdict~pos("WRONG-LAYER") > 0 then nothing = nothing + 1
    L~append("-" d["layer"] d["owner"] d["dir"] d["action"] -
      d["proto"] d["src"] "ports" d["ports"] "::" verdict)
  end
  L~append("summary:" inv~items "rules," exposed "exposed," -
    shadowed "shadowed/redundant," unused "unused (hits 0)," -
    nothing "do-nothing/wrong-layer")
  return L~makestring("L", "0A"x)

::method vendorDescribe
  /* one page of authentically useless vendor output */
  expose provider account region tick apiCalls
  use arg inv, pageSize, offset
  L = .array~new
  ts = self~apiTimestamp
  total = inv~items
  last = min(total, offset + pageSize)
  select
    when provider = "aws" then do
      L~append("{")
      L~append('  "SecurityGroups": [')
      do idx = offset + 1 to last
        d = inv[idx]
        sgid = self~fakeId("sg-", d["owner"])
        L~append('    {')
        L~append('      "GroupId": "'sgid'",')
        L~append('      "GroupName": "'d["owner"]'",')
        L~append('      "Description": "launch-wizard-'idx'",')
        L~append('      "OwnerId": "'account'",')
        L~append('      "VpcId": "'self~fakeId("vpc-", d["owner"])'",')
        L~append('      "GroupArn": "arn:aws:ec2:' || region || ':' || -
          account || ':security-group/' || sgid || '",')
        L~append('      "IpPermissions": [{"IpProtocol": "'d["proto"]'",' -
          ' "FromPort": 'd["ports"]~word(1)~translate(" ", "-")~word(1)',' -
          ' "IpRanges": [{"CidrIp": "'d["src"]'", "Description": ""}],' -
          ' "Ipv6Ranges": [], "PrefixListIds": [],' -
          ' "UserIdGroupPairs": []}],')
        L~append('      "IpPermissionsEgress": [], "Tags": [],')
        L~append('      "SecurityGroupRuleId": "' || -
          self~fakeId("sgr-", d["key"]) || '",')
        L~append('      "IsEgress": ' || -
          .array~of("false","true")[(d["dir"]="out")+1] || ',')
        L~append('      "CreateTime": "'ts'"')
        L~append('    }' || .array~of("",",")[(idx<last)+1])
      end
      L~append('  ],')
      L~append('  "ResponseMetadata": {"RequestId": "' -
        self~fakeId("", "req" || tick || apiCalls, 32)'", "HTTPStatusCode": 200,' -
        ' "HTTPHeaders": {"x-amzn-requestid": "see-above",' -
        ' "content-type": "text/xml;charset=UTF-8",' -
        ' "content-length": "4217", "date": "'ts'"}, "RetryAttempts": 0}')
      L~append("}")
    end
    when provider = "azure" then do
      L~append("{")
      L~append('  "value": [')
      do idx = offset + 1 to last
        d = inv[idx]
        rg = d["rg"]; if rg = .nil | rg = "" then rg = "rg-unknown"
        L~append('    {')
        L~append('      "id": "/subscriptions/' || account || -
          '/resourceGroups/' || rg || -
          '/providers/Microsoft.Network/networkSecurityGroups/' || -
          d["owner"] || '/securityRules/' || d["name"] || '",')
        L~append('      "name": "'d["name"]'",')
        L~append('      "etag": "W/\"'self~digestOf(d["key"])'\"",')
        L~append('      "type": "Microsoft.Network/networkSecurityGroups' -
          '/securityRules",')
        L~append('      "location": "'region'",')
        L~append('      "properties": {')
        L~append('        "provisioningState": "Succeeded",')
        L~append('        "protocol": "'d["proto"]'", "priority": ' -
          .array~of(d["priority"], "65000")[(d["priority"]="")+1] || ',')
        L~append('        "access": "'d["action"]'", "direction": "' -
          .array~of("Inbound","Outbound")[(d["dir"]="out")+1]'",')
        L~append('        "sourceAddressPrefix": "'d["src"]'",')
        L~append('        "sourcePortRange": "*",')
        L~append('        "destinationAddressPrefix": "'d["dst"]'",')
        L~append('        "destinationPortRange": "'d["ports"]'",')
        L~append('        "sourceAddressPrefixes": [],')
        L~append('        "destinationPortRanges": [],')
        L~append('        "description": null')
        L~append('      }')
        L~append('    }' || .array~of("",",")[(idx<last)+1])
      end
      L~append('  ]')
      L~append("}")
    end
    when provider = "gcp" then do
      L~append("{")
      L~append('  "kind": "compute#firewallList",')
      L~append('  "id": "projects/'account'/global/firewalls",')
      L~append('  "items": [')
      do idx = offset + 1 to last
        d = inv[idx]
        L~append('    {')
        L~append('      "kind": "compute#firewall",')
        L~append('      "id": "'self~digestOf(d["key"])'",')
        L~append('      "creationTimestamp": "'ts'",')
        L~append('      "name": "'d["name"]'",')
        L~append('      "selfLink": "https://www.googleapis.com/compute' -
          '/v1/projects/'account'/global/firewalls/'d["name"]'",')
        L~append('      "network": "https://www.googleapis.com/compute' -
          '/v1/projects/'account'/global/networks/'d["owner"]'",')
        L~append('      "priority": ' -
          .array~of(d["priority"], "1000")[(d["priority"]="")+1] || ',')
        L~append('      "direction": "INGRESS", "disabled": false,')
        L~append('      "sourceRanges": ["'d["src"]'"],')
        L~append('      "allowed": [{"IPProtocol": "'d["proto"]'",' -
          ' "ports": ["'d["ports"]'"]}],')
        L~append('      "logConfig": {"enable": false},')
        L~append('      "fingerprint": "'self~digestOf("fp"d["key"])'="')
        L~append('    }' || .array~of("",",")[(idx<last)+1])
      end
      L~append('  ],')
      L~append('  "selfLink": "https://www.googleapis.com/compute/v1' -
        '/projects/'account'/global/firewalls"')
      L~append("}")
    end
    when provider = "oci" then do
      L~append("{")
      L~append('  "data": [')
      do idx = offset + 1 to last
        d = inv[idx]
        L~append('    {')
        L~append('      "id": "ocid1.securitylist.oc1.'region'.' -
          self~digestOf(d["owner"])self~digestOf(d["key"])'",')
        L~append('      "compartment-id": "ocid1.compartment.oc1..' -
          self~digestOf(account)'",')
        L~append('      "display-name": "'d["owner"]'",')
        L~append('      "lifecycle-state": "AVAILABLE",')
        L~append('      "time-created": "'ts'",')
        L~append('      "defined-tags": {}, "freeform-tags": {},')
        L~append('      "ingress-security-rules": [{"protocol": "6",' -
          ' "source": "'d["src"]'", "source-type": "CIDR_BLOCK",' -
          ' "is-stateless": false, "tcp-options":' -
          ' {"destination-port-range": {"min": ' -
          d["ports"]~translate(" ", "-")~word(1)', "max": ' -
          d["ports"]~translate(" ", "-")~word(1)'}}}],')
        L~append('      "egress-security-rules": []')
        L~append('    }' || .array~of("",",")[(idx<last)+1])
      end
      L~append('  ]')
      L~append("}")
    end
    when provider = "ibm" then do
      L~append("{")
      L~append('  "security_groups": [')
      do idx = offset + 1 to last
        d = inv[idx]
        gid = self~fakeId("r006-", d["owner"], 36)
        L~append('    {')
        L~append('      "id": "'gid'",')
        L~append('      "crn": "crn:v1:bluemix:public:is:'region':' -
          'a/'account'::security-group:'gid'",')
        L~append('      "href": "https://'region'.iaas.cloud.ibm.com' -
          '/v1/security_groups/'gid'",')
        L~append('      "name": "'d["owner"]'",')
        L~append('      "resource_group": {"id": "' -
          self~fakeId("", "rg"account, 32)'", "href": "https://' -
          'resource-controller.cloud.ibm.com/v2/resource_groups/x"},')
        L~append('      "vpc": {"id": "'self~fakeId("r006-", "vpc", 36)'",' -
          ' "crn": "crn:v1:bluemix:public:is:'region':a/'account'::vpc:x",' -
          ' "href": "https://'region'.iaas.cloud.ibm.com/v1/vpcs/x",' -
          ' "name": "vpc", "resource_type": "vpc"},')
        L~append('      "rules": [{"id": "'self~fakeId("r006-", d["key"], 36)'",' -
          ' "direction": "' || -
          .array~of("inbound","outbound")[(d["dir"]="out")+1] || '",' -
          ' "protocol": "'d["proto"]'", "port_min": ' -
          d["ports"]~translate(" ", "-")~word(1)', "port_max": ' -
          d["ports"]~translate(" ", "-")~word(1)',' -
          ' "remote": {"cidr_block": "'d["src"]'"},' -
          ' "ip_version": "ipv4"}],')
        L~append('      "created_at": "'ts'",')
        L~append('      "resource_type": "security_group"')
        L~append('    }' || .array~of("",",")[(idx<last)+1])
      end
      L~append('  ],')
      L~append('  "first": {"href": "https://'region'.iaas.cloud.ibm.com' -
        '/v1/security_groups?limit='pageSize'"},')
      L~append('  "limit": 'pageSize', "total_count": 'total)
      L~append("}")
    end
    otherwise do
      do idx = offset + 1 to last
        d = inv[idx]
        L~append("rule" d["layer"] d["owner"] d["dir"] d["action"] -
          d["proto"] d["src"] d["ports"])
      end
    end
  end
  return L~makestring("L", "0A"x)

::method vendorError
  expose provider tick
  use arg kind, detail
  select
    when provider = "aws" then
      return "An error occurred ("kind") when calling the" -
        "DescribeSecurityGroups operation:" detail
    when provider = "azure" then
      return '{"error": {"code": "'kind'", "message": "'detail'",' -
        ' "details": [], "innererror": {"code": "'kind'"}}}'
    when provider = "gcp" then
      return '{"error": {"code": 429, "message": "'detail'",' -
        ' "status": "'kind'", "details": [{"@type":' -
        ' "type.googleapis.com/google.rpc.QuotaFailure"}]}}'
    when provider = "oci" then
      return '{"code": "'kind'", "message": "'detail'",' -
        ' "opc-request-id": "'self~digestOf(detail)'"}'
    when provider = "ibm" then
      return '{"errors": [{"code": "'kind'", "message": "'detail'",' -
        ' "more_info": "https://cloud.ibm.com/docs/vpc"}],' -
        ' "trace": "'self~digestOf(detail tick)'"}'
    otherwise return self~refuse(kind detail)
  end

::method interrogate
  /* interrogate aws|azure|gcp|oci|ibm firewall
       [--page-size N] [--page TOKEN] [--stale] [--consistent]
       [--throttle-after N] [--audit-only] [--raw-only]
     Vendor page first (useless), audit layer after (useful). */
  expose provider tick apiCalls throttleAfter staleInv staleTick pageTokens
  use arg cmd
  parse var cmd verb who what rest
  if verb \= "interrogate" then
    return self~refuse("unknown-command" verb)
  who = who~lower
  if who = "google" then who = "gcp"
  if who = "oracle" then who = "oci"
  if who \= provider then
    return self~vendorError("InvalidClientTokenId", -
      "this is a" provider "cloud; interrogate" provider -
      "firewall (you asked for" who")")
  if what \= "firewall" then
    return self~vendorError("ValidationError", -
      "only firewall interrogation is modelled, not" what)
  o = self~parseCliOptions(rest, -
    "page-size page throttle-after stale! consistent! audit-only! raw-only!", "")
  if o["_error"] \= "" then return o["_error"]
  if o["throttle-after"] \= .nil then
    x = self~setApiThrottle(o["throttle-after"])
  apiCalls = apiCalls + 1
  if throttleAfter > 0, apiCalls > throttleAfter then do
    select
      when provider = "aws" then
        return self~vendorError("ThrottlingException", "Rate exceeded")
      when provider = "azure" then
        return self~vendorError("TooManyRequests", -
          "429: retry after 30 seconds (Retry-After: 30)")
      when provider = "gcp" then
        return self~vendorError("RESOURCE_EXHAUSTED", -
          "Quota exceeded for quota metric 'Read requests'")
      otherwise
        return self~vendorError("TooManyRequests", "429 rate limited")
    end
  end
  pageSize = 5
  if o["page-size"] \= .nil then pageSize = o["page-size"]
  if \pageSize~datatype("W") | pageSize < 1 then
    return self~vendorError("ValidationError", "bad --page-size" pageSize)
  offset = 0
  if o["page"] \= .nil then do
    if pageTokens[o["page"]] = .nil then
      return self~vendorError("InvalidParameterValue", -
        "pagination token not recognised (expired or invented):" o["page"])
    offset = pageTokens[o["page"]]
  end
  stale = (o["stale"] = "true")
  if stale, staleInv \= .nil then inv = staleInv
  else do
    inv = self~ruleInventory
    staleInv = inv; staleTick = tick
    stale = .false
  end
  L = .array~new
  if stale then
    L~append("NOTE eventual-consistency: stale read as of tick" staleTick -
      "(now tick" tick"); rules changed since may be missing or" -
      "already deleted -- the audit below believes the stale page")
  if o["audit-only"] \= "true" then do
    L~append("=== vendor API page (authentically useless) ===")
    L~append(self~vendorDescribe(inv, pageSize, offset))
    if offset + pageSize < inv~items then do
      tok = "eyJvZmZzZXQi"self~digestOf("page"offset + pageSize tick)
      pageTokens[tok] = offset + pageSize
      L~append("NextToken:" tok -
        "(page" (offset % pageSize) + 1 "of" -
        ((inv~items + pageSize - 1) % pageSize)";" -
        inv~items "rules total, ask again for the rest)")
    end
  end
  if o["raw-only"] \= "true" then L~append(self~firewallAudit(inv))
  x = self~log("interrogate" who what "page" offset "stale" stale)
  return L~makestring("L", "0A"x)
