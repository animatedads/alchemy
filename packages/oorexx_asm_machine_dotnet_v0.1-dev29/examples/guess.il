// guess.il - reads numbers until the right one: input, a method with a pointer to a counter, text joined.
// Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly guess {}

.class public Program extends [mscorlib]System.Object
{
  .method private static void Count(int32& counter) cil managed
  {
    .maxstack 3
    ldarg.0
    ldarg.0
    ldind.i4
    ldc.i4.1
    add
    stind.i4
    ret
  }
  .method public static int32 Main() cil managed
  {
    .entrypoint
    .maxstack 3
    .locals init (int32 guesses, int32 guess, string line)
  again:
    call string [mscorlib]System.Console::ReadLine()
    stloc.2
    ldloc.2
    brfalse.s gaveUp
    ldloc.2
    call int32 [mscorlib]System.Int32::Parse(string)
    stloc.1
    ldloca.s guesses
    call void Program::Count(int32&)
    ldloc.1
    ldc.i4.s 62
    beq.s found
    ldloc.1
    ldc.i4.s 62
    blt.s low
    ldstr "lower"
    call void [mscorlib]System.Console::WriteLine(string)
    br.s again
  low:
    ldstr "higher"
    call void [mscorlib]System.Console::WriteLine(string)
    br.s again
  found:
    ldloc.0
    call void [mscorlib]System.Console::Write(int32)
    ldstr " guess" + "es"
    call void [mscorlib]System.Console::WriteLine(string)
    ldc.i4.0
    ret
  gaveUp:
    ldstr "no more input"
    call void [mscorlib]System.Console::WriteLine(string)
    ldc.i4.1
    ret
  }
}
