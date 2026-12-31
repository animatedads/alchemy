using System;
using System.Collections.Generic;
[Flags] enum Perm { None = 0, Read = 1, Write = 2, Exec = 4, All = 7 }
enum Colour { Red, Green = 5, Blue }
enum Small : byte { A = 1, B = 200 }
enum Neg : long { Min = -5000000000, Zero = 0, Max = 5000000000 }
enum Dup { One = 1, Uno = 1, Two = 2 }
[Flags] enum NoZero { A = 1, B = 2 }
class Program
{
    static void P(double d) { Console.WriteLine(d); }
    static void F(float f) { Console.WriteLine(f); }
    static void Main()
    {
        Console.WriteLine("-- double text");
        double[] ds = { 0.0, -0.0, 1.0, -1.5, 0.1, 0.2, 0.1 + 0.2, 1.0 / 3.0, 2.0 / 3.0, 100.0, 1e14, 123456789012345.0, 1e15, 1234567890123456.0, 1e16, 1.5e16, 123456789012345678.0, 1e21, 1e22, 1e23, 1e100, 1.7976931348623157e308,
            0.001, 0.0001, 0.00012345, 0.00001, 1.5e-5, 1e-7, 4.9e-324, 2.2250738585072014e-308, 2.225073858507201e-308, 5e-324, 9007199254740992.0, 9007199254740993.0, 0.30000000000000004, 0.3, 3.141592653589793, 2.718281828459045, 1e-10, 123.456, 99999999999999.9, 999999999999999.9, 9999999999999999.0, 0.5, 4.35, 2.675, 1.005, 5e-5, 9.5e-5, 0.000099999, 1.0e-4 };
        foreach (double d in ds) P(d);
        P(double.NaN); P(double.PositiveInfinity); P(double.NegativeInfinity); P(double.MaxValue); P(double.MinValue); P(double.Epsilon);
        Console.WriteLine("-- float text");
        float[] fs = { 0f, -0f, 1f, 0.1f, 0.2f, 0.1f + 0.2f, 1f / 3f, 16777216f, 16777217f, 1e7f, 1234567f, 12345678f, 9999999f, 1e8f, 3.4028235e38f, 1.4e-45f, 1e-5f, 0.0001f, 0.00012345f, 123.456f, 1.5e-5f, 3.14159274f, 1e10f, 0.5f, 2.5f };
        foreach (float f in fs) F(f);
        F(float.NaN); F(float.PositiveInfinity); F(float.NegativeInfinity);
        Console.WriteLine("-- precision of float arithmetic");
        float a = 16777216f, b = 1f; float c = a + b; double cd = a + b; double cd2 = (double)a + b;
        Console.WriteLine(c + " " + cd + " " + cd2 + " " + (a + b == a) + " " + ((double)a + b == a));
        float third = 1f / 3f; double w = third; Console.WriteLine(w + " " + third * 3f + " " + (double)(third * 3f) + " " + (double)third * 3);
        float big = 3e38f; Console.WriteLine(big * 10f + " " + (double)big * 10 + " " + (big * 10f / 10f));
        Console.WriteLine("-- arithmetic");
        double x = 7.5, y = 2.0, z = 0.0;
        Console.WriteLine((x + y) + " " + (x - y) + " " + (x * y) + " " + (x / y) + " " + (x % y) + " " + (-x % y) + " " + (x % -y) + " " + (-x));
        Console.WriteLine((x / z) + " " + (-x / z) + " " + (z / z) + " " + (x % z) + " " + (double.PositiveInfinity % y) + " " + (x % double.PositiveInfinity) + " " + (5.5 % 0.1) + " " + (1e300 % 7.0) + " " + (-0.0 % 5.0));
        Console.WriteLine((1e308 * 10) + " " + (1e-320 / 1e10) + " " + (0.1 + 0.2 == 0.3) + " " + (0.1 + 0.2 - 0.3) + " " + (1e16 + 1) + " " + (1e16 + 2));
        double nan = double.NaN;
        Console.WriteLine((nan == nan) + " " + (nan != nan) + " " + (nan < 1) + " " + (nan > 1) + " " + (nan <= 1) + " " + (nan >= 1) + " " + !(nan < 1) + " " + !(nan >= 1) + " " + (0.0 == -0.0) + " " + double.IsNaN(nan) + " " + nan.Equals(nan) + " " + (1.0).Equals(1.0) + " " + (0.0).Equals(-0.0));
        if (nan < 1) Console.Write("lt "); else Console.Write("not-lt "); if (nan >= 1) Console.Write("ge "); else Console.Write("not-ge "); if (nan != 1) Console.Write("ne "); if (!(nan > 1)) Console.Write("not-gt"); Console.WriteLine();
        Console.WriteLine("-- conversions");
        int i = 7; long l = 9007199254740993; uint u = 4000000000; ulong ul = 18446744073709551615; long l2 = long.MaxValue;
        Console.WriteLine((double)i + " " + (double)l + " " + (double)u + " " + (double)ul + " " + (float)l + " " + (float)ul + " " + (double)l2 + " " + (float)i / 2 + " " + i / 2 + " " + i / 2.0 + " " + (float)16777217 + " " + (float)(double)16777217L);
        double[] cv = { 3.99, 0.5, 65.7, 2.5, 0.1, 100.9, 127.9, 1e-50, 0.0, -0.0, 126.5 };
        foreach (double q in cv) Console.Write((int)q + "," + (long)q + "," + (uint)q + "," + (ulong)q + "," + (byte)q + "," + (sbyte)q + "," + (short)q + "," + (ushort)q + "," + (int)(char)q + "," + (float)q + "," + (int)(float)q + " ; ");
        Console.WriteLine();
        double c1 = 1e18, c2 = 4e9, c3 = 1.8e19, c4 = -3.99, c5 = -128.9, c6 = -32768.5, c7 = 2147483647.9, c8 = -2147483648.9, c9 = 4294967295.5, c10 = 9.2e18, c11 = 255.9, c12 = 65535.9;
        Console.WriteLine((long)c1 + " " + (uint)c2 + " " + (ulong)c3 + " " + (int)c4 + " " + (long)c4 + " " + (sbyte)c5 + " " + (short)c6 + " " + (int)c7 + " " + (int)c8 + " " + (uint)c9 + " " + (long)c10 + " " + (byte)c11 + " " + (ushort)c12 + " " + (short)c5 + " " + (long)c8);
        float f01 = 0.1f; Console.WriteLine((double)f01 + " " + (double)(float)1e-50 + " " + (float)1e50 + " " + (double)(float)cv[4]);
        string[] names = { "i4", "u4", "i8", "u8", "u1", "i1", "i2", "u2" };
        double[] ov = { 3e9, double.NaN, -0.5, -0.9, 9.2e18, -1.0, 255.5, 256.0, 2147483647.5, 2147483648.0, -2147483648.5, -2147483649.0, 4294967295.9, 4294967296.0, 9223372036854775807.0, 1.8446744073709552e19, 1.8446744073709550e19, -9223372036854775808.0, -9.3e18, double.PositiveInfinity, 127.9, 128.0, -128.9, -129.0, 65535.9, 65536.0, -32768.9, -32769.0, 32767.9, 32768.0 };
        foreach (double q in ov)
        {
            Console.Write(q + ":");
            for (int k = 0; k < 8; k++)
            {
                try { checked { switch (k) { case 0: Console.Write((int)q); break; case 1: Console.Write((uint)q); break; case 2: Console.Write((long)q); break; case 3: Console.Write((ulong)q); break; case 4: Console.Write((byte)q); break; case 5: Console.Write((sbyte)q); break; case 6: Console.Write((short)q); break; default: Console.Write((ushort)q); break; } } }
                catch (OverflowException) { Console.Write("OVF"); }
                Console.Write(",");
            }
            Console.Write(" ");
        }
        Console.WriteLine();
        try { checked { int o = (int)ov[0]; Console.WriteLine(o); } } catch (OverflowException e) { Console.WriteLine(e.Message); }
        Console.WriteLine("-- Math");
        Console.WriteLine(Math.Sqrt(2) + " " + Math.Sqrt(-1) + " " + Math.Sqrt(1e300) + " " + Math.Abs(-2.5) + " " + Math.Abs(-0.0) + " " + Math.Floor(2.5) + " " + Math.Floor(-2.5) + " " + Math.Ceiling(2.1) + " " + Math.Ceiling(-2.9) + " " + Math.Truncate(-2.9) + " " + Math.Round(2.5) + " " + Math.Round(3.5) + " " + Math.Round(-2.5) + " " + Math.Round(2.4999) + " " + Math.Round(0.49999999999999994) + " " + Math.Floor(-0.0) + " " + Math.Ceiling(-0.5) + " " + Math.Round(-0.4));
        Console.WriteLine(Math.Max(1.5, 2.5) + " " + Math.Min(1.5, 2.5) + " " + Math.Max(nan, 1) + " " + Math.Min(1, nan) + " " + Math.Max(0.0, -0.0) + " " + Math.Min(0.0, -0.0) + " " + Math.Abs(-7) + " " + Math.Max(3, 9) + " " + Math.Min(3L, 9L) + " " + Math.Abs(-2.5f) + " " + Math.Sign(-2.5) + " " + Math.Sign(0.0) + " " + Math.Sign(7) + " " + Math.Max(2.5f, 1f) + " " + Math.PI + " " + Math.E + " " + Math.Floor(1e300) + " " + Math.Round(1e300));
        double nz = -0.0, pz = 0.0; float one3 = 1f / 3f;
        Console.WriteLine(Math.Max(nz, pz) + " " + Math.Max(pz, nz) + " " + Math.Min(nz, pz) + " " + Math.Min(pz, nz) + " " + Math.Max(-0f, 0f) + " " + Math.Min(0f, -0f) + " " + Math.Max(1, nan) + " " + Math.Min(nan, 1) + " " + (one3 + one3 + one3) + " " + (double)(one3 * one3) + " " + one3 * (double)one3);
        Console.WriteLine("-- formats");
        double m = 1234.5678, t = 0.125, n5 = -0.001, h = 2.5, e3 = 1e21, v = 0.045;
        Console.WriteLine(m.ToString("F2") + " " + t.ToString("F2") + " " + n5.ToString("F2") + " " + h.ToString("F0") + " " + (3.5).ToString("F0") + " " + e3.ToString("F1") + " " + m.ToString("F0") + " " + m.ToString("F") + " " + (0.0).ToString("F3") + " " + v.ToString("F2") + " " + (1.005).ToString("F2") + " " + (-1.5).ToString("F0") + " " + (1e-7).ToString("F10") + " " + nan.ToString("F2") + " " + (1.0 / 0).ToString("F2") + " " + (0.1f).ToString("F3") + " " + m.ToString("f1") + " " + (1.0/3).ToString("F20"));
        Console.WriteLine($"{m:F2}|{t:F1}|{i:F2}|{m,10:F1}|{m}|{third}" + string.Format("|{0:F3}|{1}", m, t) + "|" + m.ToString("N2") + "|" + i.ToString("D5") + "|" + i.ToString("X") + "|" + 255.ToString("x4") + "|" + (-m).ToString("N1") + "|" + 1234567.ToString("N0") + "|" + (-1234567L).ToString("N") + "|" + (-42).ToString("D5") + "|" + (-1).ToString("X") + "|" + (-1L).ToString("x") + "|" + ((byte)200).ToString("X4") + "|" + 999.5.ToString("N0") + "|" + 0.5.ToString("N0") + "|" + 1e15.ToString("N0") + "|" + i.ToString("F0") + "|" + 12.ToString("D") + "|" + string.Format("{0,-6}|{1,6}|{0,2}|{2,-4:D2}|{3,8:N1}", "ab", "cd", 5, 1234.56));
        Console.WriteLine("-- parse");
        string[] texts = { "1.5", "-0.25", "1e3", "1E-3", " 42 ", "+7", ".5", "5.", "0x10", "abc", "", "NaN", "Infinity", "-Infinity", "1.7976931348623159e308", "4.9e-325", "0.1", "9007199254740993", "1e400", "-0", "1_0", "1 0", "٣", "1.5e", "1d", "1.0f", "∞", "-∞", "infinity", "nan", "1e+2", "0.30000000000000004", "2.2250738585072011e-308", "1" };
        foreach (string s in texts) { try { Console.Write(double.Parse(s) + ";"); } catch (FormatException e) { Console.Write("[" + e.Message + "];"); } catch (OverflowException e) { Console.Write("{" + e.Message + "};"); } }
        Console.WriteLine();
        double parsed; Console.WriteLine(double.TryParse("2.5", out parsed) + " " + parsed + " " + double.TryParse("x", out parsed) + " " + parsed + " " + float.Parse("0.1") + " " + float.Parse("16777217") + " " + float.Parse("1e39") + " " + int.Parse("12") + " " + long.Parse("-5000000000"));
        try { double.Parse(null); } catch (ArgumentNullException e) { Console.WriteLine(e.Message); }
        Console.WriteLine(Convert.ToDouble("3.5") + " " + Convert.ToInt32(2.5) + " " + Convert.ToInt32(3.5) + " " + Convert.ToInt32(-2.5) + " " + Convert.ToDouble(7) + " " + Convert.ToInt32("42"));
        try { Console.WriteLine(Convert.ToInt32(3e9)); } catch (OverflowException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(Convert.ToInt32(nan)); } catch (OverflowException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(long.Parse("9223372036854775808")); } catch (OverflowException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(Math.Abs(int.Parse("-2147483648"))); } catch (OverflowException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(Math.Abs(long.MinValue + long.Parse("0"))); } catch (OverflowException e) { Console.WriteLine(e.Message); }
        int ti; long tl; Console.WriteLine(int.TryParse("12", out ti) + " " + ti + " " + int.TryParse("x", out ti) + " " + ti + " " + int.TryParse("3000000000", out ti) + " " + ti + " " + long.TryParse(" -77 ", out tl) + " " + tl + " " + int.TryParse((string)null, out ti) + " " + double.TryParse((string)null, out parsed) + " " + int.TryParse("+5", out ti) + ti + " " + int.TryParse("", out ti) + " " + int.TryParse("1.0", out ti));
        Console.WriteLine("-- collections of double");
        List<double> ld = new List<double> { 2.5, -1.0, 1e10, 0.1, -0.0, 3.0 }; ld.Sort(); foreach (double d in ld) Console.Write(d + " "); Console.WriteLine(ld.Contains(0.1) + " " + ld.IndexOf(0.0) + " " + ld.IndexOf(-0.0) + " " + ld.IndexOf(3) + " " + ld.Contains(nan));
        List<double> ln = new List<double> { 1.0, nan, -1.0, nan, double.NegativeInfinity }; Console.Write(ln.Contains(nan) + " " + ln.IndexOf(nan) + " "); ln.Sort(); foreach (double d in ln) Console.Write(d + " "); Console.WriteLine();
        object bo = 2.5; object bf = 2.5f; Console.WriteLine(bo + " " + bf + " " + bo.Equals(2.5) + " " + bo.Equals(2.5f) + " " + (bo is double) + " " + (bf is double) + " " + (double)bo * 2);
        List<float> lf = new List<float> { 2.5f, float.NaN, -1f }; lf.Sort(); float[] fa = lf.ToArray(); double[] da = new double[3]; da[1] = 2.5; da[2] = da[1] * fa[2];
        Console.WriteLine(fa[0] + " " + fa[1] + " " + fa.Length + " " + da[0] + " " + da[2] + " " + lf.Contains(float.NaN) + " " + lf.IndexOf(2.5f));
        try { float bad = (float)bo; Console.WriteLine(bad); } catch (InvalidCastException e) { Console.WriteLine(e.Message); }
        Console.WriteLine("-- enums");
        Colour col = Colour.Green; Perm p = Perm.Read | Perm.Exec; object bc = Colour.Blue;
        Console.WriteLine(col + " " + Colour.Red + " " + (Colour)6 + " " + (Colour)7 + " " + (Colour)(-1) + " " + col.ToString() + " " + bc + " " + $"{col}/{p}" + " " + string.Format("{0} {1}", col, (Colour)99));
        Console.WriteLine(p + " | " + Perm.None + " | " + (Perm)0 + " | " + Perm.All + " | " + (Perm.Read | Perm.Write | Perm.Exec) + " | " + (Perm)8 + " | " + (Perm)9 + " | " + (Perm)3 + " | " + (Perm)6 + " | " + (Perm)(-1) + " | " + (Perm)15);
        Console.WriteLine(Small.B + " " + (Small)1 + " " + (Small)2 + " " + Neg.Min + " " + Neg.Max + " " + (Neg)1 + " " + Neg.Zero + " " + (NoZero)0 + " " + (NoZero)3 + " " + (NoZero)4 + " " + (NoZero)5);
        Console.WriteLine(col.Equals(Colour.Green) + " " + col.Equals(5) + " " + bc.Equals(Colour.Blue) + " " + (col == Colour.Green) + " " + Dup.Two + " " + (Dup)3);
        Colour[] cs = { Colour.Blue, Colour.Red }; List<Colour> lc = new List<Colour> { Colour.Green, Colour.Red }; Dictionary<Colour, int> dc = new Dictionary<Colour, int>(); dc[Colour.Red] = 1; dc[Colour.Blue] = 2;
        Console.Write(cs[0] + " " + lc[0] + " " + lc.Contains(Colour.Red) + " " + lc.IndexOf(Colour.Red) + " " + dc[Colour.Blue] + " "); foreach (Colour k in lc) Console.Write(k + ","); foreach (KeyValuePair<Colour, int> kv in dc) Console.Write(kv.Key + "=" + kv.Value + ","); Console.WriteLine();
        try { Console.WriteLine(dc[Colour.Green]); } catch (KeyNotFoundException e) { Console.WriteLine(e.Message); }
        try { dc.Add(Colour.Red, 5); } catch (ArgumentException e) { Console.WriteLine(e.Message); }
        Shape sh = new Shape(); sh.Width = 2.5; sh.Scale = 1.5f; Shape.Unit = 0.25; sh.Grow(2);
        Console.WriteLine(sh.Width + " " + sh.Scale + " " + sh.Area() + " " + Shape.Unit + " " + Half(sh.Width) + " " + Mean(new double[] { 1, 2, 4 }) + " " + Third(1f));
        double acc = 0; for (int k = 0; k < 10; k++) acc += 0.1; float facc = 0; for (int k = 0; k < 10; k++) facc += 0.1f;
        Console.WriteLine(acc + " " + (acc == 1.0) + " " + facc + " " + (facc == 1f) + " " + (acc < 1.0 ? "below" : "not below") + " " + (float)acc + " " + (acc > facc));
    }
    static double Half(double d) { return d / 2; }
    static float Third(float f) { return f / 3; }
    static double Mean(double[] xs) { double t = 0; foreach (double x in xs) t += x; return t / xs.Length; }
}
struct Shape
{
    public double Width; public float Scale; public static double Unit;
    public void Grow(int by) { Width = Width * by + Unit; Scale *= by; }
    public double Area() { return Width * Width * Scale; }
}
