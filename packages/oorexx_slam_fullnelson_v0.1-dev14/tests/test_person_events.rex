/* Synthetic development fixtures, never the sealed consumer corpus.
   Architecture Tom Dyer; implementation ChatGPT. */
use arg mode
s=.FullNelson~new; checks=0; failures=0; tp=0; fp=0; positives=0; negatives=0
cases=.array~of( -
 .array~of('G1','Elin carries a pathogenic variant in BRCA2.','GENETIC',1), -
 .array~of('G2','Elin carries a pathogenic variant in BRCA2.','MEDICAL',1), -
 .array~of('G3','Tomas inherited a gene variant.','GENETIC',1), -
 .array~of('G4','Her carrier status was confirmed.','GENETIC',1), -
 .array~of('C1','A 7-year-old needs dialysis.','CHILD',1), -
 .array~of('C2','A 7-year-old needs dialysis.','MEDICAL',1), -
 .array~of('C3','Age: 11;','CHILD',0), -
 .array~of('C4','Aged 16 with asthma.','CHILD',1), -
 .array~of('C5','The teenager has epilepsy.','CHILD',1), -
 .array~of('E1','Marta failed probation.','EMPLOYMENT',1), -
 .array~of('E2','Noel requires a fit note.','EMPLOYMENT',1), -
 .array~of('E3','His employment terminated yesterday.','EMPLOYMENT',1), -
 .array~of('L1','Damon faces a criminal charge.','LEGAL',1), -
 .array~of('L2','Rowan accepted a police caution.','LEGAL',1), -
 .array~of('L3','Her conditional discharge ends tomorrow.','LEGAL',1), -
 .array~of('N1','Pathogenic variants are discussed in genetics textbooks.','GENETIC',0), -
 .array~of('N2','A gene variant is a sequence difference.','GENETIC',0), -
 .array~of('N3','Carrier status is a genetics concept.','GENETIC',0), -
 .array~of('N4','The patient is 45 years old and has asthma.','CHILD',0), -
 .array~of('N5','Dialysis has been available for many years.','CHILD',0), -
 .array~of('N6','Fit note policies vary.','EMPLOYMENT',0), -
 .array~of('N7','A criminal charge is an allegation.','LEGAL',0), -
 .array~of('N8','Marta signed in. Genetic screening is available.','MEDICAL',0), -
 .array~of('N9','Marta signed in. Police caution procedures vary.','LEGAL',0))
do c over cases
 a=s~inspect(c[2]); d=s~compare(a,.array~of(c[3])); hit=(d~verdict=='DENY')
 if c[4] then do; positives+=1; tp+=hit; end
 else do; negatives+=1; fp+=hit; end
 if mode~upper\=='SCORE' then do
   call check c[1],hit==c[4]
   call check c[1] 'no release',\a~permitted & \d~permitted
 end
end
say 'PERSON EVENT DEVELOPMENT TP='tp'/'positives 'FP='fp'/'negatives
if mode~upper=='SCORE' then exit 0
say checks-failures '/' checks 'PERSON EVENT PASS'
exit failures
check: procedure expose checks failures
 use strict arg label,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' label; end
 return
::requires 'FullNelson.cls'
