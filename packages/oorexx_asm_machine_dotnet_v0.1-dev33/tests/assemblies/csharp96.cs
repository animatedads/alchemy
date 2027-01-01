using System; using System.Threading; using System.Threading.Tasks;
class P { static async void V(int ms) { await Task.Delay(ms); throw new FormatException("out of async void"); }
 static int Main(string[] a) { string w = a.Length > 0 ? a[0] : "";
  Console.WriteLine("begin " + w); 
  if (w == "thread") { new Thread(() => throw new InvalidOperationException("thread dies")).Start(); Thread.Sleep(2000); }
  if (w == "void") { V(5); Thread.Sleep(2000); }
  if (w == "pool") { ThreadPool.QueueUserWorkItem(o => throw new ArgumentException("pool")); Thread.Sleep(2000); }
  if (w == "task") { Task.Run(() => throw new Exception("nobody looks")); Thread.Sleep(50); }
  if (w == "exit") { new Thread(() => { Thread.Sleep(20); Console.WriteLine("exits"); Environment.Exit(7); }).Start(); Thread.Sleep(3000); }
  if (w == "back") { new Thread(() => { Thread.Sleep(5000); Console.WriteLine("never"); }) { IsBackground = true }.Start(); }
  if (w == "fore") { for (int i = 0; i < 3; i++) { int k = i; new Thread(() => { Thread.Sleep(100 - 30 * k); Console.WriteLine("fore " + k); }).Start(); } }
  if (w == "dead") { object x = new object(), y = new object(); var t = Task.Run(() => { lock (y) { Thread.Sleep(50); lock (x) { } } }); lock (x) { Thread.Sleep(50); lock (y) { } } }
  if (w == "never") new TaskCompletionSource<int>().Task.Wait();
  Console.WriteLine("end"); return 3; } }
