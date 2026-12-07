/* Contract fixed before implementation: lexical gating must not gate senses.
   The model uses live concept objects and independent subject/register axes. */
parse arg boston
m = .TopicModel~load('data',boston)
checks = 0
fails = 0
neutral = m~session
call check neutral~context('subject')~state == 'UNKNOWN', 'empty subject'
call check neutral~context('register')~state == 'UNKNOWN', 'empty register'
call check neutral~context('subject')~node == .nil, 'unknown does not choose a node'
s = m~session~observe('military')
call check s~context('subject')~state == 'TRACKING', 'one word cannot lock prediction'
call check s~senses('engagement')[1]~concept == m~concepts['battle'], 'one cue can still resolve sense'
call check s~senses('engagement')[1]~probability > 0.8, 'sense inference not gated'
call check sameScores(s,neutral), 'single cue leaves lexical scores neutral'
call check s~rawWordScore('combat') > neutral~rawWordScore('combat'), 'raw topic signal independently observable'
s~observe('military xyz military xyz military xyz military xyz military')
call check s~context('subject')~state \== 'LOCKED', 'repetition cannot create distinct support'
call check s~context('subject')~support == 1, 'one distinct cue despite repetition'
call check sameScores(s,neutral), 'repeat cue still neutral'
s = m~session~observe('military commander army combat infantry troops armed conflict')
ctx = s~context('subject')
call check ctx~state == 'LOCKED', 'sustained military context locks'
call check ctx~node == m~nodes['warfare'], 'lock is actual topic object'
call check ctx~support >= 3, 'distinct supporting cues'
call check s~wordScore('combat') > neutral~wordScore('combat'), 'locked context raises word probability'
call check s~wordScore('wedding') < neutral~wordScore('wedding'), 'locked context reduces other topic likelihood'
old = s~context('subject')
oldEvidence = s~evidence
s~predictVocabulary('eng',5)
call check s~evidence == oldEvidence, 'prediction does not acquire evidence'
call check s~context('subject') == old, 'prediction does not change context snapshot'
s~observe('bride wedding groom ceremony marriage vows ring reception family')
call check s~context('subject')~state == 'LOCKED' & s~context('subject')~node == m~nodes['marriage'], 'sustained opposite topic replaces lock'
call check old~node == m~nodes['warfare'], 'previous immutable snapshot remains intact'
call check s~senses('engagement')[1]~concept == m~concepts['betrothal'], 'switch selects marriage sense'
call check s~wordScore('wedding') > neutral~wordScore('wedding'), 'switch changes lexical likelihood'
s = m~session
s~observeConcept(m~concepts['military-personnel'])
call check s~context('subject')~state == 'TRACKING', 'single direct concept influences meanings but not lock'
call check s~context('register')~state == 'UNKNOWN', 'no register inferred by concept observation'
call check s~senses('engagement')[1]~concept == m~concepts['battle'], 'direct concept still influences senses'
call check sameScores(s,neutral), 'single concept predicts neutral lexical likelihood'
s = m~session~observe('receiver client MUST discard malformed packet header octets protocol transport connection')
call check s~context('subject')~state == 'LOCKED' & s~context('subject')~node == m~nodes['protocols'], 'subject lock protocols'
call check s~context('register')~state == 'LOCKED' & s~context('register')~node == m~nodes['rfc'], 'distinct register lock rfc'
s = m~session~observe('xyzquux glorp blorf frump plib the a in')
call check s~context('subject')~state == 'UNKNOWN', 'unknown/function words not invented evidence'
call check sameScores(s,neutral), 'unknown stream remains neutral'
say 'CONTEXT_CHECKS' checks 'FAILED' fails
exit (fails > 0)
check:
  use strict arg ok, label
  checks += 1
  if \ok then do
    say 'FAIL:' label
    fails += 1
  end
  return
sameScores: procedure
  use strict arg a,b
  do token over .array~of('combat','wedding','authentication','the','engagement','xyzquux')
    if a~wordScore(token) \== b~wordScore(token) then return .false
  end
  return .true
::requires 'TopicFollower.cls'
