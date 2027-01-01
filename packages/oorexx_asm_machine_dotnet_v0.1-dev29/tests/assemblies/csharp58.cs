using System; using System.Linq; using System.Collections.Generic;
class P { static void Main(string[] a) { Console.WriteLine(new HashSet<int>()); Console.WriteLine(new Stack<string>().GetType()); Console.WriteLine(new[] { 1 }.ToList().GetType().Name); if (a.Length == 0) Console.WriteLine(new[] { 1 }.Where(x => x > 0)); else Console.WriteLine(new[] { 1 }.Where(x => x > 0).GetType().Name); } }
