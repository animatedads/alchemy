// csharp24: what a delegate does not do here, one refusal each (dev15)
using System;
using System.Collections.Generic;
class Program {
  static void Main(string[] a) {
    Action<int> w = n => Console.WriteLine(n);
    Func<int> g = () => 1;
    var list = new List<int> { 3, 1, 2 };
    string what = a[0];
    Console.WriteLine("asked: " + what);
    switch (what) {
      case "text": Console.WriteLine("" + g); break;
      case "type": Console.WriteLine(g.GetType().Name); break;
      case "hash": Console.WriteLine(g.GetHashCode()); break;
      case "dynamic": g.DynamicInvoke(); break;
      case "method": Console.WriteLine(g.Method); break;
      case "target": Console.WriteLine(g.Target); break;
      case "invocations": Console.WriteLine(g.GetInvocationList().Length); break;
      case "begin": g.BeginInvoke(null, null); break;
      case "sort": list.Sort((x, y) => y - x); foreach (var n in list) w(n); break;
      case "foreach": list.ForEach(w); break;
      case "find": Console.WriteLine(list.Find(n => n > 1)); break;
      case "compare": Console.WriteLine(1.CompareTo(2)); break;
    }
  }
}
