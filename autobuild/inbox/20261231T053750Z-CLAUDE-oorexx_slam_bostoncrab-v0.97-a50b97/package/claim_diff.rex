/* claim_diff.rex - read a story and compare two of its lines as claims     */
/* (v0.65). Prints one line: the verdict from .BostonClaims~compare, e.g.   */
/* "WIDENED at: adds linux". Exit 0 for SAME, 1 for any difference, 2 for   */
/* a line that does not read whole as one proposition.                      */
/* Usage: rexx claim_diff.rex story.txt oldLine newLine [vocab=DIR] [quiet] */
/*   story.txt may hold situation lines before the claims ("MacOS was an    */
/*   operating system."); cast.words beside it lists names, as elsewhere.   */
/*   quiet (v0.74): say nothing; write out/claim.words beside story.txt,    */
/*   for a program that calls it in its own process (BostonMcp.cls).        */
/* v0.74: a line that is only partly read is UNREAD too. Before, the part   */
/* that was read was compared, and what was unread was not said.            */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5); v0.74 Claude (Fable 5.2). */
how = bostonFastCrypto()
parse arg file oldL newL opts
quiet = .false
vocab = filespec('L', file)
if vocab == '' then vocab = '.'
do opt over opts~subWords
  if opt~caselessStartsWith('vocab=') then vocab = opt~substr(7)
  else if opt~lower == 'quiet' then quiet = .true
end
if how~word(1) == 'native' then if \quiet then .error~lineout('crypto:' how)
if file == '' | \datatype(oldL, 'W') | \datatype(newL, 'W') then do
  if \quiet then say 'usage: rexx claim_diff.rex story.txt oldLine newLine [vocab=DIR] [quiet]'
  exit 2
end
rd = .Reader~new(vocab)
rd~readFile(file)
r = .BostonReading~new(rd)
lo = lineOf(r, oldL)
ln = lineOf(r, newL)
d = .nil
if lo['PROP'] \== '' & ln['PROP'] \== '' then d = .BostonClaims~compare(r, lo['PROP'], ln['PROP'])
if quiet then do
  dir = filespec('L', file)
  if dir == '' then dir = '.' || .File~separator
  call SysMkDir dir'out'
  o = .Stream~new(dir'out' || .File~separator || 'claim.words')~~open('write replace')
  o~lineout('-- claim.words: Boston Crab claim comparison for programs. Fields split by |.')
  o~lineout('-- read|yes or no    line|old or new|n|read|proposition|said    line|old or new|n|unread|why')
  o~lineout('-- situation|n|unread|why    verdict|VERDICT|role|text (only when both claims were read whole)')
  if d == .nil then o~lineout('read|no')
  else o~lineout('read|yes')
  call put 'old', oldL, lo
  call put 'new', newL, ln
  do l over r~tree['lines']
    if l['line'] = oldL | l['line'] = newL then iterate
    if l~hasIndex('unread') then do u over l['unread']
      o~lineout('situation|'l['line']'|unread|'u)
    end
  end
  if d \== .nil then o~lineout('verdict|'d['verdict']'|'d['role']'|'d['text'])
  o~close
end
if d == .nil then do
  if \quiet then say 'UNREAD: line' oldL 'or' newL 'is not one proposition read whole'
  exit 2
end
if \quiet then say d['text']
if d['verdict'] == 'SAME' then exit 0
exit 1

put:
  use arg pw, pn, pl
  if pl['PROP'] \== '' then o~lineout('line|'pw'|'pn'|read|'pl['PROP']'|'pl['SAID'])
  else o~lineout('line|'pw'|'pn'|unread|'pl['WHY'])
  return

/* a line of the reading: PROP the one proposition it reads as whole ('' if
   it is not), SAID what was said back, WHY when it is not */
lineOf: procedure
  use arg r, n
  out = .Directory~new
  out['PROP'] = ''
  out['SAID'] = ''
  out['WHY'] = 'no such line'
  do l over r~tree['lines']
    if l['line'] \= n then iterate
    if l~hasIndex('unread') then do
      why = ''
      do u over l['unread']
        if why \== '' then why = why' / '
        why = why || u
      end
      out['WHY'] = why
      return out
    end
    out['WHY'] = 'not one sentence'
    if \l~hasIndex('read') then return out
    if l['read']~items \= 1 then return out
    ref = l['read'][1]['ref']
    if \ref~isA(.BostonRef) then return out
    if ref~kind \== 'proposition' then return out
    out['PROP'] = ref~id
    out['SAID'] = l['read'][1]['said']
    out['WHY'] = ''
    return out
  end
  return out

::requires 'reader.cls'
::requires 'reading.cls'
::requires 'claims.cls'
::requires 'boston_crypto.cls'
