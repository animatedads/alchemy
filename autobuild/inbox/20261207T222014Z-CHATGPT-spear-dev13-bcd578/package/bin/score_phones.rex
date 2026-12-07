/* Phone error against caption pronunciations, not manual phone truth.
   OOV caption words contribute no phones and are counted separately. */
parse arg dictionary vtt phoneticFile expectedMs
if dictionary=='' | vtt=='' | phoneticFile=='' | \datatype(expectedMs,'W') then exit 2
numeric digits 18
cues=.SpearCaption~read(vtt)
d=.SpearCaption~annotate(cues,dictionary)
ref=.array~new; hyp=.array~new; oov=0; nwords=0
do c over cues
  oov+=c['OOV']; nwords+=words(c['NORM'])
  do i=1 to words(c['PHONES'])
    ref~append(word(c['PHONES'],i))
  end
end
groups=.SpearPhoneFile~read(phoneticFile,expectedMs)
do g over groups
  do ph over g[3]
    hyp~append(ph)
  end
end
if ref~items=0 then exit 3
s=SpearPhoneErrors(ref,hyp)
say 'REFERENCE_PHONES' ref~items 'PREDICTED_PHONES' hyp~items 'REFERENCE_WORDS' nwords 'DICTIONARY_OOV_WORDS' oov
say 'SUBSTITUTIONS' s[1] 'DELETIONS' s[2] 'INSERTIONS' s[3] 'PER' s[5]/s[4]
::requires 'lib/caption.cls'
::requires 'lib/phonetic.cls'
