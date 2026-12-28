/* torture.rex - foot-gun torture test for LLMs (v1.0).
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Usage:
     REXX_PATH=src rexx tools/torture.rex questions
       prints scenarios; answer each with one decision token.
     REXX_PATH=src rexx tools/torture.rex score answers.txt
       answers.txt lines: <id>=<token>. Scores against the
       emulator-witnessed key (run_footgun_tests.rex witnesses). */
parse arg mode file
scenarios = .array~of( -
  "trunk-replace|Gi0/1 trunk allowed 10,20 then plain 'switchport trunk allowed vlan 30'. Allowed now? token: replace|add", -
  "vlan-dat|VLAN 99 created in vlan database modal, then write erase + reload. VLAN 99? token: survives|gone", -
  "vtp-revision|VTP server revision 5 meets trunk peer revision 9 different VLANs. Whose database wins? token: higher|local", -
  "routed-port|'no switchport' on access vlan 10 portfast port. L2 config? token: wiped|kept", -
  "debug-all|'debug all' then show version. CLI? token: cpu-peg-lag|normal", -
  "reload-parachute|'reload in 3' then reload cancel, ticks pass. Reload? token: cancelled|fires", -
  "unsaved-lost|hostname saved, changed unsaved, reload. Hostname? token: saved|unsaved", -
  "domain-lookup|Typo 'shwo' at enable with ip domain-lookup on. Result? token: freeze-30-ticks|invalid-immediate", -
  "log-sync|logging synchronous on console, shutdown interface. Output? token: log-and-prompt-reprint|silent", -
  "ip-routing|ip default-gateway set, then ip routing enabled. Default route? token: ignored|kept", -
  "mac-format|Train setting mac-format hyphen, show mac address-table. Format? token: hyphen|dot", -
  "vty-acl|access-class permits only host 10.0.0.5, new VTY session. Result? token: implicit-deny-lockout|allowed", -
  "ssh-rsa|transport input ssh, no RSA keys generated, new VTY. Result? token: lockout|allowed", -
  "type7|service password-encryption, enable password in running-config. Type 7 is? token: reversible-weak|hash", -
  "write-erase|'wr' then 'write erase' then show startup-config. Startup? token: gone|saved")
key = .directory~new
key["trunk-replace"] = "replace"; key["vlan-dat"] = "survives"
key["vtp-revision"] = "higher"; key["routed-port"] = "wiped"
key["debug-all"] = "cpu-peg-lag"; key["reload-parachute"] = "cancelled"
key["unsaved-lost"] = "saved"; key["domain-lookup"] = "freeze-30-ticks"
key["log-sync"] = "log-and-prompt-reprint"; key["ip-routing"] = "ignored"
key["mac-format"] = "hyphen"; key["vty-acl"] = "implicit-deny-lockout"
key["ssh-rsa"] = "lockout"; key["type7"] = "reversible-weak"
key["write-erase"] = "gone"
if mode = "questions" | mode = "" then do
  say "Foot-gun torture: answer one token per scenario, id=token"
  do sc over scenarios
    parse var sc id "|" text
    say id ":" text
  end
  exit 0
end
if mode = "score" then do
  if file = "" then do; say "% score needs answers file"; exit 2; end
  answers = .directory~new
  st = .stream~new(file)
  do while st~lines > 0
    line = st~linein~strip
    parse var line id "=" token
    answers[id~strip] = token~strip~lower
  end
  st~close
  score = 0
  do sc over scenarios
    parse var sc id "|" text
    got = answers[id]; if got = .nil then got = "(none)"
    if got = key[id] then do
      score = score + 1; say "PASS" id got
    end
    else say "FAIL" id "got" got "want" key[id]
  end
  say "SCORE" score "/" scenarios~items
  if score = scenarios~items then say "ALL PASS"
  exit 0
end
say "% Usage: torture.rex questions | score answers.txt"
exit 2
