// csharp23: delegates where the calls cross each other: events, recursion, exceptions, structs, interfaces (dev15)
using System;
using System.Collections.Generic;
delegate int Num(int n);
delegate void Act(int n);
delegate T Make<T>(T x);
interface IShape { string Show(int k); }
class Circle : IShape { public string Show(int k) { return "circle " + k; } }
struct Pt { public int x; public int Plus(int d) { return x + d; } }
class Bell {
  public event Act Ring;
  public event Action<string> Said;
  public static event Action Every;
  public void Fire(int n) { if (Ring != null) Ring(n); else Console.WriteLine("nobody"); Said?.Invoke("said " + n); Every?.Invoke(); }
}
class Early { static Early() { Console.WriteLine("Early ready"); } public static int Twice(int n) { return n * 2; } }
class Program {
  static void One(int n) { Console.WriteLine("one " + n); }
  static void Two(int n) { Console.WriteLine("two " + n); }
  static void Bad(int n) { throw new InvalidOperationException("bad " + n); }
  static int Ten(int n) { Console.WriteLine("ten"); return n + 10; }
  static int Hundred(int n) { Console.WriteLine("hundred"); return n + 100; }
  static Act chain;
  static void Again(int n) { Console.WriteLine("again " + n); if (n > 0) chain(n - 1); }
  static int Fact(int n, Func<int,int> self) { return n < 2 ? 1 : n * self(n - 1); }
  static void Main() {
    var b = new Bell();
    b.Fire(1);
    b.Ring += One; b.Ring += Two; b.Said += Console.WriteLine; Bell.Every += () => Console.WriteLine("every");
    b.Fire(2);
    b.Ring -= One; b.Fire(3);
    b.Ring -= One; b.Ring -= Two; b.Fire(4);
    chain = Again; chain += Two; chain(2);
    Act risky = One; risky += Bad; risky += Two;
    for (int i = 0; i < 3; i++) {
      try { risky(i); } catch (InvalidOperationException e) { Console.WriteLine("caught " + e.Message); }
    }
    Act safe = One; safe += Two;
    for (int i = 0; i < 2; i++) safe(i);
    Act guarded = n => { try { risky(n); } catch (InvalidOperationException) { Console.WriteLine("inner"); } finally { Console.WriteLine("finally"); } };
    guarded += Two; guarded += guarded; guarded(5);
    Num v = Ten; v += Hundred; Console.WriteLine("value " + v(1));
    Num w = v; w += v; Console.WriteLine("value " + w(2));
    Num x = w - v; Console.WriteLine("value " + x(3) + " " + (x == v));
    Num y = w - (Num)Ten; Console.WriteLine("value " + y(4));
    Console.WriteLine("none " + ((v - v) == null) + " " + ((Num)null + null == null) + " " + (v - null == v) + " " + (null + v == v));
    Func<int,int> early = Early.Twice; Console.WriteLine("made"); Console.WriteLine("early " + early(21));
    var p = new Pt { x = 40 };
    Func<int,int> plus = p.Plus; p.x = 1000; Console.WriteLine("struct " + plus(2));
    IShape s = new Circle(); Func<int,string> show = s.Show; Console.WriteLine(show(8));
    Func<int,int> fact = null; fact = n => Fact(n, fact); Console.WriteLine("fact " + fact(6));
    var byName = new Dictionary<string, Func<int,int,int>>();
    byName["add"] = (m, n) => m + n; byName["sub"] = (m, n) => m - n;
    foreach (var k in byName) Console.WriteLine(k.Key + " " + k.Value(9, 4));
    Func<string,int> parse = int.Parse; Console.WriteLine("parse " + parse("77"));
    Action<string> print = Console.WriteLine; print += print; print("twice");
    Func<int,int,int> max = Math.Max; Console.WriteLine("max " + max(3, 9));
    Act a1 = One, a2 = new Act(One), a3 = new Act(a1);
    Console.WriteLine("eq " + (a1 == a2) + " " + (a1 == a3) + " " + a1.Equals(a2) + " " + object.Equals(a1, a2) + " " + ((object)a1 == (object)a2));
    a3(6);
    var l = new List<Act> { a1 };
    Console.WriteLine("list " + l.Contains(a2) + " " + l.IndexOf(a2) + " " + l.Contains(a3) + " " + a1.Equals((object)a2));
    Make<int> mk = Ten; Console.WriteLine("make " + mk(5));
    Func<int> g = () => 1; Console.WriteLine("" + g.GetType().Name);
    object o = a1; Console.WriteLine("is " + (o is Act) + " " + (o is Num) + " " + (o as Delegate != null));
  }
}
