/* EstateCrypto.cls - one place where an Estate Jobs process gets its
 * cryptography: Crypto's Foreign Runtime provider (OpenSSL), installed once
 * per process, and SHA-256 over a file read in bounded windows.
 *
 * Every Estate Jobs process that digests material installs the provider
 * first: the node at boot, bin/unit.rex and bin/material.rex at start.
 * From Crypto v0.8.6 the SHA256 class keeps at most 64 KiB and then
 * streams into one OpenSSL EVP context, so memory does not grow with the
 * input (REQ-00008837/-8859). The file is read through Storage Fabric's own
 * byte source (StorageLocalFileByteSource: at-most reads, size and
 * timestamp fence), 64 KiB at a time: no sha256sum subprocess.
 *
 * With crypto.requireAccelerated (the default), a digest of more than 64 KiB
 * that did not stream through foreign.openssl.crypto is refused: the
 * portable ooRexx engine is about 200 times slower, and a job sized for
 * OpenSSL would quietly take hours.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */
::class EstateCrypto public

/* Install once; answers .true when SHA-256 is answered by OpenSSL. Raises
   when it is not and crypto.requireAccelerated is true. */
::method install class
  expose installed accelerated required
  use strict arg config
  if var("installed") then if installed \== .nil then return accelerated
  libDir = .EstateNatives~new(config)~libDir
  broker = .RuntimeImplementationBroker~new
  installed = .CryptoForeignRuntimeInstaller~install(libDir || "/openssl_direct.bridge.json", broker, 1000, "foreign.openssl.crypto", libDir || "/openssl_compat.bridge.json")
  d = .SHA256~new("abc")~digest
  if d \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then raise syntax 88.900 array("SHA-256 gave a wrong answer at start")
  e = broker~lastEvidence
  accelerated = .false
  if e \== .nil then if e~providerId == "foreign.openssl.crypto" & e~outcomeCode == "COMPLETED" then accelerated = .true
  required = .true
  c = .EstateFiles~plain(config~setting("crypto"))
  if c \== .nil then if c~hasIndex("requireAccelerated") then required = (c["requireAccelerated"] == .true)
  if \accelerated & required then raise syntax 88.900 array("crypto provider not answering and crypto.requireAccelerated is true; run: rexx bin/estate.rex check")
  return accelerated

::method installed class
  expose installed
  if \var("installed") then return .false
  return installed \== .nil

/* a SHA-256 stream; check(h, bytes) after the last update */
::method sha256 class
  if \self~installed then raise syntax 88.900 array("EstateCrypto~install has not been called in this process")
  return .SHA256~new

/* more than 64 KiB must have streamed through OpenSSL when it is required */
::method check class
  expose required
  use strict arg h, bytes
  numeric digits 20
  if bytes <= 65536 then return
  if h~streamProviderId == "foreign.openssl.crypto" then return
  if required then raise syntax 88.900 array("SHA-256 of" bytes "bytes did not stream through foreign.openssl.crypto (got" h~streamProviderId || "); crypto.requireAccelerated is true")

/* the lower-case hex SHA-256 of a file, read in 64 KiB windows; the file
   and the stream are closed whatever happens */
::method sha256File class
  use strict arg path
  source = .StorageLocalFileByteSource~new(path)
  h = self~sha256
  signal on syntax name failed
  d = self~feed(source, h)
  source~close
  h~close
  return d
failed:
  source~close
  h~close
  raise propagate

::method feed class private
  use strict arg source, h
  numeric digits 20
  source~openAt(0)
  total = 0
  eof = .false
  do until eof
    chunk = source~readChunk(65536)
    if chunk~size > 0 then h~update(chunk~data)
    total += chunk~size
    eof = chunk~eof
  end
  if total \= source~sizeBytes then raise syntax 88.900 array("read" total "of" source~sizeBytes "bytes")
  self~check(h, total)
  return h~digest

::requires "EstateKit.cls"
::requires "crypto.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "StorageStreaming.cls"
