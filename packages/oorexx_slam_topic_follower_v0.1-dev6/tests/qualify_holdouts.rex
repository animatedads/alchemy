/* The authored stress passages were sealed before lock implementation, not
   training; report precision/coverage for both axes rather than force guesses. */
parse arg boston
m = .TopicModel~load('data',boston)
correct = .table~new
locked = .table~new
do axis over .array~of('subject','register')
  correct[axis] = 0
  locked[axis] = 0
end
n = 0
do row over m~records('tests/context_holdouts.tsv')
  parse var row reg '|' sub '|' text
  s = m~session~observe(text)
  n += 1
  do axis over .array~of('subject','register')
    c = s~context(axis)
    expect = sub
    if axis == 'register' then expect = reg
    say 'STRESS' n axis expect c~state c~node~id c~support format(c~probability,1,4)
    if c~state == 'LOCKED' then do
      locked[axis] += 1
      if c~node~id == expect then correct[axis] += 1
    end
  end
end
do axis over .array~of('subject','register')
  say 'STRESS_SUMMARY' axis 'correct/locked/total' correct[axis] locked[axis] n
end
/* Regression floor from the first execution of the presealed passages. */
if correct['subject'] <> locked['subject'] | correct['register'] <> locked['register'] then exit 1
if correct['subject'] < 10 | correct['register'] < 10 then exit 1
exit 0
::requires 'TopicFollower.cls'
