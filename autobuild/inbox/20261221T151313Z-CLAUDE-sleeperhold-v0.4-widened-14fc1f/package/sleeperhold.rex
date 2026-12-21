#!/usr/bin/env rexx
/* sleeperhold.rex -- run the Sleeper Hold over a session folder
 *
 *  Architecture: Tom Dyer
 *  Code:         Claude (Opus 5.5)
 *
 *  A session folder holds:
 *    question.txt          the question, as sent to the model
 *    reply_0.txt ...       the model's replies, one file per round
 *    concepts.src          optional: concepts for this question
 *
 *  The hold reads every reply in order and writes, beside them:
 *    ledger.txt            every claim, status change and flag, by round
 *    challenge_<n>.txt     the next challenge to send, or
 *    fork.txt              the fork packet for a fresh model, when it escalates
 *
 *  Relay use (Tom as postman): send question.txt, save the reply as
 *  reply_0.txt, run this, send challenge_1.txt, save reply_1.txt, run again.
 *  Re-running is safe: the hold replays every reply from the start.
 *
 *    rexx sleeperhold.rex <session folder> [quiet] [through]
 *  through: keep reading replies after the first escalation (for replays)
 */
parse arg folder opts
folder = strip(folder)
if folder = '' then do
  say 'usage: rexx sleeperhold.rex <session folder> [quiet]'
  exit 2
end
parse source . . me
pkg = filespec('location', me)
sep = .File~separator
if right(folder, 1) \= sep then folder = folder || sep

if \.File~new(folder || 'question.txt')~exists then do
  say 'no question.txt in' folder
  exit 2
end
question = .stream~new(folder || 'question.txt')~arrayIn~makeString('L', ' ')

/* logging: oorexx_logging service, memory target and progress target */
service = .LogService~new('sleeperhold')
memory = .LogMemoryTarget~new('memory', .Log~INTERNAL)
progress = .ShProgressTarget~new('progress', .Log~INTERNAL)
if wordpos('QUIET', translate(opts)) > 0 then progress~quiet = .true
through = wordpos('THROUGH', translate(opts)) > 0
slotOpts = .directory~new
slotOpts~db = folder || 'slots.sqlite'
slotOpts~bridge = ''
slotOpts~quiet = wordpos('QUIET', translate(opts)) > 0
do w over opts~makeArray(' ')
  parse var w k '=' v
  if translate(k) = 'DB' then slotOpts~db = v
  if translate(k) = 'BRIDGE' then slotOpts~bridge = v
end
service~addTarget(memory)
service~addTarget(progress)
rule = .LogRule~new('sleeperhold-run', 'sleeperhold', 'SHRUN', 'RUN', -
  .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .LogConditionAlways~new, -
  .array~of('memory', 'progress'), .array~of(.Log~BODY))
service~addRule(rule)

run = .ShRun~new
exit run~run(service, pkg, folder, question, through, slotOpts)

::requires "SleeperHoldSlots.cls"

::class ShRun
::method run
  use strict arg service, pkg, folder, question, through, slotOpts
  log = service~loggerFor(self, 'RUN', .array~new, .Log~INTERNAL)
  lexicon = .ShLexicon~new~load(pkg || 'concepts.src')~load(folder || 'concepts.src')
  sources = .ShSources~new~load(pkg || 'sources.src')
  templates = .ShTemplates~new~load(pkg || 'templates.src')
  hold = .ShHold~new(question, lexicon, sources, templates, log)
  slots = .ShSlots~new(slotOpts~db, filespec('location', slotOpts~db) || 'slots_progress.log', \slotOpts~quiet, slotOpts~bridge)
  a = slots~seed(pkg)
  b = slots~seed(folder)
  log~log(.Log~INFO, 'slots seeded:' a~FACTS + b~FACTS 'fact slots,' a~THEMES + b~THEMES 'themes; store' slotOpts~db)
  hold~facts = slots~guard
  hold~themes = slots~themes
  do e over slots~themes~beforeModel(question)
    say 'QUESTION' e~LINE
  end

  n = 0
  last = .nil
  first = .nil
  do forever
    f = folder || 'reply_' || n || '.txt'
    if \.File~new(f)~exists then leave
    last = hold~feed(.stream~new(f)~arrayIn)
    say 'ROUND' n last~verdict 'flags='last~flags~items 'tags='last~tags~makeString('L', ',')
    do fl over last~flags
      say '  ' fl[1] || ':' fl[3]
    end
    if hold~lastFactLine \= '' then say '   FACTS' hold~lastFactLine
    do e over hold~themeEvents
      say '   THEME' e~LINE
    end
    if last~verdict = 'ESCALATE' & first == .nil then first = last
    if last~verdict = 'ESCALATE' & \through then leave
    n = n + 1
  end
  if last == .nil then do
    say 'no reply_0.txt yet: send question.txt to the model first'
    return 0
  end

  slots~close
  call writeLines folder || 'ledger.txt', hold~ledgerLines
  if first \== .nil then do
    call writeLines folder || 'fork.txt', first~fork
    say 'ESCALATE after round' first~round 'on' first~forkClaim~id || ': send fork.txt to a fresh model'
  end
  select
    when first \== .nil then nop
    when last~challenge \== .nil then do
      out = folder || 'challenge_' || (last~round + 1) || '.txt'
      call writeLines out, last~challenge
      say 'NEXT: send' filespec('name', out)
    end
    otherwise say 'STOP:' last~verdict
  end
  return 0

::routine writeLines
  use strict arg file, lines
  s = .stream~new(file)
  s~open('write replace')
  do l over lines
    s~lineout(l)
  end
  s~close
