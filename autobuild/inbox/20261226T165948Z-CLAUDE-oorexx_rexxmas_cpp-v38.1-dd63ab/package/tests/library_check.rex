/* library_check.rex - entry points of a library outside the interpreted program (CppLibrary, CppLibOpenSsl), v38.1.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.
   The answers in examples/openssl/digests.exp are those of the real OpenSSL (libcrypto 3, g++ 13.3) on the same program. */
numeric digits 40
parse source . . me; root = left(me, lastpos("/", me, lastpos("/", me) - 1)); nl = "0a"x; bad = 0
source = charin(root"examples/openssl/digests.cpp", 1, chars(root"examples/openssl/digests.cpp")); want = charin(root"examples/openssl/digests.exp", 1, chars(root"examples/openssl/digests.exp"))
e = .CppEngine~new; e~addLibrary(.CppLibOpenSsl~new); e~run(source, "")
if e~output \== want then do; say "FAIL the digests differ from OpenSSL"; bad += 1; end
if e~foreignJournal~items \= 4 then do; say "FAIL the journal has" e~foreignJournal~items "entries, not 4"; bad += 1; end
else do
  j = e~foreignJournal[1]
  if j["library"] \== "openssl" | j["function"] \== "SHA256" | j["bytesIn"] \= 3 | left(j["output"], 8) \== "ba7816bf" | j["input"] \== j["output"] then do; say "FAIL the first journal entry"; bad += 1; end
  say "provider of SHA256:" j["provider"]
end
head = "#include <openssl/sha.h>" || nl
bad += refused("without the library the header is not there", .nil, head || "int main(){}", "no such header")
bad += refused("input that was never set", 1, head || "int main(){ unsigned char in[4]; in[0] = 1; unsigned char md[32]; SHA256(in, 4, md); }", "UB refused")
bad += refused("input past the end", 1, head || "int main(){ unsigned char in[2] = {1, 2}; unsigned char md[32]; SHA256(in, 3, md); }", "UB refused")
bad += refused("output too small", 1, head || "int main(){ unsigned char in[2] = {1, 2}; unsigned char md[8]; SHA256(in, 2, md); }", "UB refused")
bad += refused("input after delete", 1, head || "int main(){ unsigned char* in = new unsigned char[2]; in[0] = 1; in[1] = 2; delete[] in; unsigned char md[32]; SHA256(in, 2, md); }", "refused")
bad += refused("md == NULL", 1, head || "int main(){ unsigned char in[1] = {1}; SHA256(in, 1, 0); }", "API_UNSUPPORTED")
bad += refused("SHA1 is not there", 1, head || "int main(){ unsigned char in[1] = {1}; unsigned char md[20]; SHA1(in, 1, md); }", "API_UNSUPPORTED")
own = .CppEngine~new; own~addLibrary(.CppLibOpenSsl~new); own~run("#include <iostream>" || nl || "int SHA256(int a, int b, int c){ return a + b + c; }" || nl || "int main(){ std::cout << SHA256(1, 2, 3); }", "")
if own~output \== "6" | own~foreignJournal~items \= 0 then do; say "FAIL the program's own SHA256 must win"; bad += 1; end
say "library:" 10 - bad "ok," bad "fail"
exit bad > 0
refused: procedure
  use arg label, withLibrary, source, word
  e = .CppEngine~new; if withLibrary \= .nil then e~addLibrary(.CppLibOpenSsl~new)
  signal on syntax name saidNo
  e~run(source, "")
  say "FAIL" label "- it ran"
  return 1
  saidNo:
    if pos(word, condition("O")~message) > 0 then return 0
    say "FAIL" label "-" condition("O")~message
    return 1
::requires "CppLibOpenSsl.cls"
