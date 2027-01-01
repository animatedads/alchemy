/* web-hook.rex SOCKET SERVICE PEER - xtpd runs it on a management unit for a session of the web proxy, and it joins that
 * session to another one: from a node of the estate to the proxy's MI on its own wire, or from that MI to the proxy of
 * another node. Both are opened by xtpd, so routes, keys and peers are xtpd's. It looks at no byte.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. In xtpd's services.txt (README.md has the whole set):
 *   web.proxy service encrypt exec KIT/bin/kit-rexx HOOK /run/xtpd/xtpd.sock web.proxy mi-proxy */
parse arg path service peer .
if peer == "" then exit 2
signal on syntax name broken
here = .UnixSocket~adopt(0)
if here == .nil then exit 1
c = .UnixSocket~new("SOCK_STREAM")
if c~connect(.UnixAddress~pathname(path)) \= 0 then exit 1
if c~sendAll("OPEN" service peer || "0a"x) < 0 then exit 1
m = c~recvMessage(512, 1)
if m == .nil then exit 1
if m~descriptors~items = 0 then exit 1
there = .UnixSocket~adopt(m~descriptors[1]~release)
c~close
j = .Joint~new(here, there)
exit j~run
broken:
exit 1

::class Joint
::method init
  expose here there over
  use strict arg here, there
  over = .false
  do s over .array~of(here, there)
    if s~setNonBlocking(.true) < 0 then raise syntax 93.900 array("the socket cannot be set not to block")
  end
::method run unguarded
  expose here there
  back = self~start("pass", there, here)
  one = self~pass(here, there)
  return max(one, back~result)
/* until this side has said all; waiting is done outside the sockets, so that neither direction holds the other up */
::method pass unguarded
  expose over
  use strict arg from, to
  signal on syntax name broken
  w = .array~of(.UnixPollWatch~read(from))
  do forever
    r = .UnixPoll~wait(w, 1000)
    if over then return 1
    if r == .nil then leave
    if r~items = 0 then iterate
    m = from~recvMessage(65536, 0)
    if m == .nil then leave
    data = m~data
    if data == "" then do
      dummy = to~shutdown(1)
      return 0
    end
    at = 1
    do while at <= data~length
      r = .UnixPoll~wait(.array~of(.UnixPollWatch~write(to)), 1000)
      if over then return 1
      if r == .nil then do
        over = .true
        return 1
      end
      if r~items = 0 then iterate
      n = to~send(data~substr(at))
      if n < 0 then do
        if to~wouldBlock then iterate
        over = .true
        return 1
      end
      at = at + n
    end
  end
  broken:
  over = .true
  return 1
::requires "unixsocket.cls"
