using System; using System.Linq; using System.Collections.Generic;
class P { static void T(string w, Func<object> f) { try { Console.WriteLine(w + " " + f()); } catch (Exception e) { Console.WriteLine(w + " " + e.Message); } }
 static IEnumerable<X> E<X>() { yield break; }
 static void Main() {
  T("int[] max", () => new int[0].Max()); T("int[] min", () => new int[0].Min()); T("long[]", () => new long[0].Max()); T("double[] max", () => new double[0].Max()); T("double[] min", () => new double[0].Min()); T("float[]", () => new float[0].Min()); T("decimal[]", () => new decimal[0].Min());
  T("list", () => new List<int>().Max()); T("list d", () => new List<double>().Max()); T("list min", () => new List<int>().Min()); T("iter", () => E<int>().Max()); T("iter d", () => E<double>().Min()); T("char", () => new char[0].Max()); T("char l", () => new List<char>().Min()); T("dt", () => new DateTime[0].Max()); T("sel", () => new int[0].Max(x => x)); T("byte", () => new byte[0].Max()); T("range", () => Enumerable.Range(1, 0).Max());
  T("first", () => new int[0].First()); T("last", () => new List<int>().Last()); T("agg", () => E<int>().Aggregate((a, b) => a)); T("avg", () => new int[0].Average()); T("avgd", () => new double[0].Average()); T("single", () => new List<int>().Single()); T("minby", () => new int[0].MinBy(x => x));
 } }
