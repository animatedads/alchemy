/* GridJudgmentAnchorJob/0.1 -- estate emulator Grid Job contract.
 * Self-contained deterministic aggregate. Public/synthetic data only.
 * JOB input rows: source-paragraph|claimed-paragraph|exact-anchor|excerpt.
 * The class has no network, local disk, secret, or global mutable state.
 * Each step returns only counts. It does NOT return a case decision.
 */
::class GridJudgmentAnchorJob public
::method init
  expose lines rows
  use strict arg data, rows
  if \datatype(rows,'W') | rows<1 then raise syntax 93.900 array('INVALID_STEP_ROWS')
  lines=.array~new
  do l over data~makeArray('0a'x)
    l=l~strip('T','0d'x)
    if l\='' then lines~append(l)
  end
::method steps
  expose lines rows
  return (lines~items+rows-1)%rows
::method zero
  return '0 0 0 0'
::method add
  use strict arg a,b
  numeric digits 30
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2)) -
    (word(a,3)+word(b,3)) (word(a,4)+word(b,4))
::method compute
  expose lines rows
  use strict arg k
  if \datatype(k,'W') | k<1 | k>self~steps then raise syntax 93.900 array('INVALID_STEP')
  matched=0; wrong=0; absent=0; invalid=0
  do i=(k-1)*rows+1 to min(k*rows,lines~items)
    line=lines[i]
    /* A simple transport fixture, not a general CSV parser: exactly four fields. */
    if line~countStr('|')\=3 then do
      invalid+=1
      iterate
    end
    parse var line p '|' cited '|' anchor '|' excerpt
    if p='' | cited='' | anchor='' | excerpt='' then do
      invalid+=1
      iterate
    end
    if p\=cited then wrong+=1
    else if pos(anchor,excerpt)=0 then absent+=1
    else matched+=1
  end
  return matched wrong absent invalid
::method report
  use strict arg total
  return 'EXCERPT-ONLY matches='word(total,1) -
    'wrong-citation='word(total,2) 'anchor-absent='word(total,3) -
    'invalid-rows='word(total,4) 'truth-certified=NO'
