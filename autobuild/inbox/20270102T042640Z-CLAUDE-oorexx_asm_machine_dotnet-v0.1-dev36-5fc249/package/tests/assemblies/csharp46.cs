using System;
using System.Collections.Generic;
interface IA { string N<T>(T v); } class A : IA { string IA.N<T>(T v) { return "A" + v; } } class G<T> : IA { public virtual string N<U>(U v) { return typeof(T).Name + typeof(U).Name; } } class G2 : G<int> { public override string N<U>(U v) { return "G2" + base.N(v); } }
interface IVisitor<R> { R Num(int n); R Add(Node a, Node b); } abstract class Node { public abstract R Accept<R>(IVisitor<R> v); }
class Num : Node { public int V; public override R Accept<R>(IVisitor<R> v) { return v.Num(V); } } class Add : Node { public Node L, Rt; public override R Accept<R>(IVisitor<R> v) { return v.Add(L, Rt); } }
class Eval : IVisitor<int> { public int Num(int n) { return n; } public int Add(Node a, Node b) { return a.Accept(this) + b.Accept(this); } } class Show : IVisitor<string> { public string Num(int n) { return "" + n; } public string Add(Node a, Node b) { return "(" + a.Accept(this) + "+" + b.Accept(this) + ")"; } }
class Chain<T> { public static int Count; readonly T v; public Chain(T v) { this.v = v; Count++; } public override string ToString() { return "[" + v + "]"; } }
struct Maybe<T> { bool has; T v; public static Maybe<T> None; public static Maybe<T> Of(T v) { return new Maybe<T> { has = true, v = v }; } public T Or(T d) { return has ? v : d; } public Maybe<U> Then<U>(Func<T, Maybe<U>> f) { return has ? f(v) : Maybe<U>.None; } public static implicit operator Maybe<T>(T v) { return Of(v); } }
class Bus<T> { public event Action<T> On; public void Send(T v) { if (On != null) On(v); } } delegate bool TryIt<T>(string s, out T v);
class P {
    static void H<T>(T v) { Console.Write(v.GetHashCode() + ":" + EqualityComparer<T>.Default.GetHashCode(v) + " "); }
    static bool Num1(string s, out int v) { return int.TryParse(s, out v); } static T Parse<T>(string s, TryIt<T> f, T d) { T v; return f(s, out v) ? v : d; }
    static Func<A1, Func<A2, R>> Curry<A1, A2, R>(Func<A1, A2, R> f) { return a => b => f(a, b); } static T Fold<T, U>(IEnumerable<U> s, T z, Func<T, U, T> f) { foreach (U u in s) z = f(z, u); return z; }
    static string Many<A1, B1, C1>(A1 a, B1 b, C1 c) { Func<string> f = () => a + "" + b + c; return f() + typeof(A1).Name + typeof(B1).Name + typeof(C1).Name; }
    static void Main() {
        H(5); H(-7); H(5000000000L); H(-1L); H(true); H('a'); H((short)-3); H((byte)200); H((sbyte)-5); H((ushort)60000); H(4000000000u); H(18000000000000000000ul); H(DayOfWeek.Friday); Console.WriteLine();
        IA a = new A(); IA g = new G2(); Console.WriteLine(a.N(1) + a.N("s") + g.N(2) + g.N("t") + new G<string>().N('c'));
        Node n = new Add { L = new Num { V = 1 }, Rt = new Add { L = new Num { V = 2 }, Rt = new Num { V = 3 } } }; Console.WriteLine(n.Accept(new Show()) + "=" + n.Accept(new Eval()));
        Maybe<int> m = 5; Console.WriteLine(m.Then(x => Maybe<string>.Of("v" + x)).Or("no") + m.Then(x => Maybe<string>.None).Or("no") + Maybe<int>.None.Or(9));
        var bus = new Bus<string>(); string got = ""; bus.On += s => got += s; bus.On += s => got += s.Length; bus.Send("abc"); Console.WriteLine(got + Parse("12", Num1, 0) + Parse("x", Num1, -1));
        Console.WriteLine(Curry<int, int, string>((x, y) => x + "." + y)(1)(2) + Fold(new[] { 1, 2, 3 }, "", (s, x) => s + x) + Fold(new[] { "a", "bb" }, 0, (s, x) => s + x.Length) + Many(1, 'x', 2.5) + Many("a", new object[0].Length, true));
        try { Console.WriteLine(((object)new Chain<int>(1)).Equals(null)); } finally { Console.WriteLine(Chain<int>.Count + Chain<string>.Count); }
    }
}
