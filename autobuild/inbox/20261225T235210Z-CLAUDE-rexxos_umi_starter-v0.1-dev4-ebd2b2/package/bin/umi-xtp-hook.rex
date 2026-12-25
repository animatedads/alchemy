/* umi-xtp-hook.rex NODE SOCKET -- xtpd runs it for a session of the service umi.run.NODE: it hands the session to this node's µMI
 * starter and ends.  It reads nothing of the session.  xtpd has checked the peer, the service and its key before.
 * rexxos_umi_starter v0.1-dev4.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 25 Dec 2026.
 * In xtpd's services.txt, with the ooRexx of xtpd's own kit:
 *   umi.run.ed209m management encrypt exec KIT/bin/kit-rexx STARTER/bin/umi-xtp-hook.rex ed209m /run/umi-starter/xtp.sock */
parse arg node path .
if path=="" then exit 2
s=.UnixDescriptor~adopt(0); if s==.nil then exit 1
c=.UnixSocket~new("SOCK_STREAM")
if c~connect(.UnixAddress~pathname(path))\=0 then exit 1        /* no starter: xtpd ends the session */
if c~sendDescriptors("S", .array~of(s~fd))<0 then exit 1
if c~sendAll(" "node"0a"x)<0 then exit 1
r=.UnixPoll~wait(.array~of(.UnixPollWatch~read(c)), 3000); if r==.nil then exit 1
if r~items=0 then exit 1
m=c~recvMessage(64, 0); if m==.nil then exit 1
exit m~data~left(1)\=="K"
::requires "unixsocket.cls"
