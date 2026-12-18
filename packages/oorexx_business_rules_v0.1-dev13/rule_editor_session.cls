/* Architecture Tom Dyer. Implementation ChatGPT.
   Headless draft model for editor consumers. No rule execution or publication. */
::requires 'rule_tests.cls'
::class RuleEditorSession public
::attribute revision get
::attribute source get
::method init
  expose plugin bindings source revision
  use strict arg plugin,bindings,source=''
  if \source~isA(.String) then raise syntax 93.900 array ('source must be a string')
  if source~length>8192 then raise syntax 93.900 array ('source limit')
  revision=0
::method inspect
  expose plugin bindings source revision
  d=.directory~new;d['REVISION']=revision;d['SOURCE']=source
  d['STATUS']='PLUGIN_ERROR';d['CODE']='PLUGIN_FAILURE'
  d['GRAPH']=.nil;d['START']=1;d['LENGTH']=0;d['EXPECTED']=.array~new
  signal on syntax name failed
  v=plugin~validate(source,bindings)
  d['STATUS']=v~status;d['CODE']=v~code
  d['START']=v~start;d['LENGTH']=v~length
  d['EXPECTED']=v~expected~copy
  if v~status=='VALID' then d['GRAPH']=plugin~graph(v)
  return d
failed:
  d['STATUS']='PLUGIN_ERROR';d['CODE']='PLUGIN_FAILURE';d['GRAPH']=.nil
  return d
::method edit
  expose source revision
  use strict arg expectedRevision,start,length,replacement
  if expectedRevision\==revision then return 'STALE'
  if \replacement~isA(.String) then return 'INVALID_EDIT'
  if \start~datatype('W') | \length~datatype('W') then return 'INVALID_EDIT'
  if start<1 | start>source~length+1 | length<0 then return 'INVALID_EDIT'
  if length>source~length-start+1 then return 'INVALID_EDIT'
  if source~length-length+replacement~length>8192 then return 'SOURCE_LIMIT'
  next=source~left(start-1)||replacement||source~substr(start+length)
  if next==source then return 'UNCHANGED'
  source=next;revision+=1
  return 'OK'
::method completion
  expose plugin bindings source revision
  use strict arg cursor
  if \cursor~datatype('W') then return .nil
  if cursor<1 | cursor>source~length+1 then return .nil
  signal on syntax name failed
  c=plugin~complete(source,cursor,bindings)
  if c==.nil then return .nil
  d=.directory~new;d['REVISION']=revision;d['START']=c['START'];d['LENGTH']=c['LENGTH']
  d['CURSOR']=cursor;d['CANDIDATES']=.array~new
  if c~hasIndex('CANDIDATES') then do candidate over c['CANDIDATES']
    d['CANDIDATES']~append(candidate~copy)
  end
  else do item over c['ITEMS']
    candidate=.directory~new;candidate['LABEL']=item
    if item~left(1)=='<' then do
      candidate['KIND']='PLACEHOLDER';candidate['INSERT']=.nil
    end
    else do
      candidate['KIND']='TOKEN';candidate['INSERT']=item
    end
    d['CANDIDATES']~append(candidate)
  end
  return d
failed:
  return .nil
::method acceptCompletion
  expose revision
  use strict arg expectedRevision,cursor,index
  if expectedRevision\==revision then return 'STALE'
  if \index~datatype('W') then return 'INVALID_CANDIDATE'
  c=self~completion(cursor)
  if c==.nil then return 'INVALID_CANDIDATE'
  if index<1 | index>c['CANDIDATES']~items then return 'INVALID_CANDIDATE'
  item=c['CANDIDATES'][index]
  if \item~hasIndex('INSERT') then return 'INVALID_CANDIDATE'
  if item['INSERT']==.nil then return 'PLACEHOLDER'
  return self~edit(expectedRevision,c['START'],c['LENGTH'],item['INSERT'])
::method definition
  expose source plugin revision
  d=self~inspect
  if d['STATUS']\=='VALID' then return .nil
  out=.directory~new;out['LANGUAGE']=plugin~language;out['VERSION']=plugin~version
  out['SOURCE']=source;out['REVISION']=revision
  return out

/* Explicit, isolated-from-the-library preview. Plugins and fixtures remain
   trusted in-process code; this is not a security sandbox. */
::method runTests
  expose plugin bindings source revision
  use strict arg expectedRevision,ruleId,suite
  report=.directory~new;report['REVISION']=revision;report['STATUS']='STALE'
  report['TESTS']=.nil
  if expectedRevision\==revision then return report
  if \ruleId~isA(.String) then do
    report['STATUS']='INVALID_INPUT';return report
  end
  if ruleId=='' | ruleId~length>256 | \suite~isA(.RuleTestSuite) then do
    report['STATUS']='INVALID_INPUT';return report
  end
  signal on syntax name failed
  validation=plugin~validate(source,bindings)
  if validation~status\=='VALID' then do
    report['STATUS']='INVALID_DRAFT';report['CODE']=validation~code;return report
  end
  engine=.BusinessRulesEngine~new
  if \engine~register(plugin) then do
    report['STATUS']='PLUGIN_ERROR';return report
  end
  rule=.Rule~new(ruleId,plugin~language,plugin~version,source,revision~string)
  if \engine~library~add(rule) then do
    report['STATUS']='INVALID_INPUT';return report
  end
  report['TESTS']=suite~run(engine,bindings)
  report['STATUS']='COMPLETE'
  return report
failed:
  report['STATUS']='PLUGIN_ERROR';report['TESTS']=.nil
  return report
