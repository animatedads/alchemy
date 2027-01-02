# tests/assemblies

Compiled assemblies for tests/test_image.rex. Architecture: Tom Dyer. Written by Claude (Fable 5.2), 31 December 2026.

None was written by this package: that is the point of them.

| file | made from | by |
|---|---|---|
| hello.dll factorial.dll primes.dll guess.dll | examples/*.il of this package | ilasm 8.0.0 (Microsoft, from NuGet) |
| answers.dll | the 172 programs of tests/answers.txt as they are in 0.1-dev12 | ilasm 8.0.0 |
| shapes.dll safe.dll points.dll circle.dll | examples/shapes.il examples/safe.il examples/points.il examples/circle.il | ilasm 8.0.0 |
| rnd.dll | 600 random operations of tests/witness/real_dotnet.rex as it was in 0.1-dev5 (its seed did not repeat a run then; this file is that run) | ilasm 8.0.0 |
| csharp1.dll to csharp16.dll | csharp1.cs to csharp16.cs | the C# compiler of Microsoft.Net.Compilers.Toolset 4.8.0, with -optimize+ |

rnd.expected and csharp1.expected to csharp5.expected are what the .NET runtime 8.0.34 printed for them
(csharp2 with the input "tom"; it ends with exit code 3; csharp3 with the arguments one, two-three and "four five";
it ends with exit code 21; csharp5 ends with an exception that no handler takes, and the runtime writes
"Unhandled exception. MyError: at the end" to its error stream).

csharp6.expected and csharp7.expected are what the runtime printed for the collections, structs and enums of dev6.
csharp8 runs the case its argument names. On the runtime every case prints and ends with "done"; here 9 of them are
refused by name (tests/test_image.rex lists them), so it has no .expected file. tests/points.expected is what the runtime
printed for points.il when ilasm had made a program of it.

csharp11.net8, .net9, .net10 and .net11 are what the runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 printed for
csharp11.dll (the same file, run with a runtimeconfig.json that names the version): casts that do not fit.
csharp12.expected is what all four printed for csharp12.dll: the names of enum values that several names have.
csharp13.expected is what all four printed for csharp13.dll (0.1-dev9): the functions of Math and MathF, each with
the bits of its result. csharp13.linux is what all four printed for "csharp13.dll beside" on Linux x64 with glibc
2.39: four calls where the C library is one float away from the correctly rounded result. csharp13.rounded is the
correctly rounded result of those four (mpmath gives the same), and what the chip prints.
Of csharp10, 12 cases are refused by name from dev9 (pow and sin run), 11 from dev10 (decimal runs).
csharp14.expected is what .NET 8.0.34, 9.0.23 and 10.0.16 printed for csharp14.dll (0.1-dev10): decimal.
csharp15.expected is what all four printed for csharp15.dll (0.1-dev11): DateTime and TimeSpan. It reads no clock.
csharp16.expected is what all four printed for csharp16.dll (0.1-dev12): the methods of string, char and StringBuilder.
csharp14.net11 is what .NET 11.0.1 printed: two lines differ, the conversions between decimal and double or float.
Of csharp10, 14 cases are refused by name from dev8 (18 in dev7).

csharp9.expected is what the runtime printed for the floats, formats and enum names of dev7. csharp10 runs the case
its argument names, like csharp8: 18 cases are refused by name here, so it has no .expected file.
tests/circle.expected is what the runtime printed for circle.il when ilasm had made a program of it.
answers.dll was made again for dev7 from the 142 lines of tests/answers.txt.

The files that ilasm wrote are libraries (it was run with -dll), so a Windows machine does not start them by their path.
The files of the C# compiler are programs.

When tests/answers.txt gets new lines, answers.dll is made again: tests/witness/real_dotnet.rex leaves answers.dll in
its work folder.

csharp43 to csharp48.expected are what all four runtimes printed, for the plain and the optimised build alike (0.1-dev23):
generic classes and methods, explicit implementations, yield, variance, types without an end. csharp49 asks whether 5 is an
ISpanFormattable, which is refused by name here (.NET: True).

csharp50 to csharp54, 59 and 60 (0.1-dev24): LINQ and collections; .expected is .NET 8, 9 and 10, .net11 where .NET 11 has another text ("Sequence contains
no elements." with a full stop, for an array or a list of whole numbers). csharp56 asks how often a query calls the program: .net8 and .net11 (9 and 10 as 11).
csharp57: dates; .expected without a culture, .gb with LANG=en_GB. csharp58 is refused by name at its last line. csharp55: parameters, against mssqlshim
0.1-dev15, like csharp32, 32m, 33 and 37, which were measured again with it. csharp32m is measured with Encrypt=false.

csharp61 to csharp65 (0.1-dev25): Nullable, sorted collections, checks of arguments; .net11 where .NET 11 has another text (csharp65: .NET 9 and 10 too).
csharp66: MONEY and SMALLMONEY, like csharp37, csharp38 and vad_probe measured against mssqlshim 0.1-dev16.

csharp67 to csharp78 (0.1-dev26): formats, providers, styles, Lazy, Random, Convert, initializers that fail, StringBuilder; .net11 where .NET 11
has another text; csharp67.gb: the output under LANG=en_GB.UTF-8.

csharp81 to csharp87 (0.1-dev27): dates and time spans, measured with TZ=UTC on 1 January 2027 (a text without a year means that year).

csharp88 to csharp92 (0.1-dev28): tasks, threads, locks, concurrent collections. csharp97 changes threads in the middle of things. csharp96 takes a word and ends in the way it names.

csharp94 to csharp100 (0.1-dev29): DateOnly, TimeOnly, Math, texts with a comparison; measured with TZ=UTC in 2027. csharp100 COUNT SEED: random values.

csharp102 (0.1-dev30): SqlClient as a virtual PowerShell uses it; the real client against mssqlshim 0.1-dev17.

csharp103 to csharp107 (0.1-dev31): spans, segments, ranges, pointers into blocks (compiled with -unsafe+), values in boxes, refusals. csharp105 COUNT SEED: random splits and
searches. csharp108, csharp109: C# 14 (toolset 5.0.0) against the reference assemblies of .NET 10.0.0.

csharp110 to csharp120 (0.1-dev32): C# 14 (toolset 5.0.0) for .NET 10, but csharp115 and csharp116 (toolset 4.8.0, .NET 8). csharp112 STEP: Path, every STEPth line;
csharp112.windows comes from the published source of .NET 10 for Windows, run on Linux. All but 115 and 116 were compiled with a file of global usings (System, System.Collections.Generic,
System.Linq, System.Threading, System.Threading.Tasks).

csharp121 to csharp126 (0.1-dev33): C# 14 (toolset 5.0.0) for .NET 10, with the same file of global usings. csharp122.net11 and csharp126.net11: what .NET 11.0.1 prints otherwise.
csharp125 CASE TEXT: one refusal or one question to the host.

csharp127 to csharp132 (0.1-dev34): C# 12 (toolset 4.8.0) for .NET 8, run on all four. csharp127 STEP and csharp129 STEP: every STEPth pair of values (7 when nothing is said);
csharp130 COUNT SEED: random values; csharp131 CASE: refusals. csharp132 is csharp126 compiled for .NET 8.

csharp133 to csharp135 (0.1-dev35): C# 12 (toolset 4.8.0) for .NET 8, run on all four. csharp135 CASE: refusals.

csharp136 to csharp139 (0.1-dev36): C# 12 (toolset 4.8.0) for .NET 8, run on all four. csharp138 COUNT SEED: patterns made by chance. csharp139 CASE. regex_alike.txt: what IgnoreCase takes for alike, from .NET 8.

csharp140 to csharp145 (0.1-dev37): C# 12 (toolset 4.8.0) for .NET 8, run on all four. .netN: what .NET N printed, where it is not what the one before printed. csharp142 COUNT SEED: texts made by chance (800 5). csharp145 CASE. json_letters.netN: what each encoder leaves as it is.

csharp146 to csharp152 (0.1-dev38): C# 12 (toolset 4.8.0) for .NET 8, run on all four. csharp153: C# 14 (toolset 5.0.0) for .NET 10. csharp145 was compiled again with one more case.
