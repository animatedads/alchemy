/* CryptoEquivalence.cls: lets the tests of oorexx_crypto_wasm run on CryptoNative.cls: their installer's
   name over ours.  With a sixth argument (they give an API without its module) every operation is UNAVAILABLE.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
::class CryptoWasmRuntimeInstaller public
::method install class
  use arg , , broker = .nil, priority = 1000, providerId = "native.openssl.crypto"
  if \var("BROKER") then broker = .nil
  if broker == .nil then broker = .RuntimeImplementationBroker~new
  installed = .directory~new
  installed["target"] = .CryptoNativeTarget~new("native.openssl.crypto")
  if arg(6, "E") then do
    installed["target"] = .Missing~new("native.openssl.crypto")
    provider = .RuntimeObjectImplementationProvider~new("native.openssl.crypto", .Missing~new("native.openssl.crypto"))
    do operation over .CryptoNative~operations~makeArray(" ")
      broker~register(operation, .RuntimeImplementationReference~new(provider, 1000, .true, 1, 1))
    end
    .RuntimeImplementationSwitch~installBroker(broker)
    .CryptoLibraryBuild~referenceSwitch = .RuntimeImplementationSwitch
  end
  else .CryptoNative~install(.CryptoLibraryBuild, "native.openssl.crypto", broker)
  installed["broker"] = broker
  return installed
::class Missing subclass CryptoNativeTarget
::method runtimeImplementationInvoke unguarded
  return self~fail("UNAVAILABLE", "no library")
::requires "crypto.cls"
::requires "RuntimeImplementationReference.cls"
::requires "CryptoNative.cls"
