using System.Collections;
interface IShape { double Area { get; } string Describe() => $"{GetType().Name} {Area:F1}"; }
record struct Circle(double R) : IShape { public double Area => Math.PI * R * R; } record struct Rect(double W, double H) : IShape { public double Area => W * H; }
class Tree<T> : IEnumerable<T> where T : IComparable<T> { class Node(T v) { public T V = v; public Node? L, R; } Node? root; public int Count { get; private set; }
 public void Add(T v) { ref Node? n = ref root; while (n != null) n = ref (v.CompareTo(n.V) < 0 ? ref n.L : ref n.R); n = new Node(v); Count++; }
 public IEnumerator<T> GetEnumerator() => Walk(root).GetEnumerator(); IEnumerator IEnumerable.GetEnumerator() => GetEnumerator(); static IEnumerable<T> Walk(Node? n) { if (n == null) yield break; foreach (var x in Walk(n.L)) yield return x; yield return n.V; foreach (var x in Walk(n.R)) yield return x; } }
class Account(string owner) { decimal balance; public event EventHandler<decimal>? Changed; public void Deposit(decimal d) { ArgumentOutOfRangeException.ThrowIfNegativeOrZero(d); balance += d; Changed?.Invoke(this, balance); } public override string ToString() => $"{owner}: {balance:C}"; }
static class Program { static T Max<T>(params T[] v) where T : System.Numerics.INumber<T> { T m = v[0]; foreach (T x in v) if (x > m) m = x; return m; }
 static async Task<int> Work(int n) { await Task.Delay(n); return n * 2; }
 static async Task Main() { System.Globalization.CultureInfo.CurrentCulture = System.Globalization.CultureInfo.InvariantCulture;
  IShape[] s = [new Circle(1), new Rect(2, 3)]; foreach (var x in s) Console.WriteLine(x.Describe()); Console.WriteLine(s.MaxBy(x => x.Area)); var t = new Tree<int>(); foreach (var i in new[] { 5, 2, 8, 1 }) t.Add(i); Console.WriteLine(string.Join(" ", t) + " " + t.Count);
  var a = new Account("Ann"); a.Changed += (_, b) => Console.WriteLine("now " + b); a.Deposit(5); try { a.Deposit(-1); } catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); } Console.WriteLine(a);
  Console.WriteLine(Max(3, 9, 4)); Console.WriteLine(Max(1.5, 0.5)); int[] r = await Task.WhenAll(Work(20), Work(10)); Console.WriteLine(string.Join(",", r)); await foreach (var q in Gen()) Console.Write(q + " "); Console.WriteLine(); }
 static async IAsyncEnumerable<int> Gen() { for (int i = 0; i < 3; i++) { await Task.Yield(); yield return i; } } }
