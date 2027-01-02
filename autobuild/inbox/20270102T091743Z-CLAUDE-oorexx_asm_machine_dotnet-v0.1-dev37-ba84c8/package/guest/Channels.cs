// Channels.cs - System.Threading.Channels, PeriodicTimer, Version, BitArray, Collection<T>, ObservableCollection<T>, ReadOnlyDictionary<K, V>
// (dev33).  Measured on .NET 10 and 11 (csharp121.cs, csharp122.cs).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Collections.Specialized;
using System.ComponentModel;
using System.Globalization;
using System.Runtime.CompilerServices;
using System.Threading;
using System.Threading.Tasks;
using Alchemy;
namespace System.Threading.Channels
{
    public class ChannelClosedException : InvalidOperationException
    {
        public ChannelClosedException() : base("The channel has been closed.") { }
        public ChannelClosedException(string message) : base(Alchemy.Kernel.Unsaid(message, "The channel has been closed.")) { }
        public ChannelClosedException(Exception innerException) : base("The channel has been closed.", innerException) { }
        public ChannelClosedException(string message, Exception innerException) : base(Alchemy.Kernel.Unsaid(message, "The channel has been closed."), innerException) { }
    }
    public abstract class ChannelOptions { public bool SingleWriter { get; set; } public bool SingleReader { get; set; } public bool AllowSynchronousContinuations { get; set; } }
    public sealed class UnboundedChannelOptions : ChannelOptions { }
    public sealed class BoundedChannelOptions : ChannelOptions
    {
        int n; BoundedChannelFullMode m;
        public BoundedChannelOptions(int capacity) { Capacity = capacity; }
        public int Capacity { get { return n; } set { if (value < 0) throw new ArgumentOutOfRangeException("capacity"); n = value; } }
        public BoundedChannelFullMode FullMode { get { return m; } set { if ((int)value < 0 || (int)value > 3) throw new ArgumentOutOfRangeException("value"); m = value; } }
    }
    public abstract class ChannelWriter<T>
    {
        public virtual bool TryComplete(Exception error = null) { return false; }
        public abstract bool TryWrite(T item);
        public abstract ValueTask<bool> WaitToWriteAsync(CancellationToken cancellationToken = default(CancellationToken));
        public virtual ValueTask WriteAsync(T item, CancellationToken cancellationToken = default(CancellationToken)) { return TryWrite(item) ? default(ValueTask) : Later(item, cancellationToken); }
        async ValueTask Later(T item, CancellationToken c) { while (await WaitToWriteAsync(c)) if (TryWrite(item)) return; throw new ChannelClosedException(); }
        public void Complete(Exception error = null) { if (!TryComplete(error)) throw new ChannelClosedException(); }
    }
    public abstract class ChannelReader<T>
    {
        public virtual Task Completion { get { throw new NotSupportedException(); } }
        public virtual bool CanCount { get { return false; } }
        public virtual bool CanPeek { get { return false; } }
        public virtual int Count { get { throw new NotSupportedException(); } }
        public abstract bool TryRead(out T item);
        public virtual bool TryPeek(out T item) { item = default(T); return false; }
        public abstract ValueTask<bool> WaitToReadAsync(CancellationToken cancellationToken = default(CancellationToken));
        public virtual ValueTask<T> ReadAsync(CancellationToken cancellationToken = default(CancellationToken)) { T x; return TryRead(out x) ? new ValueTask<T>(x) : Later(cancellationToken); }
        async ValueTask<T> Later(CancellationToken c) { for (; ; ) { if (!await WaitToReadAsync(c)) throw new ChannelClosedException(); T x; if (TryRead(out x)) return x; } }
        public virtual async IAsyncEnumerable<T> ReadAllAsync([EnumeratorCancellation] CancellationToken cancellationToken = default(CancellationToken)) { while (await WaitToReadAsync(cancellationToken)) { T x; while (TryRead(out x)) yield return x; } }
    }
    public abstract class Channel<TWrite, TRead>
    {
        public ChannelReader<TRead> Reader { get; protected set; }
        public ChannelWriter<TWrite> Writer { get; protected set; }
        public static implicit operator ChannelReader<TRead>(Channel<TWrite, TRead> channel) { return channel.Reader; }
        public static implicit operator ChannelWriter<TWrite>(Channel<TWrite, TRead> channel) { return channel.Writer; }
    }
    public abstract class Channel<T> : Channel<T, T> { }
    public static class Channel
    {
        public static Channel<T> CreateUnbounded<T>() { return new Pipe<T>(-1, BoundedChannelFullMode.Wait, null); }
        public static Channel<T> CreateUnbounded<T>(UnboundedChannelOptions options) { Kernel.Need(options, "options"); return new Pipe<T>(-1, BoundedChannelFullMode.Wait, null); }
        public static Channel<T> CreateBounded<T>(int capacity) { return CreateBounded<T>(new BoundedChannelOptions(capacity), null); }
        public static Channel<T> CreateBounded<T>(BoundedChannelOptions options) { return CreateBounded<T>(options, null); }
        public static Channel<T> CreateBounded<T>(BoundedChannelOptions options, Action<T> itemDropped) { Kernel.Need(options, "options"); if (options.Capacity == 0) Kernel.Refuse("a channel with the capacity 0", "From 1 on, and without a limit, channels are modelled."); return new Pipe<T>(options.Capacity, options.FullMode, itemDropped); }
    }
    // Threads take turns on the chip, and nothing here waits in the middle: no lock is needed
    sealed class Pipe<T> : Channel<T>
    {
        sealed class Held { public T Item; public TaskCompletionSource<bool> Done; }
        readonly Queue<T> q = new Queue<T>(); readonly int room; readonly BoundedChannelFullMode mode; readonly Action<T> dropped;
        bool over; Exception error; readonly TaskCompletionSource<bool> end = New<bool>();
        readonly List<TaskCompletionSource<T>> takers = new List<TaskCompletionSource<T>>(); readonly List<Held> givers = new List<Held>();
        readonly List<TaskCompletionSource<bool>> forItems = new List<TaskCompletionSource<bool>>(), forRoom = new List<TaskCompletionSource<bool>>();
        static TaskCompletionSource<X> New<X>() { return new TaskCompletionSource<X>(TaskCreationOptions.RunContinuationsAsynchronously); }
        internal Pipe(int room, BoundedChannelFullMode mode, Action<T> dropped) { this.room = room; this.mode = mode; this.dropped = dropped; Reader = new Out(this); Writer = new In(this); }
        Exception Closed() { return error == null ? new ChannelClosedException() : new ChannelClosedException(error); }
        bool Full { get { return room >= 0 && q.Count >= room; } }
        void Wake(List<TaskCompletionSource<bool>> l, bool v) { var a = l.ToArray(); l.Clear(); foreach (var t in a) if (!v && error != null) t.TrySetException(error); else t.TrySetResult(v); }
        void Finish() { if (over && q.Count == 0) { if (error != null) end.TrySetException(error); else end.TrySetResult(true); } }
        static async ValueTask<X> On<X>(TaskCompletionSource<X> t, CancellationToken c, Action leave) { using (c.Register(() => { if (t.TrySetException(new OperationCanceledException(c))) leave(); })) return await t.Task; }
        static async ValueTask OnBare(TaskCompletionSource<bool> t, CancellationToken c, Action leave) { await On(t, c, leave); }
        bool Put(T x)
        {
            if (over) return false;
            while (takers.Count > 0) { var t = takers[0]; takers.RemoveAt(0); if (t.TrySetResult(x)) return true; }
            if (Full)
            {
                if (mode == BoundedChannelFullMode.Wait) return false;
                T lost;
                if (mode == BoundedChannelFullMode.DropWrite) { if (dropped != null) dropped(x); return true; }
                if (mode == BoundedChannelFullMode.DropOldest) lost = q.Dequeue();
                else { var a = q.ToArray(); q.Clear(); for (int i = 0; i < a.Length - 1; i++) q.Enqueue(a[i]); lost = a[a.Length - 1]; }
                q.Enqueue(x); if (dropped != null) dropped(lost); return true;
            }
            q.Enqueue(x); Wake(forItems, true); return true;
        }
        bool Take(out T x)
        {
            if (q.Count == 0) { x = default(T); return false; }
            x = q.Dequeue();
            while (givers.Count > 0 && !Full) { var g = givers[0]; givers.RemoveAt(0); if (g.Done.TrySetResult(true)) q.Enqueue(g.Item); }
            if (!Full && !over) Wake(forRoom, true);
            Finish(); return true;
        }
        sealed class In : ChannelWriter<T>
        {
            readonly Pipe<T> p; internal In(Pipe<T> p) { this.p = p; }
            public override bool TryWrite(T item) { return p.Put(item); }
            public override bool TryComplete(Exception error)
            {
                if (p.over) return false;
                p.over = true; p.error = error;
                foreach (var t in p.takers.ToArray()) t.TrySetException(p.Closed()); p.takers.Clear();
                foreach (var g in p.givers.ToArray()) g.Done.TrySetException(p.Closed()); p.givers.Clear();
                if (p.q.Count == 0) p.Wake(p.forItems, false);
                p.Wake(p.forRoom, false); p.Finish(); return true;
            }
            public override ValueTask<bool> WaitToWriteAsync(CancellationToken c)
            {
                if (c.IsCancellationRequested) return new ValueTask<bool>(Task.FromCanceled<bool>(c));
                if (p.over) return p.error != null ? new ValueTask<bool>(Task.FromException<bool>(p.error)) : new ValueTask<bool>(false);
                if (!p.Full || p.mode != BoundedChannelFullMode.Wait) return new ValueTask<bool>(true);
                var t = New<bool>(); p.forRoom.Add(t); return On(t, c, () => p.forRoom.Remove(t));
            }
            public override ValueTask WriteAsync(T item, CancellationToken c)
            {
                if (c.IsCancellationRequested) return new ValueTask(Task.FromCanceled(c));
                if (p.over) return new ValueTask(Task.FromException(p.Closed()));
                if (p.Put(item)) return default(ValueTask);
                var g = new Held { Item = item, Done = New<bool>() }; p.givers.Add(g); return OnBare(g.Done, c, () => p.givers.Remove(g));
            }
        }
        sealed class Out : ChannelReader<T>
        {
            readonly Pipe<T> p; internal Out(Pipe<T> p) { this.p = p; }
            public override Task Completion { get { return p.end.Task; } }
            public override bool CanCount { get { return true; } }
            public override bool CanPeek { get { return true; } }
            public override int Count { get { return p.q.Count; } }
            public override bool TryRead(out T item) { return p.Take(out item); }
            public override bool TryPeek(out T item) { if (p.q.Count == 0) { item = default(T); return false; } item = p.q.Peek(); return true; }
            public override ValueTask<bool> WaitToReadAsync(CancellationToken c)
            {
                if (c.IsCancellationRequested) return new ValueTask<bool>(Task.FromCanceled<bool>(c));
                if (p.q.Count > 0) return new ValueTask<bool>(true);
                if (p.over) return p.error != null ? new ValueTask<bool>(Task.FromException<bool>(p.error)) : new ValueTask<bool>(false);
                var t = New<bool>(); p.forItems.Add(t); return On(t, c, () => p.forItems.Remove(t));
            }
            public override ValueTask<T> ReadAsync(CancellationToken c)
            {
                if (c.IsCancellationRequested) return new ValueTask<T>(Task.FromCanceled<T>(c));
                T x; if (p.Take(out x)) return new ValueTask<T>(x);
                if (p.over) return new ValueTask<T>(Task.FromException<T>(p.Closed()));
                var t = New<T>(); p.takers.Add(t); return On(t, c, () => p.takers.Remove(t));
            }
        }
    }
}
namespace System.Threading
{
    public sealed class PeriodicTimer : IDisposable
    {
        readonly Timer t; TimeSpan period; TaskCompletionSource<bool> waiting; bool tick, over;
        static int Ms(TimeSpan p, string name) { double ms = p.TotalMilliseconds; if (ms != -1 && (ms < 1 || ms > 4294967294.0)) throw new ArgumentOutOfRangeException(name); if (ms > int.MaxValue) Kernel.Refuse("a PeriodicTimer with more than 24 days", "Shorter ones are modelled."); return (int)ms; }
        public PeriodicTimer(TimeSpan period) { int ms = Ms(period, "period"); this.period = period; t = new Timer(_ => Ring(), null, ms, ms); }
        public TimeSpan Period { get { return period; } set { int ms = Ms(value, "value"); if (over) throw new ObjectDisposedException("System.Threading.PeriodicTimer"); period = value; t.Change(ms, ms); } }
        void Ring() { var w = waiting; if (w == null) { tick = true; return; } waiting = null; w.TrySetResult(true); }
        public ValueTask<bool> WaitForNextTickAsync(CancellationToken cancellationToken = default(CancellationToken))
        {
            if (waiting != null) throw new InvalidOperationException();
            if (cancellationToken.IsCancellationRequested) return new ValueTask<bool>(Task.FromCanceled<bool>(cancellationToken));
            if (over) return new ValueTask<bool>(false);
            if (tick) { tick = false; return new ValueTask<bool>(true); }
            var w = waiting = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously); return On(w, cancellationToken);
        }
        async ValueTask<bool> On(TaskCompletionSource<bool> w, CancellationToken c) { using (c.Register(() => { if (w.TrySetException(new OperationCanceledException(c)) && waiting == w) waiting = null; })) return await w.Task; }
        public void Dispose() { if (over) return; over = true; t.Dispose(); var w = waiting; waiting = null; if (w != null) w.TrySetResult(false); }
    }
}
namespace System
{
    public sealed class Version : ICloneable, IComparable, IComparable<Version>, IEquatable<Version>, IFormattable
    {
        readonly int a, b, c = -1, d = -1;
        static int Plus(int v, string name) { if (v < 0) throw new ArgumentOutOfRangeException(name, (object)v, name + " ('" + v + "') must be a non-negative value."); return v; }
        public Version() { }
        public Version(int major, int minor) { a = Plus(major, "major"); b = Plus(minor, "minor"); }
        public Version(int major, int minor, int build) { a = Plus(major, "major"); b = Plus(minor, "minor"); c = Plus(build, "build"); }
        public Version(int major, int minor, int build, int revision) { a = Plus(major, "major"); b = Plus(minor, "minor"); c = Plus(build, "build"); d = Plus(revision, "revision"); }
        public Version(string version) { var v = Parse(version); a = v.a; b = v.b; c = v.c; d = v.d; }
        Version(int[] p) { a = p[0]; b = p[1]; if (p.Length > 2) c = p[2]; if (p.Length > 3) d = p[3]; }
        public int Major { get { return a; } }
        public int Minor { get { return b; } }
        public int Build { get { return c; } }
        public int Revision { get { return d; } }
        public short MajorRevision { get { return (short)(d >> 16); } }
        public short MinorRevision { get { return (short)(d & 0xFFFF); } }
        public static Version Parse(string input)
        {
            if (input == null) throw new ArgumentNullException("input");
            var s = input.Split('.'); if (s.Length < 2 || s.Length > 4) throw new ArgumentException("Version string portion was too short or too long.", "input");
            var p = new int[s.Length];
            for (int i = 0; i < p.Length; i++)
            {
                if (Environment.Version.Major >= 11) { long x; if (!long.TryParse(s[i], NumberStyles.Integer, CultureInfo.InvariantCulture, out x)) throw new FormatException("The input string '" + input + "' was not in a correct format."); }
                p[i] = Plus(int.Parse(s[i], NumberStyles.Integer, CultureInfo.InvariantCulture), "input");
            }
            return new Version(p);
        }
        public static bool TryParse(string input, out Version result)
        {
            result = null; if (input == null) return false; var s = input.Split('.'); if (s.Length < 2 || s.Length > 4) return false; var p = new int[s.Length];
            for (int i = 0; i < p.Length; i++) if (!int.TryParse(s[i], NumberStyles.Integer, CultureInfo.InvariantCulture, out p[i]) || p[i] < 0) return false;
            result = new Version(p); return true;
        }
        public override string ToString() { return ToString(c < 0 ? 2 : d < 0 ? 3 : 4); }
        public string ToString(int fieldCount)
        {
            int most = c < 0 ? 2 : d < 0 ? 3 : 4; if (fieldCount < 0 || fieldCount > 4) most = 4;
            if (fieldCount < 0 || fieldCount > most) throw new ArgumentException("Argument must be between 0 and " + most + ".", "fieldCount");
            string s = fieldCount == 0 ? "" : a.ToString(CultureInfo.InvariantCulture); if (fieldCount > 1) s += "." + b.ToString(CultureInfo.InvariantCulture); if (fieldCount > 2) s += "." + c.ToString(CultureInfo.InvariantCulture); if (fieldCount > 3) s += "." + d.ToString(CultureInfo.InvariantCulture); return s;
        }
        string IFormattable.ToString(string format, IFormatProvider formatProvider) { return ToString(); }
        public object Clone() { return new Version(new int[] { a, b, c, d }); }
        public int CompareTo(Version value) { if ((object)value == null) return 1; if (a != value.a) return a > value.a ? 1 : -1; if (b != value.b) return b > value.b ? 1 : -1; if (c != value.c) return c > value.c ? 1 : -1; return d == value.d ? 0 : d > value.d ? 1 : -1; }
        public int CompareTo(object version) { if (version == null) return 1; var v = version as Version; if ((object)v == null) throw new ArgumentException("Object must be of type Version.", "version"); return CompareTo(v); }
        public bool Equals(Version obj) { return (object)obj != null && CompareTo(obj) == 0; }
        public override bool Equals(object obj) { return Equals(obj as Version); }
        public override int GetHashCode() { return (a & 0xF) << 28 | (b & 0xFF) << 20 | (c & 0xFF) << 12 | (d & 0xFFF); }
        public static bool operator ==(Version v1, Version v2) { return (object)v1 == null ? (object)v2 == null : v1.Equals(v2); }
        public static bool operator !=(Version v1, Version v2) { return !(v1 == v2); }
        public static bool operator <(Version v1, Version v2) { return (object)v1 == null ? (object)v2 != null : v1.CompareTo(v2) < 0; }
        public static bool operator <=(Version v1, Version v2) { return (object)v1 == null || v1.CompareTo(v2) <= 0; }
        public static bool operator >(Version v1, Version v2) { return v2 < v1; }
        public static bool operator >=(Version v1, Version v2) { return v2 <= v1; }
    }
}
namespace System.Collections
{
    public sealed class BitArray : ICollection, ICloneable
    {
        bool[] a; int changes;
        static bool[] Many(int n) { if (n < 0) throw new ArgumentOutOfRangeException("length", (object)n, "length ('" + n + "') must be a non-negative value."); return new bool[n]; }
        public BitArray(int length) { a = Many(length); }
        public BitArray(int length, bool defaultValue) { a = Many(length); if (defaultValue) SetAll(true); }
        public BitArray(bool[] values) { Kernel.Need(values, "values"); a = (bool[])values.Clone(); }
        public BitArray(byte[] bytes) { Kernel.Need(bytes, "bytes"); a = new bool[bytes.Length * 8]; for (int i = 0; i < a.Length; i++) a[i] = (bytes[i >> 3] >> (i & 7) & 1) != 0; }
        public BitArray(int[] values) { Kernel.Need(values, "values"); a = new bool[values.Length * 32]; for (int i = 0; i < a.Length; i++) a[i] = (values[i >> 5] >> (i & 31) & 1) != 0; }
        public BitArray(BitArray bits) { Kernel.Need(bits, "bits"); a = (bool[])bits.a.Clone(); }
        void In(int i) { if ((uint)i >= (uint)a.Length) throw new ArgumentOutOfRangeException("index", (object)i, "Index was out of range. Must be non-negative and less than the size of the collection."); }
        public bool this[int index] { get { return Get(index); } set { Set(index, value); } }
        public bool Get(int index) { In(index); return a[index]; }
        public void Set(int index, bool value) { In(index); a[index] = value; changes++; }
        public void SetAll(bool value) { for (int i = 0; i < a.Length; i++) a[i] = value; changes++; }
        BitArray With(BitArray v, int how) { Kernel.Need(v, "value"); if (v.a.Length != a.Length) throw new ArgumentException("Array lengths must be the same."); for (int i = 0; i < a.Length; i++) a[i] = how == 0 ? a[i] & v.a[i] : how == 1 ? a[i] | v.a[i] : a[i] ^ v.a[i]; changes++; return this; }
        public BitArray And(BitArray value) { return With(value, 0); }
        public BitArray Or(BitArray value) { return With(value, 1); }
        public BitArray Xor(BitArray value) { return With(value, 2); }
        public BitArray Not() { for (int i = 0; i < a.Length; i++) a[i] = !a[i]; changes++; return this; }
        BitArray Move(int count, int way) { if (count < 0) throw new ArgumentOutOfRangeException("count", (object)count, "count ('" + count + "') must be a non-negative value."); if (count == 0) { changes++; return this; } var b = new bool[a.Length]; for (int i = 0; i < b.Length; i++) { long j = (long)i + way * (long)count; if (j >= 0 && j < b.Length) b[i] = a[(int)j]; } a = b; changes++; return this; }
        public BitArray LeftShift(int count) { return Move(count, -1); }
        public BitArray RightShift(int count) { return Move(count, 1); }
        public bool HasAllSet() { foreach (bool x in a) if (!x) return false; return true; }
        public bool HasAnySet() { foreach (bool x in a) if (x) return true; return false; }
        public int Length { get { return a.Length; } set { if (value < 0) throw new ArgumentOutOfRangeException("value", (object)value, "value ('" + value + "') must be a non-negative value."); var b = new bool[value]; Array.Copy(a, b, Math.Min(value, a.Length)); a = b; changes++; } }
        public int Count { get { return a.Length; } }
        public bool IsReadOnly { get { return false; } }
        public bool IsSynchronized { get { return false; } }
        public object SyncRoot { get { return this; } }
        public object Clone() { return new BitArray(this); }
        public void CopyTo(Array array, int index)
        {
            Kernel.Need(array, "array"); if (index < 0) throw new ArgumentOutOfRangeException("index", (object)index, "index ('" + index + "') must be a non-negative value.");
            object o = array; var x = o as int[]; if (x != null) { Room(x.Length - index, (a.Length + 31) / 32); for (int i = 0; i < (a.Length + 31) / 32; i++) { int v = 0; for (int j = 0; j < 32 && i * 32 + j < a.Length; j++) if (a[i * 32 + j]) v |= 1 << j; x[index + i] = v; } return; }
            var y = o as byte[]; if (y != null) { Room(y.Length - index, (a.Length + 7) / 8); for (int i = 0; i < (a.Length + 7) / 8; i++) { int v = 0; for (int j = 0; j < 8 && i * 8 + j < a.Length; j++) if (a[i * 8 + j]) v |= 1 << j; y[index + i] = (byte)v; } return; }
            var z = o as bool[]; if (z != null) { Room(z.Length - index, a.Length); Array.Copy(a, 0, z, index, a.Length); return; }
            throw new ArgumentException("Only supported array types for CopyTo on BitArrays are Boolean[], Int32[] and Byte[].", "array");
        }
        static void Room(int have, int need) { if (have < need) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection."); }
        public IEnumerator GetEnumerator() { return new Walk(this); }
        sealed class Walk : IEnumerator
        {
            readonly BitArray b; readonly int was; int i = -1; internal Walk(BitArray b) { this.b = b; was = b.changes; }
            public bool MoveNext() { if (was != b.changes) throw new InvalidOperationException("Collection was modified; enumeration operation may not execute."); if (i < b.a.Length) i++; return i < b.a.Length; }
            public object Current { get { if (i < 0) throw new InvalidOperationException("Enumeration has not started. Call MoveNext."); if (i >= b.a.Length) throw new InvalidOperationException("Enumeration already finished."); return b.a[i]; } }
            public void Reset() { if (was != b.changes) throw new InvalidOperationException("Collection was modified; enumeration operation may not execute."); i = -1; }
        }
    }
}
namespace System.ComponentModel
{
    public delegate void PropertyChangedEventHandler(object sender, PropertyChangedEventArgs e);
    public delegate void PropertyChangingEventHandler(object sender, PropertyChangingEventArgs e);
    public interface INotifyPropertyChanged { event PropertyChangedEventHandler PropertyChanged; }
    public interface INotifyPropertyChanging { event PropertyChangingEventHandler PropertyChanging; }
    public class PropertyChangedEventArgs : EventArgs { readonly string n; public PropertyChangedEventArgs(string propertyName) { n = propertyName; } public virtual string PropertyName { get { return n; } } }
    public class PropertyChangingEventArgs : EventArgs { readonly string n; public PropertyChangingEventArgs(string propertyName) { n = propertyName; } public virtual string PropertyName { get { return n; } } }
}
namespace System.Collections.Specialized
{
    public delegate void NotifyCollectionChangedEventHandler(object sender, NotifyCollectionChangedEventArgs e);
    public interface INotifyCollectionChanged { event NotifyCollectionChangedEventHandler CollectionChanged; }
    public class NotifyCollectionChangedEventArgs : EventArgs
    {
        readonly NotifyCollectionChangedAction what; readonly IList now, was; readonly int at = -1, from = -1;
        public NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction action) { if (action != NotifyCollectionChangedAction.Reset) Kernel.Refuse("new NotifyCollectionChangedEventArgs of " + (int)action + " without items", "Those of ObservableCollection are modelled."); what = action; }
        internal NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction what, object now, object was, int at, int from) { this.what = what; if (what != NotifyCollectionChangedAction.Remove) this.now = One(now); if (what != NotifyCollectionChangedAction.Add) this.was = One(was); this.at = at; this.from = from; }
        static IList One(object o) { return new object[] { o }; }
        public NotifyCollectionChangedAction Action { get { return what; } }
        public IList NewItems { get { return now; } }
        public IList OldItems { get { return was; } }
        public int NewStartingIndex { get { return at; } }
        public int OldStartingIndex { get { return from; } }
    }
}
namespace System.Collections.ObjectModel
{
    public class Collection<T> : IList<T>, IReadOnlyList<T>
    {
        readonly IList<T> items;
        public Collection() { items = new List<T>(); }
        public Collection(IList<T> list) { Kernel.Need(list, "list"); items = list; }
        protected IList<T> Items { get { return items; } }
        public int Count { get { return items.Count; } }
        static Exception Off(string more) { return new ArgumentOutOfRangeException("index", "Index was out of range. Must be non-negative and less than " + more + "the size of the collection."); }
        void Live() { if (items.IsReadOnly) throw new NotSupportedException("Collection is read-only."); }
        public T this[int index] { get { return items[index]; } set { Live(); if ((uint)index >= (uint)items.Count) throw Off(""); SetItem(index, value); } }
        public void Add(T item) { Live(); InsertItem(items.Count, item); }
        public void Clear() { Live(); ClearItems(); }
        public void CopyTo(T[] array, int index) { items.CopyTo(array, index); }
        public bool Contains(T item) { return items.Contains(item); }
        public int IndexOf(T item) { return items.IndexOf(item); }
        public void Insert(int index, T item) { Live(); if ((uint)index > (uint)items.Count) throw Off("or equal to "); InsertItem(index, item); }
        public bool Remove(T item) { Live(); int i = items.IndexOf(item); if (i < 0) return false; RemoveItem(i); return true; }
        public void RemoveAt(int index) { Live(); if ((uint)index >= (uint)items.Count) throw Off(""); RemoveItem(index); }
        protected virtual void ClearItems() { items.Clear(); }
        protected virtual void InsertItem(int index, T item) { items.Insert(index, item); }
        protected virtual void RemoveItem(int index) { items.RemoveAt(index); }
        protected virtual void SetItem(int index, T item) { items[index] = item; }
        bool ICollection<T>.IsReadOnly { get { return items.IsReadOnly; } }
        public IEnumerator<T> GetEnumerator() { return items.GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return items.GetEnumerator(); }
    }
    public class ObservableCollection<T> : Collection<T>, INotifyCollectionChanged, INotifyPropertyChanged
    {
        int busy;
        public ObservableCollection() { }
        public ObservableCollection(IEnumerable<T> collection) : base(new List<T>(Given(collection, "collection"))) { }
        public ObservableCollection(List<T> list) : base(new List<T>(Given(list, "list"))) { }
        static IEnumerable<T> Given(IEnumerable<T> c, string name) { Kernel.Need(c, name); return c; }
        public virtual event NotifyCollectionChangedEventHandler CollectionChanged;
        protected virtual event PropertyChangedEventHandler PropertyChanged;
        event PropertyChangedEventHandler INotifyPropertyChanged.PropertyChanged { add { PropertyChanged += value; } remove { PropertyChanged -= value; } }
        protected virtual void OnPropertyChanged(PropertyChangedEventArgs e) { var p = PropertyChanged; if (p != null) p(this, e); }
        protected virtual void OnCollectionChanged(NotifyCollectionChangedEventArgs e) { var c = CollectionChanged; if (c == null) return; busy++; try { c(this, e); } finally { busy--; } }
        protected void CheckReentrancy() { if (busy > 0 && CollectionChanged != null && CollectionChanged.GetInvocationList().Length > 1) throw new InvalidOperationException("Cannot change ObservableCollection during a CollectionChanged event."); }
        protected IDisposable BlockReentrancy() { busy++; return new Free(this); }
        sealed class Free : IDisposable { readonly ObservableCollection<T> o; internal Free(ObservableCollection<T> o) { this.o = o; } public void Dispose() { o.busy--; } }
        void Say(bool count, NotifyCollectionChangedEventArgs e) { if (count) OnPropertyChanged(new PropertyChangedEventArgs("Count")); OnPropertyChanged(new PropertyChangedEventArgs("Item[]")); OnCollectionChanged(e); }
        public void Move(int oldIndex, int newIndex) { MoveItem(oldIndex, newIndex); }
        protected override void ClearItems() { CheckReentrancy(); base.ClearItems(); Say(true, new NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction.Reset)); }
        protected override void RemoveItem(int index) { CheckReentrancy(); T x = this[index]; base.RemoveItem(index); Say(true, new NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction.Remove, null, x, -1, index)); }
        protected override void InsertItem(int index, T item) { CheckReentrancy(); base.InsertItem(index, item); Say(true, new NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction.Add, item, null, index, -1)); }
        protected override void SetItem(int index, T item) { CheckReentrancy(); T x = this[index]; base.SetItem(index, item); Say(false, new NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction.Replace, item, x, index, index)); }
        protected virtual void MoveItem(int oldIndex, int newIndex) { CheckReentrancy(); T x = this[oldIndex]; base.RemoveItem(oldIndex); base.InsertItem(newIndex, x); Say(false, new NotifyCollectionChangedEventArgs(NotifyCollectionChangedAction.Move, x, x, newIndex, oldIndex)); }
    }
    public class ReadOnlyDictionary<TKey, TValue> : IDictionary<TKey, TValue>, IReadOnlyDictionary<TKey, TValue>
    {
        readonly IDictionary<TKey, TValue> d;
        public ReadOnlyDictionary(IDictionary<TKey, TValue> dictionary) { Kernel.Need(dictionary, "dictionary"); d = dictionary; }
        static Exception No() { return new NotSupportedException("Collection is read-only."); }
        protected IDictionary<TKey, TValue> Dictionary { get { return d; } }
        public int Count { get { return d.Count; } }
        public TValue this[TKey key] { get { return d[key]; } }
        TValue IDictionary<TKey, TValue>.this[TKey key] { get { return d[key]; } set { throw No(); } }
        public bool ContainsKey(TKey key) { return d.ContainsKey(key); }
        public bool TryGetValue(TKey key, out TValue value) { return d.TryGetValue(key, out value); }
        public KeyCollection Keys { get { return new KeyCollection(d.Keys); } }
        public ValueCollection Values { get { return new ValueCollection(d.Values); } }
        ICollection<TKey> IDictionary<TKey, TValue>.Keys { get { return Keys; } }
        ICollection<TValue> IDictionary<TKey, TValue>.Values { get { return Values; } }
        IEnumerable<TKey> IReadOnlyDictionary<TKey, TValue>.Keys { get { return Keys; } }
        IEnumerable<TValue> IReadOnlyDictionary<TKey, TValue>.Values { get { return Values; } }
        public IEnumerator<KeyValuePair<TKey, TValue>> GetEnumerator() { return d.GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return d.GetEnumerator(); }
        bool ICollection<KeyValuePair<TKey, TValue>>.IsReadOnly { get { return true; } }
        bool ICollection<KeyValuePair<TKey, TValue>>.Contains(KeyValuePair<TKey, TValue> item) { return d.Contains(item); }
        void ICollection<KeyValuePair<TKey, TValue>>.CopyTo(KeyValuePair<TKey, TValue>[] array, int arrayIndex) { d.CopyTo(array, arrayIndex); }
        void IDictionary<TKey, TValue>.Add(TKey key, TValue value) { throw No(); }
        bool IDictionary<TKey, TValue>.Remove(TKey key) { throw No(); }
        void ICollection<KeyValuePair<TKey, TValue>>.Add(KeyValuePair<TKey, TValue> item) { throw No(); }
        void ICollection<KeyValuePair<TKey, TValue>>.Clear() { throw No(); }
        bool ICollection<KeyValuePair<TKey, TValue>>.Remove(KeyValuePair<TKey, TValue> item) { throw No(); }
        public abstract class Side<T> : ICollection<T>, IReadOnlyCollection<T>
        {
            readonly ICollection<T> c; internal Side(ICollection<T> c) { this.c = c; }
            public int Count { get { return c.Count; } }
            public void CopyTo(T[] array, int arrayIndex) { c.CopyTo(array, arrayIndex); }
            public IEnumerator<T> GetEnumerator() { return c.GetEnumerator(); }
            IEnumerator IEnumerable.GetEnumerator() { return c.GetEnumerator(); }
            public bool Contains(T item) { return c.Contains(item); }
            bool ICollection<T>.IsReadOnly { get { return true; } }
            void ICollection<T>.Add(T item) { throw No(); }
            void ICollection<T>.Clear() { throw No(); }
            bool ICollection<T>.Remove(T item) { throw No(); }
        }
        public sealed class KeyCollection : Side<TKey> { internal KeyCollection(ICollection<TKey> c) : base(c) { } }
        public sealed class ValueCollection : Side<TValue> { internal ValueCollection(ICollection<TValue> c) : base(c) { } }
    }
}
