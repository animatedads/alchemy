using System; using System.Collections.Generic; using System.Linq;
class P { static IEnumerable<int> Evens() { yield return 2; } class In<T> { public IEnumerable<T> E(T t) { yield return t; } } static void Main() {
  var l = new List<string>(); for (char c = ' '; c < 127; c++) l.Add(c.ToString()); l.Sort(); Console.WriteLine(string.Concat(l));
  string[] w = { "ab", "aB", "Ab", "AB", "a b", "a-b", "a", "b", "abc", "ABC", "a1", "a10", "a2", "", "-a", "co-op", "coop", "co op", "CO-OP", "Ann", "anna", "Anna", "ann", "x_y", "x.y", "xy", "x y", "1a", "a.", "A!" };
  var s = new List<string>(w); s.Sort(); Console.WriteLine(string.Join("|", s)); Console.WriteLine(string.Join("|", w.OrderBy(x => x)));
  foreach (var x in w) { foreach (var y in w) Console.Write(string.Compare(x, y) + ","); Console.WriteLine(); }
  Console.WriteLine(Evens().GetType().Name + " " + Evens() + " " + new In<int>().E(1) + " " + new In<int>().E(1).GetType().Name + " " + new { A = 1 }.GetType().Name);
  foreach (DayOfWeek d in new[] { DayOfWeek.Friday, DayOfWeek.Monday }.OrderBy(x => x).ToArray()) Console.Write(d + " "); Console.WriteLine(new[] { DayOfWeek.Friday }.ToList().ToArray().GetType());
} }
