// Collections.cs - Dictionary, HashSet, Queue and Stack for the .NET chip.  An object stays where it was put, and the place that
// was freed last is used first: that is the order in which .NET gives them back (measured: tests/assemblies/csharp50.cs).
// The chip keeps a Dictionary itself as long as its keys need no code of the program; this one is used for the others.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Collections;
using Alchemy;
namespace System.Collections.Generic
{
    // places with a hash, chained in buckets; next: the next in the chain, or -3 - the next free place
    struct Slot<K, V> { public int Hash; public int Next; public K Key; public V Value; }
    class Table<K, V>
    {
        public Slot<K, V>[] s; public int[] b; public int top, free = -1, gone, version; public readonly IEqualityComparer<K> c;
        public Table(IEqualityComparer<K> comparer) { c = Kernel.Plain(comparer); s = new Slot<K, V>[4]; b = new int[7]; }
        public int Count { get { return top - gone; } }
        int Hash(K k) { return Kernel.HashOf(c, k) & 0x7FFFFFFF; }
        public int Find(K k) { int h = Hash(k); for (int i = b[h % b.Length] - 1; i >= 0; i = s[i].Next) if (s[i].Hash == h && Kernel.Same(c, s[i].Key, k)) return i; return -1; }
        public int Put(K k, V v)
        {
            int h = Hash(k), i;
            if (gone > 0) { i = free; free = -3 - s[i].Next; gone--; }
            else
            {
                if (top == s.Length)
                {
                    var n = new Slot<K, V>[top * 2]; Array.Copy(s, n, top); s = n; b = new int[top * 2 + 1];
                    for (int j = 0; j < top; j++) { int at = s[j].Hash % b.Length; s[j].Next = b[at] - 1; b[at] = j + 1; }
                }
                i = top++;
            }
            int to = h % b.Length; s[i].Hash = h; s[i].Next = b[to] - 1; s[i].Key = k; s[i].Value = v; b[to] = i + 1;
            return i;
        }
        public bool Remove(K k)
        {
            int h = Hash(k), to = h % b.Length, last = -1;
            for (int i = b[to] - 1; i >= 0; last = i, i = s[i].Next)
                if (s[i].Hash == h && Kernel.Same(c, s[i].Key, k))
                {
                    if (last < 0) b[to] = s[i].Next + 1; else s[last].Next = s[i].Next;
                    s[i].Next = -3 - free; s[i].Key = default(K); s[i].Value = default(V); free = i; gone++;
                    return true;
                }
            return false;
        }
        public void Clear() { s = new Slot<K, V>[4]; b = new int[7]; top = 0; free = -1; gone = 0; }
        public int After(int i) { for (i++; i < top; i++) if (s[i].Next >= -1) return i; return top; }
    }
    public class Dictionary<TKey, TValue> : IDictionary<TKey, TValue>, IReadOnlyDictionary<TKey, TValue>
    {
        internal readonly Table<TKey, TValue> t;
        public Dictionary() { t = new Table<TKey, TValue>(null); }
        public Dictionary(int capacity) : this() { if (capacity < 0) throw new ArgumentOutOfRangeException("capacity"); }
        public Dictionary(IEqualityComparer<TKey> comparer) { t = new Table<TKey, TValue>(comparer); }
        public Dictionary(int capacity, IEqualityComparer<TKey> comparer) : this(comparer) { if (capacity < 0) throw new ArgumentOutOfRangeException("capacity"); }
        public Dictionary(IDictionary<TKey, TValue> dictionary) : this(dictionary, null) { }
        public Dictionary(IDictionary<TKey, TValue> dictionary, IEqualityComparer<TKey> comparer) : this(comparer) { Kernel.Need(dictionary, "dictionary"); foreach (var p in dictionary) Add(p.Key, p.Value); }
        public Dictionary(IEnumerable<KeyValuePair<TKey, TValue>> collection) : this() { Kernel.Need(collection, "collection"); foreach (var p in collection) Add(p.Key, p.Value); }
        static void Key(TKey k) { if (k == null) throw new ArgumentNullException("key"); }
        public int Count { get { return t.Count; } }
        public IEqualityComparer<TKey> Comparer { get { return t.c ?? EqualityComparer<TKey>.Default; } }
        bool ICollection<KeyValuePair<TKey, TValue>>.IsReadOnly { get { return false; } }
        public TValue this[TKey key]
        {
            get { Key(key); int i = t.Find(key); if (i < 0) throw new KeyNotFoundException("The given key '" + key.ToString() + "' was not present in the dictionary."); return t.s[i].Value; }
            set { Key(key); int i = t.Find(key); if (i >= 0) t.s[i].Value = value; else { t.Put(key, value); t.version++; } }
        }
        public void Add(TKey key, TValue value) { if (!TryAdd(key, value)) throw new ArgumentException("An item with the same key has already been added. Key: " + key.ToString()); }
        public bool TryAdd(TKey key, TValue value) { Key(key); if (t.Find(key) >= 0) return false; t.Put(key, value); t.version++; return true; }
        void ICollection<KeyValuePair<TKey, TValue>>.Add(KeyValuePair<TKey, TValue> p) { Add(p.Key, p.Value); }
        public bool ContainsKey(TKey key) { Key(key); return t.Find(key) >= 0; }
        public bool ContainsValue(TValue value) { for (int i = t.After(-1); i < t.top; i = t.After(i)) if (EqualityComparer<TValue>.Default.Equals(t.s[i].Value, value)) return true; return false; }
        bool ICollection<KeyValuePair<TKey, TValue>>.Contains(KeyValuePair<TKey, TValue> p) { int i = t.Find(p.Key); return i >= 0 && EqualityComparer<TValue>.Default.Equals(t.s[i].Value, p.Value); }
        public bool TryGetValue(TKey key, out TValue value) { Key(key); int i = t.Find(key); if (i < 0) { value = default(TValue); return false; } value = t.s[i].Value; return true; }
        public bool Remove(TKey key) { Key(key); return t.Remove(key); }
        public bool Remove(TKey key, out TValue value) { Key(key); int i = t.Find(key); if (i < 0) { value = default(TValue); return false; } value = t.s[i].Value; return t.Remove(key); }
        bool ICollection<KeyValuePair<TKey, TValue>>.Remove(KeyValuePair<TKey, TValue> p) { int i = t.Find(p.Key); return i >= 0 && EqualityComparer<TValue>.Default.Equals(t.s[i].Value, p.Value) && t.Remove(p.Key); }
        public void Clear() { t.Clear(); }
        void ICollection<KeyValuePair<TKey, TValue>>.CopyTo(KeyValuePair<TKey, TValue>[] array, int index) { Kernel.RoomOfKeys(array, index, Count); foreach (var p in this) array[index++] = p; }
        public KeyCollection Keys { get { return new KeyCollection(this); } }
        public ValueCollection Values { get { return new ValueCollection(this); } }
        ICollection<TKey> IDictionary<TKey, TValue>.Keys { get { return Keys; } } ICollection<TValue> IDictionary<TKey, TValue>.Values { get { return Values; } }
        IEnumerable<TKey> IReadOnlyDictionary<TKey, TValue>.Keys { get { return Keys; } } IEnumerable<TValue> IReadOnlyDictionary<TKey, TValue>.Values { get { return Values; } }
        public Enumerator GetEnumerator() { return new Enumerator(this); }
        IEnumerator<KeyValuePair<TKey, TValue>> IEnumerable<KeyValuePair<TKey, TValue>>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<KeyValuePair<TKey, TValue>>
        {
            Table<TKey, TValue> t; int i, version; KeyValuePair<TKey, TValue> now;
            internal Enumerator(Dictionary<TKey, TValue> d) { t = d.t; i = -1; version = t.version; now = default(KeyValuePair<TKey, TValue>); }
            public bool MoveNext() { if (version != t.version) throw Kernel.Changed(); i = t.After(i); if (i < t.top) { now = new KeyValuePair<TKey, TValue>(t.s[i].Key, t.s[i].Value); return true; } now = default(KeyValuePair<TKey, TValue>); return false; }
            public KeyValuePair<TKey, TValue> Current { get { return now; } } object IEnumerator.Current { get { return now; } }
            public void Dispose() { } void IEnumerator.Reset() { if (version != t.version) throw Kernel.Changed(); i = -1; }
        }
        public sealed class KeyCollection : ICollection<TKey>, IReadOnlyCollection<TKey>
        {
            readonly Dictionary<TKey, TValue> d; public KeyCollection(Dictionary<TKey, TValue> dictionary) { Kernel.Need(dictionary, "dictionary"); d = dictionary; }
            public int Count { get { return d.Count; } } bool ICollection<TKey>.IsReadOnly { get { return true; } }
            static Exception No() { return new NotSupportedException("Mutating a key collection derived from a dictionary is not allowed."); }
            void ICollection<TKey>.Add(TKey k) { throw No(); } void ICollection<TKey>.Clear() { throw No(); } bool ICollection<TKey>.Remove(TKey k) { throw No(); }
            public bool Contains(TKey k) { return d.ContainsKey(k); } public void CopyTo(TKey[] array, int index) { Kernel.RoomOfKeys(array, index, Count); foreach (TKey k in this) array[index++] = k; }
            public Enumerator GetEnumerator() { return new Enumerator(d); } IEnumerator<TKey> IEnumerable<TKey>.GetEnumerator() { return new Enumerator(d); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(d); }
            public struct Enumerator : IEnumerator<TKey>
            {
                Dictionary<TKey, TValue>.Enumerator e; internal Enumerator(Dictionary<TKey, TValue> d) { e = new Dictionary<TKey, TValue>.Enumerator(d); }
                public bool MoveNext() { return e.MoveNext(); } public TKey Current { get { return e.Current.Key; } } object IEnumerator.Current { get { return e.Current.Key; } } public void Dispose() { } void IEnumerator.Reset() { throw new NotSupportedException(); }
            }
        }
        public sealed class ValueCollection : ICollection<TValue>, IReadOnlyCollection<TValue>
        {
            readonly Dictionary<TKey, TValue> d; public ValueCollection(Dictionary<TKey, TValue> dictionary) { Kernel.Need(dictionary, "dictionary"); d = dictionary; }
            public int Count { get { return d.Count; } } bool ICollection<TValue>.IsReadOnly { get { return true; } }
            static Exception No() { return new NotSupportedException("Mutating a value collection derived from a dictionary is not allowed."); }
            void ICollection<TValue>.Add(TValue k) { throw No(); } void ICollection<TValue>.Clear() { throw No(); } bool ICollection<TValue>.Remove(TValue k) { throw No(); }
            bool ICollection<TValue>.Contains(TValue v) { return d.ContainsValue(v); } public void CopyTo(TValue[] array, int index) { Kernel.RoomOfKeys(array, index, Count); foreach (TValue k in this) array[index++] = k; }
            public Enumerator GetEnumerator() { return new Enumerator(d); } IEnumerator<TValue> IEnumerable<TValue>.GetEnumerator() { return new Enumerator(d); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(d); }
            public struct Enumerator : IEnumerator<TValue>
            {
                Dictionary<TKey, TValue>.Enumerator e; internal Enumerator(Dictionary<TKey, TValue> d) { e = new Dictionary<TKey, TValue>.Enumerator(d); }
                public bool MoveNext() { return e.MoveNext(); } public TValue Current { get { return e.Current.Value; } } object IEnumerator.Current { get { return e.Current.Value; } } public void Dispose() { } void IEnumerator.Reset() { throw new NotSupportedException(); }
            }
        }
    }
    public class HashSet<T> : ISet<T>, IReadOnlyCollection<T>, IReadOnlySet<T>
    {
        internal Table<T, bool> t;
        public HashSet() { t = new Table<T, bool>(null); }
        public HashSet(int capacity) : this() { if (capacity < 0) throw new ArgumentOutOfRangeException("capacity"); }
        public HashSet(IEqualityComparer<T> comparer) { t = new Table<T, bool>(comparer); }
        public HashSet(IEnumerable<T> collection) : this(collection, null) { }
        public HashSet(IEnumerable<T> collection, IEqualityComparer<T> comparer) : this(comparer) { Kernel.Need(collection, "collection"); foreach (T x in collection) Add(x); }
        public int Count { get { return t.Count; } } bool ICollection<T>.IsReadOnly { get { return false; } } public IEqualityComparer<T> Comparer { get { return t.c ?? EqualityComparer<T>.Default; } }
        public bool Add(T item) { if (t.Find(item) >= 0) return false; t.Put(item, true); t.version++; return true; } void ICollection<T>.Add(T item) { Add(item); }
        public bool Contains(T item) { return t.Find(item) >= 0; } public bool Remove(T item) { return t.Remove(item); } public void Clear() { t.Clear(); }
        public bool TryGetValue(T equalValue, out T actualValue) { int i = t.Find(equalValue); actualValue = i < 0 ? default(T) : t.s[i].Key; return i >= 0; }
        public void CopyTo(T[] array) { CopyTo(array, 0); } public void CopyTo(T[] array, int index) { Kernel.Room(array, index, Count, "arrayIndex"); foreach (T x in this) array[index++] = x; }
        static void Other(object o) { Kernel.Need(o, "other"); }
        HashSet<T> Of(IEnumerable<T> o) { Other(o); var h = o as HashSet<T>; return h != null && object.ReferenceEquals(h.t.c, t.c) ? h : new HashSet<T>(o, t.c); }
        public void UnionWith(IEnumerable<T> other) { Other(other); foreach (T x in other) Add(x); }
        public void ExceptWith(IEnumerable<T> other) { Other(other); if (Count == 0) return; if (object.ReferenceEquals(other, this)) { Clear(); return; } foreach (T x in other) Remove(x); }
        public void IntersectWith(IEnumerable<T> other) { var h = Of(other); if (object.ReferenceEquals(h, this)) return; for (int i = t.After(-1); i < t.top; i = t.After(i)) if (!h.Contains(t.s[i].Key)) Remove(t.s[i].Key); }
        public void SymmetricExceptWith(IEnumerable<T> other) { Other(other); if (Count == 0) { UnionWith(other); return; } if (object.ReferenceEquals(other, this)) { Clear(); return; } foreach (T x in Of(other)) if (!Remove(x)) Add(x); }
        public bool IsSubsetOf(IEnumerable<T> other) { var h = Of(other); foreach (T x in this) if (!h.Contains(x)) return false; return true; }
        public bool IsSupersetOf(IEnumerable<T> other) { Other(other); foreach (T x in other) if (!Contains(x)) return false; return true; }
        public bool IsProperSubsetOf(IEnumerable<T> other) { var h = Of(other); return Count < h.Count && IsSubsetOf(h); }
        public bool IsProperSupersetOf(IEnumerable<T> other) { var h = Of(other); return Count > h.Count && IsSupersetOf(h); }
        public bool Overlaps(IEnumerable<T> other) { Other(other); foreach (T x in other) if (Contains(x)) return true; return false; }
        public bool SetEquals(IEnumerable<T> other) { var h = Of(other); return Count == h.Count && IsSupersetOf(h); }
        public int RemoveWhere(Predicate<T> match) { Kernel.Need(match, "match"); int n = 0; for (int i = t.After(-1); i < t.top; i = t.After(i)) { T x = t.s[i].Key; if (match(x) && Remove(x)) n++; } return n; }
        public Enumerator GetEnumerator() { return new Enumerator(this); } IEnumerator<T> IEnumerable<T>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<T>
        {
            Table<T, bool> t; int i, version; T now; internal Enumerator(HashSet<T> h) { t = h.t; i = -1; version = t.version; now = default(T); }
            public bool MoveNext() { if (version != t.version) throw Kernel.Changed(); i = t.After(i); if (i < t.top) { now = t.s[i].Key; return true; } now = default(T); return false; }
            public T Current { get { return now; } } object IEnumerator.Current { get { return now; } } public void Dispose() { } void IEnumerator.Reset() { if (version != t.version) throw Kernel.Changed(); i = -1; }
        }
    }
    public class Queue<T> : IReadOnlyCollection<T>, ICollection
    {
        T[] a = new T[4]; int head, n, version;
        public Queue() { } public Queue(int capacity) { if (capacity < 0) throw Kernel.Negative("capacity", capacity); }
        public Queue(IEnumerable<T> collection) { Kernel.Need(collection, "collection"); foreach (T x in collection) Enqueue(x); version = 0; }
        public int Count { get { return n; } } bool ICollection.IsSynchronized { get { return false; } } object ICollection.SyncRoot { get { return this; } }
        void ICollection.CopyTo(Array array, int index) { throw new NotSupportedException(); }
        internal T At(int i) { return a[(head + i) % a.Length]; }
        public void Enqueue(T item) { if (n == a.Length) { var b = new T[n * 2]; for (int i = 0; i < n; i++) b[i] = At(i); a = b; head = 0; } a[(head + n++) % a.Length] = item; version++; }
        public T Dequeue() { T r; if (!TryDequeue(out r)) throw new InvalidOperationException("Queue empty."); return r; }
        public bool TryDequeue(out T result) { if (n == 0) { result = default(T); return false; } result = a[head]; a[head] = default(T); head = (head + 1) % a.Length; n--; version++; return true; }
        public T Peek() { if (n == 0) throw new InvalidOperationException("Queue empty."); return a[head]; }
        public bool TryPeek(out T result) { result = n == 0 ? default(T) : a[head]; return n > 0; }
        public bool Contains(T item) { for (int i = 0; i < n; i++) if (EqualityComparer<T>.Default.Equals(At(i), item)) return true; return false; }
        public void Clear() { a = new T[4]; head = n = 0; version++; }
        public T[] ToArray() { var r = new T[n]; for (int i = 0; i < n; i++) r[i] = At(i); return r; }
        public void CopyTo(T[] array, int arrayIndex) { Kernel.RoomOfLine(array, arrayIndex, n, Environment.Version.Major < 9); for (int i = 0; i < n; i++) array[arrayIndex + i] = At(i); }
        public Enumerator GetEnumerator() { return new Enumerator(this); } IEnumerator<T> IEnumerable<T>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<T>
        {
            Queue<T> q; int i, version; internal Enumerator(Queue<T> o) { q = o; i = -1; version = o.version; }
            public bool MoveNext() { if (version != q.version) throw Kernel.Changed(); if (i == -2) return false; if (++i < q.n) return true; i = -2; return false; }
            public T Current { get { if (i < 0) throw new InvalidOperationException(i == -1 ? "Enumeration has not started. Call MoveNext." : "Enumeration already finished."); return q.At(i); } } object IEnumerator.Current { get { return Current; } }
            public void Dispose() { i = -2; } void IEnumerator.Reset() { if (version != q.version) throw Kernel.Changed(); i = -1; }
        }
    }
    public class Stack<T> : IReadOnlyCollection<T>, ICollection
    {
        T[] a = new T[4]; int n, version;
        public Stack() { } public Stack(int capacity) { if (capacity < 0) throw Kernel.Negative("capacity", capacity); }
        public Stack(IEnumerable<T> collection) { Kernel.Need(collection, "collection"); foreach (T x in collection) Push(x); version = 0; }
        public int Count { get { return n; } } bool ICollection.IsSynchronized { get { return false; } } object ICollection.SyncRoot { get { return this; } }
        void ICollection.CopyTo(Array array, int index) { throw new NotSupportedException(); }
        public void Push(T item) { if (n == a.Length) { var b = new T[n * 2]; Array.Copy(a, b, n); a = b; } a[n++] = item; version++; }
        public T Pop() { T r; if (!TryPop(out r)) throw new InvalidOperationException("Stack empty."); return r; }
        public bool TryPop(out T result) { if (n == 0) { result = default(T); return false; } result = a[--n]; a[n] = default(T); version++; return true; }
        public T Peek() { if (n == 0) throw new InvalidOperationException("Stack empty."); return a[n - 1]; }
        public bool TryPeek(out T result) { result = n == 0 ? default(T) : a[n - 1]; return n > 0; }
        public bool Contains(T item) { for (int i = n - 1; i >= 0; i--) if (EqualityComparer<T>.Default.Equals(a[i], item)) return true; return false; }
        public void Clear() { a = new T[4]; n = 0; version++; }
        public T[] ToArray() { var r = new T[n]; for (int i = 0; i < n; i++) r[i] = a[n - 1 - i]; return r; }
        public void CopyTo(T[] array, int arrayIndex) { Kernel.RoomOfLine(array, arrayIndex, n, true); for (int i = 0; i < n; i++) array[arrayIndex + i] = a[n - 1 - i]; }
        public Enumerator GetEnumerator() { return new Enumerator(this); } IEnumerator<T> IEnumerable<T>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<T>
        {
            Stack<T> s; int i, version; internal Enumerator(Stack<T> o) { s = o; i = -2; version = o.version; }
            public bool MoveNext() { if (version != s.version) throw Kernel.Changed(); if (i == -2) i = s.n; if (i < 0) return false; i--; return i >= 0; }
            public T Current { get { if (i < 0) throw new InvalidOperationException(i == -2 ? "Enumeration has not started. Call MoveNext." : "Enumeration already finished."); return s.a[i]; } } object IEnumerator.Current { get { return Current; } }
            public void Dispose() { i = -1; } void IEnumerator.Reset() { if (version != s.version) throw Kernel.Changed(); i = -2; }
        }
    }
}
