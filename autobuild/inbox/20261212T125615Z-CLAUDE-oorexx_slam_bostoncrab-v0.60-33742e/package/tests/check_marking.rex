/* check_marking.rex - the realiser's markers change no text (v0.43).     */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/* usage: rexx tests/check_marking.rex <story dir> ...                     */
/* For every proposition: the sentence said with markers, markers removed, */
/* is the sentence said without them; every segment's words are in it.     */
parse arg dirs
fails = 0
n = 0
do d over dirs~subWords
  rd = .Reader~new(d)
  rd~readFile(d'/story.txt')
  r0 = .Realiser~new(rd)
  r1 = .Realiser~new(rd)
  r1~marking = .true
  do id over rd~order
    p = rd~props[id]
    a = r0~sentence(p)
    b = r1~sentence(p)
    n = n + 1
    if r1~plain(b) \== a then do
      fails = fails + 1
      say 'FAIL' d id': "'a'" became "'r1~plain(b)'"'
      iterate
    end
    t = ''
    do sg over r1~segments(b)
      t = t||sg['SEP']||sg['TEXT']
    end
    /* spaces after the last run are dropped */
    if t \== a~strip('T') then do
      fails = fails + 1
      say 'FAIL' d id': segments give "'t'" for "'a'"'
    end
  end
end
say 'check_marking:' n 'sentences,' fails 'failed'
if fails > 0 then exit 1
exit 0
::requires 'reader.cls'
::requires 'realiser.cls'
