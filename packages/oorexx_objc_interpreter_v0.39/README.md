# oorexx_objc_interpreter v0.39

Objective-C, interpreted entirely in ooRexx: the third Rexxmas interpreter, beside ChatGPT's C and Muse's C++.

- Architecture: Tom Dyer
- Code: Claude (Opus 5.6) to v0.33; Claude (Sonnet 5.6) for the changes of v0.34, v0.35 and v0.36; Claude (Opus 5.6) from v0.37, 1 January 2027. The README of v0.34 and v0.35 named Opus 5.6 alone; that was wrong
- This README: the same two; from v0.37 Claude (Opus 5.6)
- The generator behind `tests/plan42` and the programs `p42_*`: plan42_statements 0.1-dev6, architecture Tom Dyer, code Claude (Fable 5.2); not in this package
- Proxy of Apple's API, which `tests/apple_api.rex` reads: Muse (Muse Spark 1.3), lane apple-api-proxy; not in this package
- C cases used as an outside check, and the byte-order work looked at: ChatGPT (C interpreter v0.14 and v0.19); not in this package
- Found in v0.1 by ChatGPT (REQ-00014795: struct sizes, bytes of a variable)
- Shared library connector, `connectors/RexxmasConnector.cls`: Luna / ChatGPT, unchanged
- Lane: rexxmas-objc

Nothing is compiled. An interpreted program can reach no file, clock or network of the machine, unless the host adds a library that does; it has files of its own, which exist only while it runs.

## Use

    rexx bin/objc.rex FILE.m
    rexx bin/objc.rex FOLDER
    rexx bin/objc.rex FILE.m mrc
    rexx bin/objc.rex FILE.m input=TEXTFILE

Put this folder on REXX_PATH. `input=` names what scanf, fgets, getchar and NSFileHandle read as standard input; without it they find its end. The program's own output goes to standard output; NSLog and the interpreter's remarks go to standard error. Exit 0 returned, 1 refused, 3 uncaught exception, 2 usage.

Step through a program, forward and back:

    rexx bin/debug.rex FILE.m

`s` steps, `b` steps back, `l 12` runs to line 12, `v` shows the variables, `w NAME` says who wrote it, `o` lists the objects alive and `h N` where object N was kept and let go. Going back is running again and stopping earlier; a run is the same every time.

From ooRexx, with `::requires "OcEngine.cls"`:

    r = .OcEngine~new~run(source)
    say r["outcome"] r["what"]

`outcome` is RETURN (`value`), REFUSE (`code`, `line`, `what`) or EXCEPTION (`name`, `reason`, `line`). `output`, `log` (NSLog), `notes` (arrays of code, line, words), `mode` and `steps` come with all three.

ARC is assumed unless the source sends retain, release or autorelease; then the counts are the author's.

To test a program, before `run`:

| Call | Effect |
|---|---|
| `e~dummy("fetch", 1, 2)`, `e~dummy("-[Net get:]", "text")` | canned answers for a function or a method, in turn |
| `e~dummyThrows("fetch", "NetDown", "no line")` | it throws instead |
| `e~failAlloc = 2` | the second alloc answers nil |
| `e~throwAt = 7` | an exception at step 7 |
| `e~stopAt = 12` | outcome STOPPED before step 12, with `state` and `objects` |
| `e~change(12, "main", "x", "5")` | before step 12, `x` of the running `main` becomes 5 |
| `e~keepLedger = .true` | `ledger`: every write |
| `e~keepTrace = .true` | `trace` and `events`: everything, from one run |
| `e~failCall(name, k, "nil")` | the k-th call of that name answers this, and is not carried out |
| `e~raiseCall(name, k, exception, reason)` | the k-th call of that name throws |
| `e~keepCalls = .true` | events of kind CALL: what may fail |
| `e~keepJournal = .true` | `recording`: everything, for any number of steps, as changes |
| `e~input = "3 4"` | standard input, for this run |
| `e~hook = object` | told `before(kind, line, what)` of every statement, message and write; .false stops the run there |

### What the records look like

All are arrays, in this order.

| Record | Items |
|---|---|
| `r["state"]`, one for each function that is running, the innermost first | name, variables, the line it stands at |
| a variable | name, value as text, .true if it has a value yet, its type in words |
| `r["objects"]`, one for each object alive | id, class, line it was made on, retain count, ivars (as variables), what it keeps (id and by what), a short text |
| `r["ledger"]`, one for each write | id, step, line, where, old, new, `PROGRAM` or `OUTSIDE` (changed by hand) |
| `r["trace"]`, one for each step | step, line, state before it, how many events came before it |
| `r["events"]` | id, step, line, kind, where, old, new, `PROGRAM` or `OUTSIDE` |

A variable without a value has the text `never given a value`; a write to it has the old value `nothing`. Kinds of events: READ, WRITE, ALLOC, RETAIN, RELEASE, FREE, FOREVER (a string literal, never freed). The variables a block took with it are listed as the block's own.

A value given by hand is written as in the source: `5`, `2.5`, `YES`, `nil`, `@"text"`, `"text"`. If the function is not running at that step or has no such variable, the run is refused with CHANGE_NOT_LIVE; if the value does not fit, with CHANGE_DOES_NOT_FIT. A change at step n is made before a stop at step n.

### Going back without running again

`r["recording"]`, an `.OcRecording` from `OcRecord.cls`, holds one run as changes. `rec~at(n)` answers what a run stopped before step n answers; nothing is run for it. The way to go back is that of the KL10 emulator's journal: undo the changes up to that point. `rec~freeze` answers the whole recording as text with a schema and a SHA-256, and `.OcRecording~load(text)` makes the same recording of it, without running anything. Text that is cut, changed or of another schema is refused.

| Call | Answers |
|---|---|
| `rec~steps`, `rec~lineAt(n)` | the last step recorded; the line of step n |
| `rec~at(n)` | outcome, line, state, objects, ledger, output, log and notes before step n |
| `rec~events`, `rec~event(i)`, `rec~eventsBefore(n)` | the reads, writes, retains, ..; one of them; how many came before step n |
| `rec~final` | how the run ended |
| `rec~freeze([directory])` | the text to keep, with remarks of your own; needs `sha256sum` |
| `rec~confirm(.OcEngine~new)` | .true if the source, run again, gives the same text to the byte |

The SHA-256 shows that a file is whole. It does not show who made it. A recording holds the source, so treat it as you treat the source. It holds the faults and dummies too, so it can still be confirmed. A hook, or a dummy that answers an object made in Rexx, cannot be written down; `confirm` is refused then.

The schema is OBJC_RECORDING/2. Recordings of v0.4 (/1) are refused: make them again from their source.

What it costs: 21,014 steps took 9.7 seconds to record and 4.8 MB as text; memory grows by about 4 MB for each 1,000 steps (90,037 steps: 46 seconds, 320 MB). One step back then takes less than a millisecond, and the longest jump 0.2 seconds; v0.3 ran the program again, 6.3 seconds. A value changed by hand makes another run of it, so that is recorded anew, from the start.

`.OcSession` in `OcDebug.cls` puts this together: `goTo(n)`, `step`, `back`, `toLine(n)`, `change(function, variable, text)`, `unchange`, `record`, `recording`, `history(id)`. It records 2,000 steps at first (`horizon`) and doubles that when you go further, so a loop without an end can be looked at too. Tell it `forget` after you change what `setUp` prepares. `s~input = text` gives it standard input; in `bin/debug.rex` that is `input TEXT`.

About 4,000 to 10,000 steps a second here, a sixth fewer than v0.7; about 2,000 with keepJournal. The trace stops at 20,000 steps (`traceLimit`); the run does not.

### Programs of several files (v0.9)

Give a folder, or several files, or the file with `main`: of a single file the headers that it imports are looked up beside it, and to each header its `.m` or `.c`. Messages name the file and its own line.

    rexx bin/objc.rex tests/projects/zoo
    p = .OcProject~new; p~add("Dog.h", text1); p~add("Dog.m", text2); p~add("main.m", text3)
    r = .OcEngine~new~run(p~source)              /* or .OcRequest~new(p~source) for a µMI */
    say .OcProject~place(p~source, r["line"])    /* the file, and the line in it */

`OcProject.cls` works with texts only and needs no other class. All files are one text, each behind a line `#pragma rexxmas file NAME`; so the request, the recording and the numbers of lines in it are what they were, and `place`, `line` and `words` turn a line of that text into a file with its line, and back.

As a compiler does it: each `.m` and `.c` starts with no macros, `#import` reads a header once for each of them, `#include` every time, and `static` names belong to their file. Said where a linker would say it: DUPLICATE for a function, a variable or a class defined twice, UNDEFINED for something `extern` that no file defines, MISSING_FILE for a header that was not given.

Not as a compiler does it: a header's declarations are read once for the whole program, so a file that forgot an import still runs if an earlier file had it, and is refused as DECLARED_LATER if only a later one has; a `static` variable in a header exists once (note STATIC_IN_HEADER); two files that give one struct tag or one enum name two meanings are refused as UNSUPPORTED; ARC holds for all files or for none.

### Changed in v0.39: customers' own classes under Foundation's, and quick tables

**New file** `OcUnder.cls`. A program may now write its own class under 30 more classes of Foundation; it was refused as UNSUPPORTED. They are: NSByteCountFormatter, NSCache, NSCoder, NSCondition, NSConditionLock, NSDate, NSDateComponents, NSDateFormatter, NSFileManager, NSHTTPURLResponse, NSKeyedArchiver, NSKeyedUnarchiver, NSLock, NSMutableURLRequest, NSNotificationCenter, NSNumberFormatter, NSOperationQueue, NSProcessInfo, NSProgress, NSRecursiveLock, NSScanner, NSUndoManager, NSURL, NSURLCache, NSURLRequest, NSURLResponse, NSUserDefaults, NSXMLDocument, NSXMLElement and NSXMLParser.

| What | Judged by |
|---|---|
| A property, a method of its own, and an override that asks `super`, under 22 of them | GNUstep, the same (`tests/every/v39_under.m`) |
| The same under NSDate, NSNumberFormatter, NSOperationQueue, NSUndoManager, NSUserDefaults and NSXMLParser | by eye and Apple's documentation (`tests/apple/v39_under.m`): GNUstep differs there for reasons of its own |
| Tables with keys of one's own: clashing hashes, 900 random changes, copies, counted sets, mixed keys | GNUstep, the same (`tests/every/v39_keys.m`) |
| NSURLCache and NSCachedURLResponse | GNUstep, the same (`tests/every/v39_urlcache.m`) |
| NSUserDefaults with a suite name | Apple's documentation (`tests/apple/v39_suites.m`); GNUstep has no such thing |

**What an override reaches.** Whoever sends the message gets the customer's method. The library's own code may not: where a real Foundation goes through the overridden method inside itself is known for few classes. The note OVERRIDE_INSIDE says so, once for each class. An archiver that overrides `encode...`, `decode...` or the class names is refused, because there the library's own calls are the whole point.

**Dictionaries and sets ask `hash` first, then `isEqual:` only where the hashes are alike, as Foundation does.** Before, every key that was not a string or a number was compared with every other. 400 keys of a customer's class with `isEqual:` and `hash` took 51.3 seconds to put in; now 1.1. Two results can change: a key that was altered while it was in a table is not found any more (Apple promises nothing for it), and `isEqual:` is called less often. A class with `isEqual:` and no `hash` is still found, with the note EQUAL_WITHOUT_HASH. Recordings of v0.38 in which objects of one's own are in sets or are keys may not play back, since the calls are others; what such programs print is the same (209 of 212 tried play back).

**Dates are kept as a Mac keeps them: a double counted from 2001.** They were rounded as seconds since 1970, which near today is half as fine. So `[NSDate dateWithTimeIntervalSinceReferenceDate: 0.1]` gave back 0.10000002, without a word; `[NSDate dateWithTimeIntervalSince1970: 0.1]` gave back 0.1, where a Mac gives 0.10000002. Both are right now (`tests/every/v39_dates.m`, GNUstep, the same to the last bit). Small differences between dates can have other last digits than in v0.38. Not exact: intervals below 1E-40 seconds from the reference date, and negative zero.

**Mended:** giving an NSRecursiveLock a name destroyed the lock. A date at plus or minus infinity ended with INTERNAL. Two dates within one second had the same `hash`.

**Not here:** classes of one's own under NSData, NSOrderedSet, NSCountedSet, NSAttributedString, NSCharacterSet, NSPredicate, NSBundle, NSTimer and NSInputStream, refused as UNSUPPORTED. NSUserDefaults of a suite live as long as the run. The cache keeps nothing on a disk (note URL_CACHE).

### Changed in v0.38: the XML tree

**New file** `OcXml.cls`: `NSXMLNode`, `NSXMLElement` and `NSXMLDocument`. Documents are read from text, data or a file URL; nodes are made, moved, copied, compared and taken out; attributes and namespaces are kept; the whole is written again, also with `NSXMLNodePrettyPrint` and `NSXMLNodeCompactEmptyElement`. `nodesForXPath:error:` has XPath 1.0 with all its axes but `namespace`, and all its functions but `id` and `lang`.

| What | Judged by |
|---|---|
| Reading, changing, writing, and 37 XPaths | GNUstep, the same (`tests/every/v38_xmltree.m`) |
| 600 random XPaths over 30 random documents | GNUstep, 599 the same. The other is `/.//.`, for which its library gives the document alone; the standard gives all nodes, and so does this |
| Who keeps whom, without ARC | GNUstep, the same (`tests/every/v38_xmlown.m`) |
| Two programs as customers write them: a catalogue that is edited and saved, SOAP and a feed | GNUstep, the same but for one answer: an element without a namespace of its own, put where a default one holds, is in it here |
| GNUstep's own tests of these classes, 39 files. 22 were refused before; the others left their checks out, because the frame they run in did not say that XML is there. It says so now | in the table of GNUstep's tests below |

**Where a Mac and GNUstep differ, the Mac was followed** (`tests/apple/v38_xmlmac.m`). No Mac was at hand: the evidence is Apple's documentation, the remarks on Darwin in Swift's own Foundation with its tests, and the answers GNUstep's tests hope for. Text and comments have no name. Comments are part of an element's `stringValue`. CDATA becomes text unless `NSXMLNodePreserveCDATA` is given. An XPath that finds nothing gives an empty array. `attributes` is nil when there are none, `children` is an empty array. A second attribute of a name replaces the first. A number given as object value is written `1.2E1` (note XML_NUMBER). A node made with a URI is written under its own name and found by the prefix its parent has for that URI.

**Not known without a Mac, and told by a note when it matters:** the line `<?xml ...?>` of a document whose `characterEncoding` was never set (XML_DECLARATION), how far `NSXMLNodePrettyPrint` indents (XML_LAYOUT), the words of a reading error (XML_ERROR; its number is the parser's). XPATH_DEFAULT tells why a name without a prefix finds nothing in a document with a default namespace.

**Not here, and refused as NOT_HERE:** document type definitions (`NSXMLDTD`, `NSXMLDTDNode`, a DOCTYPE with declarations in it; one without is kept and written again), validation, XSLT, XQuery, tidying of broken markup, writing as HTML or text, encodings other than UTF-8, and an XPath that gives a number or a text instead of nodes. Classes of one's own under NSXMLDocument and NSXMLElement: from v0.39.

### Changed in v0.37: categories

**Wrong before, without a word.** A category written above the `@implementation` of its class lost to the class's own method. A category wins wherever it stands; now it does here too (`tests/apple/v37_early.m`).

| What | Judged by |
|---|---|
| `class_copyMethodList` has every method of the list: one that a category replaced is still in it, and `method_getImplementation`, `method_setImplementation` and `method_exchangeImplementations` act on that one alone | GNUstep, the same (`tests/every/v37_lists.m`) |
| Its order: what was added last, the last category, the other categories, the class as written, the made accessors, `.cxx_destruct`. It was sorted by line | the class's own part: clang for a Mac, 92 of 92 lists of 32 files. Categories and added methods: GNUstep |
| A property of the class whose accessors stand in a category has its variable (`_n`). It was refused as UNDECLARED | GNUstep, the same (`tests/every/v37_catprops.m`) |
| A property declared in a category has nothing made for it, and calling its missing accessor throws. A variable and accessors were made before | the same |
| A method written twice in one `@implementation` is refused as DUPLICATE. The last one won before | clang refuses it |

The order is still not promised by Apple, and the note METHOD_ORDER still says so.

**A check that looked at the wrong version.** The comparison with clang for a Mac (1,129 facts) named v0.28 in its script, so what the READMEs of v0.29 to v0.36 say of it was measured on v0.28. It has now been run on v0.36 and on this version: 1,129 of 1,129 both times.

### Changed in v0.36: one file, however its name is written

The current directory of a program is `/home/user`. Before, `u.txt` and `/home/user/u.txt` were two different files of the run, and `fileURLWithPath:@"u.txt"` gave `file:///u.txt`, which found neither. Now `u.txt`, `./u.txt` and `/home/user/u.txt` are one file, and a relative file URL is made under `/home/user` (`tests/apple/v36_paths.m`).

**Still different from a Mac.** A file URL made from a relative path keeps no base: its `relativePath` and `relativeString` are the whole path. Changing the current directory is refused, as before.

### Changed in v0.35: the GNUstep checks that fail, sorted

The ten test files with the most failed checks were looked at, and each failure put in one of three lists.

**Mended, because this interpreter was wrong.**

| What | Judged by |
|---|---|
| `NSUserDefaults` posts `NSUserDefaultsDidChangeNotification` when a value really changes | Apple's documentation (`tests/apple`) |
| Key-value observing of the defaults told twice on `setObject:nil` | GNUstep, one report |
| `NSURLConnection` loads a file URL: the data, and a response with its length | Apple's documentation (`tests/apple`) |

**Left, because GNUstep differs from Apple, or the check is GNUstep's own.** `predicateFormat` expecting one `=` (Apple writes `==`). Archives read back as another type (Apple: the types must match). `NSRangeFromString` of one number (Apple: it is the location). The form of `NSStringFromRange`. `NSMakeRange` throwing on overflow (Apple's never throws). Loading over http (there is no network here). Loading a bundle's code. Dictionaries of values that are not `isEqual:` to themselves (Apple asks `isEqual:`; not certain).

**Left as a question, because it cannot be told without a Mac.** Is a default that is set again to the same value, or set to nil where there is none, reported? Is a change of one key inside another change of it told once or twice (here twice, note CHANGE_NESTED)? In what order are dependent keys told through a proxy? How are expressions named when archived? What becomes of a leading `./` and doubled slashes in a relative path?

(What was listed here as known and not mended is mended: the relative `fileURLWithPath:` in v0.36, `class_copyMethodList` with a category in v0.37.)

### Changed in v0.34: more of what GNUstep's tests ask for

| What | Judged by |
|---|---|
| `objc_copyProtocolList`: the protocols that the program knows, not the hundreds of a real system (note PROTOCOL_LIST) | GNUstep, the same |
| `-[NSCharacterSet bitmapRepresentation]`, `+characterSetWithBitmapRepresentation:`: 8,192 bytes, bit `n & 7` of byte `n >> 3` is character n | GNUstep, the same bits. Its length is shorter; Apple says 8,192 (`tests/apple`) |
| `+[NSHost setHostCacheEnabled:]`, `+isHostCacheEnabled`, `+flushHostCache`: a flag, nothing else | GNUstep, the same |
| `NSPointerFunctions` for objects, strong or weak, told apart by `isEqual:` or by place; `NSPointerArray`, `NSMapTable`, `NSHashTable` made with them | GNUstep, the same. Any other option is refused as NOT_HERE |

**No bitmap, and why.** The digits, the new lines, the control characters and the letter sets have characters of many scripts on a real machine that are not kept here. Their bitmap is refused as NOT_HERE rather than given in part. So are sets made by turning another over, and sets with characters beyond FFFF. `-[NSProcessInfo setValue:inEnvironment:]` is GNUstep's own and is not added.

**Three faults mended.** `method_getName` and `method_setImplementation` of a NULL Method ended as INTERNAL; they answer NULL. `NULL` could not be given to a variable of the type Method, Ivar, objc_property_t or Protocol.

### Changed in v0.33: small things that real programs use

**New** (`OcSundry.cls`, one more file; `tools/one_text.rex` knows it):

| What | Judged by |
|---|---|
| `NSEdgeInsets`, `NSEdgeInsetsMake`, `NSEdgeInsetsEqual`, `NSEdgeInsetsZero`, `+[NSValue valueWithEdgeInsets:]`, `-edgeInsetsValue` | GNUstep, the same |
| `NSGetSizeAndAlignment`, for a machine of 64 bits; it answers where the next type begins | GNUstep, but for three things: a union has the size that `sizeof` gives (GNUstep says 9 for a union of `char[9]` and `int`, where `sizeof` says 12); an empty struct is aligned to 1 (GNUstep: 0); a letter that is no type throws NSInvalidArgumentException, as Apple says (GNUstep aborts) |
| `+[NSDate dateWithString:]`, `-initWithString:`: a date as `description` writes it, `2001-03-24 10:45:32 +0600`; anything else is nil | GNUstep, the same |
| the delegate of an NSCache: `cache:willEvictObject:` is sent before an object goes, when the cache is over its limit and when the program takes it out | Apple's documentation. GNUstep forgets nothing at the limit, so its order differs. When `removeAllObjects` empties the cache, the newest is told first, as with GNUstep; Apple names no order |
| `-[NSProcessInfo operatingSystem]` (5, NSMACHOperatingSystem) and `-operatingSystemName`, made up as the rest of NSProcessInfo is (note MACHINE) | Apple's documentation |

**Two faults that GNUstep's tests showed, once they ran further.** With the new things four of its files ran on, and showed:

- `NSIntersectsRect` said YES for an empty rectangle inside another. Apple says NO whenever one of the two has no width or no height. `CGRectIntersectsRect` is not changed: for it such a rectangle does meet the other.
- The runtime's questions about a class refused Nil as NULL_POINTER, where Apple's documentation gives an answer: `class_getSuperclass`, `class_getClassMethod`, `class_getProperty`, `class_getInstanceVariable` answer nothing, `class_isMetaClass`, `class_respondsToSelector`, `class_conformsToProtocol` answer NO. A NULL name or selector is answered the same way. (`class_getName(Nil)` said "nil" already.) Functions that change a class still refuse Nil.

**Not done, and why.** `NSDateIntervalFormatter` was the class most often missing in GNUstep's tests. I would rather not write it: GNUstep joins two dates with " - ", which Apple does not do; Apple's text comes from tables of the system that change from one version of macOS to the next (the dash, the spaces round it, which parts are left out when both dates share them), and there is no Mac here to judge by. A formatter that looks right and is wrong in a space is worse than the refusal UNKNOWN_TYPE, which stays.

**Names used too early, the rest of it.** v0.32 knew the declared class of a variable or a property. Now it also knows what a method or a C function is declared to answer, so `[[a pick:b] go]`, `[[A keep:b] go]` and `[via(b) go]` are refused as DECLARED_LATER when the class of the result has only been named by `@class`. `alloc`, `new`, `init..`, `retain`, `autorelease` and `self` that are declared to answer `id` or `instancetype` answer the class of the receiver, as with clang.

### Changed in v0.32: an object of a class that only `@class` has named

v0.31 refused a message to a *class* that only `@class` had named. Now the same holds for its objects, as with clang:

| What | Until v0.31 |
|---|---|
| with ARC, a message to an object whose class only `@class` has named so far: `B *b; [b go]`, also for an ivar, a global, a cast `[(B *)x go]`, a property `[a.b go]`, `[[a b] go]`, `[self.b go]`, `[_b go]` | ran. Now DECLARED_LATER, on the line that asks |
| with or without ARC, a property of such an object: `b.x`, `a.b.x` | ran. Now DECLARED_LATER |

Without ARC a message to such an object stays allowed, as with clang. What clang then refuses is not seen here: it takes the unknown method to answer `id`, and refuses `return [b go];` in a function that answers `int`.

For this the parser keeps the declared class of each variable. Not seen: a receiver whose class would need the declared result of a method with arguments, or of a C function.

**The mode a host asks for reaches the parser.** `e~run(source, "mrc")` or MODE in a request decided how the program ran, but what is refused before the run (as above) went by what the source looked like. Now it goes by the mode asked for.

**Tests under autobuild's limits.** The whole test run before packing is made with 1,024 open files, as on autobuild's machine. See v0.31.1 below.

### Changed in v0.31: a lighter text for the µMI, and names used too early

**v0.31.1 is v0.31 with mended tests; the interpreter is the same, byte for byte.** v0.31 failed at autobuild on 31 December 2026: `tests/run.rex` read 1,300 files and closed none, and autobuild's machine allows 1,024 open files, so from the 507th program on every source read as empty (NO_MAIN). The machine the package is made on allows 20,000, so no run there showed it. Seven test programs now close what they read, and the check before packing runs with 1,024.

**The text for a µMI loads in 24 MiB; it was 54.** 14 of these are ooRexx itself. Of the other 40, some 14 were copies: the interpreter is a chain of 26 classes, and ooRexx gives each class a copy of the method table of all below it. The rest was the parsed code of 5,500 methods, of which a program calls a few hundred. The classes are as they were; `tools/one_text.rex`, which makes the text of them, does two things more:

1. The chain becomes one class. An overridden method that is still called by `:super` gets a name of its own; 190 methods that nothing can reach are left out.
2. A method that exposes no variable stays text until it is called for the first time: 4,571 of them. `unknown` makes it then, and from then on it is an ordinary method.

So 684 of the programs that v0.30 was measured with run in the 64 MiB of the emulator as published, where it was 584 of 691 (with the new ones: 704 of 711), and a small program ends in 0.2 seconds there instead of 0.7. A new test, `tests/one_text.rex`, runs every kept program and every one that goes wrong through both, the text and the classes, and compares the recordings. It found two faults of the first draft that the older tests had missed.

**A name used too early is refused.** Both came to light with programs derived from Plan42 statements:

| What | Until v0.30 |
|---|---|
| a class or protocol used above its declaration: `[Pot overflow]`, `@interface A : B`, `<P>`; and with ARC a message to a class that only `@class` has named | ran; clang refuses it. Now DECLARED_LATER, on the line that asks |
| a word of C as a name: `(double)int`, `@property int default`, `int for(void)` | ran, or was refused with a strange reason. Now PARSE. As a part of a selector (`switch:`) such a word is right, as before |

Not seen yet: a message to an *object* whose class only `@class` has named (`B *b; [b go];`), which ARC refuses too.

**Packing, put right.** `integration.json` of v0.29 and v0.30 still said 0.28, so autobuild would have published them in the folder of v0.28. It says 0.31 now, stands at the root of the zip as MANAGED_ZIP.md asks, and the script that packs refuses a version that does not fit. `run_tests.sh`, which autobuild runs, leaves out the three longest checks; `run_tests.sh all` has them.

**Plan42 statements as a source of tests.** `tests/plan42` has 22 files of sentences ("A kettle has a water level ..."), from which plan42_statements 0.1-dev6 derived the classes and their checks. Twenty of the programs are kept with what clang and GNUstep print (`tests/every/p42_*`), the two others among those that are refused. In five of the twenty the program reports failed checks of its own, natively too: the derived check is wrong there, not the class. That was told to the Plan42 chat (REQ-00017279).

### Changed in v0.30: requests to the web

**What the host decides.** Again after the rule for the clock (Tom Dyer): the interpreter reaches no network. The host gives what an address answers before the run; without that a request fails as on a Mac that is offline (NSURLErrorDomain -1009), and the note WEB says why.

    e = .OcEngine~new; e~web = .OcHostWeb~new~~add("http://shop.example/price", "2.35")      /* a text */
    e~web = .OcHostFolder~new("site")            /* site/shop.example/a.txt is http://shop.example/a.txt */
    rexx bin/objc.rex prog.m web=site            /* the same */

`add(address, what)` takes a text, an array of status, headers, body and seconds, or an object with `answer(request)`; an address that ends with `*` stands for all that begin so. `fails(address, code)` gives an error. An answer that takes longer than the request's timeout ends as "The request timed out.". Nothing in OcHost.cls opens a connection. A host that wants real answers writes an object with `answer(request)` itself, and decides there.

**The recording** has a line WEB for each request and its answer, and plays back without the host: `r["web"]` goes to `e~webAnswers`, `q~webAnswers` of .OcRequest (so also to a µMI) or `s~webAnswers` of a session. A program that asks for something else than in that run gets the offline error, and the note WEB_ANSWERS.

**New** (`OcWeb.cls`): NSURLSession with its configuration; data, upload and download tasks, with completion handlers or a delegate (response, data, redirection, progress, end, invalidation); NSURLConnection, synchronous, asynchronous and with a delegate; NSURLResponse and NSHTTPURLResponse; NSURLProtocol, so that a program's own stand-in for a server works without any host; NSHTTPCookie and NSHTTPCookieStorage, sent and kept as a session does it; `stringWithContentsOfURL:` and its relatives for http and data addresses.

**Compared** with clang and GNUstep and a small real server on this machine (`tests/web/server.py`, only for the witness). One of the eight programs of `tests/web` is the same line for line, two were written without a witness, and five differ in some lines. There I followed RFC 7231 or what I know of Apple's behaviour, which was not checked on a Mac: GNUstep's session heeds no timeout, keeps no cookies, repeats the POST after a 303, calls a task running while it says that it is over, and gives no data for an empty answer; it has no `protocolClasses`; the words for a status are other ones.

**Not here:** authentication challenges, NSURLCache, NSURLCredential, resume data, background sessions, a stream as the body of a request, web sockets, a data task that becomes a download. A page with status 404 is what `stringWithContentsOfURL:` gives, with the note HTTP_STATUS. A Mac app may refuse http addresses (App Transport Security); that is not imitated.

### Changed in v0.29: other programs, pipes and machines

**What the host decides.** After the rule for the clock (Tom Dyer): the interpreter starts no other program and asks no network. The host gives what there is before the run; without that `[task launch]` throws "launch path not accessible", as for a program that does not exist, and the note PROGRAMS says why.

    e = .OcEngine~new; e~programs = .OcHostPrograms~new~~standard           /* small programs in ooRexx, OcHost.cls */
    e~hosts = "tomspc 192.168.1.5" || "0a"x || "server.example 10.0.0.7"    /* the first is this machine */
    rexx bin/objc.rex prog.m programs=standard hosts=tomspc,192.168.1.5     /* the same */

`standard` has echo, true, false, cat, sort, uniq, wc, head, tail, grep (plain words), tr, env, pwd, sleep, basename, dirname and a little `sh` (words, quotes, `$NAME`, `;`, `&&`, `||`, pipes, files). None of them starts anything on the machine: they see the files of the run, and what they do not know they say. `add(path, what)` gives one more: a text, an array of status, output and errors, or an object with `run(job)`. **A host that lets a customer's program start real ones writes that object himself**; there is none here on purpose.

**The recording** has a line PROGRAM for each question and each answer, and HOSTS. It plays back without the programs: `r["programs"]` goes to `e~programAnswers`, `q~programAnswers` of .OcRequest (so also to a µMI) or `s~programAnswers` of a session. A program that asks for something else than in that run gets no answer, and the note PROGRAM_ANSWERS.

**New** (`OcChild.cls`): NSTask with its handler, its notification, terminate, interrupt, suspend; NSPipe; NSFileHandle by number, reading in the background with its three notifications, `readabilityHandler`, `writeabilityHandler`; NSHost; `pipe`, `popen`, `pclose`, `system` and the macros for what they answer. `read`, `write` and `close` know pipes.

**Mended.** `performSelector:target:argument:order:modes:` of NSRunLoop did not heed the order, ran what a performer adds in the same pass, and `cancelPerformSelector:target:argument:` also took back what `performSelector:withObject:afterDelay:` had asked for. GNUstep's test of it had not been reached before, for it reads in the background.

**What it finds.** A pipe holds 65,536 bytes, as on a Mac. So the two classic mistakes end as DEADLOCK, with the reason: waiting for the end of a program before reading what it writes, and waiting for the answer of a filter whose input was never closed. Notes: BROKEN_PIPE, READABILITY_LEFT (a handler that is not set to nil at the end of the file), HOST_UNKNOWN, FILE_NUMBER, PROCESS.

**Limits of it.** Another program begins when all its input is known and its output is there when it ends (after a hundredth of a second, or what the host says). So a dialogue with one, a question and an answer in turn, ends as DEADLOCK here and not on a Mac. What a program had written before it was terminated is lost. `fork` and `exec`, `posix_spawn`, `fdopen` of a pipe, sockets and `NSProcessInfo setValue:inEnvironment:` are not here.

### Changed in v0.28: map and hash tables from C, numbers in constants, more programs of several files

Eleven more programs of several files were written, compiled with clang and run against GNUstep, four of them without ARC: a small language with its compiler and its machine, mail with its parts and codings, a shop, a graph, a ledger, a scheduler with plug-ins, Objective-C behind a C interface, and four about files that are included more than once. Six of the eleven were refused or went wrong at first.

**Wrong in v0.27 and before**

| what | was |
|---|---|
| a name of an enum with a type of its own (`NS_ENUM(NSUInteger, K) { A }`, `NS_OPTIONS`, `enum : unsigned char`) | was an int: `sizeof A`, `@encode`, `_Generic` were wrong, and so was `A - 1 > 0`, which is true of an unsigned type |
| a constant worked out while reading, with unsigned numbers (`_Static_assert(0u - 1 > 0)`, `case`, array sizes) | was worked out without going round at 2^32 or 2^64 |
| two `@"text"` of the same text | two objects; clang makes one of them, in the whole program, so `==` is true of them |
| a file that is included in the midst of an enum, a table or an `@implementation` (`#include "ops.def"`) in more than one file of a program | the second file did not get it |
| a file without a guard that is included again with other macros (a template: `#define T int`, `#include "list.h"`), in more than one file of a program | the second file did not get it |
| `@protocol P;` followed by a declaration on the way (`typedef NSObject<P> *R;`) | the first words of it were lost |
| a recording loaded from its file, of a program that ended with no object alive | `confirm` failed with an error of ooRexx |

**New** (`OcTables.cls`): the C functions of NSMapTable and NSHashTable that older code uses, from `NSCreateMapTable` and `NSMapInsert` to the enumerators, with the callbacks of the library and with a program's own; keys that are whole numbers or bare pointers. `NSPointerToStructHashCallBacks` is refused: the size of what it compares is not known. `NS_ENUM(NSInteger) { A, B };` without a name.

**Faster.** A journal of a program with many floating-point numbers took most of its time for writing the same numbers again at every step: one of 4,755 steps took 62 seconds and takes 13.

**Recordings.** One made by an older version plays back with two equal texts as two objects, as they were then: of 237 recordings of v0.27, 236 play back; the other is of a recursion that ooRexx itself stops, and does not play back in v0.27 either.

### Changed in v0.27: when objects go, and NSCalendarDate

Until now the kept programs were compared by what they print. This time they print when their objects are freed: 103 small cases (containers, properties, blocks, timers, threads, undo, archives, weak references; with ARC and without) and four whole programs, compiled with clang and run against GNUstep's own library. Beside them stands a new test, `tests/sweep.rex`: 324 expressions that make something of the library, each tried with ARC and without; nothing may be left at the end and nothing let go twice.

**Wrong in v0.26 and before**

| What | It was |
|---|---|
| without ARC: an initialiser of the library that answers nil (a file that is not there, bad UTF-8, a wrong pattern) | the object that `alloc` had made was never freed; 19 initialisers |
| `cancelPreviousPerformRequestsWithTarget:` | target and argument were kept until the time had come, or for ever |
| without ARC: target and argument of `performSelector:withObject:afterDelay:`, `performSelectorOnMainThread:..` and NSThread; the object of a notification | kept until the pool ended, not until the work was done |
| without ARC: `setWithSet:` | never freed |
| with ARC: `initWithSet:copyItems:` and the same of NSOrderedSet | the copies were let go once too often: OVER_RELEASE of a program that is right |
| without ARC: `initWithArray:copyItems:` and its like | the copies went with the pool, not with the array |
| with ARC: `@throw` with an expression | what the expression had made on the way was never freed (LEFT_BY_THROW, wrongly) |
| the journal, at the steps of a `dealloc` that runs while an object is taken out of a container | showed the container as it was before |
| with ARC: `@synchronized (x) { x = nil; }` | the object went at once; it is kept to the end of the block |

**New.** NSCalendarDate with its formats, its arithmetic and `years:months:days:hours:minutes:seconds:sinceDate:`, and in archives; `descriptionWithCalendarFormat:timeZone:locale:` and `dateWithCalendarFormat:timeZone:` of NSDate. A month added to the 31st: the note MONTH_END says that it runs over into the next month here, as with GNUstep, and that a Mac was not checked. Names of days and months are English.

**Recordings.** Of 130 recordings of v0.26, 116 play back. The other 14 are of programs in which objects are let go at another step now, or whose journal had it wrong; they have to be made again.

### Changed in v0.26: older programs, with retain and release

Twenty-one whole programs were written as a customer would have them, most of them in the style from before ARC and four of them projects of several files: an address book, a calculator, a web client, a spreadsheet, a Lisp, a chess board, a small window system, a template engine, a bank simulation and others. Each was compiled with clang and run against GNUstep's own library, and its output compared. Twelve of them showed something missing or wrong here. One, `day26_e5`, could not be compiled whole there, and its output was read by hand. All are kept as tests (`tests/apple/day26_*`, `tests/every/v26_ops.m`, `tests/projects`).

**Wrong in v0.25 and before**

| What | It was |
|---|---|
| a class with an `allocWithZone:` of its own (the singleton of Apple's old documentation, a class cluster) | `alloc` did not ask it: a second object was made |
| without ARC: what a block had captured | let go only when the pool ended, though the last copy of the block was gone; now when the last copy goes |
| without ARC: a block or a copy given to the library (completion blocks, operations, threads, observers, `copyItems:`, undo) | kept once too often: never freed, and LEAK told of the program |
| without ARC: LEAK | told of objects that a global still reaches through instance variables |
| `longjmp` past objects in an autorelease pool | the pool forgot them |
| `(void *)"text"` given to `memcpy`, `memcmp`, `write`, `dataWithBytesNoCopy:` | refused |
| `setValue:forKey:` with a setter made by `class_addMethod` | was given the NSNumber itself, not its number |
| two or more associated objects on one object | were let go in the order of their addresses here, so two runs, or a run and its replay, could differ; now in the order they came |
| a block given to `dispatch_group_notify` that reads what was set before | DATA_RACE, wrongly |
| `strncpy(a, b, sizeof a - 1)` into zeroed memory | NO_ROOM_FOR_ZERO, wrongly |

**New** (`OcOld.cls`): NSArchiver and NSUnarchiver, and coding without keys for all coders (`encodeObject:`, `encodeValueOfObjCType:at:`, `encodeValuesOfObjCTypes:`, arrays, bytes, conditional objects, `versionForClassName:`); NSInvocationOperation; `Block_copy` and `Block_release`; `NSAllocateObject`, `NSCopyObject`, `NSDeallocateObject`; `objc_msgSendSuper`; 29 methods that the headers call deprecated (`removeFileAtPath:handler:`, `directoryContentsAtPath:`, `initWithContentsOfFile:`, `getCString:` and others). The priority of an operation is followed now: of the operations of a queue that could start, the highest starts first.

**New notes.** BOOL_TYPE: `strcmp(n.objCType, @encode(BOOL))` is never 0 on a Mac with an Apple chip. UNKNOWN_KEY: NSString, NSNumber, NSArray, NSDate, NSNull, NSError or NSException is asked for a key that is not known here; it now throws NSUnknownKeyException, as a Mac does with a key that nobody knows, instead of being refused.

**Limits of it.** The bytes of an NSArchiver archive are made up, as those of the keyed one are: a file of a real Mac cannot be read. A value must be read as the type it was written as; whether a Mac would turn an `int` into a `char` there was not checked. NSConnection is not here. Recordings of v0.25 play back: 89 tried, 89 the same.

### Changed in v0.25: the clock (Tom Dyer's design)

By default nothing changes: the time is made up, begins at the same moment in every run (24 December 2026, 12:00 UTC) and moves only while the program waits. Now the host can ask for something else before the run:

    e = .OcEngine~new; e~clockStart = 1798536600        /* made up, but it begins there: seconds since 1970, UTC */
    e = .OcEngine~new; e~clock = .OcHostClock~new       /* the real clock, OcClock.cls */
    rexx bin/objc.rex prog.m clock=2026-12-29T09:30:00  /* or clock=real, or clock=SECONDS */

The interpreter still has no clock of its own. `e~clock` takes any object with `now` (seconds since 1970) and `wait(seconds)`; `OcClock.cls` is the one for a real machine, and is not in the text for a µMI. With it a program that sleeps really sleeps, and threads that sleep at the same time do so together. The note CLOCK is told only where the time is made up.

**Playing back.** The start alone is not enough to repeat a run with the real clock, for the time between two looks at the clock is different each time. So the recording has two lines more: `CLOCK start`, and at its end `READINGS n n ..`, how many billionths of a second had passed at each look. `confirm`, `prepare`, faults and stops use them by themselves, need no clock, and do not wait. A request for a µMI takes the same two lines (`q~clockStart`, `q~clockReadings`), so a run that was made here with the real clock can be repeated there. A debugger session takes a start or readings, not a real clock, since it runs a program many times. If a program that was changed looks at the clock more often than the recorded one: note CLOCK_READINGS, and from there the time is made up. Recordings made without any of this are as they were; v0.24 cannot read those that have the new lines.

A real clock moves the limits: only the number of steps ends a program, so `sleep(86400)` takes a day. The local time zone stays that of the interpreter.

**Wrong in v0.24 and before, found on the way**

| What | It was |
|---|---|
| `dispatch_semaphore_wait`, `dispatch_group_wait`, `waitUntilDate:`, `pthread_cond_timedwait` whose time runs out | gave the right answer, but no time had passed |
| `sleep`, then `elapsed >= 0.3` | could be false: the made-up clock stopped a little early. It now comes back a millionth of a second late for each wait, as a real one does |
| `lockBeforeDate:` on a lock that another thread holds | refused, or did not wait |
| `systemUptime` | stood still |
| `time()` before 1970 | was a second late |

New: `lockWhenCondition:beforeDate:` and `lockBeforeDate:` of NSConditionLock.

### Changed in v0.24: threads that wait for one another, and C's library

Nineteen whole programs were written the way customers write them, from 30 to 130 lines each: a stock list, a stack machine, an XML tree, an AVL tree with retain and release, a task scheduler, a JSON mapper that works through the runtime, a small language, a CSV report, a file of packed records, an event bus with undo, a Huffman coder, a bank, puzzles, a cache with a proxy, a log service with a worker thread, `wc` with its options, a calendar, an HTTP router with templates, shapes that are archived. Each ran compiled with clang and gnustep-base where that has what it needs, and here. Nine of the nineteen were refused or wrong at first, for reasons that no test of a single feature here had shown.

**Threads.** Until now a block that waited was run on top of whoever waited for it. When it waited for something that only the one below could do, the program was refused as DEADLOCK: two threads that take turns, a buffer with a limit between a producer and a consumer, a barrier. Now work runs in activities of ooRexx of its own, of which one is awake at a time (`OcCrew.cls`). Who goes on is decided by the program alone, so a run is the same every time and can be recorded and played back. DEADLOCK now means that nobody is left who could go on. When main returns while others still wait: note THREAD_LEFT.

`dispatch_once` and `+initialize` hold back a second thread until the first is through, as on a Mac; before, it went on with what was half made. `[NSThread exit]` and `pthread_exit` end a thread, and NSThreadWillExitNotification is told.

A µMI has three activities beside the first and falls over at the fourth. There a program with more threads waiting at once ends as THREADS_ROOM.

**Wrong in v0.23 and before**

| What | It was |
|---|---|
| with manual retain and release: an object that comes out of an archive through its own `initWithCoder:` | was never freed; its `dealloc` did not run, and a false LEAK was told |
| `dispatch_async_f` and `dispatch_group_async_f` with an object as the context (`__bridge_retained`), since v0.22 | was let go once too often: OVER_RELEASE for a right program |
| `#line 100 "file.y"` | the file was ignored, and `__LINE__` inside a macro kept the old number |
| `@property NSArray<Tag> *tags`, where Tag is a protocol and a class: the way JSON mappers name the class of the items | the type in the property's attributes lost `<Tag>` |
| `[a valueForKeyPath:@"@sum.amount"]` over decimal numbers | `50.00` for `50` |
| `strtol(s, 0, 10)`: 0 written for NULL | refused as NULL_POINTER in some functions of C |
| `[NSTimeZone timeZoneWithName:..]` | a note CLOCK, though the program did not ask for the time |

**Refused before, though ordinary:** `@(buffer)` for an array of characters; `#pragma pack`; an object associated with a class; a method of one's own called `drain`, which made the interpreter take the program for one with manual counts; `os_unfair_lock`; `@(range)` and the other structs that can be boxed.

**New**
- C's library beside Foundation, `OcClib.cls`, some 165 functions: the calendar of `time.h` (`localtime_r`, `gmtime_r`, `mktime`, `strftime` and the rest), `errno` with Apple's numbers and words, `open`, `read`, `write`, `lseek`, `stat`, `mkdir`, `unlink`, `access`, `getline`, `basename`, `getopt` and `getopt_long`, `setenv`, `signal` with `raise`, `erf`, `tgamma`, `nextafter`, `strnstr`, `memmem`. Files, environment and signals exist only inside the run.
- `pthread.h`: threads, mutexes of the three kinds, conditions, read-write locks, keys, `pthread_once`. A mutex that nobody initialized: note PTHREAD.
- Core Foundation: 53 more functions, 152 now, among them sorting and applying with functions, changing strings, errors, character sets.
- The runtime: `property_copyAttributeValue`, `property_copyAttributeList`, types of a method's arguments, `class_addProtocol`. Foundation's functions for rectangles, points from text, zones (there is one).
- Refusals and notes: SIGNAL, NO_CLASS, THREADS_ROOM, THREAD_EXIT; THREAD_LEFT, PTHREAD, STRFTIME, MALLOC_ROOM, TIMEBASE, USER, SYSTEM_VERSION, CHARACTERS_PTR.

**Not here:** `pthread_cancel`, `popen`, sockets, `qsort_r`. For Core Foundation there is no compiled judge here: its answers were checked against the documentation.

### Changed in v0.23: nil, and arguments of the wrong class

Every method of the library that takes an argument, 1,454 of them, was sent nil and zero. Those that GNUstep has too were also sent, where it fits, a number out of range, a string, a number and an array: 4,195 calls, compiled with clang and gnustep-base as well, and the answers laid side by side. Where GNUstep is known to do other than a Mac, the interpreter follows the Mac.

**Wrong without a word in v0.22 and before**

| What | It was |
|---|---|
| an argument of another class than the header names: `[s componentsSeparatedByCharactersInSet:@","]`, `[NSData dataWithContentsOfURL:@"http://.."]`, NSNull where a string is wanted | often worked. A Mac throws NSInvalidArgumentException, "unrecognized selector"; so it is here now, with the note WRONG_CLASS |
| `[NSMutableCharacterSet alphanumericCharacterSet]` and the other class methods; `[NSMutableString stringWithCString:encoding:]`, `[NSMutableString stringWithContentsOfFile:encoding:error:]`, `[NSMutableData dataWithContentsOfFile:]` | what came was not mutable, and changing it was refused |
| `numberWithLongLong:` and `initWithLongLong:` of NSDecimalNumber | refused as TYPE for any number |
| `@YES == @YES` | NO; there is one object for YES and one for NO |
| **only v0.22:** two NSNumbers compared with `==`; an object compared with a number | the note NUMBER_IDENTITY and the refusal TYPE were lost |

**nil.** 206 methods ended in INTERNAL when given nil. Now: what a Mac is known to do is done (`objectsAtIndexes:` throws, `objectForKey:` of NSUserDefaults answers nil, `setByAddingObjectsFromArray:` adds nothing). For the rest Apple's header does not allow nil, and the refusal NIL_ARGUMENT names the method and the argument. WRONG_ARGUMENT is the same for an object with which nothing can be done.

The names of the exceptions are what a program can rely on. The words of their reasons are like Apple's, not the same.

**The recording of a run**, which the Bench asks for, ended in INTERNAL when a variable held an NSNumber between `alloc` and `init`. The new programs showed it in the µMI; `tests/journal.rex` had not, for it compared two runs that failed alike. It counts that as wrong now.

**The tests themselves.** 78 of 118 notes and 21 of 66 refusals had no test that expected them; that is how NUMBER_IDENTITY could be lost. Each has one now, except the ends of the interpreter itself, like MEMORY; and `tests/horrors.rex` fails when a code has none. 1,648 of the calls, on which both agree to the byte, are kept as programs (`tests/every/args_*`).

### Changed in v0.22: ordinary programs, and notes that are true

Two false notes had turned up in three versions, so every note of the kept programs was read, and some twenty programs were written the way people write them: a loader with a delegate, a cache, a parser, a small bank. None of what follows was found by the tests there were.

**Wrong without a word in v0.21 and before**

| What | It was |
|---|---|
| an NSOperation of its own with its own `start` (the usual way for work that ends later) | refused as DEADLOCK, though the program is right |
| a class of one's own under NSThread, with its own `main` | refused as UNSUPPORTED |
| `copy` of an empty NSCountedSet; `[[NSIndexPath alloc] init]`; `row`, `item` and `section` of an NSIndexPath | refused as INTERNAL |
| `copy` under ARC of an NSOrderedSet, NSSortDescriptor, NSMeasurement, and `copyWithZone:` of an NSDecimalNumber | the object was kept for ever: LEAK was said, and what an ordered set holds was never freed |
| copying or moving a folder with files in it | failed with error 260 |
| `createDirectoryAtPath:` where a file stands, with intermediate folders | made the folder, and the file was gone; now NO and 516 |
| error codes of NSFileManager | removing or moving what is not there: 4, was 260. Listing a file, reading a folder: 256, was 0 and 260. Writing over a folder: 512, was 4 |
| `[NSRunLoop mainRunLoop] == [NSRunLoop currentRunLoop]` | NO on the main thread |
| `#x` of a macro given `__LINE__` through another macro | the text `__LINE__`, not the number |
| `NSAssert` in a C function | accepted; no compiler does, for it names `self` and `_cmd` |

**Notes that were false, or said nothing of use**

| Note | No longer said |
|---|---|
| DATA_RACE | of a variable used before `dispatch_resume`, `dispatch_activate` or `suspended = NO` and in a block that waited for it |
| NO_ORDER | where the items are sorted at once, or only added up |
| ASSIGNED_IN_TEST | of `if (self = [super init])` and `while (x = [e nextObject])`: clang does not warn either |
| STRING_IDENTITY | of `if (_t != t)` before `_t` is set, of `if (_t == t) return;`, and of `a == b || [a isEqual: b]` |
| SLEEP_IS_NOT_WAITING | where nothing ran during the sleep, in a loop that asks again, and of a thread or a block that sleeps itself |
| ARCHIVE_BYTES | until the program looks at the bytes, their number, or compares two archives |
| NIL_MESSAGE | of `copy`, `retain`, `release` and of questions like `respondsToSelector:` sent to nil |
| LEFT_BY_THROW | of an empty array or dictionary: there is one of each, and it stays |
| TIME_ZONE | of a date read with its zone in the text |

CLOCK said that the time moves only with `dispatch_after`. It moves while the program waits.

LEFT_BY_THROW was checked against clang and libobjc2: in twelve ways to throw past an object, the same objects stay behind.

**New**
- Core Foundation, as far as programs for Foundation use it, in `OcCore.cls`: strings, arrays, dictionaries, sets, numbers, data, dates, UUIDs, URLs, `CFShow`, `CFGetTypeID`, `CFAutorelease`, 99 functions. What `Create` or `Copy` in a name gives belongs to the program until `CFRelease`: LEAK, USE_AFTER_FREE and OVER_RELEASE tell. A CFRef is no longer kept by ARC. A collection with NULL for its call-backs is refused.
- `CFRunLoopRun`, `Stop`, `RunInMode`, `PerformBlock`, `AddTimer`; `performBlock:` of NSRunLoop. CFRunLoopRun with nothing left to run: NOTHING_LEFT.
- An operation that overrides `isReady`; one that never says `isFinished`: DEADLOCK, with the reason. One that says it with the key `finished`: note OPERATION_KEY.
- NOT_FILLED (refused): an object made without the init that gives it what it is about, like `[[NSNumber alloc] init]`, is used. It was INTERNAL.
- `@interface NSArray<T> (More)`; `NS_DURING`, `NS_HANDLER`, `NS_ENDHANDLER`.
- Note MAY_BE_NULL for `CFStringGetCStringPtr`.

Core Foundation, the codes of NSFileManager and CFRunLoop follow Apple's documentation and what is known of a Mac; there was no Mac to ask, and GNUstep has neither.

### Changed in v0.21: the rest of GCD, NSDecimal, what a block does not keep

**Wrong without a word in v0.20 and before**

| What | It was |
|---|---|
| a block that uses a `__unsafe_unretained` variable under ARC | kept the object: it was never freed, and RETAIN_CYCLE was said of a program that has none |

**New**, in `OcGcd.cls`; the judge is libdispatch, built from source:
- Dispatch sources: timers (interval, one shot, set again, suspended, the number of beats missed) and DISPATCH_SOURCE_TYPE_DATA_ADD, _OR and _REPLACE; event, cancel and registration handlers. Sources for signals, files and processes are refused: no system here sends such events.
- Queues that go through others (`dispatch_set_target_queue`), inactive ones, classes of service (kept, not followed), marks (`dispatch_queue_set_specific`), contexts and finalizers, `dispatch_assert_queue`.
- `dispatch_block_create`, cancel, wait and notify; `dispatch_async_and_wait`; all functions that take a C function in place of a block; `dispatch_data`.
- NSDecimal and its C functions, `decimalValue`, `decimalNumberWithDecimal:`, `scanDecimal:`.

**Told now**

| Code | When |
|---|---|
| FREED_SUSPENDED | a source or a queue is let go while it is suspended; a new source is suspended. The program would crash |
| SOURCE_GONE (note) | a timer source is let go while it runs: its handler comes no more. The usual cause is a source in a local variable |
| ASSERT | dispatch_assert_queue does not hold |
| DEADLOCK | dispatch_sync to a queue that goes through the queue one is on |

**Known:** a division of NSDecimals gives 38 digits; GNUstep cuts it earlier. How a NaN compares with a number is not documented by Apple, and GNUstep has it the other way round.

### Changed in v0.20: archives, property lists, protocols, user defaults

GNUstep's own tests were read one failing check at a time. Where Apple does as they say, the interpreter was changed; where they ask for GNUstep's own ways, not. New file: `OcKeep.cls`.

**Wrong without a word in v0.19 and before**

| What | It was |
|---|---|
| `conformsToProtocol:` of Foundation's classes | NO for nearly all of them: an NSString did not adopt NSCopying. Now as Apple's headers have it, 58 classes and 7 protocols compared; where GNUstep has less, Apple was followed |
| `setInteger:forKey:`, `setBool:forKey:` and the like of NSUserDefaults | who observed the key was not told; writing the same value again was told |
| `setValue:forKey:` of NSUserDefaults | an exception |
| `decodeObjectOfClass:forKey:` without secure coding | looked at the class; Foundation does not |
| `unarchivedObjectOfClass:` and its like | only the outermost object was checked, not what is in an array or a dictionary, nor whether a class supports secure coding |
| a class that does not support secure coding, inside another object | was archived with requiringSecureCoding:YES |
| whole numbers in JSON beyond 2^63 | taken for signed 64-bit ones; now unsigned up to 2^64, then a double with the note JSON_NUMBER. Numbers no double can hold and halves of a character are errors, as are more than 512 lists in each other |
| `insertObjects:atIndexes:` of NSMutableOrderedSet | objects that were there already shifted the others wrongly (the right order was measured on macOS by GNUstep's authors) |
| `&#65;` and CDATA in a property list | left as they stood |
| the path of `mailto:a@b.c` | the empty text; it is nil |
| a cancelled NSOperation that depends on another | could not be started |
| `stringForObjectValue:` of NSDateFormatter | an exception |
| equal NSSortDescriptors, NSMapTables, NSHashTables | not equal |

**New**
- Archives with 25 more kinds of objects in them: NSURL, NSUUID, NSError, NSAttributedString, NSOrderedSet, NSCountedSet, NSIndexSet, NSSortDescriptor, dates and calendars, formatters, units and others. `setClassName:forClass:`, `setClass:forClassName:`, `encodeConditionalObject:`, bytes, the decoding failure policy.
- Property lists: dates; the binary form, written byte for byte as Python's plistlib does and read back; the old form with braces and `.strings` files, read only.
- `currentQueue` inside an operation, suspended queues, `dispatch_suspend` and `dispatch_resume`, `setFireDate:` of a running timer, timers with an NSInvocation.

**Known:** the bytes of an archive are still made up (ARCHIVE_BYTES), so an archive written by a real Mac cannot be read. A plist read in the old form knows no characters of NeXT's encoding beyond ASCII.

### Changed in v0.19: options that did nothing

A tool now lists the native methods that never look at one of their arguments; each was then tried with all its options against GNUstep and ICU, or read up in Apple's headers.

**Wrong without a word in v0.18 and before**

| What | It was |
|---|---|
| search, compare and replace with letters outside ASCII | `ä` as one character was not equal to `a` with an accent behind it; NSDiacriticInsensitiveSearch and NSWidthInsensitiveSearch were not looked at |
| replacing with NSAnchoredSearch or NSBackwardsSearch | every place was replaced |
| NSForcedOrderingSearch | different texts could come out the same |
| the options of NSRegularExpression's matching methods | not looked at: NSMatchingAnchored, transparent bounds, bounds that are no anchors, the last call of NSMatchingReportCompletion |
| `$`, `^`, `.` and `\b` in a pattern | CR LF, FF and VT were no line ends for `^` and `$`; `\b` looked past the range that was searched |
| enumerateSubstringsInRange: | the enclosing range was the range itself, by paragraphs gave characters, SubstringNotRequired was not looked at |
| NSWrapCalendarComponents | not looked at: 28 November and five days, wrapped, is 3 November; it was 3 December |
| run loop modes | every timer ran in every mode; `performSelector:..inModes:` and streams too |
| `while (limit.timeIntervalSinceNow > 0) [loop runMode:.. beforeDate:limit]` | could go round for ever, because the clock stopped less than a billionth of a second before the limit |
| the note DATA_RACE | said of what a timer writes and the same thread reads after the run loop |
| two variables of one name in one block, or one with the name of a parameter | accepted; a compiler refuses it, and so does this now: DUPLICATE |
| a block observer with a queue | ran where the notification was posted |
| going backwards with a test that stops: indexesOfObjectsWithOptions: and its like | went forwards |
| NSDataWritingWithoutOverwriting, NSJSONWritingWithoutEscapingSlashes, JSON fragments, NSJSONReadingMutableLeaves, `componentsWithURL:resolvingAgainstBaseURL:NO` | not looked at |

**New:** the pattern options for comments and blanks and for Unix line ends; sentences (a guess, note SENTENCES); composed and decomposed forms for the letters that Unicode takes apart up to U+2FFF, and Hangul. **Refused now instead of not looked at:** capitals by Turkish, Azeri or Lithuanian rules, NSJSONReadingJSON5Allowed, phonetic names. The attributes given for a new file get the note FILE_ATTRIBUTES.

**Checked:** ten patterns with seven sets of options, seven ways of matching, four texts and two ranges: 3,920 results, all as ICU gives them.

**Known:** U+0085, U+2028 and U+2029 are no line ends in a pattern. NSMatchingReportProgress never reports; ICU reports only on long searches.

### Changed in v0.18: encodings and formats

Four more ordinary programs, written before trying them, showed two things that were wrong all through: what an encoding is, and some of the forms of a number.

**Wrong without a word in v0.17 and before**

| What | It was |
|---|---|
| `initWithData:encoding:`, `initWithBytes:length:encoding:`, `initWithCString:encoding:`, `stringWithCString:encoding:`, `cStringUsingEncoding:`, reading and writing files with an encoding | the encoding was not looked at: everything was UTF-8 |
| bytes that are no UTF-8, given to `initWithData:encoding:` or `initWithUTF8String:`, or read from a file | taken as they were; the answer is nil, for a file with error 261 |
| `%#010x`, `%#.4x` | `0000000xff`, `0xff`; it is `0x000000ff`, `0x00ff` |
| `%.0d` and its like with 0 | `0`; C prints nothing |
| `%#.0f`, `%#.0e` | without the point that `#` asks for |
| stringByFoldingWithOptions: without accents, and orders that go without them | a character beyond FFFF, such as an emoji, was broken |
| the superclass of NSKeyedArchiver and NSKeyedUnarchiver | NSObject; it is NSCoder |
| the note LEAK | said of the symbol of a unit such as `NSUnitLength.miles`, which is there for good |

**New:** ASCII, UTF-8, UTF-16 and UTF-32 in both orders, ISO Latin 1 and 2, Windows 1250 to 1254 and Mac OS Roman, for texts, data and files; tables made from Python's codecs. Other encodings are refused by name. `%a` and `%A`. Note: NO_BYTE_ORDER_MARK.

**Checked:** 2,028 forms of `%d %x %X %o %u %f %e %g %G %a %s` with flags, width and precision, against what clang's program prints: all the same, but for the smallest doubles in `%a`, which a Mac writes otherwise than Linux and which are not among them. `%c` and `%s` with the flag `0` are left out: C does not define them.

`tests/apple_api.rex` now also compares superclasses.

### Changed in v0.17: twelve ordinary programs

Twelve programs of the kind a customer has (a stock list, a small language, a cache with a limit, a model that is saved, C structs and tables, a week plan, an archive in bytes, forwarding and invocations, a tree counted by hand, an XML reader, sorting and sets, a machine with timers and files) were written before trying them. Eight were right at the first go. The other four, and what turned up while one note was looked into, led to this:

**Wrong without a word in v0.16 and before**

| What | It was |
|---|---|
| ARC, a statement broken off by an exception | what it held for a moment was freed; clang never frees it, so its `dealloc` does not run |
| `@throw` of an object just made, under ARC | freed when `@catch` was done; it goes to the pool |
| an exception that goes out of an `@autoreleasepool` | the pool was emptied at once; its objects wait for the pool round it, with ARC and without |
| an atomic property read without ARC | the object was not retained and given to the pool: a retain count one too low, and freed too early when the owner went |
| `removeObjectForKey:` of NSUserDefaults after `registerDefaults:` | the registered value was gone too |
| copy and mutableCopy of an NSCountedSet | a plain set without the counts |
| the note LEAK | said of a key of a dictionary that an exception left behind; the note LEFT_BY_THROW covers it |

**Refused before, though ordinary:** copies of formatters, locales, character sets, map tables and others (22 classes); a sort descriptor without a key; NSDateComponentsFormatter, new in this version with the output of Apple's own examples. Notes: SPAN_UNITS, SPAN_ROUNDED, SPAN_NAME where Apple's pages leave something open. Fractions and collapsesLargestUnit are refused for the same reason.

**Autobuild:** versions 0.11 to 0.16 fail there. Every test of the interpreter passed, but `run_tests.sh` ends with a checker for Rexx pitfalls, which took one line of `OcMore.cls` for a mistake. The line is written another way now, and each package is run as autobuild runs it before it is given out.

### From v0.16: libraries that the host adds

Tom Dyer's decision of 26 December 2026: libraries are connectors, chosen one by one and shared by the C, C++ and Objective-C interpreters. The connector core is `connectors/RexxmasConnector.cls`, version 0.1, code by Luna / ChatGPT, copied unchanged from its submission (SHA-256 b1aa0c62fe3316bcc42b60939e1ba559e77a4e7e398ca4c2e5b92b31dc2981e5). The adapter for Objective-C is `OcShare.cls`, the contract for CommonCrypto is `connectors/CommonCrypto.cls`, both by Claude (Opus 5.6). Put `connectors` in REXX_PATH.

    e = .OcEngine~new
    e~addLibrary(.LibraryConnector~new(commonCryptoContract(), .CommonDigestModel~new))
    r = e~run(source)                 /* #import <CommonCrypto/CommonDigest.h> .. CC_SHA256(d.bytes, (CC_LONG)d.length, h) */
    do t over r["library"]; v = .ConnectorCodec~decode(t); say v["function"] v["site"]["line"] v["status"]; end

    ::requires "OcEngine.cls"
    ::requires "CommonCrypto.cls"

| Question | Answer |
|---|---|
| Who answers a call? | a function of the program's own, then a dummy, then the library, then what the interpreter has itself. A library may take over a function such as `strlen` |
| Which connectors are there? | `connectors/CommonCrypto.cls`, and the OpenSSL connector of the C++ chat (package oorexx_rexxmas_connector_openssl v0.1, code by Claude, Fable 5.2): `e~addLibrary(.OpenSslConnector~modelled)`, then `#import <openssl/sha.h>`. With `.CommonDigestFrom~new(.OpenSslModelledProvider~new)` it answers CC_MD5, CC_SHA256 and CC_SHA512 as well |
| What may a contract hold? | whole numbers of 8, 16, 32 and 64 bits, bytes in, a C text in, bytes out, numbers out, an argument given back, nothing given back |
| What is looked at before the library is asked? | the number of arguments; bytes in: bounds, freed or not, every byte set; places to write: room for all that may come, not const, a number of the right size |
| What is written down? | each call, with line, step, inputs, outputs, their SHA-256, who answered, and a number for each place written |
| Going back | `rec~at(n)` asks no library. `rec~confirm(e)` plays the calls written down, if `e` has a connector with the same contract; it is .false if the program calls anything else |
| What does the program see when it is refused? | outcome REFUSE, code LIBRARY and the words of the connector; or the usual code, such as OUT_OF_BOUNDS |

Not there: handles, NULL as a value with a meaning, floating point, structs, callbacks, errno (core v0.1 has none of them); objects never cross, the program hands over `d.bytes`. No library outside ooRexx is called yet: `.CommonDigestModel` does CC_SHA256 with the SHA-256 of the core, and `.CommonDigestFrom` passes three of the six to a provider for OpenSSL. SHA-1, SHA-224 and SHA-384 are in the contract, but nobody provides them yet. The guest ABI in an event is a directory now (name, byteOrder, intBits, longBits, pointerBits), as in the C++ adapter; a call recorded with v0.16 cannot be played here. In a µMI no library can be added yet. A recording holds what crossed in plain: keep secrets out of it, or keep it as you keep them. A call costs about 28 milliseconds here.

A recording with library calls has lines that begin with LIBRARY, which v0.15 refuses to read. Without them it is as before.

### Changed in v0.15: width

Muse's list v0.16.0 brings whole programs. One of them, six lines long, printed a date with NSLog, and got an address. That fault was as old as v0.11 at least. So this version did not wait for the next one to turn up: every class was asked what it says of itself, and all names in the headers of gnustep-base were looked up here.

| Looked up | v0.14 | v0.15 |
|---|---|---|
| methods in the headers of gnustep-base, of the classes that are here | 1,634 here, 1,053 not | 2,021 here, 666 not |
| numbers behind the names in its enums, 993 | 365 here | 788 here |

Of the methods that are not here many are old or belong to protocols that the program itself writes. The rest is refused by name, as before.

**New:** about 300 methods of classes that were here already, in `OcWide.cls`. Among them NSNumberFormatter with all its settings (formats like `#,##0.00;(#,##0.00)`, rounding, padding, significant digits, currencies, numbers in words, 1st 2nd 3rd); lines and paragraphs of a text; NSISO8601DateFormatter with its options; files by URL; index sets with blocks and ranges; `[NSDate now]`; `uuid_t`.

**Wrong without a word in v0.14 and before**

| What | It was |
|---|---|
| a pointer from `[NSData bytes]` after the data was freed | could still be read; it is refused now, USE_AFTER_FREE |
| a pointer from `mutableBytes` after the data got another length | what was written through it was lost; it is refused now, DANGLING. What `setLength:` leaves of a shortened data stays good |
| `bytes` of an NSMutableData | a copy: later changes did not show through the pointer |
| an NSDate in `%@`, alone or in an array | `<NSDate: 0x600000000020>`, with a note ADDRESS; it is `2026-12-26 16:00:00 +0000` |
| what NSNotification, NSSortDescriptor, NSRegularExpression, NSTextCheckingResult, NSURLComponents and NSCountedSet say of themselves | the address only |
| enumerateLinesUsingBlock: and a text with `\r\n` | the `\r` stayed at the end of each line |
| numberFromString: with text behind the number, a missing `$` or a missing `%` | not always nil |
| NSPropertyListWriteInvalidError | 3851; it is 3852 |

**Refused or broken before, though ordinary:** `NS_RETURNS_INNER_POINTER` meant nothing, so ARC freed an object while a pointer into it was in use (clang keeps the object until the pool ends); `[aSet isEqual:nil]` stopped the interpreter; `dataWithBytes:length:` with memory from malloc that has no type yet.

New note: DESCRIPTION_SHORT (a class that tells more of itself on a Mac than here).

The changes of v0.4 to v0.14 are in the READMEs of those versions. Those of v0.11 to v0.14 each list what was wrong without a word before them.

### In a µMI: one text in, one text out

`umi/objc_run.rex` is the whole interpreter as one source text of 2,005 KB, without the comments, made by `rexx tools/one_text.rex`. It uses no file, command, clock or hash; a request may say when the time begins. As a program it takes a request as its argument and answers the recording; as a package it has the routine `ocRun(request [, job, step])`.

    q = .OcRequest~new(source)
    q~calls = .true
    q~fault("ANSWER", "-[NSDictionary objectForKey:]", 2, "nil")
    recording = .OcRecording~read(ocRun(q~string))

The answer is the text of `rec~text`: a frozen recording without the last line, for the parent to hash. `OcRun.cls` describes the request. A text that is not a request is answered with `OBJC_NOT_RUN/1` and a WHY.

`q~input = text` gives standard input: a line INPUT in the request, coded as SOURCE is. The recording holds it as a line INPUT after SOURCE, only when there is some, so `confirm` runs with the same input. v0.5 reads recordings of v0.6 without input, and refuses those with input: read them with the `OcRecord.cls` of v0.6.

**64 MiB is enough for most programs since v0.31.** Of 747 programs five do not come to their end in it for want of room (`v18_fmt`, `day26_b3`, `v34_bitmap` and the projects `game` and `vm`); with 1,023 MiB all do. In 64 MiB, or sizes between, the guest (dev37) can end with a segmentation fault instead: `v34_bitmap` did with v0.34 at 64 MiB, `v18_fmt` at 96 MiB, `day26_b1` with v0.39 at 64 MiB. The emulator of dev39 ends so with `day24_avl` at its own 64 MiB, which dev37 runs; told to its makers in REQ-00017623 and REQ-00017625. Room is no reason to leave something out of the interpreter (Tom Dyer, 26 December 2026: up to 1 GiB).

**From v0.8 on, hand the interpreter over as a resource, not as the job.** The job is `umi/objc_load.rex`, two lines; `umi/objc_run.rex` goes with it as a read-only resource (kind 1) under that name. As the job itself the text still starts, but the guest then keeps a second, translated copy of it, and with v0.8 11 of 276 small programs ended with "System resources exhausted" in 64 MiB. As a resource all of them run.

The recording is written while the program runs and nothing else is kept. BYTES 6,000,000 holds if nothing is said; it is reached after 43,214 steps of a small loop and ends the run properly with RECORDING_FULL. Speed in the native µMI: about 1,000 steps a second. Its stacks hold 60 to 170 calls inside each other, by what is between them (see v0.10); more ends the run properly with STACK_DEPTH, where a machine would go on.

### Each call that may fail, in its turn

With `CALLS 1`, or `keepCalls`, each call that may fail makes an event of kind CALL: its name, its number among the calls of that name, and what it answers when it fails. Run again with `ANSWER name number answer` as a fault (`ALLOC number` where the name is `alloc`), once for each. Listed are alloc, the lookups of Foundation that may answer nil, `tryLock`, the two dispatch waits, and the author's own methods whose last part is `error:`; those get an NSError of the domain InjectedFault as well. Any other call can be made to fail by name, but is not listed.

## What it tells you that a compiler does not

Refused, because the real program would crash or do anything at all: OVER_RELEASE, USE_AFTER_FREE, NIL_BLOCK, NULL_POINTER, DANGLING, OUT_OF_BOUNDS, UNINITIALIZED, UB_OVERFLOW, UB_SHIFT, UB_DIVISION (whole numbers), UB_CONVERSION, FORMAT (`%@` given an int), NO_NIL (a list without its nil), DEADLOCK (dispatch_sync to the queue one is on, an NSLock locked twice, a wait nobody can end), GROUP_LEFT_TWICE, NULL_CALL, CONST (a string literal written to). New: DOUBLE_FREE, BAD_FREE (free of what malloc did not give), USE_AFTER_FREE also for malloc and for a file that is closed, OUT_OF_BOUNDS for malloc, memcpy, strcpy, fgets and scanf, FORMAT for scanf (the `&` that is missing, `%f` for a double), UB_OVERLAP, VA_LIST (va_arg past the last argument, as when the nil is missing, or of another type). New in v0.8: ASSERT, ABORT, UNREACHABLE; DEADLOCK also for NSCondition, NSConditionLock and operations that wait for each other; UNLOCK_NOT_HELD for `[condition wait]` without the lock.

Noted, because it is legal, silent and seldom meant:

| Note | Meaning |
|---|---|
| RETAIN_CYCLE | objects that keep each other, with the path: `V (line 9) -_done-> NSBlock (line 10) -captured v-> V` |
| LEAK, LEFT_BY_THROW | never freed; the second because ARC does not clean up behind an exception |
| NIL_MESSAGE | a message to nil, which did nothing |
| WEAK_AT_ONCE | a new object given only to a weak variable |
| STRING_IDENTITY, NUMBER_IDENTITY | `==` on two objects |
| UNSIGNED_WRAP, SIGN_MIXED | `a.count - 1` on an empty array; `-1 < a.count` |
| FORMAT_WIDTH, BOOL_NARROWED | 64 bits printed with `%d`; BOOL made from 256 |
| NEAR_SELECTOR | `uppercasestring`, where `uppercaseString` exists |
| DATA_RACE | two blocks use one variable, a property with `+=`, or a mutable collection, and nothing puts the two in order; both lines are named |
| NEVER_RUN | a block handed to a queue had not run when main returned |
| OBSERVED_TO_THE_END, OBSERVER_LEFT, OBSERVER_GONE | key-value observers and notification observers nobody removed |
| SWIZZLED_FOUNDATION | a method of Foundation was exchanged, for the whole program |
| SLEEP_IS_NOT_WAITING | sleep used where a wait is meant |
| MEMORY_LEAK, FILE_OPEN | malloc without free; fopen without fclose |
| NO_WIDTH | `%s` in scanf without a width |
| VA_WIDTH | va_arg(ap, long) where an int was given |
| MALLOC_SIZE | malloc of no whole number of what it is used for |
| FILES | a file was asked for that the run did not make itself |
| TIME_ZONE | a date is shown and no time zone was set: GMT here |
| TIME_TWICE, TIME_SKIPPED | a time that the clocks show twice, or never |
| WEEK_YEAR, DAY_OF_YEAR | `YYYY` where `yyyy` is meant, `DD` where `dd` is |
| PATTERN | why a regular expression is nil |
| DIVISION_BY_ZERO, NOT_A_NUMBER | where an infinity or a NaN came into the sums |
| TIMER_LEFT | a timer nobody invalidated: the run loop keeps it and it keeps its target, whose dealloc cannot come |
| CACHE_FULL, WEAK_COUNT | an NSCache forgot something; the count of a table with weak entries |
| URL_CHARACTERS | an address with a blank in it: nil here, as before iOS 17 |
| BITS_CUT | a value too big for its bit field: 9 in 3 bits is 1 |
| METHOD_ORDER, ARCHIVE_BYTES | the order of class_copyMethodList, the bytes of an archive: here they are made up |
| SECURE_PLIST | a text, number, date or data inside a secure archive whose class was not among the allowed ones: Foundation lets it through with a warning |
| JSON_NUMBER | a whole number in JSON of more than 64 bits, read as a double |

and others: the full list is in `OcEngine.cls` and `OcFoundation.cls`, at `self~note`.

## What there is

Classes, categories, protocols, properties and their attributes, blocks, `__block`, `__weak`, ARC and manual counting, autorelease pools, exceptions with `@finally`, fast enumeration, literals and subscripts, `+load`, `+initialize`, forwardingTargetForSelector:, key-value coding for one key, structs, arrays, pointers, enums, macros, `#if` with its operators, class properties, pointers to functions, C strings and character arrays with their bounds, printf and NSLog. New in v0.6: unions, goto, typedef inside a function, functions and methods with `...`, `\u00e9`, library functions as pointers (`strcmp`), arrays written in place (`(int[]){1, 2}`). New in v0.7: bit fields with their sizes, `for .. in` over a class of the author's (NSFastEnumeration, or a subclass of NSEnumerator), valueForUndefinedKey: and its like, numbers seen as bytes (dataWithBytes:&n, getBytes:, memcpy between an int and a float), mutableBytes. New in v0.8: unions seen as their bytes, `#` and `##` and `__VA_ARGS__` in macros, `({ .. })`, `typeof`, `__auto_type`, `case 1 ... 5`, `[3] = 7` in an array, pointers to arrays, functions that answer blocks, bounded generics, `super.name`, `offsetof`, `__bridge_retained` and `__bridge_transfer`.

C's library: malloc and its family, memcpy, qsort, the usual text functions, strtol and strtod, scanf and sscanf, fgets, getchar, fopen and its family (files exist only inside the run), vprintf and its family, rand, exit, and the functions of maths, worked out exactly and then rounded. New in v0.8: the rest of math.h with its float forms, limits.h and float.h, bsearch, strtok_r, strsep, strcasecmp, strndup, strlcpy, asprintf, htonl and their like, CFRetain and CFRelease.

The runtime: method_exchangeImplementations, class_addMethod, IMPs, imp_implementationWithBlock, objc_msgSend, associated objects. New in v0.7: NSInvocation, NSMethodSignature and forwardInvocation:, NSProxy, resolveInstanceMethod:, methodForSelector:, `@encode`, lists of ivars, properties and methods, object_getIvar and object_setIvar, object_setClass, classes made while running (objc_allocateClassPair). Key-value observing, NSNotificationCenter.

GCD: serial and concurrent queues, async, sync, barriers, groups, semaphores, after, apply; NSOperationQueue with blocks, NSLock, NSRecursiveLock, @synchronized. One thread is awake at a time, and work begins when somebody waits, so the order is one of those the real program can have, the same every time. Races are found from who has seen whose work, whatever the order was.

Foundation: the usual methods of NSObject, NSString, NSNumber, NSArray, NSDictionary, NSSet (and the mutable ones), NSException, NSError, NSNull, NSEnumerator, NSCharacterSet, NSAutoreleasePool, NSData, NSValue, NSDate, NSSortDescriptor and NSPredicate. New in v0.6: predicates from text, key paths with `@sum` and the like, NSJSONSerialization, NSRegularExpression, NSScanner, NSDateFormatter, NSCalendar, NSDateComponents, NSTimeZone, NSNumberFormatter, NSDecimalNumber, NSFileManager, NSFileHandle, NSUserDefaults (for one run), NSUUID, NSProcessInfo, NSIndexSet, NSCountedSet, NSOrderedSet, NSBlockOperation, structs in key-value coding, rectangles. New in v0.7: NSCoding with NSKeyedArchiver and NSKeyedUnarchiver, base 64, sorting by a function. New in v0.8: every character of Unicode in an NSString, with composed characters, case, scanning and regular expressions; NSTimer and a run loop that keeps to its time, performSelector: later, on the main thread and in the background, NSThread, NSCondition, NSConditionLock, subclasses of NSOperation with cancel, dependencies and completion, NSCache, NSMapTable and NSHashTable with weak entries, NSURL, NSURLComponents, percent encoding, NSAttributedString, property lists as XML and as files, validateValue:forKey:error:, mutableArrayValueForKey:. The exact selectors are the constants at the top of `OcFoundation.cls`, `OcMore.cls`, `OcEveryNS.cls`, `OcMirror.cls`, `OcText.cls`, `OcLib.cls`, `OcOwn.cls`, `OcDate.cls`, `OcFlow.cls`, `OcRest.cls`, `OcMeasure.cls` and `OcWide.cls`, 3,199 with the functions. A selector of Foundation that is missing here is refused as NOT_HERE, not blamed on the program.

## What there is not

- No NSConnection or NSDateIntervalFormatter; no UIKit or AppKit. NSBundle is there and empty.
- Property lists: the old form is read, not written. NSDiscardableContent is not known to NSCache.
- An address with a blank gives nil, as before iOS 17.
- Formatters know en_US, en_GB and en_US_POSIX; other languages are refused. Not here: setLocalizedDateFormatFromTemplate:, relative dates (`today`), a lenient formatter, calendars other than the Gregorian and ISO 8601.
- Date and time styles are as on macOS 14, by documents and reports of others: a narrow space before AM and PM, `at` between a medium date and a time. I could not see a Mac write them.
- Zones: known from 1900 on; before that a date gets the offset the zone had at the start of 1900, with a note.
- stringFromMeters:, stringFromKilograms:, stringFromJoules: and stringFromMeasurement: without the option for the unit given choose metres or feet by the region of the machine. They are refused. stringFromValue:unit: is here. Also refused: the short styles, `yesterday` in words, months and years in words, names of persons in other than ASCII letters.
- A pointer from `UTF8String` is not tied to its string: used after the string and the pool are gone, it is still read, without a word.
- Numbers and currencies are written as in en_US and en_GB. Not here: names of currencies in the plural, formats with `E`, `@` or `*`, reading a number from words.
- Observing: an addObserver: that a class in the middle of a path writes itself is not asked. The order in which several observers hear of one change is that in which they were added; Apple documents none.
- Streams: no sockets, no subclasses of one's own. XML: UTF-8 only, no DOCTYPE with declarations in it, no prefix messages.
- NSProgress: no pausing, no kind; the cancellation handler runs at once. A key changed inside another change of the same key is told twice, with a note.
- Sizes from NSByteCountFormatter follow what the header says and results that people published from Macs (123.5 MB, 8.48 GB); at the edge between two units they can differ.
- Regular expressions: no `\h`, `\R`, `\X`, `\G`, `\N`, no `(?x)`, of `\p` only the plain classes, and those know ASCII letters only.
- Of C: no assembler, no vector types (`vector_size`), no complex numbers, no `__attribute__((mode))`, `alias` or `overloadable`, no `__builtin_setjmp`. `long double` is a double, as on Apple silicon. A function called through a pointer of the wrong signature is not noticed.
- Of Objective-C: no `(id)1`, a number as an object. No byte-swapped floats (NSSwappedFloat).
- The clock is made up unless the host gives one (v0.25). The call stack of an NSException is empty.
- Threads run one at a time; one hands over only when it waits. So a race shows as the note DATA_RACE, not as a wrong result.
- Half a character (one of the two units of an emoji) is refused as UNSUPPORTED. Letters and their case follow Unicode 15.1 for the first 65,536 characters; of those beyond, none has a capital here.
- Dictionaries and sets keep insertion order here; real ones do not, and a note says so.
- 2,000 calls deep at most, a million statements at most (`stepLimit`, `depthLimit`). With a shell stack of 8 MB (`ulimit -s 8192`, the usual) ooRexx itself stops an involved recursion sooner, at 700 to 1,300 calls, and not always at the same step: give `ulimit -s 65536` before the run where that matters.
- Descriptions follow Apple's layout, not GNUstep's one-line form.
- Release order inside collections and pools is GNUstep's. Apple documents none.
- Changing an object after putting it in a set or using it as a key is not detected.

## How it was checked

The witnesses are clang 18 with ARC, libobjc2, gnustep-base, Apple's open-source libdispatch and LLVM's ThreadSanitizer with its dispatch support, all built from source. It was not Apple's Foundation.

| Set | Result |
|---|---|
| 1,400 random programs with 16,800 regular expressions, against ICU | the last 500 differ only where GNUstep answers `(null)` |
| 179,100 random moments from 1900 to 2042 in all zones, against Python's zoneinfo | 3 differ, all in Gaza and Hebron from 2039 on |
| GCC's C tests, `gcc.c-torture/execute`, the 1,522 that clang takes | 1,340 right, 182 refused by name, none wrong. Refused are vector types, complex numbers, undefined behaviour and endless loops above all |
| GCC's Objective-C tests, the 147 that pass with clang and libobjc2 | 141 right, 6 not: 1 where Apple's runtime differs from GCC's, 1 that brings its own NSEnumerator, 4 for things not here |
| c-testsuite, 220 C programs | 214 right, 5 refused, 1 wrong: `_Generic` that tells `int *` from `const int *` (00219) |
| ChatGPT's 240 C cases | 218 as expected there. The others: another name for the same fault, or a note where ChatGPT's interpreter refuses |
| what clang 18 writes for a Mac: names, types, attributes, order and place, 21 new random programs (`tests/mac`) | 1,129 of 1,129 facts the same |
| Muse's list of Apple's API, v0.23.0 | 946 of 954 facts are here, and all 25 exceptions agree; 2 of 111 examples and 6 of 13 whole programs differ. Six expected results are wrong by GNUstep's own library, compiled with clang (REQ-00015941, REQ-00015943). The 23 classes that are not here are AppKit's and a few more |
| 701 programs kept with what they print | all the same. For 191 of them (`tests/apple`) GNUstep is not Apple or does not have it, and I went by Apple's documentation; 8 (`tests/mac`) follow clang for a Mac |
| what the library makes is let go, once (`tests/sweep.rex`) | 648 of 648 |
| programs that ask the web (`tests/web.rex`), each also from its recording without the server | 58 of 58 checks |
| programs that start others, pipes, machines (`tests/programs.rex`), each also from its recording without them | 93 of 93 checks; the output of seven of the ten programs is what clang and GNUstep give with the real ones |
| 28 programs of several files, and 13 that go wrong | 41 told right |
| 358 programs that go wrong, or look as if they did | 358 told right, on the right line |
| the text for a µMI and the classes, every program through both (`tests/one_text.rex`) | 1,057 of 1,057 give the same recording |
| the text for a µMI, in ChatGPT's native ooRexx µMI (dev37) | 747 programs, 28 of them of several files, 12 that ask for other programs and 8 that ask the web, whose answers come with the request: with 1,023 MiB, in a private test copy of the emulator whose only change is the size of its arena, 744 of 747 give the same bytes as on Linux. The three others have more than three threads that wait at once: v24_threads ends as THREADS_ROOM; v24_posix and day27_h4 print the same, but their threads come in another order, and the recordings show it. In the 64 MiB of the emulator as published: 738; beside those three, five do not end there for want of room, and say so, and day26_b1 ends with exit 139. With the emulator of dev39, tried with v0.32: 704 of 712, one more than with dev37 fails, day24_avl with exit 139 (REQ-00017623) |
| the journal: every step (of a program with more than 5,000 steps, every fifth since v0.26) against keepTrace, and whole answers against runs stopped there | 176,041 steps and 9,774 stopped runs, all the same |
| 727 files of GNUstep's own tests (libs-base 556d5d4), `tests/gnustep.rex` | 457 ran to the end, 5,339 checks passed, 327 failed; 236 were refused, most for a class not here. 48 of the failures are one file, which wants two dictionaries with the same objects to be unequal |
| 93 random C programs (layout, jumps, numbers) with new seeds | the same as clang's |
| the check of Cornerman Bench: every step from the last to the first, twice, against one recorded run | 36 of 36, 606 stops |
| requests, input, faults and exploring | 40 of 40 |
| the clock: made up, from a start, real, from a recording, in a request (`tests/clock.rex`) | 20 of 20; and 64 kept programs that wait, run with the real clock and again from the recording: the same to the byte |
| libraries: digests against Python's hashlib, 15 programs that must be refused, played again, played wrongly | 32 of 32 |

The tests of GCC and GNUstep are not in this package: they are under the GPL and were only run.

Of versions before, not measured again: ThreadSanitizer on 340 random GCD programs (v0.2), deliberate breaks (v0.2 to v0.6), batches of whole programs (v0.6 to v0.8: of the last 28, 21 right at the first go). The READMEs of those versions have the figures.

Of the failing checks of GNUstep's that I looked at (not all of them), most ask for GNUstep's own ways: its text for an NSRange, exceptions where Apple logs, a list as nil. Some stand for something missing here: a middle object of a path that registers observers itself, equal NSNotifications. The macros that the files use are my own in `tests/gnustep_shim.h`; they cover more than in v0.13, and about 1,300 of the checks that pass now were not reached then for want of a macro.

For the comparison with ThreadSanitizer the blocks were made to linger, so that they really overlap, and reports about memory that the block library frees were left out.

The public sets found more faults than my own sweeps had: most of the silent ones above among them. For the language they are now the better measure. For Foundation the GNUstep figure is: two files of three there still ask for something that is not here, though those files are written to test every corner. No program here has ever been run on a Mac; what clang writes for one shows what the compiler does, not what Apple's library does.

    bash run_tests.sh

needs only ooRexx. With GRID_UMI_NATIVE naming `native-emulator.elf` it checks the native µMI too, and says when it does not. `tests/compare.sh`, `tests/random.sh` and `tests/race.sh` need the witnesses, and so does `tests/mac/mac.py`. `rexx tests/apple_api.rex DIR` reads Muse's three files.
