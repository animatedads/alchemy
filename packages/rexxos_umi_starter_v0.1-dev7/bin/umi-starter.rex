/* umi-starter.rex CONFIG FOLDER -- the program on a management unit that runs µMIs for the MIs that control them.
 * rexxos_umi_starter v0.1-dev7.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 24 Dec 2026.
 * CONFIG: the STARTER, CALLER and LIBRARY lines of UmiStarter.cls, and for each caller that comes over Queue Fabric
 *     LINK caller=MI-BENCH listen=IP:PORT to=IP:PORT key=FILE
 *     That is the TCP link of dev1.  dev5: an MI comes over XTP like another node, and a node's file has no TCP line any more:
 *     LINK caller=MI-BENCH xtp=mi-bench                               xtpd's service umi.run.mi-bench, on that MI's wire
 * Other nodes are reached over XTP through this node's xtpd (dev4; no port, no key here):
 *     XTP door=/run/umi-starter/xtp.sock [xtpd=/run/xtpd/xtpd.sock]   where the hook hands sessions over; where xtpd is asked
 *     PEER name=ed209a-umi zones=UKEU me=MU-ED209M xtp=ed209a/umi.run.ed209m    a starter to which runs may be passed on
 *     LINK caller=MU-ED209M xtp=ed209m                                a node that may pass runs on to this one
 * The guest and QEMU are named by the GRID_UMI_ variables of rexxos_grid_emulator, each checked against its pinned SHA-256.
 * It ends when FOLDER/stop appears, or at a terminate signal; every run in work is ended then.  Its log is FOLDER/starter.log. */
parse arg conf dir .
signal on syntax name failed
if dir=="" then do; say "Usage: rexx umi-starter.rex CONFIG FOLDER"; exit 2; end
if \SysFileExists(conf) then do; say "umi-starter: no file" conf; exit 2; end
s=.stream~new(conf); ignore=s~open("read"); text=s~charin(1, s~chars); s~close
rest=.mutableBuffer~new; links=.array~new; peers=.array~new; no=0; door=""; xtpd="/run/xtpd/xtpd.sock"
do l over text~makeArray("0a"x)
  no+=1; w=l~word(1); f=""
  select
    when w=="LINK" & l~pos(" xtp=")>0 then do; f=umiFields(l~subword(2), "caller xtp"); if f~isA(.directory) then do; if \umiXtpName(f["xtp"]) then f="xtp is not the name of a node"; else links~append(f); end; end
    when w=="LINK" then do; f=umiFields(l~subword(2), "caller listen to key"); if f~isA(.directory) then links~append(f); end
    when w=="PEER" then do
      f=umiFields(l~subword(2), "name zones me xtp")
      if f~isA(.directory) then do; parse value f["xtp"] with node "/" service; if umiXtpName(node) & umiXtpName(service) then do; f["node"]=node; f["service"]=service; peers~append(f); rest~append("PEER name="f["name"] "zones="f["zones"]); end; else f="xtp is not NODE/SERVICE"; end
    end
    when w=="XTP" then do
      if l~pos(" xtpd=")>0 then f=umiFields(l~subword(2), "door xtpd"); else f=umiFields(l~subword(2), "door")
      if f~isA(.directory) then do; if door\=="" then f="a second XTP line"; else do; door=f["door"]; if f~hasIndex("xtpd") then xtpd=f["xtpd"]; end; end
    end
    otherwise rest~append(l)
  end
  if f\=="" & f~isA(.string) then do; say "umi-starter: line" no":" f; exit 2; end
  rest~append("0a"x)
end
c=.UmiStarterConfig~new(rest~string)
if c~problem\=="" then do; say "umi-starter:" c~problem; exit 2; end
do f over links; if c~caller(f["caller"])==.nil then do; say "umi-starter: a LINK for" f["caller"]", which is no CALLER"; exit 2; end; if f~hasIndex("key") then f["bytes"]=umiLinkKey(f["key"]); else if door=="" then do; say "umi-starter: a LINK over XTP needs the XTP line"; exit 2; end; end
if \SysIsFileDirectory(dir) then call SysMkDir dir
call SysFileDelete dir"/stop"
log=.UmiLog~new(dir"/starter.log")
st=.UmiStarter~new(c, dir, log)
doors=.array~new; places=.nil; hook=.nil
if peers~items>0 then do
  places=.UmiPlaces~new
  do f over peers; p=.UmiFabricPlace~new(f["me"], f["name"], .UmiXtpdOpener~new(xtpd, f["service"], f["node"])); if c~carry<32 then p~carry(c~carry); p~open; places~add(f["name"], f["zones"]~translate(" ", ","), p); end
  st~peers(places)
end
if door\=="" then hook=.UmiXtpDoor~new(door, log)
do f over links
  if f~hasIndex("key") then d=.UmiFabricDoor~new(st, f["caller"], f["bytes"], f["listen"], f["to"])
  else d=.UmiFabricDoor~new(st, f["caller"], .nil)
  if c~carry<32 then d~carry(c~carry); d~open; doors~append(d)
  if \f~hasIndex("key") then hook~add(f["xtp"], d~wire)
end
if hook\==.nil then hook~open
if places==.nil then log~note("open:" doors~items "links"); else log~note("open:" doors~items "links, peers" places~names)
say "umi-starter READY" c~name "callers" doors~items
signal on halt name closing                   /* a terminate signal is a halt here */
do until SysFileExists(dir"/stop"); call SysSleep .25; end
closing:
signal off halt
st~close; call SysSleep 1                     /* the answers of the runs that were ended */
if hook\==.nil then hook~close
do d over doors; d~close; end
if places\==.nil then places~close
log~note("closed after" st~served "runs")
say "umi-starter closed"
exit 0
failed:                                       /* e.g. an address that is taken: what is open is closed, or this program would not end */
  say "umi-starter:" condition("O")~message
  if var("HOOK") then if hook\==.nil then hook~close
  if var("DOORS") then do d over doors; d~close; end
  if var("ST") then st~close
  if var("PLACES") then if places\==.nil then places~close
  exit 2
::requires "UmiStarter.cls"
::requires "UmiFabric.cls"
::requires "UmiXtpd.cls"
::requires "UmiLog.cls"
