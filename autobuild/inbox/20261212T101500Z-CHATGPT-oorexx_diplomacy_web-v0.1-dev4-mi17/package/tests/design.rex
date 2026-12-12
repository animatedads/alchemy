/* Full exact engine bundle, independent designer approval and stale completion
   rejection. Native Crypto provider is installed by the accepted launcher. */
root=value('OOREXX_DIPLOMACY_ROOT',,'ENVIRONMENT')
n=0
a=.DiplomacyDesignBundle~new(root,'data/designer-source.sha256')
b=.DiplomacyDesignBundle~new(root,'data/designer-source.sha256')
call eq a~digest,b~digest
call eq a~bytes,b~bytes
call eq a~digest~length,128
call eq a~bytes~pos('FILE|./data/rules.conf|')>0,.true
call eq a~bytes~pos('FILE|./src/DiplomacyGame.cls|')>0,.true
d=.DiplomacyWeb~new
call eq d~register('ALICE','Alice'),'REGISTERED'
call eq d~register('BOB','Bob'),'REGISTERED'
runner='gpt-6.2-sol-runner'
designer='claude-haiku-5-5-designer'
ka=d~addCredential('ALICE','OPENAI',runner,'runner','runner-ref')
kd=d~addCredential('ALICE','ANTHROPIC',designer,'designer','designer-ref')
g=d~createGame('ALICE','Fair source','LAB')
call eq d~seat('ALICE',g,'ENG','LLM',ka,'old prompt'),'SEAT_SAVED'
call eq d~seat('ALICE',g,'FRA','LLM',ka,'old prompt'),'SEAT_SAVED'
f=.DesignFixture~new(a~bytes,designer)
permit=.DiplomacyRunnerAdmission~new(f)
call eq permit~approve('DESIGN:'g,'ENG','ALICE','ANTHROPIC',designer,'designer-ref','low',1024,10,1,1000000),.true
call eq permit~approve('DESIGN:'g,'FRA','ALICE','ANTHROPIC',designer,'designer-ref','low',1024,10,1,1000000),.true
permit~seal
call eq d~bindDesigner(.DiplomacyDesignService~new(a,permit)),.true
call eq d~design('BOB',g,'ENG',kd),'NO_CREDENTIAL'
call eq d~design('ALICE',g,'ENG',ka),'DESIGN_PROVIDER_NOT_ADMITTED'
call eq d~design('ALICE',g,'ENG',kd),'DESIGN_QUEUED'
call eq d~design('ALICE',g,'FRA',kd),'DESIGN_QUEUED'
/* Manual edits while a design is pending must win. */
call eq d~prompt('ALICE',g,'FRA','manual edit'),'PROMPT_SAVED'
call time 'R'
do until f~calls==2 & d~project('ALICE',g)['game']['seats'][2]['design']\=='PENDING'
  if time('E')>20 then exit 2
  call sysSleep .02
end
call eq f~mismatches,0
call eq d~project('ALICE',g)['game']['seats'][2]['prompt'],'new competitive prompt'
call eq d~project('ALICE',g)['game']['seats'][2]['designDigest'],a~digest
call eq d~project('ALICE',g)['game']['seats'][3]['prompt'],'manual edit'
call eq d~project('BOB',g)['game']['seats'][2]['prompt'],''
call eq d~project('BOB',g)['game']['seats'][2]['designDigest'],''
say 'PASS' n 'full-source designer assertions; identical bundle bytes, separate credentials and stale result rejected'
return 0
eq:
  use arg actual,expected
  n+=1
  if actual\==expected then raise syntax 88.900 array('FAIL' n actual 'expected' expected)
return
::class DesignFixture
::method init
  expose bytes model calls mismatches
  use strict arg bytes,model
  calls=0; mismatches=0
::attribute calls get
::attribute mismatches get
::method make
  return self
::method post
  expose bytes model calls mismatches
  use strict arg provider,body,timeout
  doc=.json~fromJSON(body)
  if provider\=='HAIKU' | doc['messages'][1]['content']~string\==bytes then mismatches+=1
  if body~pos('runner-ref')>0 | body~pos('designer-ref')>0 then mismatches+=1
  calls+=1
  call sysSleep .2
  return .array~of('OK',200,'{"model":"'model'","stop_reason":"end_turn","usage":{"input_tokens":1,"output_tokens":1},"content":[{"type":"text","text":"new competitive prompt"}]}')
::requires 'DiplomacyWeb.cls'
::requires 'DiplomacyDesignService.cls'
::requires 'json.cls'
