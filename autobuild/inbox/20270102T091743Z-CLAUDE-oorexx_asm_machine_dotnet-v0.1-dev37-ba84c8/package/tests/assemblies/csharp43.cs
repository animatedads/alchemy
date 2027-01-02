using System;
using System.Collections.Generic;
enum Colour { Red, Green = 5, Blue }
struct Pt : IEquatable<Pt> { public int X, Y; public Pt(int x, int y) { X = x; Y = y; } public bool Equals(Pt o) { return X == o.X && Y == o.Y; } public override string ToString() { return "(" + X + "," + Y + ")"; } }
class Animal { public string Name; public virtual string Says() { return Name + "?"; } public override string ToString() { return "A:" + Name; } }
class Dog : Animal { public override string Says() { return Name + " woof"; } }
class Node<T> { public T Value; public Node<T> Next; public static int Made; public Node(T v, Node<T> n) { Value = v; Next = n; Made++; } }
class Stack2<T> {
    Node<T> top; int count; static readonly string Tag; static Stack2() { Tag = "tag" + typeof(T).Name; }
    public void Push(T v) { top = new Node<T>(v, top); count++; }
    public T Pop() { if (top == null) throw new InvalidOperationException("empty " + typeof(T)); T v = top.Value; top = top.Next; count--; return v; }
    public bool TryPeek(out T v) { if (top == null) { v = default(T); return false; } v = top.Value; return true; }
    public int Count { get { return count; } } public string Label { get { return Tag; } }
    public T[] ToArray() { var a = new T[count]; int i = 0; for (var n = top; n != null; n = n.Next) a[i++] = n.Value; return a; }
    public Stack2<U> Map<U>(Func<T, U> f) { var r = new Stack2<U>(); foreach (T v in ToArray()) r.Push(f(v)); return r; }
    public class Cursor { public T At; public override string ToString() { return "at " + At; } }
    public Cursor First() { return new Cursor { At = top.Value }; }
}
interface IShape<T> { T Area(); string Name { get; } }
class Square : IShape<int> { public int S; public int Area() { return S * S; } public string Name { get { return "square"; } } }
class Circle : IShape<double> { public double Area() { return 1.5; } public string Name { get { return "circle"; } } }
abstract class Repo<K, V> { protected Dictionary<K, V> d = new Dictionary<K, V>(); public abstract K KeyOf(V v); public void Add(V v) { d[KeyOf(v)] = v; } public V Get(K k) { V v; return d.TryGetValue(k, out v) ? v : default(V); } public int Count { get { return d.Count; } } }
class Dogs : Repo<string, Dog> { public override string KeyOf(Dog v) { return v.Name; } }
struct Pair<A, B> { public A First; public B Second; public Pair(A a, B b) { First = a; Second = b; } public Pair<B, A> Swap() { return new Pair<B, A>(Second, First); } public override string ToString() { return "<" + First + "|" + Second + ">"; } }
class Base { public virtual string Show<T>(T v) { return "base " + v; } } class Derived : Base { public override string Show<T>(T v) { return "derived " + typeof(T).Name + " " + v; } }
delegate R Turn<T, R>(T v);
class P {
    static int n; static void T(string w, Func<object> f) { try { object o = f(); Console.WriteLine(w + " " + (o ?? "null")); } catch (Exception e) { Console.WriteLine(w + " " + e.GetType().Name + " " + e.Message); } }
    static X Id<X>(X v) { n++; return v; }
    static X Max<X>(X a, X b) where X : IComparable<X> { return a.CompareTo(b) >= 0 ? a : b; }
    static bool Same<X>(X a, X b) where X : IEquatable<X> { return a.Equals(b); }
    static bool Eq<X>(X a, X b) { return EqualityComparer<X>.Default.Equals(a, b); }
    static void Swap<X>(ref X a, ref X b) { X t = a; a = b; b = t; }
    static X Make<X>() where X : new() { return new X(); }
    static string Kind<X>(X v) { if (v is int) return "int"; if (v is string) return "string"; return v == null ? "null" : typeof(X).Name; }
    static string Call<X>(X v) where X : Animal { return v.Says(); }
    static int Fact<X>(int k) { return k <= 1 ? 1 : k * Fact<X>(k - 1); }
    static Func<X, X> Twice<X>(Func<X, X> f) { return x => f(f(x)); }
    static X Sum<X>(X[] a, X zero, Func<X, X, X> add) { X s = zero; foreach (X v in a) s = add(s, v); return s; }
    static string Join<X>(params X[] a) { string s = ""; for (int i = 0; i < a.Length; i++) s += (i > 0 ? "," : "") + a[i]; return s; }
    static void Main() {
        T("id", () => Id(5) + Id("x") + Id(2.5) + Id('c') + Id(true) + Id(Colour.Green) + Id(new Pt(1, 2)) + Id(7L) + Id(1.25m) + " " + n);
        T("max", () => Max(3, 9) + " " + Max("pear", "apple") + " " + Max(2.5, -1.0) + " " + Max('a', 'b') + " " + Max(5L, 4L) + " " + Max(1.5m, 1.25m) + " " + Max(true, false) + " " + Max(new DateTime(2026, 1, 1), new DateTime(2025, 1, 1)).Year);
        T("same", () => Same(3, 3) + " " + Same("a", "b") + " " + Same(new Pt(1, 2), new Pt(1, 2)) + " " + Same(2.5, 2.5));
        T("eq", () => Eq(3, 3) + " " + Eq("a", "a") + " " + Eq<string>(null, "b") + " " + Eq(new Pt(1, 2), new Pt(1, 3)) + " " + Eq(Colour.Red, Colour.Red) + " " + Eq<object>(1, 1) + " " + Eq(new Dog(), new Dog()));
        T("swap", () => { int a = 1, b = 2; Swap(ref a, ref b); string c = "x", d = "y"; Swap(ref c, ref d); var e = new Pt(1, 1); var f = new Pt(2, 2); Swap(ref e, ref f); return a + "" + b + c + d + e + f; });
        T("make", () => Make<Dog>().Says() + Make<Pt>() + Make<int>() + Make<Stack2<int>>().Count);
        T("kind", () => Kind(1) + Kind("s") + Kind(2.5) + Kind<string>(null) + Kind(Colour.Blue) + Kind(new Dog()));
        T("call", () => Call(new Dog { Name = "rex" }) + " " + Call<Animal>(new Dog { Name = "max" }) + " " + Call(new Animal { Name = "it" })); T("fact", () => Fact<string>(6) + Fact<int>(3));
        T("twice", () => Twice<int>(x => x * 3)(2) + Twice<string>(s => s + "!")("hi")); T("sum", () => Sum(new[] { 1, 2, 3 }, 0, (a, b) => a + b) + " " + Sum(new[] { "a", "b" }, "", (a, b) => a + b) + " " + Sum(new[] { 1.5, 2 }, 0.0, (a, b) => a + b));
        T("join", () => Join(1, 2, 3) + " " + Join("a", null, "c") + " " + Join(Colour.Red, Colour.Blue, (Colour)9) + " " + Join(new Pt(1, 2), new Pt(3, 4)) + " " + Join<object>(1, "z", 2.5) + " " + Join('a', 'b') + Join<int>());
        var s1 = new Stack2<int>(); var s2 = new Stack2<string>(); var s3 = new Stack2<Pt>(); var s4 = new Stack2<Colour>();
        T("stack", () => { s1.Push(1); s1.Push(2); s2.Push("a"); s3.Push(new Pt(5, 6)); s4.Push(Colour.Green); return s1.Count + " " + s1.Pop() + s1.Pop() + s2.Pop() + s3.Pop() + s4.Pop(); }); T("empty", () => s1.Pop()); T("empty 2", () => s2.Pop()); T("empty 3", () => s3.Pop());
        T("peek", () => { int a; string b; Pt c; bool x = s1.TryPeek(out a), y = s2.TryPeek(out b), z = s3.TryPeek(out c); return x + " " + a + (b == null) + c + y + z; });
        T("statics", () => s1.Label + s2.Label + s3.Label + s4.Label + " " + Node<int>.Made + Node<string>.Made + Node<Pt>.Made + Node<Colour>.Made + Node<double>.Made);
        T("map", () => { s1.Push(3); s1.Push(4); var m = s1.Map(v => "n" + v); var k = m.Map(v => v.Length); return Join(m.ToArray()) + " " + Join(k.ToArray()) + " " + m.First() + " " + s1.First(); });
        IShape<int> sq = new Square { S = 4 }; IShape<double> ci = new Circle(); T("shapes", () => sq.Area() + sq.Name + ci.Area() + ci.Name);
        T("repo", () => { var r = new Dogs(); r.Add(new Dog { Name = "rex" }); r.Add(new Dog { Name = "bo" }); return r.Count + r.Get("rex").Says() + (r.Get("no") == null) + r.KeyOf(r.Get("bo")); });
        T("pair", () => { var p = new Pair<int, string>(1, "one"); var q = p.Swap(); var w = new Pair<Pair<int, int>, Colour>(new Pair<int, int>(1, 2), Colour.Blue); return p + "" + q + w + w.First.Second + new Pair<string, int>().First + new Pair<string, int>().Second; });
        T("virtual", () => { Base b = new Derived(); return b.Show(1) + ", " + b.Show("s") + ", " + new Base().Show(2.5) + ", " + b.Show(new Pt(1, 1)); });
        T("delegate", () => { Turn<int, string> t = v => "v" + v; Turn<string, int> u = v => v.Length; return t(4) + u("four"); });
        T("types", () => typeof(Stack2<int>).Name + " " + (typeof(Stack2<int>) == s1.GetType()) + " " + (typeof(Stack2<int>) == typeof(Stack2<string>)) + " " + s1 + " " + new Pair<int, Dog>().GetType().Name);
        T("list", () => { var l = new List<Pair<string, int>>(); l.Add(new Pair<string, int>("a", 1)); l.Add(new Pair<string, int>("b", 2)); int k = 0; foreach (var p in l) k += p.Second; var d = new Dictionary<string, Stack2<int>>(); d["x"] = s1; return k + l[1].First + d["x"].Count; });
        T("cast", () => { object o = s1; return (o is Stack2<int>) + " " + (o is Stack2<string>) + " " + (o as Stack2<string> == null) + " " + ((Stack2<int>)o).Count; }); T("bad cast", () => { object o = s1; return ((Stack2<string>)o).Count; }); T("unbox", () => { object o = new Pair<int, int>(3, 4); return ((Pair<int, int>)o).Second; });
        T("compare", () => Comparer<int>.Default.Compare(1, 2) + " " + 5.CompareTo(3) + " " + "a".CompareTo("b") + " " + 2.5.CompareTo(2.5) + " " + 'c'.CompareTo('a') + " " + 1m.CompareTo(2m) + " " + EqualityComparer<int>.Default.GetHashCode(7));
    }
}
