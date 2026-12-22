/* claim_diff.rex - read a story and compare two of its lines as claims     */
/* (v0.65). Prints one line: the verdict from .BostonClaims~compare, e.g.   */
/* "WIDENED at: adds linux". Exit 0 for SAME, 1 for any difference, 2 for   */
/* a line that does not read as one proposition.                            */
/* Usage: rexx claim_diff.rex story.txt oldLine newLine [vocab=DIR]         */
/*   story.txt may hold situation lines before the claims ("MacOS was an    */
/*   operating system."); cast.words beside it lists names, as elsewhere.   */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
how = bostonFastCrypto()
if how~word(1) == 'native' then .error~lineout('crypto:' how)
parse arg file oldL newL opts
if file == '' | \datatype(oldL, 'W') | \datatype(newL, 'W') then do
  say 'usage: rexx claim_diff.rex story.txt oldLine newLine [vocab=DIR]'
  exit 2
end
vocab = filespec('L', file)
if vocab == '' then vocab = '.'
do opt over opts~subWords
  if opt~caselessStartsWith('vocab=') then vocab = opt~substr(7)
end
rd = .Reader~new(vocab)
rd~readFile(file)
r = .BostonReading~new(rd)
po = propOf(r, oldL)
pn = propOf(r, newL)
if po == '' | pn == '' then do
  say 'UNREAD: line' oldL 'or' newL 'is not one proposition'
  exit 2
end
d = .BostonClaims~compare(r, po, pn)
say d['text']
if d['verdict'] == 'SAME' then exit 0
exit 1

/* the one proposition a line reads as, or '' */
propOf: procedure
  use arg r, n
  do l over r~tree['lines']
    if l['line'] \= n then iterate
    if \l~hasIndex('read') then return ''
    if l['read']~items \= 1 then return ''
    ref = l['read'][1]['ref']
    if \ref~isA(.BostonRef) then return ''
    if ref~kind \== 'proposition' then return ''
    return ref~id
  end
  return ''

::requires 'reader.cls'
::requires 'reading.cls'
::requires 'claims.cls'
::requires 'boston_crypto.cls'
