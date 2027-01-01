// points.il - value types: a struct with fields, a constructor and methods; a struct in a struct; a copy is a copy;
// a struct by value and by pointer; an array of structs; initobj, ldobj, stobj, cpobj; a struct in a box;
// a struct that has an interface, called through its box and through a pointer with constrained.
// Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly points {}

.class interface public abstract IMeasure
{
  .method public abstract virtual newslot instance int32 Sum() cil managed { }
}
.class public sequential sealed Point extends [mscorlib]System.ValueType implements IMeasure
{
  .field public int32 X
  .field public int32 Y
  .method public specialname rtspecialname instance void .ctor(int32 x, int32 y) cil managed
  {
    ldarg.0
    ldarg.1
    stfld int32 Point::X
    ldarg.0
    ldarg.2
    stfld int32 Point::Y
    ret
  }
  .method public virtual final newslot instance int32 Sum() cil managed
  {
    ldarg.0
    ldfld int32 Point::X
    ldarg.0
    ldfld int32 Point::Y
    add
    ret
  }
  .method public instance void Move(int32 dx) cil managed
  {
    .maxstack 3
    ldarg.0
    ldarg.0
    ldfld int32 Point::X
    ldarg.1
    add
    stfld int32 Point::X
    ret
  }
  .method public virtual instance string ToString() cil managed
  {
    .maxstack 5
    ldstr "("
    ldarg.0
    ldflda int32 Point::X
    call instance string [mscorlib]System.Int32::ToString()
    ldstr ","
    ldarg.0
    ldflda int32 Point::Y
    call instance string [mscorlib]System.Int32::ToString()
    call string [mscorlib]System.String::Concat(string, string, string, string)
    ldstr ")"
    call string [mscorlib]System.String::Concat(string, string)
    ret
  }
}
.class public sequential sealed Crate extends [mscorlib]System.ValueType
{
  .field public valuetype Point Corner
  .field public int64 Size
}
.class public Program extends [mscorlib]System.Object
{
  .method public static valuetype Point Twice(valuetype Point p) cil managed
  {
    .maxstack 3
    ldarga.s p
    ldflda int32 Point::X
    dup
    ldind.i4
    ldc.i4.2
    mul
    stind.i4
    ldarga.s p
    ldflda int32 Point::Y
    dup
    ldind.i4
    ldc.i4.2
    mul
    stind.i4
    ldarg.0
    ret
  }
  .method public static void Grow(valuetype Point& p) cil managed
  {
    ldarg.0
    ldc.i4.s 100
    call instance void Point::Move(int32)
    ret
  }
  .method public static void Show(valuetype Point p) cil managed
  {
    ldarga.s p
    constrained. Point
    callvirt instance string [mscorlib]System.Object::ToString()
    call void [mscorlib]System.Console::WriteLine(string)
    ret
  }
  .method public static void Main() cil managed
  {
    .entrypoint
    .maxstack 4
    .locals init (valuetype Point p, valuetype Point q, valuetype Point[] ps, valuetype Crate b, valuetype Crate c, object o)
    // a struct is made in its place; a copy is another value
    ldloca.s p
    ldc.i4.3
    ldc.i4.4
    call instance void Point::.ctor(int32, int32)
    ldloc.0
    call valuetype Point Program::Twice(valuetype Point)
    stloc.1
    ldloca.s p
    call void Program::Grow(valuetype Point&)
    ldloc.0
    call void Program::Show(valuetype Point)
    ldloc.1
    call void Program::Show(valuetype Point)
    ldloca.s q
    call instance int32 Point::Sum()
    call void [mscorlib]System.Console::WriteLine(int32)
    // an array of structs: each element is a value; newobj gives a value on the stack
    ldc.i4.2
    newarr Point
    stloc.2
    ldloc.2
    ldc.i4.1
    ldelema Point
    ldc.i4.s 9
    stfld int32 Point::X
    ldloc.2
    ldc.i4.0
    ldc.i4.7
    ldc.i4.8
    newobj instance void Point::.ctor(int32, int32)
    stelem Point
    ldloc.2
    ldc.i4.0
    ldelem Point
    call void Program::Show(valuetype Point)
    ldloc.2
    ldc.i4.1
    ldelem Point
    call void Program::Show(valuetype Point)
    // a struct in a struct; the copy is changed, the first is not
    ldloca.s b
    initobj Crate
    ldloca.s b
    ldflda valuetype Point Crate::Corner
    ldc.i4.5
    stfld int32 Point::Y
    ldloca.s b
    ldc.i8 5000000000
    stfld int64 Crate::Size
    ldloc.3
    stloc.s c
    ldloca.s c
    ldflda valuetype Point Crate::Corner
    ldc.i4.1
    call instance void Point::Move(int32)
    ldloc.3
    ldfld valuetype Point Crate::Corner
    call void Program::Show(valuetype Point)
    ldloc.s c
    ldfld valuetype Point Crate::Corner
    call void Program::Show(valuetype Point)
    ldloca.s c
    ldfld int64 Crate::Size
    ldc.i4.1
    conv.i8
    add
    call void [mscorlib]System.Console::WriteLine(int64)
    // through pointers: ldobj reads a value, stobj stores one, cpobj copies one
    ldloca.s q
    ldloca.s p
    ldobj Point
    stobj Point
    ldloc.2
    ldc.i4.1
    ldelema Point
    ldloca.s q
    cpobj Point
    ldloc.2
    ldc.i4.1
    ldelem Point
    call void Program::Show(valuetype Point)
    // in a box: the box has a copy
    ldloc.0
    box Point
    stloc.s o
    ldloca.s p
    ldc.i4.m1
    call instance void Point::Move(int32)
    ldloc.s o
    call void [mscorlib]System.Console::WriteLine(object)
    ldloc.s o
    unbox.any Point
    call void Program::Show(valuetype Point)
    ldloc.0
    call void Program::Show(valuetype Point)
    // by its interface: through the box, and through a pointer with constrained.
    ldloc.s o
    castclass IMeasure
    callvirt instance int32 IMeasure::Sum()
    call void [mscorlib]System.Console::WriteLine(int32)
    ldloca.s p
    constrained. Point
    callvirt instance int32 IMeasure::Sum()
    call void [mscorlib]System.Console::WriteLine(int32)
    ldloc.s o
    isinst IMeasure
    ldnull
    cgt.un
    call void [mscorlib]System.Console::WriteLine(bool)
    ret
  }
}
