/*----------------------------------------------------------------------------*/
/* CryptoWasmRuntimeProvider.cls                                              */
/*                                                                            */
/* Copyright Tom Dyer, Rasen Falcon, Alchemy project, 2026.                   */
/* Architecture: Tom Dyer. Coding: Claude (Opus 5.5).                         */
/*                                                                            */
/* The Runtime Reference provider of oorexx_crypto for ooRexx/WASM.  It       */
/* serves the same twenty operation ids as the desktop Foreign Runtime        */
/* provider (CryptoForeignRuntimeProvider.cls), with the same request         */
/* checks, results and failure codes, but computes them in crypto_wasm.wasm   */
/* (OpenSSL libcrypto compiled to WebAssembly, plus crypto_compat.c           */
/* unchanged) through js.cls.  Every call is synchronous: no ~await.          */
/*                                                                            */
/*   installed = .CryptoWasmRuntimeInstaller~install(wasmPath, loaderPath)    */
/*                                                                            */
/* Under Node, wasmPath and loaderPath are file names.  In the browser they   */
/* are URLs the worker can fetch (relative to the page).  The pure ooRexx     */
/* implementations in crypto.cls stay the final fallback.                     */
/*----------------------------------------------------------------------------*/

::class CryptoWasmRuntimeTarget public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-13"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose api providerId implementationId available
  use strict arg api, providerId = "wasm.openssl.crypto", implementationId = "openssl.libcrypto.wasm.v1"
  /* Checked once: a module that is not loaded makes every operation
   * UNAVAILABLE (fallback permitted), as a missing desktop bridge does. */
  available = .false
  if api~js.hasProperty("ready") then if api~ready then available = .true

::method api
  expose api
  return api

::method runtimeImplementationInvoke unguarded
  expose api providerId implementationId available
  use strict arg operationId, request, contract
  if contract~executionClass \= "PURE" then return .RuntimeProviderResult~failure("REJECTED_BEFORE_EXECUTION", "WASM crypto provider only handles PURE operations", providerId, implementationId)
  if wordpos(operationId, .CryptoWasmRuntimeInstaller~operations) = 0 then return self~fail("UNSUPPORTED", "operation not implemented")
  if \available then return self~fail("UNAVAILABLE", "crypto_wasm module not loaded")
  signal on syntax name wasmFailure
  phase = "INPUT"

  if operationId == "crypto.sha256.stream.open/1" then do
    phase = "LOAD"
    stream = .CryptoWasmSHA256Stream~new(api)
    return self~ok(stream)
  end

  if operationId == "crypto.sha256.digest/1" | operationId == "crypto.sha512.digest/1" then do
    if \request~hasIndex("data_hex") then return self~fail("MALFORMED_RESPONSE", "SHA request missing data_hex")
    data = rx_wasm_request_tagged_bytes(request["data_hex"])
    if data == .nil then return self~fail("MALFORMED_RESPONSE", "SHA data is not exact bytes or tagged hex")
    phase = "INVOKE"
    if operationId == "crypto.sha256.digest/1" then value = api~sha256hex(rx_wasm_jsbytes(data))
    else value = api~sha512hex(rx_wasm_jsbytes(data))
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL digest failed")
    return self~ok(value)
  end

  if operationId == "crypto.hmac.sha512.digest/1" then do
    if \request~hasIndex("key_hex") then return self~fail("MALFORMED_RESPONSE", "HMAC request incomplete")
    if \request~hasIndex("message") then return self~fail("MALFORMED_RESPONSE", "HMAC request incomplete")
    keyHex = request["key_hex"]~string~lower
    if \rx_wasm_is_hex(keyHex, 0) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid HMAC key")
    message = rx_wasm_request_bytes(request["message"])
    phase = "INVOKE"
    value = api~hmacSha512hex(keyHex, rx_wasm_jsbytes(message))
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL HMAC-SHA-512 failed")
    return self~ok(value)
  end

  if operationId == "crypto.siphash128.mac/1" then do
    if \request~hasIndex("key_hex") then return self~fail("REJECTED_BEFORE_EXECUTION", "SipHash request incomplete")
    if \request~hasIndex("data_hex") then return self~fail("REJECTED_BEFORE_EXECUTION", "SipHash request incomplete")
    keyHex = request["key_hex"]~string~lower
    if \rx_wasm_is_hex(keyHex, 32) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid SipHash key")
    data = rx_wasm_request_tagged_bytes(request["data_hex"])
    if data == .nil then return self~fail("REJECTED_BEFORE_EXECUTION", "SipHash data is not exact bytes or tagged hex")
    phase = "INVOKE"
    value = api~siphash128hex(keyHex, rx_wasm_jsbytes(data))
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL SipHash-128 failed or returned a non-128-bit tag")
    if value~length \= 32 then return self~fail("REMOTE_FAULT", "OpenSSL SipHash-128 failed or returned a non-128-bit tag")
    return self~ok(value)
  end

  if operationId == "crypto.chacha20.crypt/1" then do
    if \rx_wasm_has_all(request, "data key_hex nonce_hex") then return self~fail("MALFORMED_RESPONSE", "ChaCha20 request incomplete")
    keyHex = request["key_hex"]~string~lower; nonceHex = request["nonce_hex"]~string~lower
    if \rx_wasm_is_hex(keyHex, 64) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid ChaCha20 key")
    if \rx_wasm_is_hex(nonceHex, 24) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid ChaCha20 nonce")
    data = rx_wasm_request_bytes(request["data"])
    if data~length == 0 then return self~ok("")
    phase = "INVOKE"
    out = api~chacha20(keyHex, nonceHex, rx_wasm_jsbytes(data))
    if out == .nil then return self~fail("REMOTE_FAULT", "OpenSSL ChaCha20 failed")
    value = out~js.byteString
    if value~length \= data~length then return self~fail("MALFORMED_RESPONSE", "OpenSSL ChaCha20 returned an unexpected output length")
    return self~ok(value)
  end

  if operationId == "crypto.ed25519.keypair/1" then do
    if \request~hasIndex("seed_hex") then return self~fail("MALFORMED_RESPONSE", "Ed25519 keypair request incomplete")
    seedHex = request["seed_hex"]~string~lower
    if \rx_wasm_is_hex(seedHex, 64) then return self~fail("REJECTED_BEFORE_EXECUTION", "Ed25519 seed must be 32 bytes hex")
    phase = "INVOKE"
    both = api~ed25519keypairhex(seedHex)
    if both == .nil then return self~fail("REMOTE_FAULT", "OpenSSL Ed25519 key derivation failed")
    h = x2c(substr(both, 65))
    scalarBytes = bitand(substr(h,1,1),"f8"x) || substr(h,2,30) || bitor(bitand(substr(h,32,1),"7f"x),"40"x)
    d = .Directory~new; d["private"] = seedHex; d["public"] = left(both, 64); d["scalar"] = rx_wasm_le_bytes_to_decimal(scalarBytes)
    return self~ok(d)
  end

  if operationId == "crypto.ed25519.sign/1" then do
    if \rx_wasm_has_all(request, "private_hex message") then return self~fail("MALFORMED_RESPONSE", "Ed25519 sign request incomplete")
    seedHex = request["private_hex"]~string~lower
    if \rx_wasm_is_hex(seedHex, 64) then return self~fail("REJECTED_BEFORE_EXECUTION", "Ed25519 private seed must be 32 bytes hex")
    msg = rx_wasm_request_bytes(request["message"])
    phase = "INVOKE"
    value = api~ed25519signhex(seedHex, rx_wasm_jsbytes(msg))
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL Ed25519 sign failed")
    return self~ok(value)
  end

  if operationId == "crypto.ed25519.verify/1" then do
    if \rx_wasm_has_all(request, "public_hex signature_hex message") then return self~fail("MALFORMED_RESPONSE", "Ed25519 verify request incomplete")
    pubHex = request["public_hex"]~string~lower; sigHex = request["signature_hex"]~string~lower
    if \rx_wasm_is_hex(pubHex, 64) then return self~ok("false")
    if \rx_wasm_is_hex(sigHex, 128) then return self~ok("false")
    msg = rx_wasm_request_bytes(request["message"])
    phase = "INVOKE"
    value = api~ed25519verify(pubHex, sigHex, rx_wasm_jsbytes(msg))
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL Ed25519 verify failed")
    return self~ok(value)
  end

  if operationId == "crypto.rsa.keypair/1" then do
    if \rx_wasm_has_all(request, "p q e") then return self~fail("MALFORMED_RESPONSE", "RSA keypair request incomplete")
    phase = "INVOKE"
    text = api~rsaKeypair(request["p"]~string, request["q"]~string, request["e"]~string)
    if text == .nil then return self~fail("REJECTED_BEFORE_EXECUTION", "OpenSSL RSA key construction failed")
    return self~ok(rx_wasm_keypair(text))
  end

  if operationId == "crypto.rsa.generate_keypair/1" then do
    if \request~hasIndex("e") then return self~fail("MALFORMED_RESPONSE", "RSA generate request incomplete")
    phase = "INVOKE"
    text = api~rsaGenerate(request["e"]~string)
    if text == .nil then return self~fail("REMOTE_FAULT", "OpenSSL RSA key generation failed")
    return self~ok(rx_wasm_keypair(text))
  end

  if operationId == "crypto.rsa.encrypt/1" then do
    if \rx_wasm_has_all(request, "plaintext_hex e n") then return self~fail("MALFORMED_RESPONSE", "RSA encrypt request incomplete")
    plaintext = x2c(request["plaintext_hex"]~string)
    phase = "INVOKE"
    value = api~rsaEncrypt(rx_wasm_jsbytes(plaintext), request["e"]~string, request["n"]~string)
    if value == .nil then return self~fail("REJECTED_BEFORE_EXECUTION", "RSA plaintext is invalid/too long for modulus")
    return self~ok(value)
  end

  if operationId == "crypto.rsa.decrypt/1" then do
    if \rx_wasm_has_all(request, "ciphertext d n") then return self~fail("MALFORMED_RESPONSE", "RSA decrypt request incomplete")
    phase = "INVOKE"
    value = api~rsaDecrypthex(request["ciphertext"]~string, request["d"]~string, request["n"]~string)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL RSA decrypt failed")
    return self~ok(value)
  end

  if operationId == "crypto.rsa.sign/1" | operationId == "crypto.rsa.verify/1" then do
    if operationId == "crypto.rsa.sign/1" then do
      if \rx_wasm_has_all(request, "message_int d n") then return self~fail("MALFORMED_RESPONSE", "RSA sign request incomplete")
      base = request["message_int"]; exponent = request["d"]
    end
    else do
      if \rx_wasm_has_all(request, "signature e n") then return self~fail("MALFORMED_RESPONSE", "RSA verify request incomplete")
      base = request["signature"]; exponent = request["e"]
    end
    phase = "INVOKE"
    value = api~rsaModexp(base~string, exponent~string, request["n"]~string)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL RSA modular exponentiation failed")
    return self~ok(value)
  end

  /* ---- the compatibility functions (crypto_compat.c, unchanged) ---- */
  if operationId == "crypto.edwards25519.add/1" | operationId == "crypto.edwards25519.multiply/1" then do
    if operationId == "crypto.edwards25519.add/1" then do
      if \rx_wasm_has_all(request, "x y qx qy") then return self~fail("MALFORMED_RESPONSE", "Edwards add request incomplete")
      packed = request["x"]~string || "|" || request["y"]~string || "|" || request["qx"]~string || "|" || request["qy"]~string
      fn = "edwards25519_add"
    end
    else do
      if \rx_wasm_has_all(request, "x y scalar") then return self~fail("MALFORMED_RESPONSE", "Edwards multiply request incomplete")
      packed = request["x"]~string || "|" || request["y"]~string || "|" || request["scalar"]~string
      fn = "edwards25519_multiply"
    end
    phase = "INVOKE"
    text = api~compatText(fn, packed)
    if text == .nil then return self~fail("REMOTE_FAULT", "OpenSSL compatibility Edwards operation failed")
    parse var text x "|" y
    d = .Directory~new; d["x"] = x; d["y"] = y
    return self~ok(d)
  end

  if operationId == "crypto.ed448.keypair/1" then do
    if \request~hasIndex("seed_hex") then return self~fail("MALFORMED_RESPONSE", "Ed448 keypair request incomplete")
    seedHex = request["seed_hex"]~string~lower
    if \rx_wasm_is_hex(seedHex, 114) then return self~fail("REJECTED_BEFORE_EXECUTION", "Ed448 seed must be 57 bytes hex")
    phase = "INVOKE"
    rawHex = api~ed448keypairhex(seedHex)
    if rawHex == .nil then return self~fail("REMOTE_FAULT", "OpenSSL compatibility Ed448 keypair failed")
    raw = x2c(rawHex)
    d = .Directory~new; d["private"] = seedHex; d["public"] = c2x(substr(raw,1,57))~lower; d["scalar"] = rx_wasm_le_bytes_to_decimal(substr(raw,58,32))
    return self~ok(d)
  end

  if operationId == "crypto.x25519.public_key/1" | operationId == "crypto.x25519.shared_secret/1" then do
    if operationId == "crypto.x25519.public_key/1" then do
      if \request~hasIndex("private_scalar") then return self~fail("MALFORMED_RESPONSE", "X25519 public request incomplete")
      packed = request["private_scalar"]~string; fn = "x25519_public"
    end
    else do
      if \rx_wasm_has_all(request, "my_private their_public") then return self~fail("MALFORMED_RESPONSE", "X25519 shared request incomplete")
      packed = request["my_private"]~string || "|" || request["their_public"]~string; fn = "x25519_shared"
    end
    phase = "INVOKE"
    value = api~compatText(fn, packed)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL compatibility X25519 ladder failed")
    return self~ok(value)
  end

  return self~fail("UNSUPPORTED", "operation not implemented")

wasmFailure:
  say "CryptoWasmRuntimeTarget:" operationId "rc="rc "sigl="sigl "condition="condition("C") condition("D")
  detail = "WASM crypto provider raised a condition"
  if condition("D") \= "" then detail = condition("D")
  if phase == "LOAD" then return self~fail("UNAVAILABLE", detail)
  if phase == "INPUT" then return self~fail("MALFORMED_RESPONSE", detail)
  return self~fail("REMOTE_FAULT", detail)

::method ok
  expose providerId implementationId
  use strict arg value
  return .RuntimeProviderResult~success(value, providerId, implementationId)

::method fail
  expose providerId implementationId
  use strict arg code, detail
  return .RuntimeProviderResult~failure(code, detail, providerId, implementationId)

::method close
  return


/* An incremental SHA-256 owned by one CryptoSHA256 object: an OpenSSL
 * EVP_MD_CTX in the WASM module.  digest is non-destructive. */
::class CryptoWasmSHA256Stream subclass CryptoSHA256Stream public
::method module_version class
  return .CryptoWasmRuntimeTarget~module_version
::method module_lastChanged class
  return .CryptoWasmRuntimeTarget~module_lastChanged

::method init
  expose api handle failed closed
  use strict arg api
  failed = .false; closed = .false
  handle = api~sha256open
  /* null (.nil) or a missing function (.js~undefined) are both failures */
  if \datatype(handle~string, "W") then raise syntax 88.900 array("OpenSSL SHA-256 context unavailable (WASM)")

::method update
  expose api handle failed closed
  use strict arg data
  if closed then raise syntax 88.900 array("SHA-256 provider stream unavailable")
  if failed then raise syntax 88.900 array("SHA-256 provider stream unavailable")
  do offset = 1 to data~length by 1048576
    n = min(1048576, data~length - offset + 1)
    if \api~sha256update(handle, rx_wasm_jsbytes(data~substr(offset, n))) then do
      failed = .true
      raise syntax 88.900 array("OpenSSL SHA-256 update failed (WASM)")
    end
  end

::method digest
  expose api handle failed closed
  if closed then raise syntax 88.900 array("SHA-256 provider stream unavailable")
  if failed then raise syntax 88.900 array("SHA-256 provider stream unavailable")
  value = api~sha256digesthex(handle)
  if value == .nil then raise syntax 88.900 array("OpenSSL SHA-256 final failed (WASM)")
  return value

::method close
  expose api handle closed
  if closed then return
  closed = .true
  api~sha256close(handle)

::method uninit
  expose closed
  if symbol("closed") == "VAR" then if \closed then self~close


::class CryptoWasmRuntimeInstaller public
::method module_version class
  return .CryptoWasmRuntimeTarget~module_version
::method module_lastChanged class
  return .CryptoWasmRuntimeTarget~module_lastChanged

::method operations class
  return "crypto.sha256.stream.open/1 crypto.sha256.digest/1 crypto.sha512.digest/1 crypto.hmac.sha512.digest/1 crypto.siphash128.mac/1 crypto.chacha20.crypt/1 crypto.edwards25519.add/1 crypto.edwards25519.multiply/1 crypto.ed25519.keypair/1 crypto.ed25519.sign/1 crypto.ed25519.verify/1 crypto.ed448.keypair/1 crypto.x25519.public_key/1 crypto.x25519.shared_secret/1 crypto.rsa.keypair/1 crypto.rsa.generate_keypair/1 crypto.rsa.encrypt/1 crypto.rsa.decrypt/1 crypto.rsa.sign/1 crypto.rsa.verify/1"

/* Loads the module once per realm and answers the JavaScript API object. */
::method loadApi class
  use strict arg wasmPath, loaderPath
  if .js~js.hasProperty("OoRexxCryptoWasm") then do
    api = .js~OoRexxCryptoWasm
    if api~ready then return api
  end
  isNode = .false
  if .js~js.hasProperty("process") then if .js~process~js.hasProperty("versions") then if .js~process~versions~js.hasProperty("node") then isNode = .true
  if isNode then do
    api = .js~require(loaderPath)
    bytes = .js~require("node:fs")~readFileSync(wasmPath)
  end
  else do
    if .js~js.hasProperty("importScripts") then .js~importScripts(loaderPath)
    else .js~Function~new("u", "return import(u)")~call(.nil, loaderPath)~await
    api = .js~OoRexxCryptoWasm
    bytes = .js~fetch(wasmPath)~await~arrayBuffer~await
  end
  api~load(bytes)
  self~probeBridge(api)
  return api

/* .js~bytes of runtime 0.2.5 truncates at the first 00 byte. Probe once:
 * pass bytes raw only if 00 bytes survive, else as hex text. */
::method probeBridge class
  use strict arg api
  mode = "HEX"
  if api~probeLength(.js~bytes("00ff00"x)) == 3 then mode = "BYTES"
  .environment~CryptoWasmByteMode = mode
  return mode

::method install class
  use strict arg wasmPath, loaderPath, broker = .nil, priority = 1000, providerId = "wasm.openssl.crypto", api = .nil
  if broker == .nil then broker = .RuntimeImplementationSwitch~broker
  if broker == .nil then broker = .RuntimeImplementationBroker~new
  /* api: an already loaded module API (or, in tests, a deliberately broken one) */
  if api == .nil then api = self~loadApi(wasmPath, loaderPath)
  installed_mode = .environment~CryptoWasmByteMode
  target = .CryptoWasmRuntimeTarget~new(api, providerId, "openssl.libcrypto.wasm.v1")
  provider = .RuntimeObjectImplementationProvider~new(providerId, target)
  installed = .Directory~new
  installed["broker"] = broker; installed["target"] = target; installed["provider"] = provider
  installed["byteMode"] = installed_mode
  installed["library"] = "unknown"
  if api~js.hasProperty("version") then installed["library"] = api~version
  ops = self~operations
  do op over ops~makeArray(" ")
    ref = .RuntimeImplementationReference~new(provider, priority, .true, 1, 1)
    broker~register(op, ref)
    installed[op] = ref
  end
  installed["sha256_reference"] = installed["crypto.sha256.digest/1"]
  installed["sha512_reference"] = installed["crypto.sha512.digest/1"]
  .RuntimeImplementationSwitch~installBroker(broker)
  .CryptoLibraryBuild~referenceSwitch = .RuntimeImplementationSwitch
  return installed


/* A Rexx byte string for the loader: a Uint8Array where the bridge is
 * 00-safe, else hex text (decoded in crypto_wasm_loader.js). */
::routine rx_wasm_jsbytes public
  use strict arg s
  if .environment~CryptoWasmByteMode == "BYTES" then return .js~bytes(s)
  return c2x(s)

::routine rx_wasm_request_bytes public
  use strict arg value
  if value~isa(.RuntimeExactBytes) then return value~bytes
  return value~string

::routine rx_wasm_request_tagged_bytes public
  use strict arg value
  if value~isa(.RuntimeExactBytes) then return value~bytes
  text = value~string
  if left(text, 4) \= "hex:" then return .nil
  hexText = substr(text, 5)~lower
  if \rx_wasm_is_hex(hexText, 0) then if hexText \== "" then return .nil
  return x2c(hexText)

/* Lower-case hex of an even length; wanted = 0 means any non-empty length. */
::routine rx_wasm_is_hex public
  use strict arg text, wanted
  if wanted > 0 then if text~length \= wanted then return .false
  if text == "" then return .false
  if text~length // 2 \= 0 then return .false
  return verify(text, "0123456789abcdef") = 0

::routine rx_wasm_has_all public
  use strict arg request, names
  do name over names~makeArray(" ")
    if \request~hasIndex(name) then return .false
  end
  return .true

::routine rx_wasm_le_bytes_to_decimal public
  numeric digits 2000
  use strict arg bytes
  value = 0
  do i = bytes~length to 1 by -1
    value = value * 256 + c2d(substr(bytes, i, 1))
  end
  return value

/* "n|e|d|phi" (decimal) into the desktop's keypair Directory. */
::routine rx_wasm_keypair public
  use strict arg text
  parse var text n "|" e "|" d "|" phi
  kp = .Directory~new; kp["n"] = n; kp["e"] = e; kp["d"] = d; kp["phi"] = phi
  return kp

::requires "crypto.cls"
::requires "RuntimeImplementationReference.cls"
::requires "js.cls"
