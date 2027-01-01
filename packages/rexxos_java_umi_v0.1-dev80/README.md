# Java uMI profile target: Java ME Embedded scope, bare-metal x86_64
Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).

Oracle Java ME Embedded reached x86 only as OS-hosted Linux/x86
builds/previews and Windows/x86 SDK emulation; production ports
were ARM with an OS/RTOS adaptation layer and closed binaries.
This guest is the opposite shape: freestanding x86_64, no OS, no
libc, boots in the qemu-umi slot under BIOS 4 (adopted
2026-12-19; BIOS 3 is the frozen 2026-12-15 record), classes arrive in
DOWN slots. Scope target is therefore the ME *API profile*, not
the Oracle distribution.

## In scope (CLDC/MEEP-shaped core)
- java.lang: Object, String, StringBuffer/Builder, Math, wrappers,
  Character, System (properties report CLDC-1.1 / MEEP-8.0 /
  qemu-umi), Runtime, Thread/Runnable, Throwable hierarchy,
  synchronized monitors
- java.util: Vector, Hashtable, HashMap, ArrayList, Deque,
  Iterator/Enumeration, Calendar/GregorianCalendar, Date, Random
- java.io: PrintStream/Writer, ByteArray in/out, Data in/out
  (writeInt/readInt/writeUTF/readUTF...), stream read/write/close
- java.time: LocalDateTime/LocalDate/LocalTime basics
- javax.microedition.midlet.MIDlet lifecycle stubs
- Job-brought runtime classes (e.g. all 42 NetRexxR.jar classes)
  executing as ordinary bytecode

## Out of scope
- AWT/Swing/LCDUI graphics, MMAPI media, PIM, Bluetooth, etc.
- File system, sockets, processes: a uMI is networkless; I/O is
  the DOWN/UP banks and serial. Connector-style APIs would map to
  bank slots, not host devices.
- Reflection beyond getMethod/invoke/newInstance, invokedynamic other
  lambdas, JNI.

## Measured (2026-12-15, TCG)
Guest ELF ~60KB (dev1 was 11,244 B; growth is the java core +
NetRexx-capable limits), 8MiB arena, 40MiB guest RAM template
shared copy-on-write across the pool. ME test job (Random seeded,
Vector, Hashtable, Data streams round-trip, getProperty) result
12980 PASS 8/8; Thread/synchronized 2000 PASS 8/8; real NetRexx
testdate PASS 8/8. KVM/PSS unconfirmed on this host.
dev15: elapsed formatting fixed (StringBuffer.append(char[]) was
treating the array as a String); testdate output now fully correct
including time('E')/time('R'). String.format %s/%d/%f/%c added.
dev16: job output captured into UP log (count=1, outlen, result||log;
parent writes job.log), uncaught exceptions print method chain into
the log, invokedynamic StringConcatFactory.makeConcatWithConstants
(modern javac string concat) supported, CP tags 15-20 parsed.
dev17: collections grow beyond 256 (doubling), HashMap put replaces
and returns old, remove/containsKey/containsValue/set/add(index)/
clear; reflection Class.forName/getMethod/Method.invoke/newInstance;
Double.parseDouble/toString real.
dev18: per-object monitors (was one global lock), Object.wait/
notify/notifyAll on green threads; producer/consumer proof PASS 8/8.
dev19: bank wait halts on local APIC timer (~1ms) instead of
pause-spinning; IDT + IRQ handler with APIC EOI, APIC MMIO mapped.
dev20: java.util.concurrent core on the green threads --
AtomicInteger/AtomicLong/AtomicBoolean (get/set/getAndSet/
compareAndSet/increment/addAndGet...), CountDownLatch (await parks
the thread, countDown wakes all), Semaphore (acquire parks,
tryAcquire/release/availablePermits), Executors.newFixedThreadPool/
newSingleThreadExecutor/newCachedThreadPool with real worker threads
and a 32-deep task queue, ExecutorService.submit(Runnable/Callable)/
execute/shutdown/awaitTermination, Future.get/isDone. Proof job:
pool of 2, two tasks x 1000 AtomicInteger increments, latch await,
Callable Future 42, semaphore acquire/tryAcquire/release, long
constants -- result 2045 PASS 8/8. Also fixed: 64-bit long/double
constant-pool entries were truncated to 32 bits (ldc2_w), and
lconst_0/lconst_1 were swapped. Limits: Future.get does not rethrow
task exceptions as ExecutionException; awaitTermination timeout not
modelled; cached pool is 4 workers; queue 32; green threads on one
vCPU interleave, not parallel. Regressions PASS 8/8: real NetRexx
testdate, ME test 12980, producer/consumer 42, Thread/synchronized
2000; serial suite exit 33; template sha256 unchanged.
dev21: Arrays.sort/binarySearch, StringBuilder insert/delete/
replace/reverse real, LinkedBlockingQueue put/take/poll/peek,
java.util.Timer schedule on green thread. Proof 167 PASS 8/8.
dev22: invokedynamic LambdaMetafactory -- capturing lambdas and
method references via bootstrap impl MethodHandle; lambda object
carries impl class/method/descriptor + captured args, SAM call
dispatches to impl. Proof captured 40 + 2 = 42 PASS 8/8.
dev23: java.util.stream on the dev22 lambdas -- IntStream/LongStream/
Stream range/rangeClosed/of/empty/concat/iterate(capped 32, eager),
filter/map/mapToObj/mapToInt/peek/limit/skip/distinct/sorted,
sum/count/toArray/reduce/forEach/anyMatch/allMatch/noneMatch/
findFirst/min/max/average, Arrays.stream, Collection.stream,
Optional/OptionalInt/Long/Double (of/empty/isPresent/get/orElse/
orElseGet/ifPresent/map/filter). Streams are eager materialised
arrays, not lazy pipelines; parallel() is sequential. Proof job:
rangeClosed filter even map square sum 220 + range map reduce 15 +
Arrays.stream distinct sorted limit sum 3 + Stream.of strings filter
count 2 + findFirst orElse 6 + forEach into captured AtomicInteger 4
+ anyMatch 1 = 251 PASS 8/8. Regressions PASS 8/8: lambda 42,
concurrent 2045, ME 12980, real NetRexx testdate; serial exit 33;
template sha256 unchanged.
dev24: Collectors toList/toSet/joining/counting/summingInt/
averagingInt/groupingBy/toMap via Stream.collect; regex engine
(. * + ? [..] [^..] ^ $ \d \w \s) behind Pattern/Matcher and
String.matches/replaceAll/replaceFirst/split. Proof 25 PASS 8/8.
dev25: regex capture groups (group(n)/groupCount/start(n)/end(n)),
alternation, {n} {n,} {n,m} quantifiers, non-capturing groups;
java/util/List/Set/Collection/Map interface dispatch to collections.
Proof 20 PASS 8/8.
dev26: wrapper objects are real objects (valueOf/<init> store value,
intValue/equals/compareTo/toString unwrap); reflect/Field
get/set/getInt/setInt on instance and static fields; Throwable
message stored, getMessage returns it. Proof 59 PASS 8/8.
dev27: java.math.BigInteger (base-1e9 limbs, add/sub/mul/divide/
mod/pow/gcd/compareTo/toString, String constructor) and
java.nio.ByteBuffer (allocate/put/get/putInt/getInt/putLong/
getLong/flip/clear/position/limit/remaining). Proof 55 PASS 8/8.
dev28: java.math.BigDecimal on BigInteger (String/double/long
constructors, valueOf, add/subtract/multiply/divide with scale,
setScale, compareTo/equals, movePoint, stripTrailingZeros,
int/doubleValue, toString). Also bank-wait race fix: sequence word
must match frame gen/inv before dispatch (Claude REQ-00011989,
partial byte-wise poke read). Proof 18 PASS 8/8.
dev29: javax.microedition.rms RecordStore/RecordEnumeration
(open/add/get/set/delete/enumerate, in-guest registry) and
javax.microedition.io Connector (open by URL, in-guest buffer,
openDataInput/OutputStream). Proof 50 PASS 8/8.
dev30: java.time fuller subset (LocalDate/Time/DateTime of/parse/
now, plus/minus days-weeks-months-years-hours-minutes-seconds,
isBefore/isAfter/isEqual/compareTo, getDayOfWeek/getMonth,
isLeapYear/lengthOfMonth/Year, toLocalDate/Time, atTime/atDate),
Instant, Duration/Period between, DateTimeFormatter ofPattern
(y/M/d/H/m/s runs, quoted literals). Proof 40 PASS 8/8.
dev31: java.security.MessageDigest SHA-256 (getInstance/update/
digest/reset; MD5/SHA-1 added dev32), java.util.Base64
encoder/decoder, java.util.UUID (random/fromString/toString/
version), java.util.zip CRC32/Adler32. Proof 309 PASS 8/8
(SHA-256("abc") first byte 0xba, CRC32 check value low byte 0x26).
dev32: MessageDigest MD5 and SHA-1 distinguished by algorithm name
(SHA-256 default), javax.crypto.Mac HmacSHA256 with SecretKeySpec,
java.security.SecureRandom (TSC-seeded xorshift, not a CSPRNG).
new of javax/* classes allocates natively. Proof 628 PASS 8/8
(MD5/SHA-1("abc") and HMAC check values).
dev34: SecureRandom refuses (NoSuchAlgorithmException) when RDRAND
unavailable; TSC fallback is ordinary randomness only (UUID/Random),
never presented as secure entropy. Refusal path untested (host has
RDRAND); PASS path verified 8/8.
dev35: SecureRandom refusal path qualified, and a bypass closed.
dev34 refused in <init> but getInstance shared the Mac branch and
succeeded without RDRAND -- measured with bank-pool-dev35.rex pinning
-cpu qemu64,+rdrand / qemu64,-rdrand (only that flag differs):
dev34 proof 53 with RDRAND, 54 without (constructor refused,
getInstance succeeded, UUID/Random fine). dev35 gives SecureRandom
its own branch: <init>, getInstance and generateSeed all require
RDRAND and raise NoSuchAlgorithmException without it; every next*
draws fresh RDRAND (no xorshift-from-one-seed); an uninitialised
instance refuses at next*; setSeed only supplements an already-secure
instance; getAlgorithm reports "RDRAND". Proof bits: 1 ctor ok,
2 ctor refused, 4 getInstance ok, 8 getInstance refused,
16 UUID v4, 32 Random in range -- 53 with RDRAND, 58 without,
PASS 8/8 both ways (TCG, qemu-umi + BIOS 3). Regressions PASS 8/8:
dev34 digest/HMAC proof 628, real NetRexx testdate (realnetrexx
parent). Limits: RDRAND is the only approved entropy source -- no
RDSEED, no reseeding policy beyond fresh draw per call, algorithm
names other than the default are accepted and all mean RDRAND;
KVM untested on this host.
dev36: freestanding memset/memcpy/memmove/memcmp/strlen provided in
jvm.c. Autobuild dev33+dev35 FAIL: host gcc emits memset/memcpy calls
for loop idioms despite -fno-builtin; local gcc does not. Verified
with -ftree-loop-distribute-patterns: no undefined memory functions.
dev37: UMIOUT01 export count = records actually written (0 with no
OUTPUT slots; Claude REQ-00012079, log stays in stdout). String
jobs: non-class input slot (or arg field) passed to a method taking
an object argument, String result written as result text (Rows proof
"25 1037" PASS 8/8). JString bound 1023 bytes, so large CustomerFile
rows need a larger string representation; typed CRXARG02-style frames
not yet implemented.
dev39: qualification fix only, guest code unchanged from dev37.
Autobuild dev37 FAIL (run 20261218T125347Z, 4.3s): host gcc rebuilt
guest.elf as 3593e0cf... vs locally recorded 4317bc18..., and the
commissioning test exact-hash gate stopped before BIOS/waves. The
-fno-tree-loop-distribute-patterns pin was present; host codegen
still differs. Dev38 reports the rebuilt hash instead of gating on
it, gates on no undefined symbols, and keeps the BIOS 3 hash and
bank-wave gates. Reproducibility claim narrowed accordingly: same
source and behaviour, not byte-identical guest across gcc versions.

## dev39 (2026-12-19)

Guest unchanged. Dev38 Autobuild FAIL run 20261219T121108Z-2377972b3dd5-38896f30: guest rebuild passed (3593e0cf, reported), then BIOS rebuild 60e2b9f2 differed from recorded BIOS 3 724353a4 and the exact-hash gate stopped it before waves. Assembly-only was not toolchain-proof either. Dev39 reports both hashes and gates on rebuild success, no undefined guest symbols, and bank waves.

## dev40 (2026-12-19)

Guest unchanged. Takes Claude REQ-00013223: waves run on the published
BIOS 3 binary (packages/umi_abi2_witness_v0.1-dev4/bios/umi-bios.bin),
gated on pin 724353a4..., rebuild hash reported only. Outside a repo
checkout the test says so and uses the rebuild.

## dev41 (2026-12-19)

Guest unchanged. Tom adopted BIOS 4. Commissioning BIOS source is
BIOS 4 (SVR + LINT0 ExtINT, Claude REQ-00012089; IRQ witness PASS
TCG 6/6 and KVM relayed, Java waves PASS TCG and KVM). Test prefers
a published BIOS 4 binary gated on pin a3cf30db... once witness or
bundles carry it; until then waves run on the rebuild, hash reported.

## dev42 (2026-12-20)

Larger strings, still a fixed bound: JString capacity 8191 bytes (was
1023), so a CustomerFile-sized row fits. Fixed capacity, not
variable-length, because String/StringBuilder <init> and append mutate
the allocation in place. Exceeding the bound now fails loud (guest
finish 17, "JString bound exceeded") instead of truncating silently at
the bank edge or, for concat of two near-bound strings, writing past
the old 1024-byte data. Bank string input/result, concat (both paths),
substring, StringBuilder append/insert/replace, replaceAll, split,
format, joining and invokedynamic concat all use the new bound.
Proof: Rows.compute takes a 5000-byte row in a DOWN slot, checks
length, charAt(4999), substring+concat round-trip equals, and
StringBuilder append to 5001, returns the row whole; waves PASS 8/8
locally under qemu-umi TCG + BIOS 4 rebuild (pin a3cf30db...).
Limits, plainly: bound is still 8191, not unbounded; regex pattern
still truncates at 511, format %s at 60 chars, split at 64 parts;
stream buffers stay 4096 entries and writeUTF/toString now fail loud
past them rather than overflow; each JString allocation is now ~8 KiB
of the 8 MiB arena, so string-heavy jobs GC sooner. KVM not rerun for
dev42; typed CRXARG02-style frames still not implemented. Also carries
the dev41 doc fix (BIOS 4 in the header) that missed publication when
the original dev41 submission landed first.
Audit find, same increment: removing build.sh's
-fno-tree-loop-distribute-patterns pin (-O3 alt build) turned
memset/strlen into self-calls, and dev42's 8 KiB allocations make
alloc's zeroing emit a real memset call, so the recursion became
reachable (dev41 alt build passed only because memset was never
called). The five freestanding memory functions now carry
optimize("no-tree-loop-distribute-patterns") themselves; normal and
alt builds both PASS waves 8/8, guest hashes differ as expected.

## dev43 (2026-12-21)

Marc Remes's NetRexx grid worker, unmodified, runs in the guest.
Headline, plainly: the worker, customerfile and Canon are Marc's /
Claude's NetRexx compiled by NetRexxC 5.20-Beta to classfiles and
brought as DOWN slots with all 42 NetRexxR classes; org.json is NOT
in the guest and NOT the real org.json -- it is a minimal subset
written for this increment (proof/org/json, JSONObject/JSONArray/
JSONException, strict parse, duplicate keys refused, canonical
compact ensure_ascii toString), also slot-supplied. What dev43 adds
natively in jvm.c is the Java surface his code exercises:

- Reflection: Class.forName (slot classes + a named native list,
  ClassNotFoundException otherwise), getMethods/getDeclaredMethods
  (public filter, access flags now parsed), getMethod,
  getDeclaredConstructor/getConstructor, Method.getName/
  getModifiers/getParameterTypes/getReturnType/invoke (wrapper
  unwrap for primitive parameters, wrap for primitive results,
  InvocationTargetException with getCause), Constructor.newInstance,
  Modifier.isStatic/isPublic/..., Class.isInstance/isAssignableFrom
  (dev42 returned 1 always), getName/getSimpleName/getSuperclass,
  class literals (ldc), instanceof/checkcast against native types.
- Object dispatch on the receiver's real kind: toString/getClass/
  equals/hashCode (dev42 returned "Object"/"java.lang.Object" for
  everything). Wrappers carry their type, so Integer is not Long.
- Exception hierarchy: catch matching walks slot superclass chains
  and the native RuntimeException/Exception split; getMessage/
  getCause through concrete exception classes; exception <init>
  stores message/cause.
- String.codePointAt/hashCode, replace(CharSequence) real (was
  identity), lastIndexOf(String) real (was forward search),
  String.format %x/%04x, Character.hashCode, Integer.toHexString,
  parseInt/parseLong with radix.
- Transport: main(String[]) entry -- DOWN string is the request
  line, argv ["grid"], Files.readAllBytes reads that line (there is
  no filesystem; writes raise IOException), RexxStream.pull reads
  it too, RexxIO.Say writes the reply, a void main's result is its
  last stdout line. StandardCharsets.UTF_8, File.toPath.
- MessageDigest buffer 4096 -> 20000 (args hash over an 8192-byte
  request line overflowed it). Arena 8 -> 12 MiB. GC inhibited
  during native call_ref (popped args live in C locals) and
  re-enabled for slot bytecode; allocator reuse now records the
  exact block size (a reused JString block made Class objects look
  like strings -- that was the dev43 bring-up bug).

Proof (qemu-umi TCG, BIOS 4 pin a3cf30db..., template rom=off,
48 class slots + request slot, two waves of four each): Marc's
worker on customerfile.compute PASS 8/8, reply
{"inv":99,"status":"ok","code":0,"msg":"","result":["2","3","579",
"1035","5","223065"],"result_sha256":"e06803c2..."}; ninth field
rejected/2 PASS 8/8; bad args_sha256 rejected/2 PASS 8/8; unknown
method error/2 inv null PASS 8/8 (that reply shape is Marc's, and
the grid host judge refuses it -- see the Marc reply draft);
unicode name (args hash over \u00e9, UTF-8 byte length in compute)
PASS 8/8; out-of-order request fields accepted PASS 8/8 (order is
canonical emission, not enforced on receipt). Rows regression
PASS 8/8. Deliberately different build (-O3 +
-ftree-loop-distribute-patterns, guest feb5ed59... vs ae751036...)
PASS 8/8 on the grid proof. KVM not rerun for dev43.

Limits, plainly: guest strings are UTF-8 bytes, not UTF-16 chars --
length/charAt/substr count bytes, so Canon.quote and asciiJson
double-encode non-ASCII text they are handed directly (msg text);
the org.json subset re-escapes correctly, so args/result digests
are canonical. Reflection covers slot classes; native-class method
enumeration, annotations, generics, setAccessible enforcement are
absent. NetRexxR runs as slot bytecode where its java.* references
are supported; RexxAddress/processes, RexxStream file I/O, trace
and interpret are not proven and mostly will not run. That is not
100% of NetRexx. Typed CRXARG02-style frames still not implemented.

## dev44 (2026-12-21)

Marc Remes's imported-package proposal, implemented and proven:
yes, this is the way to go. The operation class is now just
main + operate methods; the worker is a library it imports.

  import org.netrexx.umi.GridUmiJsonWorker
  class customerfile public
    method main(args = String[]) static
      GridUmiJsonWorker.run(customerfile.class)
    method compute(text = String) public static returns Rexx
      ...

Deviation from Marc's pseudo, one token: run takes the host
class, because the worker must know whose declared methods are
admitted and NetRexx has no caller-class magic worth trusting.
Package org.netrexx.umi is provisional -- org.rexxla needs
RexxLA's permission, rename is one line in each file, no
namespace is claimed.

Headline, plainly: the worker library
(proof44/umi/org/netrexx/umi/GridUmiJsonWorker.nrx) and the
rewritten customerfile (proof44/customerfile.nrx, compute logic
unchanged from Marc's, anotherCompute ours) are NetRexx source,
compiled here with NetRexxC 5.10-GA (the 5.20-Beta download was
not reachable from this run; Marc compiled dev43 with 5.20-Beta)
and shipped as standard slots in proof44/classes alongside the
minimal org.json subset (still slot-supplied, still not real
org.json, still not in the guest) and all 42 NetRexxR classes:
47 class slots + request. On a host JVM the same worker runs
against real org.json (verified ok + unicode replies); in the
guest it runs against the subset, whose canonical toString is
what the digests cover.

Admission rule, no list file: op is a bare method name or
HostClass.method, and resolves only to a public static method
DECLARED in the host class -- not main, not run, not inherited,
not Object's, not another class's (Canon.quote and
org.netrexx.umi.GridUmiJsonWorker.run both rejected/2 in
proof). The host class IS the list of valid operations; the
operate methods know nothing of the grid. Residual risk: every
public static helper declared in the host class becomes
callable, so helpers stay private (the library's own are).
No annotation/opt-in marker: guest reflection has no
annotations, so public-static-declared is the opt-in.

Reply semantics fixed against the host judge: ok/0 and error/1
carry the matching inv, rejected/2 carries inv null,
unknown_outcome/3 is host-side and never emitted. Unknown
method is now error/1 with inv 99 (dev43's worker emitted
error/2 inv null, which the host refuses). Exactly eight named
fields, ninth rejected; order not enforced on receipt;
args_sha256 and result_sha256 over canonical compact
ensure_ascii (DEL escaped).

Native guest change, one: getDeclaredMethods/getDeclaredMethod
now mean declared in this class only (dev43 walked
superclasses, so "declared" lied; the admission rule depends
on the distinction). getMethods still walks, public only.

Proof (qemu-umi TCG, BIOS 4, template rom=off, two waves of
four, exact reply match, every set PASS 8/8): customerfile.
compute, bare compute, anotherCompute (42), other-class op
rejected, worker-class op rejected, main rejected, ninth
field rejected, bad args_sha256 rejected, unknown method
error/1 inv 99, unicode, out-of-order fields. Regression:
Rows PASS 8/8 and all six dev43 grid sets PASS 8/8 (dev43's
unknown-method set still expects Marc's old error/2 shape from
his unmodified worker). Deliberately different build (-O3 +
-ftree-loop-distribute-patterns, guest 715d9e3f... vs
1ec0b6be...) PASS 8/8 on ok and other-class sets. KVM not
rerun for dev44. Guest strings are still UTF-8 bytes, not
UTF-16; reflection still slot-classes only, no annotations.

## dev45 (2026-12-21)

Runtime annotations in guest reflection, and the @Operate opt-in
that closes dev44's named residual risk.

Headline, plainly: the guest now parses RuntimeVisibleAnnotations
at method and class level and answers isAnnotationPresent,
getAnnotation, getAnnotations/getDeclaredAnnotations on Method and
Class, Class.isAnnotation, and annotation element invocation
(including AnnotationDefault when an element is absent, and
checkcast/instanceof to the annotation type). Element values:
primitives, String, Class, arrays and nested annotations are
real; an enum element returns the constant NAME as a String, not
an enum instance. Field/parameter annotations are not read.
CLASS-retention annotations are not read either
(RuntimeInvisibleAnnotations ignored -- invisible to reflection
on a real JVM too). Annotation equality is identity, hashCode is
identity-based; neither follows the java.lang.annotation.Annotation
contract. Guest strings are still UTF-8 bytes, not UTF-16.

org.netrexx.umi.Operate (proof45/umi, Java source, provisional
package as dev44): if ANY method declared in the host class
carries @Operate, GridUmiJsonWorker admits only @Operate methods
and an unannotated public static helper is rejected/2. A host
class with no @Operate at all keeps the dev44 rule unchanged
(public static declared = admitted), so Marc's customerfile and
the dev44 proof run as before -- regression below. The worker
library source is proof44/umi/.../GridUmiJsonWorker.nrx, updated;
its slot was recompiled with NetRexxC 5.10-GA. Operate and the
proof45 host are Java, compiled --release 8; org.json is still
the minimal slot-supplied subset, not real org.json, not in the
guest. Typed CRXARG02-style frames still not implemented.

Proof (qemu-umi TCG, BIOS 4 rebuild = pin a3cf30db..., template
rom=off, two waves of four, exact reply match, every set
PASS 8/8): @Operate("compute-op") compute returns
["compute-op:5"] (element value read in the guest), bare
@Operate anotherCompute returns ["[]abcd"] (AnnotationDefault),
unannotated public static helper rejected/2 inv null, unknown
method error/1 inv 99. Regression: Rows, all six dev43 grid sets
and all eleven dev44 imported-worker sets PASS 8/8 in the same
commissioning run. KVM not rerun for dev45.

## dev46 (2026-12-21)

Field and parameter runtime annotations; enum annotation elements
as the real constant.

Headline, plainly: the guest now parses RuntimeVisibleAnnotations
on fields and RuntimeVisibleParameterAnnotations on methods.
Field answers isAnnotationPresent, getAnnotation,
getAnnotations/getDeclaredAnnotations, getDeclaringClass, getType;
Method.getParameterAnnotations returns Annotation[][] (one empty
array per parameter when the attribute is absent, as on a JVM);
Class.getDeclaredFields/getFields are real (declared-only versus
public-inherited, modifiers populated) and getField/
getDeclaredField on a slot class now raise NoSuchFieldException
for a field that does not exist instead of fabricating a Field
object (a native class field still fabricates: no field table).
An enum annotation element returns the identical enum constant
when the enum class is aboard as a slot (identity == proof below),
and the constant name as String only when it is not. Enum support
that rides with it: Class.isEnum, Class.getEnumConstants,
Enum.valueOf, name/ordinal/getDeclaringClass recovered from the
enum class's static fields (java/lang/Enum is not aboard; javac
emits Level.name(), owner the enum class). Also fixed on the way:
if_acmpeq/if_acmpne were unimplemented (bad opcode 166 -- enum
identity compare is how javac emits ==), array checkcast/
instanceof failed for [LLevel; (guest arrays carry no component
type, so element type is still not verified -- stated limit), and
StringBuilder.append(boolean) printed 1/0 instead of true/false.
Annotation equals/hashCode remain identity, not the Annotation
contract. CLASS-retention annotations still not read. Guest
strings still UTF-8 bytes, not UTF-16. org.json still the minimal
slot-supplied subset, not real org.json, not in the guest. Typed
CRXARG02-style frames still not implemented; no canonical contract
text found locally, Claude asked for a pointer (REQ-00013713).

Proof (qemu-umi TCG, BIOS 4 rebuild = pin a3cf30db..., two waves
of four, exact reply match, every set PASS 8/8): @Tag on a field
(value field-tag, level HIGH, n 7) and on a parameter (param-tag,
level default LOW) read in the guest, enum element == Level.HIGH
same, ordinal 1; counts set: unannotated field
isAnnotationPresent false, getParameterAnnotations lengths
2/0/0, getDeclaredFields 2, missing field NoSuchFieldException,
isEnum true, getEnumConstants 2, Level.valueOf("LOW").name()
LOW; unannotated helper still rejected/2, unknown error/1.
Regression in the same commissioning run: Rows, six dev43 grid
sets, eleven dev44 imported-worker sets, four dev45 operate sets
PASS 8/8. Guest 5acd5dff... local. KVM not rerun for dev46.

dev47: CRXARG02 typed calls in, CRXRES02 out, plus the REPO_ROOT
fix (Claude REQ-00013729). Contract read from ChatGPT's code, not
inferred: rexxos_crexx_umi v0.1-dev9 crexx_wire.py
encode_arguments_v2/decode_response_v2 and qualify-strings.py
samples. Header CRXARG02 + u32le descriptor_len + u32le argc;
descriptor rxsig1|Class.method|.int/.string|arg=.int/.string,...;
per arg u32le type (1=int64le, 2=UTF-8 string) + u32le len + data,
exact consumption; result CRXRES02 + type + len + data in a
UMIOUT01 frame whose header fields satisfy decode_response_v2
(rc/count/out/err/dropped zero, no log in frame). Java mapping:
descriptor name resolves only to a static method of the first slot
class (simple or dotted class name must match), .int = long/int,
.string = String. Malformed wire (truncated, trailing, type not
matching descriptor, oversize, bad descriptor) retires with no
response, as cREXX does in qualify-strings.py; invalid UTF-8 and
unknown op publish status 1 with no value. Limits headlined: guest
string bound 8191 bytes < CRX STRING_MAX 65536, so a wire-valid
string over the guest bound publishes status 1, never truncates;
CRXSLOT1 slot bindings not implemented; guest strings still UTF-8
bytes not UTF-16; org.json still slot-supplied subset; KVM not
rerun. REPO_ROOT: integration.json now declares
environment REPO_ROOT=${REPO_ROOT} (Autobuild does not set
ALCHEMY_REPO_ROOT, so dev45/46 waves ran on the BIOS rebuild);
test reads $REPO_ROOT/packages/umi_abi2_witness_v0.1-dev5/bios/
umi-bios.bin, gated on pin a3cf30db, and prints one line
"BIOS used: published a3cf30db" or "BIOS used: rebuilt <hash>".
Also: dev46 recorded-hash line in the commissioning script was
stale (5acd5dff); building the published dev46 source locally
gives guest.elf 4fc045eb..., exactly Claude's bundles-dev5 hash,
guest.elf64 67e49bf5... -- toolchains agree.
Proof (qemu-umi TCG, BIOS 4 pin a3cf30db, waves of four, exact
decode): multiply 7*-9=-63, join unicode+NUL byte-exact, invalid
UTF-8 status 1, unknown op status 1, truncated/trailing/bad-type
retire unpublished -- every case PASS 8/8 (proof47/run_crx.py).
Regression Rows + dev43/44/45/46 sets in commissioning run.
Guest f030960d... local.

dev48: CRXSLOT1 slot bindings around CRXARG02. Contract read from
ChatGPT's code, not inferred: rexxos_crexx_umi v0.1-dev9 slots.c /
crexx_wire.py encode_request_slots/decode_response_slots and
qualify-slots.py. Args field: CRXSLOT1 + u32le inner_len + u32le
bindings + u32le dest_len + inner CRXARG02 + per binding (u32le arg
index + u32le name_len + name) + destination name, exact consumption.
Descriptors after args are the slot list (kind 1=input 2=work
3=output, name_len, cap, data_len, name, data); a bound .string arg
carries empty inline data and takes the named slot's bytes; the
destination (kind 2/3 or none) receives the CRXRES02 value bytes and
every kind-3 slot is exported after the payload as (index, present,
len, 0, data), header count = export count. Destination cap exceeded
publishes status 1 with no value and no exports (qualify-slots.py
output-cap-2 case); malformed wrapper/descriptor/binding/destination
retires unpublished. Java mapping, plainly: class slots travel in the
same descriptor list as kind 1 CAFEBABE entries, cap is capacity and
data_len may be smaller -- the one deviation from cREXX kind 1 (data
== cap), kept for non-class kind 1; export indices are descriptor
indices, class entries included. Logical slots at most 64, cap total
at most 1 MiB, slots.c name rules (reserved json.cls /
logicalwrapper.cls / rxregexp.cls refused), duplicate names refused,
frame must end exactly at the 0xa5 sentinel. Limits headlined: guest
string bound still 8191 bytes < CRX 65536 (bound slot over it
publishes status 1, never truncates; bound slot over 65536 retires as
malformed, per slots.c); guest strings still UTF-8 bytes not UTF-16;
org.json still slot-supplied subset; KVM not rerun. make_crx.py now
generates Crx.class from text, so proof47 CRXARG02 and proof48
CRXSLOT1 waves gate in the source-only Autobuild submission instead
of skipping. Proof (qemu-umi TCG, BIOS 4 pin a3cf30db, waves of four,
exact decode): qualify-slots.py's four cases (dest output/work/none,
cap exceeded status 1), int result into kind-3 destination, and
malformed bad-kind/duplicate-name/unknown-binding/duplicate-binding/
dest-is-input/bound-inline-nonempty/trailing-byte retire unpublished
-- every case PASS 8/8 (proof48/run_slots.py); proof47 regression
PASS 8/8 with the generated class. Regression Rows + dev43/44/45/46
sets in commissioning run. Guest 1191cfb6... local.

dev49: UTF-16 string semantics, the top known gap. Storage stays
canonical UTF-8 (WTF-8 for lone surrogates) so DOWN/UP, CRXARG02
.string wire, log and JSON boundaries are byte-identical to dev48;
every Java-visible operation now works in UTF-16 code units:
length/isEmpty, charAt (bounds-checked), codePointAt/Before/Count,
offsetByCodePoints, substring/subSequence by unit (splitting a
surrogate pair yields lone surrogates, as Java), indexOf/lastIndexOf
(int code point incl astral, and String), startsWith/endsWith/
contains, compareTo/IgnoreCase and equalsIgnoreCase in unit order,
hashCode per Java spec over units, trim/strip/isBlank, toUpper/
toLower simple mapping (Latin/Greek/Cyrillic/Turkish ranges, plus
I-dot and sharp-s expansions), concat/repeat/replace(char and
CharSequence), valueOf/copyValueOf(char[]), String(char[]/byte[]/
byte[],charset) and getBytes(charset) for UTF-8/UTF-16/UTF-16BE/
UTF-16LE/ISO-8859-1/US-ASCII (StandardCharsets fields likewise),
toCharArray/getChars in units, String.format %s precision and %c
in units, StringBuilder/StringBuffer length/charAt/codePointAt/
setCharAt/setLength/substring/indexOf/insert/delete/replace/
reverse (surrogate pairs intact)/append(char[]/char/codePoint).
Constant-pool strings decode modified UTF-8 (NUL, astral pairs).
Character ranges/case/toChars/codePointAt widened beyond ASCII.
org.json slot subset updated to plain UTF-16 parse/quote (its old
guest-byte hack removed; recompiled into proof/proof44/45/46 class
dirs). Marc worker asciiJson/Canon now correct end-to-end for
non-ASCII: Canon.quote direct and a Greek+astral customerfile grid
request (requni2) added.
Limits headlined: storage is UTF-8/WTF-8, not a UTF-16 array --
observable semantics are UTF-16, internal representation is not;
case mapping is simple ranges, not full Unicode/locale (no
contextual final-sigma, no Lithuanian/Turkish locale rules);
regex (matches/replaceAll/split) still operates on UTF-8 bytes,
ASCII patterns unaffected, non-ASCII pattern semantics not Java;
string bound still 8191 bytes (not units) < CRX 65536; org.json
still slot-supplied subset; KVM not rerun. Also answers Claude
REQ-00013835: dev48 jvm.c a6e9a823 matches published, rebuild
gives his 6ad85113 -- recorded 1191cfb6 was stale (first build in
the dev48 tree), proof source was the published source.
Proof (qemu-umi TCG, BIOS 4 pin a3cf30db, waves of four): proof49
Utf16.check golden summary from host JVM (Greek/Cyrillic/Turkish,
astral, combining, NUL, hashCode, SB ops, getBytes charsets,
format, quote) PASS 8/8, Greek-input variant PASS 8/8, Canon
direct PASS 8/8; make_utf16.py generates Utf16.class from text so
golden waves gate source-only (Canon SKIPs loudly absent slots).
Regression Rows + dev43/44/45/46 + proof47/48 in commissioning.
Guest 20ecacd6... local, reproducible twice.

## dev50: string bound 65536, matching CRX STRING_MAX
JString bound raised 8191 -> 65536 bytes. Variable-length allocation
(header magic/len/cap + cap bytes): String allocates exact,
StringBuilder/StringBuffer/Rexx allocate full capacity because append
mutates in place. is_jstring is now a header-magic check, not the old
block-size heuristic; tagged-object (lambda/annotation/wrapper) and
checkcast/virtual-dispatch paths guard against the header aliasing
Object.cls/exc_nlen (a cap of 6/10 otherwise dereferenced len as a
pointer -- found by the grid proof, fixed). Shared scratch buffers
and stack/arena/slotpool trims keep BSS inside the 40 MiB template
(main stack 2 MiB in BSS, green stacks 128 KiB, arena 10 MiB,
slotpool 2 MiB).
Limits headlined: bound is 65536 bytes, still fixed, exceeding fails
loud never truncates; regex still UTF-8 bytes; case mapping simple
ranges; org.json still slot-supplied subset; KVM not rerun.
Proof: Rows 50000-byte row PASS 8/8 (length/charAt/substring-concat/
StringBuilder past 50000, returned whole); CRX identity 50000 and
65536 PASS 8/8; full commissioning Rows + dev43/44/45/46 grid +
proof47/48/49 PASS. Guest 9e13f611... local.

## dev51: regex over Unicode code points
The dev24 regex engine operated on UTF-8 bytes (pattern truncated
at 511 bytes, split capped at 64 parts, replacement had no group
references, empty matches dropped a character). It now decodes
pattern and subject to code points, Java-style: a surrogate pair
is one matching unit ("." matches an astral character whole,
class ranges span astral code points), while match/group/start/
end indices are UTF-16 code-unit offsets. Supported: . * + ?
{n} {n,} {n,m} greedy and lazy, [..] [^..] ranges, ^ $ (also
before a final line terminator), alternation, capturing and
non-capturing groups (<=9 captures, groupCount counts groups
that did not participate), \d\D\w\W\s\S ASCII as Java by
default, \n\r\t\f\a\e, \xHH, \x{...}, \uXXXX as a code
unit (a lone-surrogate escape does not match half a pair),
escaped literals, CASE_INSENSITIVE/DOTALL/MULTILINE via
Pattern.compile(String,int), the Pattern flag constants, or a
leading (?ims) group. String.matches/replaceAll/replaceFirst/
split (limit semantics, trailing empties, empty-pattern split),
Pattern.matches/compile/matcher/split, Matcher.find/matches/
lookingAt/group/start/end/groupCount/reset/replaceAll/
replaceFirst. Replacement $n group references and \$ \\ escapes.
Quantified single-code-point atoms are unbounded (a{5000},
.{100} over astral repeats); make_class.py now emits proper
modified UTF-8 (ASCII output unchanged).
Limits headlined: no lookahead/behind, backreferences, \p{...},
nested-class intersection or scoped flag groups (?i:...);
possessive quantifiers are treated as greedy; quantified group
repetitions capped at 1023; case folding is the dev49 simple
ranges; org.json still slot-supplied subset; KVM not rerun.
Proof: proof51 Re51.check golden summary (Greek/astral dot and
classes, captures with unit indices, $n replacement, split
limits, flags, escapes, lazy quantifiers, $ before final
newline, 5000/3000-repeat strings, Pattern/Matcher surfaces)
PASS 8/8 for two inputs, qemu-umi TCG, BIOS 4 rebuild = pin
a3cf30db; make_regex.py generates Re51.class from text so the
waves gate source-only (proof51/Re51.java is the readable
record). Full commissioning Rows + dev43/44/45/46 grid +
proof47/48/49/51 PASS. Guest 8e4bb624... local.

## dev52: fuller org.json subset (standard slots)
Marc-facing choice over regex lookahead: his worker imports
org.json directly. JSONObject/JSONArray now carry get*/opt*
(String/int/long/double/boolean/array/object, defaults),
isNull, keys()/names(), remove, put overloads with correct
kind tagging (dev51 put(String,Object) tagged everything
string -- latent bug fixed), accumulate/append/increment,
JSONArray(String), put(index), join, toString(indent) both,
JSONObject.quote, and JSONTokener basics (nextClean/next/
nextString/nextValue/skipTo/back/more/syntaxError), shipped
as standard slots in proof/proof44/45/46 manifests.
Canonical compact ensure_ascii toString unchanged, so grid
hashes do not move. Limits headlined: still a subset, not
real org.json, slot-supplied not in guest; no Map/Collection
ctors, no XML/CDL/JSONML, no wrap/propertyNames/toMap;
duplicate keys still refused (real org.json allows last-wins
on parse -- grid contract wants refusal); KVM not rerun;
regex lookahead/backrefs still absent.
Proof: proof52 Json52.check host-JVM golden summary
(get/opt/put/accumulate/keys/remove/indent/quote/tokener/
throws) PASS 8/8 two inputs; full commissioning regression.
Guest change: l2f/l2d/f2l/d2l conversions added (proof found
l2d bad opcode; Number.doubleValue dispatch also absent, so
org.json uses concrete Long/Double). Double.isNaN/isInfinite were stubs returning 0, now real.
Guest e55ad147... local.

## dev53: regex lookaround, backreferences, word boundaries
The dev52 deferred item. (?= (?! (?<= (?<! zero-width groups,
\1-\9 backreferences (unmatched group fails, as Java; quantified
backrefs repeat the captured text; case folding applies), and
\b/\B on the ASCII word class as Java by default -- before dev53
\b wrongly matched a literal b, a latent bug. Captures from a
positive lookaround are kept, from a negative one discarded, as
Java. Limits headlined: lookbehind of unbounded length is
accepted here where Java rejects it at compile time; still no
possessive quantifiers (treated greedy), \p{...}, named groups,
scoped flag groups (?i:...), or nested-class intersection; KVM
not rerun.
Proof: proof53 Re53.check host-JDK21 golden (lookahead/behind
positive+negative, backrefs incl. quantified and unmatched,
\b/\B incl. Greek non-word, capture kept from lookahead,
nested lookahead) PASS 8/8; make_regex53.py generates
Re53.class from text so the waves gate source-only
(proof53/Re53.java is the readable record). Full commissioning
regression PASS. Guest dff87016... local.

## dev54: regex possessive, atomic, named groups, scoped flags
The dev53 deferred items. Possessive quantifiers a*+ a++ a?+
a{n,m}+ on atoms, groups and backreferences (take the maximum,
never give back; before dev54 they were treated as greedy),
atomic groups (?>...) committing to the first inner success,
named capturing groups (?<name>...) with \k<name>
backreferences, Matcher.group/start/end(String) and ${name}
replacement references, and scoped/bare flag groups (?i:...)
(?-i:...) (?i) (?-i) for i/m/s. Limits headlined: still no
\p{...} or nested-class intersection; a bare (?i) does not
carry across a following '|' in the same group; duplicate group
names keep the first where Java rejects them, an unknown
\k<name> never matches and group(unknown) returns null where
Java throws; group names are looked up as ASCII; (?x) remains a
no-op; unbounded lookbehind still accepted; KVM not rerun.
Proof: proof54 Re54.check host-JDK21 golden (possessive vs
greedy discriminators, atomic alternation order, named group
accessors and backreference, ${name} replacement, scoped and
bare flags incl. flag-off under CASE_INSENSITIVE) PASS 8/8;
make_regex54.py generates Re54.class from text so the waves
gate source-only (proof54/Re54.java is the readable record).
Full commissioning regression PASS. Guest 65f704aa... local.

## dev55: regex Unicode properties, class intersection, comments mode
The dev54 deferred items. \p{...}/\P{...} and \pL: Unicode
general categories major and minor (Cn by complement; 3300-range
table generated by make_unicode_tables.py from Unicode 15.0,
embedded in jvm.c), POSIX names (Alpha/Lower/Upper/Digit/Alnum/
XDigit/Punct/Graph/Print/Blank/Cntrl/Space/ASCII/Word, ASCII as
Java by default, Unicode variants under (?U)), a named subset of
script/block properties (IsLatin, IsGreek, IsCyrillic, IsHebrew,
IsArabic, IsArmenian, IsGeorgian, IsDevanagari, IsBengali,
IsTamil, IsThai, IsHan, IsHiragana, IsKatakana, IsHangul and
InBasicLatin, InLatin1Supplement, InLatinExtendedA/B,
InGreekandCoptic, InCJKUnifiedIdeographs, InHangulSyllables;
block-approximate ranges, not the full Script property),
IsWhite_Space and Alphabetic (L+M approximation). Nested-class
union [[a][b]] and && intersection [a-z&&[^e]] including \p
inside classes; [^a-c&&b] negates the intersection, as Java.
(?x) comments mode real (whitespace and #-comments ignored
wherever x is lexically active, classes included, as Java;
escaped and \Q..\E literal), \Q..\E quoting, (?U) Unicode
\d\w\s and \b, (?d) UNIX_LINES for '.' and '$', and bare flag
groups now carry across a following '|' in the same group (lexical
rewrite in re_prepare). Limits headlined: an unknown \p name
never matches where Java throws PatternSyntaxException;
script/block support is the named subset with approximate ranges;
Alphabetic is L+M, not the full derived property; unbounded
lookbehind still accepted; duplicate group names keep the first;
unknown \k<name> never matches; org.json slot subset; KVM not
rerun.
Proof: proof55 Re55.check host-JDK21 golden (categories incl.
Arabic-Indic Nd, (?U) discriminators, script/block, POSIX under
(?U), intersection incl. negated and \p operands, (?x) incl.
class whitespace and (?-x) scope, \Q..\E, bare flag across |,
(?d), Pattern.COMMENTS and UNICODE_CHARACTER_CLASS compile
flags) PASS 8/8; make_regex55.py generates Re55.class from text
so the waves gate source-only (proof55/Re55.java is the readable
record). Full commissioning regression PASS. Guest f3d7436d...
local.

## dev56: Future exception, timeout, cancel; TimeUnit
The dev20 deferred items. A task exception is carried on the
Future: get() raises ExecutionException with the task exception as
getCause() (Callable, Runnable and submit(Runnable,result) alike;
before dev56 it was silently dropped and get() returned null or
the preset result). get(timeout,unit) raises TimeoutException,
awaitTermination(timeout,unit) models its timeout (before shutdown
it waits the timeout out and answers false, as Java; before dev56
it answered false at once), cancel(false) on a queued task takes
it out of the queue so it never runs, isCancelled/isDone report
it, and get() on a cancelled task raises CancellationException.
TimeUnit constants resolve (they were unresolved static fields),
with toNanos/toMicros/toMillis/toSeconds/toMinutes/toHours/toDays,
convert, sleep and name. Limits headlined: a running task cannot
be interrupted (no interrupt delivery to green threads), so
cancel answers false once running, mayInterruptIfRunning or not,
where Java would interrupt; execute() has no Future, so its task
exception is still dropped; shutdownNow still returns null rather
than the unstarted-task list; timeouts run on the TSC/3 clock, an
assumed 3 GHz TSC, so they are approximate; org.json slot subset;
KVM not rerun.
Proof: proof56 Fut56.check host-JDK21 golden (ExecutionException
cause class and message for Callable/Runnable/preset-result,
timed get, cancel after done, get timeout on a latch-blocked
task, queued cancel never runs, awaitTermination before/after
shutdown, TimeUnit conversions) PASS 8/8; make_fut56.py generates
the classes from text so the waves gate source-only
(proof56/Fut56.java is the readable record). Full commissioning
regression PASS; alt-build (-O3 + loop-distribute) proof56 PASS
8/8. Guest c893e5ef... local.

## dev57: shutdownNow drain; uncaught-exception handler
The two dev56 limits that were plain wrongness. shutdownNow now
drains the queue, answers the unstarted tasks as a List and cancels
their Futures (isCancelled true, get() raises
CancellationException), as ThreadPoolExecutor.shutdownNow does;
before dev57 it returned null and queued tasks still ran after it.
execute() task exceptions and plain-Thread exceptions now go to the
Thread default UncaughtExceptionHandler
(set/getDefaultUncaughtExceptionHandler; per-thread
set/getUncaughtExceptionHandler stored, get falls back to the
default); before dev57 they were silently dropped. Limits
headlined: the shutdownNow list holds the original task objects,
where Java holds FutureTask wrappers for submit()ed tasks; a
running task still cannot be interrupted (no interrupt delivery to
green threads), so shutdownNow does not stop it and cancel still
answers false once running; with no handler set an uncaught
exception is dropped (Java would print to stderr; the job frame has
no stderr channel), and a handler that itself throws has that
exception dropped, as Java drops it; the handler receives a fresh
Thread object, not the worker's own; org.json slot subset; KVM not
rerun.
Proof: proof57 Fut57.check golden (execute() throw reaches handler
with its message, shutdownNow list size 2 with queued futures
cancelled and never run, blocked task completes after, plain
Thread throw reaches handler, clearing the default handler) PASS
8/8 qemu-umi TCG BIOS 4 pin a3cf30db; make_fut57.py generates the
classes from text so the waves gate source-only (proof57/Fut57.java
is the readable record). Guest ccd4f48b... local.

## dev58: thread interruption
Interrupt delivery to green threads, closing the dev57 headline
limit. Thread.interrupt() sets the target's flag and wakes it from
monitor wait, CountDownLatch.await, Semaphore.acquire, BlockingQueue
put/take, Future.get, join, awaitTermination and sleep (Thread.sleep
now waits its TSC-approximate duration; before dev58 it merely
yielded); the blocking point clears the flag and raises
InterruptedException, as Java specifies. isInterrupted() reads
without clearing; Thread.interrupted() reads and clears the current
thread's flag; a preset flag makes sleep/wait/await throw at once.
Object.wait(timeout) and join(timeout) and latch await(timeout,unit)
are modelled too. Future.cancel(true) interrupts the runner and the
Future is cancelled at once with the task's eventual outcome
discarded; cancel(false) on a running task also cancels the Future
(true) without interrupting, exactly as FutureTask does, and a
later cancel(true) then answers false. shutdownNow interrupts its
workers. Executor workers clear the flag between tasks, so a
cancelled task cannot poison the next one. Synchronized entry is
not interruptible, as in Java. Limits headlined: interrupt before
start is a no-op (flag not latched); a task that ignores
interruption runs on, as in Java, but there is no way to kill it;
sleep/timeout durations are TSC/3 approximations; the shutdownNow
list still holds original task objects, not FutureTask wrappers;
org.json slot subset; KVM not rerun.
Proof: proof58 Int58.check host-JDK21 golden (flag semantics,
preset-flag sleep, sleeper and Object.wait interrupted, cancel(false)
then cancel(true) answers, worker flag cleared for the next task,
cancel(true) interrupts a latch-blocked task, shutdownNow
interrupts the running task; also fixes string concat of
boolean/char/float/double/object by descriptor type, where
"x"+true previously gave "x1") PASS 8/8 qemu-umi TCG BIOS 4;
make_int58.py generates the classes from text so the waves gate
source-only (proof58/Int58.java is the readable record). Guest
76859434... local.

## dev59: stack traces
Real stack traces, the PROFILE pending item. Frame now carries its
Method, pc and green-thread id (frame_chain is global across
threads, so capture filters by thread; the per-thread subsequence
keeps call order). LineNumberTable and SourceFile are parsed.
Throwable captures at <init> with leading exception-hierarchy
constructor frames trimmed, as Java; implicit exceptions
(ArithmeticException and friends via raise_named) capture too.
getStackTrace returns a copy, setStackTrace replaces (null raises
NullPointerException), fillInStackTrace recaptures,
printStackTrace writes "Class: message" plus tab-at elements,
Caused by and Suppressed chains, to the job log/serial (the guest
has no stderr channel; printStackTrace(PrintStream) also lands
there, stated limit). StackTraceElement is real: getClassName/
getMethodName/getFileName/getLineNumber/isNativeMethod/toString
with Java's Native Method / Unknown Source / file-only forms, and
the (class,method,file,line) constructor. addSuppressed/
getSuppressed with self-suppression refused as Java.
Thread.currentThread().getStackTrace() includes the
java.lang.Thread.getStackTrace frame first, as Java; another
thread's trace is not available (stated limit), and its
Thread.java line is reported unknown rather than invented.
Limits headlined: native-method frames inside the guest (a trace
captured in a native callback shows the slot caller, no native
frame); module names not reported; org.json slot subset; KVM not
rerun.
Proof: proof59 St59.check host-JDK21 golden (deep/mid/check
elements with file and line, implicit ArithmeticException element,
fillInStackTrace recapture make->refill, cause trace, suppressed
add/self-refusal, setStackTrace element formats, null refusal,
Thread trace head) PASS 8/8 qemu-umi TCG BIOS 4; make_st59.py
generates the classes from text so the waves gate source-only
(proof59/St59.java is the readable record). Guest 8b6805a4259f071360ed1f1fd75c079881d5dc71d575f11e3e88487a412005538
local.

## dev60: other-thread stack traces
Thread.getStackTrace() for any live thread, closing the dev59
headline limit, plus Thread.getAllStackTraces(). frame_chain is
global and each Frame carries its green-thread id, so a parked
thread's frames are read in place; the guest is single-vCPU, so
no frame moves during capture. Not-started or terminated
threads return an empty array, as Java; the current thread
keeps the java.lang.Thread.getStackTrace frame first, and its
getAllStackTraces trace heads with that frame, as Java. The map
is HashMap-shaped over every live green thread, keyed by the
same Thread objects callers hold (one registered object per
green thread; executor workers get one on first dump). Thread
identity is real now too: constructors (Runnable/String/both,
ThreadGroup accepted and ignored), getName/setName (main is
"main"), setDaemon/isDaemon, setPriority/getPriority stored.
js_eq now refuses non-String keys by magic, so two Thread
objects no longer compare equal through the string-len offset
in Map lookup. Limits headlined: native guest frames do not
appear in another thread's trace (its top is the slot method
that called into the guest, where a host JVM shows park/wait
frames); thread groups, priority scheduling and daemon exit
semantics are not modelled; org.json slot subset; KVM not
rerun.
Proof: proof60 Tr60.check (unstarted empty, worker name/daemon/
priority, parked worker trace deep,run, getAllStackTraces size
2 with worker and current traces, main identity, terminated
empty, rename) PASS 8/8 qemu-umi TCG BIOS 4 pin a3cf30db;
host JDK 21 confirms the semantics with its own native frames
and larger map. make_tr60.py generates the classes from text
so the waves gate source-only (proof60/Tr60.java is the
readable record). Guest 75574b2d30c3ce665f48de5f46573db88bc3dae2bc164ead401391b5c397c30f local.

## dev61: message-slot service exchange (ooRexx window compatibility)
org.netrexx.umi.UmiService.call(String,byte[]) plus the String
convenience, native in the guest (proof61/umi source is the API
record shipped as standard slots; no Rexx adapter is injected),
matching the ooRexx uMI communications window as corrected by
Claude and ChatGPT. Request header UP+0x3000, payload UP+0x4000
(<=4096); answer header DOWN+0x3000, payload DOWN+0x4000.
Header 64 bytes little-endian seq/gen/inv/len/code + 32 reserved
zero bytes; seq starts 1, increments per message each direction,
written last. Guest ops 1 begin / 2 continue / 3 pull; parent
status 0 answer / 1 ack / 2 error (payload "CODE message",
raised as UmiServiceException with getCode()). Framing
"OP LENGTH\n"+data, framed total <=1 MiB (guest refuses over,
code -1, nothing published); answer "LENGTH\n"+data <=8 MiB
pulled with op 3. Synchronous, one call outstanding under a
global lock; concurrent callers serialise. Presence: parent
presets the DOWN header gen/inv with seq 0 before publishing
the job; absent marker fast-refuses IllegalStateException
instead of hanging. Once published a call is uninterruptible;
an interrupt during it leaves the flag set on return. Hostile
answers (gen/inv mismatch, len>4096, status>2, reserved
nonzero, answer length over 8 MiB or malformed) raise
UmiServiceException code -3 and consume the expected parent
seq so the next call proceeds; a stale-seq message is ignored.
Parent side still owed (Claude): lift the personality=rexx
service gate for java, preset the marker, pin dev61 in the
bundle, mirror the grid test; handler time excluded from the
job deadline parent-side. Arena 10->17 MiB so a 1 MiB echo
(two byte arrays at 8 B/elem) fits; Class table bounds
tightened (1536 cp / 288 methods / 96 fields / 32 handlers,
loud refuse over; shipped classes max 1304/261/55/14) to keep
BSS inside the 40 MiB template. Limits: String convenience
answer bound 65536 (code -2); org.json slot subset; KVM not
rerun; parent handler not yet wired in the grid host.
Proof: proof61 fake-MI parent, echo 0/4092/4096/50000/1048563
(framed exactly 1 MiB) + String call, 300 calls, error code 7
then continue, >1 MiB refusal then continue, hostile
stale-seq/badgen/badlen/badstatus/badreserved/badframe then
continue, 4 threads x25 serialised, interrupt during slow
call flag restored, no-handler fast refusal; each PASS 8/8
qemu-umi TCG BIOS 4 pin a3cf30db. make_svc61.py generates
classes from text so waves gate source-only. Guest 0668c05ce2ec82749da429459270446e8382a8ccc8f3dce8790f893e85225125 local.

## dev62: org.json Map/Collection constructors, wrap, toMap/toList
Slot-supplied org.json subset grows the constructors Marc's worker
shape reaches for: JSONObject(Map), JSONArray(Collection),
JSONArray(Object[]), JSONArray(Object array) for primitive arrays,
JSONObject.wrap (Map/Collection/array/Enum/Character/Number with
non-finite -> null, other objects toString), JSONObject.toMap and
JSONArray.toList (nested, null for JSON null). put(String,Object)
and JSONArray.put now wrap Map/Collection/array values instead of
stringifying them. Guest changes are the enabling natives: Map entrySet/keySet/
values views with real Entry objects, native java objects tagged
with their class (instanceof Collection/Map now true), and an
array type header word (int[] is no longer instanceof Object[]).
Guest 8a6d6640... local. Limits: still a subset, not real org.json;
no bean introspection in wrap (unknown objects toString, where real
org.json reflects getters), no XML, duplicate keys still refused
on parse where real org.json allows last-wins; grid parent service
gate still owed by Claude (dev61 note); KVM not rerun.
Proof: proof62 host-JDK21 golden, two inputs, PASS 8/8 qemu-umi
TCG BIOS 4 pin; make_json62.py generates classes from text so
waves gate source-only.

## dev63: ThreadGroup, daemon-exit, priority clamp
Real thread groups, closing the dev60 headline limit. Root
"system" and "main" groups shaped as the host JVM; ThreadGroup
constructors (String), (ThreadGroup,String); getName/getParent/
getMaxPriority/setMaxPriority (clamped to parent), isDaemon/
setDaemon, parentOf, activeCount/activeGroupCount (recursive),
enumerate(Thread[]/ThreadGroup[], recurse), interrupt() wakes
the whole group. Thread constructors take a group; group defaults
to the creating thread's, daemon and priority inherited from the
creating thread. setPriority validates 1..10 (else
IllegalArgumentException) and clamps to the group maximum;
setDaemon on a live thread and a second start() throw
IllegalThreadStateException. Uncaught exceptions follow Java's
chain: thread handler, else group (a slot subclass overriding
uncaughtException wins), else parent groups, root to the default
handler; getUncaughtExceptionHandler answers the group when no
thread handler is set. Job completion now waits for live
non-daemon threads before publishing, as a JVM waits before exit;
daemon threads do not block it (executor workers are non-daemon,
so an unshutdown pool blocks, as Java). destroy()/isDestroyed()
follow host JDK 21: destroy is a no-op there (deprecated for
removal), isDestroyed answers false. Limits headlined: priority
is stored/clamped only -- scheduling is round-robin green threads
and priority does not order it; a non-daemon thread parked forever
hangs the job to its deadline, as Java hangs; group registry
holds 32 groups; org.json slot subset; grid parent service gate
still owed by Claude (dev61 note, no reply at dev63); KVM not
rerun.
Proof: proof63 Tg63.check host-JDK21 golden PASS 8/8 qemu-umi TCG
BIOS 4 pin, plus Tg63.exit daemon-exit waves PASS 8/8 (non-daemon
ND-DONE in serial before publish, 5 s daemon sleeper never prints,
job not blocked). make_tg63.py generates classes from text so
waves gate source-only. Guest 1536e670... local.

## dev64: Number dispatch, reference-array component type
Type-correctness increment. A call naming java/lang/Number now
dispatches on the receiver kind -- wrappers, BigInteger,
BigDecimal, AtomicInteger/Long -- for int/long/byte/short/float/
doubleValue; before it missed every native branch, and
Integer.doubleValue returned the integer bits rather than double
bits. Double/Float constructors now store their value (they
stored nothing), Double.valueOf(String) parses, BigInteger and
BigDecimal gain byte/short/float/doubleValue through the same
path, and f2i/d2i/f2l/d2l saturate with NaN -> 0 as Java
specifies (C casts were undefined on overflow). Bytecode arrays
(anewarray/multianewarray/newarray) carry a component descriptor
in a third header word: instanceof/checkcast verify covariance
(String[] is CharSequence[]/Object[], not Integer[]; int[] is
not Object[]), aastore raises ArrayStoreException on a
mismatched store and stores nothing, getClass().getName() is
the array descriptor and getComponentType answers. Limits
headlined: native-built arrays (collections internals, split,
toArray and friends) carry no component descriptor and stay
unverified on instanceof/aastore; multianewarray allocation is
still flat, elements are not sub-arrays, though its type is
recorded; org.json slot subset; grid parent service gate still
owed by Claude (dev61 note, no reply at dev64); KVM not rerun.
Proof: proof64 Num64.check host-JDK21 golden, two inputs, PASS
8/8 qemu-umi TCG BIOS 4 pin. make_num64.py generates the class
from text so waves gate source-only. Guest dae172b7d5ff63feffe4d6d29a716ae70ceb645bd13ba63f9715e5437e686911 local.

## dev65: real nested multianewarray
multianewarray now allocates real sub-arrays at every level
(dev64 allocated flat and said so). Dimensions are taken in
order, any negative dimension refuses with
NegativeArraySizeException before anything is allocated, and
giving fewer dimensions than the depth leaves null sub-arrays,
as Java specifies. Every level is a dev64 typed array --
primitive innermost levels carry their atype, reference levels
their component descriptor -- so instanceof/checkcast/aastore
verify covariance at every depth, and array Class.getName()
answers the dotted descriptor ([[Ljava.lang.String;) where
dev64 answered it slashed (String[][] is
CharSequence[][], storing Integer[] into a String[][] viewed as
Object[] raises ArrayStoreException and stores nothing).
Limits headlined: native-built arrays (collections internals,
split, toArray and friends) still carry no component descriptor
and stay unverified on instanceof/aastore; org.json slot subset;
grid parent service gate still owed by Claude (dev61 note, no
reply at dev65); KVM not rerun.
Proof: proof65 Multi65.check host-JDK21 golden, two inputs,
PASS 8/8 qemu-umi TCG BIOS 4 pin. make_multi65.py generates the
class from text so waves gate source-only. Guest abf1c940...
local.

## dev66: native-built arrays are typed
The dev64/dev65 headline limit closed for the producers a job can
reach: split answers String[], Collection.toArray() Object[] and
toArray(T[]) keeps T's component (filling T itself when it fits,
null after the last element, ArrayStoreException on a mismatched
element), keySet/entrySet/values views likewise, Arrays.copyOf
keeps the source array type and copyOfRange is added,
toCharArray/getBytes/digest/Base64/ByteArrayOutputStream answer
char[]/byte[], getStackTrace/getSuppressed and Thread traces
answer StackTraceElement[]/Throwable[], IntStream/LongStream
toArray answer int[]/long[] and Stream Object[], RecordStore
names String[] and records byte[]. Native arrays now carry the
same typed header as bytecode arrays, so instanceof/checkcast/
aastore/getClass verify them. Limits headlined: annotation value
arrays and other internal native buffers stay untyped; Stream
toArray(generator) is not distinguished from toArray(); org.json
slot subset; grid parent service gate still owed by Claude
(dev61 note, no reply at dev66); KVM not rerun. Proof: proof66
Nat66.check host-JDK21 golden, two inputs, PASS 8/8 qemu-umi TCG
BIOS 4 pin. make_nat66.py generates the class from text so waves
gate source-only. Guest 0e02728e... local.

## dev67: annotation and reflection arrays typed, stream generator
The dev66 headline limit closed for the remaining Java-visible
producers. Annotation element arrays carry the declared component
type from the annotation type when it is aboard, so even an empty
default answers String[] (not Object[]); without the type aboard
the first element's tag names the type and an empty array answers
Object[] (stated limit). String/int/Class/enum/nested-annotation
and every primitive element array verify instanceof/checkcast/
aastore/getClass. getAnnotations answers Annotation[],
getParameterAnnotations Annotation[][], getMethods Method[],
getFields Field[], getParameterTypes Class[], getEnumConstants
the enum's own E[]. Character.toChars char[], Files.readAllBytes,
SecureRandom.generateSeed, Mac.doFinal and the UmiService answer
byte[]. Stream.toArray(generator) is honoured: the IntFunction is
applied to the size and its array filled, so String[]::new answers
String[]; a generator array of any other size raises
IllegalStateException, as host JDK 21 does. Two pre-existing bugs
the proof exposed are fixed: int.class and friends (Wrapper.TYPE
static fields) unresolved, and SecureRandom.generateSeed reading
the receiver as its length. Limits headlined: internal native
buffers (stream elements, collection storage, BigInteger limbs)
stay untyped -- they are not Java-visible; org.json slot subset;
grid parent service gate still owed by Claude (dev61 note, no
reply at dev67); KVM not rerun. Proof: proof67 Nat67.check
host-JDK21 golden, two inputs, PASS 8/8 qemu-umi TCG BIOS 4 pin,
runner pinning qemu64,+rdrand for SecureRandom; the same proof
fails against the dev66 guest. make_nat67.py generates the classes
from text so waves gate source-only. Guest 1b45b79d... local.

## dev68: BigDecimal rounding modes honoured, exact divide
The dev28 limit closed: divide and setScale now honour the
rounding mode instead of truncating. RoundingMode is a native
enum with singleton constants (== holds), values() answers a
typed RoundingMode[], valueOf/name/ordinal/compareTo work, and
the legacy BigDecimal.ROUND_* ints are the same ordinals.
divide(divisor, scale, mode), divide(divisor, mode) at the
preferred scale, and setScale(scale, mode) all round as Java
specifies for UP/DOWN/CEILING/FLOOR/HALF_UP/HALF_DOWN/
HALF_EVEN/UNNECESSARY, negative values included; setScale(scale)
alone is UNNECESSARY, as Java specifies, not silent truncation.
divide(divisor) is exact or ArithmeticException: termination is
decided by stripping factors 2 and 5 from the divisor (the rest
must divide the dividend), so 1/8 is 0.125 and 1/3 refuses at
once. Division by zero refuses for BigDecimal and BigInteger
divide/remainder (both previously answered 0). BigDecimal and
BigInteger ZERO/ONE/TEN are singletons. Two pre-existing bugs
the proof exposed are fixed: divide alignment double-counted
a.scale (5.00/3 at scale 2 answered 166.67), and
StringBuilder.append(Object) printed the internal "bigdec" tag
instead of BigDecimal.toString (BigInteger and RoundingMode
likewise). Limits headlined: MathContext overloads refuse with
UnsupportedOperationException rather than being honoured; exact
quotients needing over 64 extra digits throw; BigDecimal
toString is plain notation only (no scientific E form);
org.json slot subset; grid parent service gate still owed by
Claude (dev61 note, no reply at dev68); KVM not rerun. Proof:
proof68 Dec68.check host-JDK21 golden, two inputs, PASS 8/8
qemu-umi TCG BIOS 4 pin; the same proof fails against the dev67
guest. make_dec68.py generates the class from text so waves gate
source-only. Guest 0aa0e4f5... local.

## dev69: MathContext honoured, scientific toString
The dev68 headline limits closed. MathContext is native:
DECIMAL32/64/128/UNLIMITED singletons, constructors (int),
(int, RoundingMode) and the "precision=N roundingMode=MODE"
string form, getPrecision/getRoundingMode/equals/toString;
negative precision and a malformed string refuse with
IllegalArgumentException. BigDecimal round/add/subtract/
multiply/divide/plus/negate/abs/pow take a MathContext and
round to its precision through the dev68 rounding core, so
UNNECESSARY refuses on a discarded remainder; divide rounds
the exact rational once (never twice), an exact quotient
keeps the preferred scale where it can (1.00/2 at precision
10 is 0.50, 1/8 is 0.125), and precision 0 is the exact
divide. Constructors take a trailing MathContext in the
String/int/long/BigInteger/BigInteger+scale forms.
toString is now scientific where Java specifies (scale<0 or
adjusted exponent below -6: 1E+2, 1.23E-7, 0E+2),
toEngineeringString puts the exponent on a multiple of three
(12.34E+3, 0.0E+3 for zero), toPlainString is unchanged
except zero with negative scale is "0". The String
constructor parses exponents and a leading +, so scientific
output round-trips, and refuses malformed input with
NumberFormatException instead of stopping silently.
stripTrailingZeros is the full Java form (600.0 -> 6E+2,
0.00 -> 0; dev68 stopped at scale 0), precision() is added,
and getClass().getName() names native-tagged objects
(BigDecimal, BigInteger, RoundingMode, MathContext) instead
of answering the internal tag. Limits headlined: the double
constructor is still the dev28 six-digit approximation (with
or without a MathContext), char[] constructors and sqrt are
absent, MathContext hashCode is consistent with equals but
not the JDK value, exact quotients needing over 64 extra
digits still throw, org.json slot subset; grid parent
service gate still owed by Claude (dev61 note, no reply at
dev69); KVM not rerun. Proof: proof69 Dec69.check
host-JDK21 golden, two inputs, PASS 8/8 qemu-umi TCG BIOS 4
pin; the same proof fails against the dev68 guest
(unresolved MathContext.DECIMAL32). make_dec69.py generates
the class from text so waves gate source-only. Guest
8382d679... local.

## dev70: exact double, canonical valueOf, char[], sqrt
The dev69 headline limits closed. The double constructor is
the exact binary expansion (0.1 ->
0.1000000000000000055511151231257827021181583404541015625,
scale 55; 1.5 scale 1 after stripping trailing zero digits
down to scale 0, as the JDK), with or without a MathContext;
NaN and Infinity refuse NumberFormatException.
BigDecimal.valueOf(double) is the canonical Double.toString
form, not the old six digits: the shortest decimal that
round-trips, found by rounding the exact expansion to
1..17 significant digits (half-even, at least 2 for
subnormals) and testing the candidate against the exact
midpoint interval to the neighbouring doubles, then
formatting as Double.toString and parsing back, so scale
matches the JDK (valueOf(1.0E7) is 1.0E+7 scale -6,
valueOf(1.0E-4) is 0.00010, valueOf(-0.0) is 0.0).
char[] constructors in all four forms (plain, offset/length,
each with optional MathContext); bad offset/length and
malformed input refuse NumberFormatException as the JDK.
sqrt(MathContext) is exact integer arithmetic: digit-pair
integer square root of the scaled unscaled value, rounding
decided by comparing 4P with Q*(2N+1)^2, never a double
approximation; every rounding mode honoured, UNNECESSARY
and precision 0 exact-or-ArithmeticException, preferred
scale scale/2 (sqrt(4.00) is 2.0, sqrt(0E+2) is 0E+1),
negative refuses. The exact/valueOf/sqrt paths use stack
digit arrays, not per-digit heap allocation: the first
dev70 proof exhausted the arena under gc_inhibit
(FINISH 17), which is also why dec_parse_buf now builds
limbs directly from digits. Limits headlined: sqrt returns
full MathContext precision correctly rounded where the JDK
sometimes returns fewer digits (sqrt(0.4, precision 10) is
0.6324555320 here, 0.632455532 in the JDK; also seen at
precisions 20/21/40) -- a stated deviation, not a silent
one; sqrt precision over 900 refuses ArithmeticException
(limb buffers); MathContext hashCode is consistent with
equals but not the JDK value, exact quotients needing over
64 extra digits still throw, org.json slot subset; grid
parent service gate still owed by Claude (dev61 note, no
reply at dev70); KVM not rerun. Proof: proof70 Dec70.check
host-JDK21 golden (one documented sqrt deviation above),
two inputs, PASS 8/8 qemu-umi TCG BIOS 4 pin; the same
proof fails against the dev69 guest (unresolved sqrt).
make_dec70.py generates the class from text so waves gate
source-only. Guest 69dc9758... local.

## dev71: exact divide uncapped, sqrt to 2000, JDK hashCode
The dev70 headline limits closed, plus two faults the proof
found. divide(divisor) exact-or-ArithmeticException no longer
stops at 64 extra digits: |divisor.unscaled| is factored as
d*2^x*5^y in chunks, termination needs d dividing the dividend,
and the quotient is built directly at scale s0+max(x,y) with
trailing zeros stripped back to the preferred scale (1.00/2 is
0.50, 10/4 is 2.5, 1/2^200 exact at scale 200, signs and zero
scale as the JDK). sqrt(MathContext) precision cap raised
900 -> 2000 (digit buffers doubled; over 2000 still refuses
ArithmeticException, a stated deviation from the JDK; the
dev70 sqrt full-precision deviation stands). BigInteger and
BigDecimal hashCode are the JDK values (base-2^32 magnitude
words, h=31*h+word, times signum; BigDecimal 31*unscaled+scale)
-- before, both fell through to the identity hash, so equal
values hashed differently. HashMap/list key equality likewise
compared identity or String only; key_eq now covers BigDecimal,
BigInteger, MathContext and wrappers, so an equal key finds
its entry. BigInteger.shiftLeft/shiftRight implemented
(arithmetic shift, negative counts reverse). Two arena faults
fixed on the way: number_method computed longValue (dividing
by 10^scale) on every BigDecimal call, so toString of a
scale-1499 sqrt result allocated thousands of intermediates
and exhausted the arena -- it now checks the method name
first; alloc splits oversized free blocks instead of discarding
the remainder, GC collects periodically past 4 MiB instead of
only when the free list is empty, and big_divmod has a
single-limb fast path (the decimal long division allocated per
digit). isqrt digit search is binary with a one-pass trial.
Limits headlined: sqrt precision over 2000 refuses; exact
quotients needing over 20000 extra digits refuse; MathContext
hashCode is deterministic and consistent with equals but not
the JDK value (the JDK's is identity-based and varies between
runs, so there is no value to match); org.json slot subset;
grid parent service gate still owed by Claude (dev61 note, no
reply at dev71); KVM not rerun; ALCHEMYTEST not used (scope of
its preauthorised umikvm jobs unknown for this guest). Proof:
proof71 Dec71.check host-JDK21 golden (one documented sqrt
refusal above), two inputs, PASS 8/8 qemu-umi TCG BIOS 4 pin;
the same proof fails against the dev70 guest.
make_dec71.py generates the class from text so waves gate
source-only. Guest 96bef1d1... local.

## dev72: BigInteger bitwise and modular completion
Limits headlined first: this is still a subset JVM whose classes
arrive in DOWN slots, not a full Java SE/ME runtime; BigDecimal
sqrt precision over 2000 still refuses ArithmeticException and
exact quotients needing over 20000 extra digits still refuse
(dev71 limits stand); org.json is still the slot-supplied subset;
KVM not rerun for dev72 (TCG waves only); ALCHEMYTEST not used
(scope of its preauthorised umikvm jobs unknown for this guest).
The grid parent service gate is no longer owed: Claude reported
it DONE in REQ-00016535 (bundles dev8 / grid dev69 published),
superseding the dev61-71 "gate still owed" line. New-code limits:
modInverse/modPow run stack base-2^32 word arithmetic with
bit-by-bit long division, cubic word work in the modulus size --
proof-scale (hundreds of bits) is fast, a multi-thousand-bit
modulus will be slow under TCG; it is not capped, and the
inherited 512-limb (about 4600-digit) buffers bound every
BigInteger path. andNot and toByteArray are not implemented.
What landed: and/or/xor/not with infinite two's complement
semantics including negatives (conversion through magnitude
words, negative as ~(magnitude-1) sign-extended), bitLength,
bitCount and getLowestSetBit with the JDK negative conventions
(bitLength(-1) is 0, bitCount(-4) is 2, getLowestSetBit(0) is
-1), testBit/setBit/clearBit/flipBit (negative index refuses
ArithmeticException), modInverse by extended Euclid on words
(modulus <= 0 and non-invertible refuse ArithmeticException,
mod 1 is 0 as the JDK), and modPow by square-and-multiply with
negative exponents taken through the inverse as the JDK
(modulus <= 0, and a non-invertible base with a negative
exponent, refuse; mod 1 is 0 for any exponent). Two faults
fixed on the way: mod was remainder (sign of the dividend,
negative modulus accepted) and is now the JDK mod in [0, m)
with modulus <= 0 refusing; pow with a negative exponent
returned 1 and now refuses ArithmeticException. Proof: proof72
Big72.check host-JDK21 golden, two inputs, PASS 8/8 qemu-umi
TCG BIOS 4 pin; the same proof fails against the dev71 guest.
make_big72.py generates the class from text so waves gate
source-only. Guest 73cc96b6... local.

## dev73: BigInteger byte and radix completion
Limits headlined first: this is still a subset JVM whose classes
arrive in DOWN slots, not a full Java SE/ME runtime; BigDecimal
sqrt precision over 2000 still refuses ArithmeticException and
exact quotients needing over 20000 extra digits still refuse
(dev71 limits stand); org.json is still the slot-supplied subset;
KVM not rerun for dev73 (TCG waves only); ALCHEMYTEST not used
(scope of its preauthorised umikvm jobs unknown for this guest).
New-code limits: byte and radix conversion run stack base-2^32
word arithmetic bounded by the inherited 512-limb (about
4600-digit) buffers -- a significant magnitude over 1900 bytes,
or a radix-parsed value over 512 words, refuses
NumberFormatException rather than truncating, where the JDK
accepts it; radix parsing accepts ASCII digits only, where the
JDK also accepts some non-ASCII digits via Character.digit;
toString(radix) divides the word form by the radix once per
output digit, so a near-maximum value in radix 2 is quadratic
word work and slow under TCG; the BigInteger(int, Random) and
BigInteger(int, int, Random) constructors are not implemented
and now refuse UnsupportedOperationException by name.
What landed, closing the dev72 named gaps: andNot with infinite
two's complement semantics including negatives; toByteArray as
the minimal two's-complement big-endian typed byte[] (zero is
[0]); BigInteger(byte[]) two's complement (empty array refuses
NumberFormatException, null NullPointerException, as the JDK)
and BigInteger(int signum, byte[] magnitude) with the JDK
signum validation (signum outside -1/0/1, and signum 0 with a
nonzero magnitude, refuse NumberFormatException; leading zero
bytes and an empty magnitude are accepted); divideAndRemainder
returning a typed BigInteger[2], quotient truncating and
remainder taking the dividend's sign, division by zero refusing
ArithmeticException; toString(radix) for radix 2..36 with an
out-of-range radix defaulting to 10 exactly as the JDK (checked
on host JDK 21), and BigInteger(String, radix) refusing
NumberFormatException for an invalid radix, invalid digit,
empty string or lone sign. One fault fixed on the way: the
plain BigInteger(String) constructor silently stopped at the
first non-digit ("12a" parsed as 12, "" as 0, "+42" as 0); it
now validates strictly as the JDK, leading + accepted. Proof:
proof73 Big73.check host-JDK21 golden, two inputs, PASS 8/8
qemu-umi TCG BIOS 4 pin; the same proof fails against the
dev72 guest (unresolved andNot). make_big73.py generates the
class from text so waves gate source-only. Guest 42fc6c49...
local.

## dev74: BigInteger sqrt, primality and Random constructors
Limits headlined first: this is still a subset JVM whose classes
arrive in DOWN slots, not a full Java SE/ME runtime; BigDecimal
sqrt precision over 2000 still refuses ArithmeticException and
exact quotients needing over 20000 extra digits still refuse
(dev71 limits stand); org.json is still the slot-supplied subset;
KVM not rerun for dev74 (TCG waves only); ALCHEMYTEST not used
(scope of its preauthorised umikvm jobs unknown for this guest).
New-code limits: primality is Miller-Rabin with the first primes
as bases, round count rising with certainty -- deterministic at
proof sizes and far beyond, but not the JDK's exact base
selection; Random draws advance the guest Random state
(xorshift64*), so a seeded BigInteger differs from the JDK's LCG
sequence in value while matching in shape and distribution; a
SecureRandom argument draws fresh RDRAND and fails closed
without it (NoSuchAlgorithmException), never degrading to the
xorshift; sizes over 8192 bits refuse rather than truncating.
What landed, closing the dev73 named gap: BigInteger.TWO (the
singleton, == holds); min/max; byte/short/int/longValueExact
with ArithmeticException past each boundary; sqrt and
sqrtAndRemainder (typed BigInteger[2], negative refuses) by the
word bit method; isProbablePrime with the JDK conventions
(certainty <= 0 is true, negatives judged by magnitude, -1/0/1
false -- Carmichael numbers and strong pseudoprimes 2047 and
3215031751 correctly refused); nextProbablePrime (negative
refuses ArithmeticException, 0 and 1 answer 2); the
BigInteger(int, Random) uniform constructor and
BigInteger(int, int, Random) / probablePrime(int, Random)
probable-prime generation at exact bit length (bitLength < 2
refuses ArithmeticException, negative numBits
IllegalArgumentException, null Random NullPointerException, all
as the JDK, checked on host JDK 21). One fault fixed on the way:
fmt_int negated its argument, so Long.MIN_VALUE formatted as
garbage; magnitude is now uint64 (sputi likewise). Proof:
proof74 Big74.check host-JDK21 golden for the deterministic
parts and shape assertions for the Random parts, two inputs,
PASS 8/8 qemu-umi TCG BIOS 4 pin; the same proof fails against
the dev73 guest (unresolved BigInteger.TWO). make_big74.py
generates the class from text so waves gate source-only. Guest
70bdd4e7... local.

## dev75: BigDecimal exact and integral completion
Limits headlined first: this is still a subset JVM whose classes
arrive in DOWN slots, not a full Java SE/ME runtime; BigDecimal
sqrt precision over 2000 still refuses ArithmeticException and
exact quotients needing over 20000 extra digits still refuse
(dev71 limits stand); org.json is still the slot-supplied subset;
KVM not rerun for dev75 (TCG waves only); ALCHEMYTEST not used
(scope of its preauthorised umikvm jobs unknown for this guest).
New-code limits: an intermediate or result over 4500 decimal
digits in the new paths refuses ArithmeticException rather than
overrunning the inherited 512-limb buffers, where the JDK would
allocate it (1E+100000.toBigInteger() included); pow keeps its
exact intermediate under the same cap, so a large-exponent
MathContext pow the JDK rounds as it goes can refuse here
(bases 0 and unscaled +-1 are exact at any allowed exponent);
BigDecimal divideAndRemainder and min/max are still absent.
pow(int, MathContext) itself landed in dev69 and is not new;
what is new there is the limit handling below.
What landed: ulp (1 at this scale, zero included: 0E+2 ulp is
1E+2); scaleByPowerOfTen as the same unscaled value at scale
scale-n, refusing ArithmeticException when the result scale
leaves the int range (1 at Integer.MAX_VALUE is
1E+2147483647, 1.00 at Integer.MIN_VALUE refuses);
divideToIntegralValue plain and with a MathContext, truncating
toward zero at the preferred scale this.scale-divisor.scale
raised to -trailingZeros(quotient) when the quotient cannot
carry a more negative scale (100/3.00 is 33 scale 0, 1000/1.00
is 1.0E+3, 0/3.00 is 0E+2), the MathContext form refusing
ArithmeticException when the quotient needs more than the
precision digits after trailing-zero stripping (12300/1 at
precision 3 is 1.23E+4, 12345/10 at precision 3 refuses) and
never rounding the quotient; remainder plain (absent before,
not just the MathContext form) and with a MathContext, as
this - quotient*divisor so the scale follows (0%3.00 is 0
scale 0, 1.00%2 is 1.00), the MathContext form refusing
exactly when the integral quotient does and not rounding the
remainder itself (1.2345%0.1 at precision 2 is 0.0345);
toBigInteger truncating toward zero and toBigIntegerExact
refusing on any discarded fraction; byte/short/int/
longValueExact refusing on fraction or overflow past the
named width. Null divisor or MathContext refuses
NullPointerException and a zero divisor ArithmeticException,
as the JDK (checked on host JDK 21, scale rules included).
Faults fixed in the dev69 pow: precision 0 with a negative
exponent answered a value (the JDK refuses even when the
reciprocal is exact, 10^-3 included), 0^-1 with a MathContext
divided by zero inside the divide helper instead of refusing,
a null MathContext was dereferenced, and an exponent past the
JDK limits (plain over 999999999, MathContext precision over
0 with |n| over 9999999) looped instead of refusing; the exact
power is now built by squaring. Proof: proof75 Dec75.check
host-JDK21 golden with result scales pinned, two inputs, PASS
8/8 qemu-umi TCG BIOS 4 pin; the same proof fails against the
dev74 guest (unresolved BigDecimal.ulp). make_dec75.py
generates the class from text so waves gate source-only.
Guest dc362ee1... local.

## dev76: BigDecimal divideAndRemainder and min/max
Limits headlined first: this is still a subset JVM whose classes
arrive in DOWN slots, not a full Java SE/ME runtime; the dev75
limits stand (BigDecimal sqrt precision over 2000 refuses, exact
quotients needing over 20000 extra digits refuse, org.json is
the slot-supplied subset, KVM not rerun, ALCHEMYTEST not used).
New-code limit, inherited from dev75: an intermediate or result
over 4500 decimal digits in divideAndRemainder refuses
ArithmeticException rather than overrunning the inherited
512-limb buffers, where the JDK would allocate it -- pinned in
proof76 as the one documented golden deviation (1E+5000
divideAndRemainder ONE: JDK quotient scale -5000, guest
refuses). No other deviation from JDK 21 was found.
What landed, closing the dev75 named absences:
divideAndRemainder(divisor) and divideAndRemainder(divisor,
MathContext) returning a typed BigDecimal[2] (component type
java.math.BigDecimal, ArrayStoreException on a wrong store).
The pair is exactly (divideToIntegralValue, remainder) in both
forms -- quotient truncating toward zero at the preferred
scale, remainder this-quotient*divisor with the dividend sign,
the MathContext form refusing ArithmeticException when the
quotient needs more than the precision digits after
trailing-zero stripping (12300/1 at precision 3 is 1.23E+4
remainder 0, 12345/10 at precision 3 refuses) and never
rounding quotient or remainder. Checked against host JDK 21
over 139916 random cases plus proof76, scale extremes
included. Null divisor or MathContext refuses
NullPointerException before the zero-divisor
ArithmeticException, as the JDK. min/max return this on equal
values and the argument otherwise (identity pinned, 1.00
min 1.0 is the 1.00 object), null refuses
NullPointerException; BigInteger min/max (dev74) re-proved
with identity. Two faults fixed on the way, both at scale
extremes: the preferred quotient scale now clamps to the int
range as the JDK (0.00/1E+2147483647 quotient is
0E-2147483647; unclamped it left the int range), and
compareTo no longer aligns scales first (comparing
1E+2147483647 with 1E-2147483647 tried to build a
billions-of-digits unscaled value; sign then adjusted exponent
decides, alignment only on a tie where it is bounded by the
digit counts), with compareTo(null) refusing
NullPointerException instead of dereferencing it. Aligning a
zero unscaled value also short-circuits now: add at scale
extremes looped multiplying zero by ten. Proof: proof76
Dec76.check host-JDK21 golden with result scales and identity
pinned (one documented cap token above), two inputs, PASS 8/8
qemu-umi TCG BIOS 4 pin; the same proof fails against the
dev75 guest (unresolved BigDecimal.divideAndRemainder).
make_dec76.py generates the class from text so waves gate
source-only. Guest 68a661dd... local.

## dev77: Character classification from Unicode tables
Limits headlined first: this is still a subset JVM whose classes
arrive in DOWN slots, not a full Java SE/ME runtime; the dev76
limits stand (BigDecimal sqrt precision over 2000 refuses, exact
quotients needing over 20000 extra digits refuse, new BigDecimal
paths cap at 4500 digits, org.json is the slot-supplied subset,
KVM not rerun, ALCHEMYTEST not used). New-code limits:
toTitleCase/toUpperCase/toLowerCase simple mapping still uses
the dev49 BMP ranges plus named supplementary blocks (Deseret,
Osage, Old Hungarian, Warang Citi, Medefaidrin, Adlam, Roman
numerals, fullwidth); other supplementary case pairs answer
unchanged. String case conversion is unchanged.
What landed: Character.getType answers the real Unicode 15
general category (before: 9 for everything); isLetter (L*),
isDigit (Nd), isLetterOrDigit (before: cp>=0xc0, so symbols and
marks claimed to be letters), isAlphabetic (L*, Nl and the
Other_Alphabetic extras), isUpperCase/isLowerCase (Lu/Ll plus
Other_Uppercase/Other_Lowercase, so Roman numerals classify),
isTitleCase, isSpaceChar (Zs/Zl/Zp), isWhitespace with the Java
set (NBSP, figure space and narrow NBSP are not whitespace;
0x1c-0x1f are), isISOControl, isDefined,
isJavaIdentifierStart/Part (currency symbols, connector
punctuation, marks, Nd and the identifier-ignorable controls
and format characters), getNumericValue from a JDK-21-derived
table (fractions answer -2, no value answers -1, fullwidth
letters answer 10-35), digit with Nd values and fullwidth
letters and radix validation, forDigit with JDK validation
(invalid answers 0, before it answered a character anyway), and
toTitleCase with digraph titlecase distinct from uppercase.
Category classification reuses the dev55 table; the numeric and
Other_* tables were generated by querying host JDK 21 Character
over every code point (make_char77.py records the queries).
Proof: proof77 Char77.check host-JDK21 golden over 65 code
points and the digit/forDigit edges, two inputs, PASS 8/8
qemu-umi TCG BIOS 4 pin; the same proof fails against the
dev76 guest (unresolved Character.isAlphabetic).
make_char77.py generates the class from text so waves gate
source-only. Guest 46452851... local.

## dev78: wide message slot, gated on marker code 17
Limits headlined first: subset JVM, slot-supplied classes; dev77
limits stand (sqrt precision over 2000 and exact quotients over
20000 extra digits refuse, org.json slot subset, KVM not rerun,
ALCHEMYTEST not used). Wide slot is NOT live against the grid
parent yet: Claude's grid dev70 parent refuses wide ops from any
personality but rexx, and no parent presets the marker below.
Guest-proven against a fake MI only. Java totals unchanged:
framed request <=1 MiB, answer <=8 MiB (byte[] elements are 8 B
in a 17 MiB arena; 32 MiB Java messages are not claimed). The
14 MiB frame is a separate increment, not in dev78.
What landed: matching the ooRexx wide slot (grid dev70): payload
at bank+0x100000, up to 1 MiB per message, guest ops 17 begin /
18 continue / 19 pull, same header/framing/statuses/seq-last.
The guest uses wide ONLY when the DOWN presence marker code word
is preset to 17 (proposed to Claude); code 0 keeps narrow ops
1/2/3 at +0x4000/4096 exactly as dev61, any other code is no
handler. No probing: an unoffered wide op would end the run.
Proof: proof78 fake-MI wide echo (0/4092/4096/50000/1048563 +
String, guest max chunk >4096 asserted, ops subset of {17,19}),
300 calls, error-then-continue, over-bound refusal, hostile
stale-seq/badgen/badlen(1MiB+1)/badstatus/badreserved/badframe,
concurrent serialised, narrow echo regression, no-handler fast
refusal; all PASS 8/8 qemu-umi TCG BIOS 4. Guest 9098c8b2 local.

## dev79: full simple case mapping, String full conversion
Limits headlined first: subset JVM, slot-supplied classes; dev78
limits stand (wide slot guest-proven against a fake MI only,
marker code 17, Java totals request <=1 MiB / answer <=8 MiB,
sqrt precision over 2000 and exact quotients over 20000 extra
digits refuse, org.json slot subset, KVM not rerun, ALCHEMYTEST
not used). New-code limits: String case conversion is the
locale-insensitive (ROOT) mapping -- Locale is not aboard, so
locale-conditional casing (Turkic i, Lithuanian) is not done and
a Locale argument cannot be evaluated; final-sigma context uses
an approximate case-ignorable set (Mn/Me/Cf/Lm/Sk plus quotes),
not the full Unicode Word_Break set; equalsIgnoreCase still
compares lower-case only (now the full BMP lower mapping), and
regex case-insensitive folding is simple lower-case folding, not
full Unicode case folding.
What landed: Character.toUpperCase/toLowerCase/toTitleCase
(int and char forms) answer the full simple case mapping for
every code point, closing the dev77 named limit (before: dev49
BMP ranges for upper/lower, supplementary pairs unchanged except
named titlecase blocks). Tables generated by querying host JDK
21 over 0..0x10FFFF (make_char79.py records the queries): 684
upper + 668 lower constant-delta ranges, titlecase as uppercase
plus 58 exceptions (digraphs, Georgian Mtavruli), char forms
verified equal to int forms across the BMP. String.toUpperCase/
toLowerCase now convert code-point-wise with the full
(multi-char) special casing from the same JDK 21 query (102
upper mappings such as sharp-s -> SS and the ff/fi/fl ligatures,
1 lower: dotted capital I -> i + combining dot) and final-sigma
context; supplementary pairs convert in strings too. The BMP
helpers behind equalsIgnoreCase/compareToIgnoreCase and regex
folding use the same tables.
Proof: proof79 Char79.check host-JDK21 golden (56 code points
incl. supplementary Deseret/Osage/Warang/Adlam/Vithkuqi, char
overloads, String ligature/Greek/final-sigma/Deseret/Cherokee/
Georgian cases), two inputs, PASS 8/8 qemu-umi TCG BIOS 4 pin;
the same proof fails against the dev78 guest. proof78 wide-slot
regression PASS 8/8 (marker 17 behaviour unchanged).
make_char79.py generates the class from text so waves gate
source-only. Guest 8da829b4 local.

## dev80: uncaught exceptions answer as errors; service OOM refuses
Limits headlined first: subset JVM, slot-supplied classes; dev79
limits stand (case conversion locale-insensitive, sqrt precision
over 2000 and exact quotients over 20000 extra digits refuse,
org.json slot subset, KVM not rerun, ALCHEMYTEST not used).
dev79 was built and audited but never submitted (GitHub write
approvals timed out); dev80 carries dev79 whole plus this fix,
so there is no dev79 package. New limits: a service byte[]
answer over 2,000,000 bytes is refused with OutOfMemoryError
even though the wire bound is 8 MiB (byte[] is 8 B/elem in a
17 MiB arena; 2,000,000 is the proven-arriving size, Claude
REQ-00018189); a general arena exhaustion elsewhere still ends
the guest with ALLOCFAIL in the serial log, not a Java error.
What landed, answering Claude REQ-00018189 (dev78 wide slot
proven against the real grid parent, emulator dev71 / bundles
dev10, code 17, 1,000,000 bytes in 1 message, 2,000,000 answer
in 2): (1) an uncaught exception leaving a bank job no longer
answers status 0 with result "0" -- status 1 at out+24, result
length 0 at out+32, "class: message" as the last line of the
error log (length out+44, bytes after the output log), output
log keeping only what the job printed, so a job returning 0
after printing such a line is not taken for an error; the CRX
path already answered status 1 and is unchanged. (2) A service
answer over the 2,000,000-byte guest bound is drained (the
protocol stays in step, a caught error can call again) and
raises OutOfMemoryError naming the bound, instead of ending
the guest in alloc between 2.0 and 2.5 MB.
Proof: proof80 Throw80 waves 8/8 each (boom RuntimeException,
divide-by-zero ArithmeticException, main IllegalStateException,
ok0 printing an UNCAUGHT line and returning 0 still status 0,
2,500,000-byte service answer uncaught OutOfMemoryError and
caught-then-echo) qemu-umi TCG BIOS 4 pin; the same proof
fails against the dev79 guest (boom answered 0 / "0", Claude's
fault reproduced). proof79 case-mapping and proof78 wide-slot
regressions PASS 8/8. make_throw80.py generates the classes
from text so waves gate source-only. Guest b3585a75 local.
