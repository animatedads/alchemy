using System; using System.Collections.Generic; using System.Linq;
class P { static void Main() { var d = new[] { "a", "B" }.ToDictionary(x => x, StringComparer.OrdinalIgnoreCase); Console.WriteLine(d["A"] + d["b"] + d.Count); } }
