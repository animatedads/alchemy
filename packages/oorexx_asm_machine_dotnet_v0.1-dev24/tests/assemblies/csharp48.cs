using System;
using System.Collections;
using System.Collections.Generic;
class Oops<T> : Exception { public T Info; public Oops(T i) { Info = i; } }
class Box<T> { public T V; public string Try(Action a) { try { a(); return "fine"; } catch (Oops<T> o) when (o.Info != null) { return "mine " + o.Info; } catch (Oops<T[]> o) { return "many " + o.Info.Length; } finally { Console.Write("end of " + typeof(T).Name + " "); } } }
class P {
    static string Which<T>(int n, T v) { switch (n) { case 0: return typeof(T).Name; case 1: return v.ToString(); case 2: return new T[4].Length + typeof(T[]).Name; case 3: return new Box<T> { V = v }.V + "!"; case 4: return new List<T> { v, v }.Count + "x"; default: return default(T) + "?"; } }
    static string Old(IEnumerable s) { string r = ""; foreach (object x in s) r += x.GetType().Name + x + "/"; return r; }
    static long Large<T>(long a, double d, T v) { long big = 0x0F28007000000073L; double e = 1.5; float f = 2.25f; return v is int ? big + a : (long)(e + f + d); }
    static void Main() {
        Console.WriteLine(new Box<int>().Try(() => { throw new Oops<int>(3); })); Console.WriteLine(new Box<string>().Try(() => { throw new Oops<string[]>(new string[2]); })); Console.WriteLine(new Box<string>().Try(() => { }));
        try { new Box<string>().Try(() => { throw new Oops<int>(4); }); } catch (Oops<int> o) { Console.WriteLine("outside " + o.Info); } try { new Box<string>().Try(() => { throw new Oops<string>(null); }); } catch (Oops<string> o) { Console.WriteLine("outside " + (o.Info == null)); }
        for (int i = 0; i < 6; i++) Console.Write(Which(i, 7) + " " + Which(i, "t") + " " + Which(i, 2.5m) + ";"); Console.WriteLine();
        Console.WriteLine(Old(new List<int> { 1, 2 }) + Old(new[] { DayOfWeek.Friday }) + Old(new Dictionary<int, string> { { 1, "a" } }) + Old("hi") + Old(new object[] { 1, "b" }));
        Console.WriteLine(Large(1, 0.25, 0) + " " + Large(1, 0.25, ""));
    }
}
