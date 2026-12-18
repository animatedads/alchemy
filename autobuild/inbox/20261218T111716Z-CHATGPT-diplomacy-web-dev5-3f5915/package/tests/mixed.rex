/* Actual dev7r1 engine + provider codecs, offline fixed transports.
   Two human sessions, five independent AI seats, then all-LLM lab. */
parse arg root folder
if root=="" then root=value("OOREXX_DIPLOMACY_ROOT",,"ENVIRONMENT")
if folder=="" then folder=value("DIP_RUN_FOLDER",,"ENVIRONMENT")
n=0
d=.DiplomacyWeb~new
powers=.array~of('AUS','ENG','FRA','GER','ITA','RUS','TUR')
modelA='claude-haiku-5-5-competition'
modelO='gpt-6.2-sol-competition'
do p over .array~of('OWNER','OTHER','WATCH')
  call eq d~register(p,p),'REGISTERED'
end
ka=d~addCredential('OWNER','ANTHROPIC',modelA,'a','ref-a')
ko=d~addCredential('OWNER','OPENAI',modelO,'o','ref-o')
g=d~createGame('OWNER','Mixed', 'MIXED')
game=d~game(g)
call eq d~seat('OWNER',g,'ENG','HUMAN'),'SEAT_SAVED'
call eq d~seat('OTHER',g,'FRA','HUMAN'),'SEAT_SAVED'
fixtures=.FixtureFactory~new
admission=.DiplomacyRunnerAdmission~new(fixtures)
do p over powers
  if p=='ENG' | p=='FRA' then iterate
  if p=='AUS' | p=='GER' then do
    provider='ANTHROPIC'; model=modelA; key=ka; ref='ref-a'
  end
  else do
    provider='OPENAI'; model=modelO; key=ko; ref='ref-o'
  end
  profile=d~installSealedProfile('INDEPENDENT',p,'PRIVATE_'p)
  call eq d~seat('OWNER',g,p,'BOT',key,'',profile),'SEAT_SAVED'
  call eq admission~approve(g,p,'OWNER',provider,model,ref,'low',512,10,8,100000),.true
end
admission~seal
call eq admission~forSeat(g,'AUS','OTHER','ANTHROPIC',modelA,'ref-a'),.nil
call eq admission~forSeat(g,'AUS','OWNER','ANTHROPIC',modelA,'wrong'),.nil
call eq admission~forSeat('OTHER','AUS','OWNER','ANTHROPIC',modelA,'ref-a'),.nil
call eq admission~approve(g,'ENG','OWNER','OPENAI',modelO,'ref-o','low',512,10,8,100000),.false
call eq game~bindWorker(.DiplomacyMixedWorker~new(root,folder'/mixed.log',.DiplomacyGameConfig~new(1901,1901,18,3),42,10,admission)),.true
call eq game~start('OWNER'),'STARTED'
s=.directory~new
s['ENG']=.DiplomacySession~new(d,'OWNER',g)
s['FRA']=.DiplomacySession~new(d,'OTHER',g)
seen=.set~new
call time 'R'
do while game~summary['state']=='RUNNING'
  if time('E')>60 then exit 2
  do p over s
    t=s[p]~project['game']['task']
    if t==.nil then iterate
    if seen~hasIndex(t['id']) then iterate
    seen~put(t['id'])
    v=t['view']; call eq v['POWER'],p
    call eq v~hasIndex('INSTRUCTIONS'),.false
    call eq d~project('WATCH',g)['game']['task'],.nil
    x=.table~new; x['task']=t['id']; x['raw']=''
    if v['KIND']\=='PRESS' then do unit over v['TASK']
      x['raw']||=unit' H'||'0a'x
    end
    call eq s[p]~dispatch('DIP.SUBMIT',x),'SUBMITTED'
  end
  call sysSleep .02
end
call eq game~summary['state'],'FINISHED'
call eq seen~items,16
call eq fixtures~calls,40
call eq fixtures~failures,0
call eq d~project('WATCH',g)['game']['review']['mail']~items,0
call eq d~project('OWNER',g)['game']['role'],'PLAYER'
call eq d~project('OWNER',g)['game']['review']['mail']~items,0
call eq d~project('OTHER',g)['game']['review']['mail']~items,0
call eq d~project('OWNER',g)['game']['seats'][1]['prompt'],''
call eq d~project('OWNER',g)['game']['review']['units']~items,22
/* Exhausted seat allowance cannot make further remote calls. */
extra=admission~forSeat(g,'AUS','OWNER','ANTHROPIC',modelA,'ref-a')
call eq extra~invoke('PRIVATE_AUS','excess')['STATUS'],'ERROR'
call eq fixtures~calls,40
/* Refused unapproved LLM roster remains a lobby (no partial launch). */
l=d~createGame('OWNER','Lab','LAB')
do p over powers
  call eq d~seat('OWNER',l,p,'LLM',ko,'PRIVATE_'p),'SEAT_SAVED'
end
call eq d~game(l)~bindWorker(.DiplomacyMixedWorker~new(root,folder'/lab.log',.DiplomacyGameConfig~new(1901,1901,18,3),42,10,admission)),.true
call eq d~game(l)~start('OWNER'),'RUNNER_NOT_ADMITTED'
call eq d~game(l)~summary['state'],'LOBBY'
call eq stream(folder'/lab.log','C','QUERY EXISTS'),''
/* An independently admitted all-model LAB, no human tasks. */
l2=d~createGame('OWNER','Admitted lab','LAB')
labFactory=.FixtureFactory~new
labAdmission=.DiplomacyRunnerAdmission~new(labFactory)
do p over powers
  call eq d~seat('OWNER',l2,p,'LLM',ko,'PRIVATE_'p),'SEAT_SAVED'
  call eq labAdmission~approve(l2,p,'OWNER','OPENAI',modelO,'ref-o','low',512,10,8,100000),.true
end
labAdmission~seal
call eq d~game(l2)~bindWorker(.DiplomacyMixedWorker~new(root,folder'/lab2.log',.DiplomacyGameConfig~new(1901,1901,18,3),42,10,labAdmission)),.true
call eq d~game(l2)~start('OWNER'),'STARTED'
call time 'R'
do while d~game(l2)~summary['state']=='RUNNING'
  if time('E')>60 then exit 2
  call sysSleep .02
end
call eq d~game(l2)~summary['state'],'FINISHED'
call eq labFactory~calls,56
call eq labFactory~failures,0
call eq d~project('OWNER',l2)['game']['role'],'LAB_REVIEWER'
call eq d~project('OWNER',l2)['game']['task'],.nil
call eq d~project('OWNER',l2)['game']['review']['mail']~items,6
call eq d~project('WATCH',l2)['game']['review']['mail']~items,0
say 'PASS' n 'mixed runner assertions; 16 human tasks, 96 offline provider calls, real referee (mixed + LAB)'
exit 0
eq:
  use arg actual,expected
  n+=1
  if actual\==expected then do
    say 'FAIL' n actual 'expected' expected
    exit 1
  end
return
::class FixtureFactory
::method init
  expose calls failures
  calls=0; failures=0
::attribute calls get
::attribute failures get
::method make
  use strict arg game,power,principal,provider,model,ref
  return .FixtureTransport~new(self,power,model)
::method got
  expose calls failures
  use strict arg valid
  calls+=1
  if \valid then failures+=1
::class FixtureTransport
::method init
  expose owner power model
  use strict arg owner,power,model
::method post
  expose owner power model
  use strict arg provider,body,timeout
  doc=.json~fromJSON(body)
  if provider=='HAIKU' then do
    system=doc['system']~string; input=doc['messages'][1]['content']~string
  end
  else do
    system=doc['instructions']~string; input=doc['input'][1]['content']~string
  end
  valid=system~pos('PRIVATE_'power)>0
  do q over .array~of('AUS','ENG','FRA','GER','ITA','RUS','TUR')
    if q\==power & system~pos('PRIVATE_'q)>0 then valid=.false
    if input~pos('PRIVATE_'q)>0 then valid=.false
    if q\==power & input~pos('own memory 'q)>0 then valid=.false
  end
  if input~pos('ref-a')>0 | input~pos('ref-o')>0 then valid=.false
  owner~got(valid)
  /* Blank orders imply holds, no hidden strategy. */
  message='MEMORY:'||'0a'x||'own memory 'power||'0a'x||'END MEMORY'
  if input~pos('Return a single ORDERS: block')>0 then message='ORDERS:'||'0a'x||'END ORDERS'||'0a'x||message
  /* One BOT sends private press solely to another BOT. The test fixture
     resolves the round's numeric address exactly as a real model would. */
  if power=='AUS' & input~pos('Optional messages:')>0 then do
    num=''; inList=.false
    do line over input~makeArray('0a'x)
      if line=='=== PLAYER LIST ===' then do
        inList=.true; iterate
      end
      if line=='=== INBOX ===' then leave
      if inList then if word(line,2)=='GER' then num=word(line,1)
    end
    if num\=='' then message='SEND TO: 'num||'0a'x||'MESSAGE:'||'0a'x||'private bot exchange'||'0a'x||'END MESSAGE'||'0a'x||message
  end
  escaped=(message~changestr('0a'x,'\n'))
  if provider=='HAIKU' then raw='{"model":"'model'","stop_reason":"end_turn","usage":{"input_tokens":10,"output_tokens":3},"content":[{"type":"text","text":"'escaped'"}]}'
  else raw='{"model":"'model'","status":"completed","usage":{"input_tokens":10,"output_tokens":3},"output":[{"type":"message","role":"assistant","status":"completed","content":[{"type":"output_text","text":"'escaped'"}]}]}'
  return .array~of('OK',200,raw)
::requires 'DiplomacyWeb.cls'
::requires 'DiplomacySession.cls'
::requires 'DiplomacyMixedWorker.cls'
::requires 'DiplomacyRunnerAdmission.cls'
::requires 'json.cls'
