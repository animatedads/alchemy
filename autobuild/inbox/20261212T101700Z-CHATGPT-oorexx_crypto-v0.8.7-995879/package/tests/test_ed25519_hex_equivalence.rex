/* REQ-00009745: synthetic public test vector; no credentials or shell. */
.CryptoLibraryBuild~referenceSwitch = .nil
seed = 'eea3ac5bfc0c0bba8af98b796080e59e8ae5d76685e0d1bc3d4acfd8942815d1'
message = 'estate-qualification'
publicKey = 'b8e98cf0ee2e12aa93c48a747e8e7b9ef695ad760fb24189e6e06f3d36f6eedc'
signature = '684505ce1f6a432b123b4c66a9f133e03f8975ad0682347a826caa460ce80ab6a0' ||,
            'eac65f9394b2ee8c618c43eff88f29a0e565b49e69bfde6c6c9bcbd4f79d06'
kp = .Ed25519~keypair(seed)
call eq publicKey,kp['public'],'portable public hex'
call eq signature,.Ed25519~sign(message,seed),'portable signature hex'
call eq .true,.Ed25519~verify(message,signature,publicKey),'portable verify'
broker = .RuntimeImplementationBroker~new
installed = .CryptoForeignRuntimeInstaller~install(,broker)
broker~recordEvidence(.nil)
call eq publicKey,.Ed25519~keypair(seed)['public'],'foreign public hex'
call evidence broker,'crypto.ed25519.keypair/1'
broker~recordEvidence(.nil)
call eq signature,.Ed25519~sign(message,seed),'foreign signature hex'
call evidence broker,'crypto.ed25519.sign/1'
broker~recordEvidence(.nil)
call eq .true,.Ed25519~verify(message,signature,publicKey),'foreign verify'
call evidence broker,'crypto.ed25519.verify/1'
say 'PASS Ed25519 canonical hex and native provider evidence'
exit 0
eq: procedure
  use strict arg expected,actual,label
  if expected \== actual then raise syntax 88.900 array('FAIL' label)
  return
evidence: procedure
  use strict arg broker,operation
  e=broker~lastEvidence
  if e==.nil then raise syntax 88.900 array('missing provider evidence')
  call eq 'foreign.openssl.crypto',e~providerId,'provider'
  call eq 'COMPLETED',e~outcomeCode,'completion'
  call eq operation,e~operationId,'operation'
  return
::requires 'CryptoForeignRuntimeProvider.cls'
