/* xtpd_stand_in.rex SOCKET NODE DOOR -- answers "OPEN service peer" as xtpd does, with a descriptor whose other end goes to the other
 * starter's door as xtpd's hook gives it.  No XTP: for unit_relay.rex.  tests/xtp_nodes.sh has the real xtpd.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 25 Dec 2026. */
parse arg path node door .
ignore=.UnixSocket~unlinkSocketPath(path)
l=.UnixSocket~new("SOCK_STREAM"); if l~bind(.UnixAddress~pathname(path))\=0 then exit 1
l~listen(8)
do forever
  c=l~accept; if c==.nil then iterate
  m=c~recvMessage(200, 0)
  p=.UnixSocket~socketPair("SOCK_STREAM"); h=.UnixSocket~new("SOCK_STREAM")
  if h~connect(.UnixAddress~pathname(door))\=0 then c~sendAll("ERR no starter there"||"0a"x)
  else do
    h~sendDescriptors("S", .array~of(p[2]~fd)); h~sendAll(" "node"0a"x); a=h~recvMessage(64, 0)
    if a~data=="K" then c~sendDescriptors("K", .array~of(p[1]~fd)); else c~sendAll("ERR not expected"||"0a"x)
  end
  h~close; p[1]~close; p[2]~close; c~close
end
::requires "unixsocket.cls"
