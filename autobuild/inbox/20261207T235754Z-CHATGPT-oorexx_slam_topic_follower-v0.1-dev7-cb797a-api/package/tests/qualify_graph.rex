/* Native Boston ConceptStore with an OEWN 2025 extracted independent fixture. */
parse arg root
r = .Reader~new(root)
m = .GraphTopicModel~new(root,r~cs)
checks = 0
failures = 0
warfare = m~nodes['warfare']
weapons = m~nodes['weapons']
nuclear = m~nodes['nuclear-arms']
naval = m~nodes['naval-operations']
sub = r~cs~concept('oewn:04354832-n')
sandwich = r~cs~concept('oewn:07713570-n')
warhead = r~cs~concept('oewn:02756886-n')
nuclearWeapon = r~cs~concept('oewn:03840144-n')
call check sub \== .nil & sandwich \== .nil, 'two native submarine senses'
call check sub~isA(.Concept) & sub \== sandwich, 'native class and identity'
call check m~lexeme('submarine')~form~concepts~hasItem(sub), 'lexical form references canonical vessel'
call check m~lexeme('submarine')~form~concepts~hasItem(sandwich), 'lexical form references canonical sandwich'
call check m~lexeme('submarine')~senses[1]~concept == sub, 'prior follows first OEWN noun sense'
call check m~topicsFor(sub)~hasIndex(naval), 'hypernym graph supports naval operations'
call check \m~topicsFor(sandwich)~hasIndex(naval), 'sandwich does not enter naval branch'
call check \warhead~isA(nuclearWeapon), 'part-of is not an is-a'
call check m~topicsFor(warhead)[nuclear] == 0.5, 'part-of contributes reduced weight'
call check m~topicsFor(warhead)[weapons] == 1, 'primary weapon taxonomy preserved'
s = m~session
call check s~active~items == 0, 'no forced initial lock'
call check s~wordScore('submarine') == 1, 'no lexical boost before evidence'
a = s~observeCaption('0:00','submarine submarine submarine submarine')
call check a~items == 4 & a[1]~concept == sub, 'native observations and selected concept'
call check s~snapshot[warfare]~support == 1, 'repeat not independent evidence'
call check s~active~items == 0, 'no lock from repeated form'
a = s~observeCaption('0:10','navy warship naval submarine')
call check s~snapshot[naval]~state == 'LOCKED', 'related words activate narrower branch'
call check s~snapshot[warfare]~state == 'LOCKED', 'parent topic also active'
call check s~snapshot[naval]~node == naval, 'rank holds actual TopicNode'
call check s~wordScore('submarine') > 1, 'locked branch raises lexical score'
call check s~wordScore('submarine sandwich') == 1, 'unrelated homonymous compound remains neutral'
prior = m~lexeme('submarine')~senses[1]~probability
call check s~senses(m~lexeme('submarine'))[1]~probability > prior, 'context strengthens vessel sense'
b = s~observeCaption('0:20','ballistic missile nuclear weapon nuclear warhead')
call check b~items == 3, 'longest phrase retains compound as object'
call check b[1]~string == 'ballistic missile' & b[1]~offset == 1, 'exact source span'
call check b[2]~concept == nuclearWeapon & b[3]~concept == warhead, 'actual distinct meanings'
call check s~snapshot[nuclear]~state == 'LOCKED', 'nuclear-arms branch activation'
call check s~snapshot[nuclear]~sources~items >= 3, 'audit supporting native observations'
before = s~observed
s~wordScore('nuclear weapon')
call check s~observed == before, 'prediction cannot self-train'
b = s~observeCaption('0:30','nuclear reactor turbine motor propeller sonar')
call check s~snapshot[m~nodes['propulsion-power']]~state == 'LOCKED', 'engineering subtopic activation'
call check b[1]~concept == r~cs~concept('oewn:03839580-n'), 'reactor canonical disambiguation'
unknownText = ''
do i = 1 to 60
  unknownText = unknownText 'qzxqzx' || i
end
s~observeCaption('1:00',unknownText)
call check s~active~items == 0, 'unknown content expires local context'
call check s~snapshot(.true)[warfare]~state == 'LOCKED', 'whole-document context retained independently'
call check s~wordScore('submarine') == 1, 'lexical weighting neutral after expiry'
say 'GRAPH_CHECKS' checks 'FAILED' failures
exit (failures > 0)
check:
  use strict arg ok,msg
  checks += 1
  if \ok then do
    say 'FAIL:' msg
    failures += 1
  end
  return
::requires 'GraphTopicFollower.cls'
::requires 'reader.cls'
