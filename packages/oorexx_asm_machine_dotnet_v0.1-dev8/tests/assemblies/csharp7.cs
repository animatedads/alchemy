using System;
using System.Collections.Generic;
enum Suit : byte { Clubs, Hearts = 3, Spades }
enum Big : long { Small = 1, Huge = 5000000000 }
struct Vec
{
    public int X; public long L;
    public Vec(int x, long l) { X = x; L = l; }
}
struct Line
{
    public Vec A, B; public string Name;
    public int Span() { return B.X - A.X; }
    public void Shift(int d) { A.X += d; B.X += d; }
}
struct Counter
{
    public static Counter Shared;
    public int N;
    public Counter Next() { Counter c = this; c.N++; return c; }
}
class Holder
{
    public Line Kept; public Suit S; public Vec[] Many = new Vec[3];
    public Vec Make(int k) { return new Vec(k, k * 1000000000L); }
}
class Thing { public int Id; public Thing(int id) { Id = id; } }
class Program
{
    static int Score(Suit s)
    {
        switch (s) { case Suit.Clubs: return 1; case Suit.Hearts: return 30; case Suit.Spades: return 40; default: return -1; }
    }
    static void Swap(ref Vec a, ref Vec b) { Vec t = a; a = b; b = t; }
    static Vec Zero() { return default(Vec); }
    static void Fill(out Vec v) { v = new Vec(77, 78); }
    static void Main()
    {
        Line a; a.A = new Vec(1, 2); a.B = new Vec(10, 20); a.Name = "a";
        Line b = a; b.Shift(5); b.Name = "b";
        Console.WriteLine(a.Span() + " " + a.A.X + " " + b.A.X + " " + b.B.X + " " + a.Name + b.Name + " " + b.B.L);
        Holder h = new Holder(); h.Kept = b; h.Kept.A.X = 500; h.Kept.Shift(1);
        Console.WriteLine(h.Kept.A.X + " " + b.A.X + " " + h.Kept.Span() + " " + h.Make(3).L + " " + h.Make(4).X);
        h.Many[1] = h.Make(8); h.Many[2].L = 9; Vec m = h.Many[1]; m.X = 0;
        Console.WriteLine(h.Many[0].X + " " + h.Many[1].X + " " + h.Many[2].L + " " + m.X + " " + h.Many.Length);
        Vec p = new Vec(1, 1), q = new Vec(2, 2); Swap(ref p, ref q); Swap(ref h.Many[0], ref p);
        Vec z = Zero(); Vec f; Fill(out f);
        Console.WriteLine(p.X + " " + q.X + " " + h.Many[0].X + " " + z.X + z.L + " " + f.X + f.L);
        Counter.Shared.N = 4; Counter c = Counter.Shared.Next().Next();
        Console.WriteLine(c.N + " " + Counter.Shared.N);
        object boxed = p; Vec back = (Vec)boxed; p.X = 99;
        Console.WriteLine(back.X + " " + ((Vec)boxed).X + " " + (boxed is Vec) + " " + (boxed is Line) + " " + boxed);
        try { object o = "text"; Vec bad = (Vec)o; Console.WriteLine(bad.X); } catch (InvalidCastException e) { Console.WriteLine(e.Message); }
        try { object o = null; Vec bad = (Vec)o; Console.WriteLine(bad.X); } catch (NullReferenceException) { Console.WriteLine("null unboxed"); }
        Suit s = Suit.Hearts; h.S = s + 1; Suit[] hand = new Suit[] { Suit.Spades, Suit.Clubs, s };
        int sum = 0; foreach (Suit card in hand) sum += Score(card);
        Console.WriteLine(Score(h.S) + " " + sum + " " + (byte)h.S + " " + (h.S > s) + " " + Score((Suit)9) + " " + (long)Big.Huge + " " + (int)(Suit.Hearts | Suit.Spades));
        List<Vec> vs = new List<Vec>(); vs.Add(new Vec(5, 6)); vs.Add(f); Vec got = vs[0]; got.X = 1000;
        Console.WriteLine(vs.Count + " " + vs[0].X + " " + vs[1].L + " " + got.X);
        Thing t1 = new Thing(1), t2 = new Thing(2);
        List<Thing> things = new List<Thing> { t1, t2, null };
        Console.WriteLine(things.IndexOf(t2) + " " + things.Contains(new Thing(1)) + " " + things.Contains(null) + " " + things.Remove(t1) + " " + things.Count + " " + things[0].Id);
        List<string> texts = new List<string> { "b", null, "a" };
        Console.WriteLine(texts.IndexOf("a") + " " + texts.IndexOf(null) + " " + texts.Contains("c") + " " + texts.Remove("b") + " " + texts.Count);
        List<long> longs = new List<long> { 5000000000, -5000000000, 7 }; longs.Sort();
        Console.WriteLine(longs[0] + " " + longs[2] + " " + longs.IndexOf(7) + " " + longs.Contains(5000000000));
        List<char> letters = new List<char> { 'q', 'A', 'z' }; letters.Sort(); letters.Insert(0, '!');
        foreach (char ch in letters) Console.Write(ch); Console.WriteLine();
        Dictionary<char, int> freq = new Dictionary<char, int>();
        foreach (char ch in "mississippi") { int n; freq.TryGetValue(ch, out n); freq[ch] = n + 1; }
        foreach (KeyValuePair<char, int> kv in freq) Console.Write(kv.Key + "" + kv.Value + " ");
        int missing; Console.WriteLine(freq.TryGetValue('x', out missing) + " " + missing + " " + freq.Count);
        Dictionary<int, List<int>> groups = new Dictionary<int, List<int>>();
        for (int i = 0; i < 10; i++) { List<int> g; if (!groups.TryGetValue(i % 3, out g)) { g = new List<int>(); groups.Add(i % 3, g); } g.Add(i); }
        foreach (KeyValuePair<int, List<int>> kv in groups) { Console.Write(kv.Key + ":"); foreach (int v in kv.Value) Console.Write(v); Console.Write(" "); }
        Console.WriteLine();
        Dictionary<string, string> d = new Dictionary<string, string>();
        d["a"] = "1"; d["b"] = "2"; d["c"] = "3";
        foreach (KeyValuePair<string, string> kv in d) { d[kv.Key] = kv.Value + "!"; if (kv.Key == "a") d.Remove("b"); }
        foreach (KeyValuePair<string, string> kv in d) Console.Write(kv.Key + kv.Value + " ");
        Console.WriteLine(d.Count);
        try { foreach (KeyValuePair<string, string> kv in d) d["new"] = "x"; } catch (InvalidOperationException e) { Console.WriteLine(e.Message); }
        try { foreach (KeyValuePair<string, string> kv in d) d.Clear(); Console.WriteLine("cleared " + d.Count); } catch (InvalidOperationException) { Console.WriteLine("clear ends a foreach"); }
        d["z"] = "26"; d["y"] = "25"; d.Remove("z"); d["x"] = "24";
        foreach (KeyValuePair<string, string> kv in d) Console.Write(kv.Key + kv.Value + " ");
        Console.WriteLine();
        try { d[null] = "n"; } catch (ArgumentNullException e) { Console.WriteLine(e.Message); }
        try { d.Add(null, "n"); } catch (ArgumentNullException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(d.ContainsKey(null)); } catch (ArgumentNullException e) { Console.WriteLine(e.Message); }
        Dictionary<bool, long> flags = new Dictionary<bool, long>(4); flags[true] = 5000000000; flags.Add(false, -1);
        try { flags.Add(true, 0); } catch (ArgumentException e) { Console.WriteLine(e.Message + " " + flags[true] + flags[false]); }
        Dictionary<long, int> wide = new Dictionary<long, int>(); wide[5000000000] = 1; wide[5] = 2;
        try { Console.WriteLine(wide[5000000001]); } catch (KeyNotFoundException e) { Console.WriteLine(e.Message + " " + wide[5000000000]); }
        List<int> li = new List<int>(8) { 1, 2, 3 };
        string[] probes = { "set", "sort", "reverse", "clear", "removeat", "insert", "remove-miss", "remove-hit", "read" };
        foreach (string probe in probes)
        {
            li.Clear(); li.Add(1); li.Add(2); li.Add(3);
            try
            {
                foreach (int v in li)
                {
                    if (probe == "set") li[0] = 1;
                    if (probe == "sort") li.Sort();
                    if (probe == "reverse") li.Reverse();
                    if (probe == "clear") li.Clear();
                    if (probe == "removeat") li.RemoveAt(0);
                    if (probe == "insert") li.Insert(0, 9);
                    if (probe == "remove-miss") li.Remove(44);
                    if (probe == "remove-hit") li.Remove(3);
                    if (probe == "read") { int r = li[0] + li.IndexOf(2) + li.Count; li.Contains(r); li.ToArray(); }
                }
                Console.Write(probe + ":ok ");
            }
            catch (InvalidOperationException) { Console.Write(probe + ":ended "); }
        }
        Console.WriteLine();
        List<int> one = new List<int> { 4 }; one.Sort(); one.Reverse();
        List<int>.Enumerator en = one.GetEnumerator();
        Console.WriteLine(en.Current + " " + en.MoveNext() + " " + en.Current + " " + en.MoveNext() + " " + en.Current + " " + en.MoveNext());
        Console.WriteLine(string.Format("{0}{1}{2}{3}{0}", 1, "two", '3', 4L) + string.Format("[{0}]", (object)null) + string.Format("{{{0}}}", true) + string.Format("plain"));
        Console.WriteLine($"{p.X}/{q.L} {s == Suit.Hearts} {vs.Count}{texts[0]}{things[0].Id} {(byte)200} {(short)-7} {4000000000u}");
        try { Console.WriteLine(string.Format(null, 1)); } catch (ArgumentNullException e) { Console.WriteLine(e.Message); }
        try { li.Insert(-1, 0); } catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); }
        try { li[3] = 0; } catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); }
        try { li.RemoveAt(3); } catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); }
        try { List<int> none = null; none.Add(1); } catch (NullReferenceException) { Console.WriteLine("null list"); }
    }
}
