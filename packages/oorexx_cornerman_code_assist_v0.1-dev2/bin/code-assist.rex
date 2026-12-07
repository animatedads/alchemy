/* Local offline CLI, not an MCP exposed shell. Paths supplied only by an
 * authorised operator. A manifest represents one active composition. */
parse arg command rest
command=command~upper
select
  when command=="SCAN" then do
    parse var rest root component lineage level sourceId target language
    if target=="" then call fail "scan ROOT COMPONENT LINEAGE LEVEL SOURCE_ID SHARD [LANGUAGE]"
    if language=="" then language="oorexx"
    if \ .CaSlamRegistry~supports(language) then call fail "UNSUPPORTED_LANGUAGE"
    /* Exact cache key includes index format and analyzer revision. The
       trusted Git/SSC controller supplies validated source identity. */
    if .stream~new(target)~query("EXISTS")\=="" then do
      sh=.CaShard~load(target)
      if sh~reusable(component,lineage,level,sourceId) then do
        say "REUSED" component lineage level sourceId "rows="||sh~rows~items
        exit 0
      end
      call fail "SHARD_EXISTS_WITH_DIFFERENT_IDENTITY"
    end
    sh=.CaSlamRegistry~scan(root,component,lineage,level,sourceId,language)
    if sh==.nil then call fail "SCAN_NOT_AVAILABLE"
    sh~save(target)
    say "SCANNED" component lineage level sourceId "rows="||sh~rows~items
  end
  when command=="QUERY" then do
    parse var rest manifest action selector limit depth
    if manifest=="" | action=="" then call fail "query MANIFEST ACTION SELECTOR [LIMIT DEPTH]"
    if limit=="" then limit=20
    if depth=="" then depth=2
    g=graph(manifest)
    select
      when action~upper=="STATS" then call printfields g~stats
      when action~upper=="LOOKUP" then call report g~lookup(selector,limit)
      when action~upper=="IMPACT" then call report g~impact(selector,limit,depth)
      when action~upper=="OUTBOUND" then call report g~outbound(selector,limit)
      when action~upper=="ENTRYPOINTS" then call report g~entrypoints(selector,limit)
      when action~upper=="DEPENDENCIES" then call report g~dependencies(selector,limit)
      otherwise call fail "UNKNOWN_ACTION"
    end
  end
  when command=="COMPARE" then do
    parse var rest manifest oldRoot newRoot component lineage oldLevel newLevel limit
    if newLevel=="" then call fail "compare MANIFEST OLD_ROOT NEW_ROOT COMPONENT LINEAGE OLD_LEVEL NEW_LEVEL [LIMIT]"
    if limit=="" then limit=20
    g=graph(manifest)
    an=.OoRexxSourceAnalyzer~new
    old=an~analyzeTree(oldRoot,component,lineage,oldLevel)
    new=an~analyzeTree(newRoot,component,lineage,newLevel)
    call report .CaCandidateReview~compare(old,new,g,limit)
  end
  otherwise call fail "SCAN, QUERY (STATS LOOKUP IMPACT ENTRYPOINTS OUTBOUND DEPENDENCIES), COMPARE"
end
exit 0
graph: procedure
  use arg manifest
  g=.CaGraph~new
  do line over .stream~new(manifest)~arrayIn
    if line~strip=="" | line~left(1)=="#" then iterate
    sh=.CaShard~load(line)
    if g~attach(sh)\=="OK" then call fail "ACTIVE_COMPONENT_CONFLICT"
  end
  return g
report: procedure
  use arg r
  if r==.nil then call fail "INVALID_OR_STALE_REQUEST"
  call printfields r
  if r~TARGET\==.nil then do
    say "TARGET"; call printfields r~TARGET
  end
  if r~ROWS\==.nil then do i=1 to r~ROWS~items
    say "EVIDENCE" i
    call printfields r~ROWS[i]
    sub=r~ROWS[i]~IMPACT
    if sub~isA(.Directory) then do
      say "NESTED IMPACT"; call printfields sub
      do row over sub~ROWS
        say "NESTED EVIDENCE"; call printfields row
      end
    end
  end
  return
printfields: procedure
  use arg d
  keys=d~allIndexes~sort
  do key over keys
    x=d[key]
    if x~isA(.String) then say key||"="||.SSCUtil~encode(x)
  end
  return
fail: procedure
  use arg message
  say "STATUS=ERROR"
  say "REASON="message
  exit 2
::requires "CodeAssist.cls"
::requires "SemanticSourceControl.cls"
