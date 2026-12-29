/* demo_interrogate.rex - interrogate a horrible AWS setup.
   Architecture: Tom Dyer. The vendor page is authentically
   useless; the audit layer underneath is the point. */
say "=== a horrible firewall, interrogated ==="
c = .AwsCloud~new("123456789012", "eu-west-2", "customer-admin")
say c~createVpc("prod", "10.0.0.0/16")
say c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
say c~createSg("web", "prod")
say c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "22")
say c~sgRule("web", "in", "allow", "tcp", "198.51.100.0/24", "22")
say c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "3306")
say c~createSg("forgotten", "prod")
say c~sgRule("forgotten", "in", "allow", "tcp", "0.0.0.0/0", "3389")
say c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2")
say c~assignPublicIp("web1", "52.0.0.10")
say c~createIgw("igw", "prod")
say c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw")
say "someone ssh's in from the internet:" -
  c~evaluate("203.0.113.9", "52.0.0.10", "tcp", 22)
say ""
say c~cli("interrogate aws firewall --page-size 3")
say ""
say c~effectiveRules("web1")
say ""
say "-- fix it, then ask again (stale read first: eventual consistency) --"
say c~sgDeleteRule("web", "in", "tcp", "0.0.0.0/0", "22")
say c~sgDeleteRule("web", "in", "tcp", "0.0.0.0/0", "3306")
say c~interrogate("interrogate aws firewall --stale --audit-only")
say c~interrogate("interrogate aws firewall --audit-only")
exit 0
::requires "Providers.cls"
