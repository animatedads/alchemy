using System; using System.Collections.Generic; using System.Linq;
class Key { public int A; public Key(int a) { A = a; } public override bool Equals(object o) { return o is Key && ((Key)o).A == A; } public override int GetHashCode() { return A % 3; } public override string ToString() { return "k" + A; } }
class Killer { public int[] v; int solid, pivot, gas; public int calls; public Killer(int n) { v = new int[n]; gas = n; for (int i = 0; i < n; i++) v[i] = gas; }
 public int Cmp(int x, int y) { calls++; if (v[x] == gas && v[y] == gas) { if (x == pivot) v[x] = solid++; else v[y] = solid++; } if (v[x] == gas) pivot = x; else if (v[y] == gas) pivot = y; return v[x] - v[y]; } }
class P { static void Main(string[] a) {
  var d = new Dictionary<Key, string>(); d[new Key(1)] = "a"; d[new Key(4)] = "b"; d[new Key(1)] = "c"; Console.WriteLine(d.Count + d[new Key(1)] + d.ContainsKey(new Key(7)) + d.ContainsKey(new Key(4)));
  var e = new Dictionary<string, int>(); e["x"] = 1; e["y"] = 2; foreach (var p in e) Console.Write(p.Key + p.Value + " "); Console.WriteLine(e.Count);
  var k = new Killer(400); var l = Enumerable.Range(0, 400).ToList(); l.Sort(k.Cmp); int h = 0; foreach (int x in l) h = (h * 31 + x) % 1000003; Console.WriteLine(h + " " + k.calls + " " + l[0] + " " + l[200] + " " + l[399]);
  var f = l.OrderBy(x => x % 7).ThenByDescending(x => x).Take(12); Console.WriteLine(string.Join(",", f)); } }
