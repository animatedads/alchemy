/* ShellPlanService.cls - NewShell plans that survive an MI kill (newshell v0.1-dev14)
   Architecture: Tom Dyer (12 December 2026: NewShell used on an MI; plan item 4, "continue").
   Coding: Claude (Opus 5.5).

   A plan made in one MI dies with that MI. NshPlanService makes NewShell plans a
   resident grid service instead: one live and one backup in two lawful sites, every
   request journalled to the backup, every stored object at two sites (the RexxOS
   service contract, as the grid emulator implements it from dev9 and dev10). The
   service is an ordinary service class: no checkpoint, replication, retry or failover
   code. Each step of a plan is its own request, so a takeover loses no finished step
   and runs no finished step again:

     define NAME KIND: code ;; KIND: code ;; ...   record a plan; every step is checked
                                                   now (ProposalCheck); KIND is SAFE or ONCE
     step NAME K                                   run step K, only when step K-1 is done
     status NAME                                   done/total and where it stands
     resolve NAME K done                           an operator says an UNCERTAIN step did happen

   A step is one line of ooRexx (';' between clauses), run as principal 'plan' under the
   security manager with a deny-all policy, seeing two objects:
     store   store~read(name), store~write(name, data): the service's durable objects
     notify  notify~tell(to, text): an effect on the outside world
   SAFE: the step may run again after a takeover (it only reads and writes the store).
   ONCE: it acts outside (notify); the grid journals its intent first, and a takeover
   between intent and result answers it UNCERTAIN instead of running it twice. A SAFE
   step that calls notify is refused by the grid (SERVICE EFFECT NOT DECLARED).

   After an UNCERTAIN step the plan is HELD there: the grid answered that step UNCERTAIN,
   so its result never reached the service and the next step is refused until an
   operator either resolves it (resolve NAME K done) or sends the step again with a new
   request id (it then runs). A SAFE step that calls notify comes back FAILED: the grid
   refuses an undeclared effect before it happens. Nothing guesses.

   Who drives: whoever sends the requests (a scenario's client, or an attached NewShell
   console with CALL and WAIT). A driver that dies can be started again: steps already
   done answer "done earlier" and the plan goes on from where it stood. */
::requires 'ShellProposal.cls'
::requires 'ShellSecurity.cls'

::class NshPlanService public
::method init
  expose plans
  plans = .Directory~new

/* the whole state as one string: plan names in order, each with its steps and results */
::attribute state get
  expose plans
  out = .MutableBuffer~new
  do name over plans~allIndexes~sort
    p = plans[name]
    out~append(name, ' ', p['done'], ' ', p['kinds']~makeString('L', ','), ' ')
    codes = ''; do c over p['codes']; codes = codes','c~c2x; end
    res = ''; do r over p['results']; res = res','r~c2x; end
    out~append(codes~substr(2)'-', ' ', res~substr(2)'-', ';')
  end
  return out~string
::attribute state set
  expose plans
  use strict arg s
  plans = .Directory~new
  do rec over s~makeArray(';')
    if rec~strip == '' then iterate
    parse var rec name done kinds codes res .
    p = .Directory~new; p['done'] = done
    p['kinds'] = kinds~makeArray(',')
    p['codes'] = .Array~new; do c over codes~strip('T', '-')~makeArray(','); p['codes']~append(c~x2c); end
    p['results'] = .Array~new; do r over res~strip('T', '-')~makeArray(','); p['results']~append(r~x2c); end
    plans[name] = p
  end

/* which requests act on the outside world: a ONCE step */
::method effects
  expose plans
  use strict arg request
  parse var request verb name k .
  if verb \== 'step' | \plans~hasIndex(name) | \k~datatype('W') then return 'NONE'
  p = plans[name]
  if k < 1 | k > p['kinds']~items then return 'NONE'
  if p['kinds'][k] == 'ONCE' then return 'EXTERNAL'
  return 'NONE'

::method handle
  expose plans
  use strict arg request, world
  parse var request verb name rest
  if name == '' | name~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_') > 0 | name~length > 40 then
    return 'refused: a plan name is 1 to 40 letters, digits, - or _'
  select
    when verb == 'define' then return self~define(name, rest)
    when verb == 'step' then return self~step(name, rest~word(1), world)
    when verb == 'status' then do
      if \plans~hasIndex(name) then return 'no plan' name
      p = plans[name]
      return 'plan' name p['done']'/'p['kinds']~items
    end
    when verb == 'resolve' then do
      parse var rest k how .
      if \plans~hasIndex(name) then return 'no plan' name
      p = plans[name]
      if how \== 'done' | k \= p['done'] + 1 then return 'refused: resolve' name p['done'] + 1 'done is the only resolution open'
      p['done'] = k; p['results']~append('resolved by an operator')
      return 'plan' name 'step' k 'resolved done'
    end
    otherwise return 'unknown request' verb '(define, step, status, resolve)'
  end

::method define private
  expose plans
  use strict arg name, body
  kinds = .Array~new; codes = .Array~new
  do part over body~makeArray(' ;; ')
    parse var part kind ':' code
    kind = kind~strip~upper; code = code~strip
    if kind \== 'SAFE', kind \== 'ONCE' then return 'refused' name 'step' kinds~items + 1': kind is SAFE or ONCE, not' kind~left(10)
    if code == '' then return 'refused' name 'step' kinds~items + 1': no code'
    kinds~append(kind); codes~append(code)
  end
  if kinds~items = 0 then return 'refused' name': no steps'
  if plans~hasIndex(name) then do       -- the same definition again is answered, a different one refused
    p = plans[name]
    if p['kinds']~makeString('L', ',') == kinds~makeString('L', ',') & p['codes']~makeString('L', '0a'x) == codes~makeString('L', '0a'x) then
      return 'defined' name kinds~items 'steps (already)'
    return 'refused' name': a plan with that name exists'
  end
  ctx = self~context(.nil)
  do k = 1 to codes~items
    pr = .Proposal~new(ctx, 'plan' name 'step' k, codes[k])
    pr~setFinal(codes[k])
    if pr~problems > 0 then return 'refused' name 'step' k':' pr~problemList~makeString('L', '; ')
  end
  p = .Directory~new; p['done'] = 0; p['kinds'] = kinds; p['codes'] = codes; p['results'] = .Array~new
  plans[name] = p
  return 'defined' name kinds~items 'steps'

::method step private
  expose plans
  use strict arg name, k, world
  if \plans~hasIndex(name) then return 'no plan' name
  p = plans[name]
  if \k~datatype('W') | k < 1 | k > p['kinds']~items then return 'refused: plan' name 'has steps 1 to' p['kinds']~items
  if k <= p['done'] then return 'step' name k 'done earlier:' p['results'][k]
  -- a step answered UNCERTAIN never reached the service: it is still the next step, and the plan waits for it
  if k > p['done'] + 1 then return 'HELD' name 'at step' p['done'] + 1': step' p['done'] + 1 'is not done (if it was answered UNCERTAIN: resolve' name p['done'] + 1 'done, or send it again)'
  ctx = self~context(world)
  pr = .Proposal~new(ctx, 'plan' name 'step' k, p['codes'][k])
  pr~setFinal(p['codes'][k])
  if pr~problems > 0 then return 'FAILED' name 'step' k':' pr~problemList~makeString('L', '; ')
  signal on syntax name failed
  value = pr~run(.ShellPolicy~new('plan-service', .Array~of(.ShellPolicyRule~new(1, 'deny', '*', '*', '*', '*'))))
  signal off syntax
  if value == .nil then value = ''
  else if value~isA(.ShellObject) then value = value~asTable
  value = value~string
  p['done'] = k; p['results']~append(value)
  return 'step' name k p['kinds'][k] 'RAN:' value
failed:
  c = condition('O')
  return 'FAILED' name 'step' k':' (c~code c~message)~strip

/* the objects a step sees; at define time (no world) the same classes, for the check */
::method context private
  use strict arg world
  ctx = .ShellContext~new('plan')
  ctx~provide('store', .PlanStore~new(world))
  ctx~provide('notify', .PlanNotify~new(world))
  return ctx

::class PlanStore public inherit ShellObject
::constant SHELL_HELP "store~read(name) gives the service's durable object (empty when there is none); store~write(name, data) stores one at two sites before the step's result is journalled. Names: letters, digits, - _ . (1 to 100)."
::method init
  expose world
  use strict arg world
::method read
  expose world
  use strict arg name
  if world == .nil then return ''
  return world~read(name)
::method write
  expose world
  use strict arg name, data
  if world == .nil then return .true
  return world~write(name, data)
::method identity
  return 'plan-store'
::method fields
  return .Array~of('identity')

::class PlanNotify public inherit ShellObject
::constant SHELL_HELP "notify~tell(to, text) acts on the outside world: only a ONCE step may call it."
::method init
  expose world
  use strict arg world
::method tell                        -- not send: ProposalCheck refuses ~send (Object~send reaches any method)
  expose world
  use strict arg to, text
  if world == .nil then return .true
  return world~send(to, text)
::method identity
  return 'plan-notify'
::method fields
  return .Array~of('identity')
