/* Grid emulator application contract: init/steps/zero/add/compute/report.
 * Deliberately testable without running the multi-node grid. */
signal on syntax name onSyntax
checks=0
rows='37|37|high threshold of proof|UT was imposing a high threshold of proof' || '0a'x || -
     '86|86|corroborative evidence|there is no requirement for corroborative evidence' || '0a'x || -
     '88|86|credibility|credibility' || '0a'x || -
     '93|93|material omission|the paragraph reports material omission' || '0a'x || -
     '99|99|one conclusion|unrelated phrase' || '0a'x || -
     'BADROW'
j=.GridJudgmentAnchorJob~new(rows,2)
call chk j~steps=3,'Six data rows produce three deterministic emulator steps'
call chk j~zero='0 0 0 0','Zero is a four-count additive identity'
part1=j~compute(1); part2=j~compute(2); part3=j~compute(3)
call chk part1='2 0 0 0','Step 1 counts two excerpt matches'
call chk part2='1 1 0 0','Step 2 catches wrong paragraph without erasing valid input'
call chk part3='0 0 1 1','Step 3 distinguishes absent quote from malformed row'
forward=j~add(j~add(part1,part2),part3)
reverse=j~add(part3,j~add(part2,part1))
call chk forward=reverse & forward='3 1 1 1','Associative and commutative aggregate for RTO2 failover replay'
call chk j~report(forward)='EXCERPT-ONLY matches=3 wrong-citation=1 anchor-absent=1 invalid-rows=1 truth-certified=NO','Report cannot imply case merits'
call chk j~add(j~zero,part1)=part1,'Identity stable after replay from initial checkpoint'
call chk j~compute(1)=part1,'Step replay yields byte-identical result'
call chk j~report(forward)=j~report(reverse),'Ordering of parts does not change report'
say 'GRID JUDGMENT JOB CONTRACT:' checks 'PASS, 0 FAIL'
exit 0
chk: procedure expose checks
  use arg ok,label
  checks+=1
  if ok==1 | ok==.true then do; say 'PASS' label; return; end
  say 'FAIL' label; exit 1
onSyntax:
  say 'SYNTAX rc='||rc 'line' sigl ':' condition('D'); exit 2
::requires 'GridJudgmentAnchorJob.cls'
