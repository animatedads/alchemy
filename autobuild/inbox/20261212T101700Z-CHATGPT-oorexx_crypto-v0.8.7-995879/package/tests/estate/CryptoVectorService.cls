/* Synthetic qualification service; no private estate keys or host commands.
 * Architecture Tom Dyer; implementation ChatGPT. */
::class CryptoVectorService public
::attribute state
::method init
  self~state = 0
::method effects
  use strict arg request
  return 'NONE'
::method handle
  use strict arg request,world
  seed = 'eea3ac5bfc0c0bba8af98b796080e59e8ae5d76685e0d1bc3d4acfd8942815d1'
  message = 'estate-qualification'
  expectedPublic = 'b8e98cf0ee2e12aa93c48a747e8e7b9ef695ad760fb24189e6e06f3d36f6eedc'
  expectedSig = '684505ce1f6a432b123b4c66a9f133e03f8975ad0682347a826caa460ce80ab6a0' ||,
                'eac65f9394b2ee8c618c43eff88f29a0e565b49e69bfde6c6c9bcbd4f79d06'
  kp = .Ed25519~keypair(seed)
  if kp['public']\==expectedPublic then raise syntax 88.900 array('PKI_VECTOR_PUBLIC')
  sig = .Ed25519~sign(message,seed)
  if sig\==expectedSig then raise syntax 88.900 array('PKI_VECTOR_SIGNATURE')
  if \.Ed25519~verify(message,sig,expectedPublic) then raise syntax 88.900 array('PKI_VECTOR_VERIFY')
  self~state = self~state + 1
  return 'VECTOR_OK' self~state
::requires 'crypto.cls'
