/* test_pair.rex MODEL FOLDER - two domain controllers as a pair: power, roles,
   and a network in two halves. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg model root .
t = .AdTest~new("pair"); c = .SteelCage~fromFile(model, root); .local["PAIR_CAGE"] = c; clean = c~digest; at = c~steps~items
force = "Move-ADDirectoryServerOperationMasterRole DC2 PDCEmulator,RIDMaster"
t~is(c~thing("DESK")~client~net~dnsServer, "10.0.10.5 10.0.10.6", "a pair: a PC without the word dns asks both")
t~has(said("DESK: logon priya Winter-2026x"), "by DC1", "all is well"); t~is(said("DC2: (Get-ADDomain).RIDMaster"), "dc1.shop.example", "DC1 has the roles")
/* one goes dark */
call tell "power off DC1"; t~is(said("DC1: status"), "DC1 is off.", "nothing can be typed at a machine that is off")
t~has(said("TILL: logon priya Winter-2026x"), "by DC2", "the other one signs people on"); t~is(said("TILL: (Get-ADUser ann).SamAccountName"), "ann", "and answers the AD cmdlets")
t~has(said("TILL:" force "-Force"), "Access is denied", "priya cannot take the roles of the dead one"); t~is(said("DC2: (Get-ADDomain).RIDMaster"), "dc1.shop.example", "and has not")
call tell "DC2: New-ADUser zoe"; t~is(said("DC2: (Get-ADUser zoe).SamAccountName"), "zoe", "it can make accounts: it has a block of numbers of its own")
t~has(said("DC2:" force), "cannot be contacted", "a role is not given away by one who is lost"); t~is(said("DC2: (Get-ADDomain).PDCEmulator"), "dc1.shop.example", "and nothing has changed")
w = said("DC2: whatif" force "-Force"); t~has(w, "fsmopdc = DC2", "whatif tells of the role"); t~is(said("DC2: (Get-ADDomain).PDCEmulator"), "dc1.shop.example", "and puts it back")
call tell "DC2:" force "-Force"; t~is(said("DC2: (Get-ADDomain).PDCEmulator"), "dc2.shop.example", "with -Force the role is taken"); t~is(said("DC2: (Get-ADDomain).RIDMaster"), "dc2.shop.example", "both of them")
/* and comes back */
call tell "DC2: Set-ADUser ann -Title Boss"; call tell "power on DC1"
t~is(said("DC1: (Get-ADDomain).PDCEmulator"), "dc2.shop.example", "the old holder comes back and learns that the role is gone"); t~is(said("DC1: (Get-ADUser ann -Properties Title).Title"), "Boss", "with all that it missed")
t~is(said("DC1: Move-ADDirectoryServerOperationMasterRole DC1 0"), "", "a role is given back without force"); t~is(said("DC2: (Get-ADDomain).PDCEmulator"), "dc1.shop.example", "and both know it"); t~is(said("DC1: (Get-ADDomainController DC1).OperationMasterRoles"), "PDCEmulator", "Get-ADDomainController shows it")
t~has(said("DC1: Move-ADDirectoryServerOperationMasterRole DC1 SchemaMaster"), "not modelled", "three roles are not here"); t~has(said("DC1: Move-ADDirectoryServerOperationMasterRole DC9 0"), "Cannot contact", "a controller that does not exist")
call tell "DESK: logon priya Winter-2026x"; t~has(said("DESK: Move-ADDirectoryServerOperationMasterRole DC2 0 -Force"), "Access is denied", "priya cannot take a role, with force or without")
/* the service is started with the power, and what was only in the shell is gone */
call tell "DC1: $x = 5; Set-Content C:\kept.txt yes; Stop-Service NTDS"; call tell "power off DC1"; call tell "power on DC1"
t~is(said("DC1: Get-Content C:\kept.txt; ""[$x]"""), "yes" || "0a"x || "[]", "the disk stays, the memory does not"); t~has(said("DC1: status"), "directory running", "and the directory starts")
/* a PC */
call tell "DC1: New-GPO Till; gpme Till computer deny-logon GG-Finance; New-GPLink Till -Target 'DC=shop,DC=example'"; call tell "DC2: replicate"
call tell "TILL: logon priya Winter-2026x"; call tell "power off TILL"; call tell "power on TILL"; t~is(c~thing("TILL")~client~session == .nil, 1, "after a power cut nobody is signed on")
t~has(said("TILL: logon priya Winter-2026x"), "isn't allowed", "and the machine asked for its policy when it started"); call tell "DC1: Remove-GPO Till"
/* the network in two halves: both work, and both make the same name */
call tell "cut LEFT-RIGHT"; call tell "DC1: New-ADUser pat -Title Left"; call tell "DC1: wait 1h"; call tell "DC2: New-ADUser pat -Title Right"; call tell "DC2: New-ADUser only"
t~has(said("DESK: logon priya Winter-2026x"), "Signed in", "the left half works"); t~has(said("TILL: gpupdate"), "successfully", "the right half works"); t~has(said("DC2: replicate"), "1722", "and they cannot talk")
call tell "mend LEFT-RIGHT"; call tell "DC1: wait 1m"; a = said("DC1: (Get-ADUser -Filter * | Sort-Object SamAccountName).SamAccountName"); b = said("DC2: (Get-ADUser -Filter * | Sort-Object SamAccountName).SamAccountName")
t~is(a, b, "together again they agree"); t~has(a, "only", "nothing is lost"); t~has(a, "$DUPLICATE", "one of the two of one name was renamed, as AD does"); t~is(c~thing("DC1")~nic~domain~usn > 0, 1, "both hold")
/* sids are never given twice */
s = said("DC1: (Get-ADUser -Filter *).SID")~makeArray("0a"x); u = .set~new; do x over s; u~put(x~string); end; t~is(u~items, s~items, "no number was given twice")
say "    " c~rematch(c~steps~items - at); t~is(c~digest == clean, 1, "a rematch makes the same pair")
/* lines that make no pair */
s = .stream~new(model); lines = s~arrayIn; s~close; do i = 1 to lines~items; lines[i] = lines[i]~changestr("./people.ps1", model~left(model~lastPos("/")) || "people.ps1"); end
t~has(refusal(lines, "pair     DC1 DC2", "pair DC1 DC2 10.0.10.9"), "has no address of its own", "a pair of controllers takes no address")
t~has(refusal(lines, "pair     DC1 DC2", "pair DESK TILL"), "cannot be a pair", "two PCs are no pair"); t~has(refusal(lines, "10.0.10.6  vlan 10 port RIGHT:1  shop.example", "10.0.10.6  vlan 10 port RIGHT:1  other.example"), "two controllers of one domain", "nor two domains")
/* the cards of the palette name lines that build, and things to try that work */
dc = card("dc"); pc = card("adpc"); m = .array~of("switch CORE", "vlan 10 SHOP", "uses" dc["uses"][1], "dc DC1 10.0.10.5 vlan 10 port 1" dc["first"][1]); n = 1
do w over dc["words"]; parse var w w " = "; n = n + 1; m~append("dc DC"n "10.0.10."n + 4 "vlan 10 port" n w); end
do w over pc["words"]; parse var w w " = "; w = w~changestr("{dc}", "10.0.10.5,10.0.10.6"); n = n + 1; m~append("adpc PC"n "10.0.10."n + 40 "vlan 10 port" n w); end
m~append("pair DC1 DC2"); c = .SteelCage~new(m, root"/card"); bad = ""
do l over dc["try"]; if wrong(c~do("DC1:" l)) then bad = bad l";"; end
do l over pc["try"]; if wrong(c~do("PC4:" l)) then bad = bad l";"; end
t~is(bad, "", "the cards: their lines build a network, and each thing to try works")
exit t~finish
wrong: procedure; use arg text; return text = "" | text~pos("not modelled") > 0 | text~pos("cannot") > 0 | text~pos("not recognized") > 0 | text~pos("isn't available") > 0
card: procedure expose model
  use arg name
  f = .stream~new(model~left(model~lastPos("/")) || "../cards/"name".card"); d = .directory~new
  do l over f~arrayIn; parse var l k v; if \d~hasIndex(k) then d[k] = .array~new; d[k]~append(v~strip); end
  f~close
  return d
refusal: procedure expose root
  use arg lines, a, b
  m = .array~new; do l over lines; if l~left(1) \== "#" then l = l~changestr(a, b); m~append(l); end
  signal on syntax name no
  x = .SteelCage~new(m, root"/no")
  return "it was built"
no: return condition("O")["ADDITIONAL"][1]~string
::routine said
  use arg line
  return .local["PAIR_CAGE"]~do(line)
::routine tell
  use arg line
  return .local["PAIR_CAGE"]~do(line)
::requires "SteelCage.cls"
::requires "AdTest.cls"
