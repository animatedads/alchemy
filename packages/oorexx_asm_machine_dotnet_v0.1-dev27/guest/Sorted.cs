// Sorted.cs - SortedDictionary, SortedList, SortedSet, LinkedList and PriorityQueue for the .NET chip (dev25).
// The sorted ones keep an array in order, where .NET has a tree: what they hold, their order and their exceptions are the same; how often
// a comparer of the program is called is not.  PriorityQueue is the heap with four children of .NET, because the order of equal priorities shows.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Collections;
using Alchemy;
namespace System.Collections.Generic
{
    class Row<K, V>
    {
        public readonly List<K> k = new List<K>(); public readonly List<V> v = new List<V>(); public readonly IComparer<K> c; public int version;
        public Row(IComparer<K> comparer) { c = comparer ?? Comparer<K>.Default; }
        public int Find(K key) { int lo = 0, hi = k.Count - 1; while (lo <= hi) { int i = lo + ((hi - lo) >> 1), r = c.Compare(k[i], key); if (r == 0) return i; if (r < 0) lo = i + 1; else hi = i - 1; } return ~lo; }
        public void Insert(int i, K key, V value) { k.Insert(i, key); v.Insert(i, value); version++; }
        public void RemoveAt(int i) { k.RemoveAt(i); v.RemoveAt(i); version++; }
        public void Clear() { k.Clear(); v.Clear(); version++; }
        public IEnumerator<T> Each<T>(Func<int, T> at) { int was = version; for (int i = 0; ; i++) { if (was != version) throw Kernel.Moved(); if (i >= k.Count) break; yield return at(i); } }
    }
    public class SortedDictionary<TKey, TValue> : IDictionary<TKey, TValue>, IReadOnlyDictionary<TKey, TValue>
    {
        internal readonly Row<TKey, TValue> r;
        public SortedDictionary() : this((IComparer<TKey>)null) { } public SortedDictionary(IComparer<TKey> comparer) { r = new Row<TKey, TValue>(comparer); }
        public SortedDictionary(IDictionary<TKey, TValue> dictionary) : this(dictionary, null) { } public SortedDictionary(IDictionary<TKey, TValue> dictionary, IComparer<TKey> comparer) : this(comparer) { Kernel.Need(dictionary, "dictionary"); foreach (var p in dictionary) Add(p.Key, p.Value); }
        static void Key(TKey k) { if (k == null) throw new ArgumentNullException("key"); }
        public int Count { get { return r.k.Count; } } public IComparer<TKey> Comparer { get { return r.c; } } bool ICollection<KeyValuePair<TKey, TValue>>.IsReadOnly { get { return false; } }
        public TValue this[TKey key] { get { Key(key); int i = r.Find(key); if (i < 0) throw new KeyNotFoundException("The given key '" + key.ToString() + "' was not present in the dictionary."); return r.v[i]; } set { Key(key); int i = r.Find(key); if (i >= 0) { r.v[i] = value; r.version++; } else r.Insert(~i, key, value); } }
        public void Add(TKey key, TValue value) { Key(key); int i = r.Find(key); if (i >= 0) throw new ArgumentException("An item with the same key has already been added. Key: [" + Kernel.Text(key) + ", " + Kernel.Text(value) + "]"); r.Insert(~i, key, value); }
        public bool ContainsKey(TKey key) { Key(key); return r.Find(key) >= 0; } public bool ContainsValue(TValue value) { foreach (TValue x in r.v) if (EqualityComparer<TValue>.Default.Equals(x, value)) return true; return false; }
        public bool TryGetValue(TKey key, out TValue value) { Key(key); int i = r.Find(key); value = i < 0 ? default(TValue) : r.v[i]; return i >= 0; }
        public bool Remove(TKey key) { Key(key); int i = r.Find(key); if (i < 0) return false; r.RemoveAt(i); return true; } public void Clear() { r.Clear(); }
        void ICollection<KeyValuePair<TKey, TValue>>.Add(KeyValuePair<TKey, TValue> p) { Add(p.Key, p.Value); } bool ICollection<KeyValuePair<TKey, TValue>>.Contains(KeyValuePair<TKey, TValue> p) { int i = r.Find(p.Key); return i >= 0 && EqualityComparer<TValue>.Default.Equals(r.v[i], p.Value); } bool ICollection<KeyValuePair<TKey, TValue>>.Remove(KeyValuePair<TKey, TValue> p) { return Remove(p.Key); }
        public void CopyTo(KeyValuePair<TKey, TValue>[] array, int index) { Kernel.Room(array, index, Count, "index"); for (int i = 0; i < Count; i++) array[index + i] = new KeyValuePair<TKey, TValue>(r.k[i], r.v[i]); }
        public KeyCollection Keys { get { return new KeyCollection(this); } } public ValueCollection Values { get { return new ValueCollection(this); } }
        ICollection<TKey> IDictionary<TKey, TValue>.Keys { get { return Keys; } } ICollection<TValue> IDictionary<TKey, TValue>.Values { get { return Values; } } IEnumerable<TKey> IReadOnlyDictionary<TKey, TValue>.Keys { get { return Keys; } } IEnumerable<TValue> IReadOnlyDictionary<TKey, TValue>.Values { get { return Values; } }
        public Enumerator GetEnumerator() { return new Enumerator(this); } IEnumerator<KeyValuePair<TKey, TValue>> IEnumerable<KeyValuePair<TKey, TValue>>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<KeyValuePair<TKey, TValue>>
        {
            Row<TKey, TValue> r; int i, version; internal Enumerator(SortedDictionary<TKey, TValue> d) { r = d.r; i = -1; version = r.version; }
            public bool MoveNext() { if (version != r.version) throw Kernel.Moved(); if (i < r.k.Count) i++; return i < r.k.Count; }
            public KeyValuePair<TKey, TValue> Current { get { return i < 0 || i >= r.k.Count ? default(KeyValuePair<TKey, TValue>) : new KeyValuePair<TKey, TValue>(r.k[i], r.v[i]); } } object IEnumerator.Current { get { return Current; } } public void Dispose() { } void IEnumerator.Reset() { i = -1; }
        }
        public sealed class KeyCollection : ICollection<TKey>, IReadOnlyCollection<TKey>
        {
            readonly SortedDictionary<TKey, TValue> d; public KeyCollection(SortedDictionary<TKey, TValue> dictionary) { d = dictionary; } public int Count { get { return d.Count; } } bool ICollection<TKey>.IsReadOnly { get { return true; } }
            static Exception No() { return new NotSupportedException("Mutating a key collection derived from a dictionary is not allowed."); } void ICollection<TKey>.Add(TKey k) { throw No(); } void ICollection<TKey>.Clear() { throw No(); } bool ICollection<TKey>.Remove(TKey k) { throw No(); }
            public bool Contains(TKey k) { return d.ContainsKey(k); } public void CopyTo(TKey[] array, int index) { Kernel.Room(array, index, Count, "index"); foreach (TKey k in d.r.k) array[index++] = k; }
            public Enumerator GetEnumerator() { return new Enumerator(d); } IEnumerator<TKey> IEnumerable<TKey>.GetEnumerator() { return new Enumerator(d); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(d); }
            public struct Enumerator : IEnumerator<TKey> { SortedDictionary<TKey, TValue>.Enumerator e; internal Enumerator(SortedDictionary<TKey, TValue> d) { e = d.GetEnumerator(); } public bool MoveNext() { return e.MoveNext(); } public TKey Current { get { return e.Current.Key; } } object IEnumerator.Current { get { return Current; } } public void Dispose() { } void IEnumerator.Reset() { throw new NotSupportedException(); } }
        }
        public sealed class ValueCollection : ICollection<TValue>, IReadOnlyCollection<TValue>
        {
            readonly SortedDictionary<TKey, TValue> d; public ValueCollection(SortedDictionary<TKey, TValue> dictionary) { d = dictionary; } public int Count { get { return d.Count; } } bool ICollection<TValue>.IsReadOnly { get { return true; } }
            static Exception No() { return new NotSupportedException("Mutating a value collection derived from a dictionary is not allowed."); } void ICollection<TValue>.Add(TValue k) { throw No(); } void ICollection<TValue>.Clear() { throw No(); } bool ICollection<TValue>.Remove(TValue k) { throw No(); }
            bool ICollection<TValue>.Contains(TValue v) { return d.ContainsValue(v); } public void CopyTo(TValue[] array, int index) { Kernel.Room(array, index, Count, "index"); foreach (TValue v in d.r.v) array[index++] = v; }
            public Enumerator GetEnumerator() { return new Enumerator(d); } IEnumerator<TValue> IEnumerable<TValue>.GetEnumerator() { return new Enumerator(d); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(d); }
            public struct Enumerator : IEnumerator<TValue> { SortedDictionary<TKey, TValue>.Enumerator e; internal Enumerator(SortedDictionary<TKey, TValue> d) { e = d.GetEnumerator(); } public bool MoveNext() { return e.MoveNext(); } public TValue Current { get { return e.Current.Value; } } object IEnumerator.Current { get { return Current; } } public void Dispose() { } void IEnumerator.Reset() { throw new NotSupportedException(); } }
        }
    }
    public class SortedList<TKey, TValue> : IDictionary<TKey, TValue>, IReadOnlyDictionary<TKey, TValue>
    {
        readonly Row<TKey, TValue> r;
        public SortedList() : this((IComparer<TKey>)null) { } public SortedList(int capacity) : this() { if (capacity < 0) throw Kernel.Negative("capacity", capacity); } public SortedList(IComparer<TKey> comparer) { r = new Row<TKey, TValue>(comparer); }
        public SortedList(IDictionary<TKey, TValue> dictionary) : this() { Kernel.Need(dictionary, "dictionary"); foreach (var p in dictionary) Add(p.Key, p.Value); }
        static void Key(TKey k) { if (k == null) throw new ArgumentNullException("key"); }
        static Exception Range(int index) { return new ArgumentOutOfRangeException("index", index, "Index was out of range. Must be non-negative and less than the size of the collection."); }
        public int Count { get { return r.k.Count; } } public IComparer<TKey> Comparer { get { return r.c; } } bool ICollection<KeyValuePair<TKey, TValue>>.IsReadOnly { get { return false; } }
        public TValue this[TKey key] { get { Key(key); int i = r.Find(key); if (i < 0) throw new KeyNotFoundException("The given key '" + key.ToString() + "' was not present in the dictionary."); return r.v[i]; } set { Key(key); int i = r.Find(key); if (i >= 0) { r.v[i] = value; r.version++; } else r.Insert(~i, key, value); } }
        public void Add(TKey key, TValue value) { Key(key); int i = r.Find(key); if (i >= 0) throw new ArgumentException("An item with the same key has already been added. Key: " + Kernel.Text(key), "key"); r.Insert(~i, key, value); }
        public bool ContainsKey(TKey key) { Key(key); return r.Find(key) >= 0; } public bool ContainsValue(TValue value) { return IndexOfValue(value) >= 0; }
        public int IndexOfKey(TKey key) { Key(key); int i = r.Find(key); return i < 0 ? -1 : i; } public int IndexOfValue(TValue value) { for (int i = 0; i < Count; i++) if (EqualityComparer<TValue>.Default.Equals(r.v[i], value)) return i; return -1; }
        public TKey GetKeyAtIndex(int index) { if (index < 0 || index >= Count) throw Range(index); return r.k[index]; } public TValue GetValueAtIndex(int index) { if (index < 0 || index >= Count) throw Range(index); return r.v[index]; } public void SetValueAtIndex(int index, TValue value) { if (index < 0 || index >= Count) throw Range(index); r.v[index] = value; r.version++; }
        public bool TryGetValue(TKey key, out TValue value) { Key(key); int i = r.Find(key); value = i < 0 ? default(TValue) : r.v[i]; return i >= 0; }
        public bool Remove(TKey key) { Key(key); int i = r.Find(key); if (i < 0) return false; r.RemoveAt(i); return true; } public void RemoveAt(int index) { if (index < 0 || index >= Count) throw Range(index); r.RemoveAt(index); } public void Clear() { r.Clear(); }
        void ICollection<KeyValuePair<TKey, TValue>>.Add(KeyValuePair<TKey, TValue> p) { Add(p.Key, p.Value); } bool ICollection<KeyValuePair<TKey, TValue>>.Contains(KeyValuePair<TKey, TValue> p) { int i = r.Find(p.Key); return i >= 0 && EqualityComparer<TValue>.Default.Equals(r.v[i], p.Value); } bool ICollection<KeyValuePair<TKey, TValue>>.Remove(KeyValuePair<TKey, TValue> p) { return Remove(p.Key); }
        void ICollection<KeyValuePair<TKey, TValue>>.CopyTo(KeyValuePair<TKey, TValue>[] array, int index) { Kernel.Room(array, index, Count, "index"); for (int i = 0; i < Count; i++) array[index + i] = new KeyValuePair<TKey, TValue>(r.k[i], r.v[i]); }
        public IList<TKey> Keys { get { return new Side<TKey>(r.k, r, this, i => r.k[i]); } } public IList<TValue> Values { get { return new Side<TValue>(r.v, r, this, i => r.v[i]); } }
        ICollection<TKey> IDictionary<TKey, TValue>.Keys { get { return Keys; } } ICollection<TValue> IDictionary<TKey, TValue>.Values { get { return Values; } } IEnumerable<TKey> IReadOnlyDictionary<TKey, TValue>.Keys { get { return Keys; } } IEnumerable<TValue> IReadOnlyDictionary<TKey, TValue>.Values { get { return Values; } }
        public IEnumerator<KeyValuePair<TKey, TValue>> GetEnumerator() { return r.Each(i => new KeyValuePair<TKey, TValue>(r.k[i], r.v[i])); } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        class Side<T> : IList<T>
        {
            readonly List<T> l; readonly Row<TKey, TValue> r; readonly Func<int, T> at; public Side(List<T> list, Row<TKey, TValue> row, object of, Func<int, T> f) { l = list; r = row; at = f; }
            static Exception No() { return new NotSupportedException("This operation is not supported on SortedList nested types because they require modifying the original SortedList."); }
            public int Count { get { return l.Count; } } public bool IsReadOnly { get { return true; } } public T this[int i] { get { if (i < 0 || i >= l.Count) throw Range(i); return l[i]; } set { throw No(); } }
            public void Add(T x) { throw No(); } public void Clear() { throw No(); } public void Insert(int i, T x) { throw No(); } public bool Remove(T x) { throw No(); } public void RemoveAt(int i) { throw No(); }
            public int IndexOf(T x) { for (int i = 0; i < l.Count; i++) if (EqualityComparer<T>.Default.Equals(l[i], x)) return i; return -1; } public bool Contains(T x) { return IndexOf(x) >= 0; } public void CopyTo(T[] a, int i) { l.CopyTo(a, i); }
            public IEnumerator<T> GetEnumerator() { return r.Each(at); } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        }
    }
    public class SortedSet<T> : ISet<T>, IReadOnlyCollection<T>, IReadOnlySet<T>
    {
        internal readonly Row<T, bool> r;
        public SortedSet() : this((IComparer<T>)null) { } public SortedSet(IComparer<T> comparer) { r = new Row<T, bool>(comparer); } public SortedSet(IEnumerable<T> collection) : this(collection, null) { } public SortedSet(IEnumerable<T> collection, IComparer<T> comparer) : this(comparer) { Kernel.Need(collection, "collection"); foreach (T x in collection) Add(x); }
        public int Count { get { return r.k.Count; } } public IComparer<T> Comparer { get { return r.c; } } bool ICollection<T>.IsReadOnly { get { return false; } }
        public T Min { get { return Count == 0 ? default(T) : r.k[0]; } } public T Max { get { return Count == 0 ? default(T) : r.k[Count - 1]; } }
        public bool Add(T item) { int i = r.Find(item); if (i >= 0) return false; r.Insert(~i, item, true); return true; } void ICollection<T>.Add(T item) { Add(item); } public bool Contains(T item) { return r.Find(item) >= 0; } public bool Remove(T item) { int i = r.Find(item); if (i < 0) return false; r.RemoveAt(i); return true; } public void Clear() { r.Clear(); }
        public bool TryGetValue(T equalValue, out T actualValue) { int i = r.Find(equalValue); actualValue = i < 0 ? default(T) : r.k[i]; return i >= 0; }
        public void CopyTo(T[] array) { CopyTo(array, 0); } public void CopyTo(T[] array, int index) { Kernel.Room(array, index, Count, "index"); foreach (T x in r.k) array[index++] = x; }
        static void Other(object o) { Kernel.Need(o, "other"); } SortedSet<T> Of(IEnumerable<T> o) { Other(o); return new SortedSet<T>(o, r.c); }
        public void UnionWith(IEnumerable<T> other) { Other(other); foreach (T x in other) Add(x); } public void ExceptWith(IEnumerable<T> other) { Other(other); if (object.ReferenceEquals(other, this)) { Clear(); return; } foreach (T x in other) Remove(x); }
        public void IntersectWith(IEnumerable<T> other) { var h = Of(other); foreach (T x in r.k.ToArray()) if (!h.Contains(x)) Remove(x); } public void SymmetricExceptWith(IEnumerable<T> other) { foreach (T x in Of(other)) if (!Remove(x)) Add(x); }
        public bool IsSubsetOf(IEnumerable<T> other) { var h = Of(other); foreach (T x in r.k) if (!h.Contains(x)) return false; return true; } public bool IsSupersetOf(IEnumerable<T> other) { Other(other); foreach (T x in other) if (!Contains(x)) return false; return true; }
        public bool IsProperSubsetOf(IEnumerable<T> other) { var h = Of(other); return Count < h.Count && IsSubsetOf(h); } public bool IsProperSupersetOf(IEnumerable<T> other) { var h = Of(other); return Count > h.Count && IsSupersetOf(h); }
        public bool Overlaps(IEnumerable<T> other) { Other(other); foreach (T x in other) if (Contains(x)) return true; return false; } public bool SetEquals(IEnumerable<T> other) { var h = Of(other); return Count == h.Count && IsSupersetOf(h); }
        public int RemoveWhere(Predicate<T> match) { Kernel.Need(match, "match"); int n = 0; foreach (T x in r.k.ToArray()) if (match(x) && Remove(x)) n++; return n; }
        public IEnumerable<T> Reverse() { int was = r.version; for (int i = Count - 1; i >= 0; i--) { yield return r.k[i]; if (was != r.version) throw Kernel.Moved(); } }
        public Enumerator GetEnumerator() { return new Enumerator(this); } IEnumerator<T> IEnumerable<T>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<T> { Row<T, bool> r; int i, version; internal Enumerator(SortedSet<T> s) { r = s.r; i = -1; version = r.version; } public bool MoveNext() { if (version != r.version) throw Kernel.Moved(); if (i < r.k.Count) i++; return i < r.k.Count; } public T Current { get { return i < 0 || i >= r.k.Count ? default(T) : r.k[i]; } } object IEnumerator.Current { get { return Current; } } public void Dispose() { } void IEnumerator.Reset() { i = -1; } }
    }
    public sealed class LinkedListNode<T>
    {
        internal LinkedList<T> list; internal LinkedListNode<T> next, prev; T item; public LinkedListNode(T value) { item = value; }
        public LinkedList<T> List { get { return list; } } public LinkedListNode<T> Next { get { return next; } } public LinkedListNode<T> Previous { get { return prev; } } public T Value { get { return item; } set { item = value; } } public ref T ValueRef { get { return ref item; } }
    }
    public class LinkedList<T> : ICollection<T>, IReadOnlyCollection<T>
    {
        LinkedListNode<T> first, last; int n, version;
        public LinkedList() { } public LinkedList(IEnumerable<T> collection) { Kernel.Need(collection, "collection"); foreach (T x in collection) AddLast(x); }
        public int Count { get { return n; } } bool ICollection<T>.IsReadOnly { get { return false; } } public LinkedListNode<T> First { get { return first; } } public LinkedListNode<T> Last { get { return last; } }
        void Fresh(LinkedListNode<T> x) { Kernel.Need(x, "node"); if (x.list != null) throw new InvalidOperationException("The LinkedList node already belongs to a LinkedList."); } void Mine(LinkedListNode<T> x) { Kernel.Need(x, "node"); if (x.list != this) throw new InvalidOperationException("The LinkedList node does not belong to current LinkedList."); }
        void Put(LinkedListNode<T> a, LinkedListNode<T> x, LinkedListNode<T> b) { x.list = this; x.prev = a; x.next = b; if (a == null) first = x; else a.next = x; if (b == null) last = x; else b.prev = x; n++; version++; }
        public LinkedListNode<T> AddFirst(T value) { var x = new LinkedListNode<T>(value); Put(null, x, first); return x; } public LinkedListNode<T> AddLast(T value) { var x = new LinkedListNode<T>(value); Put(last, x, null); return x; }
        public void AddFirst(LinkedListNode<T> node) { Fresh(node); Put(null, node, first); } public void AddLast(LinkedListNode<T> node) { Fresh(node); Put(last, node, null); }
        public LinkedListNode<T> AddAfter(LinkedListNode<T> node, T value) { Mine(node); var x = new LinkedListNode<T>(value); Put(node, x, node.next); return x; } public LinkedListNode<T> AddBefore(LinkedListNode<T> node, T value) { Mine(node); var x = new LinkedListNode<T>(value); Put(node.prev, x, node); return x; }
        public void AddAfter(LinkedListNode<T> node, LinkedListNode<T> newNode) { Mine(node); Kernel.Need(newNode, "newNode"); Fresh(newNode); Put(node, newNode, node.next); } public void AddBefore(LinkedListNode<T> node, LinkedListNode<T> newNode) { Mine(node); Kernel.Need(newNode, "newNode"); Fresh(newNode); Put(node.prev, newNode, node); }
        public void Remove(LinkedListNode<T> node) { Mine(node); if (node.prev == null) first = node.next; else node.prev.next = node.next; if (node.next == null) last = node.prev; else node.next.prev = node.prev; node.list = null; node.next = node.prev = null; n--; version++; }
        public bool Remove(T value) { var x = Find(value); if (x == null) return false; Remove(x); return true; } static Exception None() { return new InvalidOperationException("The LinkedList is empty."); } public void RemoveFirst() { if (first == null) throw None(); Remove(first); } public void RemoveLast() { if (last == null) throw None(); Remove(last); }
        public LinkedListNode<T> Find(T value) { for (var x = first; x != null; x = x.next) if (EqualityComparer<T>.Default.Equals(x.Value, value)) return x; return null; } public LinkedListNode<T> FindLast(T value) { for (var x = last; x != null; x = x.prev) if (EqualityComparer<T>.Default.Equals(x.Value, value)) return x; return null; }
        public bool Contains(T value) { return Find(value) != null; } public void Clear() { while (first != null) Remove(first); version++; } void ICollection<T>.Add(T value) { AddLast(value); } public void CopyTo(T[] array, int index) { Kernel.Need(array, "array"); if (index < 0) throw Kernel.Negative("index", index); if (index > array.Length) throw new ArgumentOutOfRangeException("index", index, "Must be less than or equal to the size of the collection."); if (array.Length - index < n) throw new ArgumentException("Insufficient space in the target location to copy the information."); for (var x = first; x != null; x = x.next) array[index++] = x.Value; }
        public Enumerator GetEnumerator() { return new Enumerator(this); } IEnumerator<T> IEnumerable<T>.GetEnumerator() { return new Enumerator(this); } IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(this); }
        public struct Enumerator : IEnumerator<T> { LinkedList<T> l; LinkedListNode<T> at; int version; T now; internal Enumerator(LinkedList<T> list) { l = list; at = list.first; version = list.version; now = default(T); } public bool MoveNext() { if (version != l.version) throw Kernel.Moved(); if (at == null) return false; now = at.Value; at = at.next; return true; } public T Current { get { return now; } } object IEnumerator.Current { get { return now; } } public void Dispose() { } void IEnumerator.Reset() { at = l.first; } }
    }
    public class PriorityQueue<TElement, TPriority>
    {
        TElement[] e = new TElement[4]; TPriority[] p = new TPriority[4]; int n; readonly IComparer<TPriority> c;
        public PriorityQueue() : this(null) { } public PriorityQueue(int initialCapacity) : this(null) { if (initialCapacity < 0) throw Kernel.Negative("initialCapacity", initialCapacity); } public PriorityQueue(IComparer<TPriority> comparer) { c = comparer ?? Comparer<TPriority>.Default; }
        public int Count { get { return n; } } public IComparer<TPriority> Comparer { get { return c; } } public void Clear() { n = 0; }
        void Set(int i, TElement x, TPriority y) { e[i] = x; p[i] = y; }
        public void Enqueue(TElement element, TPriority priority)
        {
            if (n == p.Length) { Array.Resize(ref e, n * 2); Array.Resize(ref p, n * 2); }
            int i = n++; while (i > 0) { int up = (i - 1) >> 2; if (c.Compare(priority, p[up]) >= 0) break; Set(i, e[up], p[up]); i = up; } Set(i, element, priority);
        }
        void Down(TElement x, TPriority y) { int i = 0, k; while ((k = (i << 2) + 1) < n) { int best = k, end = Math.Min(k + 4, n); while (++k < end) if (c.Compare(p[k], p[best]) < 0) best = k; if (c.Compare(y, p[best]) <= 0) break; Set(i, e[best], p[best]); i = best; } Set(i, x, y); }
        static Exception None() { return new InvalidOperationException("Queue empty."); }
        public bool TryDequeue(out TElement element, out TPriority priority) { if (!TryPeek(out element, out priority)) return false; n--; if (n > 0) Down(e[n], p[n]); return true; }
        public TElement Dequeue() { TElement x; TPriority y; if (!TryDequeue(out x, out y)) throw None(); return x; } public TElement Peek() { if (n == 0) throw None(); return e[0]; }
        public bool TryPeek(out TElement element, out TPriority priority) { if (n == 0) { element = default(TElement); priority = default(TPriority); return false; } element = e[0]; priority = p[0]; return true; }
        public TElement EnqueueDequeue(TElement element, TPriority priority) { if (n == 0 || c.Compare(priority, p[0]) <= 0) return element; TElement x = e[0]; Down(element, priority); return x; }
    }
}
