// Immutable.cs - System.Collections.Immutable and System.Collections.Frozen (dev33).  Every one is an array that is never changed: a new
// collection is a new array.  .NET has trees there, so a large one costs more here; what a program sees is the same.
// The order of a hash set or a dictionary is by the hash code, as on .NET; for keys whose hash code .NET makes anew in every run (texts)
// no order can be expected there, and it is that of the codes here.  A frozen collection
// has the order of .NET where that is simple: as it was filled up to four elements; numbers, dates and the like up to ten, a set of them sorted.  To walk
// through a larger one is refused; to look something up is not.
// Measured on .NET 10 and 11 (csharp121.cs).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using Alchemy;
namespace System.Collections.Immutable
{
    public readonly struct ImmutableArray<T> : IReadOnlyList<T>, IList<T>, IEquatable<ImmutableArray<T>>
    {
        internal readonly T[] a;
        public static readonly ImmutableArray<T> Empty = new ImmutableArray<T>(new T[0]);
        internal ImmutableArray(T[] a) { this.a = a; }
        static Exception Bad(string name) { return new ArgumentOutOfRangeException(name); }
        void Real() { if (a == null) throw new InvalidOperationException("This operation cannot be performed on a default instance of ImmutableArray<T>.  Consider initializing the array, or checking the ImmutableArray<T>.IsDefault property."); }
        static ImmutableArray<T> Of(T[] a) { return a.Length == 0 ? Empty : new ImmutableArray<T>(a); }
        public T this[int index] { get { return a[index]; } }
        public ref readonly T ItemRef(int index) { return ref a[index]; }
        public int Length { get { return a.Length; } }
        public bool IsEmpty { get { return a.Length == 0; } }
        public bool IsDefault { get { return a == null; } }
        public bool IsDefaultOrEmpty { get { return a == null || a.Length == 0; } }
        public ReadOnlySpan<T> AsSpan() { return new ReadOnlySpan<T>(a); }
        public ReadOnlySpan<T> AsSpan(int start, int length) { return new ReadOnlySpan<T>(a, start, length); }
        public ReadOnlyMemory<T> AsMemory() { return new ReadOnlyMemory<T>(a); }
        public void CopyTo(T[] destination) { int n = a.Length; Array.Copy(a, destination, n); }
        public void CopyTo(T[] destination, int destinationIndex) { int n = a.Length; Array.Copy(a, 0, destination, destinationIndex, n); }
        public void CopyTo(int sourceIndex, T[] destination, int destinationIndex, int length) { int n = a.Length; Array.Copy(a, sourceIndex, destination, destinationIndex, length); }
        public int IndexOf(T item) { return Find(item, null); }
        public int IndexOf(T item, int startIndex, IEqualityComparer<T> equalityComparer) { if (startIndex == 0) return Find(item, equalityComparer); int n = a.Length; if (startIndex < 0 || startIndex > n) throw Bad("startIndex"); var c = equalityComparer ?? EqualityComparer<T>.Default; for (int i = startIndex; i < n; i++) if (c.Equals(a[i], item)) return i; return -1; }
        int Find(T item, IEqualityComparer<T> e) { int n = a.Length; var c = e ?? EqualityComparer<T>.Default; for (int i = 0; i < n; i++) if (c.Equals(a[i], item)) return i; return -1; }
        public int LastIndexOf(T item) { var c = EqualityComparer<T>.Default; for (int i = a.Length - 1; i >= 0; i--) if (c.Equals(a[i], item)) return i; return -1; }
        public bool Contains(T item) { return Find(item, null) >= 0; }
        public bool Contains(T item, IEqualityComparer<T> equalityComparer) { return Find(item, equalityComparer) >= 0; }
        ImmutableArray<T> Put(int index, T[] v) { int n = a.Length; if (index < 0 || index > n) throw Bad("index"); if (v.Length == 0) return this; if (n == 0) return Of((T[])v.Clone()); var b = new T[n + v.Length]; Array.Copy(a, 0, b, 0, index); Array.Copy(v, 0, b, index, v.Length); Array.Copy(a, index, b, index + v.Length, n - index); return new ImmutableArray<T>(b); }
        static T[] List(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); return new List<T>(items).ToArray(); }
        public ImmutableArray<T> Insert(int index, T item) { return Put(index, new T[] { item }); }
        public ImmutableArray<T> InsertRange(int index, IEnumerable<T> items) { int n = a.Length; if (index < 0 || index > n) throw Bad("index"); return Put(index, List(items)); }
        public ImmutableArray<T> InsertRange(int index, ImmutableArray<T> items) { int n = a.Length; items.Real(); return Put(index, items.a); }
        public ImmutableArray<T> InsertRange(int index, T[] items) { int n = a.Length; if (items == null) throw new ArgumentNullException("items"); return Put(index, items); }
        public ImmutableArray<T> InsertRange(int index, ReadOnlySpan<T> items) { return Put(index, items.ToArray()); }
        public ImmutableArray<T> Add(T item) { return Put(a.Length, new T[] { item }); }
        public ImmutableArray<T> AddRange(IEnumerable<T> items) { return Put(a.Length, List(items)); }
        public ImmutableArray<T> AddRange(ImmutableArray<T> items) { int n = a.Length; items.Real(); return Put(n, items.a); }
        public ImmutableArray<T> AddRange(T[] items) { int n = a.Length; if (items == null) throw new ArgumentNullException("items"); return Put(n, items); }
        public ImmutableArray<T> AddRange(ReadOnlySpan<T> items) { return Put(a.Length, items.ToArray()); }
        public ImmutableArray<T> SetItem(int index, T item) { int n = a.Length; if (index < 0 || index >= n) throw Bad("index"); var b = (T[])a.Clone(); b[index] = item; return new ImmutableArray<T>(b); }
        public ImmutableArray<T> Replace(T oldValue, T newValue) { return Replace(oldValue, newValue, null); }
        public ImmutableArray<T> Replace(T oldValue, T newValue, IEqualityComparer<T> equalityComparer) { int i = Find(oldValue, equalityComparer); if (i < 0) throw new ArgumentException("Cannot find the old value", "oldValue"); return SetItem(i, newValue); }
        public ImmutableArray<T> Remove(T item) { int i = Find(item, null); return i < 0 ? this : RemoveAt(i); }
        public ImmutableArray<T> RemoveAt(int index) { return RemoveRange(index, 1); }
        public ImmutableArray<T> RemoveRange(int index, int length) { int n = a.Length; if (index < 0 || index > n) throw Bad("index"); if (length < 0 || index > n - length) throw Bad("length"); if (length == 0) return this; var b = new T[n - length]; Array.Copy(a, 0, b, 0, index); Array.Copy(a, index + length, b, index, n - index - length); return Of(b); }
        public ImmutableArray<T> RemoveAll(Predicate<T> match) { int n = a.Length; if (match == null) throw new ArgumentNullException("match"); var l = new List<T>(); foreach (T x in a) if (!match(x)) l.Add(x); return l.Count == n ? this : Of(l.ToArray()); }
        public ImmutableArray<T> Clear() { return Empty; }
        public ImmutableArray<T> Sort() { return Sort((IComparer<T>)null); }
        public ImmutableArray<T> Sort(Comparison<T> comparison) { if (comparison == null) throw new ArgumentNullException("comparison"); return Sort(Comparer<T>.Create(comparison)); }
        public ImmutableArray<T> Sort(IComparer<T> comparer) { int n = a.Length; if (n < 2) return this; var b = (T[])a.Clone(); Array.Sort(b, 0, n, comparer); return new ImmutableArray<T>(b); }
        public ImmutableArray<T> Slice(int start, int length) { var b = new T[length]; Array.Copy(a, start, b, 0, length); return Of(b); }
        public Builder ToBuilder() { var b = new Builder(a.Length); b.AddRange(a); return b; }
        public Enumerator GetEnumerator() { int n = a.Length; return new Enumerator(a); }
        IEnumerator<T> IEnumerable<T>.GetEnumerator() { Real(); return ((IEnumerable<T>)a).GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { Real(); return a.GetEnumerator(); }
        public override bool Equals(object obj) { return obj is ImmutableArray<T> && ((ImmutableArray<T>)obj).a == a; }
        public bool Equals(ImmutableArray<T> other) { return a == other.a; }
        public override int GetHashCode() { return a == null ? 0 : a.GetHashCode(); }
        public static bool operator ==(ImmutableArray<T> left, ImmutableArray<T> right) { return left.a == right.a; }
        public static bool operator !=(ImmutableArray<T> left, ImmutableArray<T> right) { return left.a != right.a; }
        int IReadOnlyCollection<T>.Count { get { Real(); return a.Length; } }
        int ICollection<T>.Count { get { Real(); return a.Length; } }
        T IReadOnlyList<T>.this[int index] { get { Real(); return a[index]; } }
        T IList<T>.this[int index] { get { Real(); return a[index]; } set { throw new NotSupportedException(); } }
        bool ICollection<T>.IsReadOnly { get { return true; } }
        void IList<T>.Insert(int index, T item) { throw new NotSupportedException(); }
        void IList<T>.RemoveAt(int index) { throw new NotSupportedException(); }
        void ICollection<T>.Add(T item) { throw new NotSupportedException(); }
        void ICollection<T>.Clear() { throw new NotSupportedException(); }
        bool ICollection<T>.Remove(T item) { throw new NotSupportedException(); }
        public struct Enumerator { readonly T[] a; int i; internal Enumerator(T[] a) { this.a = a; i = -1; } public T Current { get { return a[i]; } } public bool MoveNext() { return ++i < a.Length; } }
        public sealed class Builder : IList<T>, IReadOnlyList<T>
        {
            readonly List<T> l; int room;
            internal Builder(int capacity) { if (capacity < 0) throw Bad("capacity"); l = new List<T>(); room = capacity; }
            void Grow() { if (l.Count > room) room = Math.Max(room * 2, l.Count); }
            void In(int i) { if (i < 0 || i >= l.Count) throw new IndexOutOfRangeException(); }
            public int Capacity { get { return room; } set { if (value < l.Count) throw new ArgumentException("Capacity was less than the current Count of elements.", "value"); room = value; } }
            public int Count { get { return l.Count; } set { if (value < 0) throw Bad("value"); while (l.Count > value) l.RemoveAt(l.Count - 1); while (l.Count < value) l.Add(default(T)); Grow(); } }
            public T this[int index] { get { In(index); return l[index]; } set { In(index); l[index] = value; } }
            public bool IsReadOnly { get { return false; } }
            public void Add(T item) { l.Add(item); Grow(); }
            public void AddRange(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); l.AddRange(items); Grow(); }
            public void AddRange(T[] items) { if (items == null) throw new ArgumentNullException("items"); l.AddRange(items); Grow(); }
            public void AddRange(ImmutableArray<T> items) { l.AddRange(items.a); Grow(); }
            public void AddRange(ReadOnlySpan<T> items) { l.AddRange(items.ToArray()); Grow(); }
            public void Insert(int index, T item) { if (index < 0 || index > l.Count) throw Bad("index"); l.Insert(index, item); Grow(); }
            public void InsertRange(int index, IEnumerable<T> items) { if (index < 0 || index > l.Count) throw Bad("index"); if (items == null) throw new ArgumentNullException("items"); l.InsertRange(index, items); Grow(); }
            public void RemoveAt(int index) { if (index < 0 || index >= l.Count) throw Bad("index"); l.RemoveAt(index); }
            public bool Remove(T item) { return l.Remove(item); }
            public void RemoveAll(Predicate<T> match) { l.RemoveAll(match); }
            public void Clear() { l.Clear(); }
            public bool Contains(T item) { return l.Contains(item); }
            public int IndexOf(T item) { return l.IndexOf(item); }
            public void CopyTo(T[] array, int index) { l.CopyTo(array, index); }
            public void Reverse() { var b = l.ToArray(); for (int i = 0; i < b.Length; i++) l[i] = b[b.Length - 1 - i]; }
            public void Sort() { Sort((IComparer<T>)null); }
            public void Sort(Comparison<T> comparison) { if (comparison == null) throw new ArgumentNullException("comparison"); Sort(Comparer<T>.Create(comparison)); }
            public void Sort(IComparer<T> comparer) { var b = l.ToArray(); if (b.Length < 2) return; Array.Sort(b, 0, b.Length, comparer); for (int i = 0; i < b.Length; i++) l[i] = b[i]; }
            public T[] ToArray() { return l.ToArray(); }
            public ImmutableArray<T> ToImmutable() { return Of(l.ToArray()); }
            public ImmutableArray<T> MoveToImmutable() { if (l.Count != room) throw new InvalidOperationException("MoveToImmutable can only be performed when Count equals Capacity."); var r = Of(l.ToArray()); l.Clear(); room = 0; return r; }
            public ImmutableArray<T> DrainToImmutable() { var r = Of(l.ToArray()); l.Clear(); room = 0; return r; }
            public IEnumerator<T> GetEnumerator() { for (int i = 0; i < l.Count; i++) yield return l[i]; }
            IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        }
    }
    public static class ImmutableArray
    {
        static ImmutableArray<T> Of<T>(T[] a) { return a.Length == 0 ? ImmutableArray<T>.Empty : new ImmutableArray<T>(a); }
        public static ImmutableArray<T> Create<T>() { return ImmutableArray<T>.Empty; }
        public static ImmutableArray<T> Create<T>(T item) { return Of(new T[] { item }); }
        public static ImmutableArray<T> Create<T>(T item1, T item2) { return Of(new T[] { item1, item2 }); }
        public static ImmutableArray<T> Create<T>(T item1, T item2, T item3) { return Of(new T[] { item1, item2, item3 }); }
        public static ImmutableArray<T> Create<T>(T item1, T item2, T item3, T item4) { return Of(new T[] { item1, item2, item3, item4 }); }
        public static ImmutableArray<T> Create<T>(params T[] items) { return items == null ? ImmutableArray<T>.Empty : Of((T[])items.Clone()); }
        public static ImmutableArray<T> Create<T>(ReadOnlySpan<T> items) { return Of(items.ToArray()); }
        public static ImmutableArray<T> Create<T>(Span<T> items) { return Of(items.ToArray()); }
        public static ImmutableArray<T> CreateRange<T>(IEnumerable<T> items) { return ToImmutableArray(items); }
        public static ImmutableArray<T> ToImmutableArray<T>(this IEnumerable<T> items) { if (items is ImmutableArray<T>) return (ImmutableArray<T>)items; if (items == null) throw new ArgumentNullException("items"); return Of(new List<T>(items).ToArray()); }
        public static ImmutableArray<T> ToImmutableArray<T>(this ReadOnlySpan<T> items) { return Of(items.ToArray()); }
        public static ImmutableArray<T> ToImmutableArray<T>(this Span<T> items) { return Of(items.ToArray()); }
        public static ImmutableArray<T> ToImmutableArray<T>(this ImmutableArray<T>.Builder builder) { if (builder == null) throw new ArgumentNullException("builder"); return builder.ToImmutable(); }
        public static ImmutableArray<T>.Builder CreateBuilder<T>() { return new ImmutableArray<T>.Builder(8); }
        public static ImmutableArray<T>.Builder CreateBuilder<T>(int initialCapacity) { return new ImmutableArray<T>.Builder(initialCapacity); }
        public static int BinarySearch<T>(this ImmutableArray<T> array, T value) { return Array.BinarySearch(array.a, value); }
    }
    public sealed class ImmutableList<T> : IReadOnlyList<T>, IList<T>
    {
        internal readonly T[] a;
        public static readonly ImmutableList<T> Empty = new ImmutableList<T>(new T[0]);
        internal ImmutableList(T[] a) { this.a = a; }
        static Exception Bad(string name) { return new ArgumentOutOfRangeException(name); }
        internal static ImmutableList<T> Of(T[] a) { return a.Length == 0 ? Empty : new ImmutableList<T>(a); }
        static Predicate<T> Need(Predicate<T> m) { if (m == null) throw new ArgumentNullException("match"); return m; }
        public int Count { get { return a.Length; } }
        public bool IsEmpty { get { return a.Length == 0; } }
        public T this[int index] { get { if ((uint)index >= (uint)a.Length) throw Bad("index"); return a[index]; } }
        T IList<T>.this[int index] { get { return this[index]; } set { throw new NotSupportedException(); } }
        public ImmutableList<T> Clear() { return Empty; }
        ImmutableList<T> Put(int i, T[] v) { if (i < 0 || i > a.Length) throw Bad("index"); if (v.Length == 0) return this; var b = new T[a.Length + v.Length]; Array.Copy(a, 0, b, 0, i); Array.Copy(v, 0, b, i, v.Length); Array.Copy(a, i, b, i + v.Length, a.Length - i); return new ImmutableList<T>(b); }
        static T[] List(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); return new List<T>(items).ToArray(); }
        public ImmutableList<T> Add(T value) { return Put(a.Length, new T[] { value }); }
        public ImmutableList<T> AddRange(IEnumerable<T> items) { return Put(a.Length, List(items)); }
        public ImmutableList<T> Insert(int index, T item) { return Put(index, new T[] { item }); }
        public ImmutableList<T> InsertRange(int index, IEnumerable<T> items) { if (index < 0 || index > a.Length) throw Bad("index"); return Put(index, List(items)); }
        public ImmutableList<T> SetItem(int index, T value) { if ((uint)index >= (uint)a.Length) throw Bad("index"); var b = (T[])a.Clone(); b[index] = value; return new ImmutableList<T>(b); }
        public int IndexOf(T value) { var c = EqualityComparer<T>.Default; for (int i = 0; i < a.Length; i++) if (c.Equals(a[i], value)) return i; return -1; }
        public int LastIndexOf(T value) { var c = EqualityComparer<T>.Default; for (int i = a.Length - 1; i >= 0; i--) if (c.Equals(a[i], value)) return i; return -1; }
        public bool Contains(T value) { return IndexOf(value) >= 0; }
        public ImmutableList<T> Replace(T oldValue, T newValue) { int i = IndexOf(oldValue); if (i < 0) throw new ArgumentException("Cannot find the old value", "oldValue"); return SetItem(i, newValue); }
        public ImmutableList<T> Remove(T value) { int i = IndexOf(value); return i < 0 ? this : RemoveAt(i); }
        public ImmutableList<T> RemoveAt(int index) { if ((uint)index >= (uint)a.Length) throw Bad("index"); return Cut(index, 1); }
        ImmutableList<T> Cut(int i, int n) { var b = new T[a.Length - n]; Array.Copy(a, 0, b, 0, i); Array.Copy(a, i + n, b, i, a.Length - i - n); return Of(b); }
        public ImmutableList<T> RemoveRange(int index, int count) { if (index < 0 || index > a.Length) throw Bad("index"); if (count < 0 || index + count > a.Length) throw Bad("count"); return count == 0 ? this : Cut(index, count); }
        public ImmutableList<T> RemoveAll(Predicate<T> match) { Need(match); var l = new List<T>(); foreach (T x in a) if (!match(x)) l.Add(x); return l.Count == a.Length ? this : Of(l.ToArray()); }
        public ImmutableList<T> Reverse() { var b = new T[a.Length]; for (int i = 0; i < b.Length; i++) b[i] = a[b.Length - 1 - i]; return Of(b); }
        public ImmutableList<T> Sort() { return Sort((IComparer<T>)null); }
        public ImmutableList<T> Sort(Comparison<T> comparison) { if (comparison == null) throw new ArgumentNullException("comparison"); return Sort(Comparer<T>.Create(comparison)); }
        public ImmutableList<T> Sort(IComparer<T> comparer) { var b = (T[])a.Clone(); Array.Sort(b, 0, b.Length, comparer); return Of(b); }
        public ImmutableList<T> GetRange(int index, int count) { if (index < 0) throw Bad("index"); if (count < 0) throw Bad("count"); if (index + count > a.Length) throw Bad("count"); var b = new T[count]; Array.Copy(a, index, b, 0, count); return Of(b); }
        public ImmutableList<U> ConvertAll<U>(Func<T, U> converter) { if (converter == null) throw new ArgumentNullException("converter"); var b = new U[a.Length]; for (int i = 0; i < b.Length; i++) b[i] = converter(a[i]); return ImmutableList<U>.Of(b); }
        public T Find(Predicate<T> match) { Need(match); foreach (T x in a) if (match(x)) return x; return default(T); }
        public T FindLast(Predicate<T> match) { Need(match); for (int i = a.Length - 1; i >= 0; i--) if (match(a[i])) return a[i]; return default(T); }
        public int FindIndex(Predicate<T> match) { Need(match); for (int i = 0; i < a.Length; i++) if (match(a[i])) return i; return -1; }
        public int FindLastIndex(Predicate<T> match) { Need(match); for (int i = a.Length - 1; i >= 0; i--) if (match(a[i])) return i; return -1; }
        public ImmutableList<T> FindAll(Predicate<T> match) { Need(match); var l = new List<T>(); foreach (T x in a) if (match(x)) l.Add(x); return Of(l.ToArray()); }
        public bool Exists(Predicate<T> match) { return FindIndex(match) >= 0; }
        public bool TrueForAll(Predicate<T> match) { Need(match); foreach (T x in a) if (!match(x)) return false; return true; }
        public void ForEach(Action<T> action) { if (action == null) throw new ArgumentNullException("action"); foreach (T x in a) action(x); }
        public int BinarySearch(T item) { return Array.BinarySearch(a, item); }
        public void CopyTo(T[] array) { Array.Copy(a, array, a.Length); }
        public void CopyTo(T[] array, int arrayIndex) { Array.Copy(a, 0, array, arrayIndex, a.Length); }
        public Builder ToBuilder() { return new Builder(a); }
        public Enumerator GetEnumerator() { return new Enumerator(a); }
        IEnumerator<T> IEnumerable<T>.GetEnumerator() { return new Enumerator(a); }
        IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(a); }
        bool ICollection<T>.IsReadOnly { get { return true; } }
        void IList<T>.Insert(int index, T item) { throw new NotSupportedException(); }
        void IList<T>.RemoveAt(int index) { throw new NotSupportedException(); }
        void ICollection<T>.Add(T item) { throw new NotSupportedException(); }
        void ICollection<T>.Clear() { throw new NotSupportedException(); }
        bool ICollection<T>.Remove(T item) { throw new NotSupportedException(); }
        public struct Enumerator : IEnumerator<T>
        {
            readonly T[] a; int i; internal Enumerator(T[] a) { this.a = a; i = -1; }
            public T Current { get { if (i < 0 || i >= a.Length) throw new InvalidOperationException(); return a[i]; } }
            object IEnumerator.Current { get { return Current; } }
            public bool MoveNext() { if (i < a.Length) i++; return i < a.Length; } public void Reset() { i = -1; } public void Dispose() { }
        }
        public sealed class Builder : IList<T>, IReadOnlyList<T>
        {
            readonly List<T> l;
            internal Builder(T[] a) { l = new List<T>(a); }
            void In(int i, int n) { if (i < 0 || i >= n) throw Bad("index"); }
            public int Count { get { return l.Count; } }
            public T this[int index] { get { In(index, l.Count); return l[index]; } set { In(index, l.Count); l[index] = value; } }
            public bool IsReadOnly { get { return false; } }
            public void Add(T item) { l.Add(item); }
            public void AddRange(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); l.AddRange(items); }
            public void Insert(int index, T item) { In(index, l.Count + 1); l.Insert(index, item); }
            public void InsertRange(int index, IEnumerable<T> items) { In(index, l.Count + 1); if (items == null) throw new ArgumentNullException("items"); l.InsertRange(index, items); }
            public void RemoveAt(int index) { In(index, l.Count); l.RemoveAt(index); }
            public bool Remove(T item) { return l.Remove(item); }
            public int RemoveAll(Predicate<T> match) { return l.RemoveAll(match); }
            public void Clear() { l.Clear(); }
            public bool Contains(T item) { return l.Contains(item); }
            public int IndexOf(T item) { return l.IndexOf(item); }
            public void CopyTo(T[] array, int index) { l.CopyTo(array, index); }
            void Back(ImmutableList<T> x) { for (int i = 0; i < x.a.Length; i++) l[i] = x.a[i]; }
            public void Reverse() { Back(ToImmutable().Reverse()); }
            public void Sort() { Back(ToImmutable().Sort()); }
            public void Sort(Comparison<T> comparison) { Back(ToImmutable().Sort(comparison)); }
            public void Sort(IComparer<T> comparer) { Back(ToImmutable().Sort(comparer)); }
            public ImmutableList<T> ToImmutable() { return Of(l.ToArray()); }
            public IEnumerator<T> GetEnumerator() { return l.GetEnumerator(); }
            IEnumerator IEnumerable.GetEnumerator() { return l.GetEnumerator(); }
        }
    }
    public static class ImmutableList
    {
        public static ImmutableList<T> Create<T>() { return ImmutableList<T>.Empty; }
        public static ImmutableList<T> Create<T>(T item) { return ImmutableList<T>.Of(new T[] { item }); }
        public static ImmutableList<T> Create<T>(params T[] items) { if (items == null) throw new ArgumentNullException("items"); return ImmutableList<T>.Of((T[])items.Clone()); }
        public static ImmutableList<T> Create<T>(ReadOnlySpan<T> items) { return ImmutableList<T>.Of(items.ToArray()); }
        public static ImmutableList<T> CreateRange<T>(IEnumerable<T> items) { return ToImmutableList(items); }
        public static ImmutableList<T> ToImmutableList<T>(this IEnumerable<T> source) { var l = source as ImmutableList<T>; if (l != null) return l; if (source == null) throw new ArgumentNullException("items"); return ImmutableList<T>.Of(new List<T>(source).ToArray()); }
        public static ImmutableList<T> ToImmutableList<T>(this ImmutableList<T>.Builder builder) { if (builder == null) throw new ArgumentNullException("builder"); return builder.ToImmutable(); }
        public static ImmutableList<T>.Builder CreateBuilder<T>() { return new ImmutableList<T>.Builder(new T[0]); }
    }
    public interface IImmutableDictionary<K, V> : IReadOnlyDictionary<K, V>
    {
        IImmutableDictionary<K, V> Clear();
        IImmutableDictionary<K, V> Add(K key, V value);
        IImmutableDictionary<K, V> SetItem(K key, V value);
        IImmutableDictionary<K, V> Remove(K key);
        bool Contains(KeyValuePair<K, V> pair);
    }
    public interface IImmutableSet<T> : IReadOnlyCollection<T>
    {
        IImmutableSet<T> Clear(); IImmutableSet<T> Add(T value); IImmutableSet<T> Remove(T value); bool Contains(T value);
    }
    public sealed class ImmutableDictionary<K, V> : IImmutableDictionary<K, V>, IDictionary<K, V>
    {
        // sorted by h, the hash codes; among equal ones in the order they came
        readonly int[] h; readonly KeyValuePair<K, V>[] e; readonly IEqualityComparer<K> c; readonly IEqualityComparer<V> cv;
        public static readonly ImmutableDictionary<K, V> Empty = new ImmutableDictionary<K, V>(new int[0], new KeyValuePair<K, V>[0], null, null);
        internal ImmutableDictionary(int[] h, KeyValuePair<K, V>[] e, IEqualityComparer<K> c, IEqualityComparer<V> cv) { this.h = h; this.e = e; this.c = c; this.cv = cv; }
        static void Need(K key) { if (key == null) throw new ArgumentNullException("key"); }
        int Spot(int x) { int lo = 0, hi = h.Length; while (lo < hi) { int m = (lo + hi) >> 1; if (h[m] < x) lo = m + 1; else hi = m; } return lo; }

        ImmutableDictionary<K, V> Put(K key, V value, int how)      // 0: Add, which throws; 1: SetItem
        {
            Need(key); int x = Kernel.HashOf(c, key); var q = c ?? EqualityComparer<K>.Default; int i = Spot(x);
            for (; i < h.Length && h[i] == x; i++) if (q.Equals(e[i].Key, key))
            {
                if ((cv ?? EqualityComparer<V>.Default).Equals(e[i].Value, value)) return this;
                if (how == 0) throw new ArgumentException("An element with the same key but a different value already exists. Key: '" + key + "'");
                var b = (KeyValuePair<K, V>[])e.Clone(); b[i] = new KeyValuePair<K, V>(key, value); return new ImmutableDictionary<K, V>(h, b, c, cv);
            }
            var g = new int[h.Length + 1]; var d = new KeyValuePair<K, V>[h.Length + 1];
            Array.Copy(h, 0, g, 0, i); Array.Copy(e, 0, d, 0, i); g[i] = x; d[i] = new KeyValuePair<K, V>(key, value); Array.Copy(h, i, g, i + 1, h.Length - i); Array.Copy(e, i, d, i + 1, h.Length - i);
            return new ImmutableDictionary<K, V>(g, d, c, cv);
        }
        int At(K key) { Need(key); int x = Kernel.HashOf(c, key); var q = c ?? EqualityComparer<K>.Default; for (int i = Spot(x); i < h.Length && h[i] == x; i++) if (q.Equals(e[i].Key, key)) return i; return -1; }
        public int Count { get { return h.Length; } }
        public bool IsEmpty { get { return h.Length == 0; } }
        public IEqualityComparer<K> KeyComparer { get { return c ?? EqualityComparer<K>.Default; } }
        public V this[K key] { get { int i = At(key); if (i < 0) throw new KeyNotFoundException("The given key '" + key + "' was not present in the dictionary."); return e[i].Value; } }
        V IDictionary<K, V>.this[K key] { get { return this[key]; } set { throw new NotSupportedException(); } }
        public bool ContainsKey(K key) { return At(key) >= 0; }
        public bool ContainsValue(V value) { var q = cv ?? EqualityComparer<V>.Default; foreach (var p in e) if (q.Equals(p.Value, value)) return true; return false; }
        public bool Contains(KeyValuePair<K, V> pair) { int i = At(pair.Key); return i >= 0 && (cv ?? EqualityComparer<V>.Default).Equals(e[i].Value, pair.Value); }
        public bool TryGetValue(K key, out V value) { int i = At(key); value = i < 0 ? default(V) : e[i].Value; return i >= 0; }
        public bool TryGetKey(K equalKey, out K actualKey) { int i = At(equalKey); actualKey = i < 0 ? equalKey : e[i].Key; return i >= 0; }
        public IEnumerable<K> Keys { get { foreach (var p in e) yield return p.Key; } }
        public IEnumerable<V> Values { get { foreach (var p in e) yield return p.Value; } }
        ICollection<K> IDictionary<K, V>.Keys { get { return new List<K>(Keys); } }
        ICollection<V> IDictionary<K, V>.Values { get { return new List<V>(Values); } }
        public ImmutableDictionary<K, V> Clear() { return h.Length == 0 ? this : c == null && cv == null ? Empty : new ImmutableDictionary<K, V>(new int[0], new KeyValuePair<K, V>[0], c, cv); }
        public ImmutableDictionary<K, V> Add(K key, V value) { return Put(key, value, 0); }
        public ImmutableDictionary<K, V> SetItem(K key, V value) { return Put(key, value, 1); }
        public ImmutableDictionary<K, V> AddRange(IEnumerable<KeyValuePair<K, V>> pairs) { if (pairs == null) throw new ArgumentNullException("pairs"); var d = this; foreach (var p in pairs) d = d.Put(p.Key, p.Value, 0); return d; }
        public ImmutableDictionary<K, V> SetItems(IEnumerable<KeyValuePair<K, V>> items) { if (items == null) throw new ArgumentNullException("items"); var d = this; foreach (var p in items) d = d.Put(p.Key, p.Value, 1); return d; }
        public ImmutableDictionary<K, V> Remove(K key) { int i = At(key); if (i < 0) return this; if (h.Length == 1) return Clear(); var g = new int[h.Length - 1]; var d = new KeyValuePair<K, V>[h.Length - 1]; Array.Copy(h, 0, g, 0, i); Array.Copy(e, 0, d, 0, i); Array.Copy(h, i + 1, g, i, g.Length - i); Array.Copy(e, i + 1, d, i, g.Length - i); return new ImmutableDictionary<K, V>(g, d, c, cv); }
        public ImmutableDictionary<K, V> RemoveRange(IEnumerable<K> keys) { if (keys == null) throw new ArgumentNullException("keys"); var d = this; foreach (K k in keys) d = d.Remove(k); return d; }
        public ImmutableDictionary<K, V> WithComparers(IEqualityComparer<K> keyComparer) { return new ImmutableDictionary<K, V>(new int[0], new KeyValuePair<K, V>[0], keyComparer, cv).AddRange(this); }
        IImmutableDictionary<K, V> IImmutableDictionary<K, V>.Clear() { return Clear(); }
        IImmutableDictionary<K, V> IImmutableDictionary<K, V>.Add(K key, V value) { return Add(key, value); }
        IImmutableDictionary<K, V> IImmutableDictionary<K, V>.SetItem(K key, V value) { return SetItem(key, value); }
        IImmutableDictionary<K, V> IImmutableDictionary<K, V>.Remove(K key) { return Remove(key); }
        public Builder ToBuilder() { return new Builder(this); }
        public Enumerator GetEnumerator() { return new Enumerator(e); }
        IEnumerator<KeyValuePair<K, V>> IEnumerable<KeyValuePair<K, V>>.GetEnumerator() { return new Enumerator(e); }
        IEnumerator IEnumerable.GetEnumerator() { return new Enumerator(e); }
        void ICollection<KeyValuePair<K, V>>.CopyTo(KeyValuePair<K, V>[] array, int arrayIndex) { Array.Copy(e, 0, array, arrayIndex, e.Length); }
        bool ICollection<KeyValuePair<K, V>>.IsReadOnly { get { return true; } }
        void IDictionary<K, V>.Add(K key, V value) { throw new NotSupportedException(); }
        bool IDictionary<K, V>.Remove(K key) { throw new NotSupportedException(); }
        void ICollection<KeyValuePair<K, V>>.Add(KeyValuePair<K, V> item) { throw new NotSupportedException(); }
        void ICollection<KeyValuePair<K, V>>.Clear() { throw new NotSupportedException(); }
        bool ICollection<KeyValuePair<K, V>>.Remove(KeyValuePair<K, V> item) { throw new NotSupportedException(); }
        public struct Enumerator : IEnumerator<KeyValuePair<K, V>>
        {
            readonly KeyValuePair<K, V>[] e; int i; internal Enumerator(KeyValuePair<K, V>[] e) { this.e = e; i = -1; }
            public KeyValuePair<K, V> Current { get { if (i < 0 || i >= e.Length) throw new InvalidOperationException(); return e[i]; } }
            object IEnumerator.Current { get { return Current; } }
            public bool MoveNext() { if (i < e.Length) i++; return i < e.Length; } public void Reset() { i = -1; } public void Dispose() { }
        }
        public sealed class Builder : IEnumerable<KeyValuePair<K, V>>
        {
            ImmutableDictionary<K, V> d;
            internal Builder(ImmutableDictionary<K, V> d) { this.d = d; }
            public int Count { get { return d.Count; } }
            public V this[K key] { get { return d[key]; } set { d = d.SetItem(key, value); } }
            public void Add(K key, V value) { d = d.Add(key, value); }
            public void Add(KeyValuePair<K, V> item) { d = d.Add(item.Key, item.Value); }
            public void AddRange(IEnumerable<KeyValuePair<K, V>> items) { d = d.AddRange(items); }
            public bool Remove(K key) { int n = d.Count; d = d.Remove(key); return d.Count < n; }
            public void Clear() { d = d.Clear(); }
            public bool ContainsKey(K key) { return d.ContainsKey(key); }
            public bool TryGetValue(K key, out V value) { return d.TryGetValue(key, out value); }
            public V GetValueOrDefault(K key) { V v; d.TryGetValue(key, out v); return v; }
            public V GetValueOrDefault(K key, V defaultValue) { V v; return d.TryGetValue(key, out v) ? v : defaultValue; }
            public IEnumerable<K> Keys { get { return d.Keys; } }
            public IEnumerable<V> Values { get { return d.Values; } }
            public ImmutableDictionary<K, V> ToImmutable() { return d; }
            public Enumerator GetEnumerator() { return d.GetEnumerator(); }
            IEnumerator<KeyValuePair<K, V>> IEnumerable<KeyValuePair<K, V>>.GetEnumerator() { return d.GetEnumerator(); }
            IEnumerator IEnumerable.GetEnumerator() { return d.GetEnumerator(); }
        }
    }
    public static class ImmutableDictionary
    {
        public static ImmutableDictionary<K, V> Create<K, V>() { return ImmutableDictionary<K, V>.Empty; }
        public static ImmutableDictionary<K, V> Create<K, V>(IEqualityComparer<K> keyComparer) { return new ImmutableDictionary<K, V>(new int[0], new KeyValuePair<K, V>[0], keyComparer, null); }
        public static ImmutableDictionary<K, V> CreateRange<K, V>(IEnumerable<KeyValuePair<K, V>> items) { return ImmutableDictionary<K, V>.Empty.AddRange(items); }
        public static ImmutableDictionary<K, V>.Builder CreateBuilder<K, V>() { return Create<K, V>().ToBuilder(); }
        public static ImmutableDictionary<K, V>.Builder CreateBuilder<K, V>(IEqualityComparer<K> keyComparer) { return Create<K, V>(keyComparer).ToBuilder(); }
        public static ImmutableDictionary<K, V> ToImmutableDictionary<K, V>(this IEnumerable<KeyValuePair<K, V>> source) { return ToImmutableDictionary(source, null); }
        public static ImmutableDictionary<K, V> ToImmutableDictionary<K, V>(this IEnumerable<KeyValuePair<K, V>> source, IEqualityComparer<K> keyComparer) { if (source == null) throw new ArgumentNullException("source"); var d = source as ImmutableDictionary<K, V>; return d != null && keyComparer == null ? d : Create<K, V>(keyComparer).AddRange(source); }
        public static ImmutableDictionary<K, V> ToImmutableDictionary<T, K, V>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, V> elementSelector) { if (source == null) throw new ArgumentNullException("source"); if (keySelector == null) throw new ArgumentNullException("keySelector"); if (elementSelector == null) throw new ArgumentNullException("elementSelector"); var d = ImmutableDictionary<K, V>.Empty; foreach (T x in source) d = d.Add(keySelector(x), elementSelector(x)); return d; }
        public static ImmutableDictionary<K, T> ToImmutableDictionary<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return ToImmutableDictionary(source, keySelector, x => x); }
        public static V GetValueOrDefault<K, V>(this IImmutableDictionary<K, V> dictionary, K key) { return GetValueOrDefault(dictionary, key, default(V)); }
        public static V GetValueOrDefault<K, V>(this IImmutableDictionary<K, V> dictionary, K key, V defaultValue) { if (dictionary == null) throw new ArgumentNullException("dictionary"); if (key == null) throw new ArgumentNullException("key"); V v; return dictionary.TryGetValue(key, out v) ? v : defaultValue; }
        public static bool Contains<K, V>(this IImmutableDictionary<K, V> map, K key, V value) { return map.Contains(new KeyValuePair<K, V>(key, value)); }
    }
    public sealed class ImmutableHashSet<T> : IImmutableSet<T>, ISet<T>, IReadOnlySet<T>
    {
        readonly ImmutableDictionary<Slot, T> d; readonly IEqualityComparer<T> c;
        // a slot, so that null can be in a set
        internal struct Slot { public T V; }
        sealed class By : IEqualityComparer<Slot> { readonly IEqualityComparer<T> c; public By(IEqualityComparer<T> c) { this.c = c; } public bool Equals(Slot a, Slot b) { return (c ?? EqualityComparer<T>.Default).Equals(a.V, b.V); } public int GetHashCode(Slot s) { return Kernel.HashOf(c, s.V); } }
        sealed class All : IEqualityComparer<T> { public bool Equals(T a, T b) { return true; } public int GetHashCode(T v) { return 0; } }
        public static readonly ImmutableHashSet<T> Empty = new ImmutableHashSet<T>(null);
        internal ImmutableHashSet(IEqualityComparer<T> c) { this.c = c; d = new ImmutableDictionary<Slot, T>(new int[0], new KeyValuePair<Slot, T>[0], new By(c), new All()); }
        ImmutableHashSet(ImmutableDictionary<Slot, T> d, IEqualityComparer<T> c) { this.d = d; this.c = c; }
        static Slot S(T v) { Slot s; s.V = v; return s; }
        ImmutableHashSet<T> Of(ImmutableDictionary<Slot, T> x) { return x == d ? this : x.Count == 0 && c == null ? Empty : new ImmutableHashSet<T>(x, c); }
        static IEnumerable<T> Need(IEnumerable<T> other) { if (other == null) throw new ArgumentNullException("other"); return other; }
        HashSet<T> Other(IEnumerable<T> other) { return new HashSet<T>(Need(other), c); }
        public int Count { get { return d.Count; } }
        public bool IsEmpty { get { return d.Count == 0; } }
        public bool Contains(T item) { return d.ContainsKey(S(item)); }
        public bool TryGetValue(T equalValue, out T actualValue) { if (d.TryGetValue(S(equalValue), out actualValue)) return true; actualValue = equalValue; return false; }
        public ImmutableHashSet<T> Clear() { return Of(d.Clear()); }
        public ImmutableHashSet<T> Add(T item) { return Of(d.Add(S(item), item)); }
        public ImmutableHashSet<T> Remove(T item) { return Of(d.Remove(S(item))); }
        public ImmutableHashSet<T> Union(IEnumerable<T> other) { var x = d; foreach (T v in Need(other)) x = x.Add(S(v), v); return Of(x); }
        public ImmutableHashSet<T> Except(IEnumerable<T> other) { var x = d; foreach (T v in Need(other)) x = x.Remove(S(v)); return Of(x); }
        public ImmutableHashSet<T> Intersect(IEnumerable<T> other) { var o = Other(other); var x = d; foreach (T v in this) if (!o.Contains(v)) x = x.Remove(S(v)); return Of(x); }
        public ImmutableHashSet<T> SymmetricExcept(IEnumerable<T> other) { var x = d; foreach (T v in Other(other)) x = d.ContainsKey(S(v)) ? x.Remove(S(v)) : x.Add(S(v), v); return Of(x); }
        public bool SetEquals(IEnumerable<T> other) { var o = Other(other); if (o.Count != Count) return false; foreach (T v in o) if (!Contains(v)) return false; return true; }
        public bool IsSubsetOf(IEnumerable<T> other) { var o = Other(other); foreach (T v in this) if (!o.Contains(v)) return false; return true; }
        public bool IsProperSubsetOf(IEnumerable<T> other) { return IsSubsetOf(other) && Other(other).Count > Count; }
        public bool IsSupersetOf(IEnumerable<T> other) { foreach (T v in Need(other)) if (!Contains(v)) return false; return true; }
        public bool IsProperSupersetOf(IEnumerable<T> other) { return IsSupersetOf(other) && Other(other).Count < Count; }
        public bool Overlaps(IEnumerable<T> other) { foreach (T v in Need(other)) if (Contains(v)) return true; return false; }
        IImmutableSet<T> IImmutableSet<T>.Clear() { return Clear(); }
        IImmutableSet<T> IImmutableSet<T>.Add(T value) { return Add(value); }
        IImmutableSet<T> IImmutableSet<T>.Remove(T value) { return Remove(value); }
        public IEnumerator<T> GetEnumerator() { return d.Values.GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return d.Values.GetEnumerator(); }
        bool ICollection<T>.IsReadOnly { get { return true; } }
        void ICollection<T>.CopyTo(T[] array, int arrayIndex) { foreach (T v in this) array[arrayIndex++] = v; }
        bool ISet<T>.Add(T item) { throw new NotSupportedException(); }
        void ISet<T>.ExceptWith(IEnumerable<T> other) { throw new NotSupportedException(); }
        void ISet<T>.IntersectWith(IEnumerable<T> other) { throw new NotSupportedException(); }
        void ISet<T>.SymmetricExceptWith(IEnumerable<T> other) { throw new NotSupportedException(); }
        void ISet<T>.UnionWith(IEnumerable<T> other) { throw new NotSupportedException(); }
        void ICollection<T>.Add(T item) { throw new NotSupportedException(); }
        void ICollection<T>.Clear() { throw new NotSupportedException(); }
        bool ICollection<T>.Remove(T item) { throw new NotSupportedException(); }
        public Builder ToBuilder() { return new Builder(this); }
        public sealed class Builder : IEnumerable<T>
        {
            ImmutableHashSet<T> s; internal Builder(ImmutableHashSet<T> s) { this.s = s; }
            public int Count { get { return s.Count; } }
            public bool Add(T item) { int n = s.Count; s = s.Add(item); return s.Count > n; }
            public bool Remove(T item) { int n = s.Count; s = s.Remove(item); return s.Count < n; }
            public bool Contains(T item) { return s.Contains(item); }
            public void Clear() { s = s.Clear(); }
            public void UnionWith(IEnumerable<T> other) { s = s.Union(other); }
            public void ExceptWith(IEnumerable<T> other) { s = s.Except(other); }
            public void IntersectWith(IEnumerable<T> other) { s = s.Intersect(other); }
            public ImmutableHashSet<T> ToImmutable() { return s; }
            public IEnumerator<T> GetEnumerator() { return s.GetEnumerator(); }
            IEnumerator IEnumerable.GetEnumerator() { return s.GetEnumerator(); }
        }
    }
    public static class ImmutableHashSet
    {
        public static ImmutableHashSet<T> Create<T>() { return ImmutableHashSet<T>.Empty; }
        public static ImmutableHashSet<T> Create<T>(IEqualityComparer<T> equalityComparer) { return new ImmutableHashSet<T>(equalityComparer); }
        public static ImmutableHashSet<T> Create<T>(T item) { return ImmutableHashSet<T>.Empty.Add(item); }
        public static ImmutableHashSet<T> Create<T>(params T[] items) { if (items == null) throw new ArgumentNullException("items"); return ImmutableHashSet<T>.Empty.Union(items); }
        public static ImmutableHashSet<T> Create<T>(ReadOnlySpan<T> items) { return ImmutableHashSet<T>.Empty.Union(items.ToArray()); }
        public static ImmutableHashSet<T> CreateRange<T>(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); return ImmutableHashSet<T>.Empty.Union(items); }
        public static ImmutableHashSet<T>.Builder CreateBuilder<T>() { return ImmutableHashSet<T>.Empty.ToBuilder(); }
        public static ImmutableHashSet<T> ToImmutableHashSet<T>(this IEnumerable<T> source) { return ToImmutableHashSet(source, null); }
        public static ImmutableHashSet<T> ToImmutableHashSet<T>(this IEnumerable<T> source, IEqualityComparer<T> equalityComparer) { if (source == null) throw new ArgumentNullException("items"); return Create(equalityComparer).Union(source); }
    }
    public sealed class ImmutableStack<T> : IEnumerable<T>
    {
        readonly T head; readonly ImmutableStack<T> tail;
        public static ImmutableStack<T> Empty { get; } = new ImmutableStack<T>();
        ImmutableStack() { }
        ImmutableStack(T head, ImmutableStack<T> tail) { this.head = head; this.tail = tail; }
        void Full() { if (tail == null) throw new InvalidOperationException("This operation does not apply to an empty instance."); }
        public bool IsEmpty { get { return tail == null; } }
        public ImmutableStack<T> Clear() { return Empty; }
        public T Peek() { Full(); return head; }
        public ImmutableStack<T> Push(T value) { return new ImmutableStack<T>(value, this); }
        public ImmutableStack<T> Pop() { Full(); return tail; }
        public ImmutableStack<T> Pop(out T value) { Full(); value = head; return tail; }
        public IEnumerator<T> GetEnumerator() { for (var s = this; s.tail != null; s = s.tail) yield return s.head; }
        IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    public static class ImmutableStack
    {
        public static ImmutableStack<T> Create<T>() { return ImmutableStack<T>.Empty; }
        public static ImmutableStack<T> Create<T>(T item) { return ImmutableStack<T>.Empty.Push(item); }
        public static ImmutableStack<T> Create<T>(params T[] items) { return CreateRange(items); }
        public static ImmutableStack<T> Create<T>(ReadOnlySpan<T> items) { return CreateRange(items.ToArray()); }
        public static ImmutableStack<T> CreateRange<T>(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); var s = ImmutableStack<T>.Empty; foreach (T x in items) s = s.Push(x); return s; }
    }
    public sealed class ImmutableQueue<T> : IEnumerable<T>
    {
        readonly T[] a;
        public static ImmutableQueue<T> Empty { get; } = new ImmutableQueue<T>(new T[0]);
        internal ImmutableQueue(T[] a) { this.a = a; }
        void Full() { if (a.Length == 0) throw new InvalidOperationException("This operation does not apply to an empty instance."); }
        public bool IsEmpty { get { return a.Length == 0; } }
        public ImmutableQueue<T> Clear() { return Empty; }
        public T Peek() { Full(); return a[0]; }
        public ImmutableQueue<T> Enqueue(T value) { var b = new T[a.Length + 1]; Array.Copy(a, b, a.Length); b[a.Length] = value; return new ImmutableQueue<T>(b); }
        public ImmutableQueue<T> Dequeue() { Full(); if (a.Length == 1) return Empty; var b = new T[a.Length - 1]; Array.Copy(a, 1, b, 0, b.Length); return new ImmutableQueue<T>(b); }
        public ImmutableQueue<T> Dequeue(out T value) { Full(); value = a[0]; return Dequeue(); }
        public IEnumerator<T> GetEnumerator() { return ((IEnumerable<T>)a).GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return a.GetEnumerator(); }
    }
    public static class ImmutableQueue
    {
        public static ImmutableQueue<T> Create<T>() { return ImmutableQueue<T>.Empty; }
        public static ImmutableQueue<T> Create<T>(T item) { return new ImmutableQueue<T>(new T[] { item }); }
        public static ImmutableQueue<T> Create<T>(params T[] items) { return CreateRange(items); }
        public static ImmutableQueue<T> Create<T>(ReadOnlySpan<T> items) { return CreateRange(items.ToArray()); }
        public static ImmutableQueue<T> CreateRange<T>(IEnumerable<T> items) { if (items == null) throw new ArgumentNullException("items"); var a = new List<T>(items).ToArray(); return a.Length == 0 ? ImmutableQueue<T>.Empty : new ImmutableQueue<T>(a); }
    }
}
namespace System.Runtime.InteropServices
{
    public static class ImmutableCollectionsMarshal
    {
        public static System.Collections.Immutable.ImmutableArray<T> AsImmutableArray<T>(T[] array) { return new System.Collections.Immutable.ImmutableArray<T>(array); }
        public static T[] AsArray<T>(System.Collections.Immutable.ImmutableArray<T> array) { return array.a; }
    }
}
namespace System.Linq
{
    public static class ImmutableArrayExtensions
    {
        static T[] A<T>(System.Collections.Immutable.ImmutableArray<T> s) { int n = s.Length; return s.a; }
        public static bool Any<T>(this System.Collections.Immutable.ImmutableArray<T> source) { return A(source).Length > 0; }
        public static bool Any<T>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, bool> predicate) { return Enumerable.Any(A(source), predicate); }
        public static bool All<T>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, bool> predicate) { return Enumerable.All(A(source), predicate); }
        public static T First<T>(this System.Collections.Immutable.ImmutableArray<T> source) { return Enumerable.First(A(source)); }
        public static T First<T>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, bool> predicate) { return Enumerable.First(A(source), predicate); }
        public static T FirstOrDefault<T>(this System.Collections.Immutable.ImmutableArray<T> source) { return A(source).Length == 0 ? default(T) : source.a[0]; }
        public static T FirstOrDefault<T>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, bool> predicate) { return Enumerable.FirstOrDefault(A(source), predicate); }
        public static T Last<T>(this System.Collections.Immutable.ImmutableArray<T> source) { return Enumerable.Last(A(source)); }
        public static T LastOrDefault<T>(this System.Collections.Immutable.ImmutableArray<T> source) { return A(source).Length == 0 ? default(T) : source.a[source.a.Length - 1]; }
        public static T ElementAt<T>(this System.Collections.Immutable.ImmutableArray<T> source, int index) { return source[index]; }
        public static T[] ToArray<T>(this System.Collections.Immutable.ImmutableArray<T> source) { return (T[])A(source).Clone(); }
        public static IEnumerable<R> Select<T, R>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, R> selector) { return Enumerable.Select(A(source), selector); }
        public static IEnumerable<T> Where<T>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, bool> predicate) { return Enumerable.Where(A(source), predicate); }
        public static Dictionary<K, T> ToDictionary<K, T>(this System.Collections.Immutable.ImmutableArray<T> source, Func<T, K> keySelector) { return Enumerable.ToDictionary(A(source), keySelector); }
    }
}
namespace System.Collections.Frozen
{
    using System.Collections.Immutable;
    public abstract class FrozenDictionary<K, V> : IDictionary<K, V>, IReadOnlyDictionary<K, V>
    {
        readonly Dictionary<K, int> at; readonly K[] k; readonly V[] v; readonly IEqualityComparer<K> c;
        internal FrozenDictionary(List<K> keys, List<V> values, Dictionary<K, int> at, IEqualityComparer<K> c) { k = keys.ToArray(); v = values.ToArray(); this.at = at; this.c = c; }
        public static FrozenDictionary<K, V> Empty { get; } = FrozenDictionary.Make<K, V>(new List<K>(), new List<V>(), null);
        void Walk() { if (k.Length > (c == null && FrozenSet.Plain<K>() ? 10 : 4)) Kernel.Refuse("the order of a frozen dictionary with " + k.Length + " elements", "Up to four, and up to ten with numbers as keys, it is known. Looking a key up is modelled for any number."); }
        public int Count { get { return k.Length; } }
        public IEqualityComparer<K> Comparer { get { return c ?? EqualityComparer<K>.Default; } }
        public ImmutableArray<K> Keys { get { Walk(); return ImmutableArray.Create(k); } }
        public ImmutableArray<V> Values { get { Walk(); return ImmutableArray.Create(v); } }
        ICollection<K> IDictionary<K, V>.Keys { get { return Keys; } }
        ICollection<V> IDictionary<K, V>.Values { get { return Values; } }
        IEnumerable<K> IReadOnlyDictionary<K, V>.Keys { get { return Keys; } }
        IEnumerable<V> IReadOnlyDictionary<K, V>.Values { get { return Values; } }
        public ref readonly V this[K key] { get { if (key == null) throw new ArgumentNullException("key"); int i; if (!at.TryGetValue(key, out i)) throw new KeyNotFoundException("The given key '" + key + "' was not present in the dictionary."); return ref v[i]; } }
        V IDictionary<K, V>.this[K key] { get { return this[key]; } set { throw new NotSupportedException(); } }
        V IReadOnlyDictionary<K, V>.this[K key] { get { return this[key]; } }
        public bool ContainsKey(K key) { if (key == null) throw new ArgumentNullException("key"); return at.ContainsKey(key); }
        public bool TryGetValue(K key, out V value) { if (key == null) throw new ArgumentNullException("key"); int i; if (at.TryGetValue(key, out i)) { value = v[i]; return true; } value = default(V); return false; }
        public void CopyTo(KeyValuePair<K, V>[] destination, int destinationIndex) { Walk(); for (int i = 0; i < k.Length; i++) destination[destinationIndex + i] = new KeyValuePair<K, V>(k[i], v[i]); }
        public IEnumerator<KeyValuePair<K, V>> List() { for (int i = 0; i < k.Length; i++) yield return new KeyValuePair<K, V>(k[i], v[i]); }
        public Enumerator GetEnumerator() { Walk(); return new Enumerator(k, v); }
        IEnumerator<KeyValuePair<K, V>> IEnumerable<KeyValuePair<K, V>>.GetEnumerator() { Walk(); return List(); }
        IEnumerator IEnumerable.GetEnumerator() { Walk(); return List(); }
        bool ICollection<KeyValuePair<K, V>>.IsReadOnly { get { return true; } }
        bool ICollection<KeyValuePair<K, V>>.Contains(KeyValuePair<K, V> item) { V x; return TryGetValue(item.Key, out x) && EqualityComparer<V>.Default.Equals(x, item.Value); }
        void IDictionary<K, V>.Add(K key, V value) { throw new NotSupportedException(); }
        bool IDictionary<K, V>.Remove(K key) { throw new NotSupportedException(); }
        void ICollection<KeyValuePair<K, V>>.Add(KeyValuePair<K, V> item) { throw new NotSupportedException(); }
        void ICollection<KeyValuePair<K, V>>.Clear() { throw new NotSupportedException(); }
        bool ICollection<KeyValuePair<K, V>>.Remove(KeyValuePair<K, V> item) { throw new NotSupportedException(); }
        public struct Enumerator { readonly K[] k; readonly V[] v; int i; internal Enumerator(K[] k, V[] v) { this.k = k; this.v = v; i = -1; } public bool MoveNext() { if (i < k.Length) i++; return i < k.Length; } public KeyValuePair<K, V> Current { get { if (i < 0 || i >= k.Length) throw new InvalidOperationException(); return new KeyValuePair<K, V>(k[i], v[i]); } } }
    }
    sealed class Frozen<K, V> : FrozenDictionary<K, V> { internal Frozen(List<K> k, List<V> v, Dictionary<K, int> at, IEqualityComparer<K> c) : base(k, v, at, c) { } }
    public static class FrozenDictionary
    {
        internal static FrozenDictionary<K, V> Make<K, V>(List<K> keys, List<V> values, IEqualityComparer<K> c)
        {
            var at = new Dictionary<K, int>(c); var k = new List<K>(); var v = new List<V>();
            for (int i = 0; i < keys.Count; i++) { int j; if (at.TryGetValue(keys[i], out j)) v[j] = values[i]; else { at[keys[i]] = k.Count; k.Add(keys[i]); v.Add(values[i]); } }
            return new Frozen<K, V>(k, v, at, c);
        }
        public static FrozenDictionary<K, V> ToFrozenDictionary<K, V>(this IEnumerable<KeyValuePair<K, V>> source, IEqualityComparer<K> comparer = null) { if (source == null) throw new ArgumentNullException("source"); var d = source as FrozenDictionary<K, V>; if (d != null && comparer == null) return d; var k = new List<K>(); var v = new List<V>(); foreach (var p in source) { k.Add(p.Key); v.Add(p.Value); } return Make(k, v, comparer); }
        public static FrozenDictionary<K, T> ToFrozenDictionary<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> comparer = null) { return ToFrozenDictionary(source, keySelector, x => x, comparer); }
        public static FrozenDictionary<K, V> ToFrozenDictionary<T, K, V>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, V> elementSelector, IEqualityComparer<K> comparer = null) { if (source == null) throw new ArgumentNullException("source"); if (keySelector == null) throw new ArgumentNullException("keySelector"); if (elementSelector == null) throw new ArgumentNullException("elementSelector"); var k = new List<K>(); var v = new List<V>(); foreach (T x in source) { k.Add(keySelector(x)); v.Add(elementSelector(x)); } return Make(k, v, comparer); }
    }
    public abstract class FrozenSet<T> : IReadOnlySet<T>, ICollection<T>
    {
        readonly HashSet<T> s; readonly T[] a; readonly bool plain;
        internal FrozenSet(HashSet<T> s, bool own) { this.s = s; a = new List<T>(s).ToArray(); plain = !own && FrozenSet.Plain<T>(); if (plain && a.Length <= 10) Array.Sort(a); }
        public static FrozenSet<T> Empty { get; } = new FrozenItems<T>(new HashSet<T>(), false);
        void Walk() { if (a.Length > (plain ? 10 : 4)) Kernel.Refuse("the order of a frozen set with " + a.Length + " elements", "Up to four, and up to ten of numbers, it is known. Contains is modelled for any number."); }
        public int Count { get { return a.Length; } }
        public ImmutableArray<T> Items { get { Walk(); return ImmutableArray.Create(a); } }
        public bool Contains(T item) { return s.Contains(item); }
        public bool TryGetValue(T equalValue, out T actualValue) { return s.TryGetValue(equalValue, out actualValue); }
        public void CopyTo(T[] destination, int destinationIndex) { Walk(); Array.Copy(a, 0, destination, destinationIndex, a.Length); }
        public bool IsProperSubsetOf(IEnumerable<T> other) { return s.IsProperSubsetOf(other); }
        public bool IsProperSupersetOf(IEnumerable<T> other) { return s.IsProperSupersetOf(other); }
        public bool IsSubsetOf(IEnumerable<T> other) { return s.IsSubsetOf(other); }
        public bool IsSupersetOf(IEnumerable<T> other) { return s.IsSupersetOf(other); }
        public bool Overlaps(IEnumerable<T> other) { return s.Overlaps(other); }
        public bool SetEquals(IEnumerable<T> other) { return s.SetEquals(other); }
        public Enumerator GetEnumerator() { Walk(); return new Enumerator(a); }
        IEnumerator<T> IEnumerable<T>.GetEnumerator() { Walk(); return ((IEnumerable<T>)a).GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { Walk(); return a.GetEnumerator(); }
        bool ICollection<T>.IsReadOnly { get { return true; } }
        void ICollection<T>.Add(T item) { throw new NotSupportedException(); }
        void ICollection<T>.Clear() { throw new NotSupportedException(); }
        bool ICollection<T>.Remove(T item) { throw new NotSupportedException(); }
        public struct Enumerator { readonly T[] a; int i; internal Enumerator(T[] a) { this.a = a; i = -1; } public bool MoveNext() { if (i < a.Length) i++; return i < a.Length; } public T Current { get { if (i < 0 || i >= a.Length) throw new InvalidOperationException(); return a[i]; } } }
    }
    sealed class FrozenItems<T> : FrozenSet<T> { internal FrozenItems(HashSet<T> s, bool own) : base(s, own) { } }
    public static class FrozenSet
    {
        internal static bool Plain<T>() { object o = default(T); return o != null && (o is int || o is long || o is byte || o is char || o is double || o is decimal || o is short || o is uint || o is ulong || o is ushort || o is sbyte || o is float || o is bool || o is DateTime || o is DateOnly || o is TimeOnly || o is TimeSpan || o is Guid || o is DateTimeOffset || typeof(T).IsEnum); }
        public static FrozenSet<T> ToFrozenSet<T>(this IEnumerable<T> source, IEqualityComparer<T> comparer = null) { if (source == null) throw new ArgumentNullException("source"); var f = source as FrozenSet<T>; return f != null && comparer == null ? f : new FrozenItems<T>(new HashSet<T>(source, comparer), comparer != null); }
        public static FrozenSet<T> Create<T>(ReadOnlySpan<T> source) { return new FrozenItems<T>(new HashSet<T>(source.ToArray()), false); }
    }
}
