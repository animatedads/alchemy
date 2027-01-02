# oorexx_asm_machine_dotnet v0.1-dev38

The .NET flavour of `oorexx_asm_machine`: the Common Intermediate Language (CIL, ECMA-335) as one more chip.

Architecture: Tom Dyer. Code: Claude (Fable 5.2); dev14 to dev19: Claude (Sonnet 5.6); dev20 to dev38: Claude (Opus 5.6). This text: both, each for their parts. 2 January 2027.

## What it is

`oorexx_asm_machine` joins one CPU module, one memory module and one environment module, and keeps a tape so that every
step can be taken back. Its core knows no chip. This package is a chip that stands **beside** that package and changes
nothing in it:

| here | is | of oorexx_asm_machine |
|---|---|---|
| `isa/cil.isa` | the published instruction set, 219 instructions | read by `InstructionSet` |
| `CilCpu` | the chip: decode from the published set, execute after ECMA-335 Partition III | an `AsmCpu` |
| `CilHeap` | the managed heap: objects by number | an `AsmModule`, on the same tape |
| `CilConsole` | the surroundings: a small part of the base class library | an `AsmEnvironment` |
| `CilCollections` | `List<T>`, `Dictionary<K,V>`, texts with holes (dev6) | used by `CilConsole`; its state is in `CilHeap` |
| `CilFloat` | float32 and float64: what the CLI needs beyond arithmetic (dev7) | uses `AsmFloat` as it is, not copied |
| `CilNumbers` | `Math`, `Double`, `Parse` and `TryParse` (dev7) | used by `CilConsole` |
| `CilMath` | `Pow`, `Exp`, `Log`, `Sin` and the other functions of `Math` and `MathF` that have no exact result: correctly rounded, in the arithmetic of Rexx (dev9) | used by `CilNumbers`; calls no C library |
| `CilDecimal` | `decimal` of C# (`System.Decimal`): a sign, a whole number below 2**96 and a scale, on the whole numbers of Rexx (dev10) | used by `CilConsole`; its values are structs of the surroundings |
| `CilDateTime` | `DateTime` and `TimeSpan` as ticks, their texts, and the clock of the machine (dev11) | used by `CilConsole`; the clock is state, on the tape |
| `DotNetSession` | the SqlClient and DataTable classes for a host without a program (dev30) | uses `DotNetMachines`; nothing here uses it |
| `CilBlocks` | memory that is no array: `localloc`, constant data, pointers that move (dev31) | used by `CilCpu` and `CilConsole`; `guest/Spans.cs` stands on it |
| `CilThreads` | threads, time, `Monitor` (dev28) | used by `CilCpu`; `guest/Tasks.cs`, `Threads.cs` and `Concurrent.cs` stand on it |
| `CilDateText` | the texts of dates and time spans, written and read (dev27) | used by `CilDateTime` and by `guest/Offset.cs` |
| `CilStrings` | the methods of `string`, the tests of `char`, `StringBuilder` (dev12) | used by `CilConsole`; a StringBuilder is state of the heap |
| `CilTypes` | type objects (`typeof`, `GetType`), `System.Type`, `System.Enum` (dev13) | used by `CilConsole`; a type object is an object of the heap |
| `CilFormat`, `CilStyles`, `CilCulture`, `CilConvert` | formats of numbers, styles of reading, cultures, `System.Convert` and bytes (dev26) | used by `CilConsole` and the classes above |
| `CilAssembler` | source in the notation of ilasm -> a program | makes an `AsmProgram` |
| `CilGenerics` | the generic classes and methods of the program: one copy for each list of types (dev23) | called by `CilImage` and, when a copy is entered, by `CilCpu` |
| `CilCompare` | `CompareTo`, the comparers, `new T()`, hash codes (dev23) | used by `CilConsole` |
| `guest/guest.dll` | LINQ, `Nullable`, `HashSet`, `Queue`, `Stack`, the sorted collections, tuples, sorts with a comparison, `Lazy`, `Random`, `Stopwatch`, `DateTimeOffset`, `DateOnly`, `TimeOnly`, tasks, threads, concurrent collections: C# of this package, compiled (dev24) | read by `CilGenerics` when it is needed; runs on the chip |
| `CilImage` | a compiled assembly (.dll, .exe) -> the same program (dev2) | makes an `AsmProgram` |
| `DotNetMachines` | the catalogue of this flavour | uses `AsmMachine` and `PagedMemory` |

It needs `src` of `oorexx_asm_machine` on `REXX_PATH` (0.1-dev71 was used; 0.1-dev68 works too), and nothing else.

## Use

    REXX_PATH=$PWD/src:../oorexx_asm_machine_v0.1-dev76/src
    rexx cil.rex run examples/factorial.il
    rexx cil.rex run examples/guess.il --input '50\n75\n62\n'
    rexx cil.rex run examples/primes.il --trace
    rexx cil.rex run tests/assemblies/csharp2.dll --input 'tom\n'
    rexx cil.rex run tests/assemblies/csharp6.dll
    rexx cil.rex run examples/points.il
    rexx cil.rex run examples/circle.il
    rexx cil.rex run tests/assemblies/csharp9.dll
    rexx cil.rex run tests/assemblies/csharp13.dll
    rexx cil.rex run tests/assemblies/csharp14.dll
    rexx cil.rex run tests/assemblies/csharp14.dll --runtime 11
    rexx cil.rex run tests/assemblies/csharp15.dll
    rexx cil.rex run program.dll --clock 2026-12-31T06:45:00
    rexx cil.rex run tests/assemblies/csharp16.dll
    rexx cil.rex run tests/assemblies/csharp17.dll
    rexx cil.rex run tests/assemblies/csharp18.dll --runtime 10
    rexx cil.rex list tests/assemblies/csharp1.dll
    rexx cil.rex list examples/hello.il
    rexx cil.rex isa ldc.i4.s
    rexx cil.rex modelled

In ooRexx:

    machine=.DotNetMachines~build(source)      -- source: the lines of an .il file
    machine=.DotNetMachines~load(path)         -- a file: a compiled assembly (it begins with MZ) or a source
    machine~run                                -- RETURNED, EXITED or REFUSED
    say machine~environment~output
    machine~step; machine~back; machine~forward; machine~goTo(n)
    say machine~fault~string machine~fault~hint

## What dev38 adds: converters of the program, JsonNode, derived types

- **`JsonConverter<T>` and `JsonConverterFactory`** of the program, in `Converters`, on a type and on a property. **`Utf8JsonReader`** and **`Utf8JsonWriter`**, inside a converter and alone (the writer onto a `Stream`).
- **`JsonNode`, `JsonObject`, `JsonArray`, `JsonValue`**: read, change, compare (`DeepEquals`), copy, write, and as the type of a property.
- **`[JsonDerivedType]` and `[JsonPolymorphic]`**: texts and numbers as names, the name of the property, what becomes of a type that is not named.
- **Types with types**: `IsGenericType`, `IsGenericTypeDefinition`, `GetGenericTypeDefinition`, `GetGenericArguments`, `GenericTypeArguments`, `MakeGenericType`.

Eight more programs (`csharp146` to `csharp153`) were run on real .NET and here; no line differs. All but `csharp153` (written for .NET 10, compared on .NET 10) were run on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1.

**Corrected, wrong in dev37:** when a value for a parameter of a constructor cannot be read, .NET 8, 9 and 10 name the class that is made in the text of the `JsonException`, and .NET 11 names the type of the
parameter. dev37 named the type of the parameter on all four. And a value that is no parameter is read when the object is there, so that its fault names the place behind the object; dev37 named the place of the value.
Who compared the texts of such exceptions with those of dev37 must compare again. The values read were right.

**Refused by name**: `JsonSerializerContext`, `ReferenceHandler.Preserve`, `JsonObjectCreationHandling`, `JsonCommentHandling.Allow` for the reader, keys of a dictionary that are classes or structs of the program,
an address that is not absolute, the asynchronous methods.

## What dev37 adds: System.Text.Json

- **`JsonSerializer`**: `Serialize` and `Deserialize` of the plain types, enums, `Nullable`, arrays, the collections and dictionaries of the base library, classes that come from them, classes, structs, records
  and anonymous types, with constructors that take values, `required`, `init` and the defaults of parameters. To and from text, UTF-8 bytes and a `MemoryStream`.
- **`JsonSerializerOptions`**: indentation, the five naming policies, case, fields, conditions, numbers as texts, trailing commas, comments, depth, `IgnoreCycles`, `UnsafeRelaxedJsonEscaping`, `JsonStringEnumConverter`.
- **Attributes**: `JsonPropertyName`, `JsonPropertyOrder`, `JsonIgnore`, `JsonInclude`, `JsonRequired`, `JsonConstructor`, `JsonNumberHandling`, `JsonExtensionData`, `JsonConverter(typeof(JsonStringEnumConverter))`.
- **`JsonDocument`, `JsonElement`, `JsonProperty`**, and `JsonException` with path, line and place.

A text is read in ooRexx (`src/CilJson.cls`), a type is read from the metadata of the assembly (`src/CilShape.cls`), and the rest is C# (`guest/Json.cs`).
Five programs were run on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1; here no line differs on any of the four. The scanner alone gave the fault and the place of .NET for 20 000 texts made by chance
(`csharp142.cs`), most of them wrong.

**Also:** a class that comes from `List<T>` or `Dictionary<K,V>` can be seen as its interfaces; a `Dictionary` can have `double` and `float` as keys (refused before).

**Corrected:** the table of checks in the README of dev36 had the word MUTANTS where a number belongs.

**Refused by name**: a converter of the program (`JsonConverter<T>`), `JsonNode`, `Utf8JsonWriter`, `Utf8JsonReader`, `JsonSerializerContext`, `ReferenceHandler.Preserve`, `JsonDerivedType` and `JsonPolymorphic`,
`JsonObjectCreationHandling`, an address that is not absolute, the asynchronous methods.

## What dev36 adds: regular expressions, letters beyond ASCII

- **`System.Text.RegularExpressions`**: `Regex`, `Match`, `Group`, `Capture` and their collections, `Replace` with a `MatchEvaluator`, `Split`, `EnumerateMatches`, `Escape`, `RegexParseException` with place and text.
  The pattern is read and matched in ooRexx (`src/CilRegex.cls`), not in CIL. Groups by name, balancing groups, look ahead and behind, conditions, atomic groups, lazy loops, `RightToLeft`, subtraction of sets.
- **Letters beyond ASCII**: categories, small and capital letters, digits and white space of all 65 536 code units (`src/CilUnicode.cls`, each one asked of .NET; `tests/witness/unicode.cs` and `unicode.rex` repeat that).
  `ToUpper`, `ToLower`, the tests of `char`, and every comparison with `OrdinalIgnoreCase`.
- **Time limits**: a `matchTimeout` counts steps back, 1000 to the millisecond, because the time here is not that of .NET. .NET makes about 17 000 in a millisecond: a pattern that needs more than a
  seventeenth of its limit there ends in `RegexMatchTimeoutException` here.

7500 patterns made by chance (`csharp138.cs`): no difference from .NET 11.0.1;
6000 more of balancing groups: none. From .NET 8.0.34 seven differ, where its own interpreter is at fault: it throws
`IndexOutOfRangeException`, finds what does not match, or contradicts `RegexOptions.Compiled`. Here the answer is that of .NET 11, on every runtime.

**Corrected, wrong in dev35 and before:** `IndexOf`, `Contains` and the like with `OrdinalIgnoreCase` took some characters beyond ASCII for ASCII letters (U+0420 for a blank);
`string.Compare` with `OrdinalIgnoreCase` gave the sign and not the difference .NET gives.

**Refused by name**: `RegexOptions.NonBacktracking`; blocks of Unicode other than the 19 that are known; code made by `[GeneratedRegex]`; letters above U+FFFF, small to capital; the use of a balancing group that
stands to the left of the group it takes back, until .NET 11 (its length is below 0 there).

## What dev35 adds: streams, readers, writers, encodings

- **`Stream`, `MemoryStream`, `StreamReader`, `StreamWriter`, `BinaryReader`, `BinaryWriter`** (`guest/Streams.cs`), with the async methods. A program can write a `Stream` of its own;
  it is asked as often, and for as many bytes, as on .NET.
- **Encodings**: `Latin1` and `BigEndianUnicode`; `GetPreamble`, `GetChars`, `GetCharCount`, `GetMaxByteCount`, `GetEncoding`, `Convert`; `new UTF8Encoding(mark, throws)`. ASCII bytes above 127 are read as `?`.
- **The variables of a virtual Windows machine** reach its programs: the door (`SteelCageDotNet.cls`) hands over a copy of those of the shell, where lane steel-cage-machines said they are
  (REQ-00018977).
- `run_tests.sh` runs two rows of suites at a time.

`csharp133` and `csharp134` print the same on .NET 8, 9, 10 and 11, but for one text of .NET 11.

**Corrected:** this file had the text of dev33 twice in dev34, and not what dev34 adds. It stands below now.

**Refused by name**: files (`File`, `FileStream`, a `StreamReader` of a path), `BufferedStream`, `GZipStream`; UTF-32 and UTF-7; encodings by other names than those of UTF-8, UTF-16, ASCII and Latin-1;
half a character at the end of a `StreamWriter` with an encoding that was given; wrong bytes for an encoding that throws; `BinaryReader.ReadChar` of a character above U+FFFF.

## What dev34 adds: BigInteger, Int128, UInt128

- **`System.Numerics.BigInteger`**: the operators, also the mixed ones with `long` and `ulong`; shifts, `>>>` too; `DivRem`, `GreatestCommonDivisor`, `Pow`, `ModPow`, `Log`; bytes and bits;
  reading and writing in the formats of .NET; the conversions from and to the numbers of C#; generic maths (`INumber<BigInteger>`). A result may have 30000 digits; more is refused.
- **`Int128` and `UInt128`**, checked and unchecked, with the same.
- ooRexx has whole numbers of any length, so the digits are kept as a text and `src/CilBig.cls` calculates. The operators are done by the chip itself: an addition costs about a millisecond.

.NET has oddities here. They were measured on .NET 8, 9, 10 and 11, and each version answers as it does there:

| What | Until | From |
|---|---|---|
| `(double)` of a BigInteger above 53 bits | .NET 10: the bits without room are cut | .NET 11: rounded |
| `>>>` of a BigInteger below 0 | .NET 10: in pieces of 32 bits | .NET 11: of 64 bits |
| `(double)` of an Int128 from 2^88 to 2^104 | .NET 9: wrong in the last places | .NET 10: right |
| an Int128 above 64 bits divided by 0 | .NET 8: `IndexOutOfRangeException` or `ArgumentOutOfRangeException` | .NET 9: `DivideByZeroException` |
| the format `B` of a BigInteger | .NET 8: none | .NET 9: there |

**Corrected:**

- `new InvalidOperationException(null)` and the like on .NET 8: the text is "Exception of type '...' was thrown.". From .NET 9 on it is the text of the class. dev33 measured .NET 10 and 11 only
  and took that for all. `csharp132` has all four.
- `new ArgumentOutOfRangeException("x", value, "text")` with a value that has a `ToString` of its own was refused.
- `N.CreateChecked<T>(v)` of a type of the program was not found.

**Refused by name**: more than 30000 digits; a text with a decimal point, an exponent or a currency sign as a BigInteger, where the style allows it; `NumberStyles.AllowBinarySpecifier`;
`Half`; `BigInteger.CreateSaturating`, `PopCount` and `LeadingZeroCount` of a BigInteger.

## What dev33 adds: collections that do not change, channels, Uri

- **`System.Collections.Immutable`** (`ImmutableArray`, `ImmutableList`, `ImmutableDictionary`, `ImmutableHashSet`, `ImmutableStack`, `ImmutableQueue` and their builders) and
  **`System.Collections.Frozen`** (`guest/Immutable.cs`).
- **`System.Threading.Channels`**, `PeriodicTimer`, `BitArray`, `ObservableCollection`, `Collection`, `ReadOnlyDictionary`, `INotifyPropertyChanged`, all of `Version`
  (`guest/Channels.cs`).
- **`Uri`**, a strict part of it (`guest/Uris.cs`): absolute addresses of `http` and `https` that .NET writes as they came. `EscapeDataString` and `UnescapeDataString` are whole.
- An array and a `List<T>` as `IList`; `IsReadOnly`, `IsFixedSize`; `Delegate.GetInvocationList`; `char.IsSurrogate`, `ConvertToUtf32`, `ConvertFromUtf32` and the others of that family.
- **`GetHashCode` of a text and of an object.** .NET has another number for a text in every run, so no program can count on one. Here equal texts have equal numbers, and a run
  that is repeated gives the same ones. They are not the numbers of .NET.
- **`Environment.GetEnvironmentVariable`**: the host says what is set, in `variables`, the last argument of `runProgram` (a Directory of texts). Without it nothing is set and the answer
  is null. On `windows` the case of a name does not count.
- Ganger is oorexx_mssqlshim 0.1-dev19 with nosqlserver 0.94-dev20 now. One column of `csharp35` is a decimal there; the real client reads it so too.

**Corrected, wrong in every version before:**

- Two conversions of one class that differ only in what they give (`implicit operator A(X x)` and `implicit operator B(X x)`), in a generic class: the first was taken for both.
- The text of `new ArgumentException()` and of `new ArgumentException(null, "x")`. It is "Value does not fall within the expected range."; the text here was a guess. All the
  classes of exceptions were measured then: 73 of them are in `csharp126`. The `Message` of `new Exception("")` is a text without characters, not the text of the class.
- Two equal delegates as keys of a `HashSet` counted as two.

**Refused by name**: the order of a frozen collection with more elements than were measured (10 for numbers, 4 for others; asking it works); a channel with the capacity 0; in an address a percent sign,
letters outside ASCII, a user name, dot segments, IPv6, other schemes, relative addresses; `string.GetHashCode` with a comparison of a culture; a smaller number stored in an array through `IList`.

## What dev32 adds: ordinary programs of C# 14 for .NET 10

Seven programs as people write them were run to see what was refused first. Five of them are in the suite now, line for line as on .NET 10 and 11.

- **Methods of interfaces with a body**, and the override of one by an interface below it. A struct gets a box for them, as on .NET.
- **Static methods of interfaces**: `static abstract`, `static virtual`, and generic maths. `INumber<T>`, `IBinaryInteger<T>`, `IFloatingPointIeee754<T>` and the others work for
  the eleven numbers of C# and `char` (`guest/Numbers.cs`) and for types of the program.
- **Arrays with two to four dimensions**, `int[,]` (`guest/Grids.cs`).
- `$"..."` as C# 14 compiles it; `System.Threading.Lock`; `HashCode`; `ThrowIfNull`, `ThrowIfNegative` and the others; `TimeSpan.FromMinutes(5)` with a whole number;
  `GetHashCode` of floats, decimals and Guids; `Array.Clear` and `Clone`.
- **`System.IO.Path`**, `StringReader`, `StringWriter`, `TextReader`, `TextWriter`, `Console.Out`, `Console.Error`.

**The system a program finds itself on.** The host names it: `linux` (when nothing is said) or `windows`. It decides the rules of `Path`, `Environment.NewLine`, the end of a line that
is written, `OperatingSystem` and `RuntimeInformation.IsOSPlatform`. `runProgram` has two new arguments at its end, `system` and `folder`; a program cannot change them. The door for
Windows machines (`SteelCageDotNet.cls`) says `windows` and gives the current folder of the shell. `GetFullPath` of a path that is not complete needs that folder; without one it
is refused. What a program writes to `Console.Error` is `r["errors"]`.

**Path on Windows is not measured.** There is no Windows machine here. The published source of .NET 10 for Windows was compiled and run on Linux, and 736 lines are the same as
here. `GetFullPath` ends in a call of Windows itself; what that does (slashes turned, points and spaces at the end cut) is from its documentation. Whoever has a Windows machine can settle it
with `csharp112.dll`: it must print `csharp112.windows` when it gets the argument 7.

**Corrected.** `SqlException.LineNumber` over the connection of a machine: the line was there, under another index, and was refused (seen by lane steel-cage-machines, REQ-00018819).

**Changed for a host**: with `windows`, each line of `r["output"]` ends with two characters.

**Refused by name**: arrays with more than four dimensions or with lower bounds; `Console.SetOut`, `SetError`, `SetIn`; `GetTempPath`, `GetTempFileName`; files and streams;
full paths of devices such as `\\.\C:`; `ldftn` of a static method of an interface.

## What dev31 adds: Span, Memory, stackalloc, and programs of C# 14 for .NET 10

- **`Span<T>`, `ReadOnlySpan<T>`, `Memory<T>`, `ReadOnlyMemory<T>`, `MemoryExtensions`, `Index`, `Range`, `ArraySegment<T>`** (`guest/Spans.cs`). A span is a part of an
  array. A span of a variable, of a struct with `[InlineArray]` or of what is in a `List<T>` is a pointer to its first element.
- **`src/CilBlocks.cls`**: memory that is no array. `localloc` gives a block of bytes, and the data of a field is one too. A span over a block gets an array with the
  same values. `cpblk`, `initblk`, `sizeof` and pointers into a block (`int* p = stackalloc int[4]`) are there. All of it is state: a step back undoes it.
- What the compiler writes with them: `a[1..^1]`, `[1, 2, .. b]`, list patterns, `"text"u8`, `params ReadOnlySpan<T>`.
- The members of other classes that take a span: `Parse`, `TryParse` and `TryFormat` of the numbers, `DateTime`, `TimeSpan`, `Guid`, `bool`; `string`, `StringBuilder`,
  `Encoding`, `Convert`, `Task.WhenAll` and the like.
- **Programs for .NET 10.** A compiler for .NET 9 or 10 takes the overload with `params ReadOnlySpan<T>` for `string.Concat` of five texts, for `string.Join` and
  for `string.Format`, and the methods of `MemoryExtensions` for an array. `csharp108.cs` is C# 14 for .NET 10, with extension members and `field`.
- Also: `Console.Write` and `WriteLine` with a format or a `char[]`; `Array.Sort` of a part and of keys with items; `IComparable.CompareTo(object)` of a value in a box;
  `Index`, `CountBy` of LINQ; `CollectionExtensions`; `Encoding.CodePage`.

**Corrected.** `((IComparable<int>)5).CompareTo(8)` compared the number of the boxed object, not 5, and so could give a wrong number without a word. Found with
`BinarySearch`; `csharp106.cs` has it for every type. A struct that cannot be compared gives the exception of .NET; before, it was refused.

**Refused by name**: a pointer into a block after a span was made of it; `sizeof` of a struct with a layout of its own (`Explicit`, `Pack`, `Size`) or with references;
`SplitAny` with texts; `MemoryMarshal.Cast`, `Read` and `Write`; `SearchValues`; `fixed`. A negative `stackalloc`, which ends .NET with a stack overflow, is
the fault STACK_OVERFLOW.

**Measured**: `csharp103` to `csharp106` print the same on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1, `csharp108` and `csharp109` on 10.0.16 and 11.0.1, and here. 4200 random
splits and searches more (`csharp105r.dll 700 SEED`, seeds 11 to 13) have the same hash on .NET 8 and here.

## What dev30 adds: quicker to begin, and SqlClient for a host without a program

- **Loading.** Of `guest.dll` a method, a member of another assembly and a type are read when something names them. A program that uses LINQ, tasks or a
  sorted collection begins in 0.33 s; with dev29 it took 1.86 s, with dev27 0.87 s. What a program prints is the same.
- **`DotNetSession`** (`src/DotNetSession.cls`), asked for by lane steel-cage-machines for its virtual PowerShell: `make`, `call`, `get`, `set`, `item` on
  SqlConnection, SqlCommand, its parameters, SqlDataReader, SqlTransaction, SqlDataAdapter, SqlException, DataTable and DataSet, with no CIL program. The classes
  are the ones a program has. An exception of .NET comes as a `DotNetError`, with Number, Class and State for a SqlException; what is not modelled is an
  `AsmFault`, as everywhere here. The head of the file says how to use it.
- 57 lines of such calls were written by the real System.Data.SqlClient against mssqlshim 0.1-dev17 and by the session: no difference (`csharp102.cs`, `tests/test_session.rex`).

**Not in the session**: the Async methods, `foreach` (a host counts and uses the indexer), arrays as arguments.

## What dev29 adds: days, times, Math, texts searched with a comparison

- **`DateOnly` and `TimeOnly`** (`guest/Days.cs`), with every format and with `Parse`, `ParseExact` and their `Try` forms; `new DateTime(date, time)`.
  .NET says of a text whether it is no date, or a date with a time in it that `DateOnly` does not take. So does the chip.
- **Math**: `Round` with digits, with a mode, with both, for `double`, `float` and `decimal`. .NET 8, 9 and 10 multiply by a power of ten, round and divide;
  .NET 11 rounds the exact value. `Math.Round(2.675, 2)` is 2.68 with 8 to 10 and 2.67 with 11. The chip does what the runtime does that it runs as.
- `Clamp`, `DivRem`, `BigMul`, `CopySign`, `BitIncrement`, `BitDecrement`, `ScaleB`, `ILogB`, `MaxMagnitude`, `MinMagnitude`, `IEEERemainder`, `SinCos`; `Max`, `Min`,
  `Abs`, `Sign` of the small integers; the static members of the numbers (`int.Max`, `double.Round`, `long.IsPow2`); `BitOperations` (`guest/Maths.cs`).
- **Texts**: `IndexOf`, `LastIndexOf`, `IndexOfAny`, `LastIndexOfAny`, `StartsWith`, `EndsWith`, `Contains`, `Replace` with a place, a length and a `StringComparison`;
  `string.Compare` with places; `Split` by several texts; `CopyTo`, `ReplaceLineEndings`, `new string(char[], int, int)`; `GetHashCode` of a number.

**Put right; wrong in dev28 and before:** `DateTime.AddYears` out of range named the parameter `years` or `months`; .NET names `value`.

**Refused by name**: `FusedMultiplyAdd`, `Half`, `BigInteger`, texts beyond ASCII without regard to case, `ParseExact` with white space allowed and a quoted format.

**Faster:** floats. Their routines worked with 2500 digits, and every step filled the memory; each takes the digits now that it needs. Fifty texts of a
`double` took 3.5 s and take less than 0.1 s. The shortest digits are found by halves. 2997 random floats and 3600 random operations gave the same as before.

**Slower to begin:** a program that uses `guest.dll` takes about a second more to load than with dev27, because that file has grown.

## What dev28 adds: threads and time

- **`CilThreads`**: the threads of a program take turns. One runs until it waits; then the next that can go on does. When none can, time passes: the thread whose
  time comes first goes on, and the clock of the machine is set to it. So `Task.Delay(60000)` is over at once, and a run can be repeated. On .NET threads run at
  the same time and no order is laid down; this is one that can happen there. Threads are state: a step back takes them, the locks and the clock back too.
- **`guest/Tasks.cs`**, in C#, in the place of `CilTasks.cls`: `Task.Run`, `Delay`, `WhenAny`, `WaitAny`, `WaitAsync`, `ContinueWith`, `Unwrap`, `TaskFactory`,
  `TaskCompletionSource`, `CancellationToken` and its source, `ValueTask`, async streams (`await foreach`, `await using`), awaiters of the program,
  `AggregateException` as .NET has it, `ReadOnlyCollection`. A task that is canceled is Canceled. What leaves an async void method ends the process.
- **`guest/Threads.cs`**: `Thread`, `ThreadPool`, `Timer`, `Interlocked`, `Volatile`, `SpinWait`, `ManualResetEvent`, `AutoResetEvent`, `ManualResetEventSlim`,
  `SemaphoreSlim`, `CountdownEvent`, `ThreadLocal`, `AsyncLocal`, `LazyInitializer`, `Parallel`. `Monitor` (`lock`, `Wait`, `Pulse`, `TryEnter`) is in the chip.
- **`guest/Concurrent.cs`**: `ConcurrentDictionary`, `ConcurrentQueue`, `ConcurrentStack`, `ConcurrentBag`, `BlockingCollection`, `ReaderWriterLockSlim`.
- `[ThreadStatic]`, `EventHandler` and `EventHandler<T>`, `List.AsReadOnly`, `Array.AsReadOnly`, `Environment.ProcessorCount` (1).
- A thread that needs a class whose initializer runs in another thread waits for it, as on .NET.
- **A program that stands still for ever on .NET** (a deadlock, a task that nothing completes) is stopped, and the chip says so.
- A loop that only asks (`while (!done) ;` with `Volatile`, `IsCompleted`, `TryDequeue`) lets the other threads go on at each fiftieth question. A loop over
  a plain field does not: on .NET it may run for ever too.
- The rounds of `Parallel.For` run one after the other, in order. A `ConcurrentDictionary` is gone through in the order in which the keys came; .NET lays none down.
- Tested against mssqlshim 0.1-dev17. Four files of expected answers changed with it (a full stop too many; `@p + 1`): recorded again with the real client of .NET 8.

**Put right; wrong in dev27 and before:** the Message of `new ObjectDisposedException("X")` was `X`; .NET says that an object is disposed, and names it. The row of
dev27 in the table of evidence said 409 refused of 16000 dates; the number is 429.

**Refused by name**: child tasks (`AttachedToParent`), `Thread.Interrupt`, a `TaskScheduler` or a `SynchronizationContext` of the program, `Barrier`, `Mutex`,
`ReaderWriterLockSlim` with recursion, PLINQ (`AsParallel`), channels, the text of a `Task`, `DateOnly` and `TimeOnly`. The culture is one for all threads.

## What dev27 adds: dates and time spans, written and read

- **`CilDateText`**: every standard and custom format of `DateTime`, `DateTimeOffset` and `TimeSpan`, in both cultures; `Parse`, `TryParse`, `ParseExact` and
  `TryParseExact` with their styles. Dates with names of months and days, AM and PM, `Z`, `GMT` and offsets are read.
- **`DateTimeOffset`** in C# (`guest/Offset.cs`) over the same texts. The chip has no time zone: local time is UTC.
- The other members of `DateTime` and `TimeSpan`: products and quotients, microseconds and nanoseconds, `ToBinary`, OLE dates, file times,
  `ToUniversalTime`, hash codes, comparison with an object.
- **Measured with random texts**: `tests/witness/dates.cs` makes dates, formats and damaged texts. 16000 are in the suite: no difference, 429 refused by name.
  Of 100000 more that no rule had been made from, 4 differed, all of them damaged texts (`20:42.9.4`); such texts are refused by name now.
- .NET reads some texts in a way nobody expects, and so does the chip: in the culture without a country `2 May` is 1 May 2002, in en-GB `May 2` is;
  `114:08:51` is a `TimeSpan` of 114 days and 8:51 hours. .NET 11 reads `24:00:00` as the next day.

**Put right; wrong in dev26 and before:** `DateTime.Parse` of an hour after 23 said that the text is no date; .NET says that the date is not supported in the
calendar. A format that is none (`q`) is a `FormatException`, where it was refused by name.

**Refused by name**: some texts of a date with parts in an order that no culture has, the format `U` in `ParseExact`, eras when read, `GetDateTimeFormats`,
`TimeZoneInfo`, `DateOnly` and `TimeOnly`.

## What dev26 adds: formats, cultures, Convert, and small things that were missing

- **Formats of numbers** (`CilFormat`): `C D E F G N P R X B` with any number of digits, and the custom ones (`#,##0.00;(#,##0.00);-`, `0.0E+0`,
  `%`, `‰`, quoted text). 12000 random numbers in random formats are in the suite (`tests/formats.net8`, `.net11`); 80000 more were compared.
  .NET 11 writes floats in hexadecimal with `X`, and drops the minus of a number that rounds to zero. So does the chip when it runs as .NET 11.
- **Providers** (`CilCulture`): `CultureInfo.InvariantCulture`, `CurrentCulture` (also set by the program), `new CultureInfo("en-GB")`, their
  `NumberFormat` and `DateTimeFormat`, wherever a call takes one. Two cultures: the one without a country and en-GB. Others are refused by name.
- **`Parse` and `TryParse`** of every whole number, `double`, `float`, `decimal`, `bool`, `char`, with any `NumberStyles` (`CilStyles`).
- **`System.Convert` as a whole** (`CilConvert`): 14 targets from every primitive type, `decimal`, `string`, `DateTime` and `object`; the bases 2, 8,
  10 and 16; `ChangeType`, `GetTypeCode`; Base64 and hexadecimal; `BitConverter`; `Encoding.UTF8`, `ASCII`, `Unicode`.
- **Composite formats**: `String.Format` and `AppendFormat` say at which place a format is wrong, as .NET does; an object of the program that is an
  `IFormattable` is asked with the format and the provider; `FormattableString`, `string.Create(provider, $"...")`, `sb.Append($"...")`.
- **`StringBuilder`**: nearly all members; 88 calls at the edge were measured.
- **`Lazy<T>`, `Random` with a seed, `Stopwatch`** in C# (`guest/More.cs`). A seed gives the numbers of .NET. `new Random()` gives numbers that are
  the same in each run here, so a run can be repeated; on .NET they differ from run to run. A `Stopwatch` reads the clock of the machine, which moves
  on by a millisecond at each reading.
- **An initializer of a class that throws**: `TypeInitializationException` with the exception inside, and the same object at each later use. Until dev25
  the exception went on as it was. What a constructor throws under `new T()` or `Activator.CreateInstance` is inside a `TargetInvocationException`.

**Put right; wrong in dev25:**

- In the culture en-GB, `F`, `N` and `P` without digits write three (`5.000`), infinity is `∞`, September is `Sept`, and the halves of the day are
  `am` and `pm`. dev24 and dev25 wrote all of them as the culture without a country does.
- An object with a `ToString` of its own in `StringBuilder.Append(object)` and `String.Join(..., object[])` was written as the name of its class. It
  is asked now. Where the chip cannot ask it, that is refused by name.
- `ToString` of an exception shows the exception inside it.
- `DateTime.Parse` of a word says that the word is unknown. `StringBuilder`: negative arguments of `Length`, `Remove` and `ToString` have the texts of .NET.

**Refused by name**: a provider with a `GetFormat` of its own; `StringBuilder.GetChunks`; the `Capacity` of a StringBuilder that `Insert`, `Replace` or
`Length` made longer, or that became shorter after it had grown; reading hexadecimal floats (.NET 11); setting a property of a culture.

## What dev25 adds: Nullable, sorted collections

- **`Nullable<T>`** (`int?`): the struct is C# (`guest/Nullable.cs`); what `box`, `unbox.any` and `isinst` do with it is done by the chip
  (ECMA-335 III.4.1, 4.33, 4.6): a Nullable is never in a box, but null or its value. Lifted operators, `??`, `?.`, patterns, the
  default comparers, texts with holes, `Nullable.Compare`, `Equals` and `GetUnderlyingType`; `Sum`, `Average`, `Min`, `Max` on them.
- `SortedDictionary`, `SortedList`, `SortedSet`, `LinkedList`, `PriorityQueue` (`guest/Sorted.cs`). The first three keep an array in
  order where .NET has a tree: contents, order and exceptions are the same; how often a comparer of the program is called is not.
  Equal priorities leave a `PriorityQueue` in the order of .NET, and its comparer is called as often.
- **Put right: wrong texts of dev24.** A negative capacity, and `CopyTo` into an array that is too small, null or from a negative place,
  gave texts that .NET does not. All 63 cases of `csharp64.cs` and 102 lines of `csharp65.cs` are measured now.
- `Array.Copy` refuses nothing any more but two types of array; `ArgumentOutOfRangeException` with its actual value; a delegate on a
  method of an interface.
- Tested against mssqlshim 0.1-dev16 (before: dev15). MONEY is money and SMALLMONEY smallmoney, in the same process too, as the real client
  says; csharp37 and 38 were measured again.
- Refused by name: `unbox` (not `unbox.any`) of a Nullable, `SortedSet.GetViewBetween`, `PriorityQueue.UnorderedItems` and `EnqueueRange`.

## What dev24 adds: LINQ, sets, queues, stacks, tuples

- `System.Linq.Enumerable`: some 60 operators, as methods and as queries (`from ... where ... orderby ... select`), with
  `IGrouping`, `ILookup`, anonymous types. `HashSet<T>`, `Queue<T>`, `Stack<T>`; a `Dictionary<K,V>` for keys with an
  `Equals` of their own, with a comparer, with `Keys`, `Values`, `TryAdd`; `List<T>` and `Array`: `Find...`, `ForEach`,
  `AddRange`, `RemoveAll`, `ConvertAll`, `BinarySearch`, `Sort` with a comparison or a comparer and the others;
  `ValueTuple` and `Tuple` up to seven, `StringComparer.Ordinal...`, `Comparer<T>.Create`, `String.Join` of a sequence.
- **They are written in C#** (`guest/*.cs`, ours) and compiled to `guest/guest.dll`, a second assembly that the chip reads beside the
  program when something of it is named. Why not in ooRexx: these classes call the program back at every element. On
  the chip such a call is a call like any other: an exception goes through it, a step back goes through it, `yield` makes
  the laziness, and `CilGenerics` makes the copies for each type. `guest/build.sh` builds the file again; with a witness
  `run_tests.sh` compares the two, byte for byte.
- The sorts compare and move in the order of .NET, so equal elements end where .NET puts them and a comparison is called as
  often: checked up to the heap that it takes when the partitions go too deep (11715 calls).
- How often a *query* calls the program can differ: of 123 questions (`csharp56.cs`) 115 have the same calls as .NET 8 and 8 not
  (`Last` with a condition after `OrderBy`, `First` after `ThenBy`, `Count` after `Concat`). The answers are the same.
  .NET 9 and later skip more calls than .NET 8 (12 of the 123); the chip calls as .NET 8 does under every runtime.
- Texts are compared and sorted for all of ASCII from the blank to `~`, as .NET does it with ICU for the culture without a country,
  en-GB and en-US (until dev23 only a-z and 0-9).
- `machine~environment~culture = "en-GB"` (or the last argument of `runProgram`): dates as 30/11/2026. Wish of lane virtual-ad.
- A SqlException has its HResult 0x80131904 in the field `System.Exception::_hresult`. Wish of lane virtual-ad.
- Tested against mssqlshim 0.1-dev15 (before: dev14). Parameters come back as they were declared; `SqlDbType.Text` and `NText` are
  taken; a parameter in the same process is declared as the client does it. csharp32, 33 and 37 were measured again.
- Faster: a method is found by its address, and the tables of an assembly are read, without a walk over all. csharp46 took 0.9 s on
  dev23 and takes 0.2 s; reading `guest.dll` takes 0.3 s.
- Refused by name: the type or the text of a query (`q.GetType()`), `Nullable` forms of `Sum` and its kin, `SortedDictionary`,
  `LinkedList`, `PriorityQueue`, `IQueryable`, sizes of .NET 9 and later (`CountBy`, `Index`).

## What dev23 adds: generic classes and methods of a program

- Generic classes, structs, interfaces, delegates and methods of the program (`CilGenerics.cls`), as the runtime does it:
  each list of types gets a class or a method of its own, with static fields of its own, and the instructions of a method
  are made when it is entered for the first time. A program whose types have no end (`Deep<T>` that calls `Deep<T[]>`)
  runs, because only what is used is made; at 20000 the program is refused by name.
- The chip does not know that a method was generic. What is made is no state: a step back leaves it, the next step
  forward finds it. The instructions of a copy are not in the memory of the machine; the method has them.
- Methods that implement an interface under its name (`IEnumerator IEnumerable.GetEnumerator()`), generic methods that are
  virtual or of an interface, `out T` and `in T`, `yield return`, classes and enums inside generic classes.
- `CilCompare.cls`: `CompareTo`, `IComparable<T>`, `IEquatable<T>`, `Comparer<T>.Default`, `EqualityComparer<T>.Default`,
  `new T()`, `GetHashCode` of the integers, char, bool and enums.
- `List<T>`, `Dictionary<K,V>`, arrays and texts through `IEnumerable<T>`, `ICollection<T>`, `IList<T>`, `IDictionary<K,V>`
  and the read-only ones; `is` and `as` with the interfaces of the base types. Until dev22 `x is IComparable` said no for a
  number; now it says what .NET says, and an interface that is not known here is refused by name.
- `lock`, `Array.Copy`, `ref` locals, the instruction `unbox`, the text of a `KeyValuePair`. A type inside another is shown as
  `Outer+Inner` in every text, as .NET does; until dev22 some texts had `Outer/Inner`.
- Refused by name: keys, `Contains` and `IndexOf` with an `Equals` of the program's own, `Sort` with a comparison, LINQ, and
  `new T()` of a struct with a constructor without parameters.

## What dev22 adds: Task, async and await

- async methods, lambdas and an async Main (`CilTasks.cls`; from dev28 `guest/Tasks.cs`): Task, Task<T>, async void, await in try, catch and finally,
  ConfigureAwait, Wait, Result, Status and the Is... properties, Exception, FromResult, FromException, CompletedTask,
  WhenAll, WaitAll, Yield.
- The Async methods of SqlClient: OpenAsync, ExecuteReaderAsync, ExecuteScalarAsync, ExecuteNonQueryAsync, ReadAsync,
  NextResultAsync, IsDBNullAsync, GetFieldValueAsync; also `GetFieldValue<T>`.
- A method that awaits a request to the database stands still and its caller goes on, as on .NET. What is pending
  completes when the program waits, the oldest first. .NET does not lay that order down; for a program that lets two
  requests race, this is one of the orders that can happen. A connection that waits in the pool opens at once: measured.
- Whether such a task is complete the moment after the call is a race on .NET too: on 11.0.1 two of the failing tasks of
  csharp39 were already Faulted in some runs and not in others. Here a request that needs the server is never complete
  at once. All else of csharp39 is the same on 8.0.34, 9.0.23, 10.0.16 and 11.0.1.
- Refused by name: Task.Run, Task.Delay, WhenAny, ContinueWith, TaskCompletionSource, cancellation, an exception that
  leaves an async void method, IAsyncEnumerable.
- The trial of mssql-front runs unchanged, all 39 steps, line for line as the real client on mssqlshim 0.1-dev14.

## What dev21 adds: DataTable, DataSet, SqlDataAdapter

- `DataTable`, `DataColumn`, `DataRow`, `DataSet` and their collections (`CilDataTable.cls`), also without any database:
  columns with a type, rows by hand, the indexers, `NewRow`, `IsNull`, `ItemArray`, `RowState`, `Clear`, `AcceptChanges`,
  foreach, and the conversions and exceptions that were measured. `Select`, `Compute`, `DataView`, keys, relations: refused.
- `SqlDataAdapter` with `Fill` of a DataTable or a DataSet; it opens and closes a closed connection as the client does.
- `DataTable.Load(reader)` and `SqlDataReader.GetSchemaTable`: 31 columns, for every type Ganger has but TIME. Over a
  connection of the machine both are refused by name: the seam does not tell sizes.
- `SqlCommand.Prepare` (what it asks of the parameters) and `CommandType.StoredProcedure`, sent as EXEC with named
  parameters. Ganger has four procedures and no CREATE PROCEDURE; output parameters are not modelled.
- `Environment.Version`: 8.0.34, 9.0.23, 10.0.16 or 11.0.1, the four this package was measured on.
- Changed: a MONEY column is a decimal in the same process too, because Ganger sends it so.
- Tested against mssqlshim 0.1-dev14 (before: dev11).
- The trial of mssql-front runs unchanged from its first line to step 31 of 39 and stops at `ExecuteReaderAsync`.

## What dev20 adds: what the programs of lane virtual-ad use

Their four programs (pay, probe, raise, sql) now give the lines of the real client on these classes, in the same process
and over a stand-in for a connection of the machine. Two lines of the probe are SQL Server's error 8178 (a parameter
without a value): Ganger 0.1-dev11 takes such a parameter as NULL, so that text is not measured.

- `SqlConnection`: `ConnectionString` (without the password after Open, unless Persist Security Info=true), `CreateCommand`,
  `BeginTransaction(level)` for ReadCommitted, RepeatableRead, Serializable: the server treats the three alike.
- `SqlCommand`: `ExecuteReader(CommandBehavior)` for Default, SingleResult, SingleRow, SequentialAccess, CloseConnection;
  `CommandTimeout` (kept, not used), `CommandType.Text`, `CreateParameter`, `Transaction`.
- Parameters: found by the name as it was given ("i" and "@i" are two names), `Clear`, `Contains`, by number,
  `ParameterName`, `SqlDbType`. Changed: until dev19 "i" was also found as "@i"; the real client says no.
- A value is converted to the SqlDbType as the client does it (`CilSqlConvert.cls`), with its exceptions; also Char, NChar,
  Money, SmallMoney, Real, SmallDateTime. Text and NText are refused: Ganger 0.1-dev11 drops the connection on them.
- `SqlDataReader`: `RecordsAffected`, `GetValues`, what a closed reader says, errors between and behind tables.
- `SqlException`: `Errors` (`SqlErrorCollection`, `SqlError`), `LineNumber`, `Server`, `Source`, `Procedure`. An unknown
  database is two errors, 4060 and 18456, as the client tells it.

## What dev19 adds: a connection of the machine's own, and connection strings

The seam ruled by lane clarify (REQ-00018099) and agreed with lane virtual-ad (REQ-00018129). The object in `sqlServers`
may answer `connectionFor(spec)`: a connection, or `.nil` (then `houseFor(server)` as before).

- spec: a Directory: server, database, user, password, windows, encrypt, timeout, provider ("System" or "Microsoft").
- the connection: `open`, `query(text)`, `execute(text, params)`, `begin`, `commit`, `rollback`, `close`.
  params: array of `.array(name, type, text or .nil)`; types sent: BIGINT, BIT, INT, NVARCHAR, DECIMAL.
  Date and uniqueidentifier parameters are refused by name over a connection.
- an answer: `~ok`, `~database`, `~results` (each `["columns"]` with `~name ~type`, `["rows"]`), `~counts`, `~errors`
  (`~number ~severity ~state ~message`). `.nil` from any call but `open` of a closed one: the line broke, 10054.
- each answer is kept and given again after a step back.
- Over a connection the count of MERGE cannot be told apart, and column types are what the answer names.

Connection strings are read with the keywords of AdSqlNet, with the exceptions measured on System.Data.SqlClient for
16 strings (csharp30); a keyword the client has and this does not read is refused by name. `ConnectionTimeout`.

## What dev18 adds: Guid, the provider's assembly, parameters made with new

- `System.Guid`: from a text, `Parse`, `TryParse`, `Empty`, `NewGuid`, `==`, `!=`, `Equals`, `CompareTo`, `ToString` with D, N, B, P.
  Refused by name: a text with `x` or `+`, a text whose exception was not measured, byte arrays, other formats.
- `typeof(SqlConnection).Assembly.GetName()`: Name and Version (4.6.1.6) of System.Data.SqlClient only.
- `new SqlParameter(name, value)` and `(name, SqlDbType [, size])`, `Parameters.Add(parameter)`, `Parameters[name].Value`.
- `SqlDataReader.GetGuid`, `GetFieldType`, `GetDataTypeName`; columns and parameters of type uniqueidentifier.
- The trial of mssql-front (without its first line, which also asks `Environment.Version`) runs to step 25 of 39 and
  stops at `new DataTable()`.

## What dev17 adds: NextResult, transactions of the client, parameters with a type

- `SqlDataReader.NextResult`.
- `SqlConnection.BeginTransaction()`, `SqlTransaction.Commit`, `Rollback`, `Dispose`, `SqlCommand.Transaction`, the
  constructor of a command with a transaction. Closing the connection loses an open transaction.
- `Parameters.Add(name, SqlDbType [, size])`, `.Value`, `.Size`, `.Precision`, `.Scale`, `Parameters[name]`, `Count`, for
  BigInt, Bit, DateTime, Date, DateTime2, Decimal, Float, Int, NVarChar, VarChar, SmallInt, TinyInt. The value must be of
  the type that goes with the SqlDbType: nothing is converted that was not measured.
- Still refused by name: isolation levels, save points, a transaction ended while a reader is open.

## What dev16 adds: the first slice of SqlClient

A program that uses `System.Data.SqlClient` or `Microsoft.Data.SqlClient` talks to Ganger (oorexx_mssqlshim 0.1-dev11)
in the same process. No socket is opened. The model is `src/CilSqlClient.cls`; it is loaded only when a program needs it,
and the package works without mssqlshim.

    house=.TSqlHouse~new(root)                  -- the host's database house
    r=.DotNetMachines~runProgram(bytes,args,"",limit,path,.nil,.nil,servers)      -- servers~houseFor(serverName) -> house or .nil
    .DotNetMachines~sqlServers=servers          -- or for every machine made after this
    door~sqlServers=servers                     -- or for the programs of one Windows machine of Steel Cage

- `SqlConnection`: new with a connection string, `Open`, `Close`, `Dispose`, `State`, `Database`, `DataSource`,
  `ServerVersion`, `ChangeDatabase`.
- `SqlCommand`: `CommandText`, `Connection`, `Parameters.AddWithValue`, `ExecuteNonQuery`, `ExecuteScalar`, `ExecuteReader`.
- `SqlDataReader`: `Read`, `FieldCount`, `HasRows`, `IsClosed`, `GetName`, `GetOrdinal`, the indexer, `GetValue`,
  `IsDBNull`, the typed getters, `Close`.
- `SqlException` (`Number`, `Class`, `State`, `Message`), `DBNull.Value`, `ConnectionState`.

What is different from a server:

- No password is checked. There is no login in the same process.
- A step back does not undo what was written to the database. What each request answered is kept beside the tape, so
  running forward again gets the same answer and does not run the SQL twice. This holds for the same machine object; if
  a different request is made after a step back, it is run against the database as it now is.
- A server name the host has no house for is refused by name. The real client raises error 53; that was not measured
  here, so it is not imitated.
- Refused by name (dev16; see above for what dev17 took off this list): async, `DataSet`, `SqlBulkCopy`, Entity Framework, `CommandType`,
  `GetSchemaTable`, `MultipleActiveResultSets`, columns of the types uniqueidentifier,
  binary, time and datetimeoffset, a `Guid` value.

The mssql-front lane's own trial program (39 steps) does not start: its first line asks the assembly of a type
(`typeof(SqlConnection).Assembly`), which is refused by name. With that line taken out, steps 1 to 6 print what the real
client printed, and step 7 is refused by name at `new Guid(...)`.

## What dev15 adds: delegates and lambdas

- `ldftn`, `ldvirtftn`; `Action`, `Func`, `Predicate`, `Comparison` and the delegate types of the program, generic ones too.
- Delegates of static, instance, virtual, interface and struct methods, of lambdas with and without captured variables, and
  of the modelled methods of another assembly (`Console.WriteLine`, `int.Parse`, `Math.Max`).
- `+=`, `-=`, `Delegate.Combine` and `Remove`, `==`, `!=`, `Equals`. A list of methods is called in order and the value of
  the last is the value. An exception ends the list. A list that is half way through is on the tape: it can be stepped back.
- Events of a program (`System.Threading.Interlocked::CompareExchange` of references) and the static `Object.Equals`.

Refused by name: the text of a delegate of a generic type, `GetHashCode`, `DynamicInvoke`, `BeginInvoke`, `Method`,
`Target`, `GetInvocationList`, `Combine` and `Remove` of two types of delegate, expression trees, and `List<T>` with a
delegate (`Sort(Comparison<T>)`, `ForEach`, `Find`, `FindAll`, `Exists`), `Int32.CompareTo`.

Autobuild runs the suite of this package alone: `integration.json` names the versions of `oorexx_asm_machine` (dev76)
and `oorexx_steel_cage_machines` (dev37) it is tested with.

## What dev14 adds: foreach over a System.Array, and one type against another

`tests/assemblies/csharp21.cs` prints the same on the chip as on .NET 8, 9, 10 and 11.

- **`foreach (Colour c in Enum.GetValues(typeof(Colour)))`** runs, and any other `foreach` over a `System.Array`:
  `GetEnumerator`, `MoveNext`, `Current`, `Reset` through `System.Collections.IEnumerator`. The enumerator is an object
  of the runtime's class `System.ArrayEnumerator`; where it stands is state of the heap, so a step back puts it back.
  `Current` gives a new box at every call. Its two exceptions (before the first element, after the last) are the
  runtime's.
- **`GetHashCode` of an enum of int16** is its number, negative ones too, on all four runtimes.
- **`Type.IsAssignableFrom`, `IsSubclassOf`, `IsInstanceOfType`** for the types whose base types are known.
  Measured: `IsSubclassOf(typeof(object))` of an *interface* is true. `int[]` also takes a `uint[]` and an array of an
  int enum, and `Animal[]` takes a `Dog[]`; that part is not modelled, and one array type against a different one is
  refused by name.
- Not in this version: the line end of a Windows machine and the time of a Steel Cage machine. Both wait for an answer
  of the lane steel-cage-machines (REQ-00017589, REQ-00017603).

## What dev13 adds: type objects, and the methods of Enum

Until dev12 a program that asked `typeof(Colour)`, `x.GetType()`, `Enum.Parse` or `HasFlag` was refused.
`tests/assemblies/csharp17.cs` (what programs do most), `csharp18.cs` (the less usual cases) and `csharp19.cs`
(every kind of value for `IsDefined` and `GetName`) print 283 lines; the chip prints what .NET 8, 9, 10 and 11 print.

- **A type object.** `typeof(T)` is `ldtoken` and `Type.GetTypeFromHandle`; `o.GetType()` gives the type an object
  was made as, of a boxed value the type of the value, of an exception the class that was thrown. There is one
  object for a type, as on the runtime, so `a.GetType() == typeof(Dog)` is a comparison of two references. It is an
  object of the heap, so a step back takes it away again. `CilAssembler` writes `ldtoken` of a type and of a field.
- **`System.Type`:** `Name`, `FullName`, `Namespace` (null for a type without one), `ToString`, `IsEnum`,
  `IsValueType`, `IsClass`, `IsInterface`, `IsArray`, `IsPrimitive`, `BaseType`, `GetElementType`, `==`, `!=`,
  `Equals`. For the types of the program (nested ones with `+`), the primitive types, `string`, `object`, arrays,
  `Decimal`, `DateTime`, `TimeSpan`, the exceptions of the base library, generic types by their names
  (``List`1[System.Int32]``).
- **`System.Enum`:** `Parse` and `TryParse` (with a type, and the generic forms; with and without regard to case),
  `IsDefined`, `GetName`, `GetNames`, `GetValues`, `GetUnderlyingType`, `ToObject`, `HasFlag`, `CompareTo`,
  `GetHashCode`, `ToString` with the formats `G`, `F`, `D`, `X`, and those formats in a hole of a text (`{0:D}`).
  For enums of all 8 integer types, with and without `[Flags]`, of the program and of the base library
  (`DayOfWeek`, `DateTimeKind`).
- **The FullName of a generic type is a personality.** It names the assembly of every type argument with its
  version, and that version is the version of the runtime: `typeof(List<int>).FullName` ends in
  `Version=8.0.0.0, ...` on .NET 8 and `Version=11.0.0.0, ...` on .NET 11. The chip gives the one of
  `program~runtime`. It is given when the arguments are types of the base library, and refused by name when one is a
  type of the program (it would name the program's own assembly and version).
- **Measured, and done the same way:**
  - `Enum.Parse` drops the white space *before* the text only. A text that begins with a digit or a sign is read as
    a number of the enum's own type; one that does not fit is an `OverflowException` with the text of that type
    ("...for an unsigned byte."), so `Parse<Small>("300")` and `Parse<U8>("-1")` overflow. Names stand between
    commas, each without the white space around it. The exception names the text without its leading white space:
    `Parse("  A , Zed  ")` says `Requested value 'A , Zed  ' was not found.`
  - White space is what `Char.IsWhiteSpace` says: a no-break space and an em space are, U+001F is not.
  - Without regard to case the first name in the order of the values wins: for `enum Case { aa = 1, AA = 2, Aa = 3 }`
    every spelling gives `aa`.
  - `CompareTo` of an enum of a small integer gives the difference (`F.Neg.CompareTo(F.A)` is -129), of int32 and
    larger -1, 0 or 1.
  - `Enum.IsDefined(type, value)` takes a value of that enum, a name, or an integer of exactly the enum's type; an
    int64 for an enum of int32 is an `ArgumentException`, another enum is a second one, a float is an
    `InvalidOperationException` ("Unknown enum type."). `Enum.GetName` is laxer: any integer, and a value of *any*
    enum, by its number at 64 bits with its sign, so `GetName(typeof(U64), -1)` is the name of the highest value.
  - `new Colour[2].GetType()` is `Colour[]`, not `Int32[]`: an array of an enum keeps integers here, and what it
    was made as is kept beside it (heap key `ET.n`).
- **Not guessed:** upper and lower case beyond ASCII. `Parse("...", true)` decides by the ASCII letters; where a text
  and a name of the same length differ in a letter that is not ASCII, the call is refused by name. A type of another
  assembly that this flavour does not know (`Guid`) has its names; whether it is a value type is refused.
  `GetMethod` and the rest of reflection are refused by name.
- **Part K of the witness** writes a C# program, since this flavour reads an enum from a compiled assembly only:
  the facts of 45 types, and random operations on 11 enums. It needs a C# compiler (see below).
- **Found on the way.** `box [mscorlib]System.Double` in a source left the float unboxed: the assembler knew the
  integer types by their class names and not `Single` and `Double`. Put right. The mutation helper of this lane
  reported every planted defect as caught when it was started without the path of ooRexx; it now sets its own path
  and first proves that an unchanged copy passes.
- Not in this version, though asked for: the line end of a Windows machine (CR LF) and the time of a Steel Cage
  machine for `DateTime.Now`. Both wait for an answer of the lane steel-cage-machines (REQ-00017589, REQ-00017603).

## What dev12 adds: the methods of string, char and StringBuilder

Until dev11 a string could be joined, compared and measured, and little else. `tests/assemblies/csharp16.cs` prints 48
lines (a small CSV read and summed, a title put in capitals, a path taken apart, and every method below); the chip
prints what .NET 8, 9, 10 and 11 print.

- **`string`:** `Substring`, `IndexOf` and `LastIndexOf` (a char or a text, from an index), `Contains`,
  `StartsWith`, `EndsWith`, `Replace`, `Trim`, `TrimStart`, `TrimEnd` (white space or given chars), `PadLeft`,
  `PadRight`, `Insert`, `Remove`, `ToUpper`, `ToLower`, `Split` (by a char, by several, by a text, at white space,
  with a count, with `RemoveEmptyEntries` and `TrimEntries`), `string.Join` (arrays of strings and of objects, lists
  of anything, strings one by one), `ToCharArray`, `new string(char, n)`, `new string(char[])`, `string.Empty`,
  `IsNullOrEmpty`, `IsNullOrWhiteSpace`, `Equals` (also `Ordinal` and `OrdinalIgnoreCase`), `CompareOrdinal`.
- **`char`:** `IsDigit`, `IsLetter`, `IsLetterOrDigit`, `IsUpper`, `IsLower`, `IsWhiteSpace`, `IsPunctuation`,
  `ToUpper`, `ToLower`, `GetNumericValue`. **`StringBuilder`:** `Append` of everything, `AppendLine`, `AppendFormat`,
  `Insert`, `Remove`, `Replace`, `Clear`, `Length` (read and set), the indexer, `ToString`. `Array.Reverse`.
- **Indexes count UTF-16 code units,** as on the runtime. The heap keeps UTF-8; `CilStrings.cls` turns a text into its
  code units, works there, and turns the result back. `"Zoë €5 😀!"` has length 10.
- **The exceptions have the texts of the runtime,** also the second line some have (`Actual value was -1.`).
- **What the culture of a machine would decide is not guessed.** The runtime compares by culture in
  `IndexOf(string)`, `StartsWith(string)`, `EndsWith(string)`, `Compare` and `CompareTo`. For texts of plain ASCII the
  first three give what the plain comparison gives, and are done; other texts are refused by name. `Compare` and
  `CompareTo` are done for texts of a-z and 0-9, as `Sort` is. Upper and lower case, and the tests of a char: ASCII.
- **Measured:** `CompareOrdinal("ab", "a")` is 98 and `CompareOrdinal("BBb..a", "BB")` is 4. The runtime compares
  the first code unit, then the second, then two at a time while the shorter text lasts, and a text that has ended
  counts as a zero there; when nothing differs it gives the difference of the lengths. Done the same way.
  And it is a personality: `CompareOrdinal("abcd", "abc")` is 100 on .NET 8, 9 and 10, which look one code unit past
  the end of a shorter text of odd length, and 1 on .NET 11, which stops there.
  A `Split` with a count and `RemoveEmptyEntries` passes over empty entries before the last one. `Split()` of
  `" a  b "` gives 5 parts.
- **A StringBuilder is state:** its text is a key of the heap, so a step back takes the last `Append` away.
- **Part J of the witness:** random operations on short random texts of a small alphabet, indexes inside, at the end
  and outside. The rules above came from it, on the last runs before the push: one case in 2500 each, on .NET 9, 10 and 11. 4600
  cases on .NET 8 and 2500 on .NET 11 had shown nothing. Rare cases need many runs on every runtime.
- Not in this version, though announced for it: `Enum.Parse`, `HasFlag`, `GetType`. They need type objects
  (`typeof`), which is a piece of its own; it is next.

## What dev11 adds: DateTime, TimeSpan and a clock that belongs to the machine

`tests/assemblies/csharp15.cs` prints 92 lines (the parts of a date, days and months added, differences, 30 formats,
`Parse`, the exceptions, an age, the working days of a month, dates in a list and as keys of a dictionary). The chip
prints what .NET 8, 9, 10 and 11 print; the four agree.

- **A `DateTime` is its ticks** (100 nanoseconds since 1 January of the year 1) and a kind; a `TimeSpan` is ticks
  with a sign. `CilDateTime.cls` does the calendar with whole numbers.
- **The clock.** `DateTime.Now`, `UtcNow` and `Today` do not read the computer while a program runs. The clock is
  state of the surroundings: the host sets it (`machine~environment~clock = "2026-12-31T06:45:00"`,
  `.DotNetMachines~clock = ...` for every machine made after, the last argument of `runProgram`, `--clock`), or it is
  taken from the computer once, at the first reading. Every reading moves it on by one millisecond. So a run can be
  repeated to the letter, and a step back puts the clock back. The machine has no time zone: local time is UTC.
- **Measured, and not what one would write from memory:**
  - A `double` added to a date goes through float64 and is cut, not rounded: `AddSeconds(0.0006)` adds 5999 ticks;
    `AddHours(1.0 / 3)` adds exactly 20 minutes, because the product rounds up as a float first. The same for
    `TimeSpan.FromSeconds(1.23456789)`, which is `00:00:01.2345678`. Done here step for step with `AsmFloat`.
  - `TotalDays` and its kin are one conversion and one division in float64.
  - Personality: `AddDays(double.NaN)` (and the other units) throws on .NET 8 and gives the date back unchanged on
    .NET 9, 10 and 11. The runtime casts the NaN to a whole number, and that cast is what changed in .NET 9 (dev8).
    Part I found it; the four runtimes had agreed on all 92 lines of csharp15.cs.
  - A month added stops at the end of the month: 31 January plus 1 month is 28 February.
  - The texts are those of the culture without a country: `12/31/2026 06:45:07`, `Thursday, 31 December 2026`.
- **Modelled:** the constructors (date, time, milliseconds, ticks, kind), the parts (`Year` to `Millisecond`,
  `DayOfWeek`, `DayOfYear`, `Date`, `TimeOfDay`, `Ticks`, `Kind`), `AddDays` to `AddMilliseconds`, `AddMonths`,
  `AddYears`, `AddTicks`, `+ -` with a `TimeSpan`, the difference of two dates, the comparisons; `ToString()`, the
  standard formats `d D t T g G f F s o u M Y R`, custom formats of `y M d H h m s f t K` with text between;
  `Parse` and `TryParse` of six forms; `DaysInMonth`, `IsLeapYear`, `MinValue`, `MaxValue`. `TimeSpan`: the
  constructors, `FromDays` to `FromMilliseconds`, the parts, `Total...`, `+ -`, `Duration`, the comparisons, its
  text. `DayOfWeek` and `DateTimeKind` are written by name. Dates and time spans in a box, a field, a list (`Sort`,
  `Contains`), and as keys of a dictionary (decimals too, from this version).
- **Refused by name:** `Parse` of a text with a month by name, AM or PM, or a time zone; `ParseExact`; the formats
  `z`, `F` (custom), `g` (era); `TimeSpan.ToString(format)`; time zones (`ToLocalTime`, `ToUniversalTime`,
  `DateTimeOffset`); `Stopwatch`.
- **Part I of the witness:** random dates by their ticks, a double added in every unit, months and years added, 12
  formats, differences, `TimeSpan.From...` of a double, `Total...` to the bit.

## What dev10 adds: decimal

`decimal` of C# runs: money as programs keep it. `tests/assemblies/csharp14.cs` is a program of 81 lines of output
(a bill with VAT, a sum split in three, interest by the year, and every rule below); the chip prints what the .NET
runtime prints, as each of .NET 8, 9, 10 and 11.

- **What a decimal is.** A sign, a whole number below 2**96 and a scale from 0 to 28. The scale is kept, as on the
  runtime: `1.10m + 1.1m` is `2.20`, `1.00m * 1.00m` is `1.0000`. `CilDecimal.cls` does the arithmetic on the whole
  numbers of Rexx, so a result is exact before it is rounded once, a tie to the even digit.
- **Every rule was measured first; these are the ones no reading gives:**
  - A division that comes out even keeps the difference of the scales (`6.0m / 2` is `3.0`, `1.00m / 1` is `1.00`).
    One that does not is worked out to as many digits as fit, and then every zero at the end goes, also after
    rounding (`1m / 8` is `0.125`; a quotient that rounds to nothing is plain `0`).
  - A product of zero keeps the sum of the scales when both numbers are below 2**32 (`0.0m * 0.00m` is `0.000`) and
    is plain `0` when one is larger. The runtime has a short way and a long way, and they differ there.
  - `a % b` with a smaller `a` gives `a` back with its own scale; otherwise the result has the larger scale.
  - What does not fit 96 bits gives up digits, rounded to even: the largest decimal less `0.5` ends in 4.
    When no digit is left to give: `OverflowException`.
  - `Math.Round` goes to even; the `F` and `N` formats go away from zero (`2.345m` is `2.34` and `2.35`).
  - `-0.0m` is written `0.0`.
- **Personality: decimal and float.** .NET 8, 9 and 10 bring a `double` to 15 digits (a `float` to 7) on its way to a
  decimal, and go back with three roundings. .NET 11 takes the exact value of the float, and rounds once on the way
  back. So `(decimal)0.1` is `0.1` on the first three and `0.1000000000000000055511151231` on .NET 11, and
  `(double)(1m / 3)` is `0.33333333333333337` and `0.3333333333333333`. The chip gives what the runtime it is run
  as gives; both ways were checked with random floats.
- **Modelled:** the constructors (also from the four `int` of `GetBits`), `+ - * / %`, `++ --`, negation, the six
  comparisons, `Equals`, `CompareTo`, `Compare`; from and to every integer type, `double` and `float`;
  `Math.Round` (digits, `MidpointRounding`), `Floor`, `Ceiling`, `Truncate`, `Abs`, `Max`, `Min`, `Sign` and the same
  of `decimal`; `Parse`, `TryParse`, `Convert.ToDecimal`, `Convert.ToInt32(decimal)`; `ToString()`, `ToString("F2")`,
  `"N2"`, in a hole of a text with a width; `Zero`, `One`, `MinusOne`, `MaxValue`, `MinValue`; a decimal in a box, a
  field, an array, a `List<decimal>` (also `Sort`, `Contains`, `IndexOf`), a `Dictionary<string, decimal>`.
- **Refused by name:** `GetHashCode`, the formats other than F and N (`C` needs a culture), `Sort` of a list that has
  two equal decimals written differently (1.5 and 1.50: the runtime's sort does not lay down which comes first).
- **Part H of the witness:** random operations on decimals given by their 96 bits, sign and scale, values at the
  edges among them. It found three of the rules above (the zero product, the zeros after a rounded division, the
  remainder of a smaller dividend) and two of the .NET 11 conversion; csharp14.cs alone had passed without them.

## What dev9 adds: the functions of Math, correctly rounded

`Math.Pow`, `Exp`, `Log`, `Log2`, `Log10`, `Sin`, `Cos`, `Tan`, `Asin`, `Acos`, `Atan`, `Atan2`, `Sinh`, `Cosh`, `Tanh`,
`Asinh`, `Acosh`, `Atanh`, `Cbrt` and `Math.Log(a, newBase)` run, and the same of `MathF` on `float`. Until dev8 they
were refused: the .NET runtime takes them from the C library of the machine, and no standard lays down their last bit.

- **What the chip gives is the correctly rounded result:** the float that is nearest to the true value of the
  function, a tie to the even one. That is one answer on every machine. It is worked out in the decimal arithmetic of
  Rexx (`CilMath.cls`); no C library is called.
- **Class: permitted variation.** A runtime may give the float beside this one, and the .NET runtime on Linux x64
  (glibc 2.39) does for some functions. Example: `Math.Cbrt(27)` is `3` here; .NET 8, 9, 10 and 11 on that machine
  print `3.0000000000000004`. Part G of the witness counts it. One run against .NET 8.0.34 (seed 77: the special
  cases and 6000 random calls; "beside" is one float away, "further" is 2 to 4):

  | float64 | calls | beside | further | | float32 | calls | beside |
  |---|---|---|---|---|---|---|---|
  | `Cbrt` | 217 | 107 | 3 | | `Atan2` | 692 | 44 |
  | `Acosh` | 249 | 44 | 0 | | `Acosh` | 121 | 21 |
  | `Sinh` | 201 | 28 | 0 | | `Asinh`, `Log10` | 129, 162 | 19, 19 |
  | `Asinh` | 213 | 27 | 0 | | `Atanh` | 125 | 14 |
  | `Atanh` | 223 | 27 | 0 | | `Sinh` | 129 | 12 |
  | `Tanh` | 247 | 25 | 0 | | `Tanh` | 138 | 11, and 1 further |
  | `Log10` | 229 | 17 | 0 | | `Cosh`, `Tan` | 127, 141 | 10, 8 |
  | `Cosh` | 227 | 9 | 0 | | `Cbrt`, `Acos`, `Asin`, `Log2` | 132, 140, 122, 124 | 6, 6, 5, 5 |
  | `Pow`, `Exp`, `Log`, `Log2`, `Sin`, `Cos`, `Tan`, `Asin`, `Acos`, `Atan`, `Atan2` | all | 0 | 0 | | `Atan`, `Cos`, `Log` | 121, 124, 136 | 3, 2, 1 |

  In the runs against .NET 9, 10 and 11 (seeds 78, 79, 80; 2500 random calls each) `Tan` of float64 was one float
  away twice of 105 calls, `Asin` once of 123 and `Pow` once of 656. The C library decides this, not the version of
  .NET: the four runtimes ran on one machine. No result was more than 4 floats away, and the witness reports a
  difference if one is.
- **The special cases are exact** (class Exact): a NaN, an infinity or a zero going in or coming out, and what is
  outside the domain. 3068 of them are the same to the bit on the chip and on the four runtimes
  (`tests/math_laid.net8`, `tests/math_laid.net10`). `Pow(NaN, 0)` is 1, `Pow(-1, infinity)` is 1,
  `Atan2(infinity, infinity)` is pi/4, `Log(-1)` is NaN.
- **One thing depends on the runtime personality:** `MathF.Log` and `MathF.Log2` of a number below zero give the
  NaN without the sign bit on .NET 8 and 9 and the NaN with it on .NET 10 and 11. The text is `NaN` on all; the bits
  differ, and the chip gives the bits of the runtime it is run as.
- **How.** The value is worked out with 70 digits and a bound for its error. If the value less the bound and the
  value plus the bound round to the same float, that is the result; if not, 60 digits more are taken. It ends,
  because the true value is never half-way between two floats: where a result can be a fraction of whole numbers
  (`Pow` of a whole power, or of a square to a power with halves) it is worked out with whole numbers and no error.
  `Math.Sin(1e22)` takes pi with as many digits as the argument has. A call costs about 1 ms.
- **Checked against a witness that shares no code:** mpmath 1.3.0 worked out 3000 calls with 700 bits
  (`tests/math.txt`, made by `tests/witness/math_reference.py`); 25,500 more with other seeds were run here. All agree.
- Also new: `MathF.Sqrt`, `Abs`, `Floor`, `Ceiling`, `Truncate`, `Round`, `Max`, `Min`, `Sign`;
  `BitConverter.DoubleToInt64Bits`, `Int64BitsToDouble`, `SingleToInt32Bits`, `Int32BitsToSingle`;
  `Math.Sign(NaN)` throws `ArithmeticException`, as the runtime does.
- `tests/assemblies/csharp13.cs`: 103 lines, each with the bits of the result, the same on the chip and on
  .NET 8, 9, 10 and 11. With the argument `beside` it prints four calls where the runtime on Linux is one float away.

Why not a second profile that gives what the C library of one machine gives: that would mean copying the errors of
one version of glibc into the chip, and a program would then print one thing here and another on Windows or ARM
anyway. One defined answer and a count of where a host differs says more.

## What dev8 adds: nothing that can be laid down is refused

Until dev7 the chip refused what ECMA-335 leaves open. That mixed up two things: "the standard does not say" and
"it cannot be said". From dev8 every behaviour is in one of four classes (after a note of ChatGPT that Tom Dyer
passed on, 31 December 2026):

| class | meaning | here |
|---|---|---|
| Exact | one answer; the chip must give what the reference runtime gives | arithmetic, text of numbers, exceptions, collections, shifts, the name of an enum value |
| Personality-dependent | each .NET runtime lays it down, and they differ; the chip gives what the runtime it is run as gives | a cast of a float to an integer that cannot hold it; a `double` made a `decimal` and back (dev10) |
| Permitted variation | several answers are valid and the chip gives one, said in the documents | the last bit of `Math.Pow`, `Sin`, `Log` and the like (dev9: correctly rounded); `Array.Empty<T>()` is a new array each time; `beforefieldinit` |
| Unimplemented | not written yet; refused by name (`NOT_MODELLED`) | delegates, and the rest of "Not yet" |

- **The runtime personality.** A program is run as a .NET runtime: 8, 9, 10 or 11. Without a choice it is the runtime
  the assembly was made for (the version of `System.Runtime` it refers to); source is run as .NET 8.
  `rexx cil.rex run p.dll --runtime 11`, `.DotNetMachines~runtime = 11`, the last argument of `runProgram`, or
  `machine~program~runtime = 11`. `runProgram` says which it was: `r["runtime"]` is `net8-x64`, `net9`, `net10`, `net11`.
- **A cast of a `double` or `float` that does not fit** is what that runtime gives, measured on .NET 8.0.34, 9.0.23,
  10.0.16 and 11.0.1 (`tests/assemblies/csharp11.cs`, one file of results for each):

  | | `(int)3e9` | `(uint)-3.99` | `(byte)300.7` | `(int)NaN` |
  |---|---|---|---|---|
  | .NET 8 on x64: what the processor gives | -2147483648 | 4294967293 | 44 | -2147483648 |
  | .NET 9 and 10: int, uint, long, ulong stop at their ends | 2147483647 | 0 | 44 | 0 |
  | .NET 11: the small types stop at their ends too | 2147483647 | 0 | 255 | 0 |

  `conv.ovf` throws `OverflowException` on all of them, as before.
- **A shift by the width of the value or more** takes the amount modulo the width, as the runtime does (all four).
- **An enum value that several names have** is written with the name the runtime writes. That name looks arbitrary
  and is not: the runtime sorts the names by value with a sort that does not keep equal values in order, and then
  takes the first for up to 32 names, searches by halves for more, and takes the last for `[Flags]`.
  `CilProgram~enumSorted` does the same sort. 47 enums with 2 to 100 names print the same 54 lines on the chip and
  on all four runtimes (`csharp12.cs`).
- The text of `nint` and `nuint`.
- No `UNDEFINED_RESULT` is left in the chip.

Done in dev9 from the same note: `Math.Pow`, `Sin`, `Log`, `Exp` and the others as correctly rounded results.
Done in dev10: `decimal`. Done in dev11: `DateTime` with the clock of the machine it runs in. Still to come from it:
`Enum.Parse`, `HasFlag`, `GetType`.

## What dev7 adds

- **Floating point.** `float` and `double` of C#: the 14 instructions that waited (`ldc.r4`, `ldc.r8`, `conv.r4`,
  `conv.r8`, `conv.r.un`, `ckfinite`, `ldind`, `stind`, `ldelem` and `stelem` of r4 and r8), and floats in `add`,
  `sub`, `mul`, `div`, `rem`, `neg`, every comparison and branch, `conv` to the integers, `box`, arrays, fields.
  A float is its IEEE 754 bit pattern. The arithmetic is `AsmFloat.cls` of `oorexx_asm_machine`, required as it is
  and not copied; `CilFloat.cls` adds what the CLI needs beyond it. Exact to the last bit: 10,000 random operations
  on bit patterns (NaN, infinities, zeros, denormals among them) print the same on the chip and on the .NET runtime.
- **What was measured on the runtime first, and is not what the standard alone says:**
  two `float32` are added as `float32` (16777216f + 1f is 16777216); `ckfinite` throws `OverflowException`;
  the text of a float is the shortest that gives it back, written plain when at most 17 digits (float32: 9) stand
  before the point and at most 3 zeros behind it, else as `1.5E+17`; of two shortest texts that are as near, the one
  with the even last digit; `-0` is written `-0`; the `F` format rounds the exact value, a tie to the even digit
  (`0.125.ToString("F2")` is `0.12`, `2.5.ToString("F0")` is `2`).
- **`conv` of a float that does not fit the integer** was `UNDEFINED_RESULT` in dev7; from dev8 it is what the
  runtime it is run as gives (see above). `conv.ovf` throws `OverflowException`, as the runtime does.
- **The base library for numbers** (`CilNumbers.cls`): `Math.Sqrt`, `Abs`, `Floor`, `Ceiling`, `Truncate`, `Round`,
  `Max`, `Min`, `Sign`; `double.Parse`, `TryParse`, `IsNaN`, `IsInfinity`, `Equals`; `int.TryParse`, `long.Parse`,
  `long.TryParse`; `Convert.ToInt32(double)`, `ToDouble`, `ToInt32(string)`; `ToString("F2")`, `"N2"`, `"D5"`, `"X4"`;
  in a hole a width and a format: `{x,8:F2}`, also in `String.Format`. Lists of floats sort as `Double.CompareTo` says.
- **Refused by name, on purpose:** `Math.Pow`, `Sin`, `Cos`, `Log`, `Exp` and the like. The runtime takes them from
  the C library of the machine, and their last bit is laid down nowhere; a result here would be a guess.
  (From dev9 they give the correctly rounded result: see above.)
- **The names of enum values.** `Console.WriteLine(Colour.Green)` writes `Green`: the names and values are read from
  the Constant table of the assembly, `[Flags]` from its attributes. A value without a name is its number; a
  `[Flags]` value is its names (`Read, Exec`). Enums as keys of a dictionary. One case is refused by name: a value
  that two names have, because the runtime does not lay down which it writes. (From dev8 it is written as the
  runtime writes it.)
- **In source too:** `ldc.r8 2.5`, `float64`, `float32`; `examples/circle.il`.
- `tests/assemblies/csharp9.cs`: 138 lines of output, the same on the chip and on the .NET runtime.
  `csharp10.cs` runs one case at the edge per argument: 18 are refused by name, 2 give what the runtime gives.
- 206 of 219 instructions are modelled. The 13 that are not: `unbox`, `sizeof`, `cpblk`, `initblk`, `localloc`,
  pointers to methods (`ldftn`, `ldvirtftn`, `calli`, `jmp`), typed references and `arglist`.

Numbers are written as the culture without a country writes them (a point, `Infinity`, `NaN`). A Windows machine set
to another culture would write `0,5`; the chip has one culture.

## What dev6 adds

- **Structs.** A value type of a program is a value: `CilStruct`, which never changes. A copy is the same object until
  one of the two is changed, and a change stores a new struct where the old one was, so a struct in a struct, in an
  object, in an array, in a box or in a list goes back on the tape like an integer. Fields through pointers (`ldflda` on
  a pointer to a struct is a place inside it), `newobj` of a struct, methods that get a pointer to the value, a struct by
  value and by `ref`, `initobj`, `ldobj`, `stobj`, `cpobj`, `box`, `unbox.any`, `constrained.`, a struct that has an
  interface. In source too: `examples/points.il`.
- **Enums** of a compiled program, with the integer type they are kept as (`byte`, `int`, `long`): values, comparisons,
  `switch`, arrays, fields, casts.
- **`List<T>`**: `Add`, `Insert`, `RemoveAt`, `Remove`, `Clear`, `Contains`, `IndexOf`, `Count`, the indexer, `Sort` of
  integers and of plain texts, `Reverse`, `ToArray`, `foreach`. **`Dictionary<K,V>`** with keys that are integers, char,
  bool or string: `Add`, the indexer, `ContainsKey`, `TryGetValue`, `Remove`, `Clear`, `Count`, `foreach` over
  `KeyValuePair<K,V>`. They are kept by the surroundings, and what they hold is state of the heap on the tape.
  Read from the output of the .NET runtime, not assumed: the text of every exception, the order of a dictionary after
  `Remove` (the slot freed last is used first), and which changes end a running `foreach` (for a list every change, also
  `list[i] = v`, `Sort` and `Clear`; for a dictionary a new key, and not `Remove`, `Clear` or a new value for a key).
- **Texts with holes.** `$"{count} items"` of C# (`DefaultInterpolatedStringHandler`) and `String.Format` with `{0}`
  holes. `Array.Empty<T>()`.
- **Generic names are read** from an assembly: `List`1<int32>`, a `MethodSpec`, the type arguments. Generic classes and
  methods *of a program*: from dev23.
- `tests/assemblies/csharp6.cs` and `csharp7.cs`: 55 lines of output, the same on the chip and on the .NET runtime.
  `csharp8.cs` runs one case at the edge per argument: 9 are refused by name, 2 give what the runtime gives.
- 192 of 219 instructions are modelled. The 27 that are not: floating point (14 with `ckfinite`), `unbox`, `sizeof`,
  `cpblk`, `initblk`, `localloc`, pointers to methods (`ldftn`, `ldvirtftn`, `calli`, `jmp`), typed references and
  `arglist`.

Limits of dev6, each refused by name when a program reaches it (the text of an enum value and a hole with a width
or a format came in dev7): `Sort` of texts with anything but a-z and 0-9 (the runtime sorts by the culture of the machine); a hole
with a width or a format (`{0,5}`, `{0:X}`); dictionary keys of other types; `Contains` on objects with their own
`Equals`; collections through their interfaces (`IEnumerable<T>`), `AddRange`, `Keys`, `Values`, LINQ; enums in source.

## What dev5 adds

- **Exceptions.** `throw`, `rethrow`, `leave`, `endfinally`, `endfilter` and the exception clauses of a method: catch by
  class, filter, finally, fault. The two passes of ECMA-335 I.12.4.2: the search for the handler upward through the
  methods that are running (a filter is asked by running it), then the finally and fault blocks on the way, the
  innermost first, and the frames between are left. All of it is state on the tape: a step back from inside a handler
  is back before the throw.
- **What the chip itself throws is an object now**: division by zero, overflow, a null reference, an index out of range,
  a failed cast. A program catches it and reads its `Message`, which is the text of the .NET runtime.
- **The exception classes of the base library**: `Exception`, `SystemException`, `ArgumentException`,
  `ArgumentNullException`, `InvalidOperationException` and 15 more, with their constructors, `Message` and
  `InnerException`. A program's own exception classes come from them.
- **An exception that no handler takes** ends the run as before, and as on the runtime no finally block runs for it.
- **In source too:** `.try { } catch Type { } finally { }` in the assembler; `examples/safe.il`.
- `tests/assemblies/csharp5.cs`: 18 kinds of exception caught and their messages printed, nested try blocks, a filter
  (`when`), `throw;`, `finally` with `continue`, a class of its own. The chip prints what the .NET runtime prints.
- 188 of 219 instructions are modelled. The 31 that are not: floating point (13), value types and blocks of memory
  (`ldobj`, `stobj`, `cpobj`, `initobj`, `unbox`, `sizeof`, `cpblk`, `initblk`, `localloc`), pointers to methods
  (`ldftn`, `ldvirtftn`, `calli`, `jmp`), typed references and `arglist`.

## What dev4 adds

- **Objects of the classes of a program.** `newobj` and constructors, fields (`ldfld`, `stfld`, `ldflda`), static fields
  (`ldsfld`, `stsfld`, `ldsflda`), the initializer of a class (`.cctor`) run once before the first use, `callvirt` with the
  method of the class of the object (overrides, `newslot`, methods of an interface), `isinst` and `castclass`.
- **Boxes.** `box` and `unbox.any` of integers, bool and char.
- **Text from values**, as C# writes `"n = " + n`: `ToString()` of the integer types, bool, char and of any object;
  `String.Concat` of objects and of arrays; `Console.WriteLine(object)`. Where the surroundings make a text of an object
  of the program, its own `ToString` runs first, as a method of the program on the tape.
- **In source too.** The assembler reads `.class ... extends ... implements ...`, `.field`, virtual and abstract methods,
  `.ctor` and `.cctor`. `examples/shapes.il` runs here and on the .NET runtime with the same output.
- `tests/assemblies/csharp4.cs`: an interface, an abstract class, overrides, properties, static fields, a `foreach`,
  `is`, `as`, a cast, a box. The chip prints what the .NET runtime prints.
- 182 of 219 instructions are modelled.

## What dev3 adds

- **The chip is a processor of the Windows machines of Steel Cage.** `oorexx_steel_cage_machines` 0.1-dev25 gave them a
  program door. `src/SteelCageDotNet.cls` has `WinDotNetDoor`, which plugs in with one line:
  `machine~world~programs = .WinDotNetDoor~new`. Then `C:\tools\app.exe one two` typed at the virtual PowerShell runs a
  real .NET program: its output goes down the pipeline, what `Main` returns is `$LASTEXITCODE`, and an exception that no
  handler takes writes the runtime's first line to the error stream and ends with -532462766, as on Windows.
  A program that is not .NET, and a library, go on to the plain refusal of the machine.
- **Arguments.** `Main(string[] args)` gets them: `rexx cil.rex run p.dll -- one two`, or the last argument of `build`,
  `load` and `image`.
- **For a host:** `.DotNetMachines~runProgram(bytes, arguments, input, limit)` gives status, output, exit code, and for an
  unhandled exception its name and the line the .NET runtime writes.
- `String.op_Equality` and `op_Inequality` (`a == "text"` in C#).

## What dev2 adds

- **Compiled assemblies.** `CilImage` reads a PE file as ECMA-335 Partition II describes it: the headers and sections,
  the CLI header, the metadata root and its streams, all 38 tables of II.22 with their index widths, signatures,
  method bodies with the tiny and the fat header, the signature of local variables, the #US heap, the data of fields.
  It gives the same program as the assembler. A method lies in memory at its relative virtual address.
- **Programs of the C# compiler run.** `tests/assemblies/csharp1.cs` and `csharp2.cs` were compiled by Microsoft's C#
  compiler; the chip prints what the .NET runtime prints for them and ends with the same exit code.
- **For that:** `ldelema` (a pointer to an element of an array, `ref v[j]`), `ldtoken` of a field with data and
  `RuntimeHelpers.InitializeArray` (`int[] v = { 9, 3, 7 }`), `String.get_Chars` (`s[i]`), `Object..ctor`.
- 171 of 219 instructions are modelled.

## What dev1 does

- **The published set.** All 219 instructions of Partition III are in `isa/cil.isa` with their opcode, the kind of
  their operand and what they take from and leave on the stack. The assembler writes from it and the chip reads from it.
- **Modelled when it runs** (169 of 219 in dev1, `rexx cil.rex modelled` lists the rest): constants, arguments and local
  variables, the evaluation stack, all integer arithmetic on int32, int64 and native int with its unsigned and checked
  forms, shifts, conversions, comparisons, every branch and `switch`, `call` and `ret` between methods of the program,
  `tail.`, managed pointers to arguments and local variables (`ldloca`, `ldarga`, `ldind`, `stind`, a parameter of type
  `int32&`), `ldstr`, arrays of integers, of bool, of char and of references (`newarr`, `ldlen`, `ldelem`, `stelem`),
  `call` and `callvirt` of the methods of the base library that `CilConsole` has, the prefixes and where they may stand.
- **Taken back.** Everything is state of a module and changes through `set()`: the stack, the frames, the local
  variables, the objects of the heap, what was printed, a prefix that waits. A step back removes the object that the
  step made and the line that it wrote.
- **Refused by name, never guessed.** `NOT_MODELLED` for what is published and not done yet. `UNDEFINED_RESULT` where the
  standard leaves a result unspecified (a shift by 32 or more). `STACK_UNDERFLOW`, `STACK_OVERFLOW` (deeper than
  `.maxstack`), `BAD_RETURN`, `BAD_BRANCH` (out of the method, or into the middle of an instruction), `BAD_STACK_TYPES`,
  `UNINITIALISED` (a local variable without `.locals init`), `DANGLING_POINTER`, `BAD_PREFIX`, `FELL_OFF_METHOD`.
- **Exceptions of the CLI.** `System.DivideByZeroException`, `OverflowException`, `IndexOutOfRangeException`,
  `NullReferenceException`, `StackOverflowException` and those of the base library are thrown where the standard says.
  One that no handler takes ends the run as `UNHANDLED_EXCEPTION` and names the exception.

## Not yet

Time zones. Of `Math`: `IEEERemainder`, `FusedMultiplyAdd`, `Round` with digits or a mode,
`SinCos`, `ScaleB`, `BigMul`, `DivRem`, `Clamp`.
Reflection beyond the names, the kind and the base types of a type (`GetMethod`, attributes). One array type
against another in `IsAssignableFrom`. `ObservableCollection`, `Immutable...`. `localloc` and unmanaged pointers. `calli`, `ldtoken` of a method.
Of SqlClient everything outside the first slice (above).
The text of an exception as `ToString` gives it has its class and its message here; the runtime adds the lines of a
stack trace.
The assembler does not write a PE file. A garbage collector: an object stays. Freezing a machine (`AsmState`) with a heap.

## Evidence

`sh run_tests.sh [opcode.def [dotnet-root]]`

| what | against | result |
|---|---|---|
| `tests/test_cil.rex`: 435 checks | this package | 435 pass |
| `tests/test_image.rex`: 132 checks on 34 assemblies that ilasm and the C# compiler wrote | their output on the .NET runtime | 132 pass |
| `tests/test_math.rex`: 3000 calls of the 19 functions, float64 and float32 | mpmath 1.3.0 with 700 bits (`tests/math.txt`) | 3000 pass |
| the same 3000 with the error taken as 10**38 times larger, so that more digits are needed 207 times | the same | 3000 pass |
| `tests/test_math.rex`: 3068 special cases, run as .NET 8, 9, 10 and 11 | what the runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 gave (`tests/math_laid.net8`, `.net10`) | 3068 pass, each |
| `tests/test_door.rex`: 23 checks, the chip plugged into a Windows machine | `PsShell.cls` of oorexx_steel_cage_machines 0.1-dev37, as it is | 23 pass |
| `tests/witness/opcodes.rex`: name, opcode, kind of operand and stack use of all 219 instructions | `opcode.def` of the .NET runtime (dotnet/runtime, MIT) | 0 unexplained, 2 explained |
| `tests/witness/real_dotnet.rex` A: the 185 programs of `tests/answers.txt` | ilasm 8.0.0 and the .NET runtimes 8.0.34, 9.0.23, 10.0.16, 11.0.1, each in turn | 0 differences |
| B: the 36 programs of `tests/exceptions.txt` end with the same exception | the same | 0 differences |
| C: random operations on int32 and int64, shifts beyond the width among them: 2500 on each of the four runtimes | the same | 0 differences |
| F: random operations on float32 and float64 given as bit patterns, casts to every integer type among them, in range or not: 2500 on each of the four runtimes | the same | 0 differences |
| G (dev9): 3120 special cases and 2500 random calls of `Math` and `MathF` on each of the four runtimes: the special cases to the bit, the others within 4 floats | the same | 0 differences that are not permitted. Permitted variation: .NET 8 (6000 random calls, seed 77) one float away in 470 of 9120 calls and further in 4; .NET 9, 10, 11 (2500 each, seeds 78 to 80) in 236, 222, 235 of 5620 and further in 6, 5, 4 |
| H (dev10): random operations on decimals (+ - * / %, comparisons, Round, Floor, Truncate, to and from float64, float32 and the integers): 2500 on each of the four runtimes | the same | 0 differences |
| I (dev11): random operations on dates and time spans (a double added in each unit, months, years, 12 formats, differences, `From...` and `Total...`): 2500 on each of the four runtimes | the same | 0 differences |
| J (dev12): random operations on strings (Substring, IndexOf, Replace, Split, Trim, Pad, Insert, Remove, CompareOrdinal and more): 2500 on each of the four runtimes | the same | 0 differences |
| K (dev13): the facts of 45 types and the names of 11 enums, and random operations on those enums; from dev14 also random pairs of types (IsAssignableFrom, IsSubclassOf), IsInstanceOfType and foreach over the values (Parse and TryParse of texts made of names, numbers at the edges of the type, commas, white space of 8 kinds and junk; the formats; HasFlag, CompareTo, Equals, GetHashCode, IsDefined, GetName): 2500 on each of the four runtimes, in a C# program the witness writes | the same, with the C# compiler of Microsoft.Net.Compilers.Toolset 4.8.0 | 0 differences |
| L (dev15): `csharp22.cs` and `csharp23.cs` compiled again, and 2500 random operations on lists of methods (Combine, Remove, ==, Equals, each new list called), on each of the four runtimes | the same, with the C# compiler | 0 differences |
| D: the bytes of every method of 10 programs as `CilAssembler` writes them, and of the random programs | the files that ilasm writes | all found |
| E: the 10 assemblies that ilasm writes there, read by `CilImage` and run | what the runtime printed | 0 differences |
| mutation: 7 defects planted one at a time in the dev7 code (a tie in the text of a float, a tie in text to float, a tie in the F format, NaN in the .un comparisons, float32 kept as float64, the order of [Flags] names, Math.Max of the two zeros; one more was no defect) | the suite | each of the 7 caught |
| mutation: 4 defects planted one at a time in the dev6 code (slot order, a change that must end a foreach, a struct changed in place, a struct constructor that starts from an old value) | the suite | each caught |
| mutation: 6 defects planted one at a time in the dev8 code (the sort of enum names by signed values, the search by halves from 17 names, three names sorted by insertion, .NET 9 small casts, .NET 8 negative to ulong, a negative shift amount) | the suite | each of the 6 caught |
| mutation: 10 defects planted one at a time in the dev9 code (pi with too few digits, no root for a power with halves, Tanh is 1 too early, Atan2 without the left half, Log10 by ln 2, Pow(NaN, 0), the NaN of MathF.Log at the wrong runtime, MathF as float64, a tie that goes up, the error taken as nothing) | the suite | each of the 10 caught |
| mutation: 9 defects planted one at a time in the dev10 code (cut where it should round, a division that loses its zeros, the scale of a remainder, a zero product, the F format to even, the .NET 11 conversion on .NET 10, decimal to double with one rounding on .NET 8, 1.5 unequal to 1.50 in a list, a signed zero) | the suite | each of the 9 caught |
| mutation: 8 defects planted one at a time in the dev11 code (see RECOVERY_dev11.md, point 58) | the suite | each of the 8 caught |
| mutation: 9 defects planted one at a time in the dev12 code (Substring one past the end, Replace overlapping, Split keeping empty entries, Trim leaving a tab, PadLeft on the right, IndexOf from the start, CompareOrdinal of a longer text, StringBuilder.Remove one short, a counted Split) | the suite | 8 caught at once; the first only after a line was added to `tests/exceptions.txt` |
| mutation: 11 defects planted one at a time in the dev14 code (the enumerator ends early, no exception before or after, Reset to the wrong place, an enum array giving integers, the chain of a type object, an interface under object, a type under itself, null, a program interface, ICloneable); an unchanged copy passes | the suite | each of the 11 caught |
| mutation: 15 defects planted one at a time in the dev13 code (see RECOVERY_dev14.md, point 75) | the suite | 13 caught at once; 1 caught after a line was added to csharp17.cs; 1 was no defect (the code it removed was not needed, and is gone) |
| mutation (dev15): 11 defects planted one at a time (Remove takes the first place, == without the object, == without the order, Combine reversed, a value of the list left on the stack, an empty list that is not null, a catch that keeps the half list, ldvirtftn without the override, no static initializer, an exchange that does nothing, Equals of delegates); an unchanged copy passes | the suite | each of the 11 caught |
| `tests/test_sql.rex` (dev16): 9 checks; `csharp25` and `csharp26`, compiled by the C# compiler against System.Data.SqlClient 4.6.1.6 | what the real client printed against mssqlshim 0.1-dev11 over TDS on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1; `csharp25` also with Microsoft.Data.SqlClient on 8.0.34 | 9 pass; no differing line |
| mutation (dev16): 10 defects planted one at a time in CilSqlClient.cls, before `csharp26` was added; an unchanged copy passes | the suite | 7 caught; 3 not caught then (the exact-name match, a reader left open over Close, the joining of two error messages). `csharp26` covers the reader over Close; the other two have no test that separates them |
| `tests/test_sql.rex` (dev17): 10 checks, with `csharp27` (parameters with a type, NextResult, transactions) | the real client against mssqlshim 0.1-dev11 on .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 | 10 pass; no differing line. 7 defects planted: 6 caught; the other (NextResult counting on past the last result) behaves the same, so no test can see it |
| `tests/test_sql.rex` (dev18): 12 checks, with `csharp28` and `csharp29` | the real client against mssqlshim 0.1-dev11 on .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 | 12 pass; no differing line |
| `tests/test_sql.rex` (dev19): 20 checks; the connection is a stand-in over mssqlshim, not lane virtual-ad's network | mssqlshim 0.1-dev11; csharp30, csharp31 against the real client on .NET 8.0.34 | 20 pass; 6 defects planted, 6 caught (two only after csharp31 was added) |
| `tests/test_sql.rex` (dev20): 34 checks, with `csharp32`, `csharp33`, `csharp32m` and lane virtual-ad's programs | System.Data.SqlClient 4.6.1.6 on .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 (csharp32, csharp33) and on 8 (the rest), Microsoft.Data.SqlClient on 8, against mssqlshim 0.1-dev11 | 34 pass; 16 defects planted: 14 caught at once, 2 after a check was added for each |
| `tests/test_sql.rex` (dev21): 38 checks, with `csharp35`, `csharp37`, `csharp38` | System.Data.SqlClient on .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 against mssqlshim 0.1-dev14 | 38 pass; 14 defects planted: 13 caught at once, 1 after a check was added |
| `tests/test_linq.rex` (dev25): 26 checks, with `csharp50` to `csharp65` | .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1, in both builds, which agree but for the 21 lines named here; 20 defects were planted in dev24 and 18 in dev25; all are caught (one by never coming to an end) |
| `tests/test_json.rex` (dev37, dev38): 13 programs, 800 texts made by chance, 3 encoders, 12 cases | .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 | no line differs; dev37: 17 defects were planted: 15 caught at once, 2 after lines were added; dev38: 20 defects were planted: 15 caught at once, 4 after lines were added, 1 changes nothing that a program can see |
| `tests/test_regex.rex` (dev36): 3 programs, 750 patterns made by chance, 2358 letters, 13 cases | .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 | no line differs; 18 defects were planted: 11 caught at once, 6 after lines were added, 1 changes only the speed |
| `tests/test_streams.rex` (dev35): 2 programs on 4 runs, 9 cases | .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 | no line differs; 22 defects were planted: 18 caught at once, 4 after lines were added |
| `tests/test_big.rex` (dev34): 6 programs, 8 cases | .NET 8.0.34, 9.0.23, 10.0.16, 11.0.1 | no line differs; 750 more random lines with other seeds: none; 24 defects were planted: 22 caught at once, 2 after lines were added |
| `tests/test_library.rex` (dev33): 5 programs, 18 cases of what is refused or what the host says | .NET 10.0.16 and 11.0.1 | no line differs; 24 defects were planted: 21 caught at once, 3 after lines were added |
| `tests/test_system.rex` (dev32): 11 programs, Path on two systems, 5 current folders | .NET 10.0.16 and 11.0.1; for Path on Windows the published source, not a Windows machine | no line differs; 26 defects were planted: 20 caught at once, 6 after lines were added |
| `tests/test_spans.rex` (dev31): 8 programs, 10 refusals, one run with steps back | .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1; the last two for the programs of C# 14 | no line differs; 24 defects were planted: 15 caught at once, 6 after lines were added, 3 without an effect that can be seen |
| `tests/test_session.rex` (dev30): 57 lines of calls, and 9 checks beside them | System.Data.SqlClient on .NET 8.0.34 against mssqlshim 0.1-dev17 | no line differs; 14 defects were planted in dev30: 9 caught at once, 1 after a check was added, 4 without an effect that can be seen |
| `tests/test_threads.rex` (dev28): 20 checks, with `csharp88` to `csharp92` and `csharp96`, `csharp97` | .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1, in both builds; the ways a program ends: 8.0.34 | 20 pass; 26 defects were planted: 21 caught at once, 3 after or with `csharp97`, 2 without an effect that can be seen |
| `tests/test_dates.rex` (dev27): 16000 random dates, time spans, formats and texts; `csharp81` to `csharp87` in `tests/test_base.rex` | .NET 8.0.34 and 11.0.1 (the files), 9.0.23 and 10.0.16 (the programs), with TZ=UTC | 0 differ, 429 refused by name; 19 defects were planted: 17 caught at once, 2 after `csharp87` was added |
| `tests/test_base.rex` (40 checks; of dev29: `csharp94`, `csharp95`, `csharp98`, `csharp99`, `csharp100` with random values: 20 defects were planted, 16 caught at once, 4 after lines were added to `csharp95` and `csharp99`; of dev26: 20, with `csharp67` to `csharp78`), and `tests/test_formats.rex`: 12000 numbers in random formats | .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1, in both builds; 9 and 10 write what 8 writes | 20 pass, 0 of 12000 differ; 22 defects were planted: 17 caught at once, 2 after `csharp78` was added, 1 showed a line that was not needed and is gone, 2 change nothing that a program can see (a seed that is the same number modulo 2**31-1, a culture that is put back twice) |
| `tests/test_generics.rex` (dev23): 22 checks, with `csharp43` to `csharp49` (three also compiled with -optimize+) | .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1, all the same in both builds; 22 defects were planted: 21 are caught, one (the targets of a switch read as instructions while tokens are put in) changes nothing that these programs show |
| `tests/test_sql.rex` (dev25): 52 checks, with `csharp36`, `csharp39` to `csharp42`, `csharp55`, `csharp66` (three also compiled with -optimize+) and `msf_trial` | System.Data.SqlClient on .NET 8.0.34 against mssqlshim 0.1-dev16, and 0.1-dev17 for what changed there; csharp40 to csharp42 also on 9.0.23, 10.0.16, 11.0.1 | 52 pass; 15 defects planted: 13 caught (two after a check was added), 2 change nothing that a program can see (which of two ready methods goes first; a second copy of a state machine) |
| `rexx_pitfalls.rex` of Boston Crab 0.94 (P1 to P5) on all 23 ooRexx files | | none |

Two defects of the test kit itself, found and put right in dev9. The line of `run_tests.sh` that looks for `+0`
behind a value had the `]` of its set in the wrong place and could find nothing; the files have none, as the
corrected line shows. And the witness drew its random numbers from RANDOM of ooRexx with a seed, where a seed does not
give the same run again (every routine starts a generator of its own): the differences it found until dev8 were
real, but "seed 7" could not bring one back. It has a generator of its own now, and one seed gives one run.
`tests/assemblies/rnd.dll` is a run of the old kind and stays as the file it is.

The two explained differences of the table: `no.` (FE 19) is in ECMA-335 III.2.2 and the .NET runtime does not have it;
the alignment of `unaligned.` is an unsigned int8 and the witness has no name for that kind.

One place where the runtime and the standard part, and the chip stays with the standard: `box unsigned int8` of 300
followed at once by `unbox.any` gives 300 on the .NET runtime (its compiler takes the pair away) and 44 here (III.1.6).
No compiler of a language writes that without `conv.u1`, and then both give 44. `tests/answers.txt` says so.

The initializer of a class with `beforefieldinit` runs here at the first use of one of its static fields. The standard
lets a runtime run it earlier; a program whose initializer writes to the console can show the difference.

What part F of the witness found, and the fix: the chip wrote 460384.87 for a float32 that the runtime writes as
460384.88 (two shortest texts, as near as each other: the runtime takes the even digit); and ilasm writes the four
bytes of a signalling NaN after `ldc.r4` as a quiet NaN, which `CilAssembler` now does too.

The mutation that was no defect: float32 arithmetic done in float64 and cut to float32 afterwards. For + - * / that
gives the same bits as float32 arithmetic (a float64 has more than twice the bits), so no test can tell them apart.

One difference from the standard, taken from the runtime: the smallest integer divided by -1 is
`System.OverflowException`. ECMA-335 III.3.31 names `ArithmeticException`; an `OverflowException` is one.

The table was written from knowledge of ECMA-335 and held against the runtime's table. The text of the standard itself
was not read in this session.

`Array.Empty<T>()` gives a new array at each call here; the runtime gives the same one each time. A program that
compares two of them with `ReferenceEquals` can show the difference.

Run on ooRexx 5.4.0 built from the GitHub mirror on 30 December 2026. Not run on 5.3.0 r13196 or r13762, and not in
Autobuild. `CATCH` and `FINALLY` are not used.

The rows of `real_dotnet.rex` are the runs on the files of this version: seeds 202, 203, 204 and 205 on .NET 8.0.34,
9.0.23, 10.0.16 and 11.0.1, 2500 random cases in each part.

## The witnesses are not shipped

    curl -o opcode.def https://raw.githubusercontent.com/dotnet/runtime/main/src/coreclr/inc/opcode.def

Parts K and L need a C# compiler: `CIL_WITNESS_CSC` names `csc.dll` of the NuGet package `Microsoft.Net.Compilers.Toolset`
4.8.0 (`tasks/netcore/bincore/csc.dll`), `CIL_WITNESS_REF` the folder `ref/net8.0` of `Microsoft.NETCore.App.Ref` 8.0.0.
Without them parts K and L are skipped and says so.

mpmath (for `tests/witness/math_reference.py COUNT SEED`, which made `tests/math.txt`): `pip install mpmath`.
It is Python because the witness must not be this package's own arithmetic; nothing of the package runs it.

The comparison runs against one runtime at a time: `rexx tests/witness/real_dotnet.rex ROOT WORK COUNT SEED MAJOR`,
MAJOR 8 to 11. The runtimes 9, 10 and 11 are the packages `microsoft.netcore.app.runtime.linux-x64` 9.0.23, 10.0.16
and 11.0.1 from NuGet, each put in `shared/Microsoft.NETCore.App/VERSION` of a second root, with `libhostfxr.so` of
11.0.1 in `host/fxr/11.0.1` and the `dotnet` and `ilasm` of the first root.

A folder with ilasm and the runtime, from NuGet (no installer, no root):

    for p in runtime.linux-x64.microsoft.netcore.ilasm/8.0.0 runtime.linux-x64.microsoft.netcore.dotnethost/8.0.34 \
             runtime.linux-x64.microsoft.netcore.dotnethostresolver/8.0.34 runtime.linux-x64.microsoft.netcore.dotnethostpolicy/8.0.34 \
             microsoft.netcore.app.runtime.linux-x64/8.0.34; do
      n=${p%/*}; v=${p#*/}; curl -o $n.zip https://api.nuget.org/v3-flatcontainer/$n/$v/$n.$v.nupkg; mkdir $n; (cd $n; unzip -q ../$n.zip)
    done
    D=$PWD/dotnet; V=8.0.34; mkdir -p $D/host/fxr/$V $D/shared/Microsoft.NETCore.App/$V
    cp runtime.linux-x64.microsoft.netcore.dotnethost/runtimes/linux-x64/native/dotnet runtime.linux-x64.microsoft.netcore.ilasm/runtimes/linux-x64/native/ilasm $D/
    cp runtime.linux-x64.microsoft.netcore.dotnethostresolver/runtimes/linux-x64/native/libhostfxr.so $D/host/fxr/$V/
    cp runtime.linux-x64.microsoft.netcore.dotnethostpolicy/runtimes/linux-x64/native/libhostpolicy.so $D/shared/Microsoft.NETCore.App/$V/
    cp microsoft.netcore.app.runtime.linux-x64/runtimes/linux-x64/lib/net8.0/* microsoft.netcore.app.runtime.linux-x64/runtimes/linux-x64/native/* $D/shared/Microsoft.NETCore.App/$V/
    chmod +x $D/dotnet $D/ilasm
    sh run_tests.sh opcode.def $D

## How to go on

The C# compiler came from NuGet too: `Microsoft.Net.Compilers.Toolset` 4.8.0 (`tasks/netcore/bincore/csc.dll`, run
with `dotnet`) and the reference assemblies of `Microsoft.NETCore.App.Ref` 8.0.0:

    dotnet csc.dll -nologo -noconfig -nostdlib -optimize+ -r:System.Runtime.dll -r:System.Console.dll -out:p.dll p.cs

(`-r:System.Collections.dll` too for `List<T>` and `Dictionary<K,V>`.)

`RECOVERY_dev38.md` says where the work stands and what comes next. Requests go to the lane `rexxmas-dotnet`.
The sphere is `oorexx-asm-machine-dotnet`.
