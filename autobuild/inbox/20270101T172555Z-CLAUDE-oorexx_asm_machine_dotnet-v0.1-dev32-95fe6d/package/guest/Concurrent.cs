// Concurrent.cs - the collections that several threads may use, and ReaderWriterLockSlim, for the .NET chip (dev28).
// Threads take turns and change only where they wait (Threads.cs), so these need no locks.  The order in which .NET goes
// through a ConcurrentDictionary is not laid down; here it is the one in which the keys came.
// Measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp89.cs, csharp92.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Threading;
using Alchemy;
namespace System.Collections.Concurrent
{
    public interface IProducerConsumerCollection<T> : IEnumerable<T> { int Count { get; } bool TryAdd(T item); bool TryTake(out T item); T[] ToArray(); void CopyTo(T[] array, int index); }
    // The table of ConcurrentDictionary: the keys in the order in which they came
    sealed class Store<K, V>
    {
        readonly IEqualityComparer<K> c; int[] first = new int[16], next = new int[16], hash = new int[16]; K[] k = new K[16]; V[] v = new V[16]; bool[] there = new bool[16]; int used, count;
        internal Store(IEqualityComparer<K> c) { this.c = Kernel.Plain(c); }
        internal int Count { get { return count; } }
        int Find(K key, int h) { for (int i = first[h & (first.Length - 1)]; i > 0; i = next[i - 1]) if (hash[i - 1] == h && Kernel.Same(c, k[i - 1], key)) return i - 1; return -1; }
        internal bool ContainsKey(K key) { return Find(key, Kernel.HashOf(c, key)) >= 0; }
        internal bool TryGetValue(K key, out V value) { int i = Find(key, Kernel.HashOf(c, key)); value = i < 0 ? default(V) : v[i]; return i >= 0; }
        internal V this[K key] { set { int i = Find(key, Kernel.HashOf(c, key)); if (i < 0) Add(key, value); else v[i] = value; } }
        internal void Add(K key, V value)
        {
            if (used == k.Length)
            {
                int n = count * 2 >= used ? used * 2 : used, m = 0; var k2 = new K[n]; var v2 = new V[n]; var h2 = new int[n]; var t2 = new bool[n];
                for (int i = 0; i < used; i++) if (there[i]) { k2[m] = k[i]; v2[m] = v[i]; h2[m] = hash[i]; t2[m++] = true; }
                k = k2; v = v2; hash = h2; there = t2; used = m; first = new int[n]; next = new int[n];
                for (int i = 0; i < m; i++) { int b = hash[i] & (n - 1); next[i] = first[b]; first[b] = i + 1; }
            }
            int h = Kernel.HashOf(c, key), at = h & (first.Length - 1);
            k[used] = key; v[used] = value; hash[used] = h; there[used] = true; next[used] = first[at]; first[at] = ++used; count++;
        }
        internal bool Remove(K key)
        {
            int h = Kernel.HashOf(c, key), i = Find(key, h); if (i < 0) return false;
            int b = h & (first.Length - 1); if (first[b] == i + 1) first[b] = next[i]; else { int p = first[b] - 1; while (next[p] != i + 1) p = next[p] - 1; next[p] = next[i]; }
            there[i] = false; k[i] = default(K); v[i] = default(V); count--; return true;
        }
        internal void Clear() { first = new int[16]; next = new int[16]; hash = new int[16]; k = new K[16]; v = new V[16]; there = new bool[16]; used = count = 0; }
        internal List<K> Keys() { var a = new List<K>(); for (int i = 0; i < used; i++) if (there[i]) a.Add(k[i]); return a; }
        internal List<V> Values() { var a = new List<V>(); for (int i = 0; i < used; i++) if (there[i]) a.Add(v[i]); return a; }
        internal List<KeyValuePair<K, V>> Pairs() { var a = new List<KeyValuePair<K, V>>(); for (int i = 0; i < used; i++) if (there[i]) a.Add(new KeyValuePair<K, V>(k[i], v[i])); return a; }
    }
    public class ConcurrentDictionary<TKey, TValue> : IDictionary<TKey, TValue>, IReadOnlyDictionary<TKey, TValue>
    {
        readonly Store<TKey, TValue> d;
        static void Key(TKey k) { if (k == null) throw new ArgumentNullException("key"); }
        public ConcurrentDictionary() { d = new Store<TKey, TValue>(null); }
        public ConcurrentDictionary(IEqualityComparer<TKey> comparer) { d = new Store<TKey, TValue>(comparer); }
        public ConcurrentDictionary(int concurrencyLevel, int capacity) { Check(concurrencyLevel, capacity); d = new Store<TKey, TValue>(null); }
        public ConcurrentDictionary(int concurrencyLevel, int capacity, IEqualityComparer<TKey> comparer) { Check(concurrencyLevel, capacity); d = new Store<TKey, TValue>(comparer); }
        public ConcurrentDictionary(IEnumerable<KeyValuePair<TKey, TValue>> collection) : this(collection, null) { }
        public ConcurrentDictionary(IEnumerable<KeyValuePair<TKey, TValue>> collection, IEqualityComparer<TKey> comparer) { Kernel.Need(collection, "collection"); d = new Store<TKey, TValue>(comparer); foreach (var p in collection) if (!TryAdd(p.Key, p.Value)) throw new ArgumentException("The source argument contains duplicate keys."); }
        static void Check(int level, int capacity) { if (level == 0 || level < -1) throw new ArgumentOutOfRangeException("concurrencyLevel", "The concurrencyLevel argument must be positive, or -1 to indicate a default level."); if (capacity < 0) throw Kernel.Negative("capacity", capacity); }
        public int Count { get { return d.Count; } }
        public bool IsEmpty { get { return d.Count == 0; } }
        public TValue this[TKey key] { get { Key(key); TValue v; if (!d.TryGetValue(key, out v)) throw new KeyNotFoundException("The given key '" + key.ToString() + "' was not present in the dictionary."); return v; } set { Key(key); d[key] = value; } }
        public ICollection<TKey> Keys { get { return new System.Collections.ObjectModel.ReadOnlyCollection<TKey>(d.Keys()); } }
        public ICollection<TValue> Values { get { return new System.Collections.ObjectModel.ReadOnlyCollection<TValue>(d.Values()); } }
        IEnumerable<TKey> IReadOnlyDictionary<TKey, TValue>.Keys { get { return Keys; } }
        IEnumerable<TValue> IReadOnlyDictionary<TKey, TValue>.Values { get { return Values; } }
        public bool ContainsKey(TKey key) { Key(key); return d.ContainsKey(key); }
        public bool TryGetValue(TKey key, out TValue value) { Key(key); return d.TryGetValue(key, out value); }
        public bool TryAdd(TKey key, TValue value) { Key(key); if (d.ContainsKey(key)) return false; d.Add(key, value); return true; }
        public bool TryRemove(TKey key, out TValue value) { Key(key); if (!d.TryGetValue(key, out value)) return false; d.Remove(key); return true; }
        public bool TryRemove(KeyValuePair<TKey, TValue> item) { if (item.Key == null) throw new ArgumentNullException("item", "TKey is a reference type and item.Key is null."); TValue v; if (!d.TryGetValue(item.Key, out v) || !Kernel.Same(null, v, item.Value)) return false; d.Remove(item.Key); return true; }
        public bool TryUpdate(TKey key, TValue newValue, TValue comparisonValue) { Key(key); TValue v; if (!d.TryGetValue(key, out v) || !Kernel.Same(null, v, comparisonValue)) return false; d[key] = newValue; return true; }
        public TValue GetOrAdd(TKey key, TValue value) { Key(key); TValue v; if (d.TryGetValue(key, out v)) return v; d[key] = value; return value; }
        public TValue GetOrAdd(TKey key, Func<TKey, TValue> valueFactory) { Key(key); Kernel.Need(valueFactory, "valueFactory"); TValue v; return d.TryGetValue(key, out v) ? v : GetOrAdd(key, valueFactory(key)); }
        public TValue GetOrAdd<TArg>(TKey key, Func<TKey, TArg, TValue> valueFactory, TArg factoryArgument) { Key(key); Kernel.Need(valueFactory, "valueFactory"); TValue v; return d.TryGetValue(key, out v) ? v : GetOrAdd(key, valueFactory(key, factoryArgument)); }
        public TValue AddOrUpdate(TKey key, TValue addValue, Func<TKey, TValue, TValue> updateValueFactory) { Key(key); Kernel.Need(updateValueFactory, "updateValueFactory"); return Put(key, k => addValue, updateValueFactory); }
        public TValue AddOrUpdate(TKey key, Func<TKey, TValue> addValueFactory, Func<TKey, TValue, TValue> updateValueFactory) { Key(key); Kernel.Need(addValueFactory, "addValueFactory"); Kernel.Need(updateValueFactory, "updateValueFactory"); return Put(key, addValueFactory, updateValueFactory); }
        TValue Put(TKey key, Func<TKey, TValue> add, Func<TKey, TValue, TValue> update) { while (true) { TValue v, n; if (d.TryGetValue(key, out v)) { n = update(key, v); if (TryUpdate(key, n, v)) return n; } else { n = add(key); if (TryAdd(key, n)) return n; } } }
        public void Clear() { d.Clear(); }
        public KeyValuePair<TKey, TValue>[] ToArray() { return d.Pairs().ToArray(); }
        public IEnumerator<KeyValuePair<TKey, TValue>> GetEnumerator() { return ((IEnumerable<KeyValuePair<TKey, TValue>>)d.Pairs()).GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        void IDictionary<TKey, TValue>.Add(TKey key, TValue value) { if (!TryAdd(key, value)) throw new ArgumentException("The key already existed in the dictionary."); }
        bool IDictionary<TKey, TValue>.Remove(TKey key) { TValue v; return TryRemove(key, out v); }
        bool ICollection<KeyValuePair<TKey, TValue>>.IsReadOnly { get { return false; } }
        void ICollection<KeyValuePair<TKey, TValue>>.Add(KeyValuePair<TKey, TValue> p) { ((IDictionary<TKey, TValue>)this).Add(p.Key, p.Value); }
        bool ICollection<KeyValuePair<TKey, TValue>>.Contains(KeyValuePair<TKey, TValue> p) { TValue v; return TryGetValue(p.Key, out v) && Kernel.Same(null, v, p.Value); }
        bool ICollection<KeyValuePair<TKey, TValue>>.Remove(KeyValuePair<TKey, TValue> p) { return TryRemove(p); }
        void ICollection<KeyValuePair<TKey, TValue>>.CopyTo(KeyValuePair<TKey, TValue>[] array, int index) { Kernel.Need(array, "array"); foreach (var p in ToArray()) array[index++] = p; }
    }
    public class ConcurrentQueue<T> : IProducerConsumerCollection<T>, IReadOnlyCollection<T>
    {
        readonly Queue<T> q = new Queue<T>();
        public ConcurrentQueue() { } public ConcurrentQueue(IEnumerable<T> collection) { Kernel.Need(collection, "collection"); foreach (T x in collection) q.Enqueue(x); }
        public int Count { get { return q.Count; } } public bool IsEmpty { get { return q.Count == 0; } }
        public void Enqueue(T item) { q.Enqueue(item); }
        public bool TryDequeue(out T result) { if (q.Count == 0) { Kernel.Ask(); result = default(T); return false; } result = q.Dequeue(); return true; }
        public bool TryPeek(out T result) { if (q.Count == 0) { Kernel.Ask(); result = default(T); return false; } result = q.Peek(); return true; }
        public void Clear() { q.Clear(); } public T[] ToArray() { return q.ToArray(); } public void CopyTo(T[] array, int index) { Kernel.Room(array, index, q.Count, "index"); q.CopyTo(array, index); }
        bool IProducerConsumerCollection<T>.TryAdd(T item) { Enqueue(item); return true; } bool IProducerConsumerCollection<T>.TryTake(out T item) { return TryDequeue(out item); }
        public IEnumerator<T> GetEnumerator() { return ((IEnumerable<T>)new List<T>(q)).GetEnumerator(); } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    public class ConcurrentStack<T> : IProducerConsumerCollection<T>, IReadOnlyCollection<T>
    {
        readonly List<T> s = new List<T>();
        public ConcurrentStack() { } public ConcurrentStack(IEnumerable<T> collection) { Kernel.Need(collection, "collection"); foreach (T x in collection) s.Add(x); }
        public int Count { get { return s.Count; } } public bool IsEmpty { get { return s.Count == 0; } }
        public void Push(T item) { s.Add(item); } public void PushRange(T[] items) { Kernel.Need(items, "items"); foreach (T x in items) s.Add(x); }
        public bool TryPop(out T result) { if (s.Count == 0) { Kernel.Ask(); result = default(T); return false; } result = s[s.Count - 1]; s.RemoveAt(s.Count - 1); return true; }
        public int TryPopRange(T[] items) { Kernel.Need(items, "items"); int k = 0; while (k < items.Length && TryPop(out items[k])) k++; return k; }
        public bool TryPeek(out T result) { if (s.Count == 0) { Kernel.Ask(); result = default(T); return false; } result = s[s.Count - 1]; return true; }
        public void Clear() { s.Clear(); } public T[] ToArray() { var a = new T[s.Count]; for (int i = 0; i < a.Length; i++) a[i] = s[a.Length - 1 - i]; return a; } public void CopyTo(T[] array, int index) { Kernel.Need(array, "array"); foreach (T x in ToArray()) array[index++] = x; }
        bool IProducerConsumerCollection<T>.TryAdd(T item) { Push(item); return true; } bool IProducerConsumerCollection<T>.TryTake(out T item) { return TryPop(out item); }
        public IEnumerator<T> GetEnumerator() { return ((IEnumerable<T>)ToArray()).GetEnumerator(); } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    // The one that came last is the first that goes: so .NET has it for the thread that put it in
    public class ConcurrentBag<T> : IProducerConsumerCollection<T>, IReadOnlyCollection<T>
    {
        readonly ConcurrentStack<T> s;
        public ConcurrentBag() { s = new ConcurrentStack<T>(); } public ConcurrentBag(IEnumerable<T> collection) { s = new ConcurrentStack<T>(collection); }
        public int Count { get { return s.Count; } } public bool IsEmpty { get { return s.IsEmpty; } } public void Add(T item) { s.Push(item); }
        public bool TryTake(out T result) { return s.TryPop(out result); } public bool TryPeek(out T result) { return s.TryPeek(out result); }
        public void Clear() { s.Clear(); } public T[] ToArray() { return s.ToArray(); } public void CopyTo(T[] array, int index) { s.CopyTo(array, index); }
        bool IProducerConsumerCollection<T>.TryAdd(T item) { Add(item); return true; }
        public IEnumerator<T> GetEnumerator() { return s.GetEnumerator(); } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    public class BlockingCollection<T> : IEnumerable<T>, IDisposable
    {
        readonly IProducerConsumerCollection<T> q; readonly int bound; bool over, disposed;
        public BlockingCollection() : this(new ConcurrentQueue<T>()) { } public BlockingCollection(int boundedCapacity) : this(new ConcurrentQueue<T>(), boundedCapacity) { }
        public BlockingCollection(IProducerConsumerCollection<T> collection) { Kernel.Need(collection, "collection"); q = collection; bound = -1; }
        public BlockingCollection(IProducerConsumerCollection<T> collection, int boundedCapacity) { if (boundedCapacity < 1) throw new ArgumentOutOfRangeException("boundedCapacity", boundedCapacity, "boundedCapacity ('" + boundedCapacity + "') must be a non-negative and non-zero value."); Kernel.Need(collection, "collection"); if (collection.Count > boundedCapacity) throw new ArgumentException("The collection argument contains more items than are allowed by the boundedCapacity."); q = collection; bound = boundedCapacity; }
        void Live() { if (disposed) throw new ObjectDisposedException(GetType().FullName); }
        static void Limit(int ms) { if (ms < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout", ms, "The specified timeout must represent a value between -1 and 2147483647, inclusive."); }
        public int Count { get { Live(); return q.Count; } } public int BoundedCapacity { get { Live(); return bound; } } public bool IsAddingCompleted { get { Live(); return over; } } public bool IsCompleted { get { Live(); Kernel.Ask(); return over && q.Count == 0; } }
        public void Add(T item) { TryAdd(item, -1, default(CancellationToken)); } public void Add(T item, CancellationToken cancellationToken) { TryAdd(item, -1, cancellationToken); }
        public bool TryAdd(T item) { return TryAdd(item, 0, default(CancellationToken)); } public bool TryAdd(T item, int millisecondsTimeout) { return TryAdd(item, millisecondsTimeout, default(CancellationToken)); } public bool TryAdd(T item, TimeSpan timeout) { return TryAdd(item, (int)timeout.TotalMilliseconds, default(CancellationToken)); }
        static Exception Closed() { return new InvalidOperationException("The collection has been marked as complete with regards to additions."); }
        public bool TryAdd(T item, int millisecondsTimeout, CancellationToken cancellationToken)
        {
            Live(); Limit(millisecondsTimeout); cancellationToken.ThrowIfCancellationRequested(); if (over) throw Closed();
            try { if (!Waiting.For(this, () => over || bound < 0 || q.Count < bound, millisecondsTimeout, cancellationToken, 32)) return false; } catch (OperationCanceledException) { throw new OperationCanceledException("The operation was canceled.", cancellationToken); }
            if (over) throw new InvalidOperationException("CompleteAdding may not be used concurrently with additions to the collection.");
            if (!q.TryAdd(item)) throw new InvalidOperationException("The underlying collection didn't accept the item."); Kernel.Wake(this, true); return true;
        }
        public T Take() { return Take(default(CancellationToken)); }
        public T Take(CancellationToken cancellationToken) { T v; if (!TryTake(out v, -1, cancellationToken)) throw new InvalidOperationException("The collection argument is empty and has been marked as complete with regards to additions."); return v; }
        public bool TryTake(out T item) { return TryTake(out item, 0, default(CancellationToken)); } public bool TryTake(out T item, int millisecondsTimeout) { return TryTake(out item, millisecondsTimeout, default(CancellationToken)); } public bool TryTake(out T item, TimeSpan timeout) { return TryTake(out item, (int)timeout.TotalMilliseconds, default(CancellationToken)); }
        public bool TryTake(out T item, int millisecondsTimeout, CancellationToken cancellationToken)
        {
            Live(); Limit(millisecondsTimeout); item = default(T); cancellationToken.ThrowIfCancellationRequested();
            try { if (!Waiting.For(this, () => over || q.Count > 0, millisecondsTimeout, cancellationToken, 32) || q.Count == 0) return false; } catch (OperationCanceledException) { throw new OperationCanceledException("The operation was canceled.", cancellationToken); }
            q.TryTake(out item); Kernel.Wake(this, true); return true;
        }
        public void CompleteAdding() { Live(); over = true; Kernel.Wake(this, true); }
        public IEnumerable<T> GetConsumingEnumerable() { return GetConsumingEnumerable(default(CancellationToken)); }
        public IEnumerable<T> GetConsumingEnumerable(CancellationToken cancellationToken) { T v; while (TryTake(out v, -1, cancellationToken)) yield return v; }
        public T[] ToArray() { Live(); return q.ToArray(); } public void CopyTo(T[] array, int index) { Live(); q.CopyTo(array, index); }
        IEnumerator<T> IEnumerable<T>.GetEnumerator() { Live(); return q.GetEnumerator(); } IEnumerator IEnumerable.GetEnumerator() { Live(); return q.GetEnumerator(); }
        public void Dispose() { disposed = true; }
    }
}
namespace System.Threading
{
    public class ReaderWriterLockSlim : IDisposable
    {
        readonly Dictionary<int, int> readers = new Dictionary<int, int>(); int writer, upgrader, waiting; readonly bool again; int deep;
        public ReaderWriterLockSlim() { } public ReaderWriterLockSlim(LockRecursionPolicy recursionPolicy) { again = recursionPolicy == LockRecursionPolicy.SupportsRecursion; if (again) Kernel.Refuse("ReaderWriterLockSlim with SupportsRecursion", "Without recursion it is modelled."); }
        public LockRecursionPolicy RecursionPolicy { get { return again ? LockRecursionPolicy.SupportsRecursion : LockRecursionPolicy.NoRecursion; } }
        public bool IsReadLockHeld { get { return readers.ContainsKey(Kernel.Here()); } } public bool IsWriteLockHeld { get { return writer == Kernel.Here(); } } public bool IsUpgradeableReadLockHeld { get { return upgrader == Kernel.Here(); } } public int CurrentReadCount { get { return readers.Count; } }
        static Exception Twice(string text) { return new LockRecursionException(text); }
        public void EnterReadLock() { TryEnterReadLock(-1); } public void EnterWriteLock() { TryEnterWriteLock(-1); } public void EnterUpgradeableReadLock() { TryEnterUpgradeableReadLock(-1); }
        static void Limit(int ms) { if (ms < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout"); }
        public bool TryEnterReadLock(int millisecondsTimeout)
        {
            Limit(millisecondsTimeout); int me = Kernel.Here(); if (writer == me) throw Twice("A read lock may not be acquired with the write lock held in this mode."); if (readers.ContainsKey(me)) throw Twice("Recursive read lock acquisitions not allowed in this mode.");
            if (!Waiting.For(this, () => writer == 0 && (waiting == 0 || upgrader == me), millisecondsTimeout, default(CancellationToken), 32)) return false; readers[me] = 1; return true;
        }
        public bool TryEnterWriteLock(int millisecondsTimeout)
        {
            Limit(millisecondsTimeout); int me = Kernel.Here(); if (writer == me) throw Twice("Recursive write lock acquisitions not allowed in this mode."); if (readers.ContainsKey(me)) throw Twice("Write lock may not be acquired with read lock held. This pattern is prone to deadlocks. Please ensure that read locks are released before taking a write lock. If an upgrade is necessary, use an upgrade lock in place of the read lock.");
            waiting++; bool ok = Waiting.For(this, () => writer == 0 && readers.Count == 0 && (upgrader == 0 || upgrader == me), millisecondsTimeout, default(CancellationToken), 32); waiting--; if (ok) writer = me; else Kernel.Wake(this, true); return ok;
        }
        public bool TryEnterUpgradeableReadLock(int millisecondsTimeout)
        {
            Limit(millisecondsTimeout); int me = Kernel.Here(); if (upgrader == me) throw Twice("Recursive upgradeable lock acquisitions not allowed in this mode."); if (writer == me) throw Twice("Upgradeable lock may not be acquired with write lock held in this mode. Acquiring Upgradeable lock gives the ability to read along with an option to upgrade to a writer."); if (readers.ContainsKey(me)) throw Twice("Upgradeable lock may not be acquired with read lock held.");
            if (!Waiting.For(this, () => writer == 0 && upgrader == 0 && waiting == 0, millisecondsTimeout, default(CancellationToken), 32)) return false; upgrader = me; return true;
        }
        public void ExitReadLock() { if (!readers.Remove(Kernel.Here())) throw new SynchronizationLockException("The read lock is being released without being held."); Kernel.Wake(this, true); }
        public void ExitWriteLock() { if (writer != Kernel.Here()) throw new SynchronizationLockException("The write lock is being released without being held."); writer = 0; Kernel.Wake(this, true); }
        public void ExitUpgradeableReadLock() { if (upgrader != Kernel.Here()) throw new SynchronizationLockException("The upgradeable lock is being released without being held."); upgrader = 0; Kernel.Wake(this, true); }
        public void Dispose() { deep = 0; }
    }
}
