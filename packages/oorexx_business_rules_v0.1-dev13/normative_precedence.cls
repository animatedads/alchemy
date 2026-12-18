/* Architecture: Tom Dyer. Implementation: ChatGPT.
   Trusted projection of reviewed authority metadata, NOT an authorization service.
   Exact scope, revision, action and date. No inferred statutory priority. */
::requires 'obligation_ledger.cls'
::class RuleAuthorityProjection public
::method init
  expose authorities assignments grants overrides pairIndex
  authorities=.directory~new; assignments=.directory~new
  grants=.directory~new; overrides=.directory~new;pairIndex=.directory~new
::method validField private
  use strict arg v
  if \v~isA(.String) then return .false
  return v~length>0 & v~length<=256
::method validDate private
  use strict arg v
  signal on syntax name bad
  if \v~isA(.String) then return .false
  if v~length\==8 | v~verify('0123456789')>0 then return .false
  return date('S',v,'S')==v
bad:
  return .false
::method ruleKey
  use strict arg id,rev
  return id~c2x||':'||rev~c2x
::method assignmentKey private
  use strict arg scope,id,rev
  return scope~c2x||':'||self~ruleKey(id,rev)
::method addAuthority
  expose authorities
  use strict arg id,kind,reference
  do v over .array~of(id,kind,reference)
    if \self~validField(v) then return 'INVALID_FIELD'
  end
  k=id~c2x
  if authorities~hasIndex(k) then return 'DUPLICATE'
  if authorities~items>=4096 then return 'LIMIT'
  d=.directory~new;d['ID']=id;d['KIND']=kind;d['REFERENCE']=reference
  authorities[k]=d
  return 'OK'
::method assign
  expose authorities assignments
  use strict arg scope,id,rev,authority,reference
  do v over .array~of(scope,id,rev,authority,reference)
    if \self~validField(v) then return 'INVALID_FIELD'
  end
  if \authorities~hasIndex(authority~c2x) then return 'UNKNOWN_AUTHORITY'
  k=self~assignmentKey(scope,id,rev)
  if assignments~hasIndex(k) then return 'DUPLICATE'
  if assignments~items>=4096 then return 'LIMIT'
  d=.directory~new;d['SCOPE']=scope;d['RULE']=id;d['REVISION']=rev
  d['AUTHORITY']=authority;d['REFERENCE']=reference
  assignments[k]=d
  return 'OK'
::method grant
  expose authorities grants
  use strict arg id,higher,lower,scope,action,first,last,reference
  do v over .array~of(id,higher,lower,scope,action,reference)
    if \self~validField(v) then return 'INVALID_FIELD'
  end
  if \self~validDate(first) | \self~validDate(last) then return 'INVALID_DATE'
  if first>last then return 'INVALID_DATE'
  if \authorities~hasIndex(higher~c2x) | \authorities~hasIndex(lower~c2x) then return 'UNKNOWN_AUTHORITY'
  /* Same authority is allowed only as an explicit reviewed grant, not inferred. */
  if grants~hasIndex(id~c2x) then return 'DUPLICATE'
  if grants~items>=4096 then return 'LIMIT'
  d=.directory~new;d['ID']=id;d['HIGHER']=higher;d['LOWER']=lower
  d['SCOPE']=scope;d['ACTION']=action;d['FROM']=first;d['UNTIL']=last;d['REFERENCE']=reference
  grants[id~c2x]=d
  return 'OK'
::method override
  expose assignments grants overrides pairIndex
  use strict arg id,scope,winner,wrev,loser,lrev,grantId,reason
  do v over .array~of(id,scope,winner,wrev,loser,lrev,grantId,reason)
    if \self~validField(v) then return 'INVALID_FIELD'
  end
  if winner==loser then return 'SELF_OVERRIDE'
  if overrides~hasIndex(id~c2x) then return 'DUPLICATE'
  wk=self~assignmentKey(scope,winner,wrev);lk=self~assignmentKey(scope,loser,lrev)
  if \assignments~hasIndex(wk) | \assignments~hasIndex(lk) then return 'UNASSIGNED_RULE'
  if \grants~hasIndex(grantId~c2x) then return 'UNKNOWN_GRANT'
  g=grants[grantId~c2x]
  if g['SCOPE']\==scope | g['HIGHER']\==assignments[wk]['AUTHORITY'] | g['LOWER']\==assignments[lk]['AUTHORITY'] then return 'GRANT_MISMATCH'
  pair=wk||':'||lk
  if \pairIndex~hasIndex(pair) then pairIndex[pair]=.array~new
  do x over pairIndex[pair]
    if x['SCOPE']==scope & x['WINNER']==winner & x['WIN_REVISION']==wrev & x['LOSER']==loser & x['LOSE_REVISION']==lrev & x['GRANT']==grantId then return 'DUPLICATE'
  end
  if overrides~items>=4096 then return 'LIMIT'
  d=.directory~new;d['ID']=id;d['SCOPE']=scope;d['WINNER']=winner;d['WIN_REVISION']=wrev
  d['LOSER']=loser;d['LOSE_REVISION']=lrev;d['GRANT']=grantId;d['REASON']=reason
  overrides[id~c2x]=d;pairIndex[pair]~append(d)
  return 'OK'
::method assignment
  expose assignments
  use strict arg scope,id,rev
  d=assignments[self~assignmentKey(scope,id,rev)]
  if d==.nil then return .nil
  return d~copy
::method matching
  expose pairIndex grants authorities
  use strict arg scope,at,winner,loser,action
  matches=.array~new
  pair=self~assignmentKey(scope,winner~ruleId,winner~revision)||':'||self~assignmentKey(scope,loser~ruleId,loser~revision)
  if \pairIndex~hasIndex(pair) then return matches
  do x over pairIndex[pair]
    if x['SCOPE']\==scope | x['WINNER']\==winner~ruleId | x['WIN_REVISION']\==winner~revision | x['LOSER']\==loser~ruleId | x['LOSE_REVISION']\==loser~revision then iterate
    g=grants[x['GRANT']~c2x]
    if g['ACTION']\==action | at<g['FROM'] | at>g['UNTIL'] then iterate
    d=x~copy;d['GRANT_EVIDENCE']=g~copy
    d['WIN_AUTHORITY']=authorities[g['HIGHER']~c2x]~copy
    d['LOSE_AUTHORITY']=authorities[g['LOWER']~c2x]~copy
    d['WIN_ASSIGNMENT']=self~assignment(scope,winner~ruleId,winner~revision)
    d['LOSE_ASSIGNMENT']=self~assignment(scope,loser~ruleId,loser~revision)
    matches~append(d)
  end
  return matches
::method snapshot
  expose authorities assignments grants overrides
  d=.directory~new
  do pair over .array~of(.array~of('AUTHORITIES',authorities),.array~of('ASSIGNMENTS',assignments),.array~of('GRANTS',grants),.array~of('OVERRIDES',overrides))
    a=.array~new
    do k over pair[2]~allIndexes~sort
      a~append(pair[2][k]~copy)
    end
    d[pair[1]]=a
  end
  return d

::class NormativePrecedenceResolver public
::method validFinding private
  use strict arg f
  if \f~action~isA(.String) then return .false
  if f~action=='' | f~action~length>256 then return .false
  select
    when f~modality=='oblige' then states=.array~of('PENDING','FULFILLED','VIOLATED')
    when f~modality=='permit' then states=.array~of('PERMITTED')
    when f~modality=='prohibit' then states=.array~of('PROHIBITED','VIOLATED')
    otherwise return .false
  end
  return states~hasItem(f~state) | .array~of('INACTIVE','NOT_APPLICABLE','EXCUSED')~hasItem(f~state)
::method incompatible private
  use strict arg a,b
  if a~action\==b~action then return .false
  return (a~modality=='prohibit' & b~modality\=='prohibit') | (b~modality=='prohibit' & a~modality\=='prohibit')
::method resolve
  use strict arg projection,subject,scope,at,outcomes
  report=.directory~new;report['STATUS']='OK';report['SUBJECT']=subject;report['SCOPE']=scope;report['ASOF']=at
  do name over .array~of('FINDINGS','CANDIDATES','EXCLUDED','UNRESOLVED','OVERRIDES','SUPPRESSED','ORIGINAL_CONFLICTS','CONFLICTS','SURVIVORS','EFFECTIVE','CYCLE')
    report[name]=.array~new
  end
  graph=.directory~new;graph['NODES']=.array~new;graph['EDGES']=.array~new;graph['DETAILS']=.directory~new;report['GRAPH']=graph
  if \projection~isA(.RuleAuthorityProjection) | \outcomes~isA(.Array) then do
    report['STATUS']='INVALID_INPUT';return report
  end
  signal on syntax name invalid
  if \subject~isA(.String) | \scope~isA(.String) | \at~isA(.String) then signal invalid
  if subject=='' | scope=='' | at~length\==8 | at~verify('0123456789')>0 then signal invalid
  if date('S',at,'S')\==at then signal invalid
  if outcomes~items\==outcomes~size | outcomes~items>256 then signal invalid
  candidates=.directory~new;seen=.directory~new
  do r over outcomes
    report['FINDINGS']~append(r)
    if \r~isA(.NormativeResult) then do
      report['UNRESOLVED']~append(r);iterate
    end
    if r~status\=='OK' then do
      report['UNRESOLVED']~append(r);iterate
    end
    f=r~value
    if \f~isA(.NormativeFinding) then do
      report['UNRESOLVED']~append(r);iterate
    end
    if f~asOf\==at | \self~validFinding(f) then do
      report['UNRESOLVED']~append(r);iterate
    end
    if seen~hasIndex(r~ruleId~c2x) then do
      report['STATUS']='DUPLICATE_RULE';return report
    end
    seen[r~ruleId~c2x]=.true
    if \f~applicable then do
      report['EXCLUDED']~append(r);iterate
    end
    if projection~assignment(scope,r~ruleId,r~revision)==.nil then do
      report['UNRESOLVED']~append(r);iterate
    end
    k=projection~ruleKey(r~ruleId,r~revision);candidates[k]=r
  end
  keys=candidates~allIndexes~sort
  incoming=.directory~new;outgoing=.directory~new;suppressed=.directory~new
  do k over keys
    r=candidates[k];report['CANDIDATES']~append(r)
    incoming[k]=0;outgoing[k]=.array~new
    graph['NODES']~append(.array~of(k,r~ruleId||' @ '||r~revision))
    d=projection~assignment(scope,r~ruleId,r~revision);d['MODALITY']=r~value~modality;d['ACTION']=r~value~action
    graph['DETAILS'][k]=d
  end
  /* Only contradictory applicable findings produce edges; preserve all direct grant evidence. */
  do a over keys
    do b over keys
      if a==b then iterate
      ra=candidates[a];rb=candidates[b]
      if \self~incompatible(ra~value,rb~value) then iterate
      if a<b then do
        c=.directory~new;c['LEFT']=ra~ruleId;c['LEFT_REVISION']=ra~revision;c['RIGHT']=rb~ruleId;c['RIGHT_REVISION']=rb~revision;c['ACTION']=ra~value~action
        report['ORIGINAL_CONFLICTS']~append(c);graph['EDGES']~append(.array~of(a,b,'original-conflict'))
      end
      evidence=projection~matching(scope,at,ra,rb,ra~value~action)
      if evidence~items==0 then iterate
      outgoing[a]~append(b);incoming[b]+=1
      edge=.directory~new;edge['FROM']=a;edge['TO']=b;edge['EVIDENCE']=evidence;edge['APPLIED']=.false
      report['OVERRIDES']~append(edge)
      graph['EDGES']~append(.array~of(a,b,'proposed-override'))
    end
  end
  /* Kahn ordering. A cycle invalidates the entire resolution, before suppression. */
  remaining=.set~new
  do k over keys;remaining~put(k);end
  order=.array~new
  do while remaining~items>0
    chosen=.nil
    do k over keys
      if remaining~hasItem(k) & incoming[k]==0 then do
        chosen=k;leave
      end
    end
    if chosen==.nil then leave
    remaining~remove(chosen);order~append(chosen)
    do b over outgoing[chosen];incoming[b]-=1;end
  end
  if remaining~items>0 then do
    do k over keys
      if remaining~hasItem(k) then report['CYCLE']~append(k)
    end
    report['STATUS']='PRECEDENCE_CYCLE';return report
  end
  if report['UNRESOLVED']~items>0 then do
    report['STATUS']='INDETERMINATE';return report
  end
  /* Defeated rules never defeat another rule. No implicit transitive override. */
  do k over order
    if suppressed~hasIndex(k) then iterate
    do e over report['OVERRIDES']
      if e['FROM']\==k then iterate
      b=e['TO'];suppressed[b]=.true;e['APPLIED']=.true
      graph['EDGES']~append(.array~of(k,b,'applied-override'))
    end
  end
  survivors=.array~new
  do k over keys
    if suppressed~hasIndex(k) then report['SUPPRESSED']~append(candidates[k])
    else do
      survivors~append(k);report['SURVIVORS']~append(candidates[k])
    end
  end
  do i=1 to survivors~items
    a=survivors[i]
    do j=i+1 to survivors~items
      b=survivors[j];ra=candidates[a];rb=candidates[b]
      if \self~incompatible(ra~value,rb~value) then iterate
      c=.directory~new;c['LEFT']=ra~ruleId;c['LEFT_REVISION']=ra~revision;c['RIGHT']=rb~ruleId;c['RIGHT_REVISION']=rb~revision;c['ACTION']=ra~value~action
      report['CONFLICTS']~append(c);graph['EDGES']~append(.array~of(a,b,'unresolved-conflict'))
    end
  end
  if report['CONFLICTS']~items>0 then report['STATUS']='CONFLICT'
  else report['EFFECTIVE']=report['SURVIVORS']~copy
  return report
invalid:
  report['STATUS']='INVALID_INPUT';return report
