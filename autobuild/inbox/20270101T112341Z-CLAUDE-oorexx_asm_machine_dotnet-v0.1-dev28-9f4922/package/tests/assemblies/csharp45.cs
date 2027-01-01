using System;
using System.Collections;
using System.Collections.Generic;
interface ISource<out T> { T Get(); } interface ISink<in T> { string Put(T v); } interface IBoth<A, B> { string M(A a); string M(B b); }
class Fruit { public override string ToString() { return "fruit"; } } class Pear : Fruit { public override string ToString() { return "pear"; } }
class PearSource : ISource<Pear> { public Pear Get() { return new Pear(); } } class FruitSink : ISink<Fruit> { public string Put(Fruit f) { return "put " + f; } }
class Exp : ISource<Pear>, ISource<int> { Pear ISource<Pear>.Get() { return new Pear(); } int ISource<int>.Get() { return 4; } }
class Two : IBoth<int, string> { public string M(int a) { return "i" + a; } public string M(string b) { return "s" + b; } }
class Oops<T> : Exception { public T Info; public Oops(T i) : base("oops " + i) { Info = i; } }
class Key : IEquatable<Key> { public int A; public static int Asked; public bool Equals(Key o) { Asked++; return o != null && A == o.A; } public override bool Equals(object o) { return Equals(o as Key); } public override int GetHashCode() { return A % 3; } }
struct SKey { public int A; public string B; public SKey(int a, string b) { A = a; B = b; } public override bool Equals(object o) { return o is SKey && ((SKey)o).A == A; } public override int GetHashCode() { return A; } }
class Ver : IComparable<Ver>, IComparable { public int N; public int CompareTo(Ver o) { return o == null ? 1 : N - o.N; } public int CompareTo(object o) { return CompareTo((Ver)o); } }
class Outer<T> { public class Inner<U> { public T A; public U B; public string Show<V>(V v) { return typeof(T).Name + typeof(U).Name + typeof(V).Name + A + B + v; } public Inner<T> Same() { return new Inner<T> { A = A, B = A }; } } public enum E { One, Two } public static E Second() { return E.Two; } }
abstract class Shape<T> { public abstract string Name<U>(U u, T t); public virtual T Id(T t) { return t; } } class Sq : Shape<int> { public override string Name<U>(U u, int t) { return "sq" + u + t; } public override int Id(int t) { return t + 1; } }
class Cache<T> where T : class, new() { static T one; static readonly object l = new object(); public static T One { get { lock (l) { if (one == null) one = new T(); return one; } } } }
class Link<T> : IEnumerable<T> { T[] a = new T[2]; int n; public T this[int i] { get { return a[i]; } set { a[i] = value; } } public void Add(T v) { if (n == a.Length) { var b = new T[n * 2]; Array.Copy(a, b, n); a = b; } a[n++] = v; } public ref T At(int i) { return ref a[i]; } public IEnumerator<T> GetEnumerator() { for (int i = 0; i < n; i++) yield return a[i]; } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); } }
static class Ext { public static string Dash<T>(this T v) { return "-" + v + "-"; } public static T2 Pipe<T1, T2>(this T1 v, Func<T1, T2> f) { return f(v); } public static bool Has<T>(this object o) { return o is T; } public static T As<T>(this object o) where T : class { return o as T; } }
class P {
    static void T(string w, Func<object> f) { try { object o = f(); Console.WriteLine(w + " " + (o ?? "null")); } catch (Exception e) { Console.WriteLine(w + " " + e.GetType().Name + " " + e.Message); } }
    static string Name<X>() { return typeof(X).ToString(); } static X Cast<X>(object o) { return (X)o; } static int Len<X>(X[] a) { return a.Length; }
    static bool IsDefault<X>(X v) { return EqualityComparer<X>.Default.Equals(v, default(X)); } static int Hash<X>(X v) { return v.GetHashCode(); } static int Hash2<X>(X v) { return EqualityComparer<X>.Default.GetHashCode(v); }
    static int Cmp<X>(X a, X b) { return Comparer<X>.Default.Compare(a, b); }
    static void Sort<X>(IList<X> l) where X : IComparable<X> { for (int i = 0; i < l.Count; i++) for (int j = i + 1; j < l.Count; j++) if (l[j].CompareTo(l[i]) < 0) { X t = l[i]; l[i] = l[j]; l[j] = t; } }
    static string Is(object o) { return "" + (o is IEnumerable) + (o is IEnumerable<int>) + (o is IEnumerable<object>) + (o is ICollection) + (o is IList) + (o is IComparable) + (o is IDisposable) + (o is IFormattable) + (o is IDictionary) + (o is IList<int>) + (o is IReadOnlyList<string>) + (o is IComparable<int>) + (o is ICloneable); }
    static void Main() {
        T("out", () => { ISource<Fruit> s = new PearSource(); return s.Get() + " " + (s is ISource<object>) + ((object)s is ISource<string>); }); T("in", () => { ISink<Pear> s = new FruitSink(); return s.Put(new Pear()); });
        T("explicit", () => { var e = new Exp(); return ((ISource<Pear>)e).Get() + "" + ((ISource<int>)e).Get() + ((ISource<object>)e).Get(); }); T("both", () => { IBoth<int, string> b = new Two(); return b.M(1) + b.M("x"); });
        T("throw", () => { throw new Oops<int>(5); }); T("catch", () => { try { throw new Oops<string>("s"); } catch (Oops<int> a) { return a.Info; } catch (Oops<string> b) { return b.Info + b.Message; } });
        T("nested", () => { var i = new Outer<int>.Inner<string> { A = 1, B = "b" }; return i.Show(2.5) + " " + i.Same().Show('c') + " " + i.GetType() + " " + Outer<string>.Second() + " " + Outer<string>.Second().GetType(); });
        T("shape", () => { Shape<int> s = new Sq(); return s.Name("u", 2) + s.Name(3, 4) + s.Id(6); }); T("cache", () => (Cache<Fruit>.One == Cache<Fruit>.One) + "" + Cache<Pear>.One + Cache<Fruit>.One);
        T("link", () => { var l = new Link<string> { "a", "b", "c" }; l.At(1) = "B"; l[2] += "!"; string s = ""; foreach (var x in l) s += x; var m = new Link<int> { 1, 2, 3 }; m.At(0) += 10; m[1]++; foreach (var x in m) s += x; return s; });
        T("ext", () => 5.Dash() + "x".Dash() + 5.Pipe(x => x * 2).Pipe(x => "p" + x) + ((object)5).Has<int>() + ((object)5).Has<string>() + "s".Has<IComparable>() + (((object)"q").As<string>()) + (((object)5).As<string>() == null));
        T("name", () => Name<int>() + Name<string[]>() + Name<Dictionary<string, List<int>>>() + Name<Outer<int>.Inner<Fruit>>() + Name<Outer<int>.E>() + Name<DayOfWeek>() + Name<ISource<object>>()); T("cast", () => Cast<int>(5) + Cast<string>("s") + Cast<DayOfWeek>(DayOfWeek.Friday) + Len(Cast<int[]>(new int[3]))); T("bad", () => Cast<int>("s")); T("bad2", () => Cast<Fruit>(null) == null); T("bad3", () => Cast<int>(null)); T("bad4", () => Cast<Pear>(new Fruit()));
        T("default", () => IsDefault(0) + "" + IsDefault("") + IsDefault<string>(null) + IsDefault(new SKey()) + IsDefault(DayOfWeek.Sunday) + IsDefault(0.0) + IsDefault('a')); T("hash", () => Hash(5) + Hash(true) + Hash('a') + Hash(new Key { A = 5 }) + " " + Hash2(new SKey(4, "")) + Hash2(7) + Hash2<string>(null) + Hash(-3));
        T("cmp", () => Cmp(1, 2) + " " + Cmp("b", "a") + " " + Cmp(new Ver { N = 5 }, new Ver { N = 2 }) + " " + Cmp<Ver>(null, new Ver()) + " " + Cmp<Ver>(new Ver(), null) + " " + Cmp(DayOfWeek.Monday, DayOfWeek.Friday) + " " + Cmp<string>(null, null) + " " + Cmp(1.5m, 1.50m)); T("cmp2", () => Cmp(new Fruit(), new Pear()));
        T("sort", () => { var l = new List<int> { 3, 1, 2 }; Sort(l); var a = new[] { "c", "a", "b" }; Sort(a); return string.Join(",", l) + string.Join(",", a); });
        T("is", () => Is(new List<int>()) + "\n" + Is(new List<string>()) + "\n" + Is(new int[1]) + "\n" + Is(new string[1]) + "\n" + Is("s") + "\n" + Is(5) + "\n" + Is(true) + "\n" + Is(1.5m) + "\n" + Is(DateTime.MinValue) + "\n" + Is(new Dictionary<int, int>()) + "\n" + Is(DayOfWeek.Monday) + "\n" + Is(new Link<int>()) + "\n" + Is(new object()) + "\n" + Is(new Exception()));
        T("func", () => { Func<Pear> p = () => new Pear(); Func<Fruit> f = p; Action<Fruit> a = x => Console.WriteLine("act " + x); Action<Pear> b = a; b(new Pear()); return f() + "" + (f is Func<object>); });
        T("array", () => { var a = new List<string>[2]; a[0] = new List<string> { "z" }; object[] o = new Fruit[] { new Pear() }; var j = new int[2][]; j[1] = new[] { 4 }; return a[0][0] + (a[1] == null) + o[0] + j[1][0] + Len(j); });
    }
}
