/* UmiXtpMi.cls -- an MI's own XTP session to the starter of its management unit: level 2, on the wire between the two.
 * rexxos_umi_starter v0.1-dev5.  Architecture: Tom Dyer.  XTP sessions: Claude (Opus 5.5), used and not changed.
 * This file: Claude (Opus 5.6), 26 Dec 2026.
 *
 * The MI's service NIC (eth1, 02:52:53:00:00:NN) ends at one interface of the management unit (svcNNNN, 02:52:53:01:00:NN).  No IP
 * address, port or firewall opening is part of it.  The program that opens needs CAP_NET_RAW, which a service in an MI has.
 * Always encrypted, with the key of this MI's own service; the key file has the form of xtpd's service.keys.
 * REXX_PATH needs oorexx_xtp's rexx folder and LD_LIBRARY_PATH its native library; the image of a grid MI has both. */
::class UmiWireOpener public
::attribute lastError get unguarded
::method init
  expose lastError service peer
  use strict arg service, mac, nic, keyFile, routeFile=("/tmp/umi-wire-"service".routes")
  lastError=""; peer="umi.mu"; tab="09"x
  if \umiMac(mac) then raise syntax 93.900 array("µMI wire: mac is not an address like 02:52:53:01:00:03")
  if nic=="" | nic~length>15 | nic~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")>0 then raise syntax 93.900 array("µMI wire: nic is not an interface")
  if \SysFileExists(keyFile) then raise syntax 93.900 array("µMI wire: no key file" keyFile)
  /* libxtp has one route table for a program: ours is added to the one that is there */
  text=""; was=value("XTP_ROUTE_FILE", , "ENVIRONMENT")
  if was\=="" then if SysFileExists(was) then do; s=.stream~new(was); ignore=s~open("read"); do l over s~makeArray; if l~word(1)\==peer then text=text||l||"0a"x; end; s~close; end
  if text=="" then text="#peer" || tab"layer"tab"carrier"tab"destination"tab"interface"tab"metric"tab"enabled"tab"wire_filters"tab"multicast"||"0a"x
  text=text||peer||tab"2"tab"l2"tab||mac||tab||nic||tab"100"tab"1"tab||tab"0"||"0a"x
  call SysFileDelete routeFile
  s=.stream~new(routeFile); if s~open("write replace")\=="READY:" then raise syntax 93.900 array("µMI wire: cannot write" routeFile)
  s~charout(text); s~close
  call value "XTP_ROUTE_FILE", routeFile, "ENVIRONMENT"
  k=.XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(keyFile))); got=k~refresh
  if got["COUNT"]=0 then raise syntax 93.900 array("µMI wire: no key in" keyFile got["ERRORS"])
  k~require(service, "encrypt")
::method stream unguarded
  expose lastError service peer
  signal on syntax name failed
  return .UmiXtpSession~new(.XtpSession~open(peer, service, 5000, "encrypt"))
failed:
  lastError="opening" service":" condition("O")~message~string~left(140)~strip
  return .nil

::class UmiXtpSession public               /* a session that this program holds itself */
::method init
  expose x
  use strict arg x
::method read unguarded
  expose x
  use strict arg ms
  d=x~read(65536, ms); if x~lastFlag=="END" then return .nil      /* one activity reads, so lastFlag is of this read */
  return d
::method write unguarded
  expose x
  use strict arg data, ms                  /* waits for the other end as long as XTP takes it for alive */
  return x~write(data)
::method end unguarded
  expose x
  x~abort
::method close unguarded
  expose x
  x~abort

::routine umiMac public
  use strict arg t
  if t~length\=17 then return .false
  if t~translate(" ", ":")~words\=6 | t~verify("0123456789abcdef:")>0 then return .false
  do w over t~makeArray(":"); if w~length\=2 then return .false; end
  return "13579bdf"~pos(t~substr(2, 1))=0

::requires "XtpSession.cls"
::requires "XtpServiceKeys.cls"
