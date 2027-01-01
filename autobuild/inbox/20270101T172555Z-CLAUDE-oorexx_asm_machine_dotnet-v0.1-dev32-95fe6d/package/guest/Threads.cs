// Threads.cs - threads, the pool, time and what threads wait for, for the .NET chip (dev28).
// Threads take turns: one runs until it waits (Kernel.Block), so nothing here needs a lock of its own.  src/CilThreads.cls
// keeps their stacks and says who is next.  Measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp89.cs, csharp91.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Threading;
using System.Threading.Tasks;
using Alchemy;
namespace Alchemy
{
    public interface Work { void Run(); }
    public sealed class Job : Work { readonly Action a; readonly Flow f; public Job(Action a, Flow f) { this.a = a; this.f = f; } public void Run() { Flow.With(f, a); } }
    // What goes along with the work from thread to thread: the values of AsyncLocal.  A change makes a new one.
    public sealed class Flow
    {
        readonly Flow before; readonly object key; readonly object value;
        Flow(Flow b, object k, object v) { before = b; key = k; value = v; }
        [ThreadStatic] static Flow now;
        public static Flow Now { get { return now; } set { now = value; } }
        public static void Put(object k, object v) { now = new Flow(now, k, v); }
        public static object Get(object k) { for (Flow f = now; f != null; f = f.before) if (f.key == k) return f.value; return null; }
        public static void With(Flow f, Action a) { Flow was = now; if (was == f) { a(); if (now != was) now = was; return; } now = f; try { a(); } finally { now = was; } }
    }
    // Something that happens at a time.  One thread waits for the next of them.
    public sealed class Alarm
    {
        static readonly List<Alarm> line = new List<Alarm>(); static bool runs;
        long due; Action what;
        public static Alarm Set(long ms, Action what)
        {
            var a = new Alarm { due = Kernel.Clock() + ms * 10000, what = what };
            int k = line.Count; while (k > 0 && line[k - 1].due > a.due) k--;
            line.Insert(k, a);
            if (!runs) { runs = true; Thread.Inside(Watch); } else if (k == 0) Kernel.Wake(line, false);
            return a;
        }
        public void Stop() { line.Remove(this); }
        static void Watch()
        {
            while (true)
            {
                if (line.Count == 0) { Kernel.Block(line, -1); continue; }
                long left = line[0].due - Kernel.Clock();
                if (Kernel.Block(line, left < 0 ? 0 : left)) continue;      // woken: there is an earlier one
                if (line.Count == 0 || line[0].due > Kernel.Clock()) continue;
                Alarm a = line[0]; line.RemoveAt(0); ThreadPool.Add(new Job(a.what, null));
            }
        }
    }
}
namespace System.Threading
{
    public sealed class Thread
    {
        static readonly List<Thread> all = new List<Thread>();
        Action body; bool background; string name; int number, id; static int ids = 1; internal int state = 8; internal bool pool; object given; readonly bool takes; ThreadPriority priority = ThreadPriority.Normal;
        Thread() { }
        Thread(Action a, bool takes, int maxStackSize) { if (maxStackSize < 0) throw new ArgumentOutOfRangeException("maxStackSize", "Non-negative number required."); body = a; this.takes = takes; id = ++ids; }
        static Action Need(object f, Action a) { if (f == null) throw new ArgumentNullException("start"); return a; }
        public Thread(ThreadStart start) : this(Need(start, () => start()), false, 0) { }
        public Thread(ThreadStart start, int maxStackSize) : this(Need(start, () => start()), false, maxStackSize) { }
        public Thread(ParameterizedThreadStart start) : this(null, true, 0) { Need(start, null); body = () => start(given); }
        public Thread(ParameterizedThreadStart start, int maxStackSize) : this(null, true, maxStackSize) { Need(start, null); body = () => start(given); }
        internal static Thread Inside(Action a) { var t = new Thread(a, false, 0) { background = true }; t.Go(); return t; }
        internal static void Own(Work w) { Inside(w.Run); }
        void Go() { state = 0; flow = Flow.Now; number = Kernel.Spawn(this); while (all.Count <= number) all.Add(null); all[number] = this; if (!background) Kernel.Foreground(number, true); }
        Flow flow;
        // the first method of each thread but the first
        public static void Begin(Thread t) { Flow.Now = t.flow; t.flow = null; t.body(); t.state = 16; if (!t.background) Kernel.Foreground(t.number, false); Kernel.Wake(t, true); }
        public static Thread CurrentThread { get { int n = Kernel.Here(); while (all.Count <= n) all.Add(null); if (all[n] == null) all[n] = new Thread { state = 0, number = n, id = n }; return all[n]; } }
        public static int CurrentManagedThreadId { get { return CurrentThread.id; } }
        public int ManagedThreadId { get { return id; } }
        public string Name { get { return name; } set { name = value; } }
        void Alive() { if (state == 16) throw new ThreadStateException("Thread is dead; state cannot be accessed."); }
        public bool IsBackground { get { Alive(); return background; } set { Alive(); if (background == value) return; background = value; if (state != 8 && number > 1) Kernel.Foreground(number, !value); } }
        public bool IsAlive { get { return state != 8 && state != 16; } }
        public bool IsThreadPoolThread { get { Alive(); return pool; } }
        public ThreadState ThreadState { get { return (ThreadState)(state == 16 ? 16 : state | (background ? 4 : 0)); } }
        public ThreadPriority Priority { get { Alive(); return priority; } set { Alive(); priority = value; } }
        public CultureInfo CurrentCulture { get { return CultureInfo.CurrentCulture; } set { CultureInfo.CurrentCulture = value; } }
        public CultureInfo CurrentUICulture { get { return CultureInfo.CurrentUICulture; } set { CultureInfo.CurrentUICulture = value; } }
        public void Start() { if (state != 8) throw new ThreadStateException("Thread is running or terminated; it cannot restart."); Go(); }
        public void Start(object parameter) { if (!takes) throw new InvalidOperationException("The thread was created with a ThreadStart delegate that does not accept a parameter."); given = parameter; Start(); }
        public void UnsafeStart() { Start(); }
        public void Join() { Join(-1); }
        public bool Join(int millisecondsTimeout)
        {
            if (Environment.Version.Major >= 11) Waiting.Limit(millisecondsTimeout);
            else if (millisecondsTimeout < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout", "Number must be either non-negative and less than or equal to Int32.MaxValue or -1.");
            if (state == 8) throw new ThreadStateException("Thread has not been started.");
            return Waiting.For(this, () => state == 16, millisecondsTimeout, default(CancellationToken), 32);
        }
        public bool Join(TimeSpan timeout) { return Join((int)Outside.Short(timeout, "timeout")); }
        public static void Sleep(int millisecondsTimeout) { Waiting.Limit(millisecondsTimeout); Rest(millisecondsTimeout); }
        public static void Sleep(TimeSpan timeout) { long ms = (long)timeout.TotalMilliseconds; if (ms < -1) throw new ArgumentOutOfRangeException("timeout", ms, "timeout ('" + ms + "') must be greater than or equal to '-1'."); Rest(Outside.Short(timeout, "timeout")); }
        static void Rest(long ms) { Thread t = CurrentThread; int was = t.state; t.state = 32; Kernel.Block(new object(), ms < 0 ? -1 : ms * 10000); t.state = was; }
        public static bool Yield() { Kernel.Block(new object(), 0); return true; }
        public static void SpinWait(int iterations) { Kernel.Ask(); }
        public static void MemoryBarrier() { }
        public void Interrupt() { Kernel.Refuse("Thread.Interrupt", "A thread that waits is not disturbed here."); }
    }
    static class Waiting
    {
        internal static void Limit(int ms) { if (ms < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout", ms, "millisecondsTimeout ('" + ms + "') must be greater than or equal to '-1'."); }
        internal static bool For(object key, Func<bool> met, long ms, CancellationToken c, int state)
        {
            if (met()) return true;
            c.ThrowIfCancellationRequested();
            if (ms == 0) { Kernel.Ask(); return met(); }
            Thread t = Thread.CurrentThread; int was = t.state; t.state = state;
            long end = Kernel.Clock() + ms * 10000; var r = c.Register(() => Kernel.Wake(key, true)); bool ok;
            while (!(ok = met()))
            {
                if (ms < 0) Kernel.Block(key, -1);
                else { long left = end - Kernel.Clock(); if (left <= 0 || !Kernel.Block(key, left)) { ok = met(); break; } }
                if (c.IsCancellationRequested && !met()) { t.state = was; c.ThrowIfCancellationRequested(); }
            }
            t.state = was; r.Unregister(); return ok;
        }
    }
    public static class ThreadPool
    {
        static readonly Queue<Work> line = new Queue<Work>(); static readonly object rest = new object(); static int idle;
        internal static void Add(Work w) { line.Enqueue(w); if (idle > 0) { idle--; Kernel.Wake(rest, false); } else Thread.Inside(Serve).pool = true; }
        static void Serve() { while (true) { while (line.Count > 0) line.Dequeue().Run(); idle++; Kernel.Block(rest, -1); } }
        public static bool QueueUserWorkItem(WaitCallback callBack) { return QueueUserWorkItem(callBack, null); }
        public static bool QueueUserWorkItem(WaitCallback callBack, object state) { Kernel.Need(callBack, "callBack"); Add(new Job(() => callBack(state), Flow.Now)); return true; }
        public static bool QueueUserWorkItem<TState>(Action<TState> callBack, TState state, bool preferLocal) { Kernel.Need(callBack, "callBack"); Add(new Job(() => callBack(state), Flow.Now)); return true; }
        public static bool UnsafeQueueUserWorkItem(WaitCallback callBack, object state) { return QueueUserWorkItem(callBack, state); }
        public static bool SetMinThreads(int workerThreads, int completionPortThreads) { return workerThreads >= 0 && completionPortThreads >= 0; }
        public static bool SetMaxThreads(int workerThreads, int completionPortThreads) { return workerThreads > 0 && completionPortThreads > 0; }
    }
    public sealed class Timer : IDisposable, IAsyncDisposable
    {
        readonly TimerCallback f; readonly object state; Alarm alarm; long period; bool disposed; readonly Flow flow;
        public Timer(TimerCallback callback) : this(callback, null, -1, -1) { }
        public Timer(TimerCallback callback, object state, int dueTime, int period) { Check(dueTime, period); Kernel.Need(callback, "callback"); f = callback; this.state = state ?? (object)null; flow = Flow.Now; Put(dueTime, period); }
        public Timer(TimerCallback callback, object state, TimeSpan dueTime, TimeSpan period) : this(callback, state, (int)Outside.Short(dueTime, "dueTime"), (int)Outside.Short(period, "period")) { }
        static void Check(int d, int p) { if (d < -1) throw Bad("dueTime", d); if (p < -1) throw Bad("period", p); }
        static Exception Bad(string n, int v) { return new ArgumentOutOfRangeException(n, v, n + " ('" + v + "') must be greater than or equal to '-1'."); }
        void Put(long d, long p) { if (alarm != null) alarm.Stop(); alarm = null; period = p; if (d >= 0) alarm = Alarm.Set(d, Ring); }
        void Ring() { alarm = null; if (period > 0) alarm = Alarm.Set(period, Ring); ThreadPool.Add(new Job(() => f(state), flow)); }
        public bool Change(int dueTime, int period) { Check(dueTime, period); if (disposed) return false; Put(dueTime, period); return true; }
        public bool Change(TimeSpan dueTime, TimeSpan period) { return Change((int)Outside.Short(dueTime, "dueTime"), (int)Outside.Short(period, "period")); }
        public void Dispose() { disposed = true; if (alarm != null) alarm.Stop(); alarm = null; }
        public ValueTask DisposeAsync() { Dispose(); return default(ValueTask); }
    }
    public static class Interlocked
    {
        public static int Increment(ref int location) { return ++location; }
        public static long Increment(ref long location) { return ++location; }
        public static uint Increment(ref uint location) { return ++location; }
        public static ulong Increment(ref ulong location) { return ++location; }
        public static int Decrement(ref int location) { return --location; }
        public static long Decrement(ref long location) { return --location; }
        public static uint Decrement(ref uint location) { return --location; }
        public static ulong Decrement(ref ulong location) { return --location; }
        public static int Add(ref int location1, int value) { return location1 += value; }
        public static long Add(ref long location1, long value) { return location1 += value; }
        public static uint Add(ref uint location1, uint value) { return location1 += value; }
        public static ulong Add(ref ulong location1, ulong value) { return location1 += value; }
        public static int And(ref int location1, int value) { int v = location1; location1 &= value; return v; }
        public static int Or(ref int location1, int value) { int v = location1; location1 |= value; return v; }
        public static long And(ref long location1, long value) { long v = location1; location1 &= value; return v; }
        public static long Or(ref long location1, long value) { long v = location1; location1 |= value; return v; }
        public static long Read(ref long location) { return location; }
        public static ulong Read(ref ulong location) { return location; }
        public static int Exchange(ref int location1, int value) { int v = location1; location1 = value; return v; }
        public static long Exchange(ref long location1, long value) { long v = location1; location1 = value; return v; }
        public static double Exchange(ref double location1, double value) { double v = location1; location1 = value; return v; }
        public static object Exchange(ref object location1, object value) { object v = location1; location1 = value; return v; }
        public static T Exchange<T>(ref T location1, T value) { T v = location1; location1 = value; return v; }
        public static int CompareExchange(ref int location1, int value, int comparand) { int v = location1; if (v == comparand) location1 = value; return v; }
        public static long CompareExchange(ref long location1, long value, long comparand) { long v = location1; if (v == comparand) location1 = value; return v; }
        public static double CompareExchange(ref double location1, double value, double comparand) { double v = location1; if (BitConverter.DoubleToInt64Bits(v) == BitConverter.DoubleToInt64Bits(comparand)) location1 = value; return v; }
        public static object CompareExchange(ref object location1, object value, object comparand) { object v = location1; if (v == comparand) location1 = value; return v; }
        public static T CompareExchange<T>(ref T location1, T value, T comparand) { T v = location1; if (default(T) == null ? object.ReferenceEquals(v, comparand) : EqualityComparer<T>.Default.Equals(v, comparand)) location1 = value; return v; }
        public static void MemoryBarrier() { }
    }
    public static class Volatile
    {
        public static T Read<T>(ref T location) where T : class { Kernel.Ask(); return location; }
        public static void Write<T>(ref T location, T value) where T : class { location = value; }
        public static bool Read(ref bool location) { Kernel.Ask(); return location; }
        public static void Write(ref bool location, bool value) { location = value; }
        public static int Read(ref int location) { Kernel.Ask(); return location; }
        public static void Write(ref int location, int value) { location = value; }
        public static long Read(ref long location) { Kernel.Ask(); return location; }
        public static void Write(ref long location, long value) { location = value; }
        public static double Read(ref double location) { Kernel.Ask(); return location; }
        public static void Write(ref double location, double value) { location = value; }
    }
    public struct SpinWait
    {
        int count; public int Count { get { return count; } } public bool NextSpinWillYield { get { return count >= 10; } }
        public void SpinOnce() { count++; Thread.Yield(); } public void SpinOnce(int sleep1Threshold) { SpinOnce(); } public void Reset() { count = 0; }
        public static void SpinUntil(Func<bool> condition) { SpinUntil(condition, -1); }
        public static bool SpinUntil(Func<bool> condition, TimeSpan timeout) { return SpinUntil(condition, (int)Outside.Short(timeout, "timeout")); }
        public static bool SpinUntil(Func<bool> condition, int millisecondsTimeout)
        {
            Waiting.Limit(millisecondsTimeout); Kernel.Need(condition, "condition"); long end = Kernel.Clock() + millisecondsTimeout * 10000L;
            while (!condition()) { if (millisecondsTimeout >= 0 && Kernel.Clock() >= end) return false; Kernel.Block(new object(), 10000); }
            return true;
        }
    }
    // ---- what a thread waits for ----
    public abstract class WaitHandle : IDisposable
    {
        public const int WaitTimeout = 258; internal static readonly object any = new object(); bool disposed;
        internal abstract bool Ready(); internal virtual void Take() { }
        internal void Live() { if (disposed) throw new ObjectDisposedException("Microsoft.Win32.SafeHandles.SafeWaitHandle"); }
        internal void Rang() { Kernel.Wake(this, true); Kernel.Wake(any, true); }
        public virtual bool WaitOne() { return WaitOne(-1); }
        public virtual bool WaitOne(int millisecondsTimeout) { Live(); Waiting.Limit(millisecondsTimeout); if (!Waiting.For(this, Ready, millisecondsTimeout, default(CancellationToken), 32)) return false; Take(); return true; }
        public virtual bool WaitOne(TimeSpan timeout) { return WaitOne((int)Outside.Short(timeout, "timeout")); }
        static void Check(WaitHandle[] h) { Kernel.Need(h, "waitHandles"); if (h.Length == 0) throw new ArgumentException("Waithandle array may not be empty.", "waitHandles"); for (int i = 0; i < h.Length; i++) if (h[i] == null) throw new ArgumentNullException("waitHandles[" + i + "]", "At least one element in the specified array was null."); }
        public static bool WaitAll(WaitHandle[] waitHandles) { return WaitAll(waitHandles, -1); }
        public static bool WaitAll(WaitHandle[] waitHandles, int millisecondsTimeout) { Check(waitHandles); Waiting.Limit(millisecondsTimeout); if (!Waiting.For(any, () => { foreach (var h in waitHandles) if (!h.Ready()) return false; return true; }, millisecondsTimeout, default(CancellationToken), 32)) return false; foreach (var h in waitHandles) h.Take(); return true; }
        public static int WaitAny(WaitHandle[] waitHandles) { return WaitAny(waitHandles, -1); }
        public static int WaitAny(WaitHandle[] waitHandles, int millisecondsTimeout) { Check(waitHandles); Waiting.Limit(millisecondsTimeout); int k = -1; if (!Waiting.For(any, () => { for (int i = 0; i < waitHandles.Length; i++) if (waitHandles[i].Ready()) { k = i; return true; } return false; }, millisecondsTimeout, default(CancellationToken), 32)) return WaitTimeout; waitHandles[k].Take(); return k; }
        public virtual void Close() { Dispose(); }
        public void Dispose() { Dispose(true); }
        protected virtual void Dispose(bool explicitDisposing) { disposed = true; }
    }
    public class EventWaitHandle : WaitHandle
    {
        bool set; readonly bool auto;
        public EventWaitHandle(bool initialState, EventResetMode mode) { if ((int)mode < 0 || (int)mode > 1) throw new ArgumentException("Value of flags is invalid.", "mode"); set = initialState; auto = mode == EventResetMode.AutoReset; }
        internal override bool Ready() { return set; }
        internal override void Take() { if (auto) set = false; }
        public bool Set() { Live(); set = true; Rang(); return true; }
        public bool Reset() { Live(); set = false; return true; }
    }
    public sealed class ManualResetEvent : EventWaitHandle { public ManualResetEvent(bool initialState) : base(initialState, EventResetMode.ManualReset) { } }
    public sealed class AutoResetEvent : EventWaitHandle { public AutoResetEvent(bool initialState) : base(initialState, EventResetMode.AutoReset) { } }
    public class ManualResetEventSlim : IDisposable
    {
        bool set, disposed; ManualResetEvent handle;
        public ManualResetEventSlim() { } public ManualResetEventSlim(bool initialState) { set = initialState; }
        void Live() { if (disposed) throw new ObjectDisposedException("System.Threading.ManualResetEventSlim"); }
        public bool IsSet { get { Kernel.Ask(); return set; } }
        public void Set() { set = true; Kernel.Wake(this, true); if (handle != null) handle.Set(); }
        public void Reset() { Live(); set = false; if (handle != null) handle.Reset(); }
        public WaitHandle WaitHandle { get { Live(); if (handle == null) handle = new ManualResetEvent(set); return handle; } }
        public void Wait() { Wait(-1, default(CancellationToken)); }
        public void Wait(CancellationToken cancellationToken) { Wait(-1, cancellationToken); }
        public bool Wait(int millisecondsTimeout) { return Wait(millisecondsTimeout, default(CancellationToken)); }
        public bool Wait(TimeSpan timeout) { return Wait((int)Outside.Short(timeout, "timeout"), default(CancellationToken)); }
        public bool Wait(int millisecondsTimeout, CancellationToken cancellationToken) { Live(); cancellationToken.ThrowIfCancellationRequested(); Waiting.Limit(millisecondsTimeout); return Waiting.For(this, () => set, millisecondsTimeout, cancellationToken, 32); }
        public void Dispose() { disposed = true; }
    }
    public class SemaphoreSlim : IDisposable
    {
        int count; readonly int max; bool disposed; readonly List<Task<bool>> line = new List<Task<bool>>(); int waits; ManualResetEvent handle;
        public SemaphoreSlim(int initialCount) : this(initialCount, int.MaxValue) { }
        public SemaphoreSlim(int initialCount, int maxCount)
        {
            if (initialCount < 0 || initialCount > maxCount) throw new ArgumentOutOfRangeException("initialCount", initialCount, "The initialCount argument must be non-negative and less than or equal to the maximumCount.");
            if (maxCount <= 0) throw new ArgumentOutOfRangeException("maxCount", maxCount, "The maximumCount argument must be a positive number. If a maximum is not required, use the constructor without a maxCount parameter.");
            count = initialCount; max = maxCount;
        }
        void Live() { if (disposed) throw new ObjectDisposedException("System.Threading.SemaphoreSlim"); }
        static void Limit(int ms) { if (ms < -1 && Environment.Version.Major != 10) throw new ArgumentOutOfRangeException("millisecondsTimeout", ms, "The timeout must represent a value between -1 and Int32.MaxValue, inclusive."); }
        public int CurrentCount { get { return count; } }
        public WaitHandle AvailableWaitHandle { get { Live(); if (handle == null) handle = new ManualResetEvent(count > 0); return handle; } }
        void Count(int n) { count += n; if (handle != null) { if (count > 0) handle.Set(); else handle.Reset(); } }
        public void Wait() { Wait(-1, default(CancellationToken)); }
        public void Wait(CancellationToken cancellationToken) { Wait(-1, cancellationToken); }
        public bool Wait(int millisecondsTimeout) { return Wait(millisecondsTimeout, default(CancellationToken)); }
        public bool Wait(TimeSpan timeout) { return Wait((int)Outside.Short(timeout, "timeout"), default(CancellationToken)); }
        public bool Wait(int millisecondsTimeout, CancellationToken cancellationToken)
        {
            Live(); Limit(millisecondsTimeout); cancellationToken.ThrowIfCancellationRequested();
            if (millisecondsTimeout < -1) millisecondsTimeout = 0;
            bool ok; waits++; try { ok = Waiting.For(this, () => count > 0, millisecondsTimeout, cancellationToken, 32); } finally { waits--; }
            if (ok) Count(-1); return ok;
        }
        public Task WaitAsync() { return WaitAsync(-1, default(CancellationToken)); }
        public Task WaitAsync(CancellationToken cancellationToken) { return WaitAsync(-1, cancellationToken); }
        public Task<bool> WaitAsync(int millisecondsTimeout) { return WaitAsync(millisecondsTimeout, default(CancellationToken)); }
        public Task<bool> WaitAsync(TimeSpan timeout) { return WaitAsync((int)Outside.Short(timeout, "timeout"), default(CancellationToken)); }
        public Task<bool> WaitAsync(TimeSpan timeout, CancellationToken cancellationToken) { return WaitAsync((int)Outside.Short(timeout, "timeout"), cancellationToken); }
        public Task<bool> WaitAsync(int millisecondsTimeout, CancellationToken cancellationToken)
        {
            Live(); Limit(millisecondsTimeout); if (cancellationToken.IsCancellationRequested) return Task.FromCanceled<bool>(cancellationToken);
            if (count > 0) { Count(-1); return Task.FromResult(true); }
            if (millisecondsTimeout == 0) return Task.FromResult(false);
            if (millisecondsTimeout < -1) return Task.FromException<bool>(new ArgumentOutOfRangeException("timeout", "The value needs to translate in milliseconds to -1 (signifying an infinite timeout), 0, or a positive integer less than or equal to the maximum allowed timer duration."));
            var t = new Task<bool>(); line.Add(t); Alarm a = null; var r = default(CancellationTokenRegistration);
            if (millisecondsTimeout > 0) a = Alarm.Set(millisecondsTimeout, () => { if (line.Remove(t)) { r.Unregister(); t.Finish(5); } });
            r = cancellationToken.Register(() => { if (line.Remove(t)) { if (a != null) a.Stop(); t.Cancel(cancellationToken, new OperationCanceledException(cancellationToken)); } });
            if (a != null) t.Then(a.Stop); return t;
        }
        public int Release() { return Release(1); }
        public int Release(int releaseCount)
        {
            Live(); if (releaseCount < 1) throw new ArgumentOutOfRangeException("releaseCount", releaseCount, "The releaseCount argument must be greater than zero.");
            if (max - count < releaseCount) throw new SemaphoreFullException();
            int was = count; Count(releaseCount); int free = count - waits;
            for (int i = 0; i < Math.Min(releaseCount, waits); i++) Kernel.Wake(this, false);
            while (free > 0 && line.Count > 0) { var t = line[0]; line.RemoveAt(0); free--; Count(-1); t.value = true; ThreadPool.Add(new Job(() => t.Finish(5), null)); }
            return was;
        }
        public void Dispose() { disposed = true; }
    }
    public class CountdownEvent : IDisposable
    {
        int left, first; bool disposed;
        public CountdownEvent(int initialCount) { if (initialCount < 0) throw new ArgumentOutOfRangeException("initialCount", initialCount, "initialCount ('" + initialCount + "') must be a non-negative value."); left = first = initialCount; }
        void Live() { if (disposed) throw new ObjectDisposedException("System.Threading.CountdownEvent"); }
        public int CurrentCount { get { return left < 0 ? 0 : left; } } public int InitialCount { get { return first; } } public bool IsSet { get { Kernel.Ask(); return left <= 0; } }
        public bool Signal() { return Signal(1); }
        public bool Signal(int signalCount) { if (signalCount <= 0) throw new ArgumentOutOfRangeException("signalCount", signalCount, "signalCount ('" + signalCount + "') must be a non-negative and non-zero value."); Live(); if (left < signalCount) throw new InvalidOperationException("Invalid attempt made to decrement the event's count below zero."); left -= signalCount; if (left == 0) { Kernel.Wake(this, true); return true; } return false; }
        public void AddCount() { AddCount(1); }
        public void AddCount(int signalCount) { if (!TryAddCount(signalCount)) throw new InvalidOperationException("The event is already signaled and cannot be incremented."); }
        public bool TryAddCount() { return TryAddCount(1); }
        public bool TryAddCount(int signalCount) { if (signalCount <= 0) throw new ArgumentOutOfRangeException("signalCount", signalCount, "signalCount ('" + signalCount + "') must be a non-negative and non-zero value."); Live(); if (left <= 0) return false; left += signalCount; return true; }
        public void Reset() { Reset(first); } public void Reset(int count) { Live(); left = first = count; if (count == 0) Kernel.Wake(this, true); }
        public void Wait() { Wait(-1, default(CancellationToken)); }
        public void Wait(CancellationToken cancellationToken) { Wait(-1, cancellationToken); }
        public bool Wait(int millisecondsTimeout) { return Wait(millisecondsTimeout, default(CancellationToken)); }
        public bool Wait(TimeSpan timeout) { return Wait((int)Outside.Short(timeout, "timeout"), default(CancellationToken)); }
        public bool Wait(int millisecondsTimeout, CancellationToken cancellationToken) { if (millisecondsTimeout < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout"); Live(); cancellationToken.ThrowIfCancellationRequested(); return Waiting.For(this, () => left <= 0, millisecondsTimeout, cancellationToken, 32); }
        public void Dispose() { disposed = true; }
    }
    // ---- values of a thread, or of a line of work ----
    public class ThreadLocal<T> : IDisposable
    {
        readonly Func<T> make; readonly Dictionary<int, T> values = new Dictionary<int, T>();
        public ThreadLocal() { } public ThreadLocal(Func<T> valueFactory) { Kernel.Need(valueFactory, "valueFactory"); make = valueFactory; }
        public bool IsValueCreated { get { return values.ContainsKey(Kernel.Here()); } }
        public T Value { get { T v; int n = Kernel.Here(); if (!values.TryGetValue(n, out v)) { v = make == null ? default(T) : make(); values[n] = v; } return v; } set { values[Kernel.Here()] = value; } }
        public override string ToString() { return Value.ToString(); }
        public void Dispose() { }
    }
    public sealed class AsyncLocal<T>
    {
        public AsyncLocal() { }
        public T Value { get { object o = Flow.Get(this); return o == null ? default(T) : (T)o; } set { Flow.Put(this, value); } }
    }
    public static class LazyInitializer
    {
        public static T EnsureInitialized<T>(ref T target) where T : class { if (target == null) target = Activator.CreateInstance<T>(); return target; }
        public static T EnsureInitialized<T>(ref T target, Func<T> valueFactory) where T : class { if (target == null) { T v = valueFactory(); if (v == null) throw new InvalidOperationException("ValueFactory returned null."); if (target == null) target = v; } return target; }
    }
}
namespace System.Threading.Tasks
{
    public struct ParallelLoopResult { internal bool done; internal long? low; public bool IsCompleted { get { return done; } } public long? LowestBreakIteration { get { return low; } } }
    public class ParallelOptions
    {
        int degree = -1; public ParallelOptions() { TaskScheduler = TaskScheduler.Default; } public CancellationToken CancellationToken { get; set; } public TaskScheduler TaskScheduler { get; set; }
        public int MaxDegreeOfParallelism { get { return degree; } set { if (value == 0 || value < -1) throw new ArgumentOutOfRangeException("MaxDegreeOfParallelism", value, "MaxDegreeOfParallelism ('" + value + "') must be a non-zero value."); degree = value; } }
    }
    public class ParallelLoopState
    {
        internal bool stop, bad; internal long low = long.MaxValue; internal long at; internal ParallelLoopState() { }
        public bool IsStopped { get { return stop; } } public bool IsExceptional { get { return bad; } } public long? LowestBreakIteration { get { return low == long.MaxValue ? (long?)null : low; } }
        public bool ShouldExitCurrentIteration { get { return stop || bad || at > low; } }
        public void Stop() { if (low != long.MaxValue) throw new InvalidOperationException("Stop was called after Break was called."); stop = true; }
        public void Break() { if (stop) throw new InvalidOperationException("Break was called after Stop was called."); if (at < low) low = at; }
    }
    // The rounds of a loop run one after the other, in order: an order that can happen on .NET too.
    public static class Parallel
    {
        static ParallelLoopResult Loop(long from, long to, ParallelOptions o, Action<long, ParallelLoopState> body)
        {
            CancellationToken c = o == null ? default(CancellationToken) : o.CancellationToken; c.ThrowIfCancellationRequested(); var s = new ParallelLoopState();
            for (long i = from; i < to && !s.stop && i <= s.low; i++) { c.ThrowIfCancellationRequested(); s.at = i; try { body(i, s); } catch (Exception e) { throw new AggregateException(new[] { e }); } }
            return new ParallelLoopResult { done = !s.stop && s.low == long.MaxValue, low = s.LowestBreakIteration };
        }
        public static ParallelLoopResult For(int fromInclusive, int toExclusive, Action<int> body) { Kernel.Need(body, "body"); return Loop(fromInclusive, toExclusive, null, (i, s) => body((int)i)); }
        public static ParallelLoopResult For(long fromInclusive, long toExclusive, Action<long> body) { Kernel.Need(body, "body"); return Loop(fromInclusive, toExclusive, null, (i, s) => body(i)); }
        public static ParallelLoopResult For(int fromInclusive, int toExclusive, Action<int, ParallelLoopState> body) { Kernel.Need(body, "body"); return Loop(fromInclusive, toExclusive, null, (i, s) => body((int)i, s)); }
        public static ParallelLoopResult For(int fromInclusive, int toExclusive, ParallelOptions parallelOptions, Action<int> body) { Kernel.Need(body, "body"); Kernel.Need(parallelOptions, "parallelOptions"); return Loop(fromInclusive, toExclusive, parallelOptions, (i, s) => body((int)i)); }
        public static ParallelLoopResult For(int fromInclusive, int toExclusive, ParallelOptions parallelOptions, Action<int, ParallelLoopState> body) { Kernel.Need(body, "body"); Kernel.Need(parallelOptions, "parallelOptions"); return Loop(fromInclusive, toExclusive, parallelOptions, (i, s) => body((int)i, s)); }
        public static ParallelLoopResult For<TLocal>(int fromInclusive, int toExclusive, Func<TLocal> localInit, Func<int, ParallelLoopState, TLocal, TLocal> body, Action<TLocal> localFinally) { Kernel.Need(body, "body"); Kernel.Need(localInit, "localInit"); Kernel.Need(localFinally, "localFinally"); if (fromInclusive >= toExclusive) return new ParallelLoopResult { done = true }; TLocal v = localInit(); var r = Loop(fromInclusive, toExclusive, null, (i, s) => v = body((int)i, s, v)); localFinally(v); return r; }
        static ParallelLoopResult Each<T>(IEnumerable<T> source, ParallelOptions o, Action<T, ParallelLoopState, long> body) { Kernel.Need(source, "source"); Kernel.Need(body, "body"); var a = new List<T>(source); return Loop(0, a.Count, o, (i, s) => body(a[(int)i], s, i)); }
        public static ParallelLoopResult ForEach<TSource>(IEnumerable<TSource> source, Action<TSource> body) { Kernel.Need(source, "source"); Kernel.Need(body, "body"); return Each(source, null, (x, s, i) => body(x)); }
        public static ParallelLoopResult ForEach<TSource>(IEnumerable<TSource> source, Action<TSource, ParallelLoopState> body) { Kernel.Need(source, "source"); Kernel.Need(body, "body"); return Each(source, null, (x, s, i) => body(x, s)); }
        public static ParallelLoopResult ForEach<TSource>(IEnumerable<TSource> source, Action<TSource, ParallelLoopState, long> body) { return Each(source, null, body); }
        public static ParallelLoopResult ForEach<TSource>(IEnumerable<TSource> source, ParallelOptions parallelOptions, Action<TSource> body) { Kernel.Need(source, "source"); Kernel.Need(body, "body"); Kernel.Need(parallelOptions, "parallelOptions"); return Each(source, parallelOptions, (x, s, i) => body(x)); }
        public static void Invoke(params Action[] actions)
        {
            Kernel.Need(actions, "actions"); foreach (Action a in actions) if (a == null) throw new ArgumentException("One of the actions was null.");
            List<Exception> bad = null; foreach (Action a in actions) try { a(); } catch (Exception e) { if (bad == null) bad = new List<Exception>(); bad.Add(e); }
            if (bad != null) throw new AggregateException(bad.ToArray());
        }
        public static Task ForEachAsync<TSource>(IEnumerable<TSource> source, CancellationToken cancellationToken, Func<TSource, CancellationToken, ValueTask> body) { return ForEachAsync(source, new ParallelOptions { CancellationToken = cancellationToken }, body); }
        public static Task ForEachAsync<TSource>(IEnumerable<TSource> source, Func<TSource, CancellationToken, ValueTask> body) { return ForEachAsync(source, new ParallelOptions(), body); }
        public static Task ForEachAsync<TSource>(IEnumerable<TSource> source, ParallelOptions parallelOptions, Func<TSource, CancellationToken, ValueTask> body)
        {
            Kernel.Need(source, "source"); Kernel.Need(parallelOptions, "parallelOptions"); Kernel.Need(body, "body"); CancellationToken given = parallelOptions.CancellationToken; if (given.IsCancellationRequested) return Task.FromCanceled(given);
            int most = parallelOptions.MaxDegreeOfParallelism; if (most < 0) most = Environment.ProcessorCount; var e = source.GetEnumerator(); var r = new Task(); var bad = new List<Exception>(); int now = 1; bool over = false; var stop = CancellationTokenSource.CreateLinkedTokenSource(given);
            Action worker = null; Action end = () => { if (--now == 0) { e.Dispose(); if (bad.Count > 0) r.Fail(bad.ToArray()); else if (given.IsCancellationRequested) r.Cancel(given, null); else r.Finish(5); } };
            worker = () =>
            {
                try
                {
                    while (!over && !stop.IsCancellationRequested && e.MoveNext())
                    {
                        if (now < most) { now++; ThreadPool.Add(new Job(worker, null)); }
                        Task t = body(e.Current, stop.Token).AsTask();
                        if (t.status < 5) { t.Then(() => { if (t.status == 5) { now++; worker(); } else { over = true; if (t.status == 7) bad.AddRange(t.faults); else if (!given.IsCancellationRequested && bad.Count == 0) bad.Add(t.Fault()); stop.Cancel(); } end(); }); return; }
                        if (t.status != 5) { throw t.Fault(); }
                    }
                    over = true;
                }
                catch (Exception x) { over = true; if (!(x is OperationCanceledException && given.IsCancellationRequested)) bad.Add(x); stop.Cancel(); }
                end();
            };
            ThreadPool.Add(new Job(worker, null)); return r;
        }
    }
}
