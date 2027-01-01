using System;
using System.Collections.Generic;
enum Suit { Clubs, Hearts }
class Plain { public int Id; }
class Same { public int Id; public override bool Equals(object o) { return o is Same && ((Same)o).Id == Id; } public override int GetHashCode() { return Id; } }
class Program
{
    static void Main(string[] args)
    {
        string what = args.Length > 0 ? args[0] : "";
        Console.WriteLine("asked: " + what);
        if (what == "enumtext") Console.WriteLine(Suit.Hearts);
        if (what == "enumhole") { Suit s = Suit.Hearts; Console.WriteLine($"suit {s}"); }
        if (what == "sortmixed") { List<string> l = new List<string> { "b", "A" }; l.Sort(); Console.WriteLine(l[0]); }
        if (what == "sortok") { List<string> l = new List<string> { "b2", "a", "b10" }; l.Sort(); Console.WriteLine(l[0] + l[1] + l[2]); }
        if (what == "width") Console.WriteLine(string.Format("{0,5}|{1:X}", 1, 255));
        if (what == "keytype") { Dictionary<Plain, int> d = new Dictionary<Plain, int>(); d[new Plain()] = 1; Console.WriteLine(d.Count); }
        if (what == "ownequals") { List<Same> l = new List<Same> { new Same() }; Console.WriteLine(l.Contains(new Same())); }
        if (what == "plaincontains") { Plain p = new Plain(); List<Plain> l = new List<Plain> { new Plain(), p }; Console.WriteLine(l.IndexOf(p) + " " + l.Contains(new Plain())); }
        if (what == "addrange") { List<int> l = new List<int>(); l.AddRange(new int[] { 1, 2 }); Console.WriteLine(l.Count); }
        if (what == "interface") { IEnumerable<int> e = new List<int> { 1 }; foreach (int v in e) Console.WriteLine(v); }
        if (what == "keys") { Dictionary<int, int> d = new Dictionary<int, int>(); d[1] = 2; foreach (int k in d.Keys) Console.WriteLine(k); }
        Console.WriteLine("done");
    }
}
