/* Plan42 estate-emulator admission probe, pure ooRexx; no host calls.
   Implements rexxos_grid_emulator JOB ABI (init/steps/compute/zero/add/report).
   Architecture: Tom Dyer. Test adapter: ChatGPT (GPT-6). */
::class Plan42EstateJob public
::method init
  use strict arg data, rows
::method steps
  return 5
::method zero
  return 0
::method add
  use strict arg a, b
  return a+b
::method compute
  use strict arg k
  svc = .AlchemyPlan42Service~new(.nil)
  select
    when k == 1 then return svc~version == 'plan42.integration/0.1'
    when k == 2 then return svc~intentions~items == 5
    when k == 3 then do
      r = svc~inspect('bad;path')
      return r~at('status') == 'input-refused'
    end
    when k == 4 then do
      r = svc~compile('file.json','oorexx','bad;path')
      return r~at('status') == 'input-refused'
    end
    when k == 5 then do
      r = svc~nativePlan('bad;path','standalone')
      return r~at('status') == 'input-refused'
    end
    otherwise return 0
  end
::method report
  use strict arg total
  if total == 5 then return 'Plan42 facade 5/5 no dispatch'
  return 'Plan42 facade FAIL ' || total || '/5'
::requires 'plan42/AlchemyPlan42Service.cls'
