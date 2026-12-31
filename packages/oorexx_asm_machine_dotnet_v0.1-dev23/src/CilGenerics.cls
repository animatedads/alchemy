/* CilGenerics.cls - oorexx_asm_machine_dotnet v0.1-dev23
 *
 * The generic classes and methods of the program (II.9).  When an assembly has been read, every generic class and method
 * is made once for each list of types it is used with, as the .NET runtime makes them: a class Stack`1<int32> with fields
 * and methods of its own, a method P::Max<string> with its own copy of the instructions.  In a copy each token that
 * depends on !0 or !!0 is replaced by the token of what it stands for there.  The chip then runs them like all others:
 * it does not know that a method was generic, and a step back needs nothing new.
 *
 * The instructions of a copy are made when it is entered for the first time, as the runtime compiles a method then.  So a
 * program that names ever larger types (a method that calls itself with an array of its own T) has as many as it uses.
 * Nothing of this is state: a copy that a step back leaves behind is the one that the next step forward finds again.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::options digits 20

::class CilGenerics public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-31"
::constant LIMIT 20000                     /* classes and methods that are made for one program */

/* p: the CilProgram.  specs: token of a MethodSpec -> array(token of the method, array of types).  impls: name of a class ->
   array of array(token of the body, token of what it implements). */
::method init
  expose p specs impls made total nextToken nextBase
  use arg p,specs,impls
  made=.directory~new; total=0
  nextToken=.directory~new
  nextToken["m"]=109051904; nextToken["o"]=176160768; nextToken["f"]=75497472; nextToken["t"]=461373440      /* 06, 0A, 04, 1B with 0x800000 */
  nextBase=0
  do s over p~segments; nextBase=max(nextBase,s~base+s~size); end
  nextBase=(nextBase%65536+1)*65536
::method token
  expose nextToken
  use arg kind
  nextToken[kind]=nextToken[kind]+1
  return nextToken[kind]
::method count
  expose total
  use arg what
  total=total+1
  if total>self~LIMIT then call fault "NOT_MODELLED","a program that uses its generics with more than" self~LIMIT "lists of types; the last was" what,"A generic method that calls itself with a larger type each time has no end here."

::method run
  expose p specs
  /* what the parts of the program name that are not generic themselves */
  do name over p~classes~allIndexes
    c=p~classes[name]
    if c~generic>0 then iterate
    if c~parent\=="" then self~ensure(c~parent)
    do i over c~interfaces; self~ensure(i); end
    do f over c~fields; self~ensure(f~type); end
  end
  do token over p~types~allIndexes
    if p~types[token]~pos("!")=0 then self~ensure(p~types[token])
  end
  open=.set~new; do token over specs~allIndexes; open~put(specs[token][1]); end     /* these wait for types of their own */
  do token over p~outsideMethods~allIndexes
    if token%16777216\=10 | open~hasIndex(token) then iterate
    if p~outsideMethods[token]~name~pos("!")>0 then iterate
    m=self~member(token,.nil,.nil)
    if m~isA(.CilMethod) then do; p~methods[token]=m; p~outsideMethods~remove(token); end
  end
  do token over p~fields~allIndexes
    if token%16777216\=10 then iterate
    if p~fields[token]~pos("!")>0 then iterate
    f=self~field(token,.nil)
    if f\==.nil then p~fieldInfo[token]=f
  end
  do token over specs~allIndexes
    if specs[token][2]~toString("L",",")~pos("!")>0 then iterate
    if p~outsideMethods[specs[token][1]]\==.nil then if p~outsideMethods[specs[token][1]]~name~pos("!")>0 then iterate
    m=self~special(token,.nil,.nil)
    if m~isA(.CilMethod) then do; p~methods[token]=m; p~outsideMethods~remove(token); end
  end
  /* an enum inside a generic class, where the parts of the program that are not generic keep one: its integer */
  do m over p~methodList
    if m~generic>0 then iterate
    self~keptIn(m~argTypes); self~keptIn(m~localTypes)
    if m~returnType~pos("<")>0 then m~returnType=self~kept(m~returnType)
  end
  do f over p~fieldInfo~allItems
    if f~type~left(10)=="valuetype " then if f~type~pos("<")>0 then f~type=self~kept(f~type)
  end
  do name over p~classes~allIndexes
    if p~classes[name]~generic=0 then self~implements(p~classes[name])
  end
::method keptIn
  use arg list
  do k=1 to list~items
    if list[k]~left(10)=="valuetype " then if list[k]~pos("<")>0 then list[k]=self~kept(list[k])
  end

/* The type of a place: an enum is kept as its integer, also behind [] and & */
::method kept
  expose p
  use arg type
  tail=""
  do while type~right(1)=="&" | type~right(2)=="[]"
    n=1; if type~right(1)=="]" then n=2
    tail=type~right(n)tail; type=type~left(type~length-n)
  end
  if type~left(10)=="valuetype " & type~right(1)==">" then do      /* an enum inside a generic class: no need to make it */
    t=p~classes[.CilTypeNames~split(type~substr(11))[1]]
    if t\==.nil then if t~enumType\=="" then return t~enumType||tail
    return type||tail
  end
  return p~storageOf(type)tail
::method place
  use arg type,ofClass=.nil,ofMethod=.nil
  return self~kept(.CilTypeNames~put(type,ofClass,ofMethod))
/* ---- a class with its types ---- */
::method ensure
  expose p
  use arg type
  name=.CilTypeNames~bare(type)
  if p~classes[name]\==.nil then return
  s=.CilTypeNames~split(name)
  if s==.nil then return
  do a over s[2]; self~ensure(a); end
  t=p~classes[s[1]]
  if t==.nil then return
  if t~generic\=s[2]~items then return
  self~count(name)
  c=.CilClass~new(name); p~classes[name]=c
  c~template=t; c~types=s[2]
  c~isInterface=t~isInterface; c~isValueType=t~isValueType; c~beforeFieldInit=t~beforeFieldInit
  c~enumType=t~enumType; c~enumNames=t~enumNames; c~enumFlags=t~enumFlags
  c~parent=.CilTypeNames~put(t~parent,s[2])
  if c~parent\=="" then self~ensure(c~parent)
  do i over t~interfaces
    i=.CilTypeNames~put(i,s[2]); self~ensure(i); c~interfaces~append(i)
  end
  do f over t~fields
    kind=self~place(f~type,s[2])
    new=.CilField~new(name,f~name,kind,f~static,self~token("f"))
    c~fields~append(new); p~fieldInfo[new~token]=new; p~fields[new~token]=name"::"f~name
  end
  do m over t~methods
    if m~generic=0 then self~method(m,c,.nil)
  end
  self~implements(c)
/* A method for a class with types, for types of its own, or both.  c: the class, or .nil for a method of no class. */
::method method
  expose p made nextBase
  use arg m,c,types=.nil
  owner=""; ofClass=.nil
  if c\==.nil then do; owner=c~name; ofClass=c~types; end
  key=m~token"|"owner; if types\==.nil then key=key"|"types~toString("L",",")
  if made[key]\==.nil then return made[key]
  self~count(key)
  short=m~name; if m~owner\=="" then short=short~substr(m~owner~length+3)
  if types\==.nil then short=short"<"types~toString("L",",")">"
  name=short; if owner\=="" then name=owner"::"short
  new=.CilMethod~new(name); made[key]=new
  new~token=self~token("m"); new~owner=owner; new~codeSize=m~codeSize; new~maxStack=m~maxStack; new~initLocals=m~initLocals
  new~hasThis=m~hasThis; new~static=m~static; new~virtual=m~virtual; new~newSlot=m~newSlot; new~abstract=m~abstract; new~line=m~line
  new~template=m; new~types=types
  new~argNames=m~argNames; new~localNames=m~localNames
  shown=.array~new
  do k=1 to m~argTypes~items
    if k=1 & m~hasThis then do
      if c~isValueType then new~argTypes~append("valuetype" owner"&")
      else new~argTypes~append("class" owner)
      iterate
    end
    t=self~place(m~argTypes[k],ofClass,types)
    new~argTypes~append(t); shown~append(t)
  end
  new~returnType=self~place(m~returnType,ofClass,types)
  new~shortSignature=short"("shown~toString("L",",")")"
  new~signature=name"("shown~toString("L",",")")"
  do t over m~localTypes; new~localTypes~append(self~place(t,ofClass,types)); end
  if m~codeSize>0 then do
    new~address=nextBase; nextBase=nextBase+(m~codeSize%16+2)*16
    p~symbols[name]=new~address; p~spaces[name]=""
    do e over m~clauses
      by=new~address-m~address
      type=.CilTypeNames~put(e~type,ofClass,types)
      if type\=="" then self~ensure(type)
      new~clauses~append(.CilClause~new(e~kind,e~tryStart+by,e~tryEnd+by,e~handlerStart+by,e~handlerEnd+by,type,e~filterStart+by*(e~kind=="filter")))
    end
    new~job=.array~of(ofClass,types)
  end
  p~methods[new~token]=new; p~methodList~append(new)
  if c\==.nil then do
    c~methods~append(new); c~ofTemplate[m~token]=new
  end
  return new
/* A virtual method with types of its own is called on an object of class name: the overrides that the classes on the way
   have of it are made with the same types, and so are the methods that implement it under another name. */
::method overridesOf
  expose p impls
  use arg name,m
  asked=m~template~shortSignature; types=m~types
  if m~owner\=="" then asked=.CilTypeNames~put(asked,p~classes[m~owner]~types)
  do while name\==""
    c=p~classes[name]
    if c==.nil then return
    from=c; if c~template\==.nil then from=c~template
    if c\==p~classes[m~owner] then do t over from~methods~copy
      if t~generic=0 | \t~virtual then iterate
      if .CilTypeNames~put(t~shortSignature,c~types)==asked then self~method(t,c,types)
    end
    if impls[from~name]\==.nil then do pair over impls[from~name]
      t=p~methods[pair[1]]
      if t~generic\=types~items then iterate
      d=p~methods[pair[2]]
      if d==.nil then d=self~member(pair[2],c~types,.nil,types)
      else if d~generic=types~items then d=self~method(d,p~classes[d~owner],types)
      if d==m then c~overrides[m~owner"::"m~shortSignature]=self~method(t,c,types)
    end
    name=c~parent
  end

/* ---- what a token stands for in a copy ---- */
::method member                            /* a MemberRef of a method -> a CilMethod, a CilOutsideMethod, or the token itself */
  expose p made
  use arg token,ofClass=.nil,ofMethod=.nil,types=.nil
  o=p~outsideMethods[token]
  if o==.nil then return p~methods[token]
  at=o~name~lastPos("::"); parent=o~name~left(at-1); short=o~name~substr(at+2)
  s=.CilTypeNames~split(.CilTypeNames~bare(parent))
  if s\==.nil then if p~classes[s[1]]\==.nil then do
    name=.CilTypeNames~bare(.CilTypeNames~put(parent,ofClass,ofMethod))
    self~ensure(name)
    c=p~classes[name]
    if c==.nil then return token
    signature=short"("o~paramTypes~toString("L",",")")"; found=.nil; near=.nil; hits=0
    do m over c~template~methods
      if (m~generic>0)\=(types\==.nil) then iterate
      if m~shortSignature==signature then found=m
      parse value m~shortSignature with its "("
      if its==short & m~argTypes~items-m~hasThis=o~paramTypes~items then do; near=m; hits=hits+1; end
    end
    if found==.nil & hits=1 then found=near        /* an enum of the base library is written in two ways */
    if found==.nil then call fault "NOT_MODELLED","the method" o~signature", which" s[1] "does not have"
    if types\==.nil then return self~method(found,c,types)
    return c~ofTemplate[found~token]
  end
  name=.CilTypeNames~put(o~name,ofClass,ofMethod)
  if types==.nil & name==o~name then return token
  key=name"|"token; if types\==.nil then key=key"|"types~toString("L",",")
  if made[key]\==.nil then return made[key]
  self~ensure(.CilTypeNames~put(parent,ofClass,ofMethod))
  new=.CilOutsideMethod~new(name,o~instance,o~returnType,o~paramTypes,name)
  if types\==.nil then do; new~methodTypes=types; do t over types; self~ensure(t); end; end
  new~token=self~token("o"); p~outsideMethods[new~token]=new
  made[key]=new
  return new
::method special                           /* a MethodSpec -> the same */
  expose p specs
  use arg token,ofClass=.nil,ofMethod=.nil
  types=.array~new
  do t over specs[token][2]; t=.CilTypeNames~put(t,ofClass,ofMethod); self~ensure(t); types~append(t); end
  base=specs[token][1]
  if base%16777216=6 then do
    m=p~methods[base]; c=.nil
    if m~owner\=="" then c=p~classes[m~owner]
    return self~method(m,c,types)
  end
  return self~member(base,ofClass,ofMethod,types)
::method field                             /* a MemberRef of a field of a generic class of the program -> the CilField, or .nil */
  expose p
  use arg token,ofClass,ofMethod=.nil
  text=p~fields[token]; at=text~lastPos("::")
  s=.CilTypeNames~split(.CilTypeNames~bare(text~left(at-1)))
  if s==.nil then return .nil
  if p~classes[s[1]]==.nil then return .nil
  name=.CilTypeNames~bare(.CilTypeNames~put(text~left(at-1),ofClass,ofMethod))
  self~ensure(name)
  do f over p~classes[name]~fields; if f~name==text~substr(at+2) then return f; end
  return .nil
::method standsFor
  expose p specs made
  use arg token,ofClass=.nil,ofMethod=.nil
  table=token%16777216
  select
    when table=43 then return self~numberOf(self~special(token,ofClass,ofMethod))
    when table=27 then do
      type=.CilTypeNames~put(p~types[token],ofClass,ofMethod)
      if type==p~types[token] then return token
      named=.CilTypeNames~put(p~declaredTypes[token],ofClass,ofMethod)
      if made["T|"named]\==.nil then return made["T|"named]
      self~ensure(type)
      new=self~token("t")
      p~types[new]=type; p~declaredTypes[new]=named
      made["T|"named]=new
      return new
    end
    when table=10 & p~fields[token]\==.nil then do
      f=self~field(token,ofClass,ofMethod)
      if f\==.nil then return f~token
      name=.CilTypeNames~put(p~fields[token],ofClass,ofMethod)
      if name==p~fields[token] then return token
      if made["F|"name]\==.nil then return made["F|"name]
      new=self~token("f"); p~fields[new]=name; made["F|"name]=new
      return new
    end
    when table=10 then return self~numberOf(self~member(token,ofClass,ofMethod))
    otherwise return token
  end
::method numberOf
  use arg x
  if x~isA(.String) then return x
  return x~token
/* The instructions of a copy: the same, with the tokens that differ put in.  Partition III: what follows each opcode.
   It is done when the method is entered for the first time, as the runtime compiles it then: what the method names in
   turn is made then too, and a program whose types would have no end has as many as it uses. */
::method body
  expose p
  use arg new
  m=new~template; job=new~job; new~job=.nil
  do s over p~segments; if s~base=m~address then leave; end
  code=s~data~left(m~codeSize); out=.mutableBuffer~new(code)
  at=1
  do while at<=m~codeSize
    op=c2d(code~substr(at,1)); token=.false; n=0
    if op=254 then do                          /* FE: two bytes */
      at=at+1; op=c2d(code~substr(at,1))
      select
        when op=6 | op=7 | op=21 | op=22 | op=28 then do; n=4; token=.true; end
        when op>=9 & op<=14 then n=2
        when op=18 | op=25 then n=1
        otherwise nop
      end
    end
    else select
      when wordpos(op,"39 40 111 112 113 115 116 117 121 123 124 125 126 127 128 129 140 141 143 163 164 165 194 198 208")>0 then do; n=4; token=.true; end
      when op>=14 & op<=19 | op=31 | op>=43 & op<=55 | op=222 then n=1
      when op=32 | op=34 | op=41 | op=114 | op>=56 & op<=68 | op=221 then n=4
      when op=33 | op=35 then n=8
      when op=69 then n=4+4*c2d(code~substr(at+1,4)~reverse)      /* switch */
      otherwise nop
    end
    if token then do
      old=c2d(code~substr(at+1,4)~reverse)
      is=self~standsFor(old,job[1],job[2])
      if is\=old then out~replaceAt(d2c(is,4)~reverse,at+1,4)
    end
    at=at+1+n
  end
  new~code=out~string

/* ---- II.22.27 MethodImpl: a method that implements a method of an interface under another name ---- */
::method implements
  expose p impls
  use arg c
  from=c~name; if c~template\==.nil then from=c~template~name
  if impls[from]==.nil then return
  do pair over impls[from]
    m=p~methods[pair[1]]
    if m~generic>0 then iterate                /* made when it is called: overridesOf */
    if c~template\==.nil then m=c~ofTemplate[pair[1]]
    if m==.nil then iterate
    d=p~methods[pair[2]]
    if d==.nil then do
      d=self~member(pair[2],c~types,.nil)
      if d~isA(.String) then d=p~outsideMethods[pair[2]]
    end
    if d~isA(.CilMethod) then key=d~owner"::"d~shortSignature
    else do; a=p~asked(d); key=a[1]"::"a[2]; end
    c~overrides[key]=m
  end
