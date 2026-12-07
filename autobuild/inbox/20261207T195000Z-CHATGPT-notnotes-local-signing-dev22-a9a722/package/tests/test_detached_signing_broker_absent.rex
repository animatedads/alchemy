/* A switch with no provider is not permission to use portable Ed25519. */
.RuntimeImplementationSwitch~installBroker(.RuntimeImplementationBroker~new)
.CryptoLibraryBuild~referenceSwitch = .RuntimeImplementationSwitch
signer = .NotNotesDetachedSignature~new("NATIVE_REQUIRED")
signal on syntax name denied
ignored = signer~sign("S","D",1,"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","A","APPROVE","NOW","K","00"~copies(32))
say "FAIL empty provider broker allowed native signing"
exit 1
denied:
  say "NOTNOTES_DETACHED_SIGNING_EMPTY_BROKER_REFUSED"
  exit 0
::requires "RuntimeImplementationReference.cls"
::requires "NotNotesDetachedSignature.cls"
