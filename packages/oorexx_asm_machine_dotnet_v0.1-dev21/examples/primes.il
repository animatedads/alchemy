// primes.il - the sieve of Eratosthenes: an array of bool, two loops.
// Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly primes {}

.class public Program extends [mscorlib]System.Object
{
  .method public static void Main() cil managed
  {
    .entrypoint
    .maxstack 3
    .locals init (bool[] struck, int32 i, int32 j)
    ldc.i4.s 50
    newarr [mscorlib]System.Boolean
    stloc.0
    ldc.i4.2
    stloc.1
  next:
    ldloc.1
    ldc.i4.s 50
    bge.s done
    ldloc.0
    ldloc.1
    ldelem.u1
    brtrue.s step
    ldloc.1
    call void [mscorlib]System.Console::Write(int32)
    ldstr " "
    call void [mscorlib]System.Console::Write(string)
    ldloc.1
    ldloc.1
    mul
    stloc.2
  strike:
    ldloc.2
    ldc.i4.s 50
    bge.s step
    ldloc.0
    ldloc.2
    ldc.i4.1
    stelem.i1
    ldloc.2
    ldloc.1
    add
    stloc.2
    br.s strike
  step:
    ldloc.1
    ldc.i4.1
    add
    stloc.1
    br.s next
  done:
    call void [mscorlib]System.Console::WriteLine()
    ret
  }
}
