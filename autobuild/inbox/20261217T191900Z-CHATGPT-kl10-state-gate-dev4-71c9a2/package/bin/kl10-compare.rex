/* Offline architectural replay checkpoint comparison, not a guest boot. */
parse arg a b
if a='' | b='' then do
  say 'usage: rexx bin/kl10-compare.rex authentic.kl10state candidate.kl10state'
  exit 2
end
numeric digits 30
signal on syntax name invalid
c=.KL10StateGate~new~compare(a,b)
say 'STATUS' c['status']
say 'DIFFERENCES' c['differenceCount']
if c['status']='DIVERGED' then do
  do line over c['differences']
    say line
  end
  do line over .KL10StateGate~new~explain(c)
    say 'DETAIL' line
  end
  exit 1
end
say 'MEMSHA256: independently verified against canonical PAGE/WORD text.'
say 'WARNING: integrity-checked candidate only; authentic replay, guest provenance and attachments NOT qualified.'
exit 0
invalid:
say 'REFUSED:' condition('D')
exit 3
::requires '../src/KL10StateGate.cls'
