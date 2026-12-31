// shapes.il - classes: an interface, an abstract class, two classes that override, fields, a static counter,
// a class initializer, a virtual call, a type test, a box.
// Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly shapes {}

.class interface public abstract IShape
{
  .method public abstract virtual newslot instance int32 Area() cil managed { }
}
.class public abstract Shape extends [mscorlib]System.Object implements IShape
{
  .field private static int32 made
  .field family int32 w
  .method family specialname rtspecialname instance void .ctor(int32 w) cil managed
  {
    .maxstack 2
    ldarg.0
    call instance void [mscorlib]System.Object::.ctor()
    ldarg.0
    ldarg.1
    stfld int32 Shape::w
    ldsfld int32 Shape::made
    ldc.i4.1
    add
    stsfld int32 Shape::made
    ret
  }
  .method public abstract virtual newslot instance int32 Area() cil managed { }
  .method public virtual newslot instance string Name() cil managed
  {
    ldstr "shape"
    ret
  }
  .method public static int32 Made() cil managed
  {
    ldsfld int32 Shape::made
    ret
  }
  .method public virtual instance string ToString() cil managed
  {
    .maxstack 3
    .locals init (int32 area)
    ldarg.0
    callvirt instance int32 Shape::Area()
    stloc.0
    ldarg.0
    callvirt instance string Shape::Name()
    ldstr " of "
    ldloca.s area
    call instance string [mscorlib]System.Int32::ToString()
    call string [mscorlib]System.String::Concat(string, string, string)
    ret
  }
}
.class public Square extends Shape
{
  .method public specialname rtspecialname instance void .ctor(int32 w) cil managed
  {
    ldarg.0
    ldarg.1
    call instance void Shape::.ctor(int32)
    ret
  }
  .method public virtual instance int32 Area() cil managed
  {
    ldarg.0
    ldfld int32 Shape::w
    ldarg.0
    ldfld int32 Shape::w
    mul
    ret
  }
  .method public virtual instance string Name() cil managed
  {
    ldstr "square"
    ret
  }
}
.class public Rect extends Shape
{
  .field private int32 h
  .method public specialname rtspecialname instance void .ctor(int32 w, int32 h) cil managed
  {
    ldarg.0
    ldarg.1
    call instance void Shape::.ctor(int32)
    ldarg.0
    ldarg.2
    stfld int32 Rect::h
    ret
  }
  .method public virtual instance int32 Area() cil managed
  {
    ldarg.0
    ldfld int32 Shape::w
    ldarg.0
    ldfld int32 Rect::h
    mul
    ret
  }
}
.class public Program extends [mscorlib]System.Object
{
  .field private static class Shape[] all
  .method private specialname rtspecialname static void .cctor() cil managed
  {
    .maxstack 5
    ldc.i4.3
    newarr Shape
    dup
    ldc.i4.0
    ldc.i4.3
    newobj instance void Square::.ctor(int32)
    stelem.ref
    dup
    ldc.i4.1
    ldc.i4.2
    ldc.i4.5
    newobj instance void Rect::.ctor(int32, int32)
    stelem.ref
    dup
    ldc.i4.2
    ldc.i4.4
    newobj instance void Square::.ctor(int32)
    stelem.ref
    stsfld class Shape[] Program::all
    ret
  }
  .method public static int32 Main() cil managed
  {
    .entrypoint
    .maxstack 3
    .locals init (int32 i, int32 sum, object o)
  next:
    ldloc.0
    ldsfld class Shape[] Program::all
    ldlen
    conv.i4
    bge.s done
    ldsfld class Shape[] Program::all
    ldloc.0
    ldelem.ref
    dup
    call void [mscorlib]System.Console::WriteLine(object)
    callvirt instance int32 IShape::Area()
    ldloc.1
    add
    stloc.1
    ldloc.0
    ldc.i4.1
    add
    stloc.0
    br.s next
  done:
    ldstr "made "
    call void [mscorlib]System.Console::Write(string)
    call int32 Shape::Made()
    call void [mscorlib]System.Console::WriteLine(int32)
    ldsfld class Shape[] Program::all
    ldc.i4.1
    ldelem.ref
    stloc.2
    ldloc.2
    isinst Rect
    ldnull
    cgt.un
    call void [mscorlib]System.Console::WriteLine(bool)
    ldloc.2
    isinst Square
    ldnull
    cgt.un
    call void [mscorlib]System.Console::WriteLine(bool)
    ldloc.1
    box [mscorlib]System.Int32
    stloc.2
    ldloc.2
    call void [mscorlib]System.Console::WriteLine(object)
    ldloc.2
    unbox.any [mscorlib]System.Int32
    ret
  }
}
