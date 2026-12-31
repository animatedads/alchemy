/* test_cloud.rex MODEL FOLDER - a second controller in a cloud, at the end of
   a VPN. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.
   The cloud and its verdicts: Muse, oorexx_cloud_emulator v1.5.1. */
parse arg model root .
t = .AdTest~new("cloud"); c = .SteelCage~fromFile(model, root); at = c~steps~items; ok = "the last attempt was successful"
t~is(c~thing("DC2")~nic~domain~top <> "", 1, "it has its copy before anything is typed"); t~has(c~do("DC2: status"), "from DC1: last success 28", "and says when it came")
t~has(c~do("FARPC: logon priya Winter-2026x"), "by DC2", "a PC of its site signs on in the cloud"); t~has(c~do("HQPC: logon priya Winter-2026x"), "by DC1", "head office at home")
clean = c~digest; at = c~steps~items
/* the line falls: nothing in either direction */
c~do("spoil IBMC vpn-tunnel-down onprem")
t~has(c~do("IBMC: test 10.0.10.50 10.3.1.5 tcp 389"), "DROP", "tunnel down: nothing gets in"); t~has(c~do("IBMC: test 10.3.1.5 10.0.10.5 tcp 135"), "DROP", "and nothing gets out")
t~has(c~do("FARPC: logon priya Winter-2026x"), "by DC1", "its people sign on at head office"); t~has(c~do("DC2: replicate"), "1722", "replication fails")
c~do("DC1: Set-ADUser ann -Title Boss"); c~do("DC1: wait 3h"); t~is(c~do("DC2: (Get-ADUser ann -Properties Title).Title"), "", "three hours change nothing")
c~do("mend IBMC vpn-tunnel-down onprem"); t~has(c~do("DC2: replicate"), ok, "mended"); t~is(c~do("DC2: (Get-ADUser ann -Properties Title).Title"), "Boss", "and the change is there")
/* head office goes dark */
c~do("cut DC1"); t~has(c~do("HQPC: logon priya Winter-2026x"), "by DC2", "head office's controller is dead: the cloud serves"); t~has(c~do("HQPC: Get-ADUser ann"), "SamAccountName    : ann", "the AD cmdlets too"); c~do("mend DC1")
say "    " c~rematch(c~steps~items - at); t~is(c~digest == clean, 1, "a rematch puts everything back, the tunnel too")
/* a model whose cloud is shut: it is built, and says why there is no copy */
s = .stream~new(model); lines = .array~new
do l over s~arrayIn; if l~pos("vpn:onprem") = 0 then lines~append(l~changestr("./people.ps1", model~left(model~lastPos("/")) || "people.ps1")); end; s~close
c = .SteelCage~new(lines, root"/shut"); t~has(c~do("DC2: Get-ADUser ann"), "no copy of the domain yet", "no way home: no copy, and it says so")
c~do("IBMC: add-route shop-main-rt 10.0.10.0/24 vpn:onprem"); t~has(c~do("DC2: Get-ADUser ann"), "SamAccountName    : ann", "with a way home it fetches the copy at the next line")
/* the match */
m = .Match~new(model~left(model~lastPos("/")) || "../matches/nineports.match", root"/m")
t~is(m~judge, "6 of 8", "nineports: broken"); t~has(m~do("DC2: replicate"), "1722", "port 135 is open and replication still fails")
t~has(m~do("FARPC: logon ann Winter-2026x"), "Signed in as ann by DC2", "the leaver walks in by the cloud")
m~do("DC2: Disable-ADAccount ann"); t~is(m~judge~word(1) < 8, 1, "nineports: disabled by hand in the cloud, and the next leaver is not")
m~do("IBMC: sg-rule ad out allow tcp 10.0.10.5/32 49152-65535"); m~do("DC2: replicate"); t~is(m~judge, "8 of 8", "nineports: the dynamic ports are open to DC1 only")
do l over m~lines; if l~left(6) = "FAILED" then say "    " l~left(300); end
exit t~finish
::requires "Match.cls"
::requires "AdTest.cls"
