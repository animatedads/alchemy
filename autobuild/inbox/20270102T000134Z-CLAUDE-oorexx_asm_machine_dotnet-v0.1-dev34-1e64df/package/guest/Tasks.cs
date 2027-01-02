// Tasks.cs - Task, await, async methods and cancellation for the .NET chip (dev28).  It stands on threads that take turns:
// see Threads.cs and src/CilThreads.cls.  Measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp88.cs to csharp91.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
using System.Runtime.ExceptionServices;
using System.Threading;
using System.Threading.Tasks;
using System.Threading.Tasks.Sources;
using Alchemy;
namespace Alchemy
{
    public static class Outside
    {
        // what an Async method of the surroundings gives: its work is done; the task tells it at once, or when the program waits
        public static Task Later(Exception fault, bool atOnce) { var t = new Task(); Tell(t, () => { if (fault == null) t.Finish(5); else t.Fail(fault); }, atOnce); return t; }
        public static Task<T> Later<T>(T value, Exception fault, bool atOnce) { var t = new Task<T>(); Tell(t, () => { if (fault == null) { t.value = value; t.Finish(5); } else t.Fail(fault); }, atOnce); return t; }
        static void Tell(Task t, Action a, bool atOnce) { if (atOnce) a(); else Alarm.Set(0, a); }
        internal static long Ticks(TimeSpan t, string name) { long ms = (long)t.TotalMilliseconds; if (ms < -1 || ms > 4294967294) throw new ArgumentOutOfRangeException(name, "The value needs to translate in milliseconds to -1 (signifying an infinite timeout), 0, or a positive integer less than or equal to the maximum allowed timer duration."); return ms; }
        internal static long Short(TimeSpan t, string name) { long ms = (long)t.TotalMilliseconds; if (ms < -1 || ms > int.MaxValue) throw new ArgumentOutOfRangeException(name); return ms; }
    }
}
namespace System
{
    public interface IAsyncDisposable { ValueTask DisposeAsync(); }
    public class OperationCanceledException : SystemException
    {
        CancellationToken token;
        public OperationCanceledException() : base("The operation was canceled.") { }
        public OperationCanceledException(string message) : base(Alchemy.Kernel.Unsaid(message, "The operation was canceled.")) { }
        public OperationCanceledException(string message, Exception innerException) : base(Alchemy.Kernel.Unsaid(message, "The operation was canceled."), innerException) { }
        public OperationCanceledException(CancellationToken token) : this() { this.token = token; }
        public OperationCanceledException(string message, CancellationToken token) : this(message) { this.token = token; }
        public OperationCanceledException(string message, Exception innerException, CancellationToken token) : this(message, innerException) { this.token = token; }
        public CancellationToken CancellationToken { get { return token; } }
    }
    public class AggregateException : Exception
    {
        readonly Exception[] inner;
        const string Plain = "One or more errors occurred.";
        static string Say(string m, Exception[] e) { if (e == null || e.Length == 0) return m; for (int i = 0; i < e.Length; i++) m = m + (i == 0 ? " (" : " (") + (e[i] == null ? "" : e[i].Message) + ")"; return m; }
        static Exception First(Exception[] e, string name) { if (e == null) throw new ArgumentNullException(name); for (int i = 0; i < e.Length; i++) if (e[i] == null) throw new ArgumentException("An element of innerExceptions was null."); return e.Length == 0 ? null : e[0]; }
        static Exception[] All(IEnumerable<Exception> e) { return e == null ? null : new List<Exception>(e).ToArray(); }
        public AggregateException() : base(Plain) { inner = new Exception[0]; }
        public AggregateException(string message) : base(Alchemy.Kernel.Unsaid(message, "One or more errors occurred.")) { inner = new Exception[0]; }
        public AggregateException(string message, Exception innerException) : base(message + " (" + (innerException == null ? throw new ArgumentNullException("innerException") : innerException.Message) + ")", innerException) { inner = new[] { innerException }; }
        public AggregateException(params Exception[] innerExceptions) : this(Plain, innerExceptions) { }
        public AggregateException(IEnumerable<Exception> innerExceptions) : this(Plain, All(innerExceptions)) { }
        public AggregateException(string message, IEnumerable<Exception> innerExceptions) : this(message, All(innerExceptions)) { }
        public AggregateException(string message, params Exception[] innerExceptions) : base(Say(message, innerExceptions), First(innerExceptions, "innerExceptions")) { inner = new List<Exception>(innerExceptions).ToArray(); }
        public System.Collections.ObjectModel.ReadOnlyCollection<Exception> InnerExceptions { get { return new System.Collections.ObjectModel.ReadOnlyCollection<Exception>(inner); } }
        public AggregateException Flatten()
        {
            var flat = new List<Exception>(); var wait = new List<AggregateException> { this };
            for (int k = 0; k < wait.Count; k++) foreach (Exception e in wait[k].inner) if (e is AggregateException) wait.Add((AggregateException)e); else flat.Add(e);
            return new AggregateException(Plain, flat.ToArray());
        }
        public void Handle(Func<Exception, bool> predicate)
        {
            Kernel.Need(predicate, "predicate"); List<Exception> left = null;
            foreach (Exception e in inner) if (!predicate(e)) { if (left == null) left = new List<Exception>(); left.Add(e); }
            if (left != null) throw new AggregateException(Message, left.ToArray());
        }
        public override string ToString()
        {
            string s = GetType().ToString() + ": " + Message; if (InnerException != null) s += "\n ---> " + InnerException.ToString() + "\n   --- End of inner exception stack trace ---";
            for (int i = 0; i < inner.Length; i++) if (inner[i] != InnerException) s += "\n ---> (Inner Exception #" + i + ") " + inner[i].ToString() + "<---\n";
            return s;
        }
        public override Exception GetBaseException() { Exception e = this; while (e is AggregateException && ((AggregateException)e).inner.Length == 1) e = e.InnerException; return e; }
    }
}
namespace System.Collections.ObjectModel
{
    public class ReadOnlyCollection<T> : IList<T>, IReadOnlyList<T>
    {
        readonly IList<T> list;
        public ReadOnlyCollection(IList<T> list) { Kernel.Need(list, "list"); this.list = list; }
        static Exception No() { return new NotSupportedException("Collection is read-only."); }
        public static ReadOnlyCollection<T> Empty { get { return new ReadOnlyCollection<T>(new T[0]); } }
        protected IList<T> Items { get { return list; } }
        public int Count { get { return list.Count; } }
        public T this[int index] { get { return list[index]; } }
        T IList<T>.this[int index] { get { return list[index]; } set { throw No(); } }
        public bool Contains(T value) { return list.Contains(value); }
        public int IndexOf(T value) { return list.IndexOf(value); }
        public void CopyTo(T[] array, int index) { list.CopyTo(array, index); }
        public IEnumerator<T> GetEnumerator() { return list.GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return list.GetEnumerator(); }
        bool ICollection<T>.IsReadOnly { get { return true; } }
        void ICollection<T>.Add(T value) { throw No(); }
        void ICollection<T>.Clear() { throw No(); }
        bool ICollection<T>.Remove(T value) { throw No(); }
        void IList<T>.Insert(int index, T value) { throw No(); }
        void IList<T>.RemoveAt(int index) { throw No(); }
    }
}
namespace System.Collections.Generic
{
    public interface IAsyncEnumerable<out T> { IAsyncEnumerator<T> GetAsyncEnumerator(CancellationToken cancellationToken = default(CancellationToken)); }
    public interface IAsyncEnumerator<out T> : IAsyncDisposable { ValueTask<bool> MoveNextAsync(); T Current { get; } }
}
namespace System.Runtime.ExceptionServices
{
    public sealed class ExceptionDispatchInfo
    {
        readonly Exception e; ExceptionDispatchInfo(Exception e) { this.e = e; }
        public static ExceptionDispatchInfo Capture(Exception source) { Kernel.Need(source, "source"); return new ExceptionDispatchInfo(source); }
        public Exception SourceException { get { return e; } }
        public void Throw() { throw e; }
        public static void Throw(Exception source) { Kernel.Need(source, "source"); throw source; }
    }
}
namespace System.Threading
{
    public struct CancellationToken : IEquatable<CancellationToken>
    {
        internal readonly CancellationTokenSource source;
        internal CancellationToken(CancellationTokenSource s) { source = s; }
        public CancellationToken(bool canceled) { source = canceled ? CancellationTokenSource.Done : null; }
        public static CancellationToken None { get { return default(CancellationToken); } }
        public bool IsCancellationRequested { get { return source != null && source.canceled; } }
        public bool CanBeCanceled { get { return source != null; } }
        public void ThrowIfCancellationRequested() { if (IsCancellationRequested) throw new OperationCanceledException(this); }
        public WaitHandle WaitHandle { get { return (source ?? new CancellationTokenSource()).Handle; } }
        CancellationTokenRegistration Add(Action<object, CancellationToken> f, object s) { return source == null ? default(CancellationTokenRegistration) : source.Add(f, s); }
        public CancellationTokenRegistration Register(Action callback) { Kernel.Need(callback, "callback"); return Add((o, c) => callback(), null); }
        public CancellationTokenRegistration Register(Action callback, bool useSynchronizationContext) { return Register(callback); }
        public CancellationTokenRegistration Register(Action<object> callback, object state) { Kernel.Need(callback, "callback"); return Add((o, c) => callback(o), state); }
        public CancellationTokenRegistration Register(Action<object, CancellationToken> callback, object state) { Kernel.Need(callback, "callback"); return Add(callback, state); }
        public CancellationTokenRegistration UnsafeRegister(Action<object> callback, object state) { return Register(callback, state); }
        public bool Equals(CancellationToken other) { return source == other.source; }
        public override bool Equals(object other) { return other is CancellationToken && Equals((CancellationToken)other); }
        public override int GetHashCode() { return source == null ? 0 : source.GetHashCode(); }
        public static bool operator ==(CancellationToken left, CancellationToken right) { return left.source == right.source; }
        public static bool operator !=(CancellationToken left, CancellationToken right) { return left.source != right.source; }
    }
    public struct CancellationTokenRegistration : IDisposable, IAsyncDisposable
    {
        internal CancellationTokenSource source; internal CancellationTokenSource.Call call;
        public CancellationToken Token { get { return new CancellationToken(source); } }
        public bool Unregister() { return source != null && source.calls.Remove(call); }
        public void Dispose() { Unregister(); }
        public ValueTask DisposeAsync() { Unregister(); return default(ValueTask); }
    }
    public class CancellationTokenSource : IDisposable
    {
        internal class Call { internal Action<object, CancellationToken> f; internal object state; }
        static CancellationTokenSource done; internal static CancellationTokenSource Done { get { if (done == null) done = new CancellationTokenSource { canceled = true }; return done; } }
        internal bool canceled; bool disposed; internal List<Call> calls = new List<Call>(); Alarm alarm; ManualResetEvent handle; List<CancellationTokenRegistration> links;
        public CancellationTokenSource() { }
        public CancellationTokenSource(int millisecondsDelay) { if (millisecondsDelay < -1) throw new ArgumentOutOfRangeException("millisecondsDelay"); After(millisecondsDelay); }
        public CancellationTokenSource(TimeSpan delay) { long ms = (long)delay.TotalMilliseconds; if (ms < -1 || ms > 4294967294) throw new ArgumentOutOfRangeException("delay"); After(ms); }
        void Live() { if (disposed) throw new ObjectDisposedException(null, "The CancellationTokenSource has been disposed."); }
        public bool IsCancellationRequested { get { return canceled; } }
        public CancellationToken Token { get { Live(); return new CancellationToken(this); } }
        internal WaitHandle Handle { get { Live(); if (handle == null) handle = new ManualResetEvent(canceled); return handle; } }
        internal CancellationTokenRegistration Add(Action<object, CancellationToken> f, object s)
        {
            if (canceled) { f(s, new CancellationToken(this)); return default(CancellationTokenRegistration); }
            if (disposed) return default(CancellationTokenRegistration);
            var c = new Call { f = f, state = s }; calls.Add(c); return new CancellationTokenRegistration { source = this, call = c };
        }
        public void Cancel() { Cancel(false); }
        public void Cancel(bool throwOnFirstException) { Live(); Now(throwOnFirstException); }
        public Task CancelAsync() { Live(); if (canceled) return Task.CompletedTask; canceled = true; return Task.Run(() => { canceled = false; Now(false); }); }
        void Now(bool first)
        {
            if (canceled) return;
            canceled = true; if (alarm != null) alarm.Stop(); if (handle != null) handle.Set();
            List<Exception> bad = null;
            while (calls.Count > 0)                    // the last that came is the first that is called
            {
                Call c = calls[calls.Count - 1]; calls.RemoveAt(calls.Count - 1);
                try { c.f(c.state, new CancellationToken(this)); } catch (Exception e) { if (first) { calls.Clear(); throw; } if (bad == null) bad = new List<Exception>(); bad.Add(e); }
            }
            if (bad != null) throw new AggregateException(bad.ToArray());
        }
        public void CancelAfter(int millisecondsDelay) { Live(); if (millisecondsDelay < -1) throw new ArgumentOutOfRangeException("millisecondsDelay"); After(millisecondsDelay); }
        public void CancelAfter(TimeSpan delay) { long ms = (long)delay.TotalMilliseconds; if (ms < -1 || ms > 4294967294) throw new ArgumentOutOfRangeException("delay"); Live(); After(ms); }
        void After(long ms) { if (canceled) return; if (alarm != null) alarm.Stop(); alarm = null; if (ms == 0 ) { if (calls.Count == 0) { canceled = true; if (handle != null) handle.Set(); return; } } if (ms >= 0) alarm = Alarm.Set(ms, () => Now(false)); }
        public bool TryReset() { Live(); if (canceled) return false; if (alarm != null) alarm.Stop(); alarm = null; calls.Clear(); return true; }
        public void Dispose() { Dispose(true); }
        protected virtual void Dispose(bool disposing) { if (disposed) return; disposed = true; if (alarm != null) alarm.Stop(); if (links != null) foreach (var r in links) r.Unregister(); if (!canceled) calls.Clear(); }
        public static CancellationTokenSource CreateLinkedTokenSource(CancellationToken token) { return CreateLinkedTokenSource(new[] { token }); }
        public static CancellationTokenSource CreateLinkedTokenSource(CancellationToken token1, CancellationToken token2) { return CreateLinkedTokenSource(new[] { token1, token2 }); }
        public static CancellationTokenSource CreateLinkedTokenSource(ReadOnlySpan<CancellationToken> tokens) { return CreateLinkedTokenSource(tokens.ToArray()); }
        public static CancellationTokenSource CreateLinkedTokenSource(params CancellationToken[] tokens)
        {
            Kernel.Need(tokens, "tokens"); if (tokens.Length == 0) throw new ArgumentException("No tokens were supplied.");
            var s = new CancellationTokenSource { links = new List<CancellationTokenRegistration>() };
            foreach (var t in tokens) if (t.CanBeCanceled) s.links.Add(t.Register(() => s.Now(false)));
            return s;
        }
    }
}
namespace System.Threading.Tasks
{
    public class TaskCanceledException : OperationCanceledException
    {
        readonly Task task;
        public TaskCanceledException() : base("A task was canceled.") { }
        public TaskCanceledException(string message) : base(Alchemy.Kernel.Unsaid(message, "A task was canceled.")) { }
        public TaskCanceledException(string message, Exception innerException) : base(Alchemy.Kernel.Unsaid(message, "A task was canceled."), innerException) { }
        public TaskCanceledException(string message, Exception innerException, CancellationToken token) : base(Alchemy.Kernel.Unsaid(message, "A task was canceled."), innerException, token) { }
        public TaskCanceledException(Task task) : base("A task was canceled.", task != null ? task.token : default(CancellationToken)) { this.task = task; }
        public Task Task { get { return task; } }
    }
    // One scheduler: that of the pool.
    public abstract class TaskScheduler
    {
        sealed class Pool : TaskScheduler { }
        static readonly TaskScheduler pool = new Pool();
        internal TaskScheduler() { }
        public static TaskScheduler Default { get { return pool; } }
        public static TaskScheduler Current { get { return pool; } }
        public int Id { get { return 1; } }
        public static TaskScheduler FromCurrentSynchronizationContext() { throw new InvalidOperationException("The current SynchronizationContext may not be used as a TaskScheduler."); }
    }
    public class Task : IDisposable, Work
    {
        // status: as TaskStatus.  body: what it does, for a task that has something to do; then the number of its place in the pool.
        internal int status = 1; internal Exception[] faults; internal CancellationToken token; internal Exception why; internal Action body; internal object box;
        object state; List<Action> next; Flow flow; int id; int options; CancellationTokenRegistration watch;
        static int ids; static Task done; [ThreadStatic] static Task current;
        internal Task() { }
        internal Task(Action a, object s, CancellationToken c, int o) { body = a; state = s; token = c; options = o; status = 0; if (c.IsCancellationRequested) Cancel(c, null); else if (c.CanBeCanceled) watch = c.Register(() => { if (status < 3) Cancel(token, null); }); }
        static Action Need(object f, string name, Action a) { if (f == null) throw new ArgumentNullException(name); return a; }
        internal static int Options(TaskCreationOptions o) { if (((int)o & 4) != 0) Kernel.Refuse("TaskCreationOptions.AttachedToParent", "A task whose parent waits for it is not modelled."); return (int)o; }
        public Task(Action action) : this(Need(action, "action", action), null, default(CancellationToken), 0) { }
        public Task(Action action, CancellationToken cancellationToken) : this(Need(action, "action", action), null, cancellationToken, 0) { }
        public Task(Action action, TaskCreationOptions creationOptions) : this(Need(action, "action", action), null, default(CancellationToken), Options(creationOptions)) { }
        public Task(Action action, CancellationToken cancellationToken, TaskCreationOptions creationOptions) : this(Need(action, "action", action), null, cancellationToken, Options(creationOptions)) { }
        public Task(Action<object> action, object state) : this(Need(action, "action", () => action(state)), state, default(CancellationToken), 0) { }
        public Task(Action<object> action, object state, CancellationToken cancellationToken) : this(Need(action, "action", () => action(state)), state, cancellationToken, 0) { }
        public Task(Action<object> action, object state, TaskCreationOptions creationOptions) : this(Need(action, "action", () => action(state)), state, default(CancellationToken), Options(creationOptions)) { }
        public Task(Action<object> action, object state, CancellationToken cancellationToken, TaskCreationOptions creationOptions) : this(Need(action, "action", () => action(state)), state, cancellationToken, Options(creationOptions)) { }

        // ---- its state ----
        public int Id { get { if (id == 0) id = ++ids; return id; } }
        public static int? CurrentId { get { return current == null ? (int?)null : current.Id; } }
        public TaskStatus Status { get { return (TaskStatus)status; } }
        public bool IsCompleted { get { if (status < 5) { Kernel.Ask(); return status >= 5; } return true; } }
        public bool IsCompletedSuccessfully { get { return status == 5; } }
        public bool IsCanceled { get { return status == 6; } }
        public bool IsFaulted { get { return status == 7; } }
        public AggregateException Exception { get { return status == 7 ? new AggregateException(faults) : null; } }
        public object AsyncState { get { return state; } }
        internal void Keep(object s) { state = s; }
        public TaskCreationOptions CreationOptions { get { return (TaskCreationOptions)options; } }
        public void Dispose() { Dispose(true); }
        protected virtual void Dispose(bool disposing) { if (status < 5) throw new InvalidOperationException("A task may only be disposed if it is in a completion state (RanToCompletion, Faulted or Canceled)."); }
        public static Task CompletedTask { get { if (done == null) done = new Task { status = 5 }; return done; } }

        // ---- its end ----
        internal void Finish(int s)
        {
            status = s; body = null; box = null; watch.Unregister();
            List<Action> n = next; next = null;
            Kernel.Wake(this, true);
            if (n != null) for (int i = 0; i < n.Count; i++) n[i]();
        }
        internal void Later() { if (next != null) for (int i = 0; i < next.Count; i++) { Action a = next[i]; next[i] = () => ThreadPool.Add(new Job(a, null)); } }      // RunContinuationsAsynchronously
        internal void Fail(Exception e) { faults = new[] { e }; Finish(7); }
        internal void Fail(Exception[] e) { faults = e; Finish(7); }
        internal void Cancel(CancellationToken c, Exception e) { token = c; why = e; Finish(6); }
        internal void Then(Action a) { if (status >= 5) { a(); return; } if (next == null) next = new List<Action>(); next.Add(a); }
        internal void Back(Action a) { if (next != null) next.Remove(a); }
        internal void Like(Task t) { if (t.status == 7) Fail(t.faults); else Cancel(t.token, t.why); }      // ends as t did, which has no yield
        internal Exception Fault() { return status == 7 ? faults[0] : why ?? new TaskCanceledException(this); }
        internal AggregateException Faults() { return status == 7 ? new AggregateException(faults) : new AggregateException(new Exception[] { new TaskCanceledException(this) }); }

        // ---- its work ----
        void Work.Run() { Execute(); }
        internal void Execute()
        {
            if (status >= 3) return;
            watch.Unregister(); status = 3; Task before = current; current = this;
            Exception bad = null; try { Flow.With(flow, body); } catch (Exception e) { bad = e; }
            current = before;
            if (bad == null) Finish(5);
            else { var o = bad as OperationCanceledException; if (o != null && token.IsCancellationRequested && o.CancellationToken == token) Cancel(token, null); else Fail(bad); }
        }
        internal Task Go() { if (status == 0) { status = 2; flow = Flow.Now; if ((options & 2) != 0) Thread.Own(this); else ThreadPool.Add(this); } return this; }
        public void Start()
        {
            if (status >= 5) throw new InvalidOperationException("Start may not be called on a task that has completed.");
            if (body == null) throw new InvalidOperationException("Start may not be called on a promise-style task.");
            if (status != 0) throw new InvalidOperationException("Start may not be called on a task that was already started.");
            Go();
        }
        public void Start(TaskScheduler scheduler) { Kernel.Need(scheduler, "scheduler"); Start(); }
        public void RunSynchronously()
        {
            if (status >= 5) throw new InvalidOperationException("RunSynchronously may not be called on a task that has already completed.");
            if (body == null) throw new InvalidOperationException("RunSynchronously may not be called on a task not bound to a delegate, such as the task returned from an asynchronous method.");
            if (status != 0) throw new InvalidOperationException("RunSynchronously may not be called on a task that was already started.");
            flow = Flow.Now; status = 2; Execute();
        }
        public static Task Run(Action action) { return new Task(action).Go(); }
        public static Task Run(Action action, CancellationToken cancellationToken) { return new Task(action, cancellationToken).Go(); }
        public static Task<TResult> Run<TResult>(Func<TResult> function) { return Run(function, default(CancellationToken)); }
        public static Task<TResult> Run<TResult>(Func<TResult> function, CancellationToken cancellationToken) { Kernel.Need(function, "function"); var t = new Task<TResult>(function, cancellationToken); t.Go(); return t; }
        public static Task Run(Func<Task> function) { return Run(function, default(CancellationToken)); }
        public static Task Run(Func<Task> function, CancellationToken cancellationToken) { Kernel.Need(function, "function"); return Run<Task>(function, cancellationToken).Open(true); }
        public static Task<TResult> Run<TResult>(Func<Task<TResult>> function) { return Run(function, default(CancellationToken)); }
        public static Task<TResult> Run<TResult>(Func<Task<TResult>> function, CancellationToken cancellationToken) { Kernel.Need(function, "function"); return Run<Task<TResult>>(function, cancellationToken).Open(true); }

        // ---- waiting ----
        static void Limit(int ms) { if (ms < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout"); }
        internal bool Stay(long ms, CancellationToken c)
        {
            if (status >= 5) return true;
            c.ThrowIfCancellationRequested();
            if (ms == 0) { Kernel.Ask(); return status >= 5; }
            long end = Kernel.Clock() + ms * 10000; var r = c.Register(() => Kernel.Wake(this, true));
            while (status < 5)
            {
                if (ms < 0) Kernel.Block(this, -1);
                else { long left = end - Kernel.Clock(); if (left <= 0 || !Kernel.Block(this, left)) break; }
                if (status < 5) c.ThrowIfCancellationRequested();
            }
            r.Unregister(); return status >= 5;
        }
        internal bool Check() { if (status != 5) throw Faults(); return true; }
        public void Wait() { Stay(-1, default(CancellationToken)); Check(); }
        public bool Wait(int millisecondsTimeout) { Limit(millisecondsTimeout); return Stay(millisecondsTimeout, default(CancellationToken)) && Check(); }
        public bool Wait(TimeSpan timeout) { return Stay(Outside.Short(timeout, "timeout"), default(CancellationToken)) && Check(); }
        public void Wait(CancellationToken cancellationToken) { Stay(-1, cancellationToken); Check(); }
        public bool Wait(int millisecondsTimeout, CancellationToken cancellationToken) { Limit(millisecondsTimeout); return Stay(millisecondsTimeout, cancellationToken) && Check(); }
        static Task[] Listed(IEnumerable<Task> tasks, bool some)
        {
            Kernel.Need(tasks, "tasks"); Task[] a = new List<Task>(tasks).ToArray();
            if (some && a.Length == 0) throw new ArgumentException("The tasks argument contains no tasks.", "tasks");
            foreach (Task t in a) if (t == null) throw new ArgumentException("The tasks argument included a null value.", "tasks");
            return a;
        }
        static Task[] Given(Task[] tasks)
        {
            Kernel.Need(tasks, "tasks"); foreach (Task t in tasks) if (t == null) throw new ArgumentException("The tasks array included at least one null element.", "tasks");
            return tasks;
        }
        public static void WaitAll(params Task[] tasks) { WaitAll(tasks, -1, default(CancellationToken)); }
        public static void WaitAll(ReadOnlySpan<Task> tasks) { WaitAll(tasks.ToArray(), -1, default(CancellationToken)); }      // ReadOnlySpan: .NET 9 (dev31)
        public static void WaitAll(Task[] tasks, CancellationToken cancellationToken) { WaitAll(tasks, -1, cancellationToken); }
        public static bool WaitAll(Task[] tasks, int millisecondsTimeout) { return WaitAll(tasks, millisecondsTimeout, default(CancellationToken)); }
        public static bool WaitAll(Task[] tasks, TimeSpan timeout) { return WaitAll(tasks, (int)Outside.Short(timeout, "timeout"), default(CancellationToken)); }
        public static bool WaitAll(Task[] tasks, int millisecondsTimeout, CancellationToken cancellationToken)
        {
            Kernel.Need(tasks, "tasks"); Limit(millisecondsTimeout); Given(tasks);
            long end = Kernel.Clock() + millisecondsTimeout * 10000L;
            foreach (Task t in tasks) { long left = millisecondsTimeout < 0 ? -1 : Math.Max(0, (end - Kernel.Clock() + 9999) / 10000); if (!t.Stay(left, cancellationToken)) return false; }
            List<Exception> bad = null;
            foreach (Task t in tasks) if (t.status != 5) { if (bad == null) bad = new List<Exception>(); if (t.status == 7) bad.AddRange(t.faults); else bad.Add(new TaskCanceledException(t)); }
            if (bad != null) throw new AggregateException(bad.ToArray());
            return true;
        }
        public static int WaitAny(params Task[] tasks) { return WaitAny(tasks, -1, default(CancellationToken)); }
        public static int WaitAny(Task[] tasks, int millisecondsTimeout) { return WaitAny(tasks, millisecondsTimeout, default(CancellationToken)); }
        public static int WaitAny(Task[] tasks, TimeSpan timeout) { return WaitAny(tasks, (int)Outside.Short(timeout, "timeout"), default(CancellationToken)); }
        public static int WaitAny(Task[] tasks, CancellationToken cancellationToken) { return WaitAny(tasks, -1, cancellationToken); }
        public static int WaitAny(Task[] tasks, int millisecondsTimeout, CancellationToken cancellationToken)
        {
            Kernel.Need(tasks, "tasks"); Limit(millisecondsTimeout); cancellationToken.ThrowIfCancellationRequested(); Given(tasks);
            if (tasks.Length == 0) return -1;
            Task<Task> first = First(tasks);
            if (!first.Stay(millisecondsTimeout, cancellationToken)) return -1;
            return Array.IndexOf<Task>(tasks, first.value);
        }

        // ---- of several tasks ----
        static Task<Task> First(Task[] a)
        {
            var r = new Task<Task>(); foreach (Task t in a) if (t.status >= 5) { r.value = t; r.Finish(5); return r; }
            var back = new Action[a.Length];
            for (int i = 0; i < a.Length; i++) { Task t = a[i]; back[i] = () => { if (r.status >= 5) return; for (int k = 0; k < a.Length; k++) if (a[k] != t) a[k].Back(back[k]); r.value = t; r.Finish(5); }; }
            for (int i = 0; i < a.Length; i++) a[i].Then(back[i]);
            return r;
        }
        public static Task<Task> WhenAny(params Task[] tasks) { return First(Listed(tasks, true)); }
        public static Task<Task> WhenAny(ReadOnlySpan<Task> tasks) { return First(Listed(tasks.ToArray(), true)); }
        public static Task<Task<TResult>> WhenAny<TResult>(ReadOnlySpan<Task<TResult>> tasks) { return As<TResult>(First(Listed(tasks.ToArray(), true))); }
        public static Task<Task> WhenAny(Task task1, Task task2) { Kernel.Need(task1, "task1"); Kernel.Need(task2, "task2"); return First(new[] { task1, task2 }); }
        public static Task<Task> WhenAny(IEnumerable<Task> tasks) { return First(Listed(tasks, true)); }
        static Task<Task<T>> As<T>(Task<Task> t) { var r = new Task<Task<T>>(); t.Then(() => { r.value = (Task<T>)t.value; r.Finish(5); }); return r; }
        public static Task<Task<TResult>> WhenAny<TResult>(params Task<TResult>[] tasks) { return As<TResult>(First(Listed(tasks, true))); }
        public static Task<Task<TResult>> WhenAny<TResult>(Task<TResult> task1, Task<TResult> task2) { Kernel.Need(task1, "task1"); Kernel.Need(task2, "task2"); return As<TResult>(First(new Task[] { task1, task2 })); }
        public static Task<Task<TResult>> WhenAny<TResult>(IEnumerable<Task<TResult>> tasks) { return As<TResult>(First(Listed(tasks, true))); }
        // ready: gives the yield when all went well.  order: the faults stand in the order of the tasks, else in that of their ends
        static void All(Task r, Task[] a, bool order, Action ready)
        {
            int left = a.Length; var bad = new List<Task>();
            Action end = () =>
            {
                if (order) { bad.Clear(); foreach (Task t in a) if (t.status != 5) bad.Add(t); }
                List<Exception> e = null; Task c = null;
                foreach (Task t in bad) if (t.status == 7) { if (e == null) e = new List<Exception>(); e.AddRange(t.faults); } else if (c == null) c = t;
                if (e != null) r.Fail(e.ToArray()); else if (c != null) r.Cancel(c.token, c.why); else { if (ready != null) ready(); r.Finish(5); }
            };
            if (left == 0) { end(); return; }
            foreach (Task t in a) { Task one = t; one.Then(() => { if (one.status != 5) bad.Add(one); if (--left == 0) end(); }); }
        }
        public static Task WhenAll(params Task[] tasks) { var r = new Task(); All(r, Listed(tasks, false), false, null); return r; }
        public static Task WhenAll(ReadOnlySpan<Task> tasks) { return WhenAll(tasks.ToArray()); }
        public static Task<TResult[]> WhenAll<TResult>(ReadOnlySpan<Task<TResult>> tasks) { return Every(tasks.ToArray()); }
        public static Task WhenAll(IEnumerable<Task> tasks) { var r = new Task(); All(r, Listed(tasks, false), false, null); return r; }
        public static Task<TResult[]> WhenAll<TResult>(params Task<TResult>[] tasks) { return Every(tasks); }
        public static Task<TResult[]> WhenAll<TResult>(IEnumerable<Task<TResult>> tasks) { return Every(tasks); }
        static Task<T[]> Every<T>(IEnumerable<Task<T>> tasks)
        {
            Kernel.Need(tasks, "tasks"); var a = new List<Task<T>>(tasks).ToArray(); var b = new Task[a.Length]; for (int i = 0; i < a.Length; i++) b[i] = a[i];
            Listed(b, false); var r = new Task<T[]>();
            All(r, b, true, () => { var v = new T[a.Length]; for (int i = 0; i < a.Length; i++) v[i] = a[i].value; r.value = v; });
            return r;
        }

        // ---- made complete, or complete after a time ----
        public static Task<TResult> FromResult<TResult>(TResult result) { var t = new Task<TResult>(); t.value = result; t.status = 5; return t; }
        public static Task FromException(Exception exception) { Kernel.Need(exception, "exception"); var t = new Task(); t.Fail(exception); return t; }
        public static Task<TResult> FromException<TResult>(Exception exception) { Kernel.Need(exception, "exception"); var t = new Task<TResult>(); t.Fail(exception); return t; }
        static void Asked(CancellationToken c) { if (!c.IsCancellationRequested) throw new ArgumentOutOfRangeException("cancellationToken"); }
        public static Task FromCanceled(CancellationToken cancellationToken) { Asked(cancellationToken); var t = new Task(); t.Cancel(cancellationToken, null); return t; }
        public static Task<TResult> FromCanceled<TResult>(CancellationToken cancellationToken) { Asked(cancellationToken); var t = new Task<TResult>(); t.Cancel(cancellationToken, null); return t; }
        public static Task Delay(int millisecondsDelay) { return Delay(millisecondsDelay, default(CancellationToken)); }
        public static Task Delay(TimeSpan delay) { return After(Outside.Ticks(delay, "delay"), default(CancellationToken)); }
        public static Task Delay(TimeSpan delay, CancellationToken cancellationToken) { return After(Outside.Ticks(delay, "delay"), cancellationToken); }
        public static Task Delay(int millisecondsDelay, CancellationToken cancellationToken) { if (millisecondsDelay < -1) throw new ArgumentOutOfRangeException("millisecondsDelay", "The value needs to be either -1 (signifying an infinite timeout), 0 or a positive integer."); return After(millisecondsDelay, cancellationToken); }
        static Task After(long ms, CancellationToken c)
        {
            if (c.IsCancellationRequested) return FromCanceled(c); if (ms == 0) return CompletedTask;
            var t = new Task(); Alarm a = ms < 0 ? null : Alarm.Set(ms, () => t.Finish(5));
            if (c.CanBeCanceled) t.watch = c.Register(() => { if (a != null) a.Stop(); if (t.status < 5) t.Cancel(c, null); });
            return t;
        }
        public static YieldAwaitable Yield() { return new YieldAwaitable(); }
        internal void Race(Task r, long ms, CancellationToken c, Action ready)
        {
            Alarm a = null; var w = default(CancellationTokenRegistration);
            Then(() => { if (r.status >= 5) return; if (a != null) a.Stop(); w.Unregister(); if (status == 5) { if (ready != null) ready(); r.Finish(5); } else r.Like(this); });
            if (r.status >= 5) return;
            if (ms >= 0) a = Alarm.Set(ms, () => { if (r.status < 5) { w.Unregister(); r.Fail(new TimeoutException()); } });
            w = c.Register(() => { if (r.status < 5) { if (a != null) a.Stop(); r.Cancel(c, null); } });
        }
        public Task WaitAsync(CancellationToken cancellationToken) { return WaitAsync(new TimeSpan(-10000), cancellationToken); }
        public Task WaitAsync(TimeSpan timeout) { return WaitAsync(timeout, default(CancellationToken)); }
        public Task WaitAsync(TimeSpan timeout, CancellationToken cancellationToken) { long ms = Outside.Ticks(timeout, "timeout"); if (status >= 5 || (ms < 0 && !cancellationToken.CanBeCanceled)) return this; if (cancellationToken.IsCancellationRequested) return FromCanceled(cancellationToken); if (ms == 0) return FromException(new TimeoutException()); var r = new Task(); Race(r, ms, cancellationToken, null); return r; }

        // ---- what goes on after it ----
        internal Task After(Task r, CancellationToken c, TaskContinuationOptions o)
        {
            int k = (int)o; if ((k & 4) != 0) Kernel.Refuse("TaskContinuationOptions.AttachedToParent", "A task whose parent waits for it is not modelled.");
            if ((k & 0x70000) == 0x70000) throw new ArgumentOutOfRangeException("continuationOptions", "The specified TaskContinuationOptions excluded all continuation kinds.");
            if (r.status >= 5) return r;
            r.status = 1; r.flow = Flow.Now;
            Action go = () =>
            {
                if (r.status >= 5) return;
                int not = status == 5 ? 0x10000 : status == 7 ? 0x20000 : 0x40000;
                if ((k & not) != 0) { r.Cancel(c, null); return; }
                if ((k & 0x80000) != 0) { r.status = 2; r.Execute(); } else { r.status = 2; ThreadPool.Add(r); }
            };
            Then(go); return r;
        }
        internal static Task Next(Action a, object state, CancellationToken c) { return new Task(a, state, c, 0); }
        internal static Task<R> Next<R>(Func<R> f, object state, CancellationToken c) { var t = new Task<R>(f, c); t.Keep(state); return t; }
        const TaskContinuationOptions Any = TaskContinuationOptions.None;
        public Task ContinueWith(Action<Task> continuationAction) { return ContinueWith(continuationAction, default(CancellationToken), Any, TaskScheduler.Default); }
        public Task ContinueWith(Action<Task> continuationAction, CancellationToken cancellationToken) { return ContinueWith(continuationAction, cancellationToken, Any, TaskScheduler.Default); }
        public Task ContinueWith(Action<Task> continuationAction, TaskContinuationOptions continuationOptions) { return ContinueWith(continuationAction, default(CancellationToken), continuationOptions, TaskScheduler.Default); }
        public Task ContinueWith(Action<Task> continuationAction, TaskScheduler scheduler) { return ContinueWith(continuationAction, default(CancellationToken), Any, scheduler); }
        public Task ContinueWith(Action<Task> continuationAction, CancellationToken cancellationToken, TaskContinuationOptions continuationOptions, TaskScheduler scheduler) { Kernel.Need(continuationAction, "continuationAction"); Kernel.Need(scheduler, "scheduler"); return After(Next(() => continuationAction(this), null, cancellationToken), cancellationToken, continuationOptions); }
        public Task ContinueWith(Action<Task, object> continuationAction, object state) { Kernel.Need(continuationAction, "continuationAction"); return After(Next(() => continuationAction(this, state), state, default(CancellationToken)), default(CancellationToken), Any); }
        public Task<TResult> ContinueWith<TResult>(Func<Task, TResult> continuationFunction) { return ContinueWith(continuationFunction, default(CancellationToken), Any, TaskScheduler.Default); }
        public Task<TResult> ContinueWith<TResult>(Func<Task, TResult> continuationFunction, CancellationToken cancellationToken) { return ContinueWith(continuationFunction, cancellationToken, Any, TaskScheduler.Default); }
        public Task<TResult> ContinueWith<TResult>(Func<Task, TResult> continuationFunction, TaskContinuationOptions continuationOptions) { return ContinueWith(continuationFunction, default(CancellationToken), continuationOptions, TaskScheduler.Default); }
        public Task<TResult> ContinueWith<TResult>(Func<Task, TResult> continuationFunction, TaskScheduler scheduler) { return ContinueWith(continuationFunction, default(CancellationToken), Any, scheduler); }
        public Task<TResult> ContinueWith<TResult>(Func<Task, TResult> continuationFunction, CancellationToken cancellationToken, TaskContinuationOptions continuationOptions, TaskScheduler scheduler) { Kernel.Need(continuationFunction, "continuationFunction"); Kernel.Need(scheduler, "scheduler"); return (Task<TResult>)After(Next(() => continuationFunction(this), null, cancellationToken), cancellationToken, continuationOptions); }
        public Task<TResult> ContinueWith<TResult>(Func<Task, object, TResult> continuationFunction, object state) { Kernel.Need(continuationFunction, "continuationFunction"); return (Task<TResult>)After(Next(() => continuationFunction(this, state), state, default(CancellationToken)), default(CancellationToken), Any); }

        // ---- await ----
        public TaskAwaiter GetAwaiter() { return new TaskAwaiter(this); }
        public ConfiguredTaskAwaitable ConfigureAwait(bool continueOnCapturedContext) { return new ConfiguredTaskAwaitable(this, 0); }
        public ConfiguredTaskAwaitable ConfigureAwait(ConfigureAwaitOptions options) { if (((int)options & ~7) != 0) throw new ArgumentOutOfRangeException("options"); return new ConfiguredTaskAwaitable(this, (int)options); }
        internal void Yielded() { if (status < 5) Stay(-1, default(CancellationToken)); if (status != 5) throw Fault(); }
        internal void OnEnd(Action a) { var f = Flow.Now; if (status >= 5) ThreadPool.Add(new Job(a, f)); else Then(() => Flow.With(f, a)); }
        static readonly TaskFactory factory = new TaskFactory();
        public static TaskFactory Factory { get { return factory; } }
    }
    public class Task<TResult> : Task
    {
        internal TResult value; Func<TResult> f;
        internal Task() { }
        static Func<T> Need<T>(object f, Func<T> g) { if (f == null) throw new ArgumentNullException("action"); return g; }
        Task(Func<TResult> f, object s, CancellationToken c, int o) : base(null, s, c, o) { this.f = f; if (status < 5) body = () => { value = this.f(); this.f = null; }; }
        public Task(Func<TResult> function) : this(Need(function, function), null, default(CancellationToken), 0) { }
        public Task(Func<TResult> function, CancellationToken cancellationToken) : this(Need(function, function), null, cancellationToken, 0) { }
        public Task(Func<TResult> function, TaskCreationOptions creationOptions) : this(Need(function, function), null, default(CancellationToken), Options(creationOptions)) { }
        public Task(Func<TResult> function, CancellationToken cancellationToken, TaskCreationOptions creationOptions) : this(Need(function, function), null, cancellationToken, Options(creationOptions)) { }
        public Task(Func<object, TResult> function, object state) : this(Need(function, () => function(state)), state, default(CancellationToken), 0) { }
        public Task(Func<object, TResult> function, object state, CancellationToken cancellationToken) : this(Need(function, () => function(state)), state, cancellationToken, 0) { }
        public Task(Func<object, TResult> function, object state, CancellationToken cancellationToken, TaskCreationOptions creationOptions) : this(Need(function, () => function(state)), state, cancellationToken, Options(creationOptions)) { }
        public TResult Result { get { if (status < 5) Stay(-1, default(CancellationToken)); if (status != 5) Check(); return value; } }
        public static new TaskFactory<TResult> Factory { get { return new TaskFactory<TResult>(); } }
        public new TaskAwaiter<TResult> GetAwaiter() { return new TaskAwaiter<TResult>(this); }
        public new ConfiguredTaskAwaitable<TResult> ConfigureAwait(bool continueOnCapturedContext) { return new ConfiguredTaskAwaitable<TResult>(this, 0); }
        public new ConfiguredTaskAwaitable<TResult> ConfigureAwait(ConfigureAwaitOptions options) { if (((int)options & ~7) != 0 || ((int)options & 2) != 0) throw new ArgumentOutOfRangeException("options", "TaskConfigureAwaitOptions.SuppressThrowing is not supported on Task<TResult>."); return new ConfiguredTaskAwaitable<TResult>(this, (int)options); }
        public new Task<TResult> WaitAsync(CancellationToken cancellationToken) { return WaitAsync(new TimeSpan(-10000), cancellationToken); }
        public new Task<TResult> WaitAsync(TimeSpan timeout) { return WaitAsync(timeout, default(CancellationToken)); }
        public new Task<TResult> WaitAsync(TimeSpan timeout, CancellationToken cancellationToken) { long ms = Outside.Ticks(timeout, "timeout"); if (status >= 5 || (ms < 0 && !cancellationToken.CanBeCanceled)) return this; if (cancellationToken.IsCancellationRequested) return FromCanceled<TResult>(cancellationToken); if (ms == 0) return FromException<TResult>(new TimeoutException()); var r = new Task<TResult>(); Race(r, ms, cancellationToken, () => r.value = value); return r; }
        const TaskContinuationOptions Any = TaskContinuationOptions.None;
        public Task ContinueWith(Action<Task<TResult>> continuationAction) { return ContinueWith(continuationAction, default(CancellationToken), Any, TaskScheduler.Default); }
        public Task ContinueWith(Action<Task<TResult>> continuationAction, CancellationToken cancellationToken) { return ContinueWith(continuationAction, cancellationToken, Any, TaskScheduler.Default); }
        public Task ContinueWith(Action<Task<TResult>> continuationAction, TaskContinuationOptions continuationOptions) { return ContinueWith(continuationAction, default(CancellationToken), continuationOptions, TaskScheduler.Default); }
        public Task ContinueWith(Action<Task<TResult>> continuationAction, TaskScheduler scheduler) { return ContinueWith(continuationAction, default(CancellationToken), Any, scheduler); }
        public Task ContinueWith(Action<Task<TResult>> continuationAction, CancellationToken cancellationToken, TaskContinuationOptions continuationOptions, TaskScheduler scheduler) { Kernel.Need(continuationAction, "continuationAction"); Kernel.Need(scheduler, "scheduler"); return After(Next(() => continuationAction(this), null, cancellationToken), cancellationToken, continuationOptions); }
        public Task ContinueWith(Action<Task<TResult>, object> continuationAction, object state) { Kernel.Need(continuationAction, "continuationAction"); return After(Next(() => continuationAction(this, state), state, default(CancellationToken)), default(CancellationToken), Any); }
        public Task<TNewResult> ContinueWith<TNewResult>(Func<Task<TResult>, TNewResult> continuationFunction) { return ContinueWith(continuationFunction, default(CancellationToken), Any, TaskScheduler.Default); }
        public Task<TNewResult> ContinueWith<TNewResult>(Func<Task<TResult>, TNewResult> continuationFunction, CancellationToken cancellationToken) { return ContinueWith(continuationFunction, cancellationToken, Any, TaskScheduler.Default); }
        public Task<TNewResult> ContinueWith<TNewResult>(Func<Task<TResult>, TNewResult> continuationFunction, TaskContinuationOptions continuationOptions) { return ContinueWith(continuationFunction, default(CancellationToken), continuationOptions, TaskScheduler.Default); }
        public Task<TNewResult> ContinueWith<TNewResult>(Func<Task<TResult>, TNewResult> continuationFunction, TaskScheduler scheduler) { return ContinueWith(continuationFunction, default(CancellationToken), Any, scheduler); }
        public Task<TNewResult> ContinueWith<TNewResult>(Func<Task<TResult>, TNewResult> continuationFunction, CancellationToken cancellationToken, TaskContinuationOptions continuationOptions, TaskScheduler scheduler) { Kernel.Need(continuationFunction, "continuationFunction"); Kernel.Need(scheduler, "scheduler"); return (Task<TNewResult>)After(Next(() => continuationFunction(this), null, cancellationToken), cancellationToken, continuationOptions); }
        public Task<TNewResult> ContinueWith<TNewResult>(Func<Task<TResult>, object, TNewResult> continuationFunction, object state) { Kernel.Need(continuationFunction, "continuationFunction"); return (Task<TNewResult>)After(Next(() => continuationFunction(this, state), state, default(CancellationToken)), default(CancellationToken), Any); }
    }
    public static class TaskExtensions
    {
        static void Into(Task outer, Task r, bool run, Func<Task> inner, Action ready)
        {
            outer.Then(() =>
            {
                if (outer.status != 5) { if (run && outer.status == 7 && outer.faults[0] is OperationCanceledException) { var o = (OperationCanceledException)outer.faults[0]; r.Cancel(o.CancellationToken, o); } else r.Like(outer); return; }
                Task t = inner(); if (t == null) { r.Cancel(default(CancellationToken), null); return; }
                t.Then(() => { if (t.status == 5) { if (ready != null) ready(); r.Finish(5); } else r.Like(t); });
            });
        }
        internal static Task Open(this Task<Task> task, bool run) { var r = new Task(); Into(task, r, run, () => task.value, null); return r; }
        internal static Task<T> Open<T>(this Task<Task<T>> task, bool run) { var r = new Task<T>(); Into(task, r, run, () => task.value, () => r.value = task.value.value); return r; }
        public static Task Unwrap(this Task<Task> task) { Kernel.Need(task, "task"); return task.Open(false); }
        public static Task<TResult> Unwrap<TResult>(this Task<Task<TResult>> task) { Kernel.Need(task, "task"); return task.Open(false); }
    }
    public class TaskFactory
    {
        readonly CancellationToken token; readonly TaskCreationOptions options;
        public TaskFactory() { }
        public TaskFactory(CancellationToken cancellationToken) { token = cancellationToken; }
        public TaskFactory(TaskCreationOptions creationOptions, TaskContinuationOptions continuationOptions) { options = creationOptions; }
        public CancellationToken CancellationToken { get { return token; } }
        public TaskCreationOptions CreationOptions { get { return options; } }
        public Task StartNew(Action action) { return new Task(action, token, options).Go(); }
        public Task StartNew(Action action, CancellationToken cancellationToken) { return new Task(action, cancellationToken, options).Go(); }
        public Task StartNew(Action action, TaskCreationOptions creationOptions) { return new Task(action, token, creationOptions).Go(); }
        public Task StartNew(Action action, CancellationToken cancellationToken, TaskCreationOptions creationOptions, TaskScheduler scheduler) { Kernel.Need(scheduler, "scheduler"); return new Task(action, cancellationToken, creationOptions).Go(); }
        public Task StartNew(Action<object> action, object state) { return new Task(action, state, token, options).Go(); }
        public Task StartNew(Action<object> action, object state, CancellationToken cancellationToken) { return new Task(action, state, cancellationToken, options).Go(); }
        public Task<TResult> StartNew<TResult>(Func<TResult> function) { Kernel.Need(function, "function"); return (Task<TResult>)new Task<TResult>(function, token, options).Go(); }
        public Task<TResult> StartNew<TResult>(Func<TResult> function, CancellationToken cancellationToken) { Kernel.Need(function, "function"); return (Task<TResult>)new Task<TResult>(function, cancellationToken, options).Go(); }
        public Task<TResult> StartNew<TResult>(Func<TResult> function, TaskCreationOptions creationOptions) { Kernel.Need(function, "function"); return (Task<TResult>)new Task<TResult>(function, token, creationOptions).Go(); }
        public Task<TResult> StartNew<TResult>(Func<TResult> function, CancellationToken cancellationToken, TaskCreationOptions creationOptions, TaskScheduler scheduler) { Kernel.Need(function, "function"); Kernel.Need(scheduler, "scheduler"); return (Task<TResult>)new Task<TResult>(function, cancellationToken, creationOptions).Go(); }
        public Task<TResult> StartNew<TResult>(Func<object, TResult> function, object state) { Kernel.Need(function, "function"); return (Task<TResult>)new Task<TResult>(function, state, token, options).Go(); }
        public Task ContinueWhenAll(Task[] tasks, Action<Task[]> continuationAction) { Kernel.Need(continuationAction, "continuationAction"); return Task.WhenAll(tasks).ContinueWith(t => continuationAction(tasks)); }
        public Task<TResult> ContinueWhenAll<TResult>(Task[] tasks, Func<Task[], TResult> continuationFunction) { Kernel.Need(continuationFunction, "continuationFunction"); return Task.WhenAll(tasks).ContinueWith(t => continuationFunction(tasks)); }
        public Task ContinueWhenAny(Task[] tasks, Action<Task> continuationAction) { Kernel.Need(continuationAction, "continuationAction"); return Task.WhenAny(tasks).ContinueWith(t => continuationAction(t.Result)); }
    }
    public class TaskFactory<TResult>
    {
        public Task<TResult> StartNew(Func<TResult> function) { return Task.Factory.StartNew(function); }
        public Task<TResult> StartNew(Func<TResult> function, CancellationToken cancellationToken) { return Task.Factory.StartNew(function, cancellationToken); }
        public Task<TResult> StartNew(Func<TResult> function, TaskCreationOptions creationOptions) { return Task.Factory.StartNew(function, creationOptions); }
        public Task<TResult> StartNew(Func<object, TResult> function, object state) { return Task.Factory.StartNew(function, state); }
    }
    public class TaskCompletionSource
    {
        readonly Task task = new Task();
        public TaskCompletionSource() { }
        public TaskCompletionSource(object state) { task.Keep(state); }
        public TaskCompletionSource(TaskCreationOptions creationOptions) { later = ((int)creationOptions & 64) != 0; }
        readonly bool later;
        internal static InvalidOperationException Over() { return new InvalidOperationException("An attempt was made to transition a task to a final state when it had already completed."); }
        internal static bool End(Task t, bool later, Action a) { if (t.status >= 5) return false; if (later) t.Later(); a(); return true; }
        internal static Exception[] Listed(IEnumerable<Exception> e) { Kernel.Need(e, "exceptions"); var a = new List<Exception>(e); foreach (Exception x in a) if (x == null) throw new ArgumentException("The exceptions collection included at least one null element.", "exceptions"); if (a.Count == 0) throw new ArgumentException("The exceptions collection was empty.", "exceptions"); return a.ToArray(); }
        public Task Task { get { return task; } }
        public bool TrySetResult() { return End(task, later, () => task.Finish(5)); }
        public bool TrySetException(Exception exception) { Kernel.Need(exception, "exception"); return End(task, later, () => task.Fail(exception)); }
        public bool TrySetException(IEnumerable<Exception> exceptions) { var e = Listed(exceptions); return End(task, later, () => task.Fail(e)); }
        public bool TrySetCanceled() { return TrySetCanceled(default(CancellationToken)); }
        public bool TrySetCanceled(CancellationToken cancellationToken) { return End(task, later, () => task.Cancel(cancellationToken, null)); }
        public void SetResult() { if (!TrySetResult()) throw Over(); }
        public void SetException(Exception exception) { if (!TrySetException(exception)) throw Over(); }
        public void SetException(IEnumerable<Exception> exceptions) { if (!TrySetException(exceptions)) throw Over(); }
        public void SetCanceled() { if (!TrySetCanceled()) throw Over(); }
        public void SetCanceled(CancellationToken cancellationToken) { if (!TrySetCanceled(cancellationToken)) throw Over(); }
    }
    public class TaskCompletionSource<TResult>
    {
        readonly Task<TResult> task = new Task<TResult>(); readonly bool later;
        public TaskCompletionSource() { }
        public TaskCompletionSource(object state) { task.Keep(state); }
        public TaskCompletionSource(TaskCreationOptions creationOptions) { later = ((int)creationOptions & 64) != 0; }
        public Task<TResult> Task { get { return task; } }
        public bool TrySetResult(TResult result) { return TaskCompletionSource.End(task, later, () => { task.value = result; task.Finish(5); }); }
        public bool TrySetException(Exception exception) { Kernel.Need(exception, "exception"); return TaskCompletionSource.End(task, later, () => task.Fail(exception)); }
        public bool TrySetException(IEnumerable<Exception> exceptions) { var e = TaskCompletionSource.Listed(exceptions); return TaskCompletionSource.End(task, later, () => task.Fail(e)); }
        public bool TrySetCanceled() { return TrySetCanceled(default(CancellationToken)); }
        public bool TrySetCanceled(CancellationToken cancellationToken) { return TaskCompletionSource.End(task, later, () => task.Cancel(cancellationToken, null)); }
        public void SetResult(TResult result) { if (!TrySetResult(result)) throw TaskCompletionSource.Over(); }
        public void SetException(Exception exception) { if (!TrySetException(exception)) throw TaskCompletionSource.Over(); }
        public void SetException(IEnumerable<Exception> exceptions) { if (!TrySetException(exceptions)) throw TaskCompletionSource.Over(); }
        public void SetCanceled() { if (!TrySetCanceled()) throw TaskCompletionSource.Over(); }
        public void SetCanceled(CancellationToken cancellationToken) { if (!TrySetCanceled(cancellationToken)) throw TaskCompletionSource.Over(); }
    }
    // A ValueTask is a value, a task, or something that will give the value (an async iterator).
    [AsyncMethodBuilder(typeof(AsyncValueTaskMethodBuilder))]
    public struct ValueTask : IEquatable<ValueTask>
    {
        internal readonly Task task; internal readonly IValueTaskSource source; internal readonly short token;
        public ValueTask(Task task) { Kernel.Need(task, "task"); this.task = task; source = null; token = 0; }
        public ValueTask(IValueTaskSource source, short token) { Kernel.Need(source, "source"); task = null; this.source = source; this.token = token; }
        public static ValueTask CompletedTask { get { return default(ValueTask); } }
        public static ValueTask<TResult> FromResult<TResult>(TResult result) { return new ValueTask<TResult>(result); }
        public static ValueTask FromException(Exception exception) { return new ValueTask(Task.FromException(exception)); }
        internal int Status { get { return task != null ? task.status < 5 ? 0 : task.status == 5 ? 1 : task.status == 7 ? 2 : 3 : source != null ? (int)source.GetStatus(token) : 1; } }
        public bool IsCompleted { get { return Status != 0; } }
        public bool IsCompletedSuccessfully { get { return Status == 1; } }
        public bool IsFaulted { get { return Status == 2; } }
        public bool IsCanceled { get { return Status == 3; } }
        public Task AsTask() { if (task != null) return task; if (source == null) return Task.CompletedTask; var t = new Task(); ValueTask me = this; Action end = () => { try { me.source.GetResult(me.token); } catch (Exception e) { t.Fail(e); return; } t.Finish(5); }; if (IsCompleted) end(); else OnEnd(end); return t; }
        public ValueTask Preserve() { return source == null ? this : new ValueTask(AsTask()); }
        internal void Get() { if (task != null) task.Yielded(); else if (source != null) source.GetResult(token); }
        internal void OnEnd(Action a) { if (task != null) task.OnEnd(a); else if (source != null) source.OnCompleted(o => ((Action)o)(), a, token, ValueTaskSourceOnCompletedFlags.None); else ThreadPool.Add(new Job(a, Flow.Now)); }
        public ValueTaskAwaiter GetAwaiter() { return new ValueTaskAwaiter(this); }
        public ConfiguredValueTaskAwaitable ConfigureAwait(bool continueOnCapturedContext) { return new ConfiguredValueTaskAwaitable(this); }
        public bool Equals(ValueTask other) { return task == other.task && source == other.source && token == other.token; }
        public override bool Equals(object obj) { return obj is ValueTask && Equals((ValueTask)obj); }
        public override int GetHashCode() { return task != null ? task.GetHashCode() : 0; }
        public static bool operator ==(ValueTask left, ValueTask right) { return left.Equals(right); }
        public static bool operator !=(ValueTask left, ValueTask right) { return !left.Equals(right); }
    }
    [AsyncMethodBuilder(typeof(AsyncValueTaskMethodBuilder<>))]
    public struct ValueTask<TResult>
    {
        internal readonly Task<TResult> task; internal readonly IValueTaskSource<TResult> source; internal readonly short token; readonly TResult value;
        public ValueTask(TResult result) { value = result; task = null; source = null; token = 0; }
        public ValueTask(Task<TResult> task) { Kernel.Need(task, "task"); this.task = task; source = null; token = 0; value = default(TResult); }
        public ValueTask(IValueTaskSource<TResult> source, short token) { Kernel.Need(source, "source"); task = null; this.source = source; this.token = token; value = default(TResult); }
        internal int Status { get { return task != null ? task.status < 5 ? 0 : task.status == 5 ? 1 : task.status == 7 ? 2 : 3 : source != null ? (int)source.GetStatus(token) : 1; } }
        public bool IsCompleted { get { return Status != 0; } }
        public bool IsCompletedSuccessfully { get { return Status == 1; } }
        public bool IsFaulted { get { return Status == 2; } }
        public bool IsCanceled { get { return Status == 3; } }
        public TResult Result { get { return Get(); } }
        public Task<TResult> AsTask() { if (task != null) return task; if (source == null) return Task.FromResult(value); var t = new Task<TResult>(); ValueTask<TResult> me = this; Action end = () => { try { t.value = me.source.GetResult(me.token); } catch (Exception e) { t.Fail(e); return; } t.Finish(5); }; if (IsCompleted) end(); else OnEnd(end); return t; }
        public ValueTask<TResult> Preserve() { return source == null ? this : new ValueTask<TResult>(AsTask()); }
        internal TResult Get() { if (task != null) { task.Yielded(); return task.value; } return source != null ? source.GetResult(token) : value; }
        internal void OnEnd(Action a) { if (task != null) task.OnEnd(a); else if (source != null) source.OnCompleted(o => ((Action)o)(), a, token, ValueTaskSourceOnCompletedFlags.None); else ThreadPool.Add(new Job(a, Flow.Now)); }
        public ValueTaskAwaiter<TResult> GetAwaiter() { return new ValueTaskAwaiter<TResult>(this); }
        public ConfiguredValueTaskAwaitable<TResult> ConfigureAwait(bool continueOnCapturedContext) { return new ConfiguredValueTaskAwaitable<TResult>(this); }
        public override string ToString() { if (Status == 1) { TResult r = Get(); if (r != null) return r.ToString(); } return ""; }
    }
}
namespace System.Threading.Tasks.Sources
{
    public interface IValueTaskSource { ValueTaskSourceStatus GetStatus(short token); void OnCompleted(Action<object> continuation, object state, short token, ValueTaskSourceOnCompletedFlags flags); void GetResult(short token); }
    public interface IValueTaskSource<out TResult> { ValueTaskSourceStatus GetStatus(short token); void OnCompleted(Action<object> continuation, object state, short token, ValueTaskSourceOnCompletedFlags flags); TResult GetResult(short token); }
    public struct ManualResetValueTaskSourceCore<TResult>
    {
        Action<object> go; object state; Exception bad; TResult value; short version; bool done; Flow flow;
        public bool RunContinuationsAsynchronously { get; set; }
        public short Version { get { return version; } }
        public void Reset() { version++; go = null; state = null; bad = null; value = default(TResult); done = false; flow = null; }
        void End() { done = true; if (go != null) { Action<object> g = go; object s = state; Flow f = flow; if (RunContinuationsAsynchronously) ThreadPool.Add(new Job(() => g(s), f)); else Flow.With(f, () => g(s)); } }
        public void SetResult(TResult result) { if (done) throw new InvalidOperationException(); value = result; End(); }
        public void SetException(Exception error) { if (done) throw new InvalidOperationException(); bad = error; End(); }
        void Mine(short token) { if (token != version) throw new InvalidOperationException(); }
        public ValueTaskSourceStatus GetStatus(short token) { Mine(token); return !done ? ValueTaskSourceStatus.Pending : bad == null ? ValueTaskSourceStatus.Succeeded : bad is OperationCanceledException ? ValueTaskSourceStatus.Canceled : ValueTaskSourceStatus.Faulted; }
        public TResult GetResult(short token) { if (token != version || !done) throw new InvalidOperationException(); if (bad != null) throw bad; return value; }
        public void OnCompleted(Action<object> continuation, object state, short token, ValueTaskSourceOnCompletedFlags flags) { Kernel.Need(continuation, "continuation"); Mine(token); if (go != null) throw new InvalidOperationException(); flow = Flow.Now; if (done) ThreadPool.Add(new Job(() => continuation(state), flow)); else { go = continuation; this.state = state; } }
    }
}
namespace System.Runtime.CompilerServices
{
    public interface IAsyncStateMachine { void MoveNext(); void SetStateMachine(IAsyncStateMachine stateMachine); }
    public interface INotifyCompletion { void OnCompleted(Action continuation); }
    public interface ICriticalNotifyCompletion : INotifyCompletion { void UnsafeOnCompleted(Action continuation); }
    public struct TaskAwaiter : ICriticalNotifyCompletion
    {
        readonly Task task; internal TaskAwaiter(Task t) { task = t; }
        public bool IsCompleted { get { return task.status >= 5; } }
        public void GetResult() { task.Yielded(); }
        public void OnCompleted(Action continuation) { Kernel.Need(continuation, "continuation"); task.OnEnd(continuation); }
        public void UnsafeOnCompleted(Action continuation) { OnCompleted(continuation); }
    }
    public struct TaskAwaiter<TResult> : ICriticalNotifyCompletion
    {
        readonly Task<TResult> task; internal TaskAwaiter(Task<TResult> t) { task = t; }
        public bool IsCompleted { get { return task.status >= 5; } }
        public TResult GetResult() { task.Yielded(); return task.value; }
        public void OnCompleted(Action continuation) { Kernel.Need(continuation, "continuation"); task.OnEnd(continuation); }
        public void UnsafeOnCompleted(Action continuation) { OnCompleted(continuation); }
    }
    // how: 2 SuppressThrowing, 4 ForceYielding
    public struct ConfiguredTaskAwaitable
    {
        readonly Task task; readonly int how; internal ConfiguredTaskAwaitable(Task t, int h) { task = t; how = h; }
        public ConfiguredTaskAwaiter GetAwaiter() { return new ConfiguredTaskAwaiter(task, how); }
        public struct ConfiguredTaskAwaiter : ICriticalNotifyCompletion
        {
            readonly Task task; readonly int how; internal ConfiguredTaskAwaiter(Task t, int h) { task = t; how = h; }
            public bool IsCompleted { get { return (how & 4) == 0 && task.status >= 5; } }
            public void GetResult() { if ((how & 2) != 0) task.Stay(-1, default(CancellationToken)); else task.Yielded(); }
            public void OnCompleted(Action continuation) { task.OnEnd(continuation); }
            public void UnsafeOnCompleted(Action continuation) { task.OnEnd(continuation); }
        }
    }
    public struct ConfiguredTaskAwaitable<TResult>
    {
        readonly Task<TResult> task; readonly int how; internal ConfiguredTaskAwaitable(Task<TResult> t, int h) { task = t; how = h; }
        public ConfiguredTaskAwaiter GetAwaiter() { return new ConfiguredTaskAwaiter(task, how); }
        public struct ConfiguredTaskAwaiter : ICriticalNotifyCompletion
        {
            readonly Task<TResult> task; readonly int how; internal ConfiguredTaskAwaiter(Task<TResult> t, int h) { task = t; how = h; }
            public bool IsCompleted { get { return (how & 4) == 0 && task.status >= 5; } }
            public TResult GetResult() { task.Yielded(); return task.value; }
            public void OnCompleted(Action continuation) { task.OnEnd(continuation); }
            public void UnsafeOnCompleted(Action continuation) { task.OnEnd(continuation); }
        }
    }
    public struct YieldAwaitable
    {
        public YieldAwaiter GetAwaiter() { return default(YieldAwaiter); }
        public struct YieldAwaiter : ICriticalNotifyCompletion
        {
            public bool IsCompleted { get { return false; } }
            public void GetResult() { }
            public void OnCompleted(Action continuation) { Kernel.Need(continuation, "continuation"); ThreadPool.Add(new Job(continuation, Flow.Now)); }
            public void UnsafeOnCompleted(Action continuation) { OnCompleted(continuation); }
        }
    }
    public struct ValueTaskAwaiter : ICriticalNotifyCompletion
    {
        readonly ValueTask v; internal ValueTaskAwaiter(ValueTask v) { this.v = v; }
        public bool IsCompleted { get { return v.Status != 0; } }
        public void GetResult() { v.Get(); }
        public void OnCompleted(Action continuation) { v.OnEnd(continuation); }
        public void UnsafeOnCompleted(Action continuation) { v.OnEnd(continuation); }
    }
    public struct ValueTaskAwaiter<TResult> : ICriticalNotifyCompletion
    {
        readonly ValueTask<TResult> v; internal ValueTaskAwaiter(ValueTask<TResult> v) { this.v = v; }
        public bool IsCompleted { get { return v.Status != 0; } }
        public TResult GetResult() { return v.Get(); }
        public void OnCompleted(Action continuation) { v.OnEnd(continuation); }
        public void UnsafeOnCompleted(Action continuation) { v.OnEnd(continuation); }
    }
    public struct ConfiguredValueTaskAwaitable
    {
        readonly ValueTask v; internal ConfiguredValueTaskAwaitable(ValueTask v) { this.v = v; }
        public ConfiguredValueTaskAwaiter GetAwaiter() { return new ConfiguredValueTaskAwaiter(v); }
        public struct ConfiguredValueTaskAwaiter : ICriticalNotifyCompletion
        {
            readonly ValueTask v; internal ConfiguredValueTaskAwaiter(ValueTask v) { this.v = v; }
            public bool IsCompleted { get { return v.Status != 0; } }
            public void GetResult() { v.Get(); }
            public void OnCompleted(Action continuation) { v.OnEnd(continuation); }
            public void UnsafeOnCompleted(Action continuation) { v.OnEnd(continuation); }
        }
    }
    public struct ConfiguredValueTaskAwaitable<TResult>
    {
        readonly ValueTask<TResult> v; internal ConfiguredValueTaskAwaitable(ValueTask<TResult> v) { this.v = v; }
        public ConfiguredValueTaskAwaiter GetAwaiter() { return new ConfiguredValueTaskAwaiter(v); }
        public struct ConfiguredValueTaskAwaiter : ICriticalNotifyCompletion
        {
            readonly ValueTask<TResult> v; internal ConfiguredValueTaskAwaiter(ValueTask<TResult> v) { this.v = v; }
            public bool IsCompleted { get { return v.Status != 0; } }
            public TResult GetResult() { return v.Get(); }
            public void OnCompleted(Action continuation) { v.OnEnd(continuation); }
            public void UnsafeOnCompleted(Action continuation) { v.OnEnd(continuation); }
        }
    }
    public readonly struct ConfiguredAsyncDisposable
    {
        readonly IAsyncDisposable d; internal ConfiguredAsyncDisposable(IAsyncDisposable d) { this.d = d; }
        public ConfiguredValueTaskAwaitable DisposeAsync() { return d.DisposeAsync().ConfigureAwait(false); }
    }
    public readonly struct ConfiguredCancelableAsyncEnumerable<T>
    {
        readonly IAsyncEnumerable<T> e; readonly CancellationToken c; internal ConfiguredCancelableAsyncEnumerable(IAsyncEnumerable<T> e, CancellationToken c) { this.e = e; this.c = c; }
        public ConfiguredCancelableAsyncEnumerable<T> ConfigureAwait(bool continueOnCapturedContext) { return this; }
        public ConfiguredCancelableAsyncEnumerable<T> WithCancellation(CancellationToken cancellationToken) { return new ConfiguredCancelableAsyncEnumerable<T>(e, cancellationToken); }
        public Enumerator GetAsyncEnumerator() { return new Enumerator(e.GetAsyncEnumerator(c)); }
        public readonly struct Enumerator
        {
            readonly IAsyncEnumerator<T> e; internal Enumerator(IAsyncEnumerator<T> e) { this.e = e; }
            public ConfiguredValueTaskAwaitable<bool> MoveNextAsync() { return e.MoveNextAsync().ConfigureAwait(false); }
            public T Current { get { return e.Current; } }
            public ConfiguredValueTaskAwaitable DisposeAsync() { return e.DisposeAsync().ConfigureAwait(false); }
        }
    }
    // The state machine of an async method, when it has to stand still: a struct moves here, once, with its task already in its builder.
    abstract class Box { internal Action go; }
    sealed class Box<TStateMachine> : Box where TStateMachine : IAsyncStateMachine { internal TStateMachine machine; internal Box() { go = Step; } void Step() { machine.MoveNext(); } }
    static class Machine
    {
        internal static void Start<TStateMachine>(ref TStateMachine m) where TStateMachine : IAsyncStateMachine { if (m == null) throw new ArgumentNullException("stateMachine"); Flow f = Flow.Now; try { m.MoveNext(); } finally { Flow.Now = f; } }
        internal static void Await<TAwaiter, TStateMachine>(Task t, ref TAwaiter a, ref TStateMachine m) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine
        {
            var b = (Box)t.box; if (b == null) { var n = new Box<TStateMachine>(); n.machine = m; t.box = b = n; }
            try { a.OnCompleted(b.go); } catch (Exception e) { ThreadPool.Add(new Job(() => { throw e; }, null)); }
        }
        internal static void Fail(Task t, Exception e) { Kernel.Need(e, "exception"); var o = e as OperationCanceledException; if (o != null) t.Cancel(o.CancellationToken, e); else t.Fail(e); }
    }
    public struct AsyncTaskMethodBuilder
    {
        Task task;
        public static AsyncTaskMethodBuilder Create() { return default(AsyncTaskMethodBuilder); }
        public Task Task { get { if (task == null) task = new Task(); return task; } }
        public void Start<TStateMachine>(ref TStateMachine stateMachine) where TStateMachine : IAsyncStateMachine { Machine.Start(ref stateMachine); }
        public void SetStateMachine(IAsyncStateMachine stateMachine) { }
        public void SetResult() { Task.Finish(5); }
        public void SetException(Exception exception) { Machine.Fail(Task, exception); }
        public void AwaitOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Task, ref awaiter, ref stateMachine); }
        public void AwaitUnsafeOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : ICriticalNotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Task, ref awaiter, ref stateMachine); }
    }
    public struct AsyncTaskMethodBuilder<TResult>
    {
        Task<TResult> task;
        public static AsyncTaskMethodBuilder<TResult> Create() { return default(AsyncTaskMethodBuilder<TResult>); }
        public Task<TResult> Task { get { if (task == null) task = new Task<TResult>(); return task; } }
        public void Start<TStateMachine>(ref TStateMachine stateMachine) where TStateMachine : IAsyncStateMachine { Machine.Start(ref stateMachine); }
        public void SetStateMachine(IAsyncStateMachine stateMachine) { }
        public void SetResult(TResult result) { Task<TResult> t = Task; t.value = result; t.Finish(5); }
        public void SetException(Exception exception) { Machine.Fail(Task, exception); }
        public void AwaitOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Task, ref awaiter, ref stateMachine); }
        public void AwaitUnsafeOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : ICriticalNotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Task, ref awaiter, ref stateMachine); }
    }
    public struct AsyncValueTaskMethodBuilder
    {
        Task task; bool done; Task Made { get { if (task == null) task = new Task(); return task; } }
        public static AsyncValueTaskMethodBuilder Create() { return default(AsyncValueTaskMethodBuilder); }
        public ValueTask Task { get { return done ? default(ValueTask) : new ValueTask(Made); } }
        public void Start<TStateMachine>(ref TStateMachine stateMachine) where TStateMachine : IAsyncStateMachine { Machine.Start(ref stateMachine); }
        public void SetStateMachine(IAsyncStateMachine stateMachine) { }
        public void SetResult() { if (task == null) done = true; else task.Finish(5); }
        public void SetException(Exception exception) { Machine.Fail(Made, exception); }
        public void AwaitOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
        public void AwaitUnsafeOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : ICriticalNotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
    }
    public struct AsyncValueTaskMethodBuilder<TResult>
    {
        Task<TResult> task; bool done; TResult value; Task<TResult> Made { get { if (task == null) task = new Task<TResult>(); return task; } }
        public static AsyncValueTaskMethodBuilder<TResult> Create() { return default(AsyncValueTaskMethodBuilder<TResult>); }
        public ValueTask<TResult> Task { get { return done ? new ValueTask<TResult>(value) : new ValueTask<TResult>(Made); } }
        public void Start<TStateMachine>(ref TStateMachine stateMachine) where TStateMachine : IAsyncStateMachine { Machine.Start(ref stateMachine); }
        public void SetStateMachine(IAsyncStateMachine stateMachine) { }
        public void SetResult(TResult result) { if (task == null) { done = true; value = result; } else { task.value = result; task.Finish(5); } }
        public void SetException(Exception exception) { Machine.Fail(Made, exception); }
        public void AwaitOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
        public void AwaitUnsafeOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : ICriticalNotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
    }
    public struct AsyncVoidMethodBuilder
    {
        Task task; Task Made { get { if (task == null) task = new Task(); return task; } }
        public static AsyncVoidMethodBuilder Create() { return default(AsyncVoidMethodBuilder); }
        public void Start<TStateMachine>(ref TStateMachine stateMachine) where TStateMachine : IAsyncStateMachine { Machine.Start(ref stateMachine); }
        public void SetStateMachine(IAsyncStateMachine stateMachine) { }
        public void SetResult() { }
        public void SetException(Exception exception) { Kernel.Need(exception, "exception"); ThreadPool.Add(new Job(() => { throw exception; }, null)); }      // nobody takes it: the process ends
        public void AwaitOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
        public void AwaitUnsafeOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : ICriticalNotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
    }
    public struct AsyncIteratorMethodBuilder
    {
        Task task; Task Made { get { if (task == null) task = new Task(); return task; } }
        public static AsyncIteratorMethodBuilder Create() { return default(AsyncIteratorMethodBuilder); }
        public void MoveNext<TStateMachine>(ref TStateMachine stateMachine) where TStateMachine : IAsyncStateMachine { Machine.Start(ref stateMachine); }
        public void Complete() { }
        public void AwaitOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : INotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
        public void AwaitUnsafeOnCompleted<TAwaiter, TStateMachine>(ref TAwaiter awaiter, ref TStateMachine stateMachine) where TAwaiter : ICriticalNotifyCompletion where TStateMachine : IAsyncStateMachine { Machine.Await(Made, ref awaiter, ref stateMachine); }
    }
}
namespace System.Threading.Tasks
{
    public static class TaskAsyncEnumerableExtensions
    {
        public static ConfiguredAsyncDisposable ConfigureAwait(this IAsyncDisposable source, bool continueOnCapturedContext) { return new ConfiguredAsyncDisposable(source); }
        public static ConfiguredCancelableAsyncEnumerable<T> ConfigureAwait<T>(this IAsyncEnumerable<T> source, bool continueOnCapturedContext) { return new ConfiguredCancelableAsyncEnumerable<T>(source, default(CancellationToken)); }
        public static ConfiguredCancelableAsyncEnumerable<T> WithCancellation<T>(this IAsyncEnumerable<T> source, CancellationToken cancellationToken) { return new ConfiguredCancelableAsyncEnumerable<T>(source, cancellationToken); }
    }
}
