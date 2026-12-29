/* run_change_tests.rex - firewall change script tester.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
bad = 0; total = 0
call suite_mistake_caught
call suite_correct_idempotent
call suite_wrong_place
call suite_partial_and_nochange
call suite_eventual_rollback_rexx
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

setup: procedure
  c = .AwsCloud~new("acct-prod", "eu-west-2", "tom")
  x = c~cli("aws ec2 create-vpc --cidr-block 10.0.0.0/16 --name prod")
  x = c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
  x = c~createSg("web", "prod")
  x = c~createIgw("igw1", ""); x = c~attachIgw("igw1", "prod")
  x = c~addRoute("prod-main-rt", "0.0.0.0/0", "igw:igw1")
  x = c~createInstance("web1", "pub", "10.0.1.10", "web", "", "ec2")
  x = c~assignPublicIp("web1", "52.0.0.10")
  return c

suite_mistake_caught: procedure expose bad total
  c = setup()
  t = .ChangeTester~new(c)
  x = t~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  x = t~expect("world-ssh-shut", "203.0.113.9", "52.0.0.10", "tcp", 22, "DROP")
  x = t~expectAudit("no-ssh-world", "ssh-open-to-world", "absent")
  /* the mistake: meant office /32, typed 0.0.0.0/0 */
  script = .array~of( -
    "aws ec2 authorize-security-group-ingress --group web" -
    "--protocol tcp --port 22 --cidr 0.0.0.0/0")
  r = t~run(script)
  call check has(r, "PASS office-ssh"), "office ssh passes"
  call check has(r, "FAIL world-ssh-shut"), "world ssh caught"
  call check has(r, "FAIL no-ssh-world"), "audit catches ssh world"
  call check \t~passed, "mistake verdict FAIL"
  call check has(r, "rollback: sg-delete-rule web in tcp 0.0.0.0/0 22"), -
    "rollback plan generated"
  return

suite_correct_idempotent: procedure expose bad total
  c = setup()
  /* pre-existing world rule the script must replace with office */
  x = c~sgRule("web", "in", "allow", "tcp", "0.0.0.0/0", "22")
  t = .ChangeTester~new(c)
  x = t~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  x = t~expect("world-ssh-shut", "203.0.113.9", "52.0.0.10", "tcp", 22, "DROP")
  x = t~expect("https-still-shut", "203.0.113.9", "52.0.0.10", "tcp", 443, "DROP")
  /* revoke-then-authorize: rerun is a no-op in state */
  script = .array~of( -
    "aws ec2 revoke-security-group-ingress --group web --protocol tcp --port 22 --cidr 0.0.0.0/0", -
    "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 198.51.100.7/32")
  opts = .directory~new; opts["checkIdempotent"] = 1
  opts["actor"] = "change-script"
  r = t~run(script, opts)
  call check t~passed, "correct script passes:" r
  call check has(r, "PASS idempotent"), "rerun idempotent"
  /* a bare authorize rerun duplicates the rule: flagged */
  t2 = .ChangeTester~new(c)
  x = t2~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  dup = .array~of( -
    "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 198.51.100.7/32")
  r2 = t2~run(dup, opts)
  call check has(r2, "FAIL idempotent"), "duplicate authorize non-idempotent"
  call check has(r2, "non-idempotent"), "non-idempotent named"
  return

suite_wrong_place: procedure expose bad total
  c = setup()
  t = .ChangeTester~new(c)
  x = t~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  opts = .directory~new; opts["region"] = "us-east-1"
  opts["account"] = "acct-dev"
  script = .array~of( -
    "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 198.51.100.7/32")
  d0 = t~modelDigest
  r = t~run(script, opts)
  call check has(r, "FAIL target"), "wrong place fails"
  call check has(r, "wrong-account"), "wrong account named"
  call check has(r, "wrong-region"), "wrong region named"
  call check t~modelDigest = d0, "wrong place changed nothing"
  /* region named inside the script line itself */
  t2 = .ChangeTester~new(c)
  x = t2~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  script2 = .array~of( -
    "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 198.51.100.7/32 --region us-east-1")
  r2 = t2~run(script2)
  call check has(r2, "wrong-region"), "in-script region caught"
  call check t~modelDigest = d0, "in-script region changed nothing"
  return

suite_partial_and_nochange: procedure expose bad total
  c = setup()
  t = .ChangeTester~new(c)
  x = t~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  x = t~expect("office-https", "198.51.100.7", "52.0.0.10", "tcp", 443, "ALLOW")
  script = .array~of( -
    "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 22 --cidr 198.51.100.7/32", -
    "aws ec2 authorize-security-group-ingress --group nosuch --protocol tcp --port 443 --cidr 198.51.100.7/32", -
    "aws ec2 authorize-security-group-ingress --group web --protocol tcp --port 443 --cidr 198.51.100.7/32")
  r = t~run(script)
  call check has(r, "FAIL script"), "partial failure fails"
  call check has(r, "partial-failure at line 2"), "partial line named"
  call check has(r, "1 line(s) never ran"), "skipped counted"
  call check has(r, "PASS office-ssh"), "first line already applied"
  call check has(r, "FAIL office-https"), "https never opened"
  /* said OK, changed nothing: describe-only script */
  c2 = setup()
  t2 = .ChangeTester~new(c2)
  x = t2~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  script2 = .array~of("aws ec2 describe-security-groups --group web")
  r2 = t2~run(script2)
  call check has(r2, "ok-but-no-change"), "ok but no change named"
  call check has(r2, "FAIL office-ssh"), "probe still shut"
  return

suite_eventual_rollback_rexx: procedure expose bad total
  c = setup()
  t = .ChangeTester~new(c)
  x = t~expect("office-ssh", "198.51.100.7", "52.0.0.10", "tcp", 22, "ALLOW")
  opts = .directory~new; opts["eventualTicks"] = 3
  script = .array~of( -
    "rexx: x = cloud~sgRule('web','in','allow','tcp','198.51.100.7/32','22')")
  d0 = t~modelDigest
  r = t~run(script, opts)
  call check has(r, "PASS eventual-consistency"), "eventual named"
  call check has(r, "stale for 3 tick"), "stale window named"
  call check t~passed, "rexx script passes"
  rb = t~applyRollback
  call check has(rb, "PASS rollback"), "rollback verified"
  call check t~modelDigest = d0, "digest back to snapshot"
  call check has(c~evaluate("198.51.100.7", "52.0.0.10", "tcp", 22), -
    "DROP"), "ssh shut again after rollback"
  return

::requires "src/ChangeTester.cls"
::requires "src/Providers.cls"
