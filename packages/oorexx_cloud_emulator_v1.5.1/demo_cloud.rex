/* demo_cloud.rex - customer sets up AWS wrong, fixes it; IBM i in
   IBM Cloud behind the switch. Architecture: Tom Dyer. */
say "=== AWS: the classic wrong firewall ==="
c = .AwsCloud~new("customer", "eu-west-2", "customer-admin")
say c~cli('aws ec2 create-vpc --cidr-block 10.0.0.0/16 --name prod')
say c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
say c~createSubnet("priv", "prod", "10.0.2.0/24", "az-a", "private")
say c~createSg("web", "prod")
say c~cli('aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 0.0.0.0/0')
say c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2")
say c~assignPublicIp("web1", "52.0.0.10")
say "ssh from internet:" c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22)
say c~createIgw("igw1", "prod")
say c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw1")
say "ssh from internet:" c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22)
do f over c~audit; say " " f; end
say c~createRouteTable("priv-rt", "prod")
say c~associateRouteTable("priv", "priv-rt")
say c~createInstance("app1", "priv", "10.0.2.10", "web", "", "ec2")
say "app to internet:" c~evaluate("10.0.2.10", "203.0.113.1", "tcp", 443)
say "-- fix: ssh office-only, NAT in public subnet --"
say c~sgDeleteRule("web", "in", "tcp", "0.0.0.0/0", "22")
say c~sgRule("web", "in", "allow", "tcp", "198.51.100.0/24", "22")
say c~createNat("nat1", "pub")
say c~addRoute("priv-rt", "0.0.0.0/0", "nat:nat1")
say "ssh from internet:" c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22)
say "ssh from office:  " c~evaluate("198.51.100.7", "52.0.0.10", "tcp", 22)
say "app to internet:  " c~evaluate("10.0.2.10", "203.0.113.1", "tcp", 443)
say "chaos: other admin deletes the office rule"
say c~injectFault("sg-rule-deleted", "web|in|tcp|198.51.100.0/24|22")
say "ssh from office:  " c~evaluate("198.51.100.7", "52.0.0.10", "tcp", 22)
say "journal last:" c~journal[c~journal~items]

say
say "=== IBM Cloud: an I series in the cloud, via the switch ==="
sw = .CiscoSwitch~new("CORE")
x = sw~cli(.array~of("enable", "configure terminal", "vlan 10", "exit", -
  "interface GigabitEthernet0/1", "switchport access vlan 10", "exit", -
  "interface GigabitEthernet0/2", "switchport access vlan 10", "exit", "end"))
ibm = .IbmCloud~new("customer", "eu-gb", "customer-admin")
ibm~registerBehaviour("ibmi", .IbmiStub~new)
say ibm~cli('ibmcloud is vpc-create vpc1 --cidr 10.3.0.0/16')
say ibm~createSubnet("priv", "vpc1", "10.3.1.0/24", "az-a", "private")
say ibm~createSg("ibmi-sg", "vpc1")
say ibm~sgRule("ibmi-sg", "in", "allow", "tcp", "192.168.10.0/24", "23")
say ibm~addTrustedNetwork("192.168.10.0/24")
say ibm~createPowerVsIbmi("IBMI1", "priv", "10.3.1.10", "ibmi-sg")
edge = .CloudEdge~new("CLOUDEDGE", "0200.0C0C.0001", "192.168.10.1", 10, -
  ibm, "192.168.10.0/24", 10)
conn = .NetworkConnector~new("cloud-drop")
say conn~connect(edge, sw~port(1), .NetworkConnector~fibre)
pc = .NetworkEndpoint~new("PC1", "0200.0A0A.0001", "192.168.10.5", 10, "PC", "Host")
conn2 = .NetworkConnector~new("pc-drop")
say conn2~connect(pc, sw~port(2), .NetworkConnector~copper)
say pc~sendFrame("0200.0C0C.0001", "tcp", "192.168.10.5", "10.3.1.10", -
  23, 64, 0, "signon")
say edge~pump
do fr over pc~received; say "PC1 got:" fr["payload"]; end
say "from the internet:" ibm~evaluate("203.0.113.9", "10.3.1.10", "tcp", 23)
exit 0
::requires "Providers.cls"
::requires "Stubs.cls"
::requires "CloudEndpoint.cls"
