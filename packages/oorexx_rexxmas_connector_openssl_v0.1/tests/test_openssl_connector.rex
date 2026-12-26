/* test_openssl_connector.rex - the OpenSSL digest connector on the shared core, without any engine.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.
   The wanted digests are the published test vectors of SHA-256, SHA-512 and MD5; the real OpenSSL (libcrypto 3) gives the same. */
numeric digits 40
bad = 0; n = 0
site = .directory~new~~put("test", "engine")~~put(.directory~new~~put("linux-x86-64-lp64", "name")~~put("little", "byteOrder"), "guestAbi")
fox = "The quick brown fox jumps over the lazy dog"
want = .array~of( -
  "SHA256|abc|ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", -
  "SHA256||e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", -
  "SHA256|"fox"|d7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592", -
  "SHA512|abc|ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f", -
  "SHA512|"fox"|07e547d9586f6a73f73fbac0435ed76951218fb7d0c8d788a309d785436bbb642e93a252a954f23912547d1e8a3b5ed6e1bfd7097821233fa0538f3db854fee6", -
  "MD5|abc|900150983cd24fb0d6963f7d28e17f72", -
  "MD5||d41d8cd98f00b204e9800998ecf8427e", -
  "MD5|"fox"|9e107d9d372bb6826bd81d3542a419d6")
connector = .OpenSslConnector~modelled
do line over want
  parse var line name "|" data "|" hex
  n += 1; got = digest(connector, name, data, site)
  if got \== hex then do; say "FAIL" name "of [" || data || "]:" got; bad += 1; end
end
all = xrange("00"x, "ff"x)                       /* every byte value goes through unchanged */
n += 1; if digest(connector, "SHA256", all, site) \== .SHA256~new(all)~digest then do; say "FAIL all 256 byte values"; bad += 1; end
events = connector~journal
n += 1; if events~items \= want~items + 1 then do; say "FAIL the journal has" events~items "events"; bad += 1; end
first = events[1]
n += 1; if first["schema"] \== "rexxmas.connector.event/1" | first["function"] \== "SHA256" | first["status"] \== "OK" | first["replayable"] \= 1 | first["providerKind"] \== "MODELLED" then do; say "FAIL the first event" first["schema"] first["function"] first["status"] first["replayable"] first["providerKind"]; bad += 1; end
say "provider:" first["providerId"] first["providerKind"]
/* replay: a fresh connector on the recorded events gives the same digests in the same order, with no crypto at all */
replay = .LibraryConnector~new(.OpenSslContract~digests, .RecordedProvider~new(events))
do line over want
  parse var line name "|" data "|" hex
  n += 1; got = digest(replay, name, data, site)
  if got \== hex then do; say "FAIL replay of" name "of [" || data || "]:" got; bad += 1; end
end
/* a replay that differs is refused */
other = .LibraryConnector~new(.OpenSslContract~digests, .RecordedProvider~new(events))
n += 1; bad += refused(other, "SHA256", "abd", 3, 32, site, "another input in the replay")
n += 1; bad += refused(.OpenSslConnector~modelled, "SHA256", "abc", 4, 32, site, "a length that is not the length of the data")
n += 1; bad += refused(.OpenSslConnector~modelled, "SHA256", "abc", 3, 20, site, "an output that is too small")
n += 1; bad += refused(.OpenSslConnector~modelled, "SHA1", "abc", 3, 20, site, "a function that is not in the contract")
say "openssl connector:" n - bad "ok," bad "fail"
exit bad > 0
digest: procedure
  use arg connector, name, data, site
  values = .directory~new~~put(data, "d")~~put(length(data)~string, "n")~~put(word("32 64 16", wordpos(name, "SHA256 SHA512 MD5")), "md")
  answer = connector~call(name, values, site)
  seq = connector~journal~items
  connector~finishWrites(seq, .array~of(seq), 1)
  if answer~returnValue \== "md" then return "the return value is" answer~returnValue
  return c2x(answer~outputs["md"])~lower
refused: procedure
  use arg connector, name, data, count, capacity, site, label
  signal on syntax name saidNo
  connector~call(name, .directory~new~~put(data, "d")~~put(count~string, "n")~~put(capacity~string, "md"), site)
  say "FAIL" label "- it was answered"
  return 1
  saidNo:
    if pos("CONNECTOR_REFUSED", condition("O")~message) > 0 then return 0
    say "FAIL" label "-" condition("O")~message
    return 1
::requires "RexxmasOpenSslConnector.cls"
