// Linq.cs - System.Linq.Enumerable for the .NET chip: written in C#, compiled, and run by the chip like the program itself.
// When a query reads its source, in which order it calls the program, and the exceptions: as measured (csharp50.cs, csharp51.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Collections;
using System.Collections.Generic;
using Alchemy;
namespace System.Linq
{
    public interface IGrouping<out TKey, out TElement> : IEnumerable<TElement> { TKey Key { get; } }
    public interface ILookup<TKey, TElement> : IEnumerable<IGrouping<TKey, TElement>> { int Count { get; } IEnumerable<TElement> this[TKey key] { get; } bool Contains(TKey key); }
    public interface IOrderedEnumerable<out TElement> : IEnumerable<TElement> { IOrderedEnumerable<TElement> CreateOrderedEnumerable<TKey>(Func<TElement, TKey> keySelector, IComparer<TKey> comparer, bool descending); }
    class Group<K, E> : IGrouping<K, E>, IList<E>, IReadOnlyList<E>
    {
        public K key; public List<E> l = new List<E>(); public K Key { get { return key; } } public int Count { get { return l.Count; } } public bool IsReadOnly { get { return true; } }
        public E this[int i] { get { return l[i]; } set { throw new NotSupportedException(); } }
        E IReadOnlyList<E>.this[int i] { get { return l[i]; } }
        public void Add(E e) { throw new NotSupportedException(); } public void Clear() { throw new NotSupportedException(); } public bool Remove(E e) { throw new NotSupportedException(); } public void Insert(int i, E e) { throw new NotSupportedException(); } public void RemoveAt(int i) { throw new NotSupportedException(); }
        public bool Contains(E e) { return IndexOf(e) >= 0; } public int IndexOf(E e) { for (int i = 0; i < l.Count; i++) if (EqualityComparer<E>.Default.Equals(l[i], e)) return i; return -1; } public void CopyTo(E[] a, int i) { foreach (E e in l) a[i++] = e; }
        public IEnumerator<E> GetEnumerator() { for (int i = 0; i < l.Count; i++) yield return l[i]; } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    public class Lookup<TKey, TElement> : ILookup<TKey, TElement>
    {
        internal readonly Table<TKey, Group<TKey, TElement>> t; internal readonly List<Group<TKey, TElement>> all = new List<Group<TKey, TElement>>();
        internal Lookup(IEqualityComparer<TKey> c) { t = new Table<TKey, Group<TKey, TElement>>(c); }
        internal Group<TKey, TElement> Of(TKey k) { int i = t.Find(k); if (i >= 0) return t.s[i].Value; var g = new Group<TKey, TElement> { key = k }; t.Put(k, g); all.Add(g); return g; }
        public int Count { get { return all.Count; } } public bool Contains(TKey key) { return t.Find(key) >= 0; }
        public IEnumerable<TElement> this[TKey key] { get { int i = t.Find(key); if (i < 0) return new TElement[0]; return t.s[i].Value; } }
        public IEnumerator<IGrouping<TKey, TElement>> GetEnumerator() { for (int i = 0; i < all.Count; i++) yield return all[i]; } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    abstract class Ordered<T> : IOrderedEnumerable<T>
    {
        public IEnumerable<T> source; public Ordered<T> before;
        public abstract void Keys(T[] a); public abstract int Compare(int i, int j); public abstract void Forget();
        public IOrderedEnumerable<T> CreateOrderedEnumerable<K>(Func<T, K> f, IComparer<K> c, bool down) { Kernel.Need(f, "keySelector"); return new Ordered<T, K> { source = source, before = this, f = f, c = c ?? Comparer<K>.Default, down = down }; }
        public IEnumerator<T> GetEnumerator()
        {
            T[] a = source.ToArray(); if (a.Length == 0) yield break;
            var all = new List<Ordered<T>>(); for (Ordered<T> o = this; o != null; o = o.before) all.Insert(0, o);
            foreach (var o in all) o.Keys(a);
            int[] map = new int[a.Length]; for (int i = 0; i < map.Length; i++) map[i] = i;
            var levels = all.ToArray();
            Sorter.Sort(map, 0, map.Length, (x, y) => { if (x == y) return 0; for (int i = 0; i < levels.Length; i++) { int r = levels[i].Compare(x, y); if (r != 0) return r; } return x - y; });
            foreach (var o in all) o.Forget();
            for (int i = 0; i < map.Length; i++) yield return a[map[i]];
        }
        IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    class Ordered<T, K> : Ordered<T>
    {
        public Func<T, K> f; public IComparer<K> c; public bool down; K[] k;
        public override void Keys(T[] a) { k = new K[a.Length]; for (int i = 0; i < a.Length; i++) k[i] = f(a[i]); }
        public override int Compare(int i, int j) { int r = c.Compare(k[i], k[j]); return r == 0 ? 0 : (down != (r > 0)) ? 1 : -1; }
        public override void Forget() { k = null; }
    }
    // Select over a list, and a part of it: .NET goes to the element that is asked for and calls the program for that one only
    // (measured: csharp56.cs).  all: how the whole is gone through.
    class Indexed<R> : IEnumerable<R>
    {
        public Func<int, R> at; public Func<int> n; public Func<IEnumerable<R>> all;
        IEnumerable<R> Each() { for (int i = 0; i < n(); i++) yield return at(i); }
        public Indexed<R> Part(int skip, int take) { var q = this; return new Indexed<R> { at = i => q.at(i + skip), n = () => { int k = q.n() - skip; return k < 0 ? 0 : k < take ? k : take; } }; }
        public IEnumerator<R> GetEnumerator() { return (all == null ? Each() : all()).GetEnumerator(); } IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
    }
    public static class Enumerable
    {
        static void Need(object o, string name) { Kernel.Need(o, name); }
        static Exception NoElements() { return new InvalidOperationException("Sequence contains no elements"); }
        static Exception NoMatch() { return new InvalidOperationException("Sequence contains no matching element"); }
        static Exception Many() { return new InvalidOperationException("Sequence contains more than one element"); }
        static Exception ManyMatch() { return new InvalidOperationException("Sequence contains more than one matching element"); }
        static void Two(object a, object b) { Need(a, "first"); Need(b, "second"); }

        public static IEnumerable<T> Empty<T>() { return new T[0]; }
        public static IEnumerable<int> Range(int start, int count) { if (count < 0 || (long)start + count - 1 > int.MaxValue) throw new ArgumentOutOfRangeException("count"); return count == 0 ? new int[0] : RangeI(start, count); }
        static IEnumerable<int> RangeI(int start, int count) { for (int i = 0; i < count; i++) yield return start + i; }
        public static IEnumerable<T> Repeat<T>(T element, int count) { if (count < 0) throw new ArgumentOutOfRangeException("count"); return RepeatI(element, count); }
        static IEnumerable<T> RepeatI<T>(T e, int n) { for (int i = 0; i < n; i++) yield return e; }
        public static IEnumerable<T> AsEnumerable<T>(this IEnumerable<T> source) { return source; }

        public static IEnumerable<T> Where<T>(this IEnumerable<T> source, Func<T, bool> predicate) { Need(source, "source"); Need(predicate, "predicate"); return WhereI(source, predicate); }
        static IEnumerable<T> WhereI<T>(IEnumerable<T> s, Func<T, bool> f) { foreach (T x in s) if (f(x)) yield return x; }
        public static IEnumerable<T> Where<T>(this IEnumerable<T> source, Func<T, int, bool> predicate) { Need(source, "source"); Need(predicate, "predicate"); return WhereN(source, predicate); }
        static IEnumerable<T> WhereN<T>(IEnumerable<T> s, Func<T, int, bool> f) { int i = -1; foreach (T x in s) { checked { i++; } if (f(x, i)) yield return x; } }
        public static IEnumerable<R> Select<T, R>(this IEnumerable<T> source, Func<T, R> selector) { Need(source, "source"); Need(selector, "selector");
            var l = source as IList<T>; if (l != null) return new Indexed<R> { at = i => selector(l[i]), n = () => l.Count, all = () => SelectI(source, selector) };
            var q = source as Indexed<T>; if (q != null) return new Indexed<R> { at = i => selector(q.at(i)), n = q.n, all = () => SelectI(source, selector) };
            return SelectI(source, selector);
        }
        static IEnumerable<R> SelectI<T, R>(IEnumerable<T> s, Func<T, R> f) { foreach (T x in s) yield return f(x); }
        public static IEnumerable<R> Select<T, R>(this IEnumerable<T> source, Func<T, int, R> selector) { Need(source, "source"); Need(selector, "selector"); return SelectN(source, selector); }
        static IEnumerable<R> SelectN<T, R>(IEnumerable<T> s, Func<T, int, R> f) { int i = -1; foreach (T x in s) { checked { i++; } yield return f(x, i); } }
        public static IEnumerable<R> SelectMany<T, R>(this IEnumerable<T> source, Func<T, IEnumerable<R>> selector) { Need(source, "source"); Need(selector, "selector"); return ManyI(source, selector); }
        static IEnumerable<R> ManyI<T, R>(IEnumerable<T> s, Func<T, IEnumerable<R>> f) { foreach (T x in s) foreach (R r in f(x)) yield return r; }
        public static IEnumerable<R> SelectMany<T, R>(this IEnumerable<T> source, Func<T, int, IEnumerable<R>> selector) { Need(source, "source"); Need(selector, "selector"); return ManyN(source, selector); }
        static IEnumerable<R> ManyN<T, R>(IEnumerable<T> s, Func<T, int, IEnumerable<R>> f) { int i = -1; foreach (T x in s) { checked { i++; } foreach (R r in f(x, i)) yield return r; } }
        public static IEnumerable<R> SelectMany<T, C, R>(this IEnumerable<T> source, Func<T, IEnumerable<C>> collectionSelector, Func<T, C, R> resultSelector) { Need(source, "source"); Need(collectionSelector, "collectionSelector"); Need(resultSelector, "resultSelector"); return ManyR(source, collectionSelector, resultSelector); }
        static IEnumerable<R> ManyR<T, C, R>(IEnumerable<T> s, Func<T, IEnumerable<C>> f, Func<T, C, R> g) { foreach (T x in s) foreach (C c in f(x)) yield return g(x, c); }

        public static IEnumerable<T> Take<T>(this IEnumerable<T> source, int count) { Need(source, "source"); if (count <= 0) return new T[0]; var q = source as Indexed<T>; return q != null ? q.Part(0, count) : TakeI(source, count); }
        static IEnumerable<T> TakeI<T>(IEnumerable<T> s, int n) { foreach (T x in s) { yield return x; if (--n == 0) break; } }
        public static IEnumerable<T> Skip<T>(this IEnumerable<T> source, int count) { Need(source, "source"); var q = source as Indexed<T>; return q != null ? q.Part(count < 0 ? 0 : count, int.MaxValue) : SkipI(source, count); }
        static IEnumerable<T> SkipI<T>(IEnumerable<T> s, int n) { using (var e = s.GetEnumerator()) { while (n > 0 && e.MoveNext()) n--; if (n <= 0) while (e.MoveNext()) yield return e.Current; } }
        public static IEnumerable<T> TakeWhile<T>(this IEnumerable<T> source, Func<T, bool> predicate) { Need(source, "source"); Need(predicate, "predicate"); return TakeW(source, predicate); }
        static IEnumerable<T> TakeW<T>(IEnumerable<T> s, Func<T, bool> f) { foreach (T x in s) { if (!f(x)) break; yield return x; } }
        public static IEnumerable<T> TakeWhile<T>(this IEnumerable<T> source, Func<T, int, bool> predicate) { Need(source, "source"); Need(predicate, "predicate"); return TakeWN(source, predicate); }
        static IEnumerable<T> TakeWN<T>(IEnumerable<T> s, Func<T, int, bool> f) { int i = -1; foreach (T x in s) { if (!f(x, ++i)) break; yield return x; } }
        public static IEnumerable<T> SkipWhile<T>(this IEnumerable<T> source, Func<T, bool> predicate) { Need(source, "source"); Need(predicate, "predicate"); return SkipW(source, predicate); }
        static IEnumerable<T> SkipW<T>(IEnumerable<T> s, Func<T, bool> f) { bool on = false; foreach (T x in s) { if (!on && !f(x)) on = true; if (on) yield return x; } }
        public static IEnumerable<T> SkipWhile<T>(this IEnumerable<T> source, Func<T, int, bool> predicate) { Need(source, "source"); Need(predicate, "predicate"); return SkipWN(source, predicate); }
        static IEnumerable<T> SkipWN<T>(IEnumerable<T> s, Func<T, int, bool> f) { bool on = false; int i = -1; foreach (T x in s) { if (!on && !f(x, ++i)) on = true; if (on) yield return x; } }
        public static IEnumerable<T> TakeLast<T>(this IEnumerable<T> source, int count) { Need(source, "source"); if (count <= 0) return new T[0]; var q = source as Indexed<T>; return q != null ? q.Part(Math.Max(0, q.n() - count), count) : TakeL(source, count); }
        static IEnumerable<T> TakeL<T>(IEnumerable<T> s, int n) { var q = new Queue<T>(); foreach (T x in s) { if (q.Count == n) q.Dequeue(); q.Enqueue(x); } while (q.Count > 0) yield return q.Dequeue(); }
        public static IEnumerable<T> SkipLast<T>(this IEnumerable<T> source, int count) { Need(source, "source"); var q = source as Indexed<T>; return q != null ? q.Part(0, Math.Max(0, q.n() - count)) : SkipL(source, count); }
        static IEnumerable<T> SkipL<T>(IEnumerable<T> s, int n) { var q = new Queue<T>(); foreach (T x in s) { q.Enqueue(x); if (q.Count > n) yield return q.Dequeue(); } }
        public static IEnumerable<T[]> Chunk<T>(this IEnumerable<T> source, int size) { Need(source, "source"); if (size < 1) throw new ArgumentOutOfRangeException("size"); return ChunkI(source, size); }
        static IEnumerable<T[]> ChunkI<T>(IEnumerable<T> s, int n) { var l = new List<T>(); foreach (T x in s) { l.Add(x); if (l.Count == n) { yield return l.ToArray(); l.Clear(); } } if (l.Count > 0) yield return l.ToArray(); }

        public static IEnumerable<T> Concat<T>(this IEnumerable<T> first, IEnumerable<T> second) { Two(first, second); return ConcatI(first, second); }
        static IEnumerable<T> ConcatI<T>(IEnumerable<T> a, IEnumerable<T> b) { foreach (T x in a) yield return x; foreach (T x in b) yield return x; }
        public static IEnumerable<T> Append<T>(this IEnumerable<T> source, T element) { Need(source, "source"); return AppendI(source, element); }
        static IEnumerable<T> AppendI<T>(IEnumerable<T> s, T e) { foreach (T x in s) yield return x; yield return e; }
        public static IEnumerable<T> Prepend<T>(this IEnumerable<T> source, T element) { Need(source, "source"); return PrependI(source, element); }
        static IEnumerable<T> PrependI<T>(IEnumerable<T> s, T e) { yield return e; foreach (T x in s) yield return x; }
        public static IEnumerable<T> DefaultIfEmpty<T>(this IEnumerable<T> source) { return DefaultIfEmpty(source, default(T)); }
        public static IEnumerable<T> DefaultIfEmpty<T>(this IEnumerable<T> source, T defaultValue) { Need(source, "source"); return DefaultI(source, defaultValue); }
        static IEnumerable<T> DefaultI<T>(IEnumerable<T> s, T d) { bool any = false; foreach (T x in s) { any = true; yield return x; } if (!any) yield return d; }
        public static IEnumerable<T> Reverse<T>(this IEnumerable<T> source) { Need(source, "source"); return ReverseI(source); }
        static IEnumerable<T> ReverseI<T>(IEnumerable<T> s) { T[] a = s.ToArray(); for (int i = a.Length - 1; i >= 0; i--) yield return a[i]; }
        public static IEnumerable<R> Zip<A, B, R>(this IEnumerable<A> first, IEnumerable<B> second, Func<A, B, R> resultSelector) { Two(first, second); Need(resultSelector, "resultSelector"); return ZipI(first, second, resultSelector); }
        static IEnumerable<R> ZipI<A, B, R>(IEnumerable<A> a, IEnumerable<B> b, Func<A, B, R> f) { using (var x = a.GetEnumerator()) using (var y = b.GetEnumerator()) while (x.MoveNext() && y.MoveNext()) yield return f(x.Current, y.Current); }
        public static IEnumerable<ValueTuple<A, B>> Zip<A, B>(this IEnumerable<A> first, IEnumerable<B> second) { Two(first, second); return ZipI(first, second, (a, b) => new ValueTuple<A, B>(a, b)); }

        public static IEnumerable<T> Distinct<T>(this IEnumerable<T> source) { return Distinct(source, null); }
        public static IEnumerable<T> Distinct<T>(this IEnumerable<T> source, IEqualityComparer<T> comparer) { Need(source, "source"); return DistinctI(source, comparer); }
        static IEnumerable<T> DistinctI<T>(IEnumerable<T> s, IEqualityComparer<T> c) { var h = new HashSet<T>(c); foreach (T x in s) if (h.Add(x)) yield return x; }
        // .NET 9 (dev31)
        public static IEnumerable<T> Reverse<T>(this T[] source) { return Reverse((IEnumerable<T>)source); }      // .NET 10
        public static IEnumerable<ValueTuple<int, T>> Index<T>(this IEnumerable<T> source) { Need(source, "source"); return IndexS(source); }
        static IEnumerable<ValueTuple<int, T>> IndexS<T>(IEnumerable<T> source) { int i = -1; foreach (T v in source) { checked { i++; } yield return new ValueTuple<int, T>(i, v); } }
        public static IEnumerable<KeyValuePair<K, int>> CountBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> keyComparer = null) { Need(source, "source"); Need(keySelector, "keySelector"); return CountS(source, keySelector, keyComparer); }
        static IEnumerable<KeyValuePair<K, int>> CountS<T, K>(IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> comparer) { foreach (var g in GroupBy(source, keySelector, comparer)) yield return new KeyValuePair<K, int>(g.Key, Count(g)); }
        public static IEnumerable<T> DistinctBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return DistinctBy(source, keySelector, null); }
        public static IEnumerable<T> DistinctBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> comparer) { Need(source, "source"); Need(keySelector, "keySelector"); return DistinctK(source, keySelector, comparer); }
        static IEnumerable<T> DistinctK<T, K>(IEnumerable<T> s, Func<T, K> f, IEqualityComparer<K> c) { var h = new HashSet<K>(c); foreach (T x in s) if (h.Add(f(x))) yield return x; }
        public static IEnumerable<T> Union<T>(this IEnumerable<T> first, IEnumerable<T> second) { return Union(first, second, null); }
        public static IEnumerable<T> Union<T>(this IEnumerable<T> first, IEnumerable<T> second, IEqualityComparer<T> comparer) { Two(first, second); return DistinctI(ConcatI(first, second), comparer); }
        public static IEnumerable<T> Except<T>(this IEnumerable<T> first, IEnumerable<T> second) { return Except(first, second, null); }
        public static IEnumerable<T> Except<T>(this IEnumerable<T> first, IEnumerable<T> second, IEqualityComparer<T> comparer) { Two(first, second); return ExceptI(first, second, comparer); }
        static IEnumerable<T> ExceptI<T>(IEnumerable<T> a, IEnumerable<T> b, IEqualityComparer<T> c) { var h = new HashSet<T>(b, c); foreach (T x in a) if (h.Add(x)) yield return x; }
        public static IEnumerable<T> Intersect<T>(this IEnumerable<T> first, IEnumerable<T> second) { return Intersect(first, second, null); }
        public static IEnumerable<T> Intersect<T>(this IEnumerable<T> first, IEnumerable<T> second, IEqualityComparer<T> comparer) { Two(first, second); return IntersectI(first, second, comparer); }
        static IEnumerable<T> IntersectI<T>(IEnumerable<T> a, IEnumerable<T> b, IEqualityComparer<T> c) { var h = new HashSet<T>(b, c); foreach (T x in a) if (h.Remove(x)) yield return x; }

        public static IOrderedEnumerable<T> OrderBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return By(source, keySelector, null, false); }
        public static IOrderedEnumerable<T> OrderBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IComparer<K> comparer) { return By(source, keySelector, comparer, false); }
        public static IOrderedEnumerable<T> OrderByDescending<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return By(source, keySelector, null, true); }
        public static IOrderedEnumerable<T> OrderByDescending<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IComparer<K> comparer) { return By(source, keySelector, comparer, true); }
        static IOrderedEnumerable<T> By<T, K>(IEnumerable<T> s, Func<T, K> f, IComparer<K> c, bool down) { Need(s, "source"); Need(f, "keySelector"); return new Ordered<T, K> { source = s, f = f, c = c ?? Comparer<K>.Default, down = down }; }
        public static IOrderedEnumerable<T> ThenBy<T, K>(this IOrderedEnumerable<T> source, Func<T, K> keySelector) { return ThenBy(source, keySelector, null); }
        public static IOrderedEnumerable<T> ThenBy<T, K>(this IOrderedEnumerable<T> source, Func<T, K> keySelector, IComparer<K> comparer) { Need(source, "source"); return source.CreateOrderedEnumerable(keySelector, comparer, false); }
        public static IOrderedEnumerable<T> ThenByDescending<T, K>(this IOrderedEnumerable<T> source, Func<T, K> keySelector) { return ThenByDescending(source, keySelector, null); }
        public static IOrderedEnumerable<T> ThenByDescending<T, K>(this IOrderedEnumerable<T> source, Func<T, K> keySelector, IComparer<K> comparer) { Need(source, "source"); return source.CreateOrderedEnumerable(keySelector, comparer, true); }
        public static IOrderedEnumerable<T> Order<T>(this IEnumerable<T> source) { return By(source, x => x, null, false); }
        public static IOrderedEnumerable<T> Order<T>(this IEnumerable<T> source, IComparer<T> comparer) { return By(source, x => x, comparer, false); }
        public static IOrderedEnumerable<T> OrderDescending<T>(this IEnumerable<T> source) { return By(source, x => x, null, true); }

        static Lookup<K, E> Look<T, K, E>(IEnumerable<T> s, Func<T, K> f, Func<T, E> g, IEqualityComparer<K> c) { var l = new Lookup<K, E>(c); foreach (T x in s) l.Of(f(x)).l.Add(g(x)); return l; }
        static void Keyed(object source, object key) { Need(source, "source"); Need(key, "keySelector"); }
        public static IEnumerable<IGrouping<K, T>> GroupBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return GroupBy(source, keySelector, (IEqualityComparer<K>)null); }
        public static IEnumerable<IGrouping<K, T>> GroupBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> comparer) { Keyed(source, keySelector); return GroupI(source, keySelector, x => x, comparer); }
        public static IEnumerable<IGrouping<K, E>> GroupBy<T, K, E>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, E> elementSelector) { return GroupBy(source, keySelector, elementSelector, (IEqualityComparer<K>)null); }
        public static IEnumerable<IGrouping<K, E>> GroupBy<T, K, E>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, E> elementSelector, IEqualityComparer<K> comparer) { Keyed(source, keySelector); Need(elementSelector, "elementSelector"); return GroupI(source, keySelector, elementSelector, comparer); }
        static IEnumerable<IGrouping<K, E>> GroupI<T, K, E>(IEnumerable<T> s, Func<T, K> f, Func<T, E> g, IEqualityComparer<K> c) { foreach (var x in Look(s, f, g, c).all) yield return x; }
        public static IEnumerable<R> GroupBy<T, K, R>(this IEnumerable<T> source, Func<T, K> keySelector, Func<K, IEnumerable<T>, R> resultSelector) { return GroupBy(source, keySelector, resultSelector, null); }
        public static IEnumerable<R> GroupBy<T, K, R>(this IEnumerable<T> source, Func<T, K> keySelector, Func<K, IEnumerable<T>, R> resultSelector, IEqualityComparer<K> comparer) { Keyed(source, keySelector); Need(resultSelector, "resultSelector"); return GroupR(source, keySelector, x => x, resultSelector, comparer); }
        public static IEnumerable<R> GroupBy<T, K, E, R>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, E> elementSelector, Func<K, IEnumerable<E>, R> resultSelector) { Keyed(source, keySelector); Need(elementSelector, "elementSelector"); Need(resultSelector, "resultSelector"); return GroupR(source, keySelector, elementSelector, resultSelector, null); }
        static IEnumerable<R> GroupR<T, K, E, R>(IEnumerable<T> s, Func<T, K> f, Func<T, E> g, Func<K, IEnumerable<E>, R> h, IEqualityComparer<K> c) { foreach (var x in Look(s, f, g, c).all) yield return h(x.key, x); }
        public static ILookup<K, T> ToLookup<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { Keyed(source, keySelector); return Look(source, keySelector, x => x, null); }
        public static ILookup<K, T> ToLookup<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> comparer) { Keyed(source, keySelector); return Look(source, keySelector, x => x, comparer); }
        public static ILookup<K, E> ToLookup<T, K, E>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, E> elementSelector) { Keyed(source, keySelector); Need(elementSelector, "elementSelector"); return Look(source, keySelector, elementSelector, null); }
        static Lookup<K, T> Inner<T, K>(IEnumerable<T> s, Func<T, K> f, IEqualityComparer<K> c) { var l = new Lookup<K, T>(c); foreach (T x in s) { K k = f(x); if (k != null) l.Of(k).l.Add(x); } return l; }
        static void Joined(object a, object b, object c, object d, object e) { Need(a, "outer"); Need(b, "inner"); Need(c, "outerKeySelector"); Need(d, "innerKeySelector"); Need(e, "resultSelector"); }
        public static IEnumerable<R> Join<A, B, K, R>(this IEnumerable<A> outer, IEnumerable<B> inner, Func<A, K> outerKeySelector, Func<B, K> innerKeySelector, Func<A, B, R> resultSelector) { return Join(outer, inner, outerKeySelector, innerKeySelector, resultSelector, null); }
        public static IEnumerable<R> Join<A, B, K, R>(this IEnumerable<A> outer, IEnumerable<B> inner, Func<A, K> outerKeySelector, Func<B, K> innerKeySelector, Func<A, B, R> resultSelector, IEqualityComparer<K> comparer) { Joined(outer, inner, outerKeySelector, innerKeySelector, resultSelector); return JoinI(outer, inner, outerKeySelector, innerKeySelector, resultSelector, comparer); }
        static IEnumerable<R> JoinI<A, B, K, R>(IEnumerable<A> o, IEnumerable<B> i, Func<A, K> f, Func<B, K> g, Func<A, B, R> h, IEqualityComparer<K> c)
        {
            using (var e = o.GetEnumerator()) if (e.MoveNext()) { var l = Inner(i, g, c); if (l.Count != 0) do { A a = e.Current; int at = l.t.Find(f(a)); if (at >= 0) foreach (B b in l.t.s[at].Value.l) yield return h(a, b); } while (e.MoveNext()); }
        }
        public static IEnumerable<R> GroupJoin<A, B, K, R>(this IEnumerable<A> outer, IEnumerable<B> inner, Func<A, K> outerKeySelector, Func<B, K> innerKeySelector, Func<A, IEnumerable<B>, R> resultSelector) { Joined(outer, inner, outerKeySelector, innerKeySelector, resultSelector); return GroupJ(outer, inner, outerKeySelector, innerKeySelector, resultSelector); }
        static IEnumerable<R> GroupJ<A, B, K, R>(IEnumerable<A> o, IEnumerable<B> i, Func<A, K> f, Func<B, K> g, Func<A, IEnumerable<B>, R> h) { using (var e = o.GetEnumerator()) if (e.MoveNext()) { var l = Inner(i, g, null); do { A a = e.Current; yield return h(a, l[f(a)]); } while (e.MoveNext()); } }

        public static T[] ToArray<T>(this IEnumerable<T> source) { return ToList(source).ToArray(); }
        public static List<T> ToList<T>(this IEnumerable<T> source) { Need(source, "source"); var l = new List<T>(); foreach (T x in source) l.Add(x); return l; }
        public static HashSet<T> ToHashSet<T>(this IEnumerable<T> source) { return ToHashSet(source, null); }
        public static HashSet<T> ToHashSet<T>(this IEnumerable<T> source, IEqualityComparer<T> comparer) { Need(source, "source"); return new HashSet<T>(source, comparer); }
        public static Dictionary<K, T> ToDictionary<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { Keyed(source, keySelector); var d = new Dictionary<K, T>(); foreach (T x in source) d.Add(keySelector(x), x); return d; }
        public static Dictionary<K, T> ToDictionary<T, K>(this IEnumerable<T> source, Func<T, K> keySelector, IEqualityComparer<K> comparer) { Keyed(source, keySelector); var d = new Dictionary<K, T>(comparer); foreach (T x in source) d.Add(keySelector(x), x); return d; }
        public static Dictionary<K, E> ToDictionary<T, K, E>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, E> elementSelector) { Keyed(source, keySelector); Need(elementSelector, "elementSelector"); var d = new Dictionary<K, E>(); foreach (T x in source) d.Add(keySelector(x), elementSelector(x)); return d; }
        public static Dictionary<K, E> ToDictionary<T, K, E>(this IEnumerable<T> source, Func<T, K> keySelector, Func<T, E> elementSelector, IEqualityComparer<K> comparer) { Keyed(source, keySelector); Need(elementSelector, "elementSelector"); var d = new Dictionary<K, E>(comparer); foreach (T x in source) d.Add(keySelector(x), elementSelector(x)); return d; }
        public static IEnumerable<R> Cast<R>(this IEnumerable source) { Need(source, "source"); var s = source as IEnumerable<R>; return s ?? CastI<R>(source); }
        static IEnumerable<R> CastI<R>(IEnumerable s) { foreach (object x in s) yield return (R)x; }
        public static IEnumerable<R> OfType<R>(this IEnumerable source) { Need(source, "source"); return OfI<R>(source); }
        static IEnumerable<R> OfI<R>(IEnumerable s) { foreach (object x in s) if (x is R) yield return (R)x; }

        static bool FirstOf<T>(IEnumerable<T> s, Func<T, bool> f, out T r) { Need(s, "source"); var q = s as Indexed<T>; if (q != null && f == null) { bool any = q.n() > 0; r = any ? q.at(0) : default(T); return any; } foreach (T x in s) if (f == null || f(x)) { r = x; return true; } r = default(T); return false; }
        static bool LastOf<T>(IEnumerable<T> s, Func<T, bool> f, out T r)
        {
            Need(s, "source"); r = default(T);
            var l = s as IList<T>;
            if (l != null) { for (int i = l.Count - 1; i >= 0; i--) { T x = l[i]; if (f == null || f(x)) { r = x; return true; } } return false; }
            var q = s as Indexed<T>; if (q != null && f == null) { int n = q.n(); if (n > 0) r = q.at(n - 1); return n > 0; }
            bool any = false; foreach (T x in s) if (f == null || f(x)) { r = x; any = true; } return any;
        }
        static bool OnlyOf<T>(IEnumerable<T> s, Func<T, bool> f, out T r) { Need(s, "source"); bool any = false; r = default(T); foreach (T x in s) if (f == null || f(x)) { if (any) throw f == null ? Many() : ManyMatch(); any = true; r = x; } return any; }
        static void P(object s, object p) { Need(s, "source"); Need(p, "predicate"); }
        public static T First<T>(this IEnumerable<T> source) { T r; if (!FirstOf(source, null, out r)) throw NoElements(); return r; }
        public static T First<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; if (!FirstOf(source, predicate, out r)) throw NoMatch(); return r; }
        public static T FirstOrDefault<T>(this IEnumerable<T> source) { T r; FirstOf(source, null, out r); return r; }
        public static T FirstOrDefault<T>(this IEnumerable<T> source, T defaultValue) { T r; return FirstOf(source, null, out r) ? r : defaultValue; }
        public static T FirstOrDefault<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; FirstOf(source, predicate, out r); return r; }
        public static T FirstOrDefault<T>(this IEnumerable<T> source, Func<T, bool> predicate, T defaultValue) { P(source, predicate); T r; return FirstOf(source, predicate, out r) ? r : defaultValue; }
        public static T Last<T>(this IEnumerable<T> source) { T r; if (!LastOf(source, null, out r)) throw NoElements(); return r; }
        public static T Last<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; if (!LastOf(source, predicate, out r)) throw NoMatch(); return r; }
        public static T LastOrDefault<T>(this IEnumerable<T> source) { T r; LastOf(source, null, out r); return r; }
        public static T LastOrDefault<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; LastOf(source, predicate, out r); return r; }
        public static T Single<T>(this IEnumerable<T> source) { T r; if (!OnlyOf(source, null, out r)) throw NoElements(); return r; }
        public static T Single<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; if (!OnlyOf(source, predicate, out r)) throw NoMatch(); return r; }
        public static T SingleOrDefault<T>(this IEnumerable<T> source) { T r; OnlyOf(source, null, out r); return r; }
        public static T SingleOrDefault<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; OnlyOf(source, predicate, out r); return r; }
        static bool At<T>(IEnumerable<T> s, int i, out T r) { Need(s, "source"); r = default(T); if (i < 0) return false; var l = s as IList<T>; if (l != null) { if (i >= l.Count) return false; r = l[i]; return true; } var q = s as Indexed<T>; if (q != null) { if (i >= q.n()) return false; r = q.at(i); return true; } foreach (T x in s) if (i-- == 0) { r = x; return true; } return false; }
        public static T ElementAt<T>(this IEnumerable<T> source, int index) { T r; if (!At(source, index, out r)) { if (source is IList<T>) throw new ArgumentOutOfRangeException("index", "Index was out of range. Must be non-negative and less than the size of the collection."); throw new ArgumentOutOfRangeException("index"); } return r; }
        public static T ElementAtOrDefault<T>(this IEnumerable<T> source, int index) { T r; At(source, index, out r); return r; }
        public static bool Any<T>(this IEnumerable<T> source) { var q = source as Indexed<T>; if (q != null) return q.n() > 0; var o = source as Ordered<T>; if (o != null && o.source is ICollection<T>) return Any(o.source); T r; return FirstOf(source, null, out r); }
        public static bool Any<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); T r; return FirstOf(source, predicate, out r); }
        public static bool All<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); foreach (T x in source) if (!predicate(x)) return false; return true; }
        public static int Count<T>(this IEnumerable<T> source) { Need(source, "source"); var c = source as ICollection<T>; if (c != null) return c.Count; var o = source as Ordered<T>; if (o != null) return Count(o.source); int n = 0; foreach (T x in source) checked { n++; } return n; }
        public static int Count<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); int n = 0; foreach (T x in source) if (predicate(x)) checked { n++; } return n; }
        public static long LongCount<T>(this IEnumerable<T> source) { Need(source, "source"); long n = 0; foreach (T x in source) n++; return n; }
        public static long LongCount<T>(this IEnumerable<T> source, Func<T, bool> predicate) { P(source, predicate); long n = 0; foreach (T x in source) if (predicate(x)) n++; return n; }
        public static bool Contains<T>(this IEnumerable<T> source, T value) { Need(source, "source"); var c = source as HashSet<T>; if (c != null) return c.Contains(value); return Contains(source, value, null); }
        public static bool Contains<T>(this IEnumerable<T> source, T value, IEqualityComparer<T> comparer) { Need(source, "source"); foreach (T x in source) if (Kernel.Same(comparer, x, value)) return true; return false; }
        public static bool SequenceEqual<T>(this IEnumerable<T> first, IEnumerable<T> second) { return SequenceEqual(first, second, null); }
        public static bool SequenceEqual<T>(this IEnumerable<T> first, IEnumerable<T> second, IEqualityComparer<T> comparer) { Two(first, second); var p = first as ICollection<T>; var q = second as ICollection<T>; if (p != null && q != null && p.Count != q.Count) return false; using (var a = first.GetEnumerator()) using (var b = second.GetEnumerator()) { while (a.MoveNext()) if (!b.MoveNext() || !Kernel.Same(comparer, a.Current, b.Current)) return false; return !b.MoveNext(); } }
        public static T Aggregate<T>(this IEnumerable<T> source, Func<T, T, T> func) { Need(source, "source"); Need(func, "func"); using (var e = source.GetEnumerator()) { if (!e.MoveNext()) throw NoElements(); T r = e.Current; while (e.MoveNext()) r = func(r, e.Current); return r; } }
        public static A Aggregate<T, A>(this IEnumerable<T> source, A seed, Func<A, T, A> func) { Need(source, "source"); Need(func, "func"); foreach (T x in source) seed = func(seed, x); return seed; }
        public static R Aggregate<T, A, R>(this IEnumerable<T> source, A seed, Func<A, T, A> func, Func<A, R> resultSelector) { Need(source, "source"); Need(func, "func"); Need(resultSelector, "resultSelector"); return resultSelector(Aggregate(source, seed, func)); }

        static T Best<T>(IEnumerable<T> s, int way, IComparer<T> c)
        {
            Need(s, "source"); if (c == null) c = Comparer<T>.Default; bool any = false; T r = default(T);
            foreach (T x in s) if (x != null && (!any || c.Compare(x, r) * way > 0)) { r = x; any = true; }
            if (!any && default(T) != null) throw NoElements(); return r;
        }
        // .NET 11 has another text for an array or a list of whole numbers and the like (measured: csharp54.cs)
        static T Whole<T>(IEnumerable<T> s, int way) { if (Environment.Version.Major >= 11 && (s is T[] || s is List<T>) && !(default(T) is double) && !(default(T) is float) && !(default(T) is decimal) && default(T) != null && s.Count() == 0) throw new InvalidOperationException("Sequence contains no elements."); return Best(s, way, null); }
        public static T Min<T>(this IEnumerable<T> source) { return Whole(source, -1); }
        public static T Min<T>(this IEnumerable<T> source, IComparer<T> comparer) { return Best(source, -1, comparer); }
        public static T Max<T>(this IEnumerable<T> source) { return Whole(source, 1); }
        public static T Max<T>(this IEnumerable<T> source, IComparer<T> comparer) { return Best(source, 1, comparer); }
        public static R Min<T, R>(this IEnumerable<T> source, Func<T, R> selector) { return Best(Select(source, selector), -1, null); }
        public static R Max<T, R>(this IEnumerable<T> source, Func<T, R> selector) { return Best(Select(source, selector), 1, null); }
        static T BestBy<T, K>(IEnumerable<T> s, Func<T, K> f, int way) { Keyed(s, f); var c = Comparer<K>.Default; bool any = false, none = true; T r = default(T); K k = default(K); foreach (T x in s) { K now = f(x); if (none) { none = false; r = x; } if (now != null && (!any || c.Compare(now, k) * way > 0)) { r = x; k = now; any = true; } } if (none && default(T) != null) throw NoElements(); return r; }
        public static T MinBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return BestBy(source, keySelector, -1); }
        public static T MaxBy<T, K>(this IEnumerable<T> source, Func<T, K> keySelector) { return BestBy(source, keySelector, 1); }
        public static int Sum(this IEnumerable<int> source) { Need(source, "source"); int s = 0; foreach (int x in source) checked { s += x; } return s; }
        public static int Sum<T>(this IEnumerable<T> source, Func<T, int> selector) { Need(source, "source"); Need(selector, "selector"); int s = 0; foreach (T x in source) checked { s += selector(x); } return s; }
        public static double Average(this IEnumerable<int> source) { Need(source, "source"); long s = 0; long n = 0; foreach (int x in source) { checked { s += x; } n++; } if (n == 0) throw NoElements(); return (double)s / n; }
        public static double Average<T>(this IEnumerable<T> source, Func<T, int> selector) { Need(source, "source"); Need(selector, "selector"); long s = 0; long n = 0; foreach (T x in source) { checked { s += selector(x); } n++; } if (n == 0) throw NoElements(); return (double)s / n; }
        public static int Min(this IEnumerable<int> source) { return Min<int>(source); }
        public static int Min<T>(this IEnumerable<T> source, Func<T, int> selector) { return Min<T, int>(source, selector); }
        public static int Max(this IEnumerable<int> source) { return Max<int>(source); }
        public static int Max<T>(this IEnumerable<T> source, Func<T, int> selector) { return Max<T, int>(source, selector); }
        public static long Sum(this IEnumerable<long> source) { Need(source, "source"); long s = 0; foreach (long x in source) checked { s += x; } return s; }
        public static long Sum<T>(this IEnumerable<T> source, Func<T, long> selector) { Need(source, "source"); Need(selector, "selector"); long s = 0; foreach (T x in source) checked { s += selector(x); } return s; }
        public static double Average(this IEnumerable<long> source) { Need(source, "source"); long s = 0; long n = 0; foreach (long x in source) { checked { s += x; } n++; } if (n == 0) throw NoElements(); return (double)s / n; }
        public static double Average<T>(this IEnumerable<T> source, Func<T, long> selector) { Need(source, "source"); Need(selector, "selector"); long s = 0; long n = 0; foreach (T x in source) { checked { s += selector(x); } n++; } if (n == 0) throw NoElements(); return (double)s / n; }
        public static long Min(this IEnumerable<long> source) { return Min<long>(source); }
        public static long Min<T>(this IEnumerable<T> source, Func<T, long> selector) { return Min<T, long>(source, selector); }
        public static long Max(this IEnumerable<long> source) { return Max<long>(source); }
        public static long Max<T>(this IEnumerable<T> source, Func<T, long> selector) { return Max<T, long>(source, selector); }
        public static double Sum(this IEnumerable<double> source) { Need(source, "source"); double s = 0; foreach (double x in source) s += x; return s; }
        public static double Sum<T>(this IEnumerable<T> source, Func<T, double> selector) { Need(source, "source"); Need(selector, "selector"); double s = 0; foreach (T x in source) s += selector(x); return s; }
        public static double Average(this IEnumerable<double> source) { Need(source, "source"); double s = 0; long n = 0; foreach (double x in source) { s += x; n++; } if (n == 0) throw NoElements(); return s / n; }
        public static double Average<T>(this IEnumerable<T> source, Func<T, double> selector) { Need(source, "source"); Need(selector, "selector"); double s = 0; long n = 0; foreach (T x in source) { s += selector(x); n++; } if (n == 0) throw NoElements(); return s / n; }
        public static double Min(this IEnumerable<double> source) { return Min<double>(source); }
        public static double Min<T>(this IEnumerable<T> source, Func<T, double> selector) { return Min<T, double>(source, selector); }
        public static double Max(this IEnumerable<double> source) { return Max<double>(source); }
        public static double Max<T>(this IEnumerable<T> source, Func<T, double> selector) { return Max<T, double>(source, selector); }
        public static float Sum(this IEnumerable<float> source) { Need(source, "source"); double s = 0; foreach (float x in source) s += x; return (float)s; }
        public static float Sum<T>(this IEnumerable<T> source, Func<T, float> selector) { Need(source, "source"); Need(selector, "selector"); double s = 0; foreach (T x in source) s += selector(x); return (float)s; }
        public static float Average(this IEnumerable<float> source) { Need(source, "source"); double s = 0; long n = 0; foreach (float x in source) { s += x; n++; } if (n == 0) throw NoElements(); return (float)(s / n); }
        public static float Average<T>(this IEnumerable<T> source, Func<T, float> selector) { Need(source, "source"); Need(selector, "selector"); double s = 0; long n = 0; foreach (T x in source) { s += selector(x); n++; } if (n == 0) throw NoElements(); return (float)(s / n); }
        public static float Min(this IEnumerable<float> source) { return Min<float>(source); }
        public static float Min<T>(this IEnumerable<T> source, Func<T, float> selector) { return Min<T, float>(source, selector); }
        public static float Max(this IEnumerable<float> source) { return Max<float>(source); }
        public static float Max<T>(this IEnumerable<T> source, Func<T, float> selector) { return Max<T, float>(source, selector); }
        public static decimal Sum(this IEnumerable<decimal> source) { Need(source, "source"); decimal s = 0; foreach (decimal x in source) s += x; return s; }
        public static decimal Sum<T>(this IEnumerable<T> source, Func<T, decimal> selector) { Need(source, "source"); Need(selector, "selector"); decimal s = 0; foreach (T x in source) s += selector(x); return s; }
        public static decimal Average(this IEnumerable<decimal> source) { Need(source, "source"); decimal s = 0; long n = 0; foreach (decimal x in source) { s += x; n++; } if (n == 0) throw NoElements(); return s / n; }
        public static decimal Average<T>(this IEnumerable<T> source, Func<T, decimal> selector) { Need(source, "source"); Need(selector, "selector"); decimal s = 0; long n = 0; foreach (T x in source) { s += selector(x); n++; } if (n == 0) throw NoElements(); return s / n; }
        public static decimal Min(this IEnumerable<decimal> source) { return Min<decimal>(source); }
        public static decimal Min<T>(this IEnumerable<T> source, Func<T, decimal> selector) { return Min<T, decimal>(source, selector); }
        public static decimal Max(this IEnumerable<decimal> source) { return Max<decimal>(source); }
        public static decimal Max<T>(this IEnumerable<T> source, Func<T, decimal> selector) { return Max<T, decimal>(source, selector); }
        // on Nullable (dev25)
        public static int? Sum(this IEnumerable<int?> source) { Need(source, "source"); int s = 0; foreach (int? x in source) checked { s += x.GetValueOrDefault(); } return s; }
        public static int? Sum<T>(this IEnumerable<T> source, Func<T, int?> selector) { return Sum(Select(source, selector)); }
        public static double? Average(this IEnumerable<int?> source) { Need(source, "source"); long s = 0; long n = 0; foreach (int? x in source) if (x.HasValue) { checked { s += x.GetValueOrDefault(); } n++; } if (n == 0) return null; return (double)s / n; }
        public static double? Average<T>(this IEnumerable<T> source, Func<T, int?> selector) { return Average(Select(source, selector)); }
        public static int? Min(this IEnumerable<int?> source) { return Best(source, -1, null); } public static int? Max(this IEnumerable<int?> source) { return Best(source, 1, null); }
        public static int? Min<T>(this IEnumerable<T> source, Func<T, int?> selector) { return Best(Select(source, selector), -1, null); } public static int? Max<T>(this IEnumerable<T> source, Func<T, int?> selector) { return Best(Select(source, selector), 1, null); }
        public static long? Sum(this IEnumerable<long?> source) { Need(source, "source"); long s = 0; foreach (long? x in source) checked { s += x.GetValueOrDefault(); } return s; }
        public static long? Sum<T>(this IEnumerable<T> source, Func<T, long?> selector) { return Sum(Select(source, selector)); }
        public static double? Average(this IEnumerable<long?> source) { Need(source, "source"); long s = 0; long n = 0; foreach (long? x in source) if (x.HasValue) { checked { s += x.GetValueOrDefault(); } n++; } if (n == 0) return null; return (double)s / n; }
        public static double? Average<T>(this IEnumerable<T> source, Func<T, long?> selector) { return Average(Select(source, selector)); }
        public static long? Min(this IEnumerable<long?> source) { return Best(source, -1, null); } public static long? Max(this IEnumerable<long?> source) { return Best(source, 1, null); }
        public static long? Min<T>(this IEnumerable<T> source, Func<T, long?> selector) { return Best(Select(source, selector), -1, null); } public static long? Max<T>(this IEnumerable<T> source, Func<T, long?> selector) { return Best(Select(source, selector), 1, null); }
        public static double? Sum(this IEnumerable<double?> source) { Need(source, "source"); double s = 0; foreach (double? x in source) s += x.GetValueOrDefault(); return s; }
        public static double? Sum<T>(this IEnumerable<T> source, Func<T, double?> selector) { return Sum(Select(source, selector)); }
        public static double? Average(this IEnumerable<double?> source) { Need(source, "source"); double s = 0; long n = 0; foreach (double? x in source) if (x.HasValue) { s += x.GetValueOrDefault(); n++; } if (n == 0) return null; return s / n; }
        public static double? Average<T>(this IEnumerable<T> source, Func<T, double?> selector) { return Average(Select(source, selector)); }
        public static double? Min(this IEnumerable<double?> source) { return Best(source, -1, null); } public static double? Max(this IEnumerable<double?> source) { return Best(source, 1, null); }
        public static double? Min<T>(this IEnumerable<T> source, Func<T, double?> selector) { return Best(Select(source, selector), -1, null); } public static double? Max<T>(this IEnumerable<T> source, Func<T, double?> selector) { return Best(Select(source, selector), 1, null); }
        public static float? Sum(this IEnumerable<float?> source) { Need(source, "source"); double s = 0; foreach (float? x in source) s += x.GetValueOrDefault(); return (float)s; }
        public static float? Sum<T>(this IEnumerable<T> source, Func<T, float?> selector) { return Sum(Select(source, selector)); }
        public static float? Average(this IEnumerable<float?> source) { Need(source, "source"); double s = 0; long n = 0; foreach (float? x in source) if (x.HasValue) { s += x.GetValueOrDefault(); n++; } if (n == 0) return null; return (float)(s / n); }
        public static float? Average<T>(this IEnumerable<T> source, Func<T, float?> selector) { return Average(Select(source, selector)); }
        public static float? Min(this IEnumerable<float?> source) { return Best(source, -1, null); } public static float? Max(this IEnumerable<float?> source) { return Best(source, 1, null); }
        public static float? Min<T>(this IEnumerable<T> source, Func<T, float?> selector) { return Best(Select(source, selector), -1, null); } public static float? Max<T>(this IEnumerable<T> source, Func<T, float?> selector) { return Best(Select(source, selector), 1, null); }
        public static decimal? Sum(this IEnumerable<decimal?> source) { Need(source, "source"); decimal s = 0; foreach (decimal? x in source) s += x.GetValueOrDefault(); return s; }
        public static decimal? Sum<T>(this IEnumerable<T> source, Func<T, decimal?> selector) { return Sum(Select(source, selector)); }
        public static decimal? Average(this IEnumerable<decimal?> source) { Need(source, "source"); decimal s = 0; long n = 0; foreach (decimal? x in source) if (x.HasValue) { s += x.GetValueOrDefault(); n++; } if (n == 0) return null; return s / n; }
        public static decimal? Average<T>(this IEnumerable<T> source, Func<T, decimal?> selector) { return Average(Select(source, selector)); }
        public static decimal? Min(this IEnumerable<decimal?> source) { return Best(source, -1, null); } public static decimal? Max(this IEnumerable<decimal?> source) { return Best(source, 1, null); }
        public static decimal? Min<T>(this IEnumerable<T> source, Func<T, decimal?> selector) { return Best(Select(source, selector), -1, null); } public static decimal? Max<T>(this IEnumerable<T> source, Func<T, decimal?> selector) { return Best(Select(source, selector), 1, null); }
    }
}
