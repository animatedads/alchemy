// circle.il - floating point: float64 and float32, the square root, a loop that adds 0.1 ten times,
// a NaN that is equal to nothing, conv between floats and whole numbers, text with a format.
// Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly circle {}

.class public Program extends [mscorlib]System.Object
{
  .method public static float64 Area(float64 r) cil managed
  {
    ldc.r8 3.141592653589793
    ldarg.0
    mul
    ldarg.0
    mul
    ret
  }
  .method public static void Main() cil managed
  {
    .entrypoint
    .maxstack 3
    .locals init (float64 sum, int32 k, float32 small, float64 nan)
    // the area of a circle, as it is and with two digits
    ldc.r8 2.0
    call float64 Program::Area(float64)
    call void [mscorlib]System.Console::WriteLine(float64)
    ldc.r8 2.0
    call float64 Program::Area(float64)
    stloc.0
    ldloca.s sum
    ldstr "F2"
    call instance string [mscorlib]System.Double::ToString(string)
    call void [mscorlib]System.Console::WriteLine(string)
    // ten times 0.1 is not 1
    ldc.r8 0.0
    stloc.0
  again:
    ldloc.0
    ldc.r8 0.1
    add
    stloc.0
    ldloc.1
    ldc.i4.1
    add
    dup
    stloc.1
    ldc.i4.s 10
    blt.s again
    ldloc.0
    call void [mscorlib]System.Console::WriteLine(float64)
    ldloc.0
    ldc.r8 1.0
    ceq
    call void [mscorlib]System.Console::WriteLine(bool)
    // a float32 holds less: 16777216 + 1 is 16777216 there
    ldc.r4 16777216.0
    ldc.r4 1.0
    add
    stloc.2
    ldloc.2
    call void [mscorlib]System.Console::WriteLine(float32)
    ldloc.2
    conv.r8
    ldc.r8 1.0
    add
    call void [mscorlib]System.Console::WriteLine(float64)
    // the square root; of -1 it is NaN, and a NaN is equal to nothing, not even to itself
    ldc.r8 2.0
    call float64 [mscorlib]System.Math::Sqrt(float64)
    call void [mscorlib]System.Console::WriteLine(float64)
    ldc.r8 -1.0
    call float64 [mscorlib]System.Math::Sqrt(float64)
    stloc.3
    ldloc.3
    call void [mscorlib]System.Console::WriteLine(float64)
    ldloc.3
    ldloc.3
    ceq
    call void [mscorlib]System.Console::WriteLine(bool)
    // to a whole number toward zero, and from one
    ldc.r8 -7.9
    conv.i4
    call void [mscorlib]System.Console::WriteLine(int32)
    ldc.i4.7
    conv.r8
    ldc.r8 2.0
    div
    call void [mscorlib]System.Console::WriteLine(float64)
    ldc.r8 1.0
    ldc.r8 0.0
    div
    call void [mscorlib]System.Console::WriteLine(float64)
    ldc.r8 1e21
    call void [mscorlib]System.Console::WriteLine(float64)
    ldc.r8 7.5
    ldc.r8 2.0
    rem
    call void [mscorlib]System.Console::WriteLine(float64)
    ret
  }
}
