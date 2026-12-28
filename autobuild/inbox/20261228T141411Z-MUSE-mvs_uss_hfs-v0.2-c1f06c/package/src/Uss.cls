/* Fake USS/HFS for MVS 3.8j TK5. Architecture: Tom Dyer. Code: Muse.
   MVS thinks it is the 1960s; modern code sees a normal POSIX tree.
   Host owns hierarchy; guest sees flat lines. No kernel hacked. */

::class UssNode public
::attribute kind; ::attribute name; ::attribute data; ::attribute children
::attribute mode; ::attribute owner; ::attribute group; ::attribute target; ::attribute mtime
::method init; expose kind name data children mode owner group target mtime
  use arg kind,name
  data=""; children=.directory~new; target=""; mtime=0
  owner="root"; group="sys"
  if kind="dir" then mode="755"; else if kind="link" then mode="777"; else mode="644"

::class UssFs public
::attribute root; ::attribute clock; ::attribute user; ::attribute groups
::method init; expose root clock user groups
  root=.UssNode~new("dir","/"); clock=0; user="root"; groups=.array~of("sys")
  do d over .array~of("etc","tmp","home","usr","var","dev","bin")
    self~mkdir("/"d)
  end
  self~mkdir("/etc/ssh"); self~mkdir("/home/tom"); self~mkdir("/var/log"); self~mkdir("/usr/bin")
  self~put("/etc/hosts","127.0.0.1 localhost"||"0A"x||"10.43.61.2 mvs"||"0A"x)
  self~put("/etc/passwd","root:x:0:0:root:/root:/bin/sh"||"0A"x||"tom:x:1000:1000:Tom:/home/tom:/bin/sh"||"0A"x)
  self~put("/etc/resolv.conf","nameserver 10.43.61.1"||"0A"x)
  self~put("/etc/motd","Welcome to fake USS on TK5. MVS thinks it is 1968."||"0A"x)
  self~chmod("/tmp","1777")
  self~symlink("/etc/hosts","/home/tom/hosts")
::method tick; expose clock; clock+=1; return clock
::method norm; use arg path
  cwd="/"; if arg(2,"E") then cwd=arg(2)
  if path="" then path=cwd
  if path~left(1)\="/" then path=cwd"/"path
  parts=.array~new
  do w over path~translate(" ","/")~makearray(" ")
    if w="." | w="" then iterate
    if w=".." then do; if parts~items>0 then parts~delete(parts~items); iterate; end
    parts~append(w)
  end
  if parts~items=0 then return "/"
  return "/"parts~makestring("L","/")
::method lookup; expose root; use arg path
  follow=.true; if arg(2,"E") then follow=arg(2)
  path=self~norm(path); node=root
  if path="/" then return node
  parts=path~substr(2)~translate(" ","/")~makearray(" ")
  do i=1 to parts~items
    if node~kind="link" & follow then node=self~lookup(node~target)
    if node=.nil then return .nil
    if node~kind\="dir" then return .nil
    node=node~children[parts[i]]
    if node=.nil then return .nil
    if i<parts~items & node~kind="link" & follow then node=self~lookup(node~target)
  end
  if node~kind="link" & follow then return self~lookup(node~target)
  return node
::method parentOf; use arg path
  path=self~norm(path); p=path~lastpos("/")
  if p<=1 then return .array~of("/",path~substr(2))
  return .array~of(path~left(p-1),path~substr(p+1))
::method can; expose user groups; use arg node,what
  if user="root" then return .true
  m=node~mode~right(3)
  if user=node~owner then digit=m~left(1)
  else if groups~hasItem(node~group) then digit=m~substr(2,1)
  else digit=m~right(1)
  select; when what="r" then bit=4; when what="w" then bit=2; otherwise bit=1; end
  return (digit~datatype("W") & (digit//(bit*2))>=bit)
::method mkdir; use arg path
  path=self~norm(path); if self~lookup(path,.false)\==.nil then return "ERR USS-EEXIST" path
  pp=self~parentOf(path); par=self~lookup(pp[1])
  if par=.nil then return "ERR USS-ENOENT parent" pp[1]
  if par~kind\="dir" then return "ERR USS-ENOENT parent" pp[1]
  if \self~can(par,"w") then return "ERR USS-EACCES" pp[1]
  n=.UssNode~new("dir",pp[2]); n~owner=self~user; n~mtime=self~tick; par~children[pp[2]]=n
  return "OK mkdir" path
::method put; use arg path,data
  append=.false; if arg(3,"E") then append=arg(3)
  path=self~norm(path); node=self~lookup(path)
  if node=.nil then do
    pp=self~parentOf(path); par=self~lookup(pp[1])
    if par=.nil then return "ERR USS-ENOENT parent" pp[1]
  if par~kind\="dir" then return "ERR USS-ENOENT parent" pp[1]
    if \self~can(par,"w") then return "ERR USS-EACCES" pp[1]
    node=.UssNode~new("file",pp[2]); node~owner=self~user; par~children[pp[2]]=node
  end
  if node~kind\="file" then return "ERR USS-EISDIR" path
  if \self~can(node,"w") then return "ERR USS-EACCES" path
  if append=.true then node~data=node~data||data; else node~data=data
  node~mtime=self~tick
  return "OK put" path node~data~length
::method get; use arg path
  node=self~lookup(path)
  if node=.nil then return .nil
  if node~kind\="file" then return .nil
  if \self~can(node,"r") then return .nil
  return node~data
::method rm; use arg path
  recursive=.false; if arg(2,"E") then recursive=arg(2)
  path=self~norm(path); if path="/" then return "ERR USS-EPERM refusing to remove /"
  node=self~lookup(path,.false)
  if node=.nil then return "ERR USS-ENOENT" path
  if node~kind="dir" & node~children~items>0 & recursive\=.true then return "ERR USS-ENOTEMPTY" path
  pp=self~parentOf(path); par=self~lookup(pp[1])
  if \self~can(par,"w") then return "ERR USS-EACCES" pp[1]
  par~children~remove(pp[2]); self~tick
  return "OK rm" path
::method symlink; use arg target,path
  pp=self~parentOf(path); par=self~lookup(pp[1])
  if par=.nil then return "ERR USS-ENOENT parent" pp[1]
  if par~children[pp[2]]\==.nil then return "ERR USS-EEXIST" path
  n=.UssNode~new("link",pp[2]); n~target=target; n~owner=self~user; n~mtime=self~tick
  par~children[pp[2]]=n; return "OK symlink" path "->" target
::method chmod; use arg path,mode
  node=self~lookup(path,.false); if node=.nil then return "ERR USS-ENOENT" path
  if mode~verify("01234567")>0 | mode~length<3 | mode~length>4 then return "ERR USS-EINVAL mode" mode
  node~mode=mode; return "OK chmod" path mode
::method chown; use arg path,owner
  node=self~lookup(path,.false); if node=.nil then return "ERR USS-ENOENT" path
  node~owner=owner; return "OK chown" path owner
::method stat; use arg path
  node=self~lookup(path,.false); if node=.nil then return .nil
  d=.directory~new; d["path"]=self~norm(path); d["kind"]=node~kind; d["mode"]=node~mode
  d["owner"]=node~owner; d["group"]=node~group; d["size"]=node~data~length; d["mtime"]=node~mtime
  d["target"]=node~target; d["children"]=node~children~items
  return d
::method list; use arg path
  node=self~lookup(path); if node=.nil then return .nil
  if node~kind\="dir" then return .array~of(node~name)
  names=node~children~allIndexes~sort
  return names
::method longList; use arg path
  node=self~lookup(path); if node=.nil then return .nil
  out=.array~new
  if node~kind\="dir" then do; out~append(self~longLine(self~norm(path),node)); return out; end
  do name over node~children~allIndexes~sort
    child=node~children[name]
    out~append(self~longLine(name,child))
  end
  return out
::method longLine; use arg name,node
  t="d"; if node~kind="file" then t="-"; if node~kind="link" then t="l"
  perm=""
  do i=1 to 3
    digit=node~mode~right(3)~substr(i,1)
    perm=perm||((digit>=4)~?("r","-"))||(((digit//4)>=2)~?("w","-"))||(((digit//2)=1)~?("x","-"))
  end
  line=t||perm left(node~owner,8) left(node~group,8) right(node~data~length,8) name
  if node~kind="link" then line=line "->" node~target
  return line
::method copy; use arg src,dst
  data=self~get(src); if data=.nil then return "ERR USS-ENOENT-or-EACCES" src
  dnode=self~lookup(dst)
  if dnode\==.nil then if dnode~kind="dir" then dst=self~norm(dst)"/"self~parentOf(src)[2]
  return self~put(dst,data)
::method move; use arg src,dst
  r=self~copy(src,dst); if r~left(3)="ERR" then return r
  return self~rm(src)
::method mountReal; use arg realRoot,path
  /* Import a real host directory tree (read snapshot) under path. */
  self~mkdir(path)
  call SysFileTree realRoot"/*","files","FOS"
  count=0
  do i=1 to files~items
    rel=files[i]~substr(realRoot~length+2)
    dir=self~norm(path"/"rel); pp=self~parentOf(dir)
    /* create intermediate dirs */
    acc=""; do w over pp[1]~translate(" ","/")~makearray(" "); acc=acc"/"w; self~mkdir(acc); end
    s=.stream~new(files[i]); s~open("read binary"); data=s~charin(,s~chars); s~close
    self~put(dir,data); count+=1
  end
  return "OK mountReal" realRoot "->" path count "files"

::class Ebcdic public
::method table class; use arg page
  /* printable ASCII -> EBCDIC; CP037 vs CP1047 differ [ ] ^ (verified mvs-json) */
  t=.directory~new
  ascii="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 "
  eb="818283848586878889919293949596979899A2A3A4A5A6A7A8A9C1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9F0F1F2F3F4F5F6F7F8F940"x
  do i=1 to ascii~length; t[ascii~subchar(i)]=eb~subchar(i); end
  punct=".!?,:;()<>|{}[]^#@$%*+-=/_'""\`~&"
  if page="1047" then pb="4B5A6F6B7A5E4D5D4C6E4FC0D0ADBD5F7B7C5B6C5C4E607E616D7D7FE079A150"x
  else pb="4B5A6F6B7A5E4D5D4C6E4FC0D0BABBB07B7C5B6C5C4E607E616D7D7FE079A150"x
  do i=1 to punct~length; t[punct~subchar(i)]=pb~subchar(i); end
  t["0A"x]="25"x
  return t
::method toEbcdic class; use arg text
  page="1047"; if arg(2,"E") then page=arg(2)
  t=self~table(page); out=""
  do i=1 to text~length
    c=text~subchar(i); if t[c]==.nil then out=out||"3F"x; else out=out||t[c]
  end
  return out
::method fromEbcdic class; use arg bytes
  page="1047"; if arg(2,"E") then page=arg(2)
  t=self~table(page); rev=.directory~new
  do k over t~allIndexes; rev[t[k]]=k; end
  out=""
  do i=1 to bytes~length
    c=bytes~subchar(i); if rev[c]==.nil then out=out"?"; else out=out||rev[c]
  end
  return out

::class UssLink public
::attribute up; ::attribute fs; ::attribute page; ::attribute timeoutTicks
::method init; expose up fs page timeoutTicks; use arg fs
  up=.true; page="1047"; timeoutTicks=30
::method flap; expose up; up=.false; return "link down"
::method heal; expose up; up=.true; return "link up"
::method request; expose up fs page timeoutTicks; use arg line
  /* Line protocol over MAS ops 5376-5383 (1500-1507 hex, proposed USS range).
     LIST GET PUT MKDIR RM STAT CHMOD SYMLINK ; PUT data hex-encoded. */
  if \up then return "ERR USS-IO-TIMEOUT link down after" timeoutTicks "ticks (fibre flap / VLAN / ACL)"
  parse var line op rest
  op=op~upper; rest=rest~strip
  select
    when op="LIST" then do
      names=fs~list(rest); if names=.nil then return "ERR USS-ENOENT" rest
      return "OK" names~makestring("L"," ")
    end
    when op="GET" then do
      data=fs~get(rest); if data=.nil then return "ERR USS-ENOENT-or-EACCES" rest
      return "OK" data~length data~c2x
    end
    when op="PUT" then do
      parse var rest path hex
      if hex~verify("0123456789ABCDEFabcdef")>0 then return "ERR USS-EINVAL hex data"
      return fs~put(path,hex~x2c)
    end
    when op="MKDIR" then return fs~mkdir(rest)
    when op="RM" then do
      if rest~left(3)="-r " then return fs~rm(rest~substr(4),.true)
      return fs~rm(rest)
    end
    when op="STAT" then do
      d=fs~stat(rest); if d=.nil then return "ERR USS-ENOENT" rest
      return "OK kind="d["kind"] "mode="d["mode"] "owner="d["owner"] "size="d["size"] "mtime="d["mtime"] "target="d["target"]
    end
    when op="CHMOD" then do; parse var rest mode path; return fs~chmod(path,mode); end
    when op="SYMLINK" then do; parse var rest target path; return fs~symlink(target,path); end
    otherwise return "ERR USS-EINVAL unknown op" op
  end
::method requestEbcdic; expose page; use arg bytes
  line=.Ebcdic~fromEbcdic(bytes,page)
  return .Ebcdic~toEbcdic(self~request(line),page)

::class UssShell public
::attribute fs; ::attribute cwd; ::attribute link
::method init; expose fs cwd link; use arg fs
  cwd="/home/tom"; link=.UssLink~new(fs); if arg(2,"E") then link=arg(2)
::method exec; expose fs cwd link; use arg line
  if \link~up then return "sh: USS-IO-TIMEOUT: HFS mount not responding (link flap)"
  line=line~strip; if line="" then return ""
  /* redirection > and >> */
  redir=""; append=.false
  p=line~pos(">>"); if p>0 then do; redir=line~substr(p+2)~strip; line=line~left(p-1)~strip; append=.true; end
  else do; p=line~pos(">"); if p>0 then do; redir=line~substr(p+1)~strip; line=line~left(p-1)~strip; end; end
  out=self~run(line)
  if redir\="" then do
    r=fs~put(fs~norm(redir,cwd),out||"0A"x,append)
    if r~left(3)="ERR" then return r
    return ""
  end
  return out
::method run; expose fs cwd; use arg line
  parse var line cmd args; args=args~strip
  select
    when cmd="pwd" then return cwd
    when cmd="cd" then do
      if args="" then args="/home/tom"
      dest=fs~norm(args,cwd); node=fs~lookup(dest)
      if node=.nil then return "cd: USS-ENOENT:" args
      if node~kind\="dir" then return "cd: USS-ENOTDIR:" args
      cwd=dest; return ""
    end
    when cmd="ls" then do
      long=.false
      if args~left(2)="-l" then do; long=.true; args=args~substr(3)~strip; end
      if args="" then args=cwd
      path=fs~norm(args,cwd)
      if long then lines=fs~longList(path); else lines=fs~list(path)
      if lines=.nil then return "ls: USS-ENOENT:" args
      return lines~makestring("L","0A"x)
    end
    when cmd="cat" then do
      data=fs~get(fs~norm(args,cwd))
      if data=.nil then return "cat: USS-ENOENT-or-EACCES:" args
      return data~strip("T","0A"x)
    end
    when cmd="echo" then return args
    when cmd="mkdir" then return fs~mkdir(fs~norm(args,cwd))
    when cmd="rm" then do
      if args~left(3)="-r " then return fs~rm(fs~norm(args~substr(4),cwd),.true)
      return fs~rm(fs~norm(args,cwd))
    end
    when cmd="cp" then do; parse var args a b; return fs~copy(fs~norm(a,cwd),fs~norm(b,cwd)); end
    when cmd="mv" then do; parse var args a b; return fs~move(fs~norm(a,cwd),fs~norm(b,cwd)); end
    when cmd="grep" then do
      parse var args pat file; data=fs~get(fs~norm(file,cwd))
      if data=.nil then return "grep: USS-ENOENT:" file
      out=.array~new
      do l over data~makearray("0A"x); if l~pos(pat)>0 then out~append(l); end
      return out~makestring("L","0A"x)
    end
    when cmd="head" | cmd="tail" then do
      n=10; parse var args a b
      if a~left(1)="-" then do; n=a~substr(2); file=b; end; else file=a
      data=fs~get(fs~norm(file,cwd)); if data=.nil then return cmd": USS-ENOENT:" file
      lines=data~makearray("0A"x)
      if lines~items>0 & lines[lines~items]="" then lines~delete(lines~items)
      out=.array~new
      if cmd="head" then do i=1 to min(n,lines~items); out~append(lines[i]); end
      else do i=max(1,lines~items-n+1) to lines~items; out~append(lines[i]); end
      return out~makestring("L","0A"x)
    end
    when cmd="wc" then do
      data=fs~get(fs~norm(args,cwd)); if data=.nil then return "wc: USS-ENOENT:" args
      return data~countstr("0A"x) data~translate(" ","0A"x)~words data~length args
    end
    when cmd="chmod" then do; parse var args mode file; return fs~chmod(fs~norm(file,cwd),mode); end
    when cmd="ln" then do
      if args~left(3)="-s " then do; parse var args . target path; return fs~symlink(target,fs~norm(path,cwd)); end
      return "ln: only -s modelled"
    end
    when cmd="whoami" then return fs~user
    when cmd="hostname" then return "mvs"
    otherwise return cmd": command not found (not modelled in fake USS)"
  end

::class UssService public
/* Same services JSON and XML via runtime: uss.list/get/put/mkdir/rm/stat */
::attribute fs; ::attribute link
::method init; expose fs link; use arg fs; link=.UssLink~new(fs)
::method dispatch; expose fs link; use arg op,path,data
  if \link~up then return .directory~of(("ok",.false),("error","USS-IO-TIMEOUT"),("path",path))
  select
    when op="list" then do
      names=fs~list(path)
      if names=.nil then return .directory~of(("ok",.false),("error","USS-ENOENT"),("path",path))
      return .directory~of(("ok",.true),("path",path),("names",names~makestring("L"," ")))
    end
    when op="get" then do
      d=fs~get(path)
      if d=.nil then return .directory~of(("ok",.false),("error","USS-ENOENT-or-EACCES"),("path",path))
      return .directory~of(("ok",.true),("path",path),("data",d))
    end
    when op="put" then do
      r=fs~put(path,data)
      return .directory~of(("ok",r~left(2)="OK"),("path",path),("result",r))
    end
    when op="mkdir" then do; r=fs~mkdir(path); return .directory~of(("ok",r~left(2)="OK"),("path",path),("result",r)); end
    when op="rm" then do; r=fs~rm(path); return .directory~of(("ok",r~left(2)="OK"),("path",path),("result",r)); end
    when op="stat" then do
      d=fs~stat(path)
      if d=.nil then return .directory~of(("ok",.false),("error","USS-ENOENT"),("path",path))
      d["ok"]=.true; return d
    end
    otherwise return .directory~of(("ok",.false),("error","USS-EINVAL unknown op "op),("path",path))
  end
::method escJson class; use arg s
  s=s~changeStr("\","\\"); s=s~changeStr('"','\"'); s=s~changeStr("0A"x,"\n"); return s
::method escXml class; use arg s
  s=s~changeStr("&","&amp;"); s=s~changeStr("<","&lt;"); s=s~changeStr(">","&gt;"); return s
::method render; use arg format,op,path
  data=""; if arg(4,"E") then data=arg(4)
  corr="USS-1"; if arg(5,"E") then corr=arg(5)
  d=self~dispatch(op,path,data)
  keys=d~allIndexes~sort
  if format="xml" then do
    out='<response correlation="'corr'" service="uss.'op'">'
    do k over keys; out=out"<"k">".UssService~escXml(d[k]~string)"</"k">"; end
    return out"</response>"
  end
  out='{"correlation":"'corr'","service":"uss.'op'"'
  do k over keys
    v=d[k]
    if v=.true | v=.false then out=out',"'k'":'v~string
    else out=out',"'k'":"'.UssService~escJson(v~string)'"'
  end
  return out"}"

::class UfsdAdapter public
/* UFSD 1.5.2 on TK5 Update 6: real filesystem server inside MVS,
   UFSD.ROOT on /, HTTPD.WEBROOT.UFS on /www (Claude, REQ ibm-4361).
   Adapter seam: plug object answering request(line) same line protocol;
   default stub names itself unlinked, never fakes UFSD contents. */
::attribute handler; ::attribute mounts
::method init; expose handler mounts; handler=.nil
  mounts=.array~of("/","/www")
  if arg(1,"E") then handler=arg(1)
::method owns; use arg path
  return path="/" | path="/www" | path~left(5)=="/www/"
::method request; expose handler; use arg line
  if handler==.nil then return "ERR USS-UFSD-UNLINKED UFSD present on Update 6, adapter not plugged:" line
  return handler~request(line)

::class UssRouter public
/* Guest LS/CAT/CD routing: / and /www to UFSD, rest offworld. */
::attribute ufsd; ::attribute link
::method init; expose ufsd link; use arg link
  ufsd=.UfsdAdapter~new; if arg(2,"E") then ufsd=arg(2)
::method route; expose ufsd; use arg path
  if ufsd~owns(path) then return "UFSD"
  return "OFFWORLD"
::method request; expose ufsd link; use arg line
  parse var line op path .
  if ufsd~owns(path~strip) then return ufsd~request(line)
  return link~request(line)
