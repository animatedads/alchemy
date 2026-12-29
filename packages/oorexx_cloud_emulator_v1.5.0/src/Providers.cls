/* Providers.cls - cloud dialects over the common model, v1.3.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Each dialect keeps its own CLI shape and its own traps, faithfully:
   the emulator does what the provider does, audit names the finding. */

::class CommonCloud public subclass Cloud
::method init; use arg account, region, actor
  self~init:super("common", account, region, actor)

/* ---------------- AWS ---------------- */
::class AwsCloud public subclass Cloud
::method init; use arg account, region, actor
  if region = "" then region = "eu-west-2"
  self~init:super("aws", account, region, actor)
::method cli
  /* aws ec2 create-vpc --cidr-block 10.0.0.0/16 --name prod
     Options are parsed by name, any order, --opt value or
     --opt=value; unknown/missing options refused by name. */
  use arg cmd
  if cmd~left(12) = "interrogate " then return self~interrogate(cmd)
  parse var cmd "aws" svc verb rest
  svc = svc~strip; verb = verb~strip
  select
    when svc = "ec2", verb = "create-vpc" then do
      o = self~parseCliOptions(rest, "cidr-block name", "cidr-block name")
      if o["_error"] \= "" then return o["_error"]
      return self~createVpc(o["name"], o["cidr-block"]); end
    when svc = "ec2", verb = "create-subnet" then do
      o = self~parseCliOptions(rest, -
        "vpc vpc-id cidr-block name az public! private!", "cidr-block name")
      if o["_error"] \= "" then return o["_error"]
      vpc = self~optOr(o, "vpc vpc-id")
      if vpc = "" then return self~refuse("missing-option --vpc required")
      pub = "private"
      if o["public"] \= .nil, o["public"] \= "false", -
         o["public"] \= "private" then pub = "public"
      return self~createSubnet(o["name"], vpc, o["cidr-block"], -
        self~optOr(o, "az"), pub); end
    when svc = "ec2", verb = "create-security-group" then do
      o = self~parseCliOptions(rest, -
        "group-name name vpc vpc-id description", "")
      if o["_error"] \= "" then return o["_error"]
      name = self~optOr(o, "group-name name")
      vpc = self~optOr(o, "vpc vpc-id")
      if name = "" then -
        return self~refuse("missing-option --group-name required")
      if vpc = "" then return self~refuse("missing-option --vpc required")
      return self~createSg(name, vpc); end
    when svc = "ec2", verb = "describe-security-groups" then do
      o = self~parseCliOptions(rest, "group group-name group-ids name", "")
      if o["_error"] \= "" then return o["_error"]
      return self~describeSecurityGroups( -
        self~optOr(o, "group group-name group-ids name")); end
    when svc = "ec2", verb = "describe-instances" then do
      o = self~parseCliOptions(rest, "instance instance-ids name", "")
      if o["_error"] \= "" then return o["_error"]
      return self~describeInstances( -
        self~optOr(o, "instance instance-ids name")); end
    when svc = "ec2", verb = "describe-route-tables" then do
      o = self~parseCliOptions(rest, "route-table route-table-ids name", "")
      if o["_error"] \= "" then return o["_error"]
      return self~describeRouteTables( -
        self~optOr(o, "route-table route-table-ids name")); end
    when svc = "ec2", verb = "authorize-security-group-ingress" then do
      o = self~parseCliOptions(rest, "group group-name protocol port cidr", -
        "protocol port cidr")
      if o["_error"] \= "" then return o["_error"]
      sg = self~optOr(o, "group group-name")
      if sg = "" then return self~refuse("missing-option --group required")
      return self~sgRule(sg, "in", "allow", o["protocol"], -
        o["cidr"], o["port"]); end
    when svc = "ec2", verb = "authorize-security-group-egress" then do
      o = self~parseCliOptions(rest, "group group-name protocol port cidr", -
        "protocol port cidr")
      if o["_error"] \= "" then return o["_error"]
      sg = self~optOr(o, "group group-name")
      if sg = "" then return self~refuse("missing-option --group required")
      return self~sgRule(sg, "out", "allow", o["protocol"], -
        o["cidr"], o["port"]); end
    when svc = "ec2", verb = "revoke-security-group-ingress" then do
      o = self~parseCliOptions(rest, "group group-name protocol port cidr", -
        "protocol port cidr")
      if o["_error"] \= "" then return o["_error"]
      sg = self~optOr(o, "group group-name")
      if sg = "" then return self~refuse("missing-option --group required")
      return self~sgDeleteRule(sg, "in", o["protocol"], -
        o["cidr"], o["port"]); end
    when svc = "ec2", verb = "revoke-security-group-egress" then do
      o = self~parseCliOptions(rest, "group group-name protocol port cidr", -
        "protocol port cidr")
      if o["_error"] \= "" then return o["_error"]
      sg = self~optOr(o, "group group-name")
      if sg = "" then return self~refuse("missing-option --group required")
      return self~sgDeleteRule(sg, "out", o["protocol"], -
        o["cidr"], o["port"]); end
    when svc = "ec2", verb = "run-instances" then do
      o = self~parseCliOptions(rest, "name subnet subnet-id ip sg security-groups", -
        "name ip")
      if o["_error"] \= "" then return o["_error"]
      subnet = self~optOr(o, "subnet subnet-id")
      if subnet = "" then -
        return self~refuse("missing-option --subnet required")
      return self~createInstance(o["name"], subnet, o["ip"], -
        self~optOr(o, "sg security-groups"), "", "ec2"); end
    when svc = "s3", verb = "mb" then do
      o = self~parseCliOptions(rest, "", "")
      if o["_error"] \= "" then return o["_error"]
      if o["_pos"]~items \= 1 then -
        return self~refuse("missing-argument bucket name")
      return self~createBucket(o["_pos"][1], ""); end
    when svc = "s3api", verb = "put-bucket-acl" then do
      o = self~parseCliOptions(rest, "bucket acl", "bucket acl")
      if o["_error"] \= "" then return o["_error"]
      if o["acl"] = "public-read" then -
        return self~bucketSetPublic(o["bucket"], "public")
      return self~bucketSetPublic(o["bucket"], "private"); end
    when svc = "iam", verb = "create-user" then do
      o = self~parseCliOptions(rest, "user-name name", "")
      if o["_error"] \= "" then return o["_error"]
      name = self~optOr(o, "user-name name")
      if name = "" then -
        return self~refuse("missing-option --user-name required")
      return self~iamCreateUser(name); end
    otherwise return self~refuse("aws-cli-not-modelled" svc verb)
  end
::method createInstance
  /* AWS: no SG named = the VPC default SG, not open. Default SG
     allows inbound only from instances in that same group. */
  use arg name, subnet, privateIp, sg, az, kind
  if sg = "" then do
    subnets = self~subnetsDir
    if subnets[subnet] \= .nil then do
      vpc = subnets[subnet]["vpc"]
      sg = "default-"vpc
      r = self~defaultSg(vpc)
      if r~left(2) \= "OK", r~pos("sg-exists") = 0 then return r
    end
  end
  r = self~createInstance:super(name, subnet, privateIp, sg, az, kind)
  if sg~left(8) = "default-", r~left(2) = "OK" then -
    r = r "sg" sg "(vpc default, same-group only)"
  return r
::method defaultSg
  /* AWS default SG per VPC: allow all inbound from itself only
     (same group), egress allow-all. Not the whole VPC cidr. */
  use arg vpc, cidr
  name = "default-"vpc
  r = self~createSg(name, vpc)
  if r~left(2) = "OK" then -
    x = self~sgRule(name, "in", "allow", "all", "sg:"name, "0-65535")
  return r "self-referencing-all-ports same-group-only"

/* ---------------- Google Cloud ---------------- */
::class GcpCloud public subclass Cloud
::method init; use arg account, region, actor
  if region = "" then region = "europe-west2"
  self~init:super("gcp", account, region, actor)
::method cli
  /* gcloud compute networks create NAME --cidr 10.0.0.0/16
     Options by name, any order, --opt value or --opt=value. */
  use arg cmd
  if cmd~left(12) = "interrogate " then return self~interrogate(cmd)
  parse var cmd "gcloud" rest
  rest = rest~strip
  if rest~left(24) = "compute networks create " then do
    o = self~parseCliOptions(rest~substr(25), "cidr subnet-mode", "cidr")
    if o["_error"] \= "" then return o["_error"]
    if o["_pos"]~items < 1 then -
      return self~refuse("missing-argument network name")
    return self~createVpc(o["_pos"][1], o["cidr"])
  end
  if rest~left(30) = "compute firewall-rules create " then do
    o = self~parseCliOptions(rest~substr(31), -
      "network priority action rules source-ranges target-tags", -
      "network priority action rules source-ranges")
    if o["_error"] \= "" then return o["_error"]
    if o["_pos"]~items < 1 then -
      return self~refuse("missing-argument firewall-rule name")
    rules = o["rules"]; parse var rules proto ":" port
    if port = "" then port = "0-65535"
    return self~fwRule(o["priority"] o["action"]~lower proto port -
      o["source-ranges"] self~optOr(o, "target-tags"))
  end
  if rest~left(25) = "compute instances create " then do
    o = self~parseCliOptions(rest~substr(26), "subnet ip tags zone", -
      "subnet ip")
    if o["_error"] \= "" then return o["_error"]
    if o["_pos"]~items < 1 then -
      return self~refuse("missing-argument instance name")
    name = o["_pos"][1]
    r = self~createInstance(name, o["subnet"], o["ip"], "", "", "gce")
    if r~left(2) = "OK", self~optOr(o, "tags") \= "" then -
      x = self~tagInstance(name, o["tags"])
    return r
  end
  if rest = "compute firewall-rules list" then -
    return self~interrogate("interrogate gcp firewall --raw-only")
  return self~refuse("gcloud-not-modelled" rest~word(1) rest~word(2))
::method providerFirewall
  /* GCP: lowest priority number wins; implied deny ingress,
     implied allow egress. Tags select targets; untagged rule
     applies to all. Runs before SG check (there is no SG). */
  use arg srcIp, dst, proto, port
  fwRules = self~fwRulesList
  if fwRules~items = 0 then -
    return "DROP gcp-implied-deny-ingress" proto port -
      "no firewall rule allows it"
  best = ""; bestPrio = 999999; bestRule = ""
  do r over fwRules
    parse var r prio action rproto rport src tag
    if rproto \= "all", rproto \= proto then iterate
    if rport \= port, rport \= "0-65535" then iterate
    if \.Cloud~inCidr(srcIp, src) then iterate
    if tag \= "", \dst["tags"]~hasItem(tag) then iterate
    if prio < bestPrio then do
      bestPrio = prio; best = action; bestRule = r
    end
  end
  if bestRule \= "" then x = self~recordHit("fw|"bestRule)
  if best = "allow" then return ""
  if best = "deny" then -
    return "DROP gcp-firewall-deny priority" bestPrio proto port
  return "DROP gcp-implied-deny-ingress" proto port "from" srcIp
::method setSharedVpcHost
  use arg project
  x = self~sharedVpcHostSet(project)
  x = self~log("shared-vpc-host" project)
  return "OK shared-vpc host project" project -
    "service projects use its subnets, cannot create their own"
::method createSubnetInSharedVpc
  use arg name
  sharedVpcHost = self~sharedVpcHostGet
  if sharedVpcHost \= "" then -
    return self~refuse("shared-vpc service project cannot create subnet" -
      name "in host project" sharedVpcHost)
  return self~refuse("no-shared-vpc-host-set")

/* ---------------- Oracle OCI ---------------- */
::class OciCloud public subclass Cloud
::method init; use arg account, region, actor
  if region = "" then region = "uk-london-1"
  self~init:super("oci", account, region, actor)
::method cli
  /* oci network vcn create --compartment NAME --cidr 10.0.0.0/16 --name prod
     Options by name, any order. */
  use arg cmd
  if cmd~left(12) = "interrogate " then return self~interrogate(cmd)
  compartments = self~compartmentsDir
  parse var cmd "oci" rest
  rest = rest~strip
  if rest~left(19) = "network vcn create " then do
    o = self~parseCliOptions(rest~substr(20), "compartment cidr name", -
      "compartment cidr name")
    if o["_error"] \= "" then return o["_error"]
    if compartments[o["compartment"]] = .nil then -
      return self~refuse("no-compartment" o["compartment"] -
        "OCI resources live in compartments")
    return self~createVpc(o["name"], o["cidr"])
  end
  if rest~left(24) = "compute instance launch " then do
    o = self~parseCliOptions(rest~substr(25), -
      "compartment subnet ip name", "compartment subnet ip name")
    if o["_error"] \= "" then return o["_error"]
    if compartments[o["compartment"]] = .nil then -
      return self~refuse("no-compartment" o["compartment"])
    return self~createInstance(o["name"], o["subnet"], o["ip"], -
      "", "", "oci-instance")
  end
  if rest = "network security-list list" then -
    return self~interrogate("interrogate oci firewall --raw-only")
  return self~refuse("oci-cli-not-modelled" rest~word(1) rest~word(2))
::method securityList
  /* OCI security lists are subnet-level (like NACLs but stateful
     by default); NSGs are instance-level (like SGs). Both apply:
     traffic must pass list AND nsg - the classic confusion. */
  use arg name, subnet
  r = self~createSg(name, self~subnetVpc(subnet))
  return r "security-list-on-subnet" subnet
::method subnetVpc
  use arg subnet
  subnets = self~subnetsDir
  if subnets[subnet] = .nil then return ""
  return subnets[subnet]["vpc"]
::method nsg
  use arg name, vpc
  return self~createSg(name, vpc) "network-security-group instance-level"

/* ---------------- IBM Cloud ---------------- */
::class IbmCloud public subclass Cloud
::method init; use arg account, region, actor
  if region = "" then region = "eu-gb"
  self~init:super("ibm", account, region, actor)
::method cli
  /* ibmcloud is vpc-create NAME --cidr 10.0.0.0/16
     ibmcloud is instance-create NAME --subnet S --ip IP --sg SG
     ibmcloud is security-group-create NAME --vpc VPC
     ibmcloud is security-groups [--name SG]
     ibmcloud is instances [--name I] | routing-tables [--name RT]
     ibmcloud is security-group-rule-add SG --protocol tcp
       --port 22 --remote 0.0.0.0/0 [--direction inbound]
     ibmcloud is security-group-rule-delete SG --protocol tcp
       --port 22 --remote 0.0.0.0/0 [--direction inbound]
     Options by name, any order, --opt value or --opt=value. */
  use arg cmd
  if cmd~left(12) = "interrogate " then return self~interrogate(cmd)
  parse var cmd "ibmcloud" rest
  rest = rest~strip
  if rest~left(3) = "is " then rest = rest~substr(4)
  parse var rest verb args
  select
    when verb = "vpc-create" then do
      o = self~parseCliOptions(args, "cidr", "cidr")
      if o["_error"] \= "" then return o["_error"]
      if o["_pos"]~items < 1 then -
        return self~refuse("missing-argument vpc name")
      return self~createVpc(o["_pos"][1], o["cidr"]); end
    when verb = "instance-create" then do
      o = self~parseCliOptions(args, "subnet ip sg security-group", -
        "subnet ip")
      if o["_error"] \= "" then return o["_error"]
      if o["_pos"]~items < 1 then -
        return self~refuse("missing-argument instance name")
      return self~createInstance(o["_pos"][1], o["subnet"], o["ip"], -
        self~optOr(o, "sg security-group"), "", "vsi"); end
    when verb = "floating-ip-reserve" then do
      o = self~parseCliOptions(args, "instance ip", "instance ip")
      if o["_error"] \= "" then return o["_error"]
      if o["_pos"]~items < 1 then -
        return self~refuse("missing-argument floating-ip name")
      return self~assignPublicIp(o["instance"], o["ip"]) -
        "floating-ip" o["_pos"][1]; end
    when verb = "security-group-create" then do
      o = self~parseCliOptions(args, "vpc name", "")
      if o["_error"] \= "" then return o["_error"]
      name = self~optOr(o, "name")
      if name = "", o["_pos"]~items >= 1 then name = o["_pos"][1]
      if name = "" then -
        return self~refuse("missing-argument security-group name")
      if o["vpc"] = .nil then -
        return self~refuse("missing-option --vpc required")
      return self~createSg(name, o["vpc"]); end
    when verb = "security-groups" | verb = "security-group" then do
      o = self~parseCliOptions(args, "name id", "")
      if o["_error"] \= "" then return o["_error"]
      name = self~optOr(o, "name id")
      if name = "", o["_pos"]~items >= 1 then name = o["_pos"][1]
      return self~describeSecurityGroups(name); end
    when verb = "instances" | verb = "instance" then do
      o = self~parseCliOptions(args, "name id", "")
      if o["_error"] \= "" then return o["_error"]
      name = self~optOr(o, "name id")
      if name = "", o["_pos"]~items >= 1 then name = o["_pos"][1]
      return self~describeInstances(name); end
    when verb = "routing-tables" | verb = "routing-table" then do
      o = self~parseCliOptions(args, "name id", "")
      if o["_error"] \= "" then return o["_error"]
      name = self~optOr(o, "name id")
      if name = "", o["_pos"]~items >= 1 then name = o["_pos"][1]
      return self~describeRouteTables(name); end
    when verb = "security-group-rule-add" then do
      o = self~parseCliOptions(args, "protocol port remote cidr direction", -
        "protocol port")
      if o["_error"] \= "" then return o["_error"]
      if o["_pos"]~items < 1 then -
        return self~refuse("missing-argument security-group name")
      remote = self~optOr(o, "remote cidr")
      if remote = "" then -
        return self~refuse("missing-option --remote required")
      dir = "in"
      if self~optOr(o, "direction") = "outbound" then dir = "out"
      return self~sgRule(o["_pos"][1], dir, "allow", o["protocol"], -
        remote, o["port"]); end
    when verb = "security-group-rule-delete" then do
      o = self~parseCliOptions(args, "protocol port remote cidr direction", -
        "protocol port")
      if o["_error"] \= "" then return o["_error"]
      if o["_pos"]~items < 1 then -
        return self~refuse("missing-argument security-group name")
      remote = self~optOr(o, "remote cidr")
      if remote = "" then -
        return self~refuse("missing-option --remote required")
      dir = "in"
      if self~optOr(o, "direction") = "outbound" then dir = "out"
      return self~sgDeleteRule(o["_pos"][1], dir, o["protocol"], -
        remote, o["port"]); end
    otherwise return self~refuse("ibmcloud-not-modelled" verb)
  end
::method createPowerVsIbmi
  /* hoho: an I series in the cloud. PowerVS workspace instance,
     kind ibmi, behaviour stub answers 5250-shaped sign-on. */
  use arg name, subnet, ip, sg
  r = self~createInstance(name, subnet, ip, sg, "", "powervs-ibmi")
  if r~left(2) = "OK" then x = self~setBehaviour(name, "ibmi")
  return r "IBM i on PowerVS (virtual I series)"
::method providerFirewall
  /* IBM VPC: no floating IP = no inbound from internet, even in a
     public subnet. evaluate() already enforces public address;
     name it in IBM terms via audit instead. No opinion here. */
  return ""

::requires "Cloud.cls"
