/* ByteLine.cls - carries bytes between two machines through the switch, by the contract in the switch's ADAPTER.md (v2.8.1).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The switch: Muse, used unchanged.
 * Bytes travel as hex, because a payload is one word. Each frame has a number and is answered; what is lost is sent again, as TCP would.
 * It is not TCP: one frame at a time, no window, one conversation for each line. */
::requires "NetworkEndpoint.cls"
::class ByteLine public subclass NetworkEndpoint
::attribute sent get                      /* frames with data that went out, the repeats too */
::attribute again get                     /* repeats */
::attribute why get                       /* the switch's words on the last frame that got no answer */
::attribute peerIp
::attribute serves                        /* the ports that something listens at */
::attribute gateway                       /* the router, for addresses of another network */
::attribute most                          /* bytes in a frame */
::attribute talk                          /* the port that our frames go to; the answers to frames go there too, as in TCP */
::method init
  expose sent again why inbox expected number answered peerMac peerIp most
  forward class (super) continue
  sent = 0; again = 0; why = ""; inbox = ""; expected = 1; number = 0; answered = 0; peerMac = ""; peerIp = ""; most = 1400; self~gateway = ""; self~serves = ""; self~talk = 50000
::method find                             /* who has this address? */
  expose peerMac peerIp
  use strict arg peerIp
  ask = peerIp; if self~gateway \== "", peerIp~left(peerIp~lastPos(".")) \== self~ipAddress~left(self~ipAddress~lastPos(".")) then ask = self~gateway
  peerMac = ""; parse value self~whoHas(ask) with peerMac d; if peerMac == "-" then do; peerMac = ""; return "no answer from" ask":" d; end; return ""
::method whoHas                           /* -> "MAC", or "- the reason" */
  use strict arg ask; mac = "-"; self~clearQueue
  d = self~sendFrame("FFFF.FFFF.FFFF", "arp", self~ipAddress, ask, 0, 64, self~vlan, "arp-request:"ask); self~pumpAll
  do f over self~received; if f["proto"] = "arp", f["payload"]~abbrev("arp-reply:"ask":") then mac = f["srcMac"]; end
  self~clearQueue; if mac == "-" then return "-" d; return mac
::method open                             /* knock at a port -> "" or what happened */
  expose peerMac peerIp knock why
  use strict arg port
  if peerMac == "" then return "nobody at the other end is known"
  knock = ""; self~talk = port
  do 6; why = self~sendFrame(peerMac, "tcp", self~ipAddress, peerIp, port, 64, self~vlan, "tcp-syn"); self~pumpAll; if knock \== "" then leave; end
  if knock == "tcp-syn-ack" then return ""; if knock == "" then return "timed out:" why; return "refused"
::method fresh                            /* a new conversation */
  expose inbox expected number answered peerMac peerIp
  inbox = ""; expected = 1; number = 0; answered = 0; peerMac = ""; peerIp = ""
::method put                              /* bytes, the port they go to -> .true when all of it was answered */
  expose sent again why number answered peerMac peerIp most
  use strict arg bytes, port; self~talk = port
  if peerMac == "" then do; why = "nobody at the other end is known"; return .false; end
  do while bytes \== ""
    part = bytes~left(min(most, bytes~length)); bytes = bytes~substr(part~length + 1); number += 1; ok = .false
    do try = 1 to 12
      sent += 1; if try > 1 then again += 1
      d = self~sendFrame(peerMac, "tcp", self~ipAddress, peerIp, port, part~length + 58, self~vlan, "D:"number":"part~c2x); self~pumpAll
      if answered >= number then do; ok = .true; leave; end
    end
    if \ok then do; why = d; return .false; end
  end
  return .true
::method get                              /* what came since the last time */
  expose inbox
  b = inbox; inbox = ""; return b
::method receiveFrame
  expose inbox expected answered peerMac peerIp knock
  use arg f
  r = self~receiveFrame:super(f); if f["proto"] \= "tcp" | \r~abbrev("QUEUED") then return r
  if f["payload"] == "tcp-syn" then do
    self~clearQueue; a = "tcp-rst"; if wordPos(f["dstPort"], self~serves) > 0 then a = "tcp-syn-ack"
    return r self~sendFrame(f["srcMac"], "tcp", self~ipAddress, f["srcIp"], f["dstPort"], 64, self~vlan, a)
  end
  if f["payload"]~abbrev("tcp-") then do; knock = f["payload"]; self~clearQueue; return r; end
  self~clearQueue; parse value f["payload"] with kind ":" n ":" hex
  if kind == "A" then do; answered = max(answered, n); return r; end
  if peerMac == "" then do; peerMac = f["srcMac"]; peerIp = f["srcIp"]; end
  if n = expected then do; inbox = inbox || hex~x2c; expected += 1; end            /* a repeat of an old one is answered and forgotten */
  if n < expected then ignore = self~sendFrame(f["srcMac"], "tcp", self~ipAddress, f["srcIp"], self~talk, 64, self~vlan, "A:"n":")
  return r
::method pumpAll                          /* by ADAPTER.md: every connector, until nothing waits */
  do 64
    busy = .false
    do c over .NetworkConnector~allConnectors~copy; if c~pendingCount > 0 then do; busy = .true; c~advanceTick; end; end
    if \busy then return
  end
