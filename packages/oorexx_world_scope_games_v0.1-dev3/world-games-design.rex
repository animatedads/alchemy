/* Generate the two ordinary ooDialog programs using the estate Designer. */
do kind over .array~of('KINGDOM','REALM')
  d=.WorldGamesDesign~build(kind)
  name='LivingKingdom.rex'
  if kind='REALM' then name='ForgottenRealm.rex'
  out=.stream~new(name)
  out~open('write replace'); out~charOut(d~generate); out~close
  say 'Generated' name
end
exit 0
::requires 'WorldGamesDesign.cls'
