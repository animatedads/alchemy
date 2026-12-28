/* Azure.cls - Microsoft Azure dialect over the common cloud model.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Azure's own shapes and traps, faithfully: resource groups own
   everything, NSGs are stateful with priorities 100-4096 and
   default rules at 65000+, subnet NSG and NIC NSG must BOTH allow,
   VNet peering is non-transitive, Basic public IP is open by
   default and Standard is shut, default outbound access SNATs
   you to the internet whether you asked or not. The emulator
   does what Azure does; audit names the finding. */

::class AzureCloud public subclass Cloud
::method init
  expose rgs vnetRg subnetRg nsgs subnetNsg nicNsg asgs instanceAsgs -
    peerings publicIps storageAccts identities roleAssigns bastions -
    firewalls vmRg defaultOutboundOff gateways vnetCidrDir
  use arg account, region, actor
  if region = "" then region = "uksouth"
  self~init:super("azure", account, region, actor)
  rgs = .directory~new; vnetRg = .directory~new
  subnetRg = .directory~new; nsgs = .directory~new
  subnetNsg = .directory~new; nicNsg = .directory~new
  asgs = .directory~new; instanceAsgs = .directory~new
  peerings = .array~new; publicIps = .directory~new
  storageAccts = .directory~new; identities = .directory~new
  roleAssigns = .array~new; bastions = .directory~new
  firewalls = .directory~new; vmRg = .directory~new
  defaultOutboundOff = .directory~new; gateways = .directory~new
  vnetCidrDir = .directory~new

/* ---- resource groups: everything lives in one, deleting it
        deletes everything in it (the trap is the point) ---- */
::method createResourceGroup
  expose rgs; use arg name, location
  if rgs[name] \= .nil then return self~refuse("resource-group-exists" name)
  if location = "" then location = self~region
  rgs[name] = location
  x = self~log("az-group-create" name location)
  return "OK resource-group" name location
::method resourceGroups
  expose rgs
  L = .array~new
  do n over self~sortedKeys(rgs); L~append("resource-group" n rgs[n]); end
  if L~items = 0 then return "resource-groups none"
  return L~makestring("L", "0A"x)
::method deleteResourceGroup
  expose rgs vnetRg vmRg nsgs storageAccts publicIps bastions firewalls
  use arg name
  if rgs[name] = .nil then return self~refuse("no-resource-group" name)
  gone = .array~new
  do n over vnetRg~allIndexes
    if vnetRg[n] = name then gone~append("vnet" n)
  end
  do n over vmRg~allIndexes
    if vmRg[n] = name then do
      gone~append("vm" n); x = self~stopInstance(n)
    end
  end
  do n over nsgs~allIndexes
    if nsgs[n]["rg"] = name then gone~append("nsg" n)
  end
  do n over storageAccts~allIndexes
    if storageAccts[n]["rg"] = name then gone~append("storage" n)
  end
  do n over publicIps~allIndexes
    if publicIps[n]["rg"] = name then gone~append("public-ip" n)
  end
  rgs~remove(name)
  x = self~log("az-group-delete" name)
  return "OK deleted resource-group" name "and everything in it:" -
    gone~makestring("L", ", ")
::method requireRg
  expose rgs; use arg rg
  if rg = "" then return self~refuse("missing-resource-group" -
    "Azure resources live in a resource group (--resource-group)")
  if rgs[rg] = .nil then return self~refuse("no-resource-group" rg)
  return ""

/* ---- VNet and subnets ---- */
::method createVnet
  expose vnetRg vnetCidrDir; use arg rg, name, cidr
  e = self~requireRg(rg); if e \= "" then return e
  r = self~createVpc(name, cidr)
  if r~left(2) \= "OK" then return r
  vnetRg[name] = rg; vnetCidrDir[name] = cidr
  x = self~log("az-vnet-rg" name rg cidr)
  return "OK vnet" name cidr "resource-group" rg
::method createSubnetAz
  expose vnetRg subnetRg; use arg rg, vnet, name, cidr
  e = self~requireRg(rg); if e \= "" then return e
  if vnetRg[vnet] = .nil then return self~refuse("no-vnet" vnet)
  if vnetRg[vnet] \= rg then -
    return self~refuse("vnet-in-other-resource-group" vnet vnetRg[vnet])
  r = self~createSubnet(name, vnet, cidr, "zone-1", "private")
  if r~left(2) \= "OK" then return r
  subnetRg[name] = rg
  x = self~log("az-subnet-rg" name rg)
  return "OK subnet" name cidr "vnet" vnet -
    "(no public/private in Azure: NSG and routes decide)"
::method vnetOfSubnet
  use arg subnet
  s = self~subnetsDir[subnet]
  if s = .nil then return ""
  return s["vpc"]

/* ---- NSGs: stateful, priority 100-4096, defaults at 65000 ---- */
::method createNsg
  expose nsgs; use arg rg, name
  e = self~requireRg(rg); if e \= "" then return e
  if nsgs[name] \= .nil then return self~refuse("nsg-exists" name)
  g = .directory~new
  g["name"] = name; g["rg"] = rg; g["rules"] = .array~new
  nsgs[name] = g
  x = self~log("az-nsg-create" rg name)
  return "OK nsg" name "default-rules 65000 AllowVnetInBound" -
    "65001 AllowAzureLoadBalancerInBound 65500 DenyAllInBound"
::method nsgRule
  expose nsgs
  use arg nsg, priority, name, dir, access, proto, src, dst, ports
  if nsgs[nsg] = .nil then return self~refuse("no-nsg" nsg)
  if \priority~datatype("W") | priority < 100 | priority > 4096 then -
    return self~refuse("bad-nsg-priority" priority -
      "user rules are 100-4096; 65000+ are Azure defaults, uneditable")
  if dir \= "in", dir \= "out" then return self~refuse("bad-direction" dir)
  if access \= "allow", access \= "deny" then -
    return self~refuse("bad-access" access)
  do r over nsgs[nsg]["rules"]
    parse var r p n d a pr s t po
    if p = priority, d = dir then -
      return self~refuse("nsg-priority-in-use" priority dir "by rule" n)
    if n = name then return self~refuse("nsg-rule-exists" name)
  end
  nsgs[nsg]["rules"]~append(priority name dir access proto src dst ports)
  x = self~log("az-nsg-rule" nsg priority name dir access proto src dst ports)
  return "OK nsg" nsg "rule" name priority dir access proto src "->" dst ports
::method nsgDeleteRule
  expose nsgs; use arg nsg, name
  if nsgs[nsg] = .nil then return self~refuse("no-nsg" nsg)
  a = nsgs[nsg]["rules"]
  do i = 1 to a~items
    r = a[i]; parse var r p n .
    if n = name then do
      a~delete(i)
      x = self~log("az-nsg-rule-delete" nsg name)
      return "OK deleted nsg rule" name "from" nsg -
        "(default rules at 65000+ cannot be deleted)"
    end
  end
  return self~refuse("no-such-nsg-rule" name "in" nsg)
::method attachNsgSubnet
  expose nsgs subnetNsg; use arg subnet, nsg
  if self~subnetsDir[subnet] = .nil then return self~refuse("no-subnet" subnet)
  if nsgs[nsg] = .nil then return self~refuse("no-nsg" nsg)
  subnetNsg[subnet] = nsg
  x = self~log("az-nsg-attach-subnet" subnet nsg)
  return "OK nsg" nsg "on subnet" subnet
::method attachNsgNic
  expose nsgs nicNsg; use arg vm, nsg
  if self~instance(vm) = .nil then return self~refuse("no-vm" vm)
  if nsgs[nsg] = .nil then return self~refuse("no-nsg" nsg)
  nicNsg[vm] = nsg
  x = self~log("az-nsg-attach-nic" vm nsg)
  return "OK nsg" nsg "on NIC of" vm -
    "(subnet NSG and NIC NSG must BOTH allow)"
::method detachNsgNic
  expose nicNsg; use arg vm
  if nicNsg[vm] = .nil then return self~refuse("no-nic-nsg" vm)
  nicNsg~remove(vm)
  x = self~log("az-nsg-detach-nic" vm)
  return "OK nic nsg detached" vm
::method describeNsgs
  expose nsgs; use arg name
  if name \= "", nsgs[name] = .nil then return self~refuse("no-nsg" name)
  L = .array~new
  do n over self~sortedKeys(nsgs)
    if name \= "", n \= name then iterate
    L~append("nsg" n "resource-group" nsgs[n]["rg"])
    do r over nsgs[n]["rules"]; L~append("  rule" r); end
    L~append("  default 65000 AllowVnetInBound in allow")
    L~append("  default 65001 AllowAzureLoadBalancerInBound in allow")
    L~append("  default 65500 DenyAllInBound in deny")
    L~append("  default 65000 AllowVnetOutBound out allow")
    L~append("  default 65001 AllowInternetOutBound out allow")
    L~append("  default 65500 DenyAllOutBound out deny")
  end
  if L~items = 0 then return "nsgs none"
  return L~makestring("L", "0A"x)

/* ---- application security groups ---- */
::method createAsg
  expose asgs; use arg rg, name
  e = self~requireRg(rg); if e \= "" then return e
  if asgs[name] \= .nil then return self~refuse("asg-exists" name)
  asgs[name] = .array~new
  x = self~log("az-asg-create" rg name)
  return "OK asg" name "(reference as asg:"name" in NSG rules)"
::method asgAdd
  expose asgs instanceAsgs; use arg asg, vm
  if asgs[asg] = .nil then return self~refuse("no-asg" asg)
  if self~instance(vm) = .nil then return self~refuse("no-vm" vm)
  asgs[asg]~append(vm)
  if instanceAsgs[vm] = .nil then instanceAsgs[vm] = .array~new
  instanceAsgs[vm]~append(asg)
  x = self~log("az-asg-add" asg vm)
  return "OK" vm "in asg" asg

::method addrMatch
  /* NSG address spec: * | cidr | VirtualNetwork | Internet |
     AzureLoadBalancer | asg:NAME. inst may be .nil (outside). */
  expose instanceAsgs vnetRg
  use arg spec, ip, inst
  if spec = "*" | spec = "0.0.0.0/0" then return .true
  if spec = "AzureLoadBalancer" then return ip = "168.63.129.16"
  if spec = "VirtualNetwork" then return self~inAnyVnet(ip)
  if spec = "Internet" then return \self~inAnyVnet(ip)
  if spec~left(4) = "asg:" then do
    if inst = .nil then return .false
    list = instanceAsgs[inst["name"]]
    if list = .nil then return .false
    return list~hasItem(spec~substr(5))
  end
  return .Cloud~inCidr(ip, spec)
::method inAnyVnet
  expose vnetCidrDir
  use arg ip
  do v over vnetCidrDir~allIndexes
    if .Cloud~inCidr(ip, vnetCidrDir[v]) then return .true
  end
  return .false
::method nsgVerdict
  /* -> "allow rule-name priority" | "deny rule-name priority" */
  expose nsgs
  use arg nsg, dir, srcIp, dstIp, proto, port, srcInst, dstInst
  best = ""; bestPrio = 999999; bestName = ""
  do r over nsgs[nsg]["rules"]
    parse var r prio name rdir access rproto src dst ports
    if rdir \= dir then iterate
    if rproto \= "*", rproto \= "any", rproto \= proto then iterate
    if \self~addrMatch(src, srcIp, srcInst) then iterate
    if \self~addrMatch(dst, dstIp, dstInst) then iterate
    parse var ports lo "-" hi
    if ports = "*" then do; lo = 0; hi = 65535; end
    if hi = "" then hi = lo
    if port < lo | port > hi then iterate
    if prio < bestPrio then do
      bestPrio = prio; best = access name prio; bestName = name
    end
  end
  if best \= "" then do
    x = self~recordHit("nsg|"nsg"|"dir"|"bestName)
    return best
  end
  /* Azure default rules */
  if dir = "in" then do
    if self~inAnyVnet(srcIp) then do
      x = self~recordHit("nsg|"nsg"|in|AllowVnetInBound")
      return "allow AllowVnetInBound 65000"
    end
    if srcIp = "168.63.129.16" then do
      x = self~recordHit("nsg|"nsg"|in|AllowAzureLoadBalancerInBound")
      return "allow AllowAzureLoadBalancerInBound 65001"
    end
    x = self~recordHit("nsg|"nsg"|in|DenyAllInBound")
    return "deny DenyAllInBound 65500"
  end
  if self~inAnyVnet(dstIp) then return "allow AllowVnetOutBound 65000"
  return "allow AllowInternetOutBound 65001"

/* ---- VMs, public IPs (Basic open / Standard shut) ---- */
::method createVm
  expose vmRg; use arg rg, name, subnet, ip
  e = self~requireRg(rg); if e \= "" then return e
  r = self~createInstance(name, subnet, ip, "", "zone-1", "azure-vm")
  if r~left(2) \= "OK" then return r
  vmRg[name] = rg
  x = self~log("az-vm-rg" name rg)
  return "OK vm" name ip "resource-group" rg -
    "(no NSG yet: VNet traffic allowed, internet depends on public IP SKU)"
::method createPublicIp
  expose publicIps; use arg rg, name, sku, ip, vm
  e = self~requireRg(rg); if e \= "" then return e
  if publicIps[name] \= .nil then return self~refuse("public-ip-exists" name)
  if sku = "" then sku = "Standard"
  if sku \= "Basic", sku \= "Standard" then -
    return self~refuse("bad-sku" sku "Basic or Standard")
  p = .directory~new
  p["name"] = name; p["rg"] = rg; p["sku"] = sku; p["ip"] = ip
  p["vm"] = vm
  publicIps[name] = p
  x = self~log("az-public-ip" rg name sku ip vm)
  if vm \= "" then do
    if self~instance(vm) = .nil then return self~refuse("no-vm" vm)
    x = self~assignPublicIp(vm, ip)
  end
  if sku = "Basic" then -
    return "OK public-ip" name ip "sku Basic" -
      "(open by default: no NSG means reachable; SKU retired by Azure)"
  return "OK public-ip" name ip "sku Standard" -
    "(secure by default: shut until an NSG allows)"
::method publicIpOf
  expose publicIps; use arg ip
  do n over publicIps~allIndexes
    if publicIps[n]["ip"] = ip then return publicIps[n]
  end
  return .nil

/* ---- UDRs, peering, gateway transit, firewall, bastion ---- */
::method createRouteTableAz
  use arg rg, name, vnet
  e = self~requireRg(rg); if e \= "" then return e
  return self~createRouteTable(name, vnet)
::method udrRoute
  /* next hop: Internet | VirtualAppliance:FW | VirtualNetworkGateway
     | None (blackhole) | VnetLocal */
  use arg rt, cidr, nextHop
  return self~addRoute(rt, cidr, nextHop)
::method createPeering
  expose peerings vnetRg; use arg vnetA, vnetB, gatewayTransit
  if vnetRg[vnetA] = .nil then return self~refuse("no-vnet" vnetA)
  if vnetRg[vnetB] = .nil then return self~refuse("no-vnet" vnetB)
  if vnetA = vnetB then return self~refuse("peering-to-self" vnetA)
  do p over peerings
    parse var p a b gt
    if a = vnetA, b = vnetB then return self~refuse("peering-exists" a b)
    if a = vnetB, b = vnetA then return self~refuse("peering-exists" a b)
  end
  if gatewayTransit = "" then gatewayTransit = "no"
  peerings~append(vnetA vnetB gatewayTransit)
  x = self~log("az-peering" vnetA vnetB gatewayTransit)
  return "OK peering" vnetA "<->" vnetB "gateway-transit" gatewayTransit -
    "(peering is non-transitive: A-B and B-C does not give A-C)"
::method peered
  expose peerings; use arg a, b
  do p over peerings
    parse var p x y gt
    if x = a, y = b then return gt
    if x = b, y = a then return gt
  end
  return ""
::method createGateway
  expose gateways vnetRg; use arg rg, name, vnet
  e = self~requireRg(rg); if e \= "" then return e
  if vnetRg[vnet] = .nil then return self~refuse("no-vnet" vnet)
  gateways[vnet] = name
  x = self~log("az-gateway" rg name vnet)
  return "OK vpn-gateway" name "in" vnet -
    "(needs GatewaySubnet; spokes need use-remote-gateways)"
::method createFirewall
  expose firewalls; use arg rg, name, subnet
  e = self~requireRg(rg); if e \= "" then return e
  s = self~subnetsDir[subnet]
  if s = .nil then return self~refuse("no-subnet" subnet)
  if subnet \= "AzureFirewallSubnet" then -
    return self~refuse("firewall-subnet-name" subnet -
      "Azure Firewall demands a subnet named AzureFirewallSubnet")
  f = .directory~new
  f["name"] = name; f["rg"] = rg; f["subnet"] = subnet
  f["rules"] = .array~new
  firewalls[name] = f
  x = self~log("az-firewall" rg name subnet)
  return "OK azure-firewall" name "in" subnet -
    "(nothing goes through it until a UDR points 0.0.0.0/0 at it)"
::method firewallRule
  expose firewalls
  use arg fw, priority, name, access, src, dst, ports
  if firewalls[fw] = .nil then return self~refuse("no-firewall" fw)
  firewalls[fw]["rules"]~append(priority name access src dst ports)
  x = self~log("az-firewall-rule" fw priority name access src dst ports)
  return "OK firewall" fw "rule" name priority access src "->" dst ports
::method firewallVerdict
  expose firewalls; use arg fw, srcIp, dstIp, port
  f = firewalls[fw]
  if f = .nil then return "deny no-such-firewall"
  best = ""; bestPrio = 999999; bestName = ""
  do r over f["rules"]
    parse var r prio name access src dst ports
    if \self~addrMatch(src, srcIp, .nil) then iterate
    if \self~addrMatch(dst, dstIp, .nil) then iterate
    parse var ports lo "-" hi
    if ports = "*" then do; lo = 0; hi = 65535; end
    if hi = "" then hi = lo
    if port < lo | port > hi then iterate
    if prio < bestPrio then do
      bestPrio = prio; best = access name; bestName = name
    end
  end
  if best = "" then return "deny default-deny"
  x = self~recordHit("azfw|"fw"|"bestName)
  return best
::method createBastion
  expose bastions; use arg rg, name, subnet
  e = self~requireRg(rg); if e \= "" then return e
  s = self~subnetsDir[subnet]
  if s = .nil then return self~refuse("no-subnet" subnet)
  if subnet \= "AzureBastionSubnet" then -
    return self~refuse("bastion-subnet-name" subnet -
      "Bastion demands a subnet named AzureBastionSubnet")
  cidrTmp = s["cidr"]; parse var cidrTmp . "/" bits
  if bits > 26 then -
    return self~refuse("bastion-subnet-too-small" s["cidr"] -
      "AzureBastionSubnet must be /26 or larger")
  b = .directory~new
  b["name"] = name; b["rg"] = rg; b["subnet"] = subnet
  b["vnet"] = s["vpc"]
  bastions[name] = b
  x = self~log("az-bastion" rg name subnet)
  return "OK bastion" name "in" subnet -
    "(RDP/SSH over TLS 443, VM needs no public IP)"
::method bastionConnect
  expose bastions subnetNsg nicNsg
  use arg bastion, vm, port
  b = bastions[bastion]
  if b = .nil then return self~refuse("no-bastion" bastion)
  i = self~instance(vm)
  if i = .nil then return self~refuse("no-vm" vm)
  if self~vnetOfSubnet(i["subnet"]) \= b["vnet"] then -
    return "DROP bastion-other-vnet" bastion b["vnet"] vm -
      self~vnetOfSubnet(i["subnet"]) "(peer it or put Bastion there)"
  bsub = self~subnetsDir[b["subnet"]]
  cidrTmp = bsub["cidr"]; parse var cidrTmp bip "/" .
  /* NSG still applies, source is the Bastion subnet */
  sn = subnetNsg[i["subnet"]]
  if sn \= .nil then do
    v = self~nsgVerdict(sn, "in", bip, i["privateIp"], "tcp", port, .nil, i)
    if v~word(1) = "deny" then -
      return "DROP nsg-subnet-deny" sn v "bastion source" bsub["cidr"]
  end
  nn = nicNsg[vm]
  if nn \= .nil then do
    v = self~nsgVerdict(nn, "in", bip, i["privateIp"], "tcp", port, .nil, i)
    if v~word(1) = "deny" then -
      return "DROP nsg-nic-deny" nn v "bastion source" bsub["cidr"]
  end
  return "ALLOW bastion" bastion "->" vm port "over tls-443 no-public-ip-needed"
::method disableDefaultOutbound
  expose defaultOutboundOff; use arg subnet
  if self~subnetsDir[subnet] = .nil then return self~refuse("no-subnet" subnet)
  defaultOutboundOff[subnet] = 1
  x = self~log("az-default-outbound-off" subnet)
  return "OK default-outbound-access disabled" subnet -
    "(newer VNets: private subnet, no explicit egress, no internet)"

/* ---- managed identity + RBAC scope inheritance ---- */
::method enableManagedIdentity
  expose identities; use arg vm
  if self~instance(vm) = .nil then return self~refuse("no-vm" vm)
  identities[vm] = "principal-"vm
  x = self~log("az-identity-assign" vm)
  return "OK managed-identity principal-"vm "for" vm -
    "(no secret to leak; it still needs a role assignment)"
::method roleAssign
  expose roleAssigns; use arg principal, role, scope
  if "Owner Contributor Reader"~wordpos(role) = 0, -
     role \= "StorageBlobDataContributor", -
     role \= "StorageBlobDataReader", -
     role \= "VirtualMachineContributor", -
     role \= "NetworkContributor" then -
    return self~refuse("unknown-role" role)
  roleAssigns~append(principal role scope)
  x = self~log("az-role-assign" principal role scope)
  return "OK role-assignment" principal role "at" scope -
    "(inherited by everything under that scope)"
::method roleActions
  use arg role
  select
    when role = "Owner" then return "*"
    when role = "Contributor" then return "*"
    when role = "Reader" then return "read"
    when role = "StorageBlobDataContributor" then return "blob-read blob-write"
    when role = "StorageBlobDataReader" then return "blob-read"
    when role = "VirtualMachineContributor" then return "vm-read vm-write"
    when role = "NetworkContributor" then return "network-read network-write"
    otherwise return ""
  end
::method rbacCan
  /* scope: subscription | rg:NAME | rg:NAME/resource:NAME.
     Assignment at a parent scope is inherited below it.
     Contributor cannot grant access (no authorization write). */
  expose roleAssigns
  use arg principal, action, scope
  do a over roleAssigns
    parse var a p role ascope
    if p \= principal then iterate
    if ascope \= "subscription", scope~left(ascope~length) \= ascope then -
      iterate
    if action = "role-assign", role = "Contributor" then iterate
    if self~roleActions(role)~wordpos(action) > 0 then -
      return "ALLOW" principal action scope "via" role "at" ascope
    if self~roleActions(role) = "*" then -
      return "ALLOW" principal action scope "via" role "at" ascope
    if action~right(5) = "-read", -
       self~roleActions(role)~wordpos("read") > 0 then -
      return "ALLOW" principal action scope "via" role "at" ascope
  end
  return "DENY rbac-no-assignment" principal action scope -
    "(identity exists is not permission; check scope inheritance)"

/* ---- storage accounts: public access is two switches ---- */
::method createStorageAccount
  expose storageAccts; use arg rg, name, publicAccess, blobPublic
  e = self~requireRg(rg); if e \= "" then return e
  if storageAccts[name] \= .nil then return self~refuse("storage-exists" name)
  if publicAccess = "" then publicAccess = "enabled"
  if blobPublic = "" then blobPublic = "disabled"
  s = .directory~new
  s["name"] = name; s["rg"] = rg; s["publicAccess"] = publicAccess
  s["blobPublic"] = blobPublic; s["containers"] = .directory~new
  storageAccts[name] = s
  x = self~log("az-storage-create" rg name publicAccess blobPublic)
  return "OK storage-account" name "public-network-access" publicAccess -
    "allow-blob-public-access" blobPublic
::method storageContainer
  expose storageAccts; use arg acct, container, access
  if storageAccts[acct] = .nil then return self~refuse("no-storage" acct)
  if access = "" then access = "private"
  storageAccts[acct]["containers"][container] = access
  x = self~log("az-storage-container" acct container access)
  return "OK container" acct"/"container access
::method storageGet
  expose storageAccts; use arg acct, container, who
  s = storageAccts[acct]
  if s = .nil then return self~refuse("no-storage" acct)
  access = s["containers"][container]
  if access = .nil then return self~refuse("no-container" container)
  if who = "anonymous" then do
    if s["publicAccess"] = "disabled" then -
      return "DROP storage-public-access-disabled" acct -
        "container is" access "but the account switch wins"
    if s["blobPublic"] = "disabled" then -
      return "DROP storage-blob-public-access-disabled" acct -
        "container public setting is ignored at account level"
    if access \= "blob", access \= "container" then -
      return "DROP storage-container-private" acct"/"container
    return "ALLOW anonymous" acct"/"container access
  end
  return "ALLOW" who acct"/"container "(authenticated)"

/* ---- evaluation: Azure hops, each names itself ---- */
::method evaluate
  expose subnetNsg nicNsg publicIps defaultOutboundOff gateways vnetCidrDir
  use arg srcIp, dstIp, proto, port
  if proto = "" then proto = "tcp"
  if port = "" then port = 443
  dst = self~findInstanceByIp(dstIp)
  src = self~findInstanceByIp(srcIp)
  if dst = .nil, src = .nil then -
    return "DROP no-such-address" dstIp "in this subscription"
  if dst \= .nil then do
    if dst["state"] \= "running" then -
      return "DROP vm-not-running" dst["name"] dst["state"]
    faults = self~activeFaults
    if faults~hasItem("az-outage:"dst["az"]) then -
      return "DROP az-outage" dst["az"] dst["name"]
    dsub = self~subnetsDir[dst["subnet"]]
    dvnet = dsub["vpc"]
    if src \= .nil then do
      svnet = self~subnetsDir[src["subnet"]]["vpc"]
      if svnet \= dvnet then do
        gt = self~peered(svnet, dvnet)
        if gt = "" then do
          /* hub-and-spoke: non-transitive unless gateway transit */
          via = self~transitPath(svnet, dvnet)
          if via = "" then -
            return "DROP peering-non-transitive" svnet "->" dvnet -
              "no direct peering; hub peering does not carry spoke-to-spoke"
          if via~left(4) = "DROP" then return via
        end
      end
      /* UDR on source subnet can blackhole or force firewall */
      u = self~udrVerdict(src, dstIp, port)
      if u \= "" then return u
      /* outbound NSGs: NIC first, then subnet */
      v = self~nsgGate(nicNsg[src["name"]], "out", srcIp, dstIp, -
        proto, port, src, dst, "nsg-nic-deny")
      if v \= "" then return v
      v = self~nsgGate(subnetNsg[src["subnet"]], "out", srcIp, dstIp, -
        proto, port, src, dst, "nsg-subnet-deny")
      if v \= "" then return v
    end
    else do
      /* from outside the VNet */
      trustedSrc = .false
      /* trusted networks are base state; probe via a marker:
         inAnyVnet false and public IP mismatch means internet */
      if dst["publicIp"] \= dstIp then -
        return "DROP private-address-not-routable" dstIp dst["name"] -
          "no public IP on this path (Bastion or VPN instead)"
      pip = self~publicIpOf(dstIp)
      sku = "Standard"
      if pip \= .nil then sku = pip["sku"]
      hasNsg = subnetNsg[dst["subnet"]] \= .nil | nicNsg[dst["name"]] \= .nil
      if sku = "Basic", \hasNsg then -
        return "ALLOW" proto port srcIp "->" dst["name"] dstIp -
          "basic-public-ip open-by-default no-nsg (audit will flag it)"
      if sku = "Standard", \hasNsg then -
        return "DROP standard-public-ip-secure-by-default" dstIp -
          "no NSG allows it; Standard SKU is shut until an NSG opens it"
    end
    /* inbound NSGs: subnet first, then NIC; BOTH must allow */
    v = self~nsgGate(subnetNsg[dst["subnet"]], "in", srcIp, dstIp, -
      proto, port, src, dst, "nsg-subnet-deny")
    if v \= "" then return v
    v = self~nsgGate(nicNsg[dst["name"]], "in", srcIp, dstIp, -
      proto, port, src, dst, "nsg-nic-deny")
    if v \= "" then return v
    return "ALLOW" proto port srcIp "->" dst["name"] dstIp -
      "nsg-stateful-return-permitted"
  end
  /* outbound to internet */
  if src["state"] \= "running" then return "DROP vm-not-running" src["name"]
  u = self~udrVerdict(src, dstIp, port)
  if u \= "" then return u
  v = self~nsgGate(nicNsg[src["name"]], "out", srcIp, dstIp, -
    proto, port, src, .nil, "nsg-nic-deny")
  if v \= "" then return v
  v = self~nsgGate(subnetNsg[src["subnet"]], "out", srcIp, dstIp, -
    proto, port, src, .nil, "nsg-subnet-deny")
  if v \= "" then return v
  if src["publicIp"] \= "" then -
    return "ALLOW" proto port src["name"] "->" dstIp "via public-ip" -
      src["publicIp"]
  if defaultOutboundOff[src["subnet"]] \= .nil then -
    return "DROP no-explicit-egress" src["subnet"] -
      "default outbound disabled, no NAT gateway, no public IP"
  return "ALLOW" proto port src["name"] "->" dstIp -
    "via default-outbound-access (implicit SNAT, shared, retiring)"
::method nsgGate
  use arg nsg, dir, srcIp, dstIp, proto, port, srcInst, dstInst, label
  if nsg = .nil | nsg = "" then return ""   /* no NSG = no filtering at that layer */
  v = self~nsgVerdict(nsg, dir, srcIp, dstIp, proto, port, srcInst, dstInst)
  if v~word(1) = "deny" then return "DROP" label nsg v proto port
  return ""
::method udrVerdict
  use arg src, dstIp, port
  route = self~routeFor(src["subnet"], dstIp)
  if route = "blackhole" then return "DROP route-blackhole" src["subnet"]
  if route = "None" then -
    return "DROP udr-next-hop-none" src["subnet"] "->" dstIp -
      "user-defined route blackholes it"
  if route~left(17) = "VirtualAppliance:" then do
    fw = route~substr(18)
    v = self~firewallVerdict(fw, src["privateIp"], dstIp, port)
    if v~word(1) = "deny" then -
      return "DROP azure-firewall-deny" fw v src["name"] "->" dstIp port
    return ""   /* allowed through firewall; NSGs still apply */
  end
  return ""
::method transitPath
  expose peerings gateways
  use arg svnet, dvnet
  do p over peerings
    parse var p a b gt1
    hub = ""
    if a = svnet then hub = b
    if b = svnet then hub = a
    if hub = "" then iterate
    gt2 = self~peered(hub, dvnet)
    if gt2 = "" then iterate
    if gt1 = "yes", gt2 = "yes", gateways[hub] \= .nil then -
      return "gateway-transit via" hub gateways[hub]
    return "DROP peering-non-transitive" svnet "->" dvnet "via hub" hub -
      "needs allow-gateway-transit + use-remote-gateways + a gateway in" hub
  end
  return ""


/* ---- v1.3 interrogation inventory: NSGs, defaults, firewall ---- */
::method ruleInventory
  expose nsgs subnetNsg nicNsg firewalls
  inv = .array~new
  do n over self~sortedKeys(nsgs)
    attached = .array~new
    do sn over subnetNsg~allIndexes
      if subnetNsg[sn] = n then attached~append(sn)
    end
    do vm over nicNsg~allIndexes
      if nicNsg[vm] = n then attached~append(vm)
    end
    do r over nsgs[n]["rules"]
      parse var r prio name dir access proto src dst ports
      d = .directory~new
      d["key"] = "nsg|"n"|"dir"|"name
      d["layer"] = "nsg"; d["owner"] = n; d["name"] = name
      d["dir"] = dir; d["action"] = access; d["proto"] = proto
      d["src"] = src; d["dst"] = dst; d["ports"] = ports
      d["priority"] = prio; d["rg"] = nsgs[n]["rg"]
      d["attached"] = attached~makestring("L", ",")
      inv~append(d)
    end
    /* Azure defaults, uneditable, always there */
    defaults = .array~of( -
      "65000 AllowVnetInBound in allow * VirtualNetwork * *", -
      "65001 AllowAzureLoadBalancerInBound in allow * AzureLoadBalancer * *", -
      "65500 DenyAllInBound in deny * * * *", -
      "65000 AllowVnetOutBound out allow * * VirtualNetwork *", -
      "65001 AllowInternetOutBound out allow * * Internet *", -
      "65500 DenyAllOutBound out deny * * * *")
    do r over defaults
      parse var r prio name dir access proto src dst ports
      d = .directory~new
      d["key"] = "nsg|"n"|"dir"|"name
      d["layer"] = "nsg-default"; d["owner"] = n; d["name"] = name
      d["dir"] = dir; d["action"] = access; d["proto"] = proto
      d["src"] = src; d["dst"] = dst; d["ports"] = ports
      d["priority"] = prio; d["rg"] = nsgs[n]["rg"]
      d["attached"] = attached~makestring("L", ",")
      inv~append(d)
    end
  end
  do n over self~sortedKeys(firewalls)
    do r over firewalls[n]["rules"]
      parse var r prio name access src dst ports
      d = .directory~new
      d["key"] = "azfw|"n"|"name
      d["layer"] = "azure-firewall"; d["owner"] = n; d["name"] = name
      d["dir"] = "out"; d["action"] = access; d["proto"] = "tcp"
      d["src"] = src; d["dst"] = dst; d["ports"] = ports
      d["priority"] = prio; d["rg"] = firewalls[n]["rg"]
      /* attached only if a UDR points at it: route tables say */
      d["attached"] = ""
      rtText = self~describeRouteTables("")
      if rtText~pos("VirtualAppliance:"n) > 0 then d["attached"] = n
      inv~append(d)
    end
  end
  return inv
::method effectiveRules
  expose subnetNsg nicNsg
  use arg name
  i = self~instance(name)
  if i = .nil then return self~refuse("no-instance" name)
  L = .array~new
  L~append("effective firewall for" name i["privateIp"] -
    "subnet" i["subnet"] "subnet-nsg" subnetNsg[i["subnet"]] -
    "nic-nsg" nicNsg[name] "(both must allow)")
  inv = self~ruleInventory
  do d over inv
    if d["attached"]~pos(name) = 0, -
       d["attached"]~pos(i["subnet"]) = 0 then iterate
    L~append("  ["d["layer"] d["owner"]"]" d["dir"] d["action"] -
      d["proto"] d["src"] "ports" d["ports"] -
      "priority" d["priority"] "hits" self~hitCount(d["key"]))
  end
  return L~makestring("L", "0A"x)

/* ---- audit additions ---- */
::method audit
  expose publicIps storageAccts nsgs subnetNsg nicNsg defaultOutboundOff
  raw = self~audit:super
  out = .array~new
  do f over raw
    /* Azure has no public/private subnet; that finding is AWS-shaped */
    if f = "OK no findings" then iterate
    if f~left(28) = "FINDING public-ip-in-private" then iterate
    out~append(f)
  end
  do n over publicIps~allIndexes
    if publicIps[n]["sku"] = "Basic" then -
      out~append("FINDING basic-public-ip" n publicIps[n]["ip"] -
        "open by default and SKU retired; move to Standard")
  end
  do n over storageAccts~allIndexes
    s = storageAccts[n]
    if s["publicAccess"] = "enabled", s["blobPublic"] = "enabled" then -
      out~append("FINDING storage-public-access" n -
        "anonymous blob access possible")
  end
  do n over nsgs~allIndexes
    do r over nsgs[n]["rules"]
      parse var r prio name dir access proto src dst ports
      if dir = "in", access = "allow", src = "*" | src = "0.0.0.0/0" then do
        parse var ports lo "-" hi
        if ports = "*" then do; lo = 0; hi = 65535; end
        if hi = "" then hi = lo
        if lo <= 22, hi >= 22 then -
          out~append("FINDING ssh-open-to-world nsg" n "rule" name)
        if lo <= 3389, hi >= 3389 then -
          out~append("FINDING rdp-open-to-world nsg" n "rule" name)
      end
    end
  end
  do sn over self~subnetsDir~allIndexes
    if subnetNsg[sn] = .nil, defaultOutboundOff[sn] = .nil then -
      out~append("FINDING subnet-no-nsg-default-outbound" sn -
        "no NSG and implicit internet egress")
  end
  if out~items = 0 then out~append("OK no findings")
  return out

/* ---- az CLI ---- */
::method cli
  use arg cmd
  if cmd~left(12) = "interrogate " then return self~interrogate(cmd)
  parse var cmd "az" rest
  rest = rest~strip
  select
    when rest~left(13) = "group create " then do
      o = self~parseCliOptions(rest~substr(14), "name location", "name")
      if o["_error"] \= "" then return o["_error"]
      return self~createResourceGroup(o["name"], self~optOr(o, "location")); end
    when rest~left(13) = "group delete " then do
      o = self~parseCliOptions(rest~substr(14), "name yes!", "name")
      if o["_error"] \= "" then return o["_error"]
      return self~deleteResourceGroup(o["name"]); end
    when rest = "group list" then return self~resourceGroups
    when rest~left(20) = "network vnet create " then do
      o = self~parseCliOptions(rest~substr(21), -
        "resource-group name address-prefix cidr", "resource-group name")
      if o["_error"] \= "" then return o["_error"]
      cidr = self~optOr(o, "address-prefix cidr")
      if cidr = "" then return self~refuse("missing-option --address-prefix")
      return self~createVnet(o["resource-group"], o["name"], cidr); end
    when rest~left(27) = "network vnet subnet create " then do
      o = self~parseCliOptions(rest~substr(28), -
        "resource-group vnet-name name address-prefix cidr nsg", -
        "resource-group vnet-name name")
      if o["_error"] \= "" then return o["_error"]
      cidr = self~optOr(o, "address-prefix cidr")
      if cidr = "" then return self~refuse("missing-option --address-prefix")
      r = self~createSubnetAz(o["resource-group"], o["vnet-name"], -
        o["name"], cidr)
      if r~left(2) = "OK", self~optOr(o, "nsg") \= "" then -
        r = r || "0A"x || self~attachNsgSubnet(o["name"], o["nsg"])
      return r; end
    when rest~left(19) = "network nsg create " then do
      o = self~parseCliOptions(rest~substr(20), "resource-group name", -
        "resource-group name")
      if o["_error"] \= "" then return o["_error"]
      return self~createNsg(o["resource-group"], o["name"]); end
    when rest~left(24) = "network nsg rule create " then do
      o = self~parseCliOptions(rest~substr(25), -
        "resource-group nsg-name name priority direction access" -
        "protocol source-address-prefix destination-address-prefix" -
        "destination-port-range source-port-range", -
        "nsg-name name priority")
      if o["_error"] \= "" then return o["_error"]
      dir = "in"
      if self~optOr(o, "direction") = "Outbound" then dir = "out"
      access = self~optOr(o, "access")~lower
      if access = "" then access = "allow"
      proto = self~optOr(o, "protocol")~lower
      if proto = "" then proto = "tcp"
      src = self~optOr(o, "source-address-prefix")
      if src = "" then src = "*"
      dst = self~optOr(o, "destination-address-prefix")
      if dst = "" then dst = "*"
      ports = self~optOr(o, "destination-port-range")
      if ports = "" then ports = "*"
      return self~nsgRule(o["nsg-name"], o["priority"], o["name"], dir, -
        access, proto, src, dst, ports); end
    when rest~left(24) = "network nsg rule delete " then do
      o = self~parseCliOptions(rest~substr(25), -
        "resource-group nsg-name name", "nsg-name name")
      if o["_error"] \= "" then return o["_error"]
      return self~nsgDeleteRule(o["nsg-name"], o["name"]); end
    when rest~left(17) = "network nsg show " then do
      o = self~parseCliOptions(rest~substr(18), "resource-group name", "name")
      if o["_error"] \= "" then return o["_error"]
      return self~describeNsgs(o["name"]); end
    when rest = "network nsg list" then return self~describeNsgs("")
    when rest~left(19) = "network asg create " then do
      o = self~parseCliOptions(rest~substr(20), "resource-group name", -
        "resource-group name")
      if o["_error"] \= "" then return o["_error"]
      return self~createAsg(o["resource-group"], o["name"]); end
    when rest~left(10) = "vm create " then do
      o = self~parseCliOptions(rest~substr(11), -
        "resource-group name subnet ip nsg public-ip-sku public-ip", -
        "resource-group name subnet ip")
      if o["_error"] \= "" then return o["_error"]
      r = self~createVm(o["resource-group"], o["name"], o["subnet"], o["ip"])
      if r~left(2) \= "OK" then return r
      if self~optOr(o, "nsg") \= "" then -
        r = r || "0A"x || self~attachNsgNic(o["name"], o["nsg"])
      if self~optOr(o, "public-ip") \= "" then -
        r = r || "0A"x || self~createPublicIp(o["resource-group"], -
          o["name"]"-pip", self~optOr(o, "public-ip-sku"), -
          o["public-ip"], o["name"])
      return r; end
    when rest = "vm list" then return self~describeInstances("")
    when rest~left(8) = "vm show " then do
      o = self~parseCliOptions(rest~substr(9), "resource-group name", "name")
      if o["_error"] \= "" then return o["_error"]
      return self~describeInstances(o["name"]); end
    when rest~left(24) = "network public-ip create " then do
      o = self~parseCliOptions(rest~substr(25), -
        "resource-group name sku ip vm", "resource-group name ip")
      if o["_error"] \= "" then return o["_error"]
      return self~createPublicIp(o["resource-group"], o["name"], -
        self~optOr(o, "sku"), o["ip"], self~optOr(o, "vm")); end
    when rest~left(27) = "network route-table create " then do
      o = self~parseCliOptions(rest~substr(28), -
        "resource-group name vnet", "resource-group name vnet")
      if o["_error"] \= "" then return o["_error"]
      return self~createRouteTableAz(o["resource-group"], o["name"], -
        o["vnet"]); end
    when rest~left(26) = "network route-table route " then do
      o = self~parseCliOptions(rest~substr(27), -
        "resource-group route-table-name name address-prefix" -
        "next-hop-type next-hop", "route-table-name address-prefix")
      if o["_error"] \= "" then return o["_error"]
      hop = self~optOr(o, "next-hop-type")
      if hop = "VirtualAppliance" then hop = "VirtualAppliance:"o["next-hop"]
      if hop = "" then hop = "Internet"
      return self~udrRoute(o["route-table-name"], o["address-prefix"], hop); end
    when rest~left(27) = "network vnet peering create " then do
      o = self~parseCliOptions(rest~substr(28), -
        "resource-group vnet-name name remote-vnet allow-gateway-transit!", -
        "vnet-name remote-vnet")
      if o["_error"] \= "" then return o["_error"]
      gt = "no"
      if self~optOr(o, "allow-gateway-transit") = "true" then gt = "yes"
      return self~createPeering(o["vnet-name"], o["remote-vnet"], gt); end
    when rest~left(23) = "network bastion create " then do
      o = self~parseCliOptions(rest~substr(24), -
        "resource-group name subnet", "resource-group name subnet")
      if o["_error"] \= "" then return o["_error"]
      return self~createBastion(o["resource-group"], o["name"], o["subnet"]); end
    when rest~left(24) = "network firewall create " then do
      o = self~parseCliOptions(rest~substr(25), -
        "resource-group name subnet", "resource-group name subnet")
      if o["_error"] \= "" then return o["_error"]
      return self~createFirewall(o["resource-group"], o["name"], o["subnet"]); end
    when rest~left(23) = "storage account create " then do
      o = self~parseCliOptions(rest~substr(24), -
        "resource-group name public-network-access allow-blob-public-access", -
        "resource-group name")
      if o["_error"] \= "" then return o["_error"]
      pa = self~optOr(o, "public-network-access")
      if pa = "Disabled" then pa = "disabled"
      bp = self~optOr(o, "allow-blob-public-access")
      if bp = "true" then bp = "enabled"
      else if bp = "false" then bp = "disabled"
      return self~createStorageAccount(o["resource-group"], o["name"], pa, bp); end
    when rest~left(23) = "role assignment create " then do
      o = self~parseCliOptions(rest~substr(24), -
        "assignee role scope", "assignee role scope")
      if o["_error"] \= "" then return o["_error"]
      return self~roleAssign(o["assignee"], o["role"], o["scope"]); end
    when rest~left(16) = "identity assign " then do
      o = self~parseCliOptions(rest~substr(17), "resource-group name vm", "")
      if o["_error"] \= "" then return o["_error"]
      vm = self~optOr(o, "name vm")
      if vm = "" then return self~refuse("missing-option --name")
      return self~enableManagedIdentity(vm); end
    otherwise return self~refuse("az-cli-not-modelled" rest~word(1) -
      rest~word(2) rest~word(3))
  end

/* ---- journal replay + freeze ---- */
::method command
  expose vnetRg vnetCidrDir subnetRg vmRg
  use arg cmd
  parse var cmd verb rest
  select
    when verb = "az-group-create" then do
      parse var rest a b; return self~createResourceGroup(a, b); end
    when verb = "az-group-delete" then return self~deleteResourceGroup(rest~strip)
    when verb = "az-vnet-rg" then do
      parse var rest a b c
      vnetRg[a] = b; vnetCidrDir[a] = c; return "OK"; end
    when verb = "az-subnet-rg" then do
      parse var rest a b; subnetRg[a] = b; return "OK"; end
    when verb = "az-vm-rg" then do
      parse var rest a b; vmRg[a] = b; return "OK"; end
    when verb = "az-nsg-create" then do
      parse var rest a b; return self~createNsg(a, b); end
    when verb = "az-nsg-rule" then do
      parse var rest a b c d e f g h i
      return self~nsgRule(a,b,c,d,e,f,g,h,i); end
    when verb = "az-nsg-rule-delete" then do
      parse var rest a b; return self~nsgDeleteRule(a, b); end
    when verb = "az-nsg-attach-subnet" then do
      parse var rest a b; return self~attachNsgSubnet(a, b); end
    when verb = "az-nsg-attach-nic" then do
      parse var rest a b; return self~attachNsgNic(a, b); end
    when verb = "az-nsg-detach-nic" then -
      return self~detachNsgNic(rest~strip)
    when verb = "az-asg-create" then do
      parse var rest a b; return self~createAsg(a, b); end
    when verb = "az-asg-add" then do
      parse var rest a b; return self~asgAdd(a, b); end
    when verb = "az-public-ip" then do
      parse var rest a b c d e; return self~createPublicIp(a,b,c,d,e); end
    when verb = "az-peering" then do
      parse var rest a b c; return self~createPeering(a, b, c); end
    when verb = "az-gateway" then do
      parse var rest a b c; return self~createGateway(a, b, c); end
    when verb = "az-firewall" then do
      parse var rest a b c; return self~createFirewall(a, b, c); end
    when verb = "az-firewall-rule" then do
      parse var rest a b c d e f g
      return self~firewallRule(a,b,c,d,e,f,g); end
    when verb = "az-bastion" then do
      parse var rest a b c; return self~createBastion(a, b, c); end
    when verb = "az-default-outbound-off" then -
      return self~disableDefaultOutbound(rest~strip)
    when verb = "az-identity-assign" then -
      return self~enableManagedIdentity(rest~strip)
    when verb = "az-role-assign" then do
      parse var rest a b c; return self~roleAssign(a, b, c); end
    when verb = "az-storage-create" then do
      parse var rest a b c d; return self~createStorageAccount(a,b,c,d); end
    when verb = "az-storage-container" then do
      parse var rest a b c; return self~storageContainer(a, b, c); end
    otherwise return self~command:super(cmd)
  end
::method freeze
  expose rgs nsgs subnetNsg nicNsg asgs peerings publicIps -
    storageAccts identities roleAssigns bastions firewalls
  f = self~freeze:super
  dpos = f~pos("0A"x"digest ")
  state = f~left(dpos - 1)
  rest = f~substr(dpos + 8)
  parse var rest . "0A"x"journal" jcount "0A"x journalText
  L = .array~new
  do n over self~sortedKeys(rgs); L~append("az-rg" n rgs[n]); end
  do n over self~sortedKeys(nsgs)
    do r over nsgs[n]["rules"]; L~append("az-nsg-rule" n r); end
  end
  do n over self~sortedKeys(subnetNsg)
    L~append("az-subnet-nsg" n subnetNsg[n])
  end
  do n over self~sortedKeys(nicNsg); L~append("az-nic-nsg" n nicNsg[n]); end
  do n over self~sortedKeys(asgs)
    L~append("az-asg" n asgs[n]~makestring("L", ","))
  end
  do p over peerings; L~append("az-peering" p); end
  do n over self~sortedKeys(publicIps)
    p = publicIps[n]
    L~append("az-public-ip" n p["sku"] p["ip"] p["vm"])
  end
  do n over self~sortedKeys(storageAccts)
    s = storageAccts[n]
    L~append("az-storage" n s["publicAccess"] s["blobPublic"])
  end
  do n over self~sortedKeys(identities)
    L~append("az-identity" n identities[n])
  end
  do a over roleAssigns; L~append("az-role" a); end
  do n over self~sortedKeys(bastions); L~append("az-bastion" n); end
  do n over self~sortedKeys(firewalls)
    do r over firewalls[n]["rules"]; L~append("az-fw-rule" n r); end
  end
  if L~items > 0 then state = state || "0A"x || L~makestring("L", "0A"x)
  return state || "0A"x || "digest" self~digestOf(state) || "0A"x || -
    "journal" jcount || "0A"x || journalText

::requires "Cloud.cls"
