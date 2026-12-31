/* library.rex -- libraries that the host adds: what crosses, what is refused,
 *  what is written down and played again.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-26. */
parse source . . me; here = me~left(me~lastPos("/")); .local["OC.N"] = 0; .local["OC.BAD"] = 0
f = here"library/digest.m"; src = slurp(f); want = slurp(f".expected")
r = play(src); call is "digests, as Python's hashlib has them", r["output"], want
call is "five calls written down", r["library"]~items, 5
v = .ConnectorCodec~decode(r["library"][1]); call is "a place for each byte written", v["writes"]~items v["replayable"], "32 1"
call is "the line in the event", v["site"]["line"] v["site"]["engine"] v["guestAbi"]["name"], "10 rexxmas-objc macos-arm64-le"
t = r["recording"]~freeze; g = .OcRecording~load(t); call is "kept and read, the same text", g~freeze == t, 1
call is "played again, the provider not asked", g~confirm(engine(.Never~new)), 1
call is "played without a connector", why(g, .OcEngine~new), "the run called a library: add its connector first, for the contract."
h = .OcRecording~load(t); l = h~library; w = .ConnectorCodec~decode(l[2]); w["function"] = "CC_MD5"; l[2] = .ConnectorCodec~encode(w)
call is "played with another second call", h~confirm(engine(.Never~new)), 0
h = .OcRecording~load(t); l = h~library; l~delete(5); call is "played with a call too few", h~confirm(engine(.Never~new)), 0

d = 'NSData *d = [@"abc" dataUsingEncoding:4]; unsigned char h[32];'
call no "a buffer one byte too short", 'unsigned char k[31]; CC_SHA256("abc", 3, k);', "OUT_OF_BOUNDS"
call no "more bytes than there are", d 'CC_SHA256(d.bytes, 4, h);', "OUT_OF_BOUNDS"
call no "bytes nobody set", d 'unsigned char u[4]; u[0] = 1; CC_SHA256(u, 4, h);', "UNINITIALIZED"
call no "nowhere to write", d 'CC_SHA256(d.bytes, 3, NULL);', "NULL_POINTER"
call no "nothing to read", d 'CC_SHA256(NULL, 3, h);', "NULL_POINTER"
call no "written into const", 'NSData *z = [NSData dataWithBytes:"0123456789012345678901234567890" length:32]; CC_SHA256("abc", 3, (unsigned char *)z.bytes);', "CONST"
call no "an argument missing", d 'CC_SHA256(d.bytes, h);', "ARGUMENTS"
call no "a length below nothing", d 'CC_SHA256(d.bytes, -1, h);', "OUT_OF_BOUNDS"
call no "what the provider has not", d 'unsigned char m[16]; CC_MD5(d.bytes, 3, m);', "LIBRARY"
call no "memory given back", 'char *m = malloc(3); memcpy(m, "abc", 3); free(m); unsigned char h[32]; CC_SHA256(m, 3, h);', "USE_AFTER_FREE"
r = play(prog('NSData *d = [[NSData alloc] initWithBytes:"abc" length:3]; const void *p = d.bytes; [d release]; unsigned char h[32]; CC_SHA256(p, 3, h);'), "mrc")
call is "bytes of a freed NSData", r["code"] calls(r), "USE_AFTER_FREE 0"
call no "bytes of data that grew", 'NSMutableData *d = [NSMutableData dataWithLength:3]; const void *p = d.bytes; [d setLength:9]; unsigned char h[32]; CC_SHA256(p, 3, h);', "DANGLING"

r = play(prog('unsigned char h[32]; CC_SHA256("abc", 3, h); printf("%02x\n", h[0]);', 'unsigned char *CC_SHA256(const void *d, CC_LONG n, unsigned char *md) { md[0] = 1; return md; }'))
call is "a function of the program's own wins", r["output"] calls(r), "01" || "0a"x 0
e = engine(.CommonDigestModel~new); e~dummy("CC_SHA256"); r = e~run(prog('unsigned char h[32]; CC_SHA256("abc", 3, h); printf("dummy\n");'))
call is "a dummy wins", r["output"] calls(r), "dummy" || "0a"x 0
e = engine(.CommonDigestModel~new); e~fault(.array~of("ANSWER", "CC_SHA256", 2, "NULL")); r = e~run(prog('unsigned char h[32]; for (int i = 0; i < 3; i++) printf("%d", CC_SHA256("abc", 3, h) == NULL);'))
call is "a fault at the second call", r["output"] calls(r), "010 2"
r = .OcEngine~new~run(prog('unsigned char h[32]; CC_SHA256("abc", 3, h);')); call is "without the library", r["code"], "UNDECLARED"

/* numbers out, text in, a count that is known afterwards */
n = "0a"x; s = '#import <kit.h>' || n || 'char b[8]; int k = 7; long long big = 0; int a = kit_name("Ada", b, sizeof b, &k, &big); printf("%d %d %s %lld %u\n", a, k, b, big, kit_twice(3000000000u)); kit_none(); printf("%zu\n", strlen("four"));'
r = play(prog(s)); call is "INT_OUT, CSTRING_IN, INT, VOID", r["output"], "-3 -5 HI -9007199254740993 1705032704" || n || "44" || n
g = .OcRecording~load(r["recording"]~freeze); call is "that played again", g~confirm(engine(.Never~new)), 1
call no "a pointer to another size", '#import <kit.h>' || n || 'char b[8]; long long k, big; kit_name("Ada", b, 8, &k, &big);', "TYPE"
r = play(prog('#import <kit.h>' || n || 'char b[8]; int k; long long big; kit_name("Ada", b, 8, &k, &big); printf("%c", b[5]);')); call is "beyond what was written stays unset", r["code"], "UNINITIALIZED"
p = .OcProject~new; p~add("main.m", '#import "D.h"' || n || 'int main(void) { unsigned char h[CC_SHA256_DIGEST_LENGTH]; first(h); printf("%02x\n", h[0]); return 0; }')
p~add("D.h", '#import <Foundation/Foundation.h>' || n || '#import <CommonCrypto/CommonDigest.h>' || n || 'void first(unsigned char *h);')
p~add("D.m", '#import "D.h"' || n || '#import <CommonCrypto/CommonDigest.h>' || n || 'void first(unsigned char *h) { CC_SHA256("abc", (CC_LONG)3, h); }')
r = play(p~source); call is "several files, the header read twice", r["output"], "ba" || n
/* one provider under another's names */
e = .OcEngine~new; e~addLibrary(.LibraryConnector~new(commonCryptoContract(), .CommonDigestFrom~new(.Swap~new)))
r = e~run(prog('unsigned char h[64]; CC_MD5("ab", 2, h); printf("%c%c%c ", h[0], h[1], h[15]); CC_SHA512("c", 1, h); printf("%c%c", h[0], h[63]);')); call is "asked of a provider for openssl", r["output"], "MD6 S4"
r = e~run(prog('unsigned char h[20]; CC_SHA1("ab", 2, h);')); call is "what openssl 0.1 has not", r["code"], "LIBRARY"
say .local["OC.N"] - .local["OC.BAD"] "of" .local["OC.N"] "library checks right"; exit .local["OC.BAD"] > 0

::routine is
  use strict arg what, got, want
  .local["OC.N"] += 1; if got == want then return
  .local["OC.BAD"] += 1; say "WRONG" what || ":" got "wanted" want
::routine calls
  use strict arg r
  if r~hasIndex("library") then return r["library"]~items; return 0
::routine prog
  use strict arg body, before = ""
  return "#import <Foundation/Foundation.h>" || "0a"x || "#import <CommonCrypto/CommonDigest.h>" || "0a"x || before || "0a"x || "int main(void) { @autoreleasepool {" || "0a"x || body || "0a"x || "} return 0; }"
::routine no
  use strict arg what, body, code
  r = play(prog(body)); call is what, r["code"], code
::routine why
  use strict arg g, e
  signal on syntax name so
  return g~confirm(e)
so: return condition("O")~message
::routine play
  use strict arg src, mode = ""
  e = engine(.CommonDigestModel~new); e~keepJournal = .true; return e~run(src, mode)
::routine engine
  use strict arg provider
  e = .OcEngine~new; e~addLibrary(.LibraryConnector~new(commonCryptoContract(), provider))
  k = .Kit~new; if provider~isA(.Never) then k = provider
  h = .directory~new; c = .directory~new; c["kit.h"] = "#define KIT 1"; h["objc"] = c; l = .LibraryContract~new("kit", "1", h)
  l~addFunction(.FunctionContract~new("kit_name", .array~of(part("name", "CSTRING_IN"), part("out", "BYTES_OUT", "lengthParam", "room"), part("room", "INT", "bits", 64, "signed", 0), part("k", "INT_OUT", "bits", 32, "signed", 1), part("big", "INT_OUT", "bits", 64, "signed", 1)), part("r", "INT", "bits", 32, "signed", 1)))
  l~addFunction(.FunctionContract~new("kit_twice", .array~of(part("n", "INT", "bits", 32, "signed", 0)), part("r", "INT", "bits", 32, "signed", 0)))
  l~addFunction(.FunctionContract~new("kit_none", .array~new, part("r", "VOID")))
  l~addFunction(.FunctionContract~new("strlen", .array~of(part("s", "CSTRING_IN")), part("r", "INT", "bits", 64, "signed", 0)))
  e~addLibrary(.LibraryConnector~new(l, k)); return e
::routine part
  d = .directory~new; do i = 3 to arg() by 2; d[arg(i)] = arg(i + 1); end
  return .ParamContract~new(arg(1), arg(2), d)
::class Kit subclass LibraryProvider
::method init
  self~init:super("kit", "MODELLED", "canonical")
::method invoke
  use strict arg name, v
  o = .directory~new
  select case name
    when "kit_name" then do; o["out"] = "HI" || "00"x; o["k"] = -5; o["big"] = "-9007199254740993"; return .ConnectorResult~new(-3, o); end
    when "kit_twice" then do; numeric digits 20; return .ConnectorResult~new(v["n"] * 2 // 2 ** 32, o); end
    when "strlen" then return .ConnectorResult~new(44, o)             /* wrong on purpose: it shows who answered */
    otherwise return .ConnectorResult~new("", o)
  end
::class Swap subclass LibraryProvider                       /* gives name and size back, to see what came through */
::method init
  self~init:super("swap", "DUMMY", "canonical")
::method invoke
  use strict arg name, v
  o = .directory~new; o["md"] = (name || copies(".", 64))~left(v["md"] - 1) || right(v["md"], 1); return .ConnectorResult~new("md", o)
::class Never subclass LibraryProvider
::method init
  self~init:super("never", "DUMMY", "canonical")
::method invoke
  raise syntax 88.900 array("the provider was asked")
::requires "OcEngine.cls"
::requires "OcRecord.cls"
::requires "OcProject.cls"
::requires "CommonCrypto.cls"
::routine slurp                                  /* a file read whole and closed: autobuild allows 1,024 open files */
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
