/* gridsh.rex PORT KEYFILE ROLE -- attach to a running grid's MU control socket, authenticated (rexxos_grid_emulator
   v0.1-dev17).  Architecture: Tom Dyer (an external NewShell interacting with the running grid).  Coding: Claude
   (Opus 5.5), grid chat.  The reference client for what a NewShell outside the grid needs.

   KEYFILE holds "ROLE keyhex" lines; the key for ROLE answers the MU's challenge with HMAC-SHA-512 (crypto 0.8.6).
   The key never leaves this process.  Commands come on standard input, one a line; each answer is printed after the
   command.  Grid verbs: STATUS DISCOVER CALL RESULT EVENTS WHOAMI NSHRUN (USER; NSHRUN mi id code from dev18); faults and the rest (SYSOP).  Client verbs:
     WAIT id seconds     RESULT id until it is a REPLY, or the seconds are up (PENDING)
     SLEEP seconds
     RECONNECT           a new session (a new challenge): an earlier CALL is asked for again by its id
   Exit 0 when every session authenticated; 1 when one was refused; 2 for a usage error. */
parse arg port keyfile role .
if \datatype(port, "W") | keyfile=="" | role=="" then do; say "usage: rexx gridsh.rex PORT KEYFILE ROLE < commands"; exit 2; end
role=role~upper; key=""
st=.stream~new(keyfile); if st~open("read")\=="READY:" then do; say "cannot read" keyfile; exit 2; end
do while st~lines>0; parse value st~linein with r k .; if r~upper==role then key=k~lower; end
st~close
if key=="" then key="00"          /* no key for that role: the MU refuses it, as it must */
.local["GS.PORT"]=port; .local["GS.KEY"]=key; .local["GS.ROLE"]=role
c=gsOpen(); if c==.nil then exit 1
do while lines()>0
  line=linein()~strip; if line=="" | line~left(1)=="#" then iterate
  verb=line~word(1)~upper
  select
    when verb=="SLEEP" then call SysSleep line~word(2)
    when verb=="RECONNECT" then do; ignore=c~close; say "> RECONNECT"; c=gsOpen(); if c==.nil then exit 1; end
    when verb=="WAIT" then do
      id=line~word(2); limit=line~word(3); if \datatype(limit, "N") then limit=30
      call time "R"; a=""
      do until time("E")>=limit
        a=gsAsk(c, "RESULT" id); if a~left(5)=="REPLY" then leave
        call SysSleep 0.5
      end
      say "> WAIT" id; say a
    end
    otherwise do; say ">" line; say gsAsk(c, line); end
  end
end
ignore=c~close
exit 0

gsOpen: procedure
  c=.Socket~new("AF_INET", "SOCK_STREAM", 0)
  if c~connect(.InetAddress~new("127.0.0.1", .local["GS.PORT"]))<0 then do; say "cannot reach 127.0.0.1:".local["GS.PORT"]; return .nil; end
  .local["GS.BUF"]=""
  ch=gsLine(c); parse var ch w nonce .
  if w\=="CHALLENGE" then do; say "no challenge:" ch; return .nil; end
  tag=.HMACSHA512~digest(.local["GS.KEY"], nonce)
  a=gsAsk(c, "AUTH" .local["GS.ROLE"] tag)
  say "> AUTH" .local["GS.ROLE"]; say a
  if a~left(7)\=="OK AUTH" then return .nil
  return c
gsAsk: procedure          /* one command; the answer is every line up to a line holding only "." */
  use arg c, line
  ignore=c~send(line"0a"x)
  out=""
  do forever
    l=gsLine(c); if l==.nil then leave
    if l=="." then leave
    if out\=="" then out=out"0a"x
    out=out||l
  end
  return out
gsLine: procedure
  use arg c
  do forever
    b=.local["GS.BUF"]
    if pos("0a"x, b)>0 then do; parse var b l "0a"x b; .local["GS.BUF"]=b; return l~strip("T", "0d"x); end
    d=c~recv(4096); if d==.nil | d=="" then return .nil
    .local["GS.BUF"]=b||d
  end
::requires "socket.cls"
::requires "crypto.cls"
