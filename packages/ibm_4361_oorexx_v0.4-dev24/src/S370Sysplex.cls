/* S370Sysplex.cls - several machines as one: a common clock, a coupling facility, signals between machines, and fencing.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026.
   The ideas and their names are those of the Parallel Sysplex (1994); the orders are fewer and our own, given by DIAGNOSE, which S/370
   leaves to the maker of the machine. docs/SYSPLEX.md describes them for whoever writes the programs. */
::options digits 20

/* The machines run in turns, a short stretch of the common clock each. Whoever goes to the facility or to a shared disk is first brought up
   to the latest time anybody has seen there: nobody finds something that was written later than now. */
::class S370Sysplex public
::attribute members get
::attribute structures get
::attribute time get
::attribute quantum                                        /* tenths of a microsecond that a machine may go before the next one has its turn */
::attribute counts get
::constant module_version "0.4-dev24"
::constant module_lastChanged "2026-12-29"
::constant HELD_FREE 1; ::constant LIST_FILLED 2; ::constant CALLED 4; ::constant MEMBER_GONE 8
::method init
  expose members structures time seen turn counts
  members=.array~new; structures=.directory~new; time=0; seen=0; turn=0; counts=.directory~new; self~quantum=2000
::method join                                              /* a machine becomes a member: its number, from 1 */
  expose members time
  use arg machine
  if members~items=32 then raise syntax 40.900 array("a sysplex has 32 members at most")
  m=.S370Member~new(members~items+1,machine); members~append(m); machine~cpu~coupling=self; machine~cpu~member=m
  if members~items>1 then machine~cpu~setTodBase(members[1]~machine~cpu~todBase); self~align(m); return m~number
::method align private; expose time seen; use arg m; n=max(time,seen)-m~machine~cpu~now; if n>0 then m~machine~cpu~skip(n)
/* What a file needs of the sysplex itself, for S370State~pack; the machines are frozen each on its own, at the same moment. Names go in hexadecimal */
::method state
  expose members structures time seen turn
  d=.directory~new; d["time"]=time; d["seen"]=seen; d["turn"]=turn; p=.array~new
  do m over members; p~append(m~fenced m~news m~knows m~present m~vector m~vectorBits m~stopped); end; d["members"]=p; x=.directory~new
  do n over structures~allIndexes; s=structures[n]; y=s~state; y["kind"]=s~kind; y["maximum"]=s~maximum; x[n~c2x]=y; end; d["structures"]=x; return d
::method restore
  expose members structures time seen turn
  use arg d
  w=.S370Bytes; if d["members"]~items\=members~items then raise syntax 40.900 array("the frozen sysplex had" d["members"]~items "members, this one has" members~items)
  time=w~whole(d["time"]); seen=w~whole(d["seen"]); turn=w~whole(d["turn"]); structures=.directory~new
  do i=1 to members~items; m=members[i]; parse value d["members"][i] with a n k p v b stop; m~fenced=(a=1); m~news=w~whole(n); m~knows=(k=1); m~present=(p=1); m~vector=w~whole(v); m~vectorBits=w~whole(b); m~stopped=stop; if m~fenced then m~machine~channels~fence; else m~machine~channels~unfence; end
  do n over d["structures"]~allIndexes; y=d["structures"][n]; s=self~make(w~whole(y["kind"]),w~whole(y["maximum"])); s~restore(y,self); structures[n~x2c]=s; end
::method make private; use arg kind,maximum; if kind=1 then return .S370LockStructure~new(1,maximum); if kind=2 then return .S370ListStructure~new(2,maximum); return .S370CacheStructure~new(3,maximum)
::method since; expose time seen; use arg now; time=max(time,now); seen=max(seen,now)            /* the members were thawed: this is the time now */
::method member; expose members; use arg n; if \n~datatype("W") then return .nil; if n<1 | n>members~items then return .nil; return members[n]
::method presence; expose members; n=0; do m over members; if m~present then n=n+2**(m~number-1); end; return n       /* those who take part */
::method alive; expose members; n=0; do m over members; if \m~fenced then n=n+2**(m~number-1); end; return n       /* member 1 is the last bit */
::method meet                                              /* somebody comes to a thing that all share; the time of this meeting is his alone */
  expose seen
  use arg cpu
  now=cpu~now; if now<=seen then do; cpu~skip(seen+1-now); now=seen+1; end; seen=now
::method run                                               /* so many tenths of a microsecond; ends early when nobody goes on by himself */
  expose members time turn
  use arg count,until=.nil
  end=time+count
  do while time<end
    if until\==.nil then if until~done(self) then return "DONE"
    goal=min(end,time+self~quantum); live=0; asleep=1; next=999999999999999999; turn=turn+1; busy=0
    do i=0 to members~items-1
      m=members[(turn+i)//members~items+1]; if m~stopped\=="" then iterate
      live=live+1; m~machine~poll; cpu=m~machine~cpu; cpu~horizon=goal
      if cpu~now>=goal then do; asleep=0; iterate; end
      why=cpu~run(goal-cpu~now)
      if why="SLEEP" then do; next=min(next,cpu~now+cpu~napFor); if m~machine~channels~busy then busy=1; end
      else do; asleep=0; if why\="LIMIT" then m~stopped=why cpu~reason; end
    end
    time=goal; if live=0 then return "STOPPED"
    if asleep then do                                      /* everybody waits: straight to the first who will not */
      if \busy & next-time>600000000 then return "IDLE"
      time=min(end,max(time,next-1)); do m over members; if m~stopped=="" then self~align(m); end
    end
  end
  return "LIMIT"
/* A member is cut off: its channels stop, its reserved disks are free, the facility does not know it any more. Its locks stay, marked as left
   behind, until somebody has repaired what they protect and gives them back (RECOVER). */
::method fence
  expose members structures
  use arg n
  m=self~member(n); if m==.nil then return 3
  if m~fenced then return 1
  m~fenced=.true; m~machine~channels~fence; self~letGo(m)                 /* who was cut off is no longer present either */
  do o over members; if o\==m then self~tell(o,self~MEMBER_GONE); end; return 0
::method letGo private; expose structures; use arg m; do n over structures~allIndexes~sort; structures[n]~letGo(m,self); end; m~vector=-1; m~vectorBits=0; m~news=0; m~knows=.false; m~present=.false
::method rejoin                                            /* it has been loaded again: a new system with nothing in its hands */
  use arg m
  self~letGo(m); m~fenced=.false; m~stopped=""; m~machine~channels~unfence; self~align(m)
::method tell; use arg m,what; if m~fenced then return; m~news=self~with(m~news,what); if m~knows then m~machine~cpu~external(32)       /* only to a system that has asked for something that ends in a signal: another one would not know what it means */
::method with class; use arg a,b; return bitor(d2c(a,4),d2c(b,4))~c2d
::method with; forward to (self~class)

/* DIAGNOSE R1,R3,order: R1 points to 48 bytes
      0 structure, 8 characters       8 address of a name     12 its length (2)   14 mode (1)   15 reason (1, comes back)
     16 address of data              20 length of the data, or the room for them   24 number: a list, a bit, a member, a maximum
     28 answer                       32 length of the data there are               36 owner of a lock
     40 the time of this order, as STORE CLOCK gives it
   The answer is a condition code; an order that cannot reach its storage has done nothing. */
::method couple
  expose structures counts
  use arg cpu,order,at
  m=cpu~member; order=order-3072; if at//8\=0 | order<0 then return -6
  b=cpu~f(at,48); if b==.nil then return -cpu~pcode
  if \cpu~canStore(at,48) then return -cpu~pcode
  o=.directory~new; o["structure"]=b~left(8); na=b~substr(9,4)~c2d; nl=b~substr(13,2)~c2d; o["mode"]=b~subchar(15)~c2d; o["at"]=b~substr(17,4)~c2d; o["room"]=b~substr(21,4)~c2d; o["number"]=b~substr(25,4)~c2d; o["owner"]=b~substr(37,4)~c2d
  if nl>256 | o["room"]>65536 then return -6
  o["name"]=""; if nl>0 then do; o["name"]=cpu~f(na,nl); if o["name"]==.nil then return -cpu~pcode; end
  o["data"]=""; o["answer"]=0; o["length"]=0; o["reason"]=0; o["out"]=.nil
  kind=order%16; takes=wordpos(order,"32 49")>0; gives=wordpos(order,"19 33 34 48")>0
  if o["room"]>0 then do
    if takes then do; o["data"]=cpu~f(o["at"],o["room"]); if o["data"]==.nil then return -cpu~pcode; end
    if gives then if \cpu~canStore(o["at"],o["room"]) then return -cpu~pcode
  end
  self~meet(cpu); if counts[order]==.nil then counts[order]=1; else counts[order]=counts[order]+1
  if m~fenced then do; cc=3; o["reason"]=1; end
  else if kind=0 then cc=self~common(m,order,o)
  else do
    s=structures[o["structure"]]; cc=3; o["reason"]=2
    if s\==.nil then if s~kind=kind then do; o["reason"]=0; cc=s~do(m,order,o,self); end
  end
  if cc<0 then return cc
  if o["out"]\==.nil then if o["out"]\=="" then if \cpu~s(o["at"],o["out"]) then return -cpu~pcode
  if \cpu~s(at+15,d2c(o["reason"],1)) then return -cpu~pcode
  if \cpu~s(at+24,d2c(o["number"],4)||d2c(o["answer"],4)||d2c(o["length"],4)||d2c(o["owner"],4)||d2c(cpu~tod,8)) then return -cpu~pcode
  return cc
::method common private
  expose structures
  use arg m,order,o
  select case order
    when 1 then do                                                                                                            /* 128 I take signals, 64 I take part from now on, 32 I leave */
      if o["mode"]>127 then m~knows=.true; if (o["mode"]%64)//2 then m~present=.true; if (o["mode"]%32)//2 then do; m~present=.false; m~knows=.false; end
      o["number"]=m~number; o["answer"]=self~presence; o["length"]=m~news; m~news=0; return 0; end                 /* IDENTIFY: who am I, who is alive, what has happened */
    when 2 then do                                                                                                            /* ALLOCATE a structure: mode 1 locks, 2 lists, 3 cache */
      s=structures[o["structure"]]; if s\==.nil then do; o["answer"]=s~items; if s~kind=o["mode"] then return 1; return 2; end
      if o["mode"]<1 | o["mode"]>3 then return -6
      if o["number"]=0 then o["number"]=1024
      structures[o["structure"]]=self~make(o["mode"],o["number"]); return 0
    end
    when 3 then do                                                                                                            /* VECTOR: a real address, and the number of bits there */
      if o["at"]+o["number"]%8>=16777216 then return -5
      do s over structures~allItems; if s~kind=3 then s~letGo(m,self); end; m~vector=o["at"]; m~vectorBits=o["number"]; return 0
    end
    when 4 then do; t=self~member(o["number"]); if t==.nil then return 3; if t~fenced then return 1; self~tell(t,self~CALLED); return 0; end       /* SIGNAL a member */
    when 5 then do; if o["number"]=m~number then return -6; return self~fence(o["number"]); end                               /* FENCE a member, not oneself */
    otherwise return -6
  end

::class S370Member
::attribute number get
::attribute machine get
::attribute fenced
::attribute stopped                                        /* why its processor does not go on, or nothing */
::attribute news
::attribute knows                                          /* it takes signals: it has said so, or it waits for a lock, or watches a list */
::attribute present                                        /* it has introduced itself since it was loaded */
::attribute vector
::attribute vectorBits
::method init; expose number machine; use arg number,machine; self~fenced=.false; self~stopped=""; self~news=0; self~knows=.false; self~present=.false; self~vector=-1; self~vectorBits=0
::method mark                                              /* one bit in this member's own storage, without asking its processor */
  use arg i,on
  a=self~vector+i%8; c=self~machine~cpu; v=c~peek(a,1); p=d2c(2**(7-i//8),1); if on then v=bitor(v,p); else v=bitand(v,bitxor(p,"FF"x)); c~load(a,v)

::class S370Structure
::attribute kind get
::attribute maximum get
::method init; expose kind maximum; use arg kind,maximum
::method full; use arg o; o["reason"]=3; return 3

/* A lock belongs to a member and an owner within it, any word that the member likes: 0 for the member as a whole, or one for each task. Two owners of
   one member are never in each other's way here: that is the business of the system they are in. LOCK again after the signal: then it is there. */
::class S370LockStructure subclass S370Structure
::method init; expose table sorted; table=.directory~new; sorted=.nil; forward class (super)
::method items; expose table; return table~items
::method state                                             /* for each name: holders and those who wait as MEMBER.OWNER.ALONE, and who left it behind */
  expose table; d=.directory~new; do n over table~allIndexes; k=table[n]; d["L"n~c2x]=.array~of(self~text(k["holders"]),k["left"]~makestring("L"," "),self~text(k["waiting"])); end; return d
::method text private; use arg a; o=""; do x over a; o=o x[1]~number"."||x[2]"."||x[3]; end; return o
::method people private; use arg s,plex; w=.S370Bytes; a=.array~new; do x over s~makearray(" "); if x=="" then iterate; parse var x m "." i "." e; a~append(.array~of(plex~member(w~whole(m)),w~whole(i),e=1)); end; return a
::method restore
  expose table; use arg d,plex
  do n over d~allIndexes; if n~left(1)\=="L" then iterate; k=.directory~new; k["holders"]=self~people(d[n][1],plex); k["waiting"]=self~people(d[n][3],plex); k["left"]=.array~new
    do x over d[n][2]~makearray(" "); if x\=="" then k["left"]~append(.S370Bytes~whole(x)); end; table[n~substr(2)~x2c]=k; end
::method lock; expose table; use arg name; return table[name]                    /* a directory: holders, waiting, left */
::method find private; use arg a,m,owner; do i=1 to a~items; if a[i][1]==m then if a[i][2]=owner then return i; end; return 0
::method hinders private                                   /* a member that stands in the way: any other one, or any other one that has it alone */
  use arg k,m,alone; do h over k["holders"]; if h[1]\==m then if alone | h[3] then return .true; end; return .false
::method has private; use arg k,m; do h over k["holders"]; if h[1]==m then return .true; end; return .false
::method do
  expose table sorted
  use arg m,order,o,plex
  owner=o["owner"]
  if order=18 then do                                                             /* RECOVER: what member N has left behind; one name, or all */
    names=table~allIndexes~sort; if o["name"]\=="" then names=.array~of(o["name"])
    do n over names; k=table[n]; if k==.nil then iterate; if k["left"]~hasItem(o["number"]) then do; k["left"]~removeItem(o["number"]); o["answer"]=o["answer"]+1; self~grant(n,plex); end; end
    return o["answer"]=0
  end
  if order=19 then do                                                             /* NEXT: my first lock behind this name and owner, in their order; without a name my first of all */
    if sorted==.nil then do; sorted=.array~new; do n over table~allIndexes; do h over table[n]["holders"]; sorted~append(n~c2x"."||h[2]~d2x(8) h[1]~number h[3]); end; end; sorted=sorted~sort; end
    at=o["name"]~c2x"."||owner~d2x(8); lo=1; hi=sorted~items+1; do while lo<hi; mid=(lo+hi)%2; if sorted[mid]~word(1)>>at then hi=mid; else lo=mid+1; end
    if o["name"]=="" then lo=1
    do i=lo to sorted~items; parse value sorted[i] with n "." w who e; if who\=m~number then iterate
      n=n~x2c; o["length"]=n~length; if n~length>o["room"] then return 2; o["out"]=n; o["owner"]=w~x2d; o["answer"]=e; return 0; end
    return 1
  end
  if o["name"]=="" then return -6
  k=table[o["name"]]
  if order=17 then do                                                             /* UNLOCK; it also takes back a request that waits */
    if k==.nil then return 1; had=.false; sorted=.nil
    do l over .array~of("holders","waiting"); i=self~find(k[l],m,owner); if i>0 then do; k[l]~delete(i); had=.true; end; end
    self~grant(o["name"],plex); return \had
  end
  if order\=16 then return -6                                                     /* LOCK: mode 128 alone, 64 signal me when it is mine, 32 change what I have */
  alone=o["mode"]>127; wait=(o["mode"]%64)//2; change=(o["mode"]%32)//2 | owner=0
  if k==.nil then do
    if table~items>=self~maximum then return self~full(o)
    k=.directory~new; k["holders"]=.array~new; k["waiting"]=.array~new; k["left"]=.array~new; table[o["name"]]=k
  end
  i=self~find(k["holders"],m,owner); if i>0 then if \change | \alone | k["holders"][i][3] then do; o["reason"]=5; if change & owner\=0 & \alone then do; k["holders"][i][3]=.false; sorted=.nil; self~grant(o["name"],plex); end; return 0; end
  if k["left"]~items>0 then do; o["answer"]=self~mask(k["left"]); return 2; end
  if \self~hinders(k,m,alone) then if k["waiting"]~items=0 | self~has(k,m) then do; sorted=.nil; if i>0 then k["holders"][i][3]=alone; else k["holders"]~append(.array~of(m,owner,alone)); return 0; end
  seen=.set~new; do h over k["holders"]; if h[1]\==m then seen~put(h[1]~number); end; do n over seen; o["answer"]=o["answer"]+2**(n-1); end
  if wait then do; m~knows=.true; j=self~find(k["waiting"],m,owner); if j=0 then k["waiting"]~append(.array~of(m,owner,alone)); else if alone then k["waiting"][j][3]=.true; end
  return 1
::method mask private; use arg a; n=0; do x over a; n=n+2**(x-1); end; return n
::method grant private                                     /* those who wait, in their order */
  expose table sorted
  use arg name,plex
  k=table[name]
  do while k["left"]~items=0 & k["waiting"]~items>0
    w=k["waiting"][1]; if self~hinders(k,w[1],w[3]) then leave; sorted=.nil
    k["waiting"]~delete(1); i=self~find(k["holders"],w[1],w[2]); if i>0 then k["holders"][i][3]=w[3]; else k["holders"]~append(w); plex~tell(w[1],plex~HELD_FREE)
  end
  if k["holders"]~items+k["waiting"]~items+k["left"]~items=0 then table~remove(name)
::method letGo
  expose table sorted
  use arg m,plex
  sorted=.nil
  do n over table~allIndexes~sort
    k=table[n]; do l over .array~of("holders","waiting"); a=.array~new; do x over k[l]; if x[1]\==m then a~append(x); else if l="holders" then if \k["left"]~hasItem(m~number) then k["left"]~append(m~number); end; k[l]=a; end
    self~grant(n,plex)
  end

/* Numbered lists, from 0. An entry may have a name; then PUT with mode 64 takes the place of the entry of that name. */
::class S370ListStructure subclass S370Structure
::method init; expose lists watch items; lists=.directory~new; watch=.directory~new; items=0; forward class (super)
::method items; expose items; return items
::method state                                             /* for each list: name, data, name, data; and who watches */
  expose lists watch; d=.directory~new; do n over lists~allIndexes; a=.array~new; do e over lists[n]; a~append(e[1]); a~append(e[2]); end; d["L"n]=a; end
  do n over watch~allIndexes; a=.array~new; do m over watch[n]; a~append(m~number); end; d["W"n]=a; end; return d
::method restore
  expose lists watch items; use arg d,plex
  do n over d~allIndexes; a=d[n]; i=n~substr(2); if n~left(1)=="L" then do; l=.array~new; do j=1 to a~items by 2; l~append(.array~of(a[j],a[j+1])); items=items+1; end; lists[i]=l; end
    if n~left(1)=="W" then do; l=.array~new; do x over a; l~append(plex~member(.S370Bytes~whole(x))); end; watch[i]=l; end; end
::method list; expose lists; use arg n; l=lists[n]; if l==.nil then return .array~new; return l
::method do
  expose lists watch items
  use arg m,order,o,plex
  n=o["number"]; l=lists[n]; if l==.nil then do; l=.array~new; lists[n]=l; end
  i=0; if o["name"]\=="" then do j=1 to l~items; if l[j][1]==o["name"] then do; i=j; leave; end; end
  if order=36 then do                                                             /* WATCH: signal me whenever this list gets its first entry; mode 128 no longer */
    w=watch[n]; if w==.nil then do; w=.array~new; watch[n]=w; end
    if w~hasItem(m) then w~removeItem(m); if o["mode"]<128 then do; w~append(m); m~knows=.true; end; o["answer"]=l~items; return l~items=0
  end
  if order=32 then do                                                             /* PUT: at the end, or with mode 128 in front */
    e=.array~of(o["name"],o["data"])
    if i>0 & (o["mode"]%64)//2 then do; l[i]=e; o["answer"]=l~items; return 0; end
    if items>=self~maximum then return self~full(o)
    if o["mode"]>127 then l~insert(e,.nil); else l~append(e); items=items+1; o["answer"]=l~items
    if l~items=1 then if watch[n]\==.nil then do x over watch[n]; plex~tell(x,plex~LIST_FILLED); end
    return 0
  end
  if order<33 | order>35 then return -6                                           /* 33 TAKE, 34 READ, 35 DELETE: the entry of this name, or the first */
  if o["name"]=="" & l~items>0 then i=1; o["answer"]=l~items
  if i=0 then return 1
  if order<35 then do; d=l[i][2]; o["length"]=d~length; if d~length>o["room"] then return 2; o["out"]=d; end
  if order\=34 then do; l~delete(i); items=items-1; o["answer"]=l~items; end; return 0
::method letGo; expose watch; use arg m,plex; do w over watch~allItems; if w~hasItem(m) then w~removeItem(m); end          /* its messages stay for the others */

/* Who has which block in his storage. A bit that is on says: what you have is good. The data themselves may be here as well. */
::class S370CacheStructure subclass S370Structure
::method init; expose blocks interest names; blocks=.table~new; interest=.directory~new; names=.directory~new; forward class (super)
::method items; expose blocks; return blocks~items
::method state                                             /* the data, oldest first, and which bit of whom stands for what */
  expose blocks names order; d=.directory~new; a=.array~new; if \var("order") then order=.queue~new; done=.directory~new
  do n over order; if blocks~hasIndex(n) & done[n]==.nil then do; done[n]=1; a~append(n); a~append(blocks[n]); end; end; d["blocks"]=a; b2=.array~new; do k over names~allIndexes~sort; b2~append(k); b2~append(names[k]); end; d["names"]=b2; return d
::method restore
  expose blocks names interest order; use arg d; a=d["blocks"]; order=.queue~new; do j=1 to a~items by 2; blocks[a[j]]=a[j+1]; order~queue(a[j]); end
  a=d["names"]; do j=1 to a~items by 2; names[a[j]]=a[j+1]; parse value a[j] with m "." bit; i=interest[a[j+1]]; if i==.nil then do; i=.directory~new; interest[a[j+1]]=i; end; i[.S370Bytes~whole(m)]=.S370Bytes~whole(bit); end
::method interested; expose interest; use arg name; i=interest[name]; if i==.nil then return .array~new; return i~allIndexes~sort
::method do
  expose blocks interest names
  use arg m,order,o,plex
  if order=50 then do; bit=o["number"]; if bit>=m~vectorBits then return -6; return self~drop(m,bit); end          /* FORGET: this bit of mine stands for nothing any more */
  if o["name"]=="" then return -6
  name=o["name"]
  if order=48 then do                                                             /* READ AND REGISTER: first this, then the disk when nothing is here */
    bit=o["number"]; if bit>=m~vectorBits then return -6
    d=blocks[name]; if d\==.nil then do; o["length"]=d~length; if d~length>o["room"] then return 2; end
    self~drop(m,bit); k=m~number"."||bit; names[k]=name; i=interest[name]; if i==.nil then do; i=.directory~new; interest[name]=i; end
    old=i[m~number]; if old\==.nil then self~drop(m,old); if interest[name]==.nil then interest[name]=i
    i[m~number]=bit; names[k]=name; m~mark(bit,1); if d==.nil then return 1; o["out"]=d; return 0
  end
  if order=49 then do                                                             /* WRITE AND INVALIDATE: after the disk has it; without data the block goes from here */
    blocks~remove(name); if o["data"]\=="" then do; do while blocks~items>=self~maximum; blocks~remove(self~oldest); end; blocks[name]=o["data"]; self~note(name); end
    i=interest[name]; if i==.nil then return 0
    do n over i~allIndexes~sort; if n=m~number then iterate; self~drop(plex~member(n),i[n]); o["answer"]=o["answer"]+1; end; return 0
  end
  return -6
::method note private; expose order; use arg name; if \var("order") then order=.queue~new; order~queue(name)
::method oldest private; expose order blocks; do until blocks~hasIndex(name); name=order~pull; end; return name
::method drop private
  expose names interest
  use arg m,bit
  m~mark(bit,0); k=m~number"."||bit; name=names~remove(k); if name==.nil then return 1
  i=interest[name]; if i\==.nil then do; i~remove(m~number); if i~items=0 then interest~remove(name); end; return 0
::method letGo                                             /* the vector is no longer looked at: only the notes go */
  expose names interest
  use arg m,plex
  do k over names~allIndexes; if k~left(k~pos("."))==m~number"." then do; i=interest[names[k]]; if i\==.nil then do; i~remove(m~number); if i~items=0 then interest~remove(names[k]); end; names~remove(k); end; end
::requires "S370Bytes.cls"
