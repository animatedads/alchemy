/* Restricted source-level receiver-flow projection. All evidence is
 * syntactic, not a runtime trace. Unknown expressions are not guessed.
 * Flow-insensitive fields describe a possible construction path; local
 * variables carry the most recent simple assignment in a method. */
::class CaFlowScan public
::method init
  expose facts count classes
  facts=.array~new; count=0; classes=.table~new
::method scan
  expose facts classes
  use strict arg snap
  byFile=.table~new; byUse=.table~new
  do file over snap~files
    if file~path~lower~right(4)==".cls" | file~path~lower~right(4)==".rex" then byFile[file~path]=.SSCUtil~codeLines(file~content~makeArray("0a"x))
  end
  do cs over snap~classes
    cl=cs~className~upper
    p=wordpos("SUBCLASS",cs~directiveContract~upper)
    if p>0 then classes[cl]=word(cs~directiveContract~upper,p+1)
  end
  do u over snap~uses
    if u~useKind\=="DYNAMIC_MESSAGE" & u~useKind\=="SELF_MESSAGE" & u~useKind\=="SUPER_MESSAGE" then iterate
    key=u~path||"|"||u~line
    if \byUse~hasIndex(key) then byUse[key]=.array~new
    byUse[key]~append(u)
  end
  do m over snap~methods
    if m~scope\=="INSTANCE" then iterate
    lines=byFile[m~path]
    if lines==.nil then iterate
    self~methodFacts(m,lines,byUse)
  end
  return facts
::method methodFacts private
  expose classes
  use strict arg m,lines,byUse
  cl=m~className~upper; mn=m~methodName~upper
  if cl=="PACKAGE" then return
  env=.table~new; fields=.set~new
  path=m~path; prefix=m~displaySelector||":"||m~lineStart
  selfNode=self~fresh(prefix)
  self~fact("T",selfNode,cl,path,m~lineStart)
  env["SELF"]=selfNode
  do ln=m~lineStart+1 to min(m~lineEnd,lines~items)
    line=self~mask(lines[ln])~strip~upper
    if line=="" then iterate
    if line~left(2)=="::" then leave
    /* Only physical simple statements; no attempt at a complete CFG. */
    if word(line,1)=="EXPOSE" then do
      do i=2 to words(line)
        v=word(line,i)
        if self~nameOK(v) then fields~put(v)
      end
      iterate
    end
    if line~left(15)=="USE STRICT ARG " | line~left(8)=="USE ARG " then do
      if line~left(15)=="USE STRICT ARG " then args=line~substr(16)
      else args=line~substr(9)
      parts=self~arguments(args)
      if parts==.nil then iterate
      do i=1 to parts~items
        v=word(translate(parts[i]," ","="),1)
        if \self~nameOK(v) then iterate
        param="PARAM:"||cl||":"||mn||":"||i
        if fields~hasIndex(v) then self~fact("E","FIELD:"||cl||":"||v,param,path,ln)
        else env[v]=param
      end
      iterate
    end
    /* Uses have exact SSC consumer, file and line. The quoted/comment
       characters are masked; no word inside a string becomes proof. */
    us=byUse[path||"|"||ln]
    if us\==.nil then do u over us
      if u~consumer~upper\==m~displaySelector~upper then iterate
      detail=u~detail
      parse var detail . "=" recv
      recv=recv~upper
      if \self~nameOK(recv) then iterate
      msg=u~message~upper
      if u~useKind=="SUPER_MESSAGE" then do
        if recv\=="SELF" then iterate
        msg||=":SUPER"
      end
      if \self~hasSend(line,recv,msg) then iterate
      node=self~receiver(cl,recv,env,fields)
      if node=="" then iterate
      self~sendFact(m,u,node)
    end
    statement=line
    conditional=.false
    if word(statement,1)=="IF" then do
      k=wordpos("THEN",statement)
      if k=0 then iterate
      statement=subword(statement,k+1); conditional=.true
    end
    else if word(statement,1)=="ELSE" then do
      statement=subword(statement,2); conditional=.true
    end
    if statement=="" then iterate
    if word(statement,1)=="RETURN" then do
      node=self~expression(subword(statement,2),cl,mn,env,fields,path,ln,prefix)
      if node\=="" then self~fact("E","RETURN:"||cl||":"||mn,node,path,ln)
      iterate
    end
    eq=pos("=",statement)
    if eq>0 then do
      v=statement~left(eq-1)~strip
      if self~nameOK(v) then do
        node=self~expression(statement~substr(eq+1)~strip,cl,mn,env,fields,path,ln,prefix)
        if fields~hasIndex(v) then do
          if node\=="" then self~fact("E","FIELD:"||cl||":"||v,node,path,ln)
        end
        else do
          if conditional & env~hasIndex(v) & env[v]\=="" & node\=="" then do
            joined=self~fresh(prefix)
            self~fact("E",joined,env[v],path,ln)
            self~fact("E",joined,node,path,ln)
            node=joined
          end
          env[v]=node
        end
        iterate
      end
    end
    /* Self calls used to pass a typed value into a private setter. */
    if statement~left(5)=="SELF~" then ignored=self~expression(statement,cl,mn,env,fields,path,ln,prefix)
  end
::method sendFact private
  expose facts
  use strict arg m,u,node
  kind="V"
  if u~useKind=="SUPER_MESSAGE" then kind="W"
  facts~append(.array~of(kind,m~displaySelector,u~message,node,u~path,u~line))
::method hasSend private
  use strict arg line,recv,msg
  needle=recv||"~"||msg
  p=pos(needle,line)
  do while p>0
    before=""; after=""
    if p>1 then before=line~substr(p-1,1)
    if p+needle~length<=line~length then after=line~substr(p+needle~length,1)
    if \self~nameOK(before) & \self~nameOK(after) & before\=="." & after\=="=" then return .true
    p=pos(needle,line,p+1)
  end
  return .false
::method expression private
  expose classes
  use strict arg expr,cl,mn,env,fields,path,ln,prefix
  expr=expr~strip
  if self~nameOK(expr) then return self~receiver(cl,expr,env,fields)
  p=pos("~",expr)
  if p=0 then return ""
  recv=expr~left(p-1)~strip; rest=expr~substr(p+1)
  q=pos("(",rest)
  argText=""
  if q>0 then do
    message=rest~left(q-1)~strip
    if rest~right(1)\==")" then return ""
    argText=rest~substr(q+1,rest~length-q-1)
    args=self~arguments(argText)
    if args==.nil then return ""
  end
  else do
    message=rest~strip
    args=.array~new
  end
  if message=="INIT:SUPER" & recv=="SELF" then do
    parent=classes[cl]
    if parent==.nil then return ""
    do i=1 to args~items
      node=self~expression(args[i],cl,mn,env,fields,path,ln,prefix)
      if node\=="" then self~fact("E","PARAM:"||parent||":INIT:"||i,node,path,ln)
    end
    return ""
  end
  if \self~nameOK(message) then return ""
  if recv~left(1)=="." & message=="NEW" & self~nameOK(recv~substr(2)) then do
    typ=recv~substr(2); resultNode=self~fresh(prefix)
    self~fact("T",resultNode,typ,path,ln)
    do i=1 to args~items
      node=self~expression(args[i],cl,mn,env,fields,path,ln,prefix)
      if node\=="" then self~fact("E","PARAM:"||typ||":INIT:"||i,node,path,ln)
    end
    return resultNode
  end
  if \self~nameOK(recv) then return ""
  obj=self~receiver(cl,recv,env,fields)
  if obj=="" then return ""
  resultNode=self~fresh(prefix)
  self~fact("K",resultNode,obj||"|"||message,path,ln)
  if recv=="SELF" then do i=1 to args~items
    node=self~expression(args[i],cl,mn,env,fields,path,ln,prefix)
    if node\=="" then self~fact("E","PARAM:"||cl||":"||message||":"||i,node,path,ln)
  end
  return resultNode
::method receiver private
  use strict arg cl,v,env,fields
  if fields~hasIndex(v) then return "FIELD:"||cl||":"||v
  if env~hasIndex(v) then return env[v]
  return ""
::method fresh private
  expose count
  use strict arg prefix
  count+=1
  return "LOCAL:"||prefix||":"||count
::method fact private
  expose facts
  use strict arg kind,dest,source,path,ln
  facts~append(.array~of(kind,dest,source,path,ln))
::method nameOK private
  use strict arg s
  if s=="" then return .false
  return verify(s,"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")==0 & verify(s~left(1),"ABCDEFGHIJKLMNOPQRSTUVWXYZ_")==0
::method arguments private
  use strict arg raw
  out=.array~new; token=""; depth=0; square=0
  if raw~strip=="" then return out
  do i=1 to raw~length
    ch=raw~substr(i,1)
    select
      when ch=="(" then depth+=1
      when ch==")" then depth-=1
      when ch=="[" then square+=1
      when ch=="]" then square-=1
      otherwise nop
    end
    if depth<0 | square<0 then return .nil
    if ch=="," & depth==0 & square==0 then do
      out~append(token~strip); token=""
    end
    else token||=ch
  end
  if depth\==0 | square\==0 then return .nil
  out~append(token~strip)
  return out
::method mask private
  use strict arg s
  out=""; quote=""; i=1
  do while i<=s~length
    ch=s~substr(i,1)
    if quote\=="" then do
      out||="?"
      if ch==quote then do
        if i<s~length then do
          if s~substr(i+1,1)==quote then do
            out||="?"; i+=2; iterate
          end
        end
        quote=""
      end
    end
    else if ch=="'" | ch=='"' then do
      quote=ch; out||="?"
    end
    else out||=ch
    i+=1
  end
  return out

/* Lazy, bounded reverse resolution; proof locators are captured at each
 * edge. A source-supported path is not a claim of exclusive runtime type. */
::class CaFlowGraph public
::method init
  expose edges sites
  edges=.table~new; sites=.table~new
::method add
  expose edges sites
  use strict arg h,r
  key=r[2]; table=edges
  if r[1]=="V" | r[1]=="W" then do
    key=h[4]~upper||"|"||r[2]~upper||"|"||r[3]~upper||"|"||r[5]||"|"||r[6]
    table=sites
  end
  if \table~hasIndex(key) then table[key]=.array~new
  table[key]~append(.array~of(h,r))
::method proof
  expose sites
  use strict arg component,consumer,message,path,ln,className,aliases,parents
  key=component~upper||"|"||consumer~upper||"|"||message~upper||"|"||path||"|"||ln
  calls=sites[key]
  if calls==.nil then return ""
  wanted=className~upper
  do site over calls
    if site[2][1]\=="V" then iterate
    budget=.array~of(4000)
    types=self~resolve(site[2][4],aliases,parents,.set~new,0,budget)
    if budget[1]<=0 then iterate
    if types~items\==1 then iterate
    typeNames=types~allIndexes; typ=typeNames[1]
    if self~methodOwner(typ,message~upper,aliases,parents)\==wanted then iterate
    return types[typ]
  end
  return ""
::method superProof
  expose sites
  use strict arg component,consumer,message,path,ln,className,aliases,parents
  key=component~upper||"|"||consumer~upper||"|"||message~upper||"|"||path||"|"||ln
  calls=sites[key]
  if calls==.nil then return ""
  callers=aliases[consumer~upper]
  if callers==.nil then return ""
  if callers~items\==1 then return ""
  origin=callers[1]; r=origin[2]
  if origin[1][4]~upper\==component~upper | r[5]\=="INSTANCE" | r[6]\=="METHOD" then return ""
  cl=r[4]~upper
  entries=aliases[cl]
  if entries==.nil then return ""
  decl=.nil; ct=0
  do e over entries
    if e[2][6]=="CLASS" then do
      ct+=1; decl=e
    end
  end
  if ct\==1 then return ""
  pp=parents[cl]
  if pp==.nil then return ""
  if pp~items\==1 then return ""
  if self~methodOwner(pp[1],message~upper,aliases,parents)\==className~upper then return ""
  do site over calls
    if site[2][1]\=="W" then iterate
    h=decl[1]; c=decl[2]
    return "EXPLICIT_SUPER "||cl||" -> "||pp[1]||" -> "||className~upper||"; "||h[4]||"@"||h[7]||":"||c[10]||":"||c[11]
  end
  return ""
::method methodOwner private
  use strict arg typ,msg,aliases,parents
  seen=.set~new
  do while typ\==""
    if seen~hasIndex(typ) | seen~items>12 then return ""
    seen~put(typ)
    cls=aliases[typ]
    if cls==.nil then return ""
    ct=0
    do c over cls
      if c[2][6]=="CLASS" then ct+=1
    end
    if ct\==1 then return ""
    matches=aliases[typ||"."||msg]
    ct=0
    if matches\==.nil then do m over matches
      if m[2][5]=="INSTANCE" & m[2][6]=="METHOD" then ct+=1
    end
    if ct=1 then return typ
    if ct>1 then return ""
    pp=parents[typ]
    if pp==.nil then return ""
    if pp~items\==1 then return ""
    typ=pp[1]
  end
  return ""
::method resolve private
  expose edges
  use strict arg node,aliases,parents,seen,depth,budget
  resultTypes=.table~new
  budget[1]-=1
  if budget[1]<=0 then return resultTypes
  if depth>=18 | seen~hasIndex(node) then return resultTypes
  parse var node nodeKind ":" ownerClass ":" .
  if nodeKind=="FIELD" | nodeKind=="PARAM" | nodeKind=="RETURN" then do
    cls=aliases[ownerClass]
    if cls==.nil then return resultTypes
    ct=0
    do c over cls
      if c[2][6]=="CLASS" then ct+=1
    end
    if ct\==1 then return resultTypes
  end
  seen~put(node)
  entries=edges[node]
  if entries\==.nil then do entry over entries
    h=entry[1]; r=entry[2]
    loc=h[4]||"@"||h[7]||":"||r[4]||":"||r[5]
    select
      when r[1]=="T" then resultTypes[r[3]]=loc
      when r[1]=="E" then do
        sub=self~resolve(r[3],aliases,parents,seen,depth+1,budget)
        self~mergeTypes(resultTypes,sub,loc)
      end
      when r[1]=="K" then do
        expressionSpec=r[3]
        parse var expressionSpec obj "|" msg
        ts=self~resolve(obj,aliases,parents,seen,depth+1,budget)
        do typ over ts~allIndexes
          owner=self~methodOwner(typ,msg,aliases,parents)
          if owner=="" then iterate
          sub=self~resolve("RETURN:"||owner||":"||msg,aliases,parents,seen,depth+1,budget)
          self~mergeTypes(resultTypes,sub,loc||" <- "||ts[typ])
        end
      end
      otherwise nop
    end
  end
  seen~remove(node)
  return resultTypes
::method mergeTypes private
  use strict arg dest,src,loc
  do typ over src~allIndexes
    if dest~hasIndex(typ) then iterate
    dest[typ]=loc||" <- "||src[typ]
  end

::requires "SemanticSourceControl.cls"
