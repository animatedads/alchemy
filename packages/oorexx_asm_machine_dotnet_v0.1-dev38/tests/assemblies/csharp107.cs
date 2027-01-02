using System; using System.Runtime.InteropServices; using System.Runtime.CompilerServices;
class P { [StructLayout(LayoutKind.Explicit)] struct Ex { [FieldOffset(0)] public int A; [FieldOffset(0)] public byte B; } [StructLayout(LayoutKind.Sequential, Pack = 1)] struct Pk { public byte A; public int B; }
 static unsafe void Main(string[] w) { int k = -1; Console.WriteLine("begin"); switch (w[0]) {
  case "neg": { Span<int> s = stackalloc int[k]; Console.WriteLine(s.Length); break; }
  case "reuse": { int* p = stackalloc int[2]; var s = new Span<int>(p, 2); p[0] = 1; Console.WriteLine(s[0]); break; }
  case "other": { int* p = stackalloc int[2]; var s = new Span<int>(p, 2); var b = new Span<byte>(p, 8); Console.WriteLine(b.Length + s.Length); break; }
  case "layout": Console.WriteLine(sizeof(Ex)); break;
  case "pack": Console.WriteLine(sizeof(Pk)); break;
  case "outside": { int* p = stackalloc int[2]; Console.WriteLine(p[2]); break; }
  case "empty": Console.WriteLine(Unsafe.AreSame(ref MemoryMarshal.GetReference(new int[0].AsSpan()), ref k)); break;
  case "any": Console.WriteLine("ab".AsSpan().SplitAny(new Range[2], new[] { "b" })); break;
  case "step": Console.WriteLine(Unsafe.Add(ref k, 1)); break;
  case "as": Console.WriteLine(Unsafe.As<int, float>(ref k)); break; } } }
