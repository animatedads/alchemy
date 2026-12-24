/* Deterministic virtual I/O: no host files, sockets, clocks or networking.
   Architecture Tom Dyer; implementation ChatGPT. Mutable state is taped. */
::requires "ApiEnvironment.cls"
::options digits 45
::class IoEnvironment public subclass ApiEnvironment
::constant errnoAddr 1610547200
::method init
  use arg script=""
  self~init:super("none",0)
  self~set("V.FILE.input","ABCDEF")
  self~set("V.FILE.output","")
  self~set("V.RX","HELLO")
  self~set("V.TX","")
  self~set("V.NEXT",3)
  self~set("IO.CALLS",0)
  self~set("V.OPEN",0)
  self~set("V.CLOCK",0)
  self~set("V.SCRIPT",self~validateScript(script))
::method prepare
  use arg program
  self~prepare:super(program)
  self~memory~map(self~errnoAddr,4,"rw","virtual errno")
  self~memory~poke(self~errnoAddr,"00000000"x)
::method intArg
  use arg reg
  v=self~arg(reg,4)
  if v>=2**31 then v=v-2**32
  return v
::method error
  use arg number
  self~memory~write(self~errnoAddr,d2c(number,4)~reverse)
  return -1
::method descriptor
  use arg fd
  return self~at("V.FD."fd)
::method fdNew
  use arg kind,path,mode,connected=0
  if self~at("V.OPEN")>=16 then return self~error(24)
  fd=self~at("V.NEXT")
  self~set("V.NEXT",fd+1)
  self~set("V.OPEN",self~at("V.OPEN")+1)
  self~set("V.FD."fd,kind path mode 0 connected)
  return fd
::method validateScript
  use arg script
  seen=.directory~new
  do row over script~makeArray(";")
    if row=="" then iterate
    parse var row api n action value
    if wordpos(api,"open read write close lseek socket connect recv send poll")=0 then call fault "IO_TEST_PLAN","unknown API in fault plan" api
    if \n~datatype("W") | \value~datatype("W") then call fault "IO_TEST_PLAN","noninteger ordinal or value"
    if n<1 | value<0 then call fault "IO_TEST_PLAN","invalid ordinal or value"
    if seen~hasIndex(api n) then call fault "IO_TEST_PLAN","duplicate plan coordinate" api n
    seen[api n]=1
    select
      when action=="ERR" then if value<1 | value>4095 then call fault "IO_TEST_PLAN","invalid errno"
      when action=="CAP" then if wordpos(api,"read write recv send")=0 then call fault "IO_TEST_PLAN","CAP requires a transfer"
      when action=="EOF" then if wordpos(api,"read recv")=0 | value\=0 then call fault "IO_TEST_PLAN","EOF requires read/recv and value zero"
      when action=="TIMEOUT" then if api\=="poll" | value\=0 then call fault "IO_TEST_PLAN","TIMEOUT requires poll and value zero"
      otherwise call fault "IO_TEST_PLAN","unknown plan action" action
    end
  end
  return script
::method plan
  use arg name,ordinal
  do row over self~at("V.SCRIPT")~makeArray(";")
    parse var row api n action value
    if api==name & n=ordinal then return action value
  end
  return "NORMAL 0"
::method traceIo
  use arg name,ordinal,arg,ret,action
  seq=self~at("IO.CALLS")+1
  self~set("IO.CALLS",seq)
  e=c2d(self~memory~peek(self~errnoAddr,4)~left(4)~reverse)
  self~set("IO.CALL."seq,name ordinal arg ret e action)
::method ioTrace
  t=""
  do i=1 to self~at("IO.CALLS")
    if i>1 then t=t||";"
    t=t||self~at("IO.CALL."i)
  end
  return t
::method ioSnapshot
  /* Canonical state; use immutable string values, not mutable directory objects. */
  s=""
  do k over self~stateKeys~sort
    if left(k,2)=="V." | left(k,3)=="IO." then s=s||k||":"||c2x(self~at(k))||";"
  end
  return s||c2x(self~memory~peek(self~errnoAddr,4))
::method trap
  id=self~needed("RAX",8,"I/O API number")
  if id<9100 | id>9110 then do
    self~trap:super
    return
  end
  name=word("open read write close lseek socket connect recv send poll __errno_location",id-9099)
  if name=="__errno_location" then do
    self~cpu~setRegister("RAX",self~errnoAddr)
    return
  end
  ordinal=self~at("IO.ORD."name)
  if ordinal==.nil then ordinal=0
  ordinal=ordinal+1; self~set("IO.ORD."name,ordinal)
  parse value self~plan(name,ordinal) with action setting
  arg=self~intArg("RDI"); r=0
  /* Explicit injection has no data transfer or resource mutation. */
  if action=="ERR" then r=self~error(setting)
  else select
    when name=="open" then do
      path=self~byteString(self~arg("RDI")); flags=self~arg("RSI",4)
      mode=flags//4
      if path\=="input" & path\=="output" then r=self~error(2)
      else if mode>2 | (flags\=mode & flags\=mode+512) then r=self~error(22)
      else if self~at("V.OPEN")>=16 then r=self~error(24)
      else do
        if flags>=512 & mode>0 then self~set("V.FILE."path,"")
        r=self~fdNew("file",path,mode)
      end
    end
    when name=="socket" then do
      if arg\=2 | self~intArg("RSI")\=1 | self~intArg("RDX")\=0 then r=self~error(22)
      else r=self~fdNew("socket","peer",2)
    end
    when name=="close" then do
      if self~descriptor(arg)==.nil then r=self~error(9)
      else do
        self~set("V.FD."arg,.nil)
        self~set("V.OPEN",self~at("V.OPEN")-1)
      end
    end
    when name=="connect" then do
      d=self~descriptor(arg)
      if d==.nil then r=self~error(9)
      else do
        parse var d kind path mode pos connected
        if kind\=="socket" then r=self~error(88)
        else if connected then r=self~error(106)
        else if self~arg("RDX",4)\=16 then r=self~error(22)
        else do
          b=self~memory~read(self~arg("RSI"),16)
          if self~memory~known\==copies("1",16) then call fault "IO_UNINITIALISED","connect address contains unknown bytes"
          if b~left(2)\=="0200"x then r=self~error(97)
          else self~set("V.FD."arg,kind path mode pos 1)
        end
      end
    end
    when name=="read" | name=="recv" | name=="write" | name=="send" then r=self~transfer(name,arg,action,setting)
    when name=="lseek" then do
      d=self~descriptor(arg)
      if d==.nil then r=self~error(9)
      else do
        parse var d kind path mode pos connected
        if kind\=="file" then r=self~error(29)
        else do
          off=self~arg("RSI"); if off>=2**63 then off=off-2**64
          whence=self~intArg("RDX")
          if whence=0 then newPos=off
          else if whence=1 then newPos=pos+off
          else if whence=2 then newPos=self~at("V.FILE."path)~length+off
          else newPos=-1
          if newPos<0 | newPos>self~heapSize then r=self~error(22)
          else do
            self~set("V.FD."arg,kind path mode newPos connected)
            r=newPos
          end
        end
      end
    end
    when name=="poll" then r=self~pollOne(self~arg("RDI"),self~arg("RSI"),self~intArg("RDX"),action)
    otherwise call fault "IO_UNSUPPORTED",name
  end
  self~traceIo(name,ordinal,arg,r,action)
  self~cpu~setRegister("RAX",r)
::method transfer
  use arg name,fd,action,setting
  d=self~descriptor(fd)
  if d==.nil then return self~error(9)
  parse var d kind path mode pos connected
  reading=(name=="read" | name=="recv")
  if (reading & mode=1) | (\reading & mode=0) then return self~error(9)
  if (name=="send" | name=="recv") & kind\=="socket" then return self~error(88)
  if kind=="socket" & \connected then return self~error(107)
  if name=="send" | name=="recv" then if self~intArg("RCX")\=0 then return self~error(22)
  n=self~arg("RDX")
  if n>self~heapSize then return self~error(22)
  if n=0 then return 0
  if action=="CAP" then n=min(n,setting)
  if action=="EOF" then do
    if \reading then return self~error(22)
    return 0
  end
  if n=0 then return 0
  a=self~arg("RSI")
  if reading then do
    if kind=="file" then data=self~at("V.FILE."path)
    else data=self~at("V.RX")
    if pos>=data~length then return 0
    b=data~substr(pos+1,min(n,data~length-pos))
    self~memory~write(a,b)
    self~set("V.FD."fd,kind path mode (pos+b~length) connected)
    return b~length
  end
  b=self~memory~read(a,n)
  if self~memory~known\==copies("1",n) then call fault "IO_UNINITIALISED","write/send would publish unknown bytes"
  if kind=="socket" then do
    data=self~at("V.TX")
    if data~length+n>self~heapSize then return self~error(28)
    self~set("V.TX",data||b)
  end
  else do
    data=self~at("V.FILE."path)
    if pos+n>self~heapSize then return self~error(28)
    if pos>data~length then data=data||copies("00"x,pos-data~length)
    data=data~overlay(b,pos+1,n)
    self~set("V.FILE."path,data)
    self~set("V.FD."fd,kind path mode (pos+n) connected)
  end
  return n
::method pollOne
  use arg a,n,timeout,action
  if n\=1 | timeout<0 then return self~error(22)
  b=self~memory~read(a,6)
  if self~memory~known\==copies("1",6) then call fault "IO_UNINITIALISED","pollfd input unknown"
  fd=c2d(b~left(4)~reverse); events=c2d(b~substr(5,2)~reverse)
  d=self~descriptor(fd); revents=0
  if action=="TIMEOUT" then self~set("V.CLOCK",self~at("V.CLOCK")+timeout)
  else if d==.nil then revents=32
  else do
    parse var d kind path mode pos connected
    if kind=="file" then data=self~at("V.FILE."path)
    else data=self~at("V.RX")
    if events//2=1 & mode\=1 & pos<data~length then revents=1
    if (events%4)//2=1 & mode\=0 then revents=revents+4
    if revents=0 then self~set("V.CLOCK",self~at("V.CLOCK")+timeout)
  end
  self~memory~write(a+6,d2c(revents,2)~reverse)
  return (revents\=0)
