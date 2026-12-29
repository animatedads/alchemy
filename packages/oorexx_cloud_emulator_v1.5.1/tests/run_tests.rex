/* run_tests.rex - cloud emulator tests. Architecture: Tom Dyer. */
parse arg mode
bad = 0; total = 0
call suite_aws; call suite_nat_nacl; call suite_gcp; call suite_oci_ibm
call suite_iam_dns_lb_bucket; call suite_faults; call suite_freeze
call suite_v11; call suite_azure; call suite_v13
say total "checks," bad "failed"
if bad > 0 then exit 1
say "ALL PASS"; exit 0

check: procedure expose bad total
  parse arg cond, label
  total = total + 1
  if cond \= 1 then do; bad = bad + 1; say "FAIL" label; end
  return
has: procedure
  parse arg text, needle
  return text~pos(needle) > 0

suite_aws: procedure expose bad total
  c = .AwsCloud~new("acct", "eu-west-2", "tom")
  call check has(c~cli('aws ec2 create-vpc --cidr-block 10.0.0.0/16 --name prod'), "OK vpc"), "aws cli vpc"
  call check has(c~createVpc("prod", "10.1.0.0/16"), "REFUSED vpc-exists"), "dup vpc refused"
  call check has(c~createVpc("bad", "999.0.0.0/16"), "bad-cidr"), "bad cidr refused"
  call check has(c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public"), "OK subnet"), "pub subnet"
  call check has(c~createSubnet("x", "prod", "192.168.0.0/24", "az-a", "public"), "subnet-outside-vpc"), "outside refused"
  call check has(c~createSg("web", "prod"), "ingress-default-deny"), "sg default deny"
  call check has(c~sgRule("web", "in", "deny", "tcp", "0.0.0.0/0", "22"), "sg-allow-only"), "sg deny refused"
  call check has(c~cli('aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 0.0.0.0/0'), "OK sg"), "ssh open world"
  call check has(c~audit~makestring, "ssh-open-to-world"), "audit ssh"
  call check has(c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2"), "OK instance"), "instance"
  call check has(c~createInstance("badip", "pub", "10.0.9.10", "web", "", "ec2"), "ip-outside-subnet"), "bad ip refused"
  call check has(c~evaluate("203.0.113.9", "10.0.1.10", "tcp", 22), "private-address-not-routable"), "private not routable"
  x = c~assignPublicIp("web1", "52.0.0.10")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22), "no-route-to-internet"), "no igw route yet"
  x = c~createIgw("igw1", "")
  x = c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw1")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22), "igw-detached"), "igw detached dark"
  x = c~attachIgw("igw1", "prod")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22), "ALLOW"), "ssh allowed world (foot-gun works)"
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "sg-ingress-deny"), "443 denied by sg"
  x = c~sgDeleteRule("web", "in", "tcp", "0.0.0.0/0", "22")
  x = c~sgRule("web", "in", "allow", "tcp", "198.51.100.0/24", "22")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22), "sg-ingress-deny"), "ssh fixed"
  call check has(c~evaluate("198.51.100.7", "52.0.0.10", "tcp", 22), "ALLOW"), "office ssh ok"
  call check has(c~request("198.51.100.7", "52.0.0.10", "tcp", 22, ""), "ssh:"), "stub ssh"
  call check has(c~detachIgw("igw1"), "dark"), "detach igw"
  call check has(c~evaluate("198.51.100.7", "52.0.0.10", "tcp", 22), "igw-detached"), "dark after detach"
  call check has(c~cli('aws ec2 frobnicate'), "not-modelled"), "unknown cli refused"
  call check has(c~defaultSg("prod", "10.0.0.0/16"), "self-referencing"), "default sg"
  return

suite_nat_nacl: procedure expose bad total
  c = .AwsCloud~new("a", "r", "tom")
  x = c~createVpc("v", "10.0.0.0/16")
  x = c~createSubnet("pub", "v", "10.0.1.0/24", "az-a", "public")
  x = c~createSubnet("priv", "v", "10.0.2.0/24", "az-a", "private")
  x = c~createIgw("igw", "v")
  x = c~createRouteTable("pub-rt", "v")
  x = c~addRoute("pub-rt", "0.0.0.0/0", "igw:igw")
  x = c~associateRouteTable("pub", "pub-rt")
  x = c~createSg("app", "v")
  x = c~createInstance("app1", "priv", "10.0.2.10", "app", "", "ec2")
  call check has(c~evaluate("10.0.2.10", "203.0.113.1", "tcp", 443), "no-route-to-internet"), "private no nat route"
  x = c~createNat("nat1", "priv")
  x = c~createRouteTable("priv-rt", "v")
  x = c~addRoute("priv-rt", "0.0.0.0/0", "nat:nat1")
  x = c~associateRouteTable("priv", "priv-rt")
  call check has(c~evaluate("10.0.2.10", "203.0.113.1", "tcp", 443), "nat-has-no-internet-route"), "nat in private trap"
  call check has(c~audit~makestring, "nat-in-private-subnet"), "audit nat"
  x = c~createNat("nat2", "pub")
  x = c~createRouteTable("priv-rt2", "v")
  x = c~addRoute("priv-rt2", "0.0.0.0/0", "nat:nat2")
  x = c~associateRouteTable("priv", "priv-rt2")
  call check has(c~evaluate("10.0.2.10", "203.0.113.1", "tcp", 443), "ALLOW"), "nat egress ok"
  call check has(c~evaluate("203.0.113.1", "10.0.2.10", "tcp", 443), "private-address"), "nat inbound no"
  /* forgotten association: new subnet falls back to main RT (no routes) */
  x = c~createSubnet("forgotten", "v", "10.0.3.0/24", "az-a", "public")
  x = c~createInstance("f1", "forgotten", "10.0.3.10", "app", "", "ec2")
  x = c~assignPublicIp("f1", "52.0.0.99")
  x = c~sgRule("app", "in", "allow", "tcp", "0.0.0.0/0", "443")
  call check has(c~evaluate("203.0.113.9", "52.0.0.99", "tcp", 443), "no-route"), "forgotten association"
  /* NACL stateless return */
  x = c~createNacl("strict", "pub")
  x = c~naclRule("strict", 100, "allow", "in", "tcp", "0.0.0.0/0", "443")
  x = c~createInstance("w1", "pub", "10.0.1.10", "app", "", "ec2")
  x = c~assignPublicIp("w1", "52.0.0.10")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "nacl-return-deny"), "nacl ephemeral trap"
  x = c~naclRule("strict", 110, "allow", "out", "tcp", "0.0.0.0/0", "32768-65535")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "ALLOW"), "nacl fixed"
  x = c~naclRule("strict", 50, "deny", "in", "tcp", "203.0.113.0/24", "443")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "nacl-inbound-deny"), "nacl low number deny wins"
  return

suite_gcp: procedure expose bad total
  c = .GcpCloud~new("proj", "europe-west2", "tom")
  x = c~cli('gcloud compute networks create vpc1 --cidr 10.1.0.0/16')
  x = c~createSubnet("s1", "vpc1", "10.1.1.0/24", "az-a", "public")
  x = c~createInstance("vm1", "s1", "10.1.1.10", "", "", "gce")
  x = c~assignPublicIp("vm1", "34.0.0.10")
  x = c~createIgw("igw", "vpc1")
  x = c~addRoute("vpc1-main-rt", "0.0.0.0/0", "igw:igw")
  call check has(c~evaluate("203.0.113.9", "34.0.0.10", "tcp", 22), "gcp-implied-deny"), "gcp implied deny"
  x = c~cli('gcloud compute firewall-rules create allow-ssh --network vpc1 --priority 1000 --action ALLOW --rules tcp:22 --source-ranges 0.0.0.0/0 --target-tags ssh')
  call check has(c~evaluate("203.0.113.9", "34.0.0.10", "tcp", 22), "implied-deny"), "tag mismatch still denied"
  x = c~tagInstance("vm1", "ssh")
  call check has(c~evaluate("203.0.113.9", "34.0.0.10", "tcp", 22), "ALLOW"), "tagged allowed"
  x = c~cli('gcloud compute firewall-rules create deny-ssh --network vpc1 --priority 500 --action DENY --rules tcp:22 --source-ranges 203.0.113.0/24 --target-tags ssh')
  call check has(c~evaluate("203.0.113.9", "34.0.0.10", "tcp", 22), "gcp-firewall-deny priority 500"), "lower priority number wins"
  call check has(c~setSharedVpcHost("host-proj"), "shared-vpc"), "shared vpc"
  call check has(c~createSubnetInSharedVpc("s2"), "REFUSED shared-vpc"), "service project subnet refused"
  call check has(c~cli('gcloud compute widgets list'), "not-modelled"), "gcloud unknown refused"
  return

suite_oci_ibm: procedure expose bad total
  c = .OciCloud~new("tenancy", "uk-london-1", "tom")
  call check has(c~cli('oci network vcn create --compartment prod --cidr 10.2.0.0/16 --name vcn1'), "no-compartment"), "oci compartment required"
  x = c~createCompartment("prod", "")
  call check has(c~cli('oci network vcn create --compartment prod --cidr 10.2.0.0/16 --name vcn1'), "OK vpc"), "oci vcn"
  x = c~createSubnet("s1", "vcn1", "10.2.1.0/24", "ad-1", "public")
  call check has(c~securityList("sl1", "s1"), "security-list-on-subnet"), "oci security list"
  call check has(c~nsg("nsg1", "vcn1"), "network-security-group"), "oci nsg"
  call check has(c~cli('oci compute instance launch --compartment prod --subnet s1 --ip 10.2.1.10 --name vm1'), "OK instance"), "oci instance"
  i = .IbmCloud~new("acct", "eu-gb", "tom")
  i~registerBehaviour("ibmi", .IbmiStub~new)
  x = i~cli('ibmcloud is vpc-create vpc1 --cidr 10.3.0.0/16')
  x = i~createSubnet("priv", "vpc1", "10.3.1.0/24", "az-a", "private")
  x = i~createSg("ibmi-sg", "vpc1")
  x = i~sgRule("ibmi-sg", "in", "allow", "tcp", "192.168.10.0/24", "23")
  x = i~addTrustedNetwork("192.168.10.0/24")
  call check has(i~createPowerVsIbmi("IBMI1", "priv", "10.3.1.10", "ibmi-sg"), "PowerVS"), "ibmi in cloud"
  call check has(i~request("192.168.10.5", "10.3.1.10", "tcp", 23, ""), "5250 Sign On"), "5250 stub via vpn range"
  call check has(i~evaluate("203.0.113.9", "10.3.1.10", "tcp", 23), "private-address"), "ibmi not on internet"
  call check has(i~cli('ibmcloud is floating-ip-reserve fip1 --instance IBMI1 --ip 169.0.0.10'), "floating-ip"), "floating ip"
  x = i~createIgw("igw", "vpc1")
  x = i~addRoute("vpc1-main-rt", "0.0.0.0/0", "igw:igw")
  call check has(i~evaluate("203.0.113.9", "169.0.0.10", "tcp", 23), "sg-ingress-deny"), "floating ip but sg still denies world"
  return

suite_iam_dns_lb_bucket: procedure expose bad total
  c = .AwsCloud~new("a", "r", "tom")
  x = c~createBucket("data", "")
  x = c~bucketPut("data", "orders.csv", "secret")
  call check has(c~bucketGet("data", "orders.csv", "anonymous"), "bucket-private"), "private bucket"
  x = c~bucketSetPublic("data", "public")
  call check has(c~bucketGet("data", "orders.csv", "anonymous"), "secret"), "public bucket leaks"
  call check has(c~audit~makestring, "public-bucket"), "audit bucket"
  x = c~iamCreateUser("alice")
  x = c~iamPolicy("admin", "allow", "*", "*")
  x = c~iamAttach("alice", "admin")
  call check has(c~iamCan("alice", "s3:DeleteBucket", "data"), "ALLOW"), "star star allows"
  call check has(c~audit~makestring, "iam-admin-star-star"), "audit iam"
  x = c~iamPolicy("guard", "deny", "s3:DeleteBucket", "*")
  x = c~iamAttach("alice", "guard")
  call check has(c~iamCan("alice", "s3:DeleteBucket", "data"), "explicit-deny"), "explicit deny wins"
  x = c~iamCreateUser("bob")
  call check has(c~iamCan("bob", "s3:GetObject", "data"), "implicit-deny"), "implicit deny named"
  x = c~createZone("example.com")
  x = c~dnsRecord("example.com", "www", "52.0.0.10", 100)
  call check has(c~resolve("example.com", "www"), "52.0.0.10"), "dns resolve"
  call check has(c~resolve("example.com", "nope"), "NXDOMAIN"), "nxdomain"
  x = c~dnsRecord("example.com", "www", "52.0.0.20", 100)
  call check has(c~resolve("example.com", "www"), "52.0.0.10"), "ttl cache serves old"
  x = c~advanceTick(101)
  call check has(c~resolve("example.com", "www"), "52.0.0.20"), "ttl expiry new"
  x = c~createVpc("v", "10.0.0.0/16")
  x = c~createSubnet("s", "v", "10.0.1.0/24", "az-a", "public")
  x = c~createSg("web", "v")
  x = c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "80")
  x = c~createInstance("w1", "s", "10.0.1.10", "web", "az-a", "ec2")
  x = c~createInstance("w2", "s", "10.0.1.11", "web", "az-b", "ec2")
  x = c~createLb("alb", 80)
  x = c~lbAddTarget("alb", "w1"); x = c~lbAddTarget("alb", "w2")
  call check has(c~lbRequest("alb", "203.0.113.9"), "w1"), "lb first w1"
  call check has(c~lbRequest("alb", "203.0.113.9"), "w2"), "lb round robin w2"
  x = c~stopInstance("w1")
  call check has(c~lbRequest("alb", "203.0.113.9"), "w2"), "lb skips stopped"
  return

suite_faults: procedure expose bad total
  c = .AwsCloud~new("a", "r", "tom")
  x = c~createVpc("v", "10.0.0.0/16")
  x = c~createSubnet("pub", "v", "10.0.1.0/24", "az-a", "public")
  x = c~createSubnet("pub2", "v", "10.0.2.0/24", "az-b", "public")
  x = c~createIgw("igw", "v")
  x = c~addRoute("v-main-rt", "0.0.0.0/0", "igw:igw")
  x = c~createSg("web", "v")
  x = c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "443")
  x = c~createInstance("w1", "pub", "10.0.1.10", "web", "az-a", "ec2")
  x = c~assignPublicIp("w1", "52.0.0.10")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "ALLOW"), "baseline allow"
  x = c~injectFault("az-outage", "az-a")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "az-outage"), "az outage drops"
  call check has(c~startInstance("w1"), "az-outage"), "cannot start in dead az"
  x = c~clearFault("az-outage", "az-a")
  x = c~injectFault("route-blackhole", "pub")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "route-blackhole"), "blackhole"
  x = c~clearFault("route-blackhole", "pub")
  x = c~injectFault("sg-rule-deleted", "web|in|tcp|0.0.0.0/0|443")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "sg-ingress-deny"), "other admin deleted rule"
  call check has(c~journal~makestring, "other-admin"), "journal names other admin"
  x = c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "443")
  x = c~injectFault("clock-skew", "2000000")
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "cert-expired"), "clock skew cert"
  x = c~clearFault("clock-skew", "2000000")
  x = c~injectFault("quota-exceeded", "instances/1")
  call check has(c~createInstance("w2", "pub2", "10.0.2.10", "web", "az-b", "ec2"), "quota-exceeded"), "quota fault"
  x = c~setQuota("instances", 20)
  x = c~injectFault("region-evacuation", "")
  call check has(c~createInstance("w2", "pub2", "10.0.2.10", "web", "az-b", "ec2"), "region-evacuating"), "evacuation blocks create"
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 443), "region-evacuating"), "evacuation drops"
  x = c~clearFault("region-evacuation", "")
  call check has(c~injectFault("meteor", ""), "unknown-fault"), "unknown fault refused"
  call check has(c~clearFault("az-outage", "az-z"), "no-such-fault"), "clear missing fault refused"
  /* dns stale + nat exhaustion */
  x = c~createZone("z.example")
  x = c~dnsRecord("z.example", "www", "52.0.0.10", 10)
  y = c~resolve("z.example", "www")
  x = c~dnsRecord("z.example", "www", "52.0.0.20", 10)
  x = c~injectFault("dns-stale", "")
  x = c~advanceTick(20)
  call check has(c~resolve("z.example", "www"), "STALE"), "dns stale fault"
  x = c~createNat("nat1", "pub")
  x = c~injectFault("nat-exhaustion", "nat1")
  x = c~createSubnet("priv", "v", "10.0.3.0/24", "az-a", "private")
  x = c~createRouteTable("priv-rt", "v")
  x = c~addRoute("priv-rt", "0.0.0.0/0", "nat:nat1")
  x = c~associateRouteTable("priv", "priv-rt")
  x = c~createInstance("a1", "priv", "10.0.3.10", "web", "az-a", "ec2")
  call check has(c~evaluate("10.0.3.10", "203.0.113.1", "tcp", 443), "nat-port-exhaustion"), "nat exhaustion"
  return

suite_freeze: procedure expose bad total
  c = .AwsCloud~new("acct", "eu-west-2", "tom")
  x = c~createVpc("prod", "10.0.0.0/16")
  x = c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
  x = c~createIgw("igw1", "prod")
  x = c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw1")
  x = c~createSg("web", "prod")
  x = c~sgRule("web", "in", "allow", "tcp", "198.51.100.0/24", "443")
  x = c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2")
  x = c~assignPublicIp("web1", "52.0.0.10")
  x = c~createBucket("data", "")
  x = c~iamCreateUser("alice")
  f = c~freeze
  c2 = .Cloud~thaw(f, .AwsCloud)
  call check c~stateDigest = c2~stateDigest, "freeze/thaw digest identical"
  call check has(c2~evaluate("198.51.100.7", "52.0.0.10", "tcp", 443), "ALLOW"), "thawed cloud works"
  call check c~freeze = c~freeze, "freeze deterministic"
  call check has(c~command("frobnicate x"), "unknown-command"), "bad command refused"
  return

suite_v11: procedure expose bad total
  /* 1: CLI options by name, any order, = form; unknown/missing named */
  c = .AwsCloud~new("a", "r", "tom")
  call check has(c~cli('aws ec2 create-vpc --name prod --cidr-block=10.0.0.0/16'), "OK vpc"), "aws opts reordered = form"
  call check has(c~cli('aws ec2 create-subnet --name pub --public --cidr-block 10.0.1.0/24 --vpc prod --az az-a'), "OK subnet"), "aws subnet opts any order flag"
  call check has(c~cli('aws ec2 create-vpc --name x --bogus 1 --cidr-block 10.9.0.0/16'), "unknown-option --bogus"), "unknown option refused named"
  call check has(c~cli('aws ec2 create-vpc --name x'), "missing-option --cidr-block"), "missing option refused named"
  call check has(c~cli('aws ec2 create-vpc --name x --cidr-block'), "missing-value --cidr-block"), "missing value refused named"
  call check has(c~cli('aws ec2 authorize-security-group-ingress --cidr 0.0.0.0/0 --port 22 --protocol tcp --group web'), "no-sg web"), "authorize opts reordered reaches sg check"
  /* 5: create/describe/revoke AWS */
  call check has(c~cli('aws ec2 create-security-group --vpc prod --group-name web'), "OK sg web"), "aws create-security-group"
  call check has(c~cli('aws ec2 authorize-security-group-ingress --cidr 0.0.0.0/0 --port 22 --protocol tcp --group web'), "OK sg"), "aws authorize reordered"
  call check has(c~cli('aws ec2 describe-security-groups --group web'), "ingress allow tcp 0.0.0.0/0 22"), "aws describe sg rule"
  call check has(c~cli('aws ec2 describe-security-groups'), "security-group web"), "aws describe all sgs"
  call check has(c~cli('aws ec2 describe-security-groups --group nope'), "REFUSED no-sg nope"), "describe unknown sg refused"
  call check has(c~cli('aws ec2 revoke-security-group-ingress --port 22 --cidr 0.0.0.0/0 --group web --protocol tcp'), "OK deleted"), "aws revoke ingress"
  call check has(c~cli('aws ec2 revoke-security-group-ingress --group web --protocol tcp --port 22 --cidr 0.0.0.0/0'), "no-such-sg-rule"), "revoke twice refused named"
  call check has(c~cli('aws ec2 describe-route-tables'), "route-table prod-main-rt"), "aws describe route tables"
  call check has(c~cli('aws ec2 describe-route-tables --name prod-main-rt'), "associated pub (main-table fallback)"), "describe rt fallback assoc"
  /* 2: instance without SG gets VPC default, same-group only */
  x = c~createSubnet("priv", "prod", "10.0.2.0/24", "az-a", "private")
  call check has(c~cli('aws ec2 run-instances --ip 10.0.1.10 --subnet pub --name a1'), "sg default-prod (vpc default, same-group only)"), "no sg gets vpc default"
  x = c~createInstance("a2", "pub", "10.0.1.11", "", "", "ec2")
  x = c~createInstance("b1", "pub", "10.0.1.12", "web", "", "ec2")
  x = c~assignPublicIp("a1", "52.0.0.10")
  x = c~createIgw("igw", "prod")
  x = c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw")
  call check has(c~evaluate("10.0.1.11", "10.0.1.10", "tcp", 22), "ALLOW"), "default sg same-group allowed"
  call check has(c~evaluate("10.0.1.12", "10.0.1.10", "tcp", 22), "sg-ingress-deny default-prod"), "default sg other-group denied"
  call check has(c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22), "sg-ingress-deny default-prod"), "default sg internet denied not open"
  call check has(c~cli('aws ec2 describe-instances --name a1'), "sg default-prod"), "aws describe instance shows default sg"
  call check has(c~cli('aws ec2 describe-instances --name nope'), "REFUSED no-instance"), "describe unknown instance refused"
  /* freeze/thaw with default sg replay */
  f = c~freeze; c2 = .Cloud~thaw(f, .AwsCloud)
  call check c~stateDigest = c2~stateDigest, "v11 freeze thaw digest"
  /* 3: duplicate private IP in subnet, overlapping subnet CIDRs */
  call check has(c~createInstance("dup", "pub", "10.0.1.10", "web", "", "ec2"), "duplicate-private-ip 10.0.1.10 already used by a1"), "dup private ip refused"
  call check has(c~createSubnet("overlap", "prod", "10.0.1.128/25", "az-a", "private"), "subnet-cidr-overlap"), "overlapping subnet refused"
  call check has(c~createSubnet("exact", "prod", "10.0.1.0/24", "az-a", "private"), "subnet-cidr-overlap"), "identical subnet cidr refused"
  call check has(c~createSubnet("adjacent", "prod", "10.0.3.0/24", "az-a", "private"), "OK subnet"), "adjacent subnet ok"
  x = c~createVpc("other", "10.0.0.0/16")
  call check has(c~createSubnet("samecidr", "other", "10.0.1.0/24", "az-a", "private"), "OK subnet"), "same cidr other vpc ok"
  call check has(c~createSubnet("toobig", "prod", "10.0.0.0/15", "az-a", "private"), "subnet-outside-vpc"), "subnet wider than vpc refused"
  /* GCP/OCI/IBM options any order + unknown */
  g = .GcpCloud~new("p", "r", "tom")
  call check has(g~cli('gcloud compute networks create vpc1 --cidr=10.1.0.0/16'), "OK vpc"), "gcp = form"
  x = g~createSubnet("s1", "vpc1", "10.1.1.0/24", "az-a", "public")
  call check has(g~cli('gcloud compute firewall-rules create fw1 --target-tags=ssh --source-ranges=0.0.0.0/0 --rules=tcp:22 --action=ALLOW --priority=1000 --network=vpc1'), "OK fw-rule"), "gcp fw opts any order"
  call check has(g~cli('gcloud compute instances create vm1 --ip 10.1.1.10 --bogus 1 --subnet s1'), "unknown-option --bogus"), "gcp unknown option refused"
  call check has(g~cli('gcloud compute instances create vm1 --subnet s1'), "missing-option --ip"), "gcp missing option refused"
  o = .OciCloud~new("t", "r", "tom")
  x = o~createCompartment("prod", "")
  call check has(o~cli('oci network vcn create --name vcn1 --cidr 10.2.0.0/16 --compartment prod'), "OK vpc"), "oci opts any order"
  call check has(o~cli('oci network vcn create --name v2 --compartment prod'), "missing-option --cidr"), "oci missing refused"
  /* IBM equivalents */
  i = .IbmCloud~new("a", "eu-gb", "tom")
  x = i~cli('ibmcloud is vpc-create vpc1 --cidr 10.3.0.0/16')
  x = i~createSubnet("s1", "vpc1", "10.3.1.0/24", "az-a", "public")
  call check has(i~cli('ibmcloud is security-group-create --vpc vpc1 web-sg'), "OK sg web-sg"), "ibm sg create opts any order"
  call check has(i~cli('ibmcloud is security-group-rule-add web-sg --remote 0.0.0.0/0 --port 22 --protocol tcp'), "OK sg"), "ibm rule add reordered"
  call check has(i~cli('ibmcloud is security-groups --name web-sg'), "ingress allow tcp 0.0.0.0/0 22"), "ibm describe sg"
  call check has(i~cli('ibmcloud is instance-create vm1 --sg web-sg --ip 10.3.1.10 --subnet s1'), "OK instance"), "ibm instance opts any order"
  call check has(i~cli('ibmcloud is instances'), "instance vm1"), "ibm describe instances"
  call check has(i~cli('ibmcloud is routing-tables'), "route-table vpc1-main-rt"), "ibm describe route tables"
  call check has(i~cli('ibmcloud is security-group-rule-delete web-sg --port 22 --protocol tcp --remote 0.0.0.0/0'), "OK deleted"), "ibm revoke rule"
  call check has(i~cli('ibmcloud is security-groups --bogus 1'), "unknown-option --bogus"), "ibm unknown option refused"
  return


suite_azure: procedure expose bad total
  c = .AzureCloud~new("sub-1", "uksouth", "tom")
  call check has(c~cli('az network vnet create --resource-group rg1 --name hub --address-prefix 10.0.0.0/16'), "no-resource-group"), "azure rg required"
  call check has(c~cli('az group create --name rg1 --location uksouth'), "OK resource-group"), "az group"
  call check has(c~cli('az network vnet create --name hub --address-prefix 10.0.0.0/16 --resource-group rg1'), "OK vnet"), "az vnet any order"
  call check has(c~cli('az network vnet subnet create --resource-group rg1 --vnet-name hub --name web --address-prefix 10.0.1.0/24'), "OK subnet"), "az subnet"
  call check has(c~cli('az network nsg create --resource-group rg1 --name web-nsg'), "AllowVnetInBound"), "nsg defaults named"
  call check has(c~nsgRule("web-nsg", 99, "bad", "in", "allow", "tcp", "*", "*", "22"), "bad-nsg-priority"), "priority 99 refused"
  call check has(c~nsgRule("web-nsg", 65000, "bad", "in", "allow", "tcp", "*", "*", "22"), "bad-nsg-priority"), "priority 65000 refused"
  call check has(c~cli('az network nsg rule create --resource-group rg1 --nsg-name web-nsg --name ssh-office --priority 100 --direction Inbound --access Allow --protocol Tcp --source-address-prefix 198.51.100.0/24 --destination-address-prefix * --destination-port-range 22'), "OK nsg"), "nsg rule cli"
  call check has(c~nsgRule("web-nsg", 100, "dup", "in", "allow", "tcp", "*", "*", "80"), "nsg-priority-in-use"), "dup priority refused"
  call check has(c~attachNsgSubnet("web", "web-nsg"), "OK nsg"), "attach subnet nsg"
  call check has(c~cli('az vm create --resource-group rg1 --name web1 --subnet web --ip 10.0.1.10 --public-ip 20.0.0.10 --public-ip-sku Standard'), "Standard"), "vm standard pip"
  call check has(c~evaluate("203.0.113.9", "20.0.0.10", "tcp", 22), "nsg-subnet-deny"), "internet ssh denied default"
  call check has(c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22), "ALLOW"), "office ssh allowed"
  call check has(c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 443), "DenyAllInBound"), "443 denyall default named"
  /* NIC NSG must also allow: subnet allows office, NIC denies all ssh */
  call check has(c~createNsg("rg1", "nic-nsg"), "OK nsg"), "nic nsg"
  call check has(c~nsgRule("nic-nsg", 100, "deny-ssh", "in", "deny", "tcp", "*", "*", "22"), "OK nsg"), "nic deny rule"
  call check has(c~attachNsgNic("web1", "nic-nsg"), "BOTH allow"), "attach nic nsg"
  call check has(c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22), "nsg-nic-deny"), "both must allow trap"
  call check has(c~cli('az network nsg rule delete --resource-group rg1 --nsg-name nic-nsg --name deny-ssh'), "OK deleted"), "revoke nsg rule"
  call check has(c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22), "DenyAllInBound"), "empty nic nsg still denies internet"
  call check has(c~detachNsgNic("web1"), "OK nic"), "detach nic nsg"
  call check has(c~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22), "ALLOW"), "ssh back after detach"
  call check has(c~cli('az network nsg show --resource-group rg1 --name web-nsg'), "65001 AllowAzureLoadBalancerInBound"), "describe nsg defaults"
  call check has(c~cli('az vm list'), "web1"), "vm list"
  call check has(c~cli('az frobnicate thing'), "az-cli-not-modelled"), "unknown az refused"
  call check has(c~cli('az group create --name rg2 --bogus x'), "unknown-option"), "az unknown option refused"
  /* Basic vs Standard SKU */
  call check has(c~createSubnetAz("rg1", "hub", "app", "10.0.2.0/24"), "OK subnet"), "app subnet"
  call check has(c~createVm("rg1", "app1", "app", "10.0.2.10"), "OK vm"), "app vm"
  call check has(c~createPublicIp("rg1", "app-pip", "Basic", "20.0.0.20", "app1"), "open by default"), "basic pip"
  call check has(c~evaluate("203.0.113.9", "20.0.0.20", "tcp", 3389), "basic-public-ip open-by-default"), "basic open trap"
  call check has(c~audit~makestring, "basic-public-ip"), "audit basic sku"
  call check has(c~createVm("rg1", "app2", "app", "10.0.2.11"), "OK vm"), "app2 vm"
  call check has(c~createPublicIp("rg1", "app2-pip", "Standard", "20.0.0.21", "app2"), "secure by default"), "standard pip"
  call check has(c~evaluate("203.0.113.9", "20.0.0.21", "tcp", 3389), "standard-public-ip-secure-by-default"), "standard shut trap"
  /* ASG */
  call check has(c~createAsg("rg1", "web-asg"), "OK asg"), "asg"
  call check has(c~asgAdd("web-asg", "web1"), "OK"), "asg add"
  call check has(c~createNsg("rg1", "app-nsg"), "OK nsg"), "app nsg"
  call check has(c~nsgRule("app-nsg", 100, "from-web", "in", "allow", "tcp", "asg:web-asg", "*", "8080"), "OK nsg"), "asg rule"
  call check has(c~attachNsgSubnet("app", "app-nsg"), "OK"), "app subnet nsg"
  call check has(c~evaluate("10.0.1.10", "10.0.2.10", "tcp", 8080), "ALLOW"), "asg source allowed"
  call check has(c~evaluate("10.0.2.11", "10.0.2.10", "tcp", 8080), "ALLOW"), "default AllowVnetInBound lets non-asg in"
  call check has(c~nsgRule("app-nsg", 200, "deny-rest", "in", "deny", "tcp", "VirtualNetwork", "*", "8080"), "OK nsg"), "deny rest rule"
  call check has(c~evaluate("10.0.2.11", "10.0.2.10", "tcp", 8080), "nsg-subnet-deny"), "non-asg denied by 200"
  call check has(c~evaluate("10.0.1.10", "10.0.2.10", "tcp", 8080), "ALLOW"), "asg 100 beats deny 200"
  /* default outbound + disable */
  call check has(c~evaluate("10.0.2.11", "203.0.113.1", "tcp", 443), "via public-ip"), "outbound via pip"
  call check has(c~createVm("rg1", "priv1", "app", "10.0.2.12"), "OK vm"), "priv vm"
  call check has(c~evaluate("10.0.2.12", "203.0.113.1", "tcp", 443), "default-outbound-access"), "default outbound trap"
  call check has(c~disableDefaultOutbound("app"), "disabled"), "disable default outbound"
  call check has(c~evaluate("10.0.2.12", "203.0.113.1", "tcp", 443), "no-explicit-egress"), "no egress after disable"
  /* peering non-transitive + gateway transit */
  call check has(c~createVnet("rg1", "spokeA", "10.1.0.0/16"), "OK vnet"), "spokeA"
  call check has(c~createVnet("rg1", "spokeB", "10.2.0.0/16"), "OK vnet"), "spokeB"
  call check has(c~createSubnetAz("rg1", "spokeA", "sa", "10.1.1.0/24"), "OK subnet"), "sa subnet"
  call check has(c~createSubnetAz("rg1", "spokeB", "sb", "10.2.1.0/24"), "OK subnet"), "sb subnet"
  call check has(c~createVm("rg1", "a1", "sa", "10.1.1.10"), "OK vm"), "a1"
  call check has(c~createVm("rg1", "b1", "sb", "10.2.1.10"), "OK vm"), "b1"
  call check has(c~createPeering("hub", "spokeA", "no"), "non-transitive"), "peer hub-A"
  call check has(c~createPeering("hub", "spokeB", "no"), "OK peering"), "peer hub-B"
  call check has(c~evaluate("10.0.1.10", "10.1.1.10", "tcp", 443), "ALLOW"), "direct peering works"
  call check has(c~evaluate("10.1.1.10", "10.2.1.10", "tcp", 443), "peering-non-transitive"), "spoke-spoke non-transitive"
  /* UDR blackhole + firewall */
  call check has(c~createRouteTableAz("rg1", "app-rt", "hub"), "OK route-table"), "udr table"
  call check has(c~udrRoute("app-rt", "203.0.113.0/24", "None"), "OK route"), "udr none"
  call check has(c~associateRouteTable("app", "app-rt"), "OK"), "associate udr"
  call check has(c~evaluate("10.0.2.10", "203.0.113.1", "tcp", 443), "udr-next-hop-none"), "udr blackhole"
  call check has(c~createSubnetAz("rg1", "hub", "AzureFirewallSubnet", "10.0.3.0/26"), "OK subnet"), "fw subnet"
  call check has(c~createFirewall("rg1", "fw1", "web"), "firewall-subnet-name"), "fw wrong subnet refused"
  call check has(c~createFirewall("rg1", "fw1", "AzureFirewallSubnet"), "OK azure-firewall"), "fw create"
  call check has(c~udrRoute("app-rt", "0.0.0.0/0", "VirtualAppliance:fw1"), "OK route"), "udr to fw"
  call check has(c~evaluate("10.0.2.10", "198.51.100.1", "tcp", 443), "azure-firewall-deny"), "fw default deny"
  call check has(c~firewallRule("fw1", 100, "allow-web", "allow", "10.0.2.0/24", "*", "443"), "OK firewall"), "fw rule"
  call check has(c~evaluate("10.0.2.10", "198.51.100.1", "tcp", 443), "ALLOW"), "fw allows"
  /* Bastion */
  call check has(c~createSubnetAz("rg1", "hub", "AzureBastionSubnet", "10.0.4.0/26"), "OK subnet"), "bastion subnet /26"
  call check has(c~createBastion("rg1", "bas1", "web"), "bastion-subnet-name"), "bastion wrong subnet name"
  call check has(c~createBastion("rg1", "bas1", "AzureBastionSubnet"), "OK bastion"), "bastion create"
  call check has(c~bastionConnect("bas1", "web1", 22), "ALLOW bastion"), "bastion connect no public ip needed"
  call check has(c~bastionConnect("bas1", "a1", 22), "bastion-other-vnet"), "bastion other vnet"
  /* managed identity + RBAC inheritance */
  call check has(c~enableManagedIdentity("app1"), "principal-app1"), "managed identity"
  call check has(c~rbacCan("principal-app1", "blob-read", "rg:rg1/resource:store1"), "rbac-no-assignment"), "identity is not permission"
  call check has(c~cli('az role assignment create --assignee principal-app1 --role StorageBlobDataReader --scope rg:rg1'), "inherited"), "role assign cli"
  call check has(c~rbacCan("principal-app1", "blob-read", "rg:rg1/resource:store1"), "ALLOW"), "rg scope inherited"
  call check has(c~rbacCan("principal-app1", "blob-write", "rg:rg1/resource:store1"), "DENY"), "reader cannot write"
  call check has(c~rbacCan("principal-app1", "blob-read", "rg:other/resource:store1"), "DENY"), "other rg denied"
  call check has(c~roleAssign("principal-app1", "Contributor", "rg:rg1"), "OK role"), "contributor"
  call check has(c~rbacCan("principal-app1", "role-assign", "rg:rg1"), "DENY"), "contributor cannot grant"
  /* storage two switches */
  call check has(c~cli('az storage account create --resource-group rg1 --name store1 --public-network-access Disabled --allow-blob-public-access true'), "OK storage"), "storage cli"
  call check has(c~storageContainer("store1", "pub", "blob"), "OK container"), "public container"
  call check has(c~storageGet("store1", "pub", "anonymous"), "storage-public-access-disabled"), "account switch wins"
  call check has(c~createStorageAccount("rg1", "store2", "enabled", "enabled"), "OK storage"), "store2"
  call check has(c~storageContainer("store2", "pub", "blob"), "OK"), "store2 container"
  call check has(c~storageGet("store2", "pub", "anonymous"), "ALLOW anonymous"), "both switches open"
  call check has(c~audit~makestring, "storage-public-access"), "audit storage"
  /* freeze/thaw replay */
  f = c~freeze
  c2 = .Cloud~thaw(f, .AzureCloud)
  call check c2~stateDigest = c~stateDigest, "azure freeze thaw digest"
  call check has(c2~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22), "ALLOW"), "thawed azure evaluates"
  /* delete RG deletes contents */
  call check has(c~deleteResourceGroup("rg1"), "everything in it"), "delete rg cascade named"
  return

suite_v13: procedure expose bad total
  /* AWS: horrible page + useful audit */
  c = .AwsCloud~new("123456789012", "eu-west-2", "tom")
  x = c~createVpc("prod", "10.0.0.0/16")
  x = c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
  x = c~createSg("web", "prod")
  x = c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "22")
  x = c~sgRule("web", "in", "allow", "tcp", "198.51.100.0/24", "22")
  x = c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "3306")
  x = c~createSg("orphan", "prod")
  x = c~sgRule("orphan", "in", "allow", "tcp", "0.0.0.0/0", "3389")
  x = c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2")
  x = c~assignPublicIp("web1", "52.0.0.10")
  x = c~createIgw("igw", "prod")
  x = c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw")
  y = c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22)
  out = c~cli("interrogate aws firewall --page-size 3")
  call check has(out, "arn:aws:ec2:eu-west-2:123456789012:security-group/sg-"), "aws arn useless"
  call check has(out, "ResponseMetadata"), "aws response metadata"
  call check has(out, "NextToken:"), "aws pagination token"
  call check has(out, "EXPOSED: ssh (22) open to 0.0.0.0/0"), "audit ssh exposed"
  call check has(out, "EXPOSED: database port 3306"), "audit db exposed"
  call check has(out, "REDUNDANT"), "audit redundant office rule"
  call check has(out, "DOES-NOTHING: attached to nothing"), "audit orphan sg"
  call check has(out, "UNUSED: hit count 0"), "audit unused hits"
  call check has(out, "(hits 1)"), "hit count recorded"
  call check has(out, "summary:"), "audit summary"
  parse var out . "NextToken:" tok .
  tok = tok~strip~word(1)
  out2 = c~interrogate("interrogate aws firewall --page-size 3 --page" tok)
  call check has(out2, "SecurityGroups"), "page 2 via token"
  call check has(c~interrogate("interrogate aws firewall --page invented"), "InvalidParameterValue"), "bad token vendor error"
  call check has(c~interrogate("interrogate azure firewall"), "InvalidClientTokenId"), "wrong provider refused vendor style"
  call check has(c~interrogate("interrogate aws buckets"), "ValidationError"), "only firewall modelled"
  call check has(c~effectiveRules("web1"), "effective firewall for web1"), "effective rules"
  call check has(c~effectiveRules("nope"), "REFUSED no-instance"), "effective unknown refused"
  /* eventual consistency: snapshot, change, stale read misses it */
  x = c~sgRule("web", "in", "allow", "tcp", "203.0.113.0/24", "8443")
  stale = c~interrogate("interrogate aws firewall --stale --audit-only")
  call check has(stale, "eventual-consistency: stale read"), "stale read named"
  call check \has(stale, "8443"), "stale read misses new rule"
  fresh = c~interrogate("interrogate aws firewall --audit-only")
  call check has(fresh, "8443"), "fresh read sees new rule"
  /* throttling */
  x = c~setApiThrottle(1)
  y = c~interrogate("interrogate aws firewall --audit-only")
  call check has(c~interrogate("interrogate aws firewall --audit-only"), "ThrottlingException"), "aws throttling"
  x = c~setApiThrottle(0)
  /* NACL wrong layer: sg allows 443, nacl denies it first */
  x = c~createNacl("strict", "pub")
  x = c~naclRule("strict", 50, "deny", "in", "tcp", "0.0.0.0/0", "443")
  x = c~naclRule("strict", 100, "allow", "in", "tcp", "0.0.0.0/0", "443")
  x = c~sgRule("web", "in", "allow", "tcp", "198.51.100.0/24", "443")
  out3 = c~interrogate("interrogate aws firewall --audit-only")
  call check has(out3, "SHADOWED"), "nacl rule shadowed by lower number"
  call check has(out3, "WRONG-LAYER"), "sg allow blocked at nacl layer"
  /* Azure: etag/provisioningState, shadowed, wrong layer subnet vs NIC */
  a = .AzureCloud~new("sub-1", "uksouth", "tom")
  x = a~createResourceGroup("rg1", "uksouth")
  x = a~createVnet("rg1", "hub", "10.0.0.0/16")
  x = a~createSubnetAz("rg1", "hub", "web", "10.0.1.0/24")
  x = a~createNsg("rg1", "web-nsg")
  x = a~nsgRule("web-nsg", 100, "deny-ssh-world", "in", "deny", "tcp", "*", "*", "22")
  x = a~nsgRule("web-nsg", 200, "ssh-office", "in", "allow", "tcp", "198.51.100.0/24", "*", "22")
  x = a~nsgRule("web-nsg", 300, "rdp-world", "in", "allow", "tcp", "*", "*", "3389")
  x = a~attachNsgSubnet("web", "web-nsg")
  x = a~createNsg("rg1", "nic-nsg")
  x = a~nsgRule("nic-nsg", 100, "deny-rdp", "in", "deny", "tcp", "*", "*", "3389")
  x = a~createVm("rg1", "web1", "web", "10.0.1.10")
  x = a~attachNsgNic("web1", "nic-nsg")
  x = a~createPublicIp("rg1", "web-pip", "Standard", "20.0.0.10", "web1")
  y = a~evaluate("198.51.100.7", "20.0.0.10", "tcp", 22)
  aout = a~cli("interrogate azure firewall --page-size 4")
  call check has(aout, "provisioningState"), "azure provisioningState useless"
  call check has(aout, "etag"), "azure etag"
  call check has(aout, "/subscriptions/sub-1/resourceGroups/rg1/providers/Microsoft.Network"), "azure resource id"
  call check has(aout, "SHADOWED"), "azure ssh-office shadowed by deny 100"
  call check has(aout, "WRONG-LAYER"), "azure rdp allow blocked at nic layer"
  call check has(aout, "DenyAllInBound"), "azure defaults in inventory"
  call check has(a~effectiveRules("web1"), "both must allow"), "azure effective both layers"
  x = a~setApiThrottle(0)
  y = a~interrogate("interrogate azure firewall --throttle-after 1 --audit-only")
  call check has(a~interrogate("interrogate azure firewall --audit-only"), "TooManyRequests"), "azure 429 throttling"
  /* GCP */
  g = .GcpCloud~new("proj-1", "europe-west2", "tom")
  x = g~cli('gcloud compute networks create vpc1 --cidr 10.1.0.0/16')
  x = g~createSubnet("s1", "vpc1", "10.1.1.0/24", "az-a", "public")
  x = g~cli('gcloud compute firewall-rules create allow-ssh --network vpc1 --priority 1000 --action ALLOW --rules tcp:22 --source-ranges 0.0.0.0/0 --target-tags ssh')
  x = g~cli('gcloud compute firewall-rules create deny-ssh --network vpc1 --priority 500 --action DENY --rules tcp:22 --source-ranges 0.0.0.0/0 --target-tags ssh')
  x = g~createInstance("vm1", "s1", "10.1.1.10", "", "", "gce")
  gout = g~cli("interrogate gcp firewall")
  call check has(gout, "compute#firewallList"), "gcp kind useless"
  call check has(gout, "selfLink"), "gcp selfLink"
  call check has(gout, "fingerprint"), "gcp fingerprint"
  call check has(gout, "DOES-NOTHING"), "gcp tag with no instance does nothing"
  call check has(g~cli("gcloud compute firewall-rules list"), "compute#firewall"), "gcloud list native"
  /* OCI */
  o = .OciCloud~new("tenancy", "uk-london-1", "tom")
  x = o~createCompartment("prod", "")
  x = o~cli('oci network vcn create --compartment prod --cidr 10.2.0.0/16 --name vcn1')
  x = o~createSubnet("s1", "vcn1", "10.2.1.0/24", "ad-1", "public")
  x = o~securityList("sl1", "s1")
  x = o~sgRule("sl1", "in", "allow", "tcp", "0.0.0.0/0", "22")
  oout = o~cli("interrogate oci firewall")
  call check has(oout, "ocid1.securitylist"), "oci ocid useless"
  call check has(oout, "lifecycle-state"), "oci lifecycle state"
  call check has(oout, "DOES-NOTHING"), "oci security list unattached to instance named"
  /* IBM */
  i = .IbmCloud~new("acct", "eu-gb", "tom")
  x = i~cli('ibmcloud is vpc-create vpc1 --cidr 10.3.0.0/16')
  x = i~createSubnet("s1", "vpc1", "10.3.1.0/24", "az-a", "public")
  x = i~createSg("web-sg", "vpc1")
  x = i~sgRule("web-sg", "in", "allow", "tcp", "0.0.0.0/0", "22")
  x = i~createInstance("vm1", "s1", "10.3.1.10", "web-sg", "", "vsi")
  iout = i~cli("interrogate ibm firewall")
  call check has(iout, "crn:v1:bluemix:public:is:eu-gb"), "ibm crn useless"
  call check has(iout, "total_count"), "ibm total_count"
  call check has(iout, "EXPOSED: ssh"), "ibm audit ssh exposed"
  return


::requires "Providers.cls"
::requires "Stubs.cls"
::requires "Azure.cls"
