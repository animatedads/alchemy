/* connector_check.rex - the C++ adapter on the shared library connector (CppConnectorLibrary), v38.2.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.  The connector core is by Luna / ChatGPT.
   The digests in examples/openssl/digests.exp are those of the real OpenSSL (libcrypto 3, g++ 13.3) on the same program. */
numeric digits 40
parse source . . me; root = left(me, lastpos("/", me, lastpos("/", me) - 1)); nl = "0a"x; bad = 0; n = 0
source = charin(root"examples/openssl/digests.cpp", 1, chars(root"examples/openssl/digests.cpp")); want = charin(root"examples/openssl/digests.exp", 1, chars(root"examples/openssl/digests.exp"))
kept = .nil
do flavour over .array~of("gcc", "aix-openxl", "ile")            /* a digest is a stream of bytes: the same on every flavour, big-endian or not */
  connector = .OpenSslConnector~modelled; e = engineOf(flavour); e~addLibrary(.CppLibOpenSsl~new(connector)); e~run(source, "")
  n += 1; if e~output \== want then do; say "FAIL the digests on" flavour; bad += 1; end
  events = connector~journal; first = events[1]
  n += 1; if events~items \= 4 | first["status"] \== "OK" | first["replayable"] \= 1 | first["writes"]~items = 0 | first["guestAbi"]["flavour"] \== flavour then do; say "FAIL the events on" flavour; bad += 1; end
  n += 1; if e~foreignJournal~items \= 4 then do; say "FAIL the short journal on" flavour; bad += 1; end
  if flavour == "aix-openxl" then kept = events
end
/* replay: the recorded events in place of the provider; no crypto runs */
replay = .LibraryConnector~new(.OpenSslContract~digests, .RecordedProvider~new(kept)); e = engineOf("aix-openxl"); e~addLibrary(.CppLibOpenSsl~new(replay)); e~run(source, "")
n += 1; if e~output \== want | replay~journal[1]["providerKind"] \== "RECORDED" then do; say "FAIL the replay"; bad += 1; end
n += 1; bad += refused("a replay on another guest ABI", "gcc", .CppLibOpenSsl~new(.LibraryConnector~new(.OpenSslContract~digests, .RecordedProvider~new(kept))), source, "CONNECTOR_REFUSED")
n += 1; bad += refused("a replay with another input", "aix-openxl", .CppLibOpenSsl~new(.LibraryConnector~new(.OpenSslContract~digests, .RecordedProvider~new(kept))), changestr('"abc"', source, '"abd"'), "CONNECTOR_REFUSED")
head = "#include <openssl/sha.h>" || nl
n += 1; bad += refused("without the library the header is not there", "gcc", .nil, head || "int main(){}", "no such header")
n += 1; bad += refused("input that was never set", "gcc", .CppLibOpenSsl~new, head || "int main(){ unsigned char in[4]; in[0] = 1; unsigned char md[32]; SHA256(in, 4, md); }", "UB refused")
n += 1; bad += refused("input past the end", "gcc", .CppLibOpenSsl~new, head || "int main(){ unsigned char in[2] = {1, 2}; unsigned char md[32]; SHA256(in, 3, md); }", "UB refused")
n += 1; bad += refused("output too small", "gcc", .CppLibOpenSsl~new, head || "int main(){ unsigned char in[2] = {1, 2}; unsigned char md[8]; SHA256(in, 2, md); }", "UB refused")
n += 1; bad += refused("input after delete", "gcc", .CppLibOpenSsl~new, head || "int main(){ unsigned char* in = new unsigned char[2]; in[0] = 1; in[1] = 2; delete[] in; unsigned char md[32]; SHA256(in, 2, md); }", "refused")
n += 1; bad += refused("md == NULL", "gcc", .CppLibOpenSsl~new, head || "int main(){ unsigned char in[1] = {1}; SHA256(in, 1, 0); }", "API_UNSUPPORTED")
n += 1; bad += refused("SHA1 is not in the contract", "gcc", .CppLibOpenSsl~new, head || "int main(){ unsigned char in[1] = {1}; unsigned char md[20]; SHA1(in, 1, md); }", "SHA1")
own = .CppEngine~new; own~addLibrary(.CppLibOpenSsl~new); own~run("#include <iostream>" || nl || "int SHA256(int a, int b, int c){ return a + b + c; }" || nl || "int main(){ std::cout << SHA256(1, 2, 3); }", "")
n += 1; if own~output \== "6" | own~foreignJournal~items \= 0 then do; say "FAIL the program's own SHA256 must win"; bad += 1; end
/* typed integers: a number goes across as a number; in the guest it has the byte order of the flavour */
fixture = '#include <fixture.h>' || nl || '#include <cstdio>' || nl || 'int main(){ int out = 0; long long wide = 0; int r = fx_add(40000, -66, &out); fx_wide(&wide); unsigned char* p = reinterpret_cast<unsigned char*>(&out); unsigned char* q = reinterpret_cast<unsigned char*>(&wide);' || nl ,
  || 'printf("%d %d %lld %02x%02x%02x%02x %02x%02x", r, out, wide, p[0], p[1], p[2], p[3], q[0], q[7]); }'
n += 1; bad += fixtureRun("gcc", fixture, "39934 39934 -2 fe9b0000 feff")
n += 1; bad += fixtureRun("aix-openxl", fixture, "39934 39934 -2 00009bfe fffe")
n += 1; bad += fixtureRun("ile", fixture, "39934 39934 -2 00009bfe fffe")
n += 1; bad += refused("a number too great for the contract", "gcc", .CppConnectorLibrary~new(fixtureConnector()), '#include <fixture.h>' || nl || 'int main(){ int out; long big = 5000000000; fx_add(big, 1, &out); }', "CONNECTOR_REFUSED")
say "connector:" n - bad "ok," bad "fail"
exit bad > 0
engineOf: procedure
  use arg flavour
  e = .CppEngine~new
  if flavour == "aix-openxl" then e~dialect = .CppDialectOpenXlAix~new
  if flavour == "ile" then e~dialect = .CppDialectIle~new
  return e
fixtureConnector: procedure
  contract = .LibraryContract~new("fixture", "0.1", .directory~new~~put(.directory~new~~put("#define FX 1" || "0a"x, "fixture.h"), "c++"))
  i32 = .directory~new~~put(32, "bits")~~put(1, "signed"); i64 = .directory~new~~put(64, "bits")~~put(1, "signed")
  contract~addFunction(.FunctionContract~new("fx_add", .array~of(.ParamContract~new("a", "INT", i32), .ParamContract~new("b", "INT", i32), .ParamContract~new("out", "INT_OUT", i32)), .ParamContract~new("return", "INT", i32)))
  contract~addFunction(.FunctionContract~new("fx_wide", .array~of(.ParamContract~new("out", "INT_OUT", i64)), .ParamContract~new("return", "VOID")))
  return .LibraryConnector~new(contract, .FixtureProvider~new("fixture", "DUMMY", "canonical"))
fixtureRun: procedure
  use arg flavour, source, want
  e = engineOf(flavour); e~addLibrary(.CppConnectorLibrary~new(fixtureConnector()))
  signal on syntax name broke
  e~run(source, "")
  if e~output == want then return 0
  say "FAIL integers on" flavour "want ["want"] got ["e~output"]"
  return 1
  broke:
    say "FAIL integers on" flavour "-" condition("O")~message
    return 1
refused: procedure
  use arg label, flavour, library, source, word
  e = engineOf(flavour); if library \= .nil then e~addLibrary(library)
  signal on syntax name saidNo
  e~run(source, "")
  say "FAIL" label "- it ran"
  return 1
  saidNo:
    if pos(word, condition("O")~message) > 0 then return 0
    say "FAIL" label "-" condition("O")~message
    return 1
::requires "CppLibOpenSsl.cls"
::requires "CppDialectIle.cls"
::requires "CppDialectOpenXlAix.cls"
::class FixtureProvider subclass LibraryProvider
::method invoke
  numeric digits 40
  use strict arg name, values
  if name == "fx_add" then do; sum = values["a"] + values["b"]; return .ConnectorResult~new(sum~string, .directory~new~~put(sum~string, "out")); end
  return .ConnectorResult~new("", .directory~new~~put("-2", "out"))
