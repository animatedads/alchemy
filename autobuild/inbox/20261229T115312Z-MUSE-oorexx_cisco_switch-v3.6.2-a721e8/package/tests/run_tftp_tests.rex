/* v2.6 TFTP server object */
fails=0; checks=0
sw=.CiscoSwitch~new
srv=.TftpServer~new("TFTP1","0200.7777.0001","10.0.99.50")
say sw~registerTftp(srv)
c=.NetworkConnector~new; c~connect(srv, sw~port(3), .NetworkConnector~copper)
sw~cli(.array~of("enable","configure terminal","hostname TFTPSW","vlan 10","exit","end"))
out=sw~cli(.array~of("enable","copy running-config tftp: 10.0.99.50 backup.cfg"))~makeString("L")
say out
call check out~pos("no authentication")>0, "copy run tftp no auth named"
call check srv~getFile("backup.cfg")~pos("hostname TFTPSW")>0, "backup on server"
call check srv~getFile("backup.cfg")~length>512, "config >1 block"
out=sw~cli(.array~of("enable","copy running-config tftp: 10.0.99.50 wrong.cfg"))~makeString("L")
out=sw~cli(.array~of("enable","copy tftp: 10.0.99.50 nosuch.cfg running-config"))~makeString("L")
say out
call check out~pos("file not found")>0 & out~pos("wrong filename")>0, "wrong filename named"
/* merge trap: existing config retained */
srv~putFile("partial.cfg","hostname MERGED"||"0a"x||"vlan 20"||"0a"x||"exit")
out=sw~cli(.array~of("enable","copy tftp: 10.0.99.50 partial.cfg running-config"))~makeString("L")
say out
call check out~pos("MERGES")>0, "merge trap named"
call check sw~hostname="MERGED", "merged hostname applied"
call check sw~runningConfig~pos("vlan 10")>0, "existing vlan10 retained merge"
/* flash firmware both ways */
out=sw~cli(.array~of("enable","copy flash: c2960-lanbase.bin tftp: 10.0.99.50 c2960-lanbase.bin"))~makeString("L")
say out
call check srv~getFile("c2960-lanbase.bin")~pos("IOS-IMAGE")>0, "firmware to tftp"
srv~putFile("new-image.bin","IOS-IMAGE-TOKEN new")
out=sw~cli(.array~of("enable","copy tftp: 10.0.99.50 new-image.bin flash: new-image.bin"))~makeString("L")
say out
call check sw~flashFiles~hasIndex("new-image.bin"), "firmware to flash"
/* block size */
srv~putFile("big.bin",copies("x",5000))
r=srv~transfer("get","big.bin","")
call check r["blocks"]=10, "5000 bytes 10 blocks of 512:" r["blocks"]
srv~setBlockSize(1024); r=srv~transfer("get","big.bin","")
call check r["blocks"]=5 & r["blockSize"]=1024, "blocksize 1024 5 blocks"
srv~setBlockSize(512)
/* disconnect timeout retry */
say srv~disconnect
out=sw~cli(.array~of("enable","copy running-config tftp: 10.0.99.50 x.cfg"))~makeString("L")
say out
call check out~pos("timeout")>0 & out~pos("retries")>0, "disconnect timeout retry ticks"
say srv~reconnect
c2=.NetworkConnector~new; c2~connect(srv, sw~port(4), .NetworkConnector~copper)
/* duplicate server race */
dup=.TftpServer~new("TFTP1","0200.7777.0001","10.0.99.50")
dup~putFile("backup.cfg","hostname WRONG-BOX")
say sw~registerTftp(dup)
seen=""
do i=1 to 4
  s=sw~pickTftp("10.0.99.50"); seen=seen s~getFile("backup.cfg")~left(20)";"
end
say "duplicate race:" seen
call check seen~pos("WRONG-BOX")>0 & seen~pos("TFTPSW")>0, "duplicate tftp seeded race both files"
/* option150 phone config */
sw~cli(.array~of("enable","configure terminal","ip dhcp pool VOICE","option 150 ip 10.0.99.50","exit","end"))
call check sw~dhcpOption150="10.0.99.50", "option150 stored"
srv~putFile("SEP020055550001.cnf.xml","<device><loadInformation>phone-fw</loadInformation></device>")
r=srv~transfer("get","SEP020055550001.cnf.xml","")
call check r["verdict"]="ok" & r["message"]~pos("no authentication")>0, "phone config via option150 tftp no auth"
/* netboot fallback bit13 */
sw2=.CiscoSwitch~new; srv2=.TftpServer~new("TFTP2","0200.7777.0002","10.0.99.51")
sw2~registerTftp(srv2); srv2~putFile("netboot.bin","IOS-IMAGE-TOKEN net")
sw2~cli(.array~of("enable","configure terminal","hostname NETBOOT","boot system tftp 10.0.99.51/netboot.bin","end","write memory"))
out=sw2~reload("")
say out
call check sw2~hostname="NETBOOT", "netboot ok hostname"
srv2~disconnect
sw2~cli(.array~of("enable","configure terminal","config-register 0x2102","end"))
out=sw2~reload("")
say out
call check out~pos("BOOTFALLBACK")>0 | sw2~hostname="NETBOOT", "netboot fail bit13 fallback first image"
sw2~cli(.array~of("enable","configure terminal","config-register 0x0102","end"))
out=sw2~reload("")
say out
call check out~pos("Bootloop")>0, "netboot fail bit13 clear bit8 bootloop"
if fails=0 then say "TFTP TESTS ALL PASS ("checks" checks)"
else do; say "TFTP TESTS FAIL" fails "of" checks; exit 1; end
exit 0
check: procedure expose fails checks
  parse arg ok, name; checks=checks+1
  if ok then say "PASS" name; else do; say "FAIL" name; fails=fails+1; end
  return
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
::requires "Tftp.cls"
