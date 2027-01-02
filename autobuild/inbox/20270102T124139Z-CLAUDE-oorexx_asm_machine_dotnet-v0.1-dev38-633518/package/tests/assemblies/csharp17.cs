// csharp17.cs - typeof, GetType and the methods of System.Enum (0.1-dev13).
// What the .NET runtime prints is csharp17.expected.  Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
using System.Collections.Generic;
namespace Shop
{
    enum Colour { Red, Green = 5, Blue }
    [Flags] enum Perm { None = 0, Read = 1, Write = 2, Exec = 4, All = 7 }
    enum Small : byte { A = 1, B = 200 }
    struct Point { public int X; }
    class Animal { public class Tag { } }
    class Dog : Animal { }
    class MyError : InvalidOperationException { public MyError(string m) : base(m) { } }
    class P
    {
        static void T(Type t) { Console.WriteLine(t.Name + "|" + t.FullName + "|" + t.Namespace + "|" + t + "|" + t.IsEnum + " " + t.IsValueType + " " + t.IsClass + " " + t.IsArray + "|" + (t.BaseType == null ? "null" : t.BaseType.FullName)); }
        static void Main()
        {
            T(typeof(int)); T(typeof(string)); T(typeof(double)); T(typeof(object)); T(typeof(decimal)); T(typeof(bool)); T(typeof(char)); T(typeof(long)); T(typeof(byte)); T(typeof(DateTime));
            T(typeof(Colour)); T(typeof(Perm)); T(typeof(Point)); T(typeof(Animal)); T(typeof(Dog)); T(typeof(Animal.Tag)); T(typeof(P)); T(typeof(MyError)); T(typeof(int[])); T(typeof(string[])); T(typeof(Dog[])); T(typeof(Exception)); T(typeof(DayOfWeek));
            object[] things = { 1, "s", 2.5, 'c', true, 7L, 1.5m, Colour.Blue, new Point(), new Dog(), new int[2], new MyError("m"), new List<int>(), (byte)3, new DateTime(2026, 1, 1), Perm.Read | Perm.Exec };
            foreach (object o in things) Console.Write(o.GetType().Name + " "); Console.WriteLine();
            Animal a = new Dog(); Console.WriteLine(a.GetType().Name + " " + (a.GetType() == typeof(Dog)) + " " + (a.GetType() == typeof(Animal)) + " " + (a.GetType() != typeof(Animal)) + " " + a.GetType().Equals(typeof(Dog)) + " " + (typeof(int) == 5.GetType()) + " " + ("x".GetType() == typeof(string)) + " " + typeof(Dog).BaseType.Name + " " + (a is Animal) + " " + typeof(List<int>).Name + " " + typeof(Dictionary<string, int>).Name);
            try { throw new MyError("bad thing"); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message + " | " + e.GetType().FullName + " | " + e.GetType().BaseType.Name); }
            try { int.Parse("x"); } catch (Exception e) { Console.WriteLine(e.GetType().Name + " " + e.GetType()); }
            try { object n = null; n.GetType(); } catch (Exception e) { Console.WriteLine(e.GetType().Name); }
            Colour c = (Colour)Enum.Parse(typeof(Colour), "Green"); Console.WriteLine(c + " " + (int)c + " " + Enum.Parse<Colour>("Blue") + " " + Enum.Parse(typeof(Colour), "5") + " " + Enum.Parse(typeof(Colour), "17") + " " + Enum.Parse(typeof(Colour), " Red ") + " " + Enum.Parse(typeof(Colour), "green", true) + " " + Enum.Parse<Perm>("Read, Exec") + " " + Enum.Parse<Perm>("Write,Read") + " " + Enum.Parse<Perm>("7") + " " + Enum.Parse<Small>("B") + " " + Enum.Parse<Colour>("-1"));
            Colour got; Perm gotP; Console.WriteLine(Enum.TryParse("Blue", out got) + " " + got + " " + Enum.TryParse("blue", out got) + " " + got + " " + Enum.TryParse("blue", true, out got) + " " + got + " " + Enum.TryParse("9", out got) + " " + got + " " + Enum.TryParse("", out got) + " " + Enum.TryParse<Colour>(null, out got) + " " + Enum.TryParse("Read,Write", out gotP) + " " + gotP + " " + Enum.TryParse("Read;Write", out gotP) + " " + gotP);
            Console.WriteLine(Enum.IsDefined(typeof(Colour), 5) + " " + Enum.IsDefined(typeof(Colour), 3) + " " + Enum.IsDefined(typeof(Colour), "Blue") + " " + Enum.IsDefined(typeof(Colour), "blue") + " " + Enum.IsDefined(typeof(Colour), Colour.Red) + " " + Enum.IsDefined(typeof(Perm), 3) + " " + string.Join(",", Enum.GetNames(typeof(Colour))) + " " + string.Join(",", Enum.GetNames(typeof(Perm))) + " " + Enum.GetNames(typeof(Small)).Length + " " + Enum.GetName(typeof(Colour), 5) + " " + (Enum.GetName(typeof(Colour), 3) == null));
            Perm p = Perm.Read | Perm.Exec; Console.WriteLine(p.HasFlag(Perm.Read) + " " + p.HasFlag(Perm.Write) + " " + p.HasFlag(Perm.Read | Perm.Exec) + " " + p.HasFlag(Perm.None) + " " + Perm.All.HasFlag(p) + " " + Perm.Read.HasFlag(Perm.Read | Perm.Write) + " " + ((p & Perm.Exec) != 0) + " " + (p | Perm.Write) + " " + (p & ~Perm.Read) + " " + (Perm)0 + " " + (Perm)8 + " " + (Perm)9);
            Console.WriteLine(c.ToString("D") + " " + c.ToString("G") + " " + c.ToString("X") + " " + p.ToString("D") + " " + p.ToString("G") + " " + p.ToString("X") + " " + Small.B.ToString("X") + " " + Small.B.ToString("D") + " " + ((Colour)3).ToString("G") + " " + c.CompareTo(Colour.Blue) + " " + c.Equals(Colour.Green) + " " + c.Equals(5) + " " + (c == Colour.Green) + " " + c.GetType().Name + " " + Colour.Red.GetType().IsEnum);
            try { Enum.Parse(typeof(Colour), "Pink"); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
            try { Enum.Parse(typeof(Colour), ""); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
            try { Enum.Parse(typeof(Colour), null); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
            try { Enum.Parse(typeof(int), "1"); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
            try { Enum.Parse<Small>("300"); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
            try { Console.WriteLine(c.ToString("Q")); } catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
            var byType = new Dictionary<string, int>(); foreach (object o in things) { string n = o.GetType().Name; if (!byType.ContainsKey(n)) byType[n] = 0; byType[n]++; } Console.WriteLine(byType.Count + " kinds; Int32 " + byType["Int32"]);
            string setting = "Write"; Perm wanted; if (Enum.TryParse(setting, out wanted) && Perm.All.HasFlag(wanted)) Console.WriteLine("setting " + wanted + " is allowed, value " + (int)wanted);
        }
    }
}
