/* ShellMiService.cls - NewShell as a service inside an MI (newshell v0.1-dev13)
   Architecture: Tom Dyer (12 December 2026): NewShell used on an MI; the console is
   not on the machine. Coding: Claude (Opus 5.5).

   An MI has no shell and no console. Whoever runs the MI (the RexxOS MI, or the
   grid emulator's MI) keeps one MiShell and hands it each request that reaches the
   MI over the grid: a principal and a proposal (ooRexx code). The MiShell does what
   nsh-agent does on a host, without a process per request:

     sh = .MiShell~new(runtime, policyFile, stateDir)
     a  = sh~answer('sysop', 'return mi~services')
     a['state']   RAN, REJECTED (the check found problems), REFUSED (the policy said
                  no), FAILED (the code raised)
     a['text']    the result as a table, or the problems, or the reason
     a['jobs']    names of the jobs the proposal submitted (plans run on)

   The proposal sees mi (.Mi on this runtime), fs (FileSystem on the MI's root) and
   jobs (this principal's JobBoard). It is checked first (ProposalCheck: only those
   objects, no dot names, no address), then run under the security manager with the
   MI's own policy file, not the process's: several MIs can share one process (the
   emulator's threads mode). Each principal keeps one agent for the MI's life, so its
   jobs carry from one request to the next, and its JobStore is under stateDir.

   Every answer is logged through oorexx_logging: MISHELL principal state lines. */
::requires 'ShellAgent.cls'
::requires 'ShellMi.cls'
::requires 'ShellSecurity.cls'

::class MiShell public
::method init
  expose runtime policyFile stateDir agents answered
  use strict arg runtime, policyFile, stateDir
  agents = .Directory~new
  answered = 0

::method answered
  expose answered
  return answered

::method agentFor private
  expose runtime agents stateDir
  use strict arg principal
  a = agents[principal]
  if a \== .nil then return a
  dir = stateDir'/'principal
  .File~new(dir)~makeDirs
  a = .Agent~new(principal, dir)
  a~provide('mi', .Mi~new(runtime))
  root = .Mi~new(runtime)~context['root']
  if root == .nil | root == '' then root = '/'
  a~provide('fs', .FileSystem~new(root))
  a~restoreJobs
  agents[principal] = a
  return a

::method answer
  expose policyFile answered
  use strict arg principal, code
  ans = .Directory~new
  ans['jobs'] = .Array~new
  if principal~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_') > 0 | principal == '' then do
    ans['state'] = 'REFUSED'; ans['text'] = 'bad principal name'
    return self~done(principal, ans)
  end
  signal on syntax name broken
  agent = self~agentFor(principal)
  code = code~changeStr('0d'x, '')
  p = .Proposal~new(agent, 'grid' principal, code)
  p~setFinal(code)
  if p~problems > 0 then do
    ans['state'] = 'REJECTED'; ans['text'] = p~problemList~makeString('L', '0a'x)
    return self~done(principal, ans)
  end
  policy = .ShellPolicy~load(policyFile)
  agent~usePolicy(policy)                 -- its plans are decided by the same policy
  before = agent~board~jobs~items~items
  signal on syntax name raised
  value = p~run(policy)
  signal off syntax
  do j over agent~board~jobs~items~section(before + 1); ans['jobs']~append(j~name); end
  ans['state'] = 'RAN'
  select
    when value == .nil then ans['text'] = ''
    when value~isA(.ShellObject) then ans['text'] = value~asTable
    otherwise ans['text'] = value~string
  end
  return self~done(principal, ans)
raised:
  c = condition('O')
  if c~code == '98.948' then ans['state'] = 'REFUSED'
  else ans['state'] = 'FAILED'
  ans['text'] = (c~code c~message)~strip
  return self~done(principal, ans)
broken:
  c = condition('O')
  ans['state'] = 'FAILED'; ans['text'] = (c~code c~message)~strip
  return self~done(principal, ans)

::method done private
  expose answered
  use strict arg principal, ans
  answered += 1
  .NewshellLog~event('MISHELL' principal ans['state'] ans['text']~length 'chars' ans['jobs']~items 'job(s)')
  return ans
