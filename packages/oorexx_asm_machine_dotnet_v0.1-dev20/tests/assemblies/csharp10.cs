using System;
using System.Collections.Generic;
enum Dup { One = 1, Uno = 1, Two = 2 }
[Flags] enum Perm { None = 0, Read = 1, Write = 2 }
enum Colour { Red, Green }
class Program
{
    static void Main(string[] args)
    {
        string what = args.Length > 0 ? args[0] : "";
        Console.WriteLine("asked: " + what);
        double big = double.Parse("3e9"), half = 0.5, m = 1234.5678; Colour c = Colour.Green; Perm p = Perm.Read;
        if (what == "pow") Console.WriteLine(Math.Pow(2, 10));
        if (what == "sin") Console.WriteLine(Math.Sin(half));
        if (what == "round2") Console.WriteLine(Math.Round(m, 2));
        if (what == "toint") Console.WriteLine((int)big);
        if (what == "touint") Console.WriteLine((uint)-half - 1 + (uint)(-big));
        if (what == "nanint") Console.WriteLine((long)(half - half) / (long)((half - half) / (half - half)));
        if (what == "exp") Console.WriteLine(m.ToString("E2"));
        if (what == "custom") Console.WriteLine(m.ToString("0.00"));
        if (what == "general") Console.WriteLine($"{m:G5}");
        if (what == "comma") Console.WriteLine(double.Parse("1,000.5"));
        if (what == "dup") Console.WriteLine(Dup.One);
        if (what == "dupok") Console.WriteLine(Dup.Two + " " + (Dup)7);
        if (what == "hasflag") Console.WriteLine(p.HasFlag(Perm.Read));
        if (what == "enumformat") Console.WriteLine(c.ToString("D"));
        if (what == "enumparse") Console.WriteLine(Enum.Parse(typeof(Colour), "Red"));
        if (what == "gettype") Console.WriteLine(half.GetType());
        if (what == "zeros") { List<double> l = new List<double> { 0.0, -0.0, 1.0 }; l.Sort(); Console.WriteLine(l[0]); }
        if (what == "doublekey") { Dictionary<double, int> d = new Dictionary<double, int>(); d[half] = 1; Console.WriteLine(d.Count); }
        if (what == "decimal") { decimal d = 1.5m; Console.WriteLine(d + d); }
        if (what == "ok") Console.WriteLine(Math.Sqrt(big) + " " + c + " " + (p | Perm.Write) + " " + $"{half:F3}|{c,7}|" + (long)big);
        Console.WriteLine("done");
    }
}
