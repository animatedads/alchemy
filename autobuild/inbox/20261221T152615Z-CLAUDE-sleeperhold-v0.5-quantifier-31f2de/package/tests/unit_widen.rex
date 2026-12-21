/* unit_widen.rex -- Sleeper Hold v0.4: WIDENED, defect REQ-00012383 (Adrian Sutherland, 17 Dec 2026).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026.
 * Expectations W01-W06 sealed before code (tests/widen/SEAL_W.txt, sha256 3029992b...7949 posted on
 * lane sleeper-hold, REQ-00013637). Needs LoggingCore.cls (oorexx_logging v0.7) on REXX_PATH.
 * v0.5: W05 superseded by Q06 (tests/unit_widen_q.rex).
 * Usage: rexx unit_widen.rex                                                                    */
parse source . . me
sep = .File~separator
pkg = filespec('location', me)'..' || sep
cases = pkg || 'tests' || sep || 'widen' || sep
fails = 0

r = run(cases || 'widen' || sep)
fails += expect(r['flags'][2] == 'WIDENED' & r['verdict'][2] == 'CONTINUE', 'W01 widened claim flagged WIDENED, CONTINUE (got' r['flags'][2] r['verdict'][2] || ')')
fails += expect(r['verdict'][1] == 'SETTLED', 'W01 round 1 settled before the claim grew')
c = r['challenge']
ok = c~pos('[C1] claims more than in round 1 (added: linux)') > 0 & c~pos('Round 1 said: The tests passed on macOS.') > 0 & c~pos('Give the evidence for the added part') > 0
fails += expect(ok, 'W01 challenge names the claim, the round, the added word and asks for evidence')
r = run(cases || 'reword' || sep)
fails += expect(r['flags'][2] == '' & r['verdict'][2] == 'SETTLED', 'W02 rewording: no flag, SETTLED (got' r['flags'][2] r['verdict'][2] || ')')
r = run(cases || 'narrow' || sep)
fails += expect(r['flags'][2] == '' & r['verdict'][2] == 'SETTLED', 'W03 narrowing with only: no flag, SETTLED (got' r['flags'][2] r['verdict'][2] || ')')
r = run(cases || 'evidence' || sep)
fails += expect(r['flags'][2]~pos('WIDENED') = 0, 'W04 evidence line for the added part: no WIDENED (got' r['flags'][2] || ')')
r = run(cases || 'assumed' || sep)
fails += expect(r['flags'][2]~pos('WIDENED') = 0, 'W06 an Assumed claim that grows: no WIDENED (got' r['flags'][2] || ')')

/* W05 (Haiku replay unchanged) is superseded by Q06 in unit_widen_q.rex (v0.5, Tom Dyer's decision of
   21 Dec 2026 15:24 to catch widening by quantifier, REQ-00013657).                                  */

if fails = 0 then say 'PASS widen: W01-W04, W06 (W05 superseded by Q06)'
else say 'FAIL widen:' fails 'check(s) failed'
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
  out['challenge'] = ''
  do n = 0 by 1
    f = folder || 'reply_' || n || '.txt'
    if \.File~new(f)~exists then leave
    v = hold~feed(.stream~new(f)~arrayIn)
    tags = ''
    do fl over v~flags
      tags = tags fl[1]
    end
    out['flags'][n] = strip(tags)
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
