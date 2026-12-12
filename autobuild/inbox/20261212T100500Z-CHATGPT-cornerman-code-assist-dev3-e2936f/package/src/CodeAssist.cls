/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Read-only semantic graph projection. SSC remains source authority.
 * No repository mutation, source acceptance, network traffic or LLM calls.
 */
::class CaSlamRegistry public
::method supports class
  use strict arg language
  return language=="oorexx"
::method scan class
  use strict arg root,component,lineage,level,sourceId,language="oorexx"
  if \self~supports(language) then return .nil
  /* No SemanticRepository instance: observation only. In production obtain
   * authorised accepted snapshots via SSC service, not ambient paths. */
  snapshot=.OoRexxSourceAnalyzer~new~analyzeTree(root,component,lineage,level,"Code-Assist read-only scan")
  return .CaShard~fromSnapshot(snapshot,sourceId,"OBSERVED")

::class CaShard public
::constant SCHEMA "cornerman.code-assist.shard/3"
::constant ANALYZER "ssc/0.2.3+ooRexxSLAM/3"
::method header
  expose header
  return header~copy
::method rows
  expose rows
  return self~copyRows(rows)
::method copyRows private
  use strict arg sourceRows
  out=.array~new
  do row over sourceRows
    out~append(self~copyValues(row))
  end
  return out
::method copyValues private
  use strict arg values
  if values~class\==.Array then raise syntax 88.900 array("SHARD_ARRAY_REQUIRED")
  return values~copy
::method init
  expose header rows
  use strict arg inputHeader,inputRows
  header=self~copyValues(inputHeader)
  rows=self~copyRows(inputRows)
  if header~items<>8 | header[1]\=="H" | header[2]\==self~SCHEMA | header[3]\==self~ANALYZER then raise syntax 88.900 array("SHARD_HEADER")
  if header[4]=="" | header[5]=="" | header[6]=="" | header[7]=="" then raise syntax 88.900 array("SHARD_IDENTITY")
  if header[8]\=="OBSERVED" then raise syntax 88.900 array("SHARD_AUTHORITY_KIND")
  do row over rows
    select
      when row[1]=="F" then n=3
      when row[1]=="S" then n=13
      when row[1]=="U" then n=8
      when row[1]=="R" then n=6
      when row[1]=="D" then n=6
      when row[1]=="I" then n=4
      when row[1]=="P" then n=4
      when row[1]=="T" | row[1]=="E" | row[1]=="K" then n=5
      when row[1]=="V" | row[1]=="W" then n=6
      otherwise raise syntax 88.900 array("SHARD_ROW_TYPE")
    end
    if row~items<>n then raise syntax 88.900 array("SHARD_ROW_WIDTH")
  end
::method fromSnapshot class
  use strict arg snap,sourceId,authority="OBSERVED"
  rows=.array~new
  do f over snap~files
    rows~append(.array~of("F",f~path,f~blobHash))
  end
  do c over snap~classes
    rows~append(.array~of("S",c~qualifiedName,c~className,c~className,"CLASS","CLASS",c~entityId,c~contractHash,"",c~path,c~line,c~line,""))
    /* Only language-parser-provided declaration contract, no body. */
    directive=c~directiveContract
    do token over .array~of("SUBCLASS","INHERIT")
      posn=wordpos(token,directive~upper)
      if posn>0 & posn<words(directive) then rows~append(.array~of("I",c~className,word(directive,posn+1),token))
    end
  end
  do m over snap~methods
    rows~append(.array~of("S",m~displaySelector,m~methodName,m~className,m~scope,"METHOD",m~entityId,m~contractHash,m~bodyHash,m~path,m~lineStart,m~lineEnd,m~visibility))
  end
  do a over snap~attributes
    rows~append(.array~of("S",a~identityKey,a~attributeName,a~className,a~scope,"ATTRIBUTE",a~entityId,a~contractHash,a~getterBodyHash||":"||a~setterBodyHash,a~path,a~line,a~line,a~visibility))
  end
  do c over snap~constants
    rows~append(.array~of("S",c~identityKey,c~constantName,c~className,"CLASS","CONSTANT",c~entityId,c~valueHash,"",c~path,c~line,c~line,""))
  end
  do u over snap~uses
    rows~append(.array~of("U",u~consumer,u~message,u~targetClass,u~targetScope,u~useKind,u~path,u~line))
  end
  do r over snap~requirements
    rows~append(.array~of("R",r~consumer,r~target,r~minimumLevel,r~path,r~line))
  end
  do d over snap~dataDependencies
    rows~append(.array~of("D",d~consumer,d~target,d~mode,d~path,d~line))
  end
  do p over snap~packages
    rows~append(.array~of("P",p~qualifiedName,p~path,p~line))
  end
  do fact over .CaFlowScan~new~scan(snap)
    rows~append(fact)
  end
  return self~new(.array~of("H",self~SCHEMA,self~ANALYZER,snap~component,snap~lineage,snap~sourceLevel,sourceId,authority),rows)
::method reusable
  expose header
  use strict arg component,lineage,level,sourceId
  return header[4]==component & header[5]==lineage & header[6]==level & header[7]==sourceId & header[3]==self~ANALYZER
::method save
  expose header rows
  use strict arg path
  /* Write only a trusted fresh staging destination, not a remote path.
   * Caller seals, fsyncs and publishes atomically in production. */
  s=.stream~new(path)
  s~open("WRITE REPLACE")
  s~lineout(self~encodeRow(header))
  do row over rows
    s~lineout(self~encodeRow(row))
  end
  s~lineout("END|"||rows~items)
  s~close
::method load class
  use strict arg path
  s=.stream~new(path)
  if s~open("READ")\=="READY:" then raise syntax 88.900 array("SHARD_OPEN")
  header=self~decodeRow(s~linein)
  rows=.array~new; ended=.false
  do while s~lines>0
    line=s~linein
    if line~left(4)=="END|" then do
      if line\=="END|"||rows~items | s~lines>0 then raise syntax 88.900 array("SHARD_END")
      ended=.true; leave
    end
    rows~append(self~decodeRow(line))
  end
  s~close
  if \ended then raise syntax 88.900 array("SHARD_TRUNCATED")
  return self~new(header,rows)
::method asText
  expose header rows
  out=.MutableBuffer~new
  out~append(self~encodeRow(header)||"0a"x)
  do row over rows
    out~append(self~encodeRow(row)||"0a"x)
  end
  out~append("END|"||rows~items||"0a"x)
  return out~string
::method fromText class
  use strict arg raw
  if raw~class\==.String then raise syntax 88.900 array("SHARD_TEXT_REQUIRED")
  lines=raw~makeArray("0a"x)
  if lines~items<2 then raise syntax 88.900 array("SHARD_TRUNCATED")
  header=self~decodeRow(lines[1]); rows=.array~new; ended=.false
  do i=2 to lines~items
    line=lines[i]
    if line~left(4)=="END|" then do
      if line\==("END|"||rows~items) then raise syntax 88.900 array("SHARD_END")
      if i<lines~items then do
        if i+1\==lines~items | lines[i+1]\=="" then raise syntax 88.900 array("SHARD_END")
      end
      ended=.true; leave
    end
    rows~append(self~decodeRow(line))
  end
  if \ended then raise syntax 88.900 array("SHARD_TRUNCATED")
  return self~new(header,rows)
::method encodeRow
  use strict arg row
  out=.array~new
  do v over row
    out~append(.SSCUtil~encode(v))
  end
  return .SSCUtil~join(out,"|")
::method decodeRow class
  use strict arg line
  out=.array~new
  rest=line
  do forever
    p=rest~pos("|")
    if p=0 then do
      out~append(.SSCUtil~decode(rest)); leave
    end
    out~append(.SSCUtil~decode(rest~left(p-1)))
    rest=rest~substr(p+1)
  end
  return out

::class CaGraph public
::method init
  expose active symbols uses aliases byMessage byConsumer requirements data parents files packages flow
  active=.table~new; symbols=.array~new; uses=.array~new; aliases=.table~new; byMessage=.table~new
  requirements=.array~new; data=.array~new; parents=.table~new; files=.table~new; byConsumer=.table~new; packages=.array~new; flow=.CaFlowGraph~new
::method attach
  expose active symbols uses aliases byMessage byConsumer requirements data parents files packages flow
  use strict arg shard
  if shard~class\==.CaShard then return "SHARD_TYPE"
  h=shard~header; component=h[4]
  if h[8]\=="OBSERVED" then return "SHARD_AUTHORITY_KIND"
  if active~hasIndex(component~upper) then return "ACTIVE_COMPONENT_CONFLICT"
  active[component~upper]=h~copy
  do row over shard~rows
    e=.array~of(h,row)
    select
      when row[1]=="F" then files[component~upper||"|"||row[2]]=row[3]
      when row[1]=="S" then do
        symbols~append(e)
        keys=.set~of(row[2]~upper,row[3]~upper,(row[4]||"."||row[3])~upper,row[7]~upper)
        do key over keys
          self~insert(aliases,key,e)
        end
      end
      when row[1]=="U" then do
        uses~append(e)
        self~insert(byMessage,row[3]~upper,e)
        self~insert(byConsumer,row[2]~upper,e)
      end
      when row[1]=="R" then requirements~append(e)
      when row[1]=="D" then data~append(e)
      when row[1]=="I" then self~insert(parents,row[2]~upper,row[3]~upper)
      when row[1]=="P" then packages~append(e)
      when row[1]=="T" | row[1]=="E" | row[1]=="K" | row[1]=="V" | row[1]=="W" then flow~add(h,row)
      otherwise nop
    end
  end
  return "OK"
::method insert private
  use strict arg table,key,value
  if \table~hasIndex(key) then table[key]=.array~new
  table[key]~append(value)
::method lookup
  expose aliases
  use strict arg selector,limit=20
  if \self~limitOK(limit) then return .nil
  matches=aliases[selector~upper]
  if matches==.nil then matches=.array~new
  out=.directory~new; out~TOTAL=matches~items; out~ROWS=.array~new
  if matches~items=0 then out~STATUS="NOT_FOUND"
  else if matches~items=1 then out~STATUS="FOUND"
  else out~STATUS="AMBIGUOUS"
  do i=1 to min(limit,matches~items)
    out~ROWS~append(self~locator(matches[i]))
  end
  out~TRUNCATED=(out~TOTAL>out~ROWS~items)
  return out
::method locator private
  expose files
  use strict arg e
  h=e[1]; r=e[2]; out=.directory~new
  out~COMPONENT=h[4]; out~LINEAGE=h[5]; out~SOURCE_LEVEL=h[6]; out~SOURCE_ID=h[7]; out~AUTHORITY=h[8]
  out~SELECTOR=r[2]; out~SYMBOL_KIND=r[6]; out~SCOPE=r[5]; out~ENTITY_ID=r[7]
  out~CONTRACT_HASH=r[8]; out~BODY_HASH=r[9]; out~PATH=r[10]; out~START_LINE=r[11]; out~END_LINE=r[12]; out~FILE_HASH=files[h[4]~upper||"|"||r[10]]
  out~VISIBILITY=r[13]
  return out
::method impact
  expose aliases byMessage requirements data files flow parents
  use strict arg selector,limit=30,depth=2
  if \self~limitOK(limit) | \datatype(depth,"W") | depth<1 | depth>5 then return .nil
  out=.directory~new; out~ROWS=.array~new; out~TOTAL=0; out~UNRESOLVED=0; out~PROVEN=0; out~TRUNCATED=.false; out~SAFE_TO_CHANGE=.false
  out~COVERAGE="INDEXED_ACTIVE_OOREXX_ONLY; DYNAMIC DISPATCH AND UNINDEXED LANGUAGE REVIEW"
  out~DEPTH_LIMIT=depth; out~TOTAL_EXACT=.true
  buckets=.array~of(.array~new,.array~new,.array~new,.array~new,.array~new,.array~new)
  match=aliases[selector~upper]
  if match==.nil then do
    out~STATUS="NOT_FOUND"; return out
  end
  if match~items<>1 then do
    out~STATUS="AMBIGUOUS"; return out
  end
  target=match[1]; out~TARGET=self~locator(target)
  if target[2][6]\=="METHOD" then do
    out~STATUS="SSC_REVIEW_REQUIRED"; return out
  end
  out~STATUS="REVIEW_REQUIRED"
  queue=.queue~new; queue~queue(.array~of(target,1,"")); seen=.set~new; seenEdges=.set~new; visited=0
  do while queue~items>0
    item=queue~pull; e=item[1]; d=item[2]; via=item[3]; h=e[1]; r=e[2]
    key=h[4]~upper||"|"||r[2]~upper||"|"||r[10]||"|"||r[11]
    if seen~hasIndex(key) then iterate
    seen~put(key); visited+=1
    if visited>1000 then do
      out~TRUNCATED=.true; out~TOTAL_EXACT=.false; leave
    end
    us=byMessage[r[3]~upper]
    if us\==.nil then do u over us
      ev=self~matchUse(e,u)
      if ev=="" then iterate
      uh=u[1]; ur=u[2]
      proofPath=""
      if r[5]=="INSTANCE" & (ev=="DYNAMIC_CANDIDATE" | ev=="INHERITED_CANDIDATE") then do
        proofPath=flow~proof(uh[4],ur[2],ur[3],ur[7],ur[8],r[4],aliases,parents)
        if proofPath\=="" then ev="PROVEN_SOURCE_PATH"
      end
      if r[5]=="INSTANCE" & ev=="SUPER_UNRESOLVED" then do
        proofPath=flow~superProof(uh[4],ur[2],ur[3],ur[7],ur[8],r[4],aliases,parents)
        if proofPath\=="" then ev="PROVEN_SOURCE_PATH"
      end
      edgeKey=key||"|"||uh[4]||"|"||ur[7]||"|"||ur[8]||"|"||ur[2]||"|"||ev
      if seenEdges~hasIndex(edgeKey) then iterate
      seenEdges~put(edgeKey)
      out~TOTAL+=1
      if ev=="DYNAMIC_CANDIDATE" | ev=="SUPER_UNRESOLVED" | ev=="AMBIGUOUS_STATIC" | ev=="INHERITED_CANDIDATE" then out~UNRESOLVED+=1
      select
        when ev=="PROVEN_SOURCE_PATH" then rank=1
        when ev=="STATIC_CANDIDATE" then rank=3
        when ev=="INHERITED_CANDIDATE" | ev=="AMBIGUOUS_STATIC" then rank=4
        when ev=="SUPER_UNRESOLVED" then rank=5
        otherwise rank=6
      end
      if ev=="PROVEN_SOURCE_PATH" then out~PROVEN+=1
      if buckets[rank]~items<limit then do
        hit=self~finding(u,ev,d,r[2],ur[7],ur[8],ur[2])
        if proofPath\=="" then hit~PROOF=proofPath
        if d>1 then hit~VIA=via
        buckets[rank]~append(hit)
      end
      /* Traverse only statically supported candidates; no speculative chain
       * through unknown dynamic receivers. Each link remains advisory. */
      if d<depth & (ev=="STATIC_CANDIDATE" | ev=="PROVEN_SOURCE_PATH") then do
        owner=aliases[ur[2]~upper]
        if owner\==.nil then do
          if owner~items=1 & owner[1][2][6]=="METHOD" then do
            chain=r[2]
            if via\=="" then chain||=" <- "||via
            queue~queue(.array~of(owner[1],d+1,chain))
          end
        end
      end
    end
    if d=1 then do req over requirements
      rr=req[2]; tgt=rr[3]~upper; targetName=r[2]~upper
      if tgt==h[4]~upper | tgt==targetName | targetName~left(tgt~length+1)==tgt||"." then do
        out~TOTAL+=1
        if buckets[2]~items<limit then buckets[2]~append(self~finding(req,"DECLARED_AT_LEAST:"||rr[4],d,r[2],rr[5],rr[6],rr[2]))
      end
    end
  end
  do bucket over buckets
    do finding over bucket
      if out~ROWS~items=limit then leave
      out~ROWS~append(finding)
    end
  end
  if out~TOTAL>out~ROWS~items then out~TRUNCATED=.true
  return out
::method finding private
  expose files
  use strict arg e,evidence,depth,target,path,line,consumer
  h=e[1]; out=.directory~new
  out~EVIDENCE=evidence; out~DEPTH=depth; out~TARGET=target; out~CONSUMER=consumer
  out~COMPONENT=h[4]; out~LINEAGE=h[5]; out~SOURCE_LEVEL=h[6]; out~SOURCE_ID=h[7]; out~AUTHORITY=h[8]
  out~PATH=path; out~LINE=line; out~FILE_HASH=files[h[4]~upper||"|"||path]
  return out
::method matchUse private
  expose aliases
  use strict arg target,u
  h=target[1]; r=target[2]; uh=u[1]; ur=u[2]; k=ur[6]; cls=r[4]~upper
  if k=="DYNAMIC_MESSAGE" then return "DYNAMIC_CANDIDATE"
  if k=="SUPER_MESSAGE" then return "SUPER_UNRESOLVED"
  if k=="SELF_MESSAGE" & uh[4]~upper\==h[4]~upper then return ""
  if ur[5]\==r[5] & ur[5]\=="UNKNOWN" then return ""
  if ur[4]~upper\==cls then do
    if self~inherits(ur[4]~upper,cls) then return "INHERITED_CANDIDATE"
    return ""
  end
  if k=="CONSTRUCTOR" | k=="LITERAL_CLASS_MESSAGE" | k=="SELF_MESSAGE" then do
    candidates=aliases[(r[4]||"."||r[3])~upper]; ct=0
    do c over candidates
      if c[2][5]\==r[5] | c[2][6]\=="METHOD" then iterate
      if k=="SELF_MESSAGE" & c[1][4]~upper\==h[4]~upper then iterate
      ct+=1
    end
    if ct=1 then return "STATIC_CANDIDATE"
    return "AMBIGUOUS_STATIC"
  end
  return "DYNAMIC_CANDIDATE"
::method inherits private
  expose parents
  use strict arg start,wanted
  q=.queue~new; q~queue(start); seen=.set~new
  do while q~items>0
    k=q~pull
    if seen~hasIndex(k) then iterate
    seen~put(k)
    if k==wanted then return .true
    if seen~items>128 then leave
    p=parents[k]
    if p\==.nil then do parent over p
      q~queue(parent)
    end
  end
  return .false
::method stats
  expose active symbols uses requirements data files
  o=.directory~new
  o~COMPONENTS=active~items; o~SYMBOLS=symbols~items; o~USES=uses~items; o~REQUIREMENTS=requirements~items; o~DATA=data~items; o~FILES=files~items
  return o
::method dependencies
  expose requirements data
  use strict arg component,limit=20
  if \self~limitOK(limit) then return .nil
  out=.directory~new; out~ROWS=.array~new; out~TOTAL=0
  do collection over .array~of(requirements,data)
    do e over collection
      if e[1][4]~upper\==component~upper then iterate
      r=e[2]; out~TOTAL+=1
      if out~ROWS~items<limit then out~ROWS~append(self~finding(e,r[1]||":"||r[4],0,r[3],r[5],r[6],r[2]))
    end
  end
  out~TRUNCATED=(out~TOTAL>out~ROWS~items)
  return out
::method baselineMatches
  expose active files
  use strict arg snap
  h=active[snap~component~upper]
  if h==.nil then return .false
  if h[5]\==snap~lineage | h[6]\==snap~sourceLevel then return .false
  count=0; prefix=snap~component~upper||"|"
  do key over files~allIndexes
    if key~left(prefix~length)==prefix then count+=1
  end
  if count<>snap~files~items then return .false
  do f over snap~files
    if files[prefix||f~path]\==f~blobHash then return .false
  end
  return .true
::method entrypoints
  expose packages
  use strict arg component,limit=20
  if \self~limitOK(limit) then return .nil
  out=.directory~new; out~ROWS=.array~new; out~TOTAL=0
  do e over packages
    if e[1][4]~upper\==component~upper then iterate
    r=e[2]
    if r[3]~lower~right(4)\==".rex" then iterate
    out~TOTAL+=1
    if out~ROWS~items<limit then out~ROWS~append(self~finding(e,"EXECUTABLE_PACKAGE_CANDIDATE",0,r[2],r[3],r[4],r[2]))
  end
  out~TRUNCATED=(out~TOTAL>out~ROWS~items)
  return out
::method outbound
  expose aliases byConsumer
  use strict arg selector,limit=20
  if \self~limitOK(limit) then return .nil
  out=.directory~new; out~ROWS=.array~new; out~TOTAL=0; out~TRUNCATED=.false
  m=aliases[selector~upper]
  if m==.nil then do
    out~STATUS="NOT_FOUND"; return out
  end
  if m~items<>1 then do
    out~STATUS="AMBIGUOUS"; return out
  end
  out~STATUS="REVIEW_REQUIRED"
  u=byConsumer[m[1][2][2]~upper]
  if u==.nil then return out
  do e over u
    r=e[2]; out~TOTAL+=1
    if out~ROWS~items<limit then out~ROWS~append(self~finding(e,r[6],0,r[4]||"."||r[3]||"#"||r[5],r[7],r[8],r[2]))
  end
  out~TRUNCATED=(out~TOTAL>out~ROWS~items)
  return out
::method limitOK private
  use strict arg n
  if \datatype(n,"W") then return .false
  return n>=1 & n<=100

::class CaCandidateReview public
::method compare class
  use strict arg old,new,graph,limit=30
  if old~component\==new~component | old~lineage\==new~lineage then return .nil
  if \datatype(limit,"W") | limit<1 | limit>100 then return .nil
  if \graph~baselineMatches(old) then return .nil
  changes=.ContractComparator~new~compare(old,new)
  out=.directory~new; out~STATUS="REVIEW_REQUIRED"; out~SAFE_TO_CHANGE=.false; out~ACCEPTED=.false
  out~TOTAL=changes~items; out~ROWS=.array~new; remaining=limit
  do d over changes
    if remaining=0 then leave
    row=.directory~new; row~KIND=d~kind; row~RISK=d~risk; row~ENTITY=d~entity
    row~IMPACT="SSC_REVIEW_REQUIRED"
    remaining-=1
    if d~kind~left(7)=="METHOD_" & d~kind\=="METHOD_ADDED" & remaining>0 then do
      row~IMPACT=graph~impact(d~entity,remaining,2)
      remaining-=row~IMPACT~ROWS~items
    end
    out~ROWS~append(row)
  end
  out~TRUNCATED=(out~TOTAL>out~ROWS~items)
  return out

::requires "SemanticSourceControl.cls"
::requires "CaFlow.cls"
