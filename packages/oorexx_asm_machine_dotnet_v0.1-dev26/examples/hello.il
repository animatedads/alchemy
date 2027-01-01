// hello.il - the smallest program.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
.assembly extern mscorlib {}
.assembly hello {}
.module hello.exe

.class public auto ansi beforefieldinit Program extends [mscorlib]System.Object
{
  .method public hidebysig static void Main() cil managed
  {
    .entrypoint
    .maxstack 8
    ldstr "Hello from CIL"
    call void [mscorlib]System.Console::WriteLine(string)
    ret
  }
}
