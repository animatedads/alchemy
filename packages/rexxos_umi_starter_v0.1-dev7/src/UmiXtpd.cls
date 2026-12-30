/* UmiXtpd.cls -- the starter's side of xtpd, the one XTP daemon of a node: asking it for a session, and taking over those it admits.
 * rexxos_umi_starter v0.1-dev5.  Architecture: Tom Dyer.  xtpd: Claude (Opus 5.5), dev4 Claude (Opus 5.6).
 * This file: Claude (Opus 5.6), 25 and 26 Dec 2026.  How it goes together is in UmiXtp.cls.  An MI does not need this file. */
::class UmiUnixSession public              /* a session that xtpd carries: a connected descriptor */
::method init
  expose sock reading writing
  use strict arg sock
  sock~setNonBlocking(.true); reading=.array~of(.UnixPollWatch~read(sock)); writing=.array~of(.UnixPollWatch~write(sock))
::method read unguarded
  expose sock reading
  use strict arg ms
  r=.UnixPoll~wait(reading, ms); if r==.nil then return .nil
  if r~items=0 then return ""
  m=sock~recvMessage(65536, 0); if m==.nil then return .nil
  if m~data=="" then return .nil
  return m~data
::method write unguarded
  expose sock writing
  use strict arg data, ms
  do 5
    r=.UnixPoll~wait(writing, ms); if r==.nil then return -1
    if r~items=0 then return 0
    n=sock~send(data); if n>0 then return n
  end
  return -1                                /* ready five times, and nothing taken: it is gone */
::method end unguarded
  expose sock
  sock~shutdown
::method close unguarded
  expose sock
  sock~close

/* asks this node's xtpd for a session: a session, or .nil and lastError */
::class UmiXtpdOpener public
::attribute lastError get unguarded
::method init
  expose path service peer lastError
  use strict arg path, service, peer
  lastError=""
::method stream unguarded
  expose path service peer lastError
  signal on syntax name failed
  c=.UnixSocket~new("SOCK_STREAM")
  if c~connect(.UnixAddress~pathname(path))\=0 then do; lastError="this node's xtpd is not there:" path; c~close; return .nil; end
  c~sendAll("OPEN" service peer"0a"x)
  r=.UnixPoll~wait(.array~of(.UnixPollWatch~read(c)), 10000)       /* xtpd gives the other node 5 seconds */
  if r==.nil | r~items=0 then do; lastError="xtpd did not answer"; c~close; return .nil; end
  m=c~recvMessage(512, 1); c~close
  if m==.nil then do; lastError="xtpd ended without an answer"; return .nil; end
  if m~descriptors~items=0 then do; lastError="xtpd:" m~data~makeArray("0a"x)~firstItem; return .nil; end
  return .UmiUnixSession~new(.UnixSocket~fromHandle(m~descriptors[1]~transferHandle))
failed:
  lastError="asking xtpd:" condition("O")~message~string~left(120)
  return .nil

/* where xtpd's hook hands over the sessions that other nodes have opened; only root and this program's own user are heard */
::class UmiXtpDoor public
::method init
  expose path links log stopping sock
  use strict arg path, log=.nil
  links=.directory~new; stopping=.false; sock=.nil
::method add
  expose links
  use strict arg node, link
  links[node]=link
::method open
  expose path sock
  ignore=.UnixSocket~unlinkSocketPath(path)
  sock=.UnixSocket~new("SOCK_STREAM")
  if sock~bind(.UnixAddress~pathname(path))\=0 then raise syntax 93.900 array("cannot open" path":" sock~errorText)
  ignore=.UnixSocket~chmodSocketPath(path, "0600"); sock~listen(8)
  self~start("loop")
::method close unguarded
  expose stopping
  stopping=.true
::method loop unguarded
  expose stopping sock path
  w=.array~of(.UnixPollWatch~read(sock))
  do while \stopping
    r=.UnixPoll~wait(w, 500); if r==.nil then leave
    if r~items=0 then iterate
    c=sock~accept; if c\==.nil then self~hear(c)
  end
  sock~close; ignore=.UnixSocket~unlinkSocketPath(path)
::method hear private unguarded
  expose links log
  use strict arg c
  signal on syntax name failed
  who=c~peerCredentials; ok=.false; node=""
  if who\==.nil then if who["UID"]=0 | who["UID"]=SysGetuid() then do
    d=.nil; t=""                           /* one byte with the descriptor, then the name of the node and a line end */
    do 100 while t~pos("0a"x)=0
      r=.UnixPoll~wait(.array~of(.UnixPollWatch~read(c)), 2000); if r==.nil then leave
      if r~items=0 then leave
      m=c~recvMessage(200, 1); if m==.nil then leave
      if m~data=="" then leave
      if m~descriptors~items=1 then d=m~descriptors[1]
      t=t||m~data
    end
    parse var t word node "0a"x .
    if word=="S" & d\==.nil & links[node]\==.nil then do; links[node]~adopt(.UmiUnixSession~new(.UnixSocket~fromHandle(d~transferHandle))); ok=.true; end
    else if d\==.nil then d~close
  end
  if ok then c~sendAll("K"); else c~sendAll("NOT EXPECTED"||"0a"x)
  if log\==.nil then if ok then log~note("XTP session from node" node); else log~note("a session was refused:" node~left(40))
  c~close
  return
failed:
  if log\==.nil then log~note("a session was refused:" condition("O")~message~string~left(120))

::requires "unixsocket.cls"
::requires "rxunixsys" library
