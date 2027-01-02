/* test_http.rex -- python3 -m http.server, curl and wget of a virtual machine against the real ones.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. Needs oorexx_cisco_switch v3.6.2 (code: Muse).
 * tests/fixtures/http_python.txt holds each line and, in hex, what curl 8.5 printed for it on 2027-01-01, with Python 3.13's server
 * on the same files. Taken out of it: the fields Date and Last-Modified (the machines have no clock) and the version of Python.
 * No real server is needed to run this test.
 */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/http_python.txt"); lines = s~arrayIn; s~close
net = .Network~new("ROOM"); sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "vlan 10", "exit", "interface range GigabitEthernet0/1-2", "switchport access vlan 10", "exit", "end"))
ha = .VirtualLinux~new("WEB", "0200.5749.0001", "", 10); hb = .VirtualLinux~new("DEV", "0200.5749.0002", "", 10)
ha~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", ""); hb~setStatic("10.0.10.40", "255.255.255.0", "10.0.10.1", "")
net~add(sw); net~add(ha); net~add(hb); net~link(ha~port, sw~port(1), .NetworkConnector~fibre); net~link(hb~port, sw~port(2), .NetworkConnector~fibre)
room = .MachineRoom~new; web = room~linux(ha, "Debian 12 with bash."); dev = room~linux(hb, "Debian 12 with bash.")
nl = "0a"x; w = web~world
w~file("/www/page.html", "<h1>Hi</h1>" || nl); w~file("/www/a b.txt", "text" || nl); w~file("/www/d.json", "{}" || nl); w~file("/www/noext", "x"); w~file("/www/sub/s.txt", "s" || nl); w~file("/www/.hid", "h" || nl); w~file("/www/empty", "")
b = .mutableBuffer~new; do i = 0 to 19999; b~append("line " || right(i, 6, "0") || nl); end; w~file("/www/big.txt", b~string)
r = web~run("cd /www; python3 -m http.server 8123 > /dev/null 2>&1 &")
n = 0; fails = 0; script = ""
do from over .array~of(web, dev)                                   /* from the machine itself, and from another one */
  do line over lines
    if line~left(7) == "SCRIPT " then do; script = line~substr(8); iterate; end
    want = x2c(line~substr(5)~strip); n = n + 1; asked = script
    if from == dev then do; asked = script~changeStr("127.0.0.1", "10.0.10.30"); want = want~changeStr("127.0.0.1", "10.0.10.30"); end
    r = from~run(asked); got = ""
    do l over r~out~makeArray(nl); if l~abbrev("Server: SimpleHTTP") then l = l~word(1) l~word(2)~strip("T", "0d"x) || "0d"x; got = got || l || nl; end
    if r~out~right(1) \== nl, got \== "" then got = got~left(got~length - 1)
    if got == want then iterate
    fails = fails + 1
    say "FAIL" n asked; say "  got  [" || got~left(700)~changestr(nl, "|") || "]"; say "  want [" || want~left(700)~changestr(nl, "|") || "]"; if r~err \== "" then say "  err" r~err
  end
end
if fails = 0 then do; say "PASS test_http:" n "lines with curl and wget, as the real ones print them"; exit 0; end
say "FAIL test_http:" fails "of" n; exit 1
::requires "CageMachine.cls"
