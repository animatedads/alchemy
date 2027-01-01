using System;
using System.Collections;
using System.Collections.Generic;
interface ITalk { string Say(); } interface IWrite { string Say(); }
class Both : ITalk, IWrite { string ITalk.Say() { return "talk"; } string IWrite.Say() { return "write"; } public string Say() { return "own"; } }
class More : Both, ITalk { string ITalk.Say() { return "more"; } }
class Range : IEnumerable<int> { int a, b; public Range(int x, int y) { a = x; b = y; } public IEnumerator<int> GetEnumerator() { for (int i = a; i <= b; i++) yield return i; } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); } }
class Tree<T> where T : IComparable<T> { T v; Tree<T> l, r; public Tree(T x) { v = x; } public void Add(T x) { if (x.CompareTo(v) < 0) { if (l == null) l = new Tree<T>(x); else l.Add(x); } else { if (r == null) r = new Tree<T>(x); else r.Add(x); } } public IEnumerable<T> Walk() { if (l != null) foreach (T x in l.Walk()) yield return x; yield return v; if (r != null) foreach (T x in r.Walk()) yield return x; } }
class Hand : IEnumerator<string> { int i = -1; public string Current { get { return "h" + i; } } object IEnumerator.Current { get { return Current; } } public bool MoveNext() { return ++i < 2; } public void Reset() { i = -1; } public void Dispose() { Console.WriteLine("hand disposed"); } }
class Hands : IEnumerable<string> { public IEnumerator<string> GetEnumerator() { return new Hand(); } IEnumerator IEnumerable.GetEnumerator() { return new Hand(); } }
class Person : IComparable<Person> { public string N; public int A; public int CompareTo(Person o) { return A.CompareTo(o.A); } public override string ToString() { return N + A; } }
class Res : IDisposable { string n; public Res(string s) { n = s; } void IDisposable.Dispose() { Console.WriteLine("disposed " + n); } }
class P {
    static IEnumerable<int> Evens(int n) { try { for (int i = 0; i < n; i += 2) { if (i == 6) yield break; yield return i; } } finally { Console.WriteLine("evens done"); } }
    static IEnumerable<string> Words() { yield return "one"; using (new Res("w")) { yield return "two"; } yield return "three"; }
    static IEnumerable<U> Map<T, U>(IEnumerable<T> s, Func<T, U> f) { foreach (T x in s) yield return f(x); }
    static IEnumerable<T> Where<T>(IEnumerable<T> s, Func<T, bool> f) { foreach (T x in s) if (f(x)) yield return x; }
    static IEnumerable<T> Take<T>(IEnumerable<T> s, int n) { if (n > 0) foreach (T x in s) { yield return x; if (--n == 0) yield break; } }
    static string Show<T>(IEnumerable<T> s) { string r = ""; foreach (T x in s) r += x + ";"; return r; }
    static string Old(IEnumerable s) { string r = ""; foreach (object x in s) r += x + "/"; return r; }
    static int Count<T>(ICollection<T> c) { return c.Count; }
    static T Best<T>(IEnumerable<T> s) where T : IComparable<T> { bool any = false; T b = default(T); foreach (T x in s) if (!any || x.CompareTo(b) > 0) { b = x; any = true; } return b; }
    static IEnumerable<int> Nat() { int i = 0; while (true) yield return i++; }
    static void Main() {
        var b = new Both(); Console.WriteLine(((ITalk)b).Say() + ((IWrite)b).Say() + b.Say()); b = new More(); Console.WriteLine(((ITalk)b).Say() + ((IWrite)b).Say() + b.Say());
        Console.WriteLine(Show(new Range(1, 5)) + Old(new Range(2, 3))); Console.WriteLine(Show(Evens(20))); Console.WriteLine(Show(Evens(3)));
        foreach (int i in Evens(10)) { Console.WriteLine("in " + i); if (i == 2) break; }
        Console.WriteLine(Show(Words())); foreach (string s in Words()) if (s == "two") break;
        var t = new Tree<int>(5); foreach (int x in new[] { 3, 8, 1, 4, 9, 7 }) t.Add(x); Console.WriteLine(Show(t.Walk())); var u = new Tree<string>("m"); u.Add("z"); u.Add("a"); Console.WriteLine(Show(u.Walk()));
        Console.WriteLine(Show(new Hands())); Console.WriteLine(Old(new Hands()));
        Console.WriteLine(Show(Map(Where(new Range(1, 9), x => x % 2 == 1), x => "n" + x * x))); Console.WriteLine(Show(Take(Map(Nat(), x => x * 10), 4)));
        Console.WriteLine(Show(new List<int> { 4, 5 }) + Show(new[] { "p", "q" }) + Old(new List<string> { "r" }) + Old(new[] { 1.5 }) + Count(new List<int> { 1, 2, 3 }) + Count(new[] { "x" }));
        Console.WriteLine(Best(new List<Person> { new Person { N = "ann", A = 30 }, new Person { N = "bob", A = 41 }, new Person { N = "cy", A = 7 } }) + " " + Best(new[] { 3, 9, 2 }) + " " + Best(Words()));
        var e = Evens(4).GetEnumerator(); Console.WriteLine(e.Current + " " + e.MoveNext() + e.Current + e.MoveNext() + e.Current + e.MoveNext() + e.Current); e.Dispose();
        IEnumerable<int> once = Evens(4); Console.WriteLine(Show(once) + Show(once)); var d = new Dictionary<string, int> { { "a", 1 }, { "b", 2 } }; foreach (var k in Map(d, p => p.Key + p.Value)) Console.Write(k + " "); Console.WriteLine();
        var it = Nat().GetEnumerator(); it.MoveNext(); try { it.Reset(); } catch (NotSupportedException x) { Console.WriteLine(x.Message); }
        IList<int> il = new List<int> { 7, 8 }; il.Add(9); Console.WriteLine(il[2] + " " + il.Count + " " + il.Contains(8) + " " + il.IndexOf(9)); IDictionary<string, int> id = d; Console.WriteLine(id["b"] + " " + id.ContainsKey("z") + id.Count);
        IEnumerable<string> lazy = Words(); Console.WriteLine("not started"); using (var x = lazy.GetEnumerator()) { x.MoveNext(); x.MoveNext(); Console.WriteLine("at " + x.Current); }
        foreach (char c in (IEnumerable<char>)"hey") Console.Write(c + "."); Console.WriteLine();
    }
}
