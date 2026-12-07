/* Fails closed when no native provider installed (even if .Ed25519 exists). */
if .CryptoLibraryBuild~referenceSwitch \== .nil then exit 2
signer = .NotNotesDetachedSignature~new("NATIVE_REQUIRED")
signal on syntax name denied
ignored = signer~sign("S","D",1,"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","A","APPROVE","NOW","K","00"~copies(32))
say "FAIL native provider missing accepted"
exit 1
denied:
  say "NOTNOTES_DETACHED_SIGNING_NO_PROVIDER_REFUSED"
  exit 0
::requires "NotNotesDetachedSignature.cls"
