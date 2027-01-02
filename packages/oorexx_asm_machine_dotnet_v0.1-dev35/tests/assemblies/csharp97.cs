using System; using System.Linq; using System.Text; using System.Threading; using System.Threading.Tasks;
// What a thread was in the middle of when another one went on: a text that is being made, a list of methods, finally, catch and rethrow, a filter, a constructor.
class Slow { int ms; string t; public Slow(int ms, string t) { this.ms = ms; this.t = t; } public override string ToString() { Thread.Sleep(ms); return t; } }
class Made { public static int n; static Made() { Thread.Sleep(5); n = 7; } public readonly int k; public Made(int ms) { Thread.Sleep(ms); k = ms + n; } }
class Seen { public static int n; static Seen() { Thread.Sleep(20); n = 9; } } class Bad { public static int n; static Bad() { Thread.Sleep(20); throw new Exception("bad"); } }
class P { static string Two(Func<int, string> f) { var r = new string[3]; var t = Enumerable.Range(0, 3).Select(i => { int k = i; return new Thread(() => r[k] = f(k)); }).ToArray(); foreach (var x in t) x.Start(); foreach (var x in t) x.Join(); return string.Join(" ", r); }
 static int Wait(int ms, int v) { Thread.Sleep(ms); return v; }
 static bool Ask(int k) { Thread.Sleep(30 - 10 * k); return true; }
 static void Main() {
  Console.WriteLine("texts " + Two(k => new Slow(30 - 10 * k, "a" + k) + "-" + new Slow(10 * k + 5, "b" + k)));
  Console.WriteLine("holes " + Two(k => $"{new Slow(30 - 10 * k, "a" + k)}/{k}/{new Slow(10 * k + 5, "b" + k),4}"));
  Console.WriteLine("format " + Two(k => string.Format("{0}|{1}", new Slow(30 - 10 * k, "c" + k), new Slow(20, "d" + k))));
  Console.WriteLine("builder " + Two(k => new StringBuilder().Append(new Slow(30 - 10 * k, "e" + k)).Append(new Slow(10, "f" + k)).ToString()));
  Console.WriteLine("lists " + Two(k => { string s = ""; Action<int> a = i => { Thread.Sleep(30 - 10 * k); s += i + "x"; }; a += i => { Thread.Sleep(10); s += i + "y"; }; a += i => s += "z"; a(k); return s; }));
  Console.WriteLine("value " + Two(k => { Func<int> a = () => Wait(30 - 10 * k, 1); a += () => Wait(5, 2); a += () => Wait(10 * k + 1, k); return a().ToString(); }));
  Console.WriteLine("finally " + Two(k => { string s = ""; try { try { Thread.Sleep(10); throw new Exception("q" + k); } finally { Thread.Sleep(30 - 10 * k); s += "f"; } } catch (Exception e) { Thread.Sleep(5); s += e.Message; } finally { Thread.Sleep(10 * k + 1); s += "g"; } return s; }));
  Console.WriteLine("rethrow " + Two(k => { try { try { throw new FormatException("r" + k); } catch (FormatException) { Thread.Sleep(30 - 10 * k); throw; } } catch (Exception e) { return e.GetType().Name + e.Message; } }));
  Console.WriteLine("filter " + Two(k => { try { try { throw new Exception("w" + k); } catch (Exception e) when (!Ask(k)) { return "no"; } finally { Thread.Sleep(10 * k + 2); } } catch (Exception e) when (Ask(k)) { Thread.Sleep(3); return e.Message; } }));
  Console.WriteLine("leave " + Two(k => { int n = 0; for (int i = 0; i < 4; i++) { try { if (i == k) continue; if (i == 3) break; Thread.Sleep(10); n += i; } finally { Thread.Sleep(10 * (3 - k)); n += 100; } } return n.ToString(); }));
  Console.WriteLine("new " + Two(k => new Made(30 - 10 * k).k.ToString()));
  Console.WriteLine("init " + Two(k => { Thread.Sleep(k); return Seen.n.ToString(); }) + Two(k => { Thread.Sleep(k); try { return Bad.n.ToString(); } catch (Exception e) { return e.InnerException.Message; } }));
  Console.WriteLine("linq " + Two(k => string.Join(",", Enumerable.Range(0, 3).Select(i => Wait(10 * (3 - k), i + k)).Where(i => Wait(3, i) != 2))));
  Console.WriteLine("flow " + ((Func<string>)(() => { var v = new AsyncLocal<string>(); string r = ""; var s = new TaskCompletionSource<int>(); async Task A() { v.Value = "a"; await s.Task; r += v.Value; v.Value = "b"; r += v.Value; } v.Value = "m"; var t = A(); r += v.Value; v.Value = "n"; s.SetResult(1); r += v.Value; t.Wait(); r += v.Value; Task.Run(() => { r += v.Value; v.Value = "p"; }).Wait(); ThreadPool.QueueUserWorkItem(o => { r += v.Value; s = null; }); while (Volatile.Read(ref s) != null) Thread.Sleep(1); return r + v.Value; }))());
  Console.WriteLine("tasks " + Task.WhenAll(Enumerable.Range(0, 3).Select(async k => { await Task.Delay(10); string s = new Slow(30 - 10 * k, "t" + k) + ""; try { await Task.Delay(5 * k + 1); throw new Exception(s); } catch (Exception e) { await Task.Delay(20 - 5 * k); return e.Message; } })).Result.Aggregate((a, b) => a + b)); } }
