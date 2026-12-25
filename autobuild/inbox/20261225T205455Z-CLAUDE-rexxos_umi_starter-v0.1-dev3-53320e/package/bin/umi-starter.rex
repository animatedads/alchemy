/* umi-starter.rex CONFIG FOLDER -- the program on a management unit that runs µMIs for the MIs that control them.
 * rexxos_umi_starter v0.1-dev3.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 24 Dec 2026.
 * CONFIG: the STARTER, CALLER and LIBRARY lines of UmiStarter.cls, and for each caller that comes over Queue Fabric
 *     LINK caller=MI-BENCH listen=IP:PORT to=IP:PORT key=FILE
 * and for each starter of another node to which runs may be passed on (dev3):
 *     PEER name=ed209a-umi zones=UKEU me=MU-ED209M listen=IP:PORT to=IP:PORT key=FILE
 * The guest and QEMU are named by the GRID_UMI_ variables of rexxos_grid_emulator, each checked against its pinned SHA-256.
 * It ends when FOLDER/stop appears, or at a terminate signal; every run in work is ended then.  Its log is FOLDER/starter.log. */
parse arg conf dir .
signal on syntax name failed
if dir=="" then do; say "Usage: rexx umi-starter.rex CONFIG FOLDER"; exit 2; end
if \SysFileExists(conf) then do; say "umi-starter: no file" conf; exit 2; end
s=.stream~new(conf); ignore=s~open("read"); text=s~charin(1, s~chars); s~close
rest=.mutableBuffer~new; links=.array~new; peerText=""; no=0
do l over text~makeArray("0a"x)
  no+=1
  if l~word(1)=="LINK" then do
    f=umiFields(l~subword(2), "caller listen to key")
    if f~isA(.string) then do; say "umi-starter: line" no":" f; exit 2; end
    links~append(f); rest~append("0a"x)
  end
  else if l~word(1)=="PEER" then do
    f=umiFields(l~subword(2), "name zones me listen to key")
    if f~isA(.string) then do; say "umi-starter: line" no":" f; exit 2; end
    peerText=peerText"PLACE" l~subword(2)||"0a"x; rest~append("PEER name="f["name"] "zones="f["zones"], "0a"x)
  end
  else rest~append(l, "0a"x)
end
c=.UmiStarterConfig~new(rest~string)
if c~problem\=="" then do; say "umi-starter:" c~problem; exit 2; end
do f over links; if c~caller(f["caller"])==.nil then do; say "umi-starter: a LINK for" f["caller"]", which is no CALLER"; exit 2; end; f["bytes"]=umiLinkKey(f["key"]); end
if \SysIsFileDirectory(dir) then call SysMkDir dir
call SysFileDelete dir"/stop"
log=.UmiLog~new(dir"/starter.log")
st=.UmiStarter~new(c, dir, log)
doors=.array~new; places=.nil
if peerText\=="" then do; places=umiPlacesFrom(peerText); st~peers(places); end
do f over links
  d=.UmiFabricDoor~new(st, f["caller"], f["bytes"], f["listen"], f["to"]); d~open; doors~append(d)
end
if places==.nil then log~note("open:" doors~items "links"); else log~note("open:" doors~items "links, peers" places~names)
say "umi-starter READY" c~name "callers" doors~items
signal on halt name closing                   /* a terminate signal is a halt here */
do until SysFileExists(dir"/stop"); call SysSleep .25; end
closing:
signal off halt
st~close; call SysSleep 1                     /* the answers of the runs that were ended */
do d over doors; d~close; end
if places\==.nil then places~close
log~note("closed after" st~served "runs")
say "umi-starter closed"
exit 0
failed:                                       /* e.g. an address that is taken: what is open is closed, or this program would not end */
  say "umi-starter:" condition("O")~message
  if var("DOORS") then do d over doors; d~close; end
  if var("ST") then st~close
  if var("PLACES") then if places\==.nil then places~close
  exit 2
::requires "UmiStarter.cls"
::requires "UmiFabric.cls"
::requires "UmiLog.cls"
