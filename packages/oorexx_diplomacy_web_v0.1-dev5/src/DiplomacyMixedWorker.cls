/* Native mixed/LAB worker. Trusted factory owns exact model admission,
   transport, spend envelope and credential lease. No browser route to it. */
::requires 'DiplomacyHumanWorker.cls'
::requires 'DiplomacyPlayer.cls'
::requires 'DiplomacyEngine.cls'

::class DiplomacyMixedWorker subclass DiplomacyHumanWorker public
::method init
  expose factory rules seed seconds engines prompts gameId prepared
  use strict arg root,filename,config,seed,seconds,factory,clock=.nil
  self~init:super(root,filename,config,seed,seconds,clock)
  rules=dipRead(root'/data/rules.conf')
  prepared=.false
::method prepare
  expose factory engines prompts gameId prepared
  use strict arg roster,gameId,mode
  if prepared | (mode\=='MIXED' & mode\=='LAB') then return .false
  engines=.directory~new; prompts=.directory~new
  do p over roster~allIndexes~sort
    s=roster[p]
    if s['KIND']=='HUMAN' then iterate
    if s['KIND']\=='BOT' & s['KIND']\=='LLM' then return .false
    if s['VAULT']=='' | s['PROMPT']~strip=='' then return .false
    /* Pure admission: no provider call, prompt or secret disclosure. */
    eng=factory~forSeat(gameId,p,s['OWNER'],s['PROVIDER'],s['MODEL'],s['VAULT'])
    if eng==.nil then return .false
    if \eng~isA(.DiplomacyEngine) then return .false
    if eng~profile~model\==s['MODEL'] then return .false
    if s['PROVIDER']=='OPENAI' & eng~profile~provider\=='SOL' then return .false
    if s['PROVIDER']=='ANTHROPIC' & eng~profile~provider\=='HAIKU' then return .false
    /* Factory must not return the same engine instance for two seats. */
    do existing over engines~allItems
      if existing==eng then return .false
    end
    engines[p]=eng; prompts[p]=s['PROMPT']
  end
  if engines~items==0 then return .false
  prepared=.true
  return .true
::method makeSource
  expose engines prompts gameId rules seed seconds prepared
  use strict arg broker,journal
  if \prepared then raise syntax 93.900 array('Mixed roster not admitted')
  perPower=.directory~new
  do p over engines
    /* The established player codec expects a seven-power map. Populate only
       the seat's own prompt; no other seat's instruction enters that player. */
    own=.directory~new
    do q over .array~of('AUS','ENG','FRA','GER','ITA','RUS','TUR')
      own[q]=''
    end
    own[p]=prompts[p]
    perPower[p]=.DiplomacyPlayer~new(engines[p],own,rules,journal,gameId,seed)
  end
  return .DiplomacyMixedSource~new(.DiplomacyHumanSource~new(broker,seconds),perPower)

::class DiplomacyMixedSource public
::method init
  expose human players
  use strict arg human,players
  players=players~copy
::method press
  expose human players
  use strict arg view
  if players~hasIndex(view['POWER']) then return players[view['POWER']]~press(view)
  return human~press(view)
::method orders
  expose human players
  use strict arg view
  if players~hasIndex(view['POWER']) then return players[view['POWER']]~orders(view)
  return human~orders(view)
::method complete
  expose human players
  human~complete
  do p over players~allItems
    p~complete
  end

::routine dipRead
  use strict arg path
  input=.stream~new(path)
  if input~open('READ')\=='READY:' then raise syntax 93.900 array('Missing rules')
  bytes=input~charin(1,input~chars)
  input~close
  return bytes
