call check c2x(.DnsRdata~encode("A",.array~of("192.0.2.10"))) == "C000020A","A"
call check c2x(.DnsRdata~encode("AAAA",.array~of("2001:db8::10"))) == "20010DB8000000000000000000000010","compressed IPv6"
call check c2x(.DnsRdata~encode("AAAA",.array~of("::ffff:192.0.2.1"))) == "00000000000000000000FFFFC0000201","mixed IPv6"
call check c2x(.DnsRdata~encode("AAAA",.array~of("::"))) == copies("0",32),"zero IPv6"
call check c2x(.DnsRdata~encode("AAAA",.array~of("1:2:3:4:5:6:7:8"))) == "00010002000300040005000600070008","full IPv6"
call check .DnsRdata~ipv6("1:::2") == .nil,"bad IPv6"
call check .DnsRdata~ipv6("1::2::3") == .nil,"two IPv6 compression markers"
call check .DnsRdata~ipv4("1.2.3.4.5") == .nil,"bad IPv4"
call check .DnsRdata~ipv4("1.2.3.256") == .nil,"invalid IPv4 octet"
txt=.DnsRdata~encode("TXT",.array~of("v=spf1 -all","two words","00"x))
call check txt == "0b"x||"v=spf1 -all"||"09"x||"two words"||"0100"x,"TXT preserves spaces, strings and zero"
mx=.DnsRdata~encode("MX",.array~of(10,"mail.example.test."))
call check mx == "000a"x||.DnsWire~encodeName("mail.example.test."),"MX preference"
srv=.DnsRdata~encode("SRV",.array~of(10,5,5060,"sip.example.test."))
call check left(srv,6) == "000a000513c4"x,"SRV priority, weight, port"
call check .DnsRdata~encode("CAA",.array~of(0,"issue","example.test")) == "0005"x||"issueexample.test","CAA flag/tag/value"
call check .DnsRdata~encode("TLSA",.array~of(3,1,1,"aa55")) == "030101aa55"x,"TLSA binary"
call check .DnsRdata~encode("URI",.array~of(10,20,"https://example.test/")) == "000a0014"x||"https://example.test/","URI"
call check .DnsRdata~encode("HTTPS",.array~of(1,".",.array~of(3,"01bb"))) == "0001000003000201bb"x,"HTTPS port param"
call check .DnsRdata~encodeOpaque("TYPE65400","00aaff") == "00aaff"x,"opaque type bytes"
call check .DnsRdata~recordWire("x.example.test.","NULL",30,"") == "x.example.test. NULL 30 -","empty RDATA"
say "PASS 18 typed RDATA encoding assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  return
::requires "DnsRdata.cls"
