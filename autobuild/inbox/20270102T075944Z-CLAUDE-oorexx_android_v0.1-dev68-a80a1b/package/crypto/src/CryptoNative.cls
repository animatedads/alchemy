/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6); the operations of the  */
/* provider after CryptoWasmRuntimeProvider.cls by Claude (Opus 5.5).         */
/*----------------------------------------------------------------------------*/
/* CryptoNative.cls: crypto.cls at the speed of the phone's processor.

     ::requires "crypto.cls"
     ::requires "CryptoNative.cls"        -- after it; that is all

   From then on SHA-256 and SHA-512, HMAC, SipHash, ChaCha20, Ed25519, Ed448, X25519 and RSA of crypto.cls
   are worked out by OpenSSL in a native library.  The twenty operations, their checks and their
   answers are those of the desktop's and the web page's provider.  crypto.cls itself is not
   changed, and its plain ooRexx stays underneath: it takes over if an operation is not available.

     .CryptoNative~installed              -- .true: crypto.cls has it
     .CryptoNative~install(.CryptoLibraryBuild)    -- for a crypto.cls that is not in the program's folder
     .CryptoNative~library                -- "OpenSSL 4.1.1 ..."

   What crypto.cls does not have; every argument and answer bytes:
     .CryptoNative~hmacSha256(key, text)
     .CryptoNative~pbkdf2(password, salt, rounds [, bytes])        -- with HMAC-SHA-256
     .CryptoNative~random(bytes)                                             */

::requires "RuntimeImplementationReference.cls"

::class CryptoNative public
::attribute installed class get unguarded
::attribute streamClass class get unguarded
::attribute broker class get unguarded
::method module_version class
  return "0.1-dev67"
::method module_lastChanged class
  return "2027-01-01"
::method library class unguarded
  return CryptoNativeCall("version")

::method hmacSha256 class unguarded
  use strict arg key, text
  return self~must(CryptoNativeCall("hmac.sha256", key, text), "hmacSha256")
::method pbkdf2 class unguarded
  use strict arg password, salt, rounds, bytes = 32
  return self~must(CryptoNativeCall("pbkdf2.sha256", password, salt, rounds, bytes), "pbkdf2")
::method random class unguarded
  use strict arg bytes
  return self~must(CryptoNativeCall("random", bytes), "random")
::method must class private unguarded
  use strict arg answer, what
  if answer == .nil then raise syntax 88.900 array (".CryptoNative:" what "failed")
  return answer

::method operations class unguarded
  return "crypto.sha256.stream.open/1 crypto.sha256.digest/1 crypto.sha512.digest/1 crypto.hmac.sha512.digest/1 crypto.siphash128.mac/1 crypto.chacha20.crypt/1 crypto.edwards25519.add/1 crypto.edwards25519.multiply/1 crypto.ed25519.keypair/1 crypto.ed25519.sign/1 crypto.ed25519.verify/1 crypto.ed448.keypair/1 crypto.x25519.public_key/1 crypto.x25519.shared_secret/1 crypto.rsa.keypair/1 crypto.rsa.generate_keypair/1 crypto.rsa.encrypt/1 crypto.rsa.decrypt/1 crypto.rsa.sign/1 crypto.rsa.verify/1"

/* the program's own crypto.cls, if it is where a ::requires of it finds it */
::method activate class
  expose installed
  installed = .false
  signal on syntax name without
  package = .context~package~loadPackage("crypto.cls")
  self~install(package~findClass("CryptoLibraryBuild"))
without:

::method install class unguarded
  expose installed streamClass broker
  use strict arg library, providerId = "native.openssl.crypto", broker = (.RuntimeImplementationBroker~new), priority = 1000
  base = library~package~findClass("CryptoSHA256Stream")
  streamClass = base~subclass("CryptoNativeSHA256Stream")
  do name over .array~of("INIT", "UPDATE", "DIGEST", "CLOSE", "UNINIT")
    streamClass~define(name, .CryptoNativeStreamMethods~method(name))
  end
  target = .CryptoNativeTarget~new(providerId)
  provider = .RuntimeObjectImplementationProvider~new(providerId, target)
  do operation over self~operations~makeArray(" ")
    broker~register(operation, .RuntimeImplementationReference~new(provider, priority, .true, 1, 1))
  end
  .RuntimeImplementationSwitch~installBroker(broker)
  library~referenceSwitch = .RuntimeImplementationSwitch
  installed = .true
  return broker

/* An incremental SHA-256, one for each hash object; digest does not end it. */
::class CryptoNativeStreamMethods
::method init
  expose handle failed
  failed = .false
  handle = CryptoNativeCall("sha256.open")
  if handle == .nil then raise syntax 88.900 array ("OpenSSL SHA-256 context unavailable")
::method update
  expose handle failed
  use strict arg data
  if handle == .nil | failed then raise syntax 88.900 array ("SHA-256 provider stream unavailable")
  if CryptoNativeCall("sha256.update", handle, data) == .nil then do
    failed = .true
    raise syntax 88.900 array ("OpenSSL SHA-256 update failed")
  end
::method digest
  expose handle failed
  if handle == .nil | failed then raise syntax 88.900 array ("SHA-256 provider stream unavailable")
  value = CryptoNativeCall("sha256.digest", handle)
  if value == .nil then raise syntax 88.900 array ("OpenSSL SHA-256 final failed")
  return value~c2x~lower
::method close
  expose handle
  if var("HANDLE") then if handle \== .nil then call CryptoNativeCall "sha256.close", handle
  handle = .nil
::method uninit
  self~close

/* The operations, as the broker of crypto.cls asks for them. */
::class CryptoNativeTarget public
::method module_version class
  return .CryptoNative~module_version
::method module_lastChanged class
  return .CryptoNative~module_lastChanged
::method init
  expose providerId implementationId api
  use strict arg providerId, implementationId = "openssl.libcrypto.android.v1"
  api = .CryptoNativeApi~new
::method close
  return
::method ok unguarded
  expose providerId implementationId
  use strict arg value
  return .RuntimeProviderResult~success(value, providerId, implementationId)
::method fail unguarded
  expose providerId implementationId
  use strict arg code, detail
  return .RuntimeProviderResult~failure(code, detail, providerId, implementationId)

::method runtimeImplementationInvoke unguarded
  expose api
  use strict arg operationId, request, contract
  if contract~executionClass \= "PURE" then return self~fail("REJECTED_BEFORE_EXECUTION", "the native crypto provider does PURE operations only")
  if wordpos(operationId, .CryptoNative~operations) = 0 then return self~fail("UNSUPPORTED", "operation not implemented")
  signal on syntax name nativeFailure
  phase = "INPUT"

  if operationId == "crypto.sha256.stream.open/1" then do
    phase = "LOAD"
    stream = .CryptoNative~streamClass~new
    return self~ok(stream)
  end

  if operationId == "crypto.sha256.digest/1" | operationId == "crypto.sha512.digest/1" then do
    if \request~hasIndex("data_hex") then return self~fail("MALFORMED_RESPONSE", "SHA request missing data_hex")
    data = rx_native_request_tagged_bytes(request["data_hex"])
    if data == .nil then return self~fail("MALFORMED_RESPONSE", "SHA data is not exact bytes or tagged hex")
    phase = "INVOKE"
    if operationId == "crypto.sha256.digest/1" then value = api~sha256hex(data)
    else value = api~sha512hex(data)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL digest failed")
    return self~ok(value)
  end

  if operationId == "crypto.hmac.sha512.digest/1" then do
    if \request~hasIndex("key_hex") then return self~fail("MALFORMED_RESPONSE", "HMAC request incomplete")
    if \request~hasIndex("message") then return self~fail("MALFORMED_RESPONSE", "HMAC request incomplete")
    keyHex = request["key_hex"]~string~lower
    if \rx_native_is_hex(keyHex, 0) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid HMAC key")
    message = rx_native_request_bytes(request["message"])
    phase = "INVOKE"
    value = api~hmacSha512hex(keyHex, message)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL HMAC-SHA-512 failed")
    return self~ok(value)
  end

  if operationId == "crypto.siphash128.mac/1" then do
    if \request~hasIndex("key_hex") then return self~fail("REJECTED_BEFORE_EXECUTION", "SipHash request incomplete")
    if \request~hasIndex("data_hex") then return self~fail("REJECTED_BEFORE_EXECUTION", "SipHash request incomplete")
    keyHex = request["key_hex"]~string~lower
    if \rx_native_is_hex(keyHex, 32) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid SipHash key")
    data = rx_native_request_tagged_bytes(request["data_hex"])
    if data == .nil then return self~fail("REJECTED_BEFORE_EXECUTION", "SipHash data is not exact bytes or tagged hex")
    phase = "INVOKE"
    value = api~siphash128hex(keyHex, data)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL SipHash-128 failed or returned a non-128-bit tag")
    if value~length \= 32 then return self~fail("REMOTE_FAULT", "OpenSSL SipHash-128 failed or returned a non-128-bit tag")
    return self~ok(value)
  end

  if operationId == "crypto.chacha20.crypt/1" then do
    if \rx_native_has_all(request, "data key_hex nonce_hex") then return self~fail("MALFORMED_RESPONSE", "ChaCha20 request incomplete")
    keyHex = request["key_hex"]~string~lower; nonceHex = request["nonce_hex"]~string~lower
    if \rx_native_is_hex(keyHex, 64) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid ChaCha20 key")
    if \rx_native_is_hex(nonceHex, 24) then return self~fail("REJECTED_BEFORE_EXECUTION", "invalid ChaCha20 nonce")
    data = rx_native_request_bytes(request["data"])
    if data~length == 0 then return self~ok("")
    phase = "INVOKE"
    out = api~chacha20(keyHex, nonceHex, data)
    if out == .nil then return self~fail("REMOTE_FAULT", "OpenSSL ChaCha20 failed")
    value = out
    if value~length \= data~length then return self~fail("MALFORMED_RESPONSE", "OpenSSL ChaCha20 returned an unexpected output length")
    return self~ok(value)
  end

  if operationId == "crypto.ed25519.keypair/1" then do
    if \request~hasIndex("seed_hex") then return self~fail("MALFORMED_RESPONSE", "Ed25519 keypair request incomplete")
    seedHex = request["seed_hex"]~string~lower
    if \rx_native_is_hex(seedHex, 64) then return self~fail("REJECTED_BEFORE_EXECUTION", "Ed25519 seed must be 32 bytes hex")
    phase = "INVOKE"
    both = api~ed25519keypairhex(seedHex)
    if both == .nil then return self~fail("REMOTE_FAULT", "OpenSSL Ed25519 key derivation failed")
    h = x2c(substr(both, 65))
    scalarBytes = bitand(substr(h,1,1),"f8"x) || substr(h,2,30) || bitor(bitand(substr(h,32,1),"7f"x),"40"x)
    d = .Directory~new; d["private"] = seedHex; d["public"] = left(both, 64); d["scalar"] = rx_native_le_bytes_to_decimal(scalarBytes)
    return self~ok(d)
  end

  if operationId == "crypto.ed25519.sign/1" then do
    if \rx_native_has_all(request, "private_hex message") then return self~fail("MALFORMED_RESPONSE", "Ed25519 sign request incomplete")
    seedHex = request["private_hex"]~string~lower
    if \rx_native_is_hex(seedHex, 64) then return self~fail("REJECTED_BEFORE_EXECUTION", "Ed25519 private seed must be 32 bytes hex")
    msg = rx_native_request_bytes(request["message"])
    phase = "INVOKE"
    value = api~ed25519signhex(seedHex, msg)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL Ed25519 sign failed")
    return self~ok(value)
  end

  if operationId == "crypto.ed25519.verify/1" then do
    if \rx_native_has_all(request, "public_hex signature_hex message") then return self~fail("MALFORMED_RESPONSE", "Ed25519 verify request incomplete")
    pubHex = request["public_hex"]~string~lower; sigHex = request["signature_hex"]~string~lower
    if \rx_native_is_hex(pubHex, 64) then return self~ok("false")
    if \rx_native_is_hex(sigHex, 128) then return self~ok("false")
    msg = rx_native_request_bytes(request["message"])
    phase = "INVOKE"
    value = api~ed25519verify(pubHex, sigHex, msg)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL Ed25519 verify failed")
    return self~ok(value)
  end

  if operationId == "crypto.rsa.keypair/1" then do
    if \rx_native_has_all(request, "p q e") then return self~fail("MALFORMED_RESPONSE", "RSA keypair request incomplete")
    phase = "INVOKE"
    text = api~rsaKeypair(request["p"]~string, request["q"]~string, request["e"]~string)
    if text == .nil then return self~fail("REJECTED_BEFORE_EXECUTION", "OpenSSL RSA key construction failed")
    return self~ok(rx_native_keypair(text))
  end

  if operationId == "crypto.rsa.generate_keypair/1" then do
    if \request~hasIndex("e") then return self~fail("MALFORMED_RESPONSE", "RSA generate request incomplete")
    phase = "INVOKE"
    text = api~rsaGenerate(request["e"]~string)
    if text == .nil then return self~fail("REMOTE_FAULT", "OpenSSL RSA key generation failed")
    return self~ok(rx_native_keypair(text))
  end

  if operationId == "crypto.rsa.encrypt/1" then do
    if \rx_native_has_all(request, "plaintext_hex e n") then return self~fail("MALFORMED_RESPONSE", "RSA encrypt request incomplete")
    plaintext = x2c(request["plaintext_hex"]~string)
    phase = "INVOKE"
    value = api~rsaEncrypt(plaintext, request["e"]~string, request["n"]~string)
    if value == .nil then return self~fail("REJECTED_BEFORE_EXECUTION", "RSA plaintext is invalid/too long for modulus")
    return self~ok(value)
  end

  if operationId == "crypto.rsa.decrypt/1" then do
    if \rx_native_has_all(request, "ciphertext d n") then return self~fail("MALFORMED_RESPONSE", "RSA decrypt request incomplete")
    phase = "INVOKE"
    value = api~rsaDecrypthex(request["ciphertext"]~string, request["d"]~string, request["n"]~string)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL RSA decrypt failed")
    return self~ok(value)
  end

  if operationId == "crypto.rsa.sign/1" | operationId == "crypto.rsa.verify/1" then do
    if operationId == "crypto.rsa.sign/1" then do
      if \rx_native_has_all(request, "message_int d n") then return self~fail("MALFORMED_RESPONSE", "RSA sign request incomplete")
      base = request["message_int"]; exponent = request["d"]
    end
    else do
      if \rx_native_has_all(request, "signature e n") then return self~fail("MALFORMED_RESPONSE", "RSA verify request incomplete")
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
      if \rx_native_has_all(request, "x y qx qy") then return self~fail("MALFORMED_RESPONSE", "Edwards add request incomplete")
      packed = request["x"]~string || "|" || request["y"]~string || "|" || request["qx"]~string || "|" || request["qy"]~string
      fn = "edwards25519_add"
    end
    else do
      if \rx_native_has_all(request, "x y scalar") then return self~fail("MALFORMED_RESPONSE", "Edwards multiply request incomplete")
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
    if \rx_native_is_hex(seedHex, 114) then return self~fail("REJECTED_BEFORE_EXECUTION", "Ed448 seed must be 57 bytes hex")
    phase = "INVOKE"
    rawHex = api~ed448keypairhex(seedHex)
    if rawHex == .nil then return self~fail("REMOTE_FAULT", "OpenSSL compatibility Ed448 keypair failed")
    raw = x2c(rawHex)
    d = .Directory~new; d["private"] = seedHex; d["public"] = c2x(substr(raw,1,57))~lower; d["scalar"] = rx_native_le_bytes_to_decimal(substr(raw,58,32))
    return self~ok(d)
  end

  if operationId == "crypto.x25519.public_key/1" | operationId == "crypto.x25519.shared_secret/1" then do
    if operationId == "crypto.x25519.public_key/1" then do
      if \request~hasIndex("private_scalar") then return self~fail("MALFORMED_RESPONSE", "X25519 public request incomplete")
      packed = request["private_scalar"]~string; fn = "x25519_public"
    end
    else do
      if \rx_native_has_all(request, "my_private their_public") then return self~fail("MALFORMED_RESPONSE", "X25519 shared request incomplete")
      packed = request["my_private"]~string || "|" || request["their_public"]~string; fn = "x25519_shared"
    end
    phase = "INVOKE"
    value = api~compatText(fn, packed)
    if value == .nil then return self~fail("REMOTE_FAULT", "OpenSSL compatibility X25519 ladder failed")
    return self~ok(value)
  end

  return self~fail("UNSUPPORTED", "operation not implemented")

nativeFailure:
  detail = "the native crypto provider raised a condition:" condition("O")~message
  if phase == "LOAD" then return self~fail("UNAVAILABLE", detail)
  if phase == "INPUT" then return self~fail("MALFORMED_RESPONSE", detail)
  return self~fail("REMOTE_FAULT", detail)

/* The names the operations above use, over the library's one routine. */
::class CryptoNativeApi
::method hex private unguarded
  use strict arg answer
  if answer == .nil then return .nil
  return answer~c2x~lower
::method sha256hex unguarded
  return self~hex(CryptoNativeCall("sha256", arg(1)))
::method sha512hex unguarded
  return self~hex(CryptoNativeCall("sha512", arg(1)))
::method hmacSha512hex unguarded
  return self~hex(CryptoNativeCall("hmac.sha512", arg(1)~x2c, arg(2)))
::method siphash128hex unguarded
  return self~hex(CryptoNativeCall("siphash128", arg(1)~x2c, arg(2)))
::method chacha20 unguarded
  return CryptoNativeCall("chacha20", arg(1)~x2c, arg(2)~x2c, arg(3))
::method ed25519keypairhex unguarded
  return self~hex(CryptoNativeCall("ed25519.keypair", arg(1)~x2c))
::method ed25519signhex unguarded
  return self~hex(CryptoNativeCall("ed25519.sign", arg(1)~x2c, arg(2)))
::method ed25519verify unguarded
  return CryptoNativeCall("ed25519.verify", arg(1)~x2c, arg(2)~x2c, arg(3))
::method rsaKeypair unguarded
  return CryptoNativeCall("rsa.keypair", arg(1), arg(2), arg(3))
::method rsaGenerate unguarded
  return CryptoNativeCall("rsa.generate", arg(1))
::method rsaModexp unguarded
  return CryptoNativeCall("rsa.modexp", arg(1), arg(2), arg(3))
::method rsaEncrypt unguarded
  return CryptoNativeCall("rsa.encrypt", arg(1), arg(2), arg(3))
::method rsaDecrypthex unguarded
  return CryptoNativeCall("rsa.decrypt", arg(1), arg(2), arg(3))
::method ed448keypairhex unguarded
  return self~hex(CryptoNativeCall("ed448.keypair", arg(1)~x2c))
::method compatText unguarded
  return CryptoNativeCall(arg(1)~changeStr("_", "."), arg(2))

::routine CryptoNativeCall external "LIBRARY rxcryptonative CryptoNative"

::routine rx_native_request_bytes public
  use strict arg value
  if value~isa(.RuntimeExactBytes) then return value~bytes
  return value~string

::routine rx_native_request_tagged_bytes public
  use strict arg value
  if value~isa(.RuntimeExactBytes) then return value~bytes
  text = value~string
  if left(text, 4) \= "hex:" then return .nil
  hexText = substr(text, 5)~lower
  if \rx_native_is_hex(hexText, 0) then if hexText \== "" then return .nil
  return x2c(hexText)

/* Lower-case hex of an even length; wanted = 0 means any non-empty length. */
::routine rx_native_is_hex public
  use strict arg text, wanted
  if wanted > 0 then if text~length \= wanted then return .false
  if text == "" then return .false
  if text~length // 2 \= 0 then return .false
  return verify(text, "0123456789abcdef") = 0

::routine rx_native_has_all public
  use strict arg request, names
  do name over names~makeArray(" ")
    if \request~hasIndex(name) then return .false
  end
  return .true

::routine rx_native_le_bytes_to_decimal public
  numeric digits 2000
  use strict arg bytes
  value = 0
  do i = bytes~length to 1 by -1
    value = value * 256 + c2d(substr(bytes, i, 1))
  end
  return value

/* "n|e|d|phi" (decimal) into the desktop's keypair Directory. */
::routine rx_native_keypair public
  use strict arg text
  parse var text n "|" e "|" d "|" phi
  kp = .Directory~new; kp["n"] = n; kp["e"] = e; kp["d"] = d; kp["phi"] = phi
  return kp

