/* The map is symbolic, not an acoustic model. Test exact slot preservation,
   ambiguity, mutation boundaries, hard evidence and complete GB coverage. */
numeric digits 18
p=.PhonomPredictor~new('model-gb')
call check p~accentProfile == .nil,'explicit load required'
call check rejects(p,'none'),'no implicit accent'
rp=p~loadAccentProfile('accents/en-GB-RP.tsv')
call check rp == p~accentProfile & rp~modelProfile == p~profileId,'native profile identity'
call check p~wordToPhonemes('  British  ')[1] == 'B R IH T IH SH','case-normalised canonical word'
call check p~wordToPhonemes('wugzzzz')~items = 0,'unknown word not fabricated'
call check p~wordToAllophones('wugzzzz')~items = 0,'unknown allophones not fabricated'
call check p~wordToAllophones('british')[1]~allophones == 'B R IH T IH SH','conservative lexical T'
glottal=p~loadAccentProfile('accents/en-GB-glottal-variants.tsv')
v=p~wordToAllophones('british')[1]
call check v~accent == glottal & v~word == 'british','pronunciation is native object'
call check v~phonemes == 'B R IH T IH SH' & v~allophones == 'B R IH T|Q IH SH','glottal alternative'
call check v~string == v~allophones,'normal object display'
call check p~wordToAllophones('british',rp)[1]~allophones == 'B R IH T IH SH','per-call profile override'
call check p~accentProfile == glottal,'override not mutation'
call check p~wordToPhonemes('british',rp)[1] == v~phonemes,'same matching canonical model'
call check p~allophoneToPhonemes('Q')[1] == 'T','hypothesised glottal T'
call check p~allophonesToPhonemes('B R IH Q|T IH SH') == v~phonemes,'duplicate parent collapsed'
call check p~allophonesToPhonemes('pʰ ɪ n') == 'P IH N','UTF-8 IPA token explicitly admitted'
call check p~allophonesToPhonemes('b ɹ ɪ Q ɪ ʃ') == v~phonemes,'tokenised British IPA'
call check glottal~display('P_ASP') == 'pʰ','explicit display'
call check p~wordToAllophones('pin')[1]~allophones == 'P|P_ASP IH N','initial aspiration hypothesis'
call check p~wordToAllophones('spin')[1]~allophones == 'S P|P_UNASP IH N','post-S unaspirated hypothesis'
call check p~wordToAllophones('milk')[1]~allophones == 'M IH L|L_DARK K','pre-consonantal dark L'
call check p~phonemeToAllophones('L','#','UH')[2] == 'L_CLEAR','literal left/right contexts'
call check p~wordToAllophones('bath')[1]~phonemes == 'B AA TH','RP contrast not altered by allophone mapping'
call check p~predictAllophones(.nil,'B R IH Q IH SH','',5,'COMPLETE')[1]['WORD'] == 'british','full allophone word prediction'
call check p~predictAllophones(.nil,'B R IH Q IH SH','999',5,'COMPLETE','COMPLETE')~items = 0,'contradictory T9 stays impossible'
a=p~predictAllophones('the','pʰ IH','',5)
b=p~predict('the','P IH','',5)
call same a,b
call same p~predictAllophones('the','','',5),p~predict('the','','',5)
call check rejects(p,'unknown'),'opaque acoustic variant is not a symbol'
call check rejects(p,'rawglottal'),'raw glottal onset not automatically T'
call check rejects(p,'silence'),'silence not silently removed'
call check rejects(p,'alternatives'),'empty slot rejected'
call check rejects(p,'foreign'),'wrong model profile rejected'
call check p~accentProfile == glottal,'failed load atomic'
a=glottal~parentCodes('Q')
a[1]='D'
call check glottal~parentCodes('Q')[1] == 'T','parent array defensive copy'
b=p~phonemeToAllophones('P','#','IH')
b[2]='D'
call check p~phonemeToAllophones('P','#','IH')[2]=='P_ASP','emission array defensive copy'

/* Test all supplied British dictionary pronunciations through both profiles. */
count=0
f=.stream~new('model-gb/words.tsv')
if f~open('READ') \== 'READY:' then exit 2
tab='09'x
do while f~lines > 0
  line=f~linein
  if line == '' then iterate
  parse var line w (tab) prior (tab) keys (tab) prons
  canonical=p~wordToPhonemes(w)
  call check canonical~toString('L','|') == prons,'all dictionary variants retained'
  do profile over .array~of(rp,glottal)
    produced=p~wordToAllophones(w,profile)
    call check produced~items == canonical~items,'allophone variant count'
    do i=1 to produced~items
      q=produced[i]
      call check q~phonemes == canonical[i] & q~accent == profile,'native pronunciation provenance'
      call check profile~canonicalise(q~allophones) == q~phonemes,'exact GB round trip'
      count+=1
    end
  end
end
f~close
say 'GB_ACCENT_ROUNDTRIPS='count
call check count = 32048,'both complete GB profiles'
/* Cross-profile mismatches and ambiguity for the flap in the US example. */
us=.PhonomPredictor~new('model','accents/en-US-flap-variants.tsv')
flap=us~accentProfile
call check flap~modelProfile == 'en-US-CMU','US model binding'
call check us~allophoneToPhonemes('FLAP')~toString('L','|') == 'T|D','flap retains both parents'
call check us~allophonesToPhonemes('b ɛ ɾ ɝ') == 'B EH T|D ER','IPA ambiguity'
call check us~wordToAllophones('better')[1]~allophones == 'B EH T|FLAP ER','flap output hypothesis'
call check us~wordToPhonemes('better')[1] == 'B EH T ER','canonical US unchanged'
call same us~predictAllophones(.nil,'B EH FLAP ER','',10,'COMPLETE'),us~predict(.nil,'B EH T|D ER','',10,'COMPLETE')
call check rejects(us,'british'),'foreign profile load'
call check rejects(p,'cross',flap),'foreign supplied profile'
call check rejects(us,'cross',rp),'foreign supplied profile UC'
call check rejects(p,'usflap'),'unadmitted foreign allophone'

/* Malformed, user-supplied profile files from fixture directory. */
use arg fixtureDir
do name over .array~of('bad-parent','bad-emit','bad-selector','duplicate','canonical-redefinition','missing-header','malformed','foreign-model')
  call check rejects(p,'fixture',fixtureDir'/'name'.tsv'),'invalid profile:' name
  call check p~accentProfile == glottal,'failed reload preserves prior profile'
end
custom=p~loadAccentProfile(fixtureDir'/custom.tsv')
call check custom~id == 'custom-local' & p~allophonesToPhonemes('speaker42_t') == 'T','explicitly admitted custom opaque token'
call check p~wordToAllophones('british')[1]~allophones == 'B R IH T|speaker42_t IH SH','custom rule loaded, no code changes'
say 'PHONOM_ACCENT_API_PASS'
exit 0
same: procedure
  use strict arg a,b
  call check a~items == b~items,'candidate count'
  do i=1 to a~items
    call check a[i]['WORD'] == b[i]['WORD'] & a[i]['SCORE'] == b[i]['SCORE'] & a[i]['PHONES'] == b[i]['PHONES'],'identical canonical rank'
  end
  return
check: procedure
  use strict arg ok,msg
  if \ok then do
    say 'FAIL:' msg
    exit 1
  end
  return
rejects: procedure
  use strict arg predictor,kind,extra=.nil
  signal on syntax name rejected
  select
    when kind == 'none' then a=predictor~allophonesToPhonemes('T')
    when kind == 'unknown' then a=predictor~allophonesToPhonemes('T__prototype_unknown')
    when kind == 'rawglottal' then a=predictor~allophonesToPhonemes('ʔ')
    when kind == 'silence' then a=predictor~allophonesToPhonemes('SIL')
    when kind == 'alternatives' then a=predictor~allophonesToPhonemes('T||D')
    when kind == 'foreign' then a=predictor~loadAccentProfile('accents/en-US-flap-variants.tsv')
    when kind == 'british' then a=predictor~loadAccentProfile('accents/en-GB-RP.tsv')
    when kind == 'cross' then a=predictor~wordToAllophones('water',extra)
    when kind == 'usflap' then a=predictor~allophoneToPhonemes('FLAP')
    when kind == 'fixture' then a=predictor~loadAccentProfile(extra)
    otherwise return .false
  end
  return .false
rejected:
  return .true
::requires 'PhonomPredictor.cls'
