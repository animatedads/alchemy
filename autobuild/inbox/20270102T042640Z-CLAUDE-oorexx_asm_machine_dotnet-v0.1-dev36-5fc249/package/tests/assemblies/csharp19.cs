// csharp19.cs - Enum.IsDefined and Enum.GetName of 24 kinds of value for 7 enums, TryParse with a type, ToObject,
// GetHashCode, and the white space Parse drops (0.1-dev13).  What the .NET runtimes 8 to 11 print is csharp19.expected.
// Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
enum E { A = 1, B = 2 }
[Flags] enum F : sbyte { None = 0, A = 1, B = 2, Neg = -128 }
enum U8 : byte { X = 1, Hi = 255 } enum U64 : ulong { X = 1, Top = 18446744073709551615 } enum I64 : long { M = -1 } enum U32 : uint { Top = 4294967295 }
enum C : ushort { X = 97 }
class P { static void Main() {
 object[] vals = { F.A, 1.5, 'a', true, 1.5m, new object(), 1.5f, (byte)1, (sbyte)-128, 128, -1, -1L, (ulong)1, (ushort)2, (uint)2, (short)2, "A", E.B, (char)1, false, new int[1], typeof(E), DayOfWeek.Monday };
 Type[] ts = { typeof(E), typeof(F), typeof(U8), typeof(U64), typeof(I64), typeof(U32), typeof(C) };
 foreach (Type t in ts) { Console.WriteLine("== " + t);
  foreach (object v in vals) {
   string a, b;
   try { a = "" + Enum.IsDefined(t, v); } catch (Exception e) { a = e.GetType().Name + ": " + e.Message; }
   try { string n = Enum.GetName(t, v); b = n == null ? "null" : n; } catch (Exception e) { b = e.GetType().Name + ": " + e.Message; }
   Console.WriteLine(v.GetType().Name + " " + (v is Type || v.GetType() == typeof(object) || v is int[] || v is IntPtr || v is char ? "" : v) + " | " + a + " | " + b); } }
 object r;
 Console.WriteLine(Enum.TryParse(typeof(E), "B", out r) + " " + r + " " + Enum.TryParse(typeof(E), "b", out r) + " " + (r == null) + " " + Enum.TryParse(typeof(E), "b", true, out r) + " " + r + " " + r.GetType() + " " + Enum.TryParse(typeof(E), null, out r) + " " + (r == null) + " " + Enum.TryParse(typeof(E), "9999999999", out r) + " " + (r == null) + " " + Enum.TryParse(typeof(E), "7", out r) + " " + r);
 try { Enum.TryParse(null, "B", out r); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
 try { Enum.TryParse(typeof(int), "B", out r); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
 Console.WriteLine(Enum.ToObject(typeof(E), 2) + " " + Enum.ToObject(typeof(E), 2L) + " " + Enum.ToObject(typeof(F), 384) + " " + Enum.ToObject(typeof(F), -128L) + " " + Enum.ToObject(typeof(U8), -1) + " " + Enum.ToObject(typeof(U8), (byte)1) + " " + Enum.ToObject(typeof(U64), -1L) + " " + Enum.ToObject(typeof(U64), ulong.MaxValue) + " " + Enum.ToObject(typeof(E), (sbyte)-1) + " " + Enum.ToObject(typeof(E), (ushort)2) + " " + Enum.ToObject(typeof(E), (uint)2) + " " + Enum.ToObject(typeof(E), (short)2) + " " + Enum.ToObject(typeof(E), 4294967298L) + " " + Enum.ToObject(typeof(E), (object)2) + " " + Enum.ToObject(typeof(E), (object)E.B) + " " + Enum.ToObject(typeof(E), 2).GetType());
 try { Enum.ToObject(null, 1); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
 try { Enum.ToObject(typeof(int), 1); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
 try { Enum.ToObject(typeof(E), (object)"A"); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
 Console.WriteLine(E.A.GetHashCode() + " " + F.Neg.GetHashCode() + " " + U8.Hi.GetHashCode() + " " + U32.Top.GetHashCode() + " " + I64.M.GetHashCode() + " " + U64.Top.GetHashCode() + " " + ((I64)5000000000).GetHashCode() + " " + C.X.GetHashCode());
 Console.WriteLine(Enum.Parse(typeof(E), "1\0") + " " + Enum.Parse(typeof(E), "1 \0\0") + "|" + Enum.TryParse(typeof(E), "1\0 ", out r) + "|" + Enum.TryParse(typeof(E), "A\0", out r) + "|" + Enum.TryParse(typeof(E), "+", out r)+ "|" + Enum.TryParse(typeof(E), "1\u00A0", out r)+ "|" + Enum.TryParse(typeof(E), "\u00A01", out r)+ "|" + Enum.TryParse(typeof(E), "A\u00A0,\u2003B", out r) + r+ "|" + Enum.TryParse(typeof(E), "\u0085A", out r)+ "|" + Enum.TryParse(typeof(E), "\u200BA", out r)+ "|" + Enum.TryParse(typeof(E), "\u180EA", out r) + "|" + Enum.TryParse(typeof(E), "\u3000A\u205F", out r) + "|" + Enum.TryParse(typeof(E), "\u001FA", out r) + "|" + Enum.TryParse(typeof(E), "\u001CA", out r));
}}
