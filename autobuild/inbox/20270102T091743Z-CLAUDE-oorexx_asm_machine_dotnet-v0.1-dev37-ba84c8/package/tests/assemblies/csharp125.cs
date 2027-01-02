using System.Collections; using System.Collections.Frozen; using System.Collections.Immutable; using System.Threading.Channels;
class P { static async Task Main(string[] a) { Console.Write("begin,"); switch (a[0]) {
case "0": { var f = Enumerable.Range(0, 30).ToFrozenSet(); Console.Write(f.Count + "" + f.Contains(7) + f.Contains(30) + ","); foreach (int x in f) Console.Write(x); break; }
case "1": { var f = Enumerable.Range(0, 30).ToFrozenDictionary(x => "k" + x); Console.Write(f["k9"] + ","); Console.Write(string.Join(",", f.Keys)); break; }
case "2": { var c = Channel.CreateBounded<int>(0); Console.Write("made"); break; }
case "3": Console.Write(new Uri(a[1]).AbsoluteUri); break;
case "4": Console.Write(new Uri("a", UriKind.Relative)); break;
case "5": Console.Write((Environment.GetEnvironmentVariable(a[1]) ?? "null") + "," + (Environment.GetEnvironmentVariable("a") ?? "null")); break;
case "6": { IList l = new int[2]; l[0] = (short)7; Console.Write(l[0]); break; }
case "7": Console.Write("a".GetHashCode(StringComparison.CurrentCulture)); break;
case "8": Console.Write(Environment.Version + "," + Environment.Version.Major + "," + (Environment.Version > new Version(9, 0)) + "," + Environment.Version.Equals(new Version(10, 0, 16))); break;
} Console.WriteLine(); await Task.CompletedTask; } }
