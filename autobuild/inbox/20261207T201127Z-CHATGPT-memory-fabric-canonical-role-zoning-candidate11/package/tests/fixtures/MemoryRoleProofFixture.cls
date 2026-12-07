/* Only for qualification: production must use the actual verified
 * session-to-accepted-connection binding, not a credential string table. */
::class MemoryRoleProofFixture public
::method init
  expose proofs book calls changeAt
  use strict arg book=.nil
  proofs=.table~new; calls=0; changeAt=0
::method set
  expose proofs
  use strict arg credential,proof
  proofs[credential]=proof
::method mutateAt
  expose calls changeAt
  use strict arg changeAt
  calls=0
::method proofFor
  expose proofs book calls changeAt
  use strict arg credential,principal,domain,door
  if door\=='xtp' then return .nil
  if credential~upper\==principal then return .nil
  calls+=1
  if book\==.nil & calls==changeAt then do
    book~suspend; book~resume
  end
  return proofs[credential]
