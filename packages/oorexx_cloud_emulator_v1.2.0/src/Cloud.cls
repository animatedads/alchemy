/* Cloud.cls - emulated common cloud, v1.1.1.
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
    behaviours compartments fwRules sharedVpcHost clockSkew trusted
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
    if port >= lo, port <= hi then return .true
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
  best = ""; bestNum = 999999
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
    if num < bestNum then do; bestNum = num; best = action; end
  end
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
  expose instances subnets igws nats faults flows tick clockSkew trusted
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
    trustedSrc = .false
    do tnet over trusted
      if .Cloud~inCidr(srcIp, tnet) then trustedSrc = .true
    end
    sameVpc = trustedSrc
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
    if dst["sg"] \= "", \self~sgAllows(dst["sg"], "in", proto, srcIp, port) then -
      return "DROP sg-ingress-deny" dst["sg"] proto port "from" srcIp
    if proto = "tcp", port = 443, -
       tick + clockSkew > dst["certExpiryTick"] then -
      return "DROP cert-expired" dst["name"] -
        "clock skew/expiry: tick" tick + clockSkew ">" dst["certExpiryTick"]
    flows[srcIp":"dstIp":"port] = tick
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
  if route = "local" then return "ALLOW local" dstIp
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
    return "ALLOW" proto port src["name"] "->" dstIp "via" route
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
    return "ALLOW" proto port src["name"] "->" dstIp "via" route -
      "ports" n["portsUsed"]"/"n["portsMax"]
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
    iamPolicies faults quotas journal fwRules compartments trusted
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
       action~left(18) = "register-behaviour" then iterate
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
