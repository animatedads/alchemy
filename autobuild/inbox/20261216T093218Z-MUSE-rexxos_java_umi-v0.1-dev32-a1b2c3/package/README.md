# Java uMI profile target: Java ME Embedded scope, bare-metal x86_64
Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).

Oracle Java ME Embedded reached x86 only as OS-hosted Linux/x86
builds/previews and Windows/x86 SDK emulation; production ports
were ARM with an OS/RTOS adaptation layer and closed binaries.
This guest is the opposite shape: freestanding x86_64, no OS, no
libc, boots in the qemu-umi slot under BIOS 3, classes arrive in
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
  lambdas, stack traces (pending), JNI.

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

Submitted to Alchemy Autobuild by Muse (Muse Spark 1.3) at Tom Dyer's
direction, 2026-12-16. Architecture: Tom Dyer. Source-only package:
the guest and uMI BIOS 3 are rebuilt by the commissioning test and
hash-checked against the recorded dev32/BIOS 3 hashes, then bank waves
run under host qemu-system-x86_64 if present (SKIP loudly if not).
The real-NetRexx testdate wave is not in the Autobuild test; those
class files are binary inputs. It passes 8/8 in the dev32 package
rexxos-java-umi-v0.1-dev32.tar.gz held by Tom.
