// factorial.il - a loop, a call that calls itself, int64.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly factorial {}

.class public Program extends [mscorlib]System.Object
{
  .method public static int64 Fact(int32 n) cil managed
  {
    .maxstack 3
    ldarg.0
    ldc.i4.1
    bgt.s more
    ldc.i4.1
    conv.i8
    ret
  more:
    ldarg.0
    conv.i8
    ldarg.0
    ldc.i4.1
    sub
    call int64 Program::Fact(int32)
    mul
    ret
  }
  .method public static int32 Main() cil managed
  {
    .entrypoint
    .maxstack 2
    .locals init (int32 i)
    ldc.i4.1
    stloc.0
  again:
    ldloc.0
    call int64 Program::Fact(int32)
    call void [mscorlib]System.Console::WriteLine(int64)
    ldloc.0
    ldc.i4.5
    add
    stloc.0
    ldloc.0
    ldc.i4.s 20
    ble.s again
    ldc.i4.0
    ret
  }
}
