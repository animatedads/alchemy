// csharp22: delegates and lambdas, measured (dev15)
using System;
delegate int Op(int a, int b);
delegate void Note(string s);
class Counter { public int n; public int Add(int a, int b) { n++; return a + b + n * 100; } }
class Base { public virtual string Name(int i) { return "base" + i; } }
class Derived : Base { public override string Name(int i) { return "derived" + i; } }
class Program {
  static int Sum(int a, int b) { return a + b; }
  static int Mul(int a, int b) { return a * b; }
  static void Say(string s) { Console.WriteLine(s); }
  static void SayA(string s) { Console.WriteLine("A " + s); }
  static void SayB(string s) { Console.WriteLine("B " + s); }
  static int Apply(Op f, int a, int b) { return f(a, b); }
  static void Run(string what, Action act) {
    try { act(); Say(what + " ran"); }
    catch (Exception e) { Say(what + " " + e.GetType().Name + ": " + e.Message); }
  }
  static void Main() {
    Func<int,int,int> f = Sum;           Say("func " + f(2, 3));
    Op o = Mul;                          Say("op " + o(4, 5) + " " + Apply(o, 6, 7) + " " + Apply(Sum, 6, 7));
    var c = new Counter();
    Op m = c.Add;                        Say("inst " + m(1, 2) + " " + m(1, 2) + " " + c.n);
    Func<int,int> sq = x => x * x;       Say("lambda " + sq(9));
    int total = 0;
    Action<int> acc = x => total += x;   acc(3); acc(4); Say("capture " + total);
    total = 100; acc(1);                 Say("capture " + total);
    Base b = new Derived();
    Func<int,string> vn = b.Name;        Say("virtual " + vn(7) + " " + new Func<int,string>(new Base().Name)(8));
    Func<string> ts = c.ToString;        Say("tostring " + ts());
    Note n = SayA; n += SayB; n += SayA; n("three");
    n -= SayA;                           n("lastA gone");
    n -= SayB;                           n("B gone");
    n -= SayA;                           Say("empty " + (n == null));
    Note z = null; z += SayA;            z("from null");
    Note none = null;                    none?.Invoke("x"); Say("skipped");
    Run("null invoke", () => none("x"));
    Op s1 = Sum, s2 = Sum, s3 = Mul;
    Say("same " + (s1 == s2) + " " + (s1 == s3) + " " + s1.Equals(s2) + " " + (s1 != s3) + " " + ReferenceEquals(s1, s2));
    Op i1 = c.Add, i2 = c.Add, i3 = new Counter().Add;
    Say("same " + (i1 == i2) + " " + (i1 == i3));
    Op both = s1; both += s3;            Say("both " + both(3, 4));
    Say("both eq " + (both == s1 + s3) + " " + (both == s3 + s1));
    Say("type " + s1.GetType().Name);
    Say("is " + (((object)s1) is Delegate) + " " + (((object)s1) is MulticastDelegate) + " " + (((object)s1) is Func<int,int,int>));
    Say("text " + s1);
    Predicate<int> even = v => v % 2 == 0;
    Comparison<int> down = (p, q) => Math.Sign(q - p);
    Say("pred " + even(4) + " " + even(5) + " comp " + down(1, 2) + " " + down(2, 1));
    var list = new System.Collections.Generic.List<Func<int>>();
    for (int i = 0; i < 3; i++) { int k = i; list.Add(() => k * 10); }
    foreach (var g in list) Say("closure " + g());
    int j = 0; var later = new System.Collections.Generic.List<Func<int>>();
    for (j = 0; j < 3; j++) later.Add(() => j);
    foreach (var g in later) Say("shared " + g());
    Func<int,Func<int,int>> add = p => q => p + q;
    Say("curried " + add(3)(4));
    Run("thrown", () => { Action t = () => throw new InvalidOperationException("inside"); t(); });
    Note chain = SayA; chain += s => throw new ArgumentException("middle"); chain += SayB;
    Run("chain", () => chain("go"));
    Func<int,int,int> dd = o.Invoke;     Say("wrap " + dd(2, 8));
    Say("invoke " + o.Invoke(9, 9));
    var objs = new Func<int,int,int>[] { Sum, Mul };
    foreach (var g in objs) Say("array " + g(5, 6));
    Delegate d1 = Delegate.Combine(s1, s3); Say("combine " + ((Op)d1)(2, 9));
    Delegate d2 = Delegate.Remove(d1, s3);  Say("remove " + ((Op)d2)(2, 9) + " " + (d2 == (Delegate)s1));
  }
}
