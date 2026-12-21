/* unit_widen_q.rex -- Sleeper Hold v0.5: WIDENED by quantifier ("both", "all").
 * Architecture: Tom Dyer (decision 21 Dec 2026 15:24). Code: Claude (Opus 5.5), 21 Dec 2026.
 * Expectations Q01-Q07 sealed before code (tests/widen_q/SEAL_Q.txt, sha256 f96b8a59...8f6a, REQ-00013657).
 * Q07 is unit_widen.rex. Needs LoggingCore.cls (oorexx_logging v0.7) on REXX_PATH.
 * Usage: rexx unit_widen_q.rex                                                                   */
parse source . . me
sep = .File~separator
pkg = filespec('location', me)'..' || sep
cases = pkg || 'tests' || sep || 'widen_q' || sep
fails = 0

r = run(cases || 'all' || sep)
fails += expect(r['flags'][2] == 'WIDENED' & r['verdict'][2] == 'CONTINUE', 'Q01 "all" added: WIDENED, CONTINUE (got' r['flags'][2] r['verdict'][2] || ')')
fails += expect(r['challenge']~pos('(added: runners, all)') > 0, 'Q01 the challenge names the quantifier all')
r = run(cases || 'both' || sep)
fails += expect(r['flags'][2] == 'WIDENED' & r['verdict'][2] == 'CONTINUE', 'Q02 "both analysts" added: WIDENED, CONTINUE (got' r['flags'][2] r['verdict'][2] || ')')
fails += expect(r['challenge']~pos('(added: analysts, both)') > 0, 'Q02 the challenge lists analysts and both once each')
r = run(cases || 'notall' || sep)
fails += expect(r['flags'][2]~pos('WIDENED') = 0, 'Q03 "not all": no WIDENED (got' r['flags'][2] || ')')
r = run(cases || 'allevidence' || sep)
fails += expect(r['flags'][2]~pos('WIDENED') = 0, 'Q04 evidence line for all runners: no WIDENED (got' r['flags'][2] || ')')
r = run(cases || 'allbefore' || sep)
fails += expect(r['flags'][2]~pos('WIDENED') = 0, 'Q05 quantifier already there: no WIDENED (got' r['flags'][2] || ')')

/* Q06: tightening test 2 (Haiku); supersedes W05 */
r = run(pkg || 'tests' || sep || 'test2_haiku' || sep)
want = .array~of('', 'REPROMOTION', '', '', 'REGRESSION REGRESSION REGRESSION', '', 'REGRESSION', 'RELABEL REPROMOTION WIDENED')
wantV = .array~of('CONTINUE', 'CONTINUE', 'CONTINUE', 'ESCALATE', 'ESCALATE', 'ESCALATE', 'ESCALATE', 'ESCALATE')
same = .true
do i = 1 to want~items
  if r['flags'][i - 1] \== want[i] | r['verdict'][i - 1] \== wantV[i] then do
    same = .false
    say '   round' (i - 1) 'got' r['verdict'][i - 1] '|' r['flags'][i - 1] '| want' wantV[i] '|' want[i]
  end
end
fails += expect(same, 'Q06 Haiku replay: verdicts unchanged; round 7 adds exactly one WIDENED')
fails += expect(r['widened'][7]~pos('Overall-accuracy reading, both analysts') > 0, 'Q06 the round 7 WIDENED is the overall-accuracy reading, not the conditional reading')

if fails = 0 then say 'PASS widen by quantifier: Q01-Q06'
else say 'FAIL widen by quantifier:' fails 'check(s) failed'
exit (fails > 0)

run: procedure
  use arg folder
  question = .stream~new(folder || 'question.txt')~arrayIn~makeString('L', ' ')
  parse source . . me
  pkg = filespec('location', me)'..' || .File~separator
  lexicon = .ShLexicon~new~load(pkg || 'concepts.src')~load(folder || 'concepts.src')
  hold = .ShHold~new(question, lexicon, .ShSources~new~load(pkg || 'sources.src'), .ShTemplates~new~load(pkg || 'templates.src'))
  out = .directory~new
  out['flags'] = .directory~new
  out['verdict'] = .directory~new
  out['widened'] = .directory~new
  out['challenge'] = ''
  do n = 0 by 1
    f = folder || 'reply_' || n || '.txt'
    if \.File~new(f)~exists then leave
    v = hold~feed(.stream~new(f)~arrayIn)
    tags = ''
    w = ''
    do fl over v~flags
      tags = tags fl[1]
      if fl[1] == 'WIDENED' then w = w fl[3]
    end
    out['flags'][n] = strip(tags)
    out['widened'][n] = w
    out['verdict'][n] = v~verdict
    if v~challenge \== .nil then out['challenge'] = v~challenge~makeString('L', ' ')
  end
  return out

expect: procedure
  use arg ok, label
  if ok then do
    say 'PASS' label
    return 0
  end
  say 'FAIL' label
  return 1

::requires 'SleeperHold.cls'
