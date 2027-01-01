// safe.il - exception blocks: a catch by class, a finally that runs on the way out and on the way to a handler,
// an exception of the program's own class thrown through two methods, rethrow.
// Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly safe {}

.class public Failure extends [mscorlib]System.Exception
{
  .field public int32 code
  .method public specialname rtspecialname instance void .ctor(string message, int32 code) cil managed
  {
    ldarg.0
    ldarg.1
    call instance void [mscorlib]System.Exception::.ctor(string)
    ldarg.0
    ldarg.2
    stfld int32 Failure::code
    ret
  }
}
.class public Program extends [mscorlib]System.Object
{
  .method private static int32 Divide(int32 a, int32 b) cil managed
  {
    .maxstack 2
    .locals init (int32 result)
    .try
    {
      .try
      {
        ldarg.0
        ldarg.1
        div
        stloc.0
        leave.s done
      }
      catch [mscorlib]System.DivideByZeroException
      {
        callvirt instance string [mscorlib]System.Exception::get_Message()
        call void [mscorlib]System.Console::WriteLine(string)
        ldc.i4.m1
        stloc.0
        leave.s done
      }
    }
    finally
    {
      ldstr "divided"
      call void [mscorlib]System.Console::WriteLine(string)
      endfinally
    }
  done:
    ldloc.0
    ret
  }
  .method private static void Inner(int32 n) cil managed
  {
    .maxstack 3
    .try
    {
      ldarg.0
      brtrue.s fine
      ldstr "nothing to do"
      ldc.i4.s 42
      newobj instance void Failure::.ctor(string, int32)
      throw
    fine:
      leave.s leaving
    }
    finally
    {
      ldstr "inner finally"
      call void [mscorlib]System.Console::WriteLine(string)
      endfinally
    }
  leaving:
    ret
  }
  .method private static void Middle(int32 n) cil managed
  {
    .maxstack 2
    .try
    {
      ldarg.0
      call void Program::Inner(int32)
      leave.s leaving
    }
    catch Failure
    {
      pop
      ldstr "middle saw it and throws it on"
      call void [mscorlib]System.Console::WriteLine(string)
      rethrow
    }
  leaving:
    ret
  }
  .method public static int32 Main() cil managed
  {
    .entrypoint
    .maxstack 3
    .locals init (int32 code)
    ldc.i4.s 84
    ldc.i4.2
    call int32 Program::Divide(int32, int32)
    call void [mscorlib]System.Console::WriteLine(int32)
    ldc.i4.1
    ldc.i4.0
    call int32 Program::Divide(int32, int32)
    call void [mscorlib]System.Console::WriteLine(int32)
    ldc.i4.1
    call void Program::Middle(int32)
    .try
    {
      ldc.i4.0
      call void Program::Middle(int32)
      leave.s done
    }
    catch [mscorlib]System.Exception
    {
      dup
      callvirt instance string [mscorlib]System.Exception::get_Message()
      call void [mscorlib]System.Console::WriteLine(string)
      isinst Failure
      ldfld int32 Failure::code
      stloc.0
      leave.s done
    }
  done:
    ldloc.0
    ret
  }
}
