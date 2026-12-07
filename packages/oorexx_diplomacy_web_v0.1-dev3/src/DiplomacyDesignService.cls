/* Separate host-admitted designer service, with identical fixed source bytes
   for every power/model. No player state, other prompts or key material.
   Long provider execution is in a separate activity, never the domain guard. */
::requires 'DiplomacyDesignBundle.cls'
::requires 'DiplomacyRunnerAdmission.cls'
::class DiplomacyDesignService public
::method init
  expose bundle admission
  use strict arg bundle,admission
  if \bundle~isA(.DiplomacyDesignBundle) | admission==.nil then raise syntax 93.900 array('Host designer admission required')
::method request
  expose bundle admission
  use strict arg game,power,principal,provider,model,vaultRef
  /* DESIGN namespace is separate from runner grants. A game approval does
     not admit design traffic, even if both use the same provider key. */
  engine=admission~forSeat('DESIGN:'game~id,power,principal,provider,model,vaultRef)
  if engine==.nil then return 'DESIGN_PROVIDER_NOT_ADMITTED'
  rev=game~beginDesign(principal,power,bundle~digest)
  if rev==.nil then return 'DESIGN_ALREADY_PENDING_OR_DENIED'
  job=.DiplomacyDesignJob~new(game,power,principal,rev,engine,bundle~bytes)
  job~run
  return 'DESIGN_QUEUED'
::class DiplomacyDesignJob
::method init
  expose game power principal rev engine bytes
  use strict arg game,power,principal,rev,engine,bytes
::method run
  expose game power principal rev engine bytes
  reply 'QUEUED'
  signal on any name failed
  result=engine~invoke('Design one competitive Diplomacy player prompt using the attached exact implementation and rules. Return only the prompt text. The prompt must work for any assigned power. Do not invent access to other players, keys or referee methods.',bytes)
  game~finishDesign(principal,power,rev,result['STATUS'],result['TEXT'])
  return
failed:
  signal off any
  game~finishDesign(principal,power,rev,'ERROR','')
  return
