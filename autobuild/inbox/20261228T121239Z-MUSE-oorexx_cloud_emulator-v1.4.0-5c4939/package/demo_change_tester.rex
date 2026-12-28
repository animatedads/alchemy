/* demo_change_tester.rex - test the firewall script before it
   runs for real. Architecture: Tom Dyer. Code: Muse. */
c = .AwsCloud~new("acct-prod", "eu-west-2", "tom")
x = c~cli("aws ec2 create-vpc --cidr-block 10.0.0.0/16 --name prod")
x = c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
x = c~createSg("web", "prod")
x = c~createIgw("igw1", ""); x = c~attachIgw("igw1", "prod")
x = c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw1")
x = c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2")
x = c~assignPublicIp("web1", "52.0.0.10")

say "=== the script as first written: ssh for the office ==="
t = .ChangeTester~new(c)
x = t~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
x = t~expect("world-ssh-shut", "203.0.113.9", "52.0.0.10", "tcp", 22, "DROP")
x = t~expectAudit("no-ssh-world", "ssh-open-to-world", "absent")
mistake = .array~of( -
  "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 0.0.0.0/0")
say t~run(mistake)
say
say "=== rollback the mistake, then the corrected script ==="
say t~applyRollback
t2 = .ChangeTester~new(c)
x = t2~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
x = t2~expect("world-ssh-shut", "203.0.113.9", "52.0.0.10", "tcp", 22, "DROP")
x = t2~expectAudit("no-ssh-world", "ssh-open-to-world", "absent")
fixed = .array~of( -
  "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 198.51.100.7/32")
opts = .directory~new; opts["checkIdempotent"] = 1
say t2~run(fixed, opts)
say
say "(bare authorize rerun duplicates the rule, so idempotent"
say " FAILs above - revoke-then-authorize is the safe shape)"
exit 0
::requires "src/ChangeTester.cls"
::requires "src/Providers.cls"
