// Kernel.cs - what the classes of this assembly ask of the chip, and what stands in for members of List<T>, Array and String.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
namespace Alchemy
{
    public static class Kernel
    {
        // Has the object a GetHashCode that is code of the program (or of this assembly)?
        [MethodImpl(MethodImplOptions.InternalCall)] static extern bool Own<T>(T v);
        // A number for all others: equal things have equal numbers.  It is never shown to the program.
        [MethodImpl(MethodImplOptions.InternalCall)] static extern int Number<T>(T v);
        // Has the object a ToString that is code of the program?
        [MethodImpl(MethodImplOptions.InternalCall)] static extern bool Speaks<T>(T v);
        // String.Format and String.Concat as the chip has them, for values without such a ToString
        [MethodImpl(MethodImplOptions.InternalCall)] static extern string Format0<T>(IFormatProvider provider, string format, T[] args);
        // Is the object one of the program with a ToString(string, IFormatProvider), IFormattable?
        [MethodImpl(MethodImplOptions.InternalCall)] static extern bool Formats<T>(T v);
        [MethodImpl(MethodImplOptions.InternalCall)] static extern string Concat0<T>(T[] args);
        // The texts of DateTimeOffset, as the chip has them for DateTime (dev27)
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string DateText(long ticks, int minutes, string format, IFormatProvider provider);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern bool DateRead(string input, object format, bool exact, int styles, bool quiet, out long ticks, out int minutes, IFormatProvider provider);
        // Threads (dev28, src/CilThreads.cls).  Block: this thread waits until somebody wakes the key (true) or so many ticks are over
        // (false; less than 0: no end).  Ask: the program looks whether something has happened; who looks often lets the others go on.
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern bool Block(object key, long ticks);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Wake(object key, bool all);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Spawn(System.Threading.Thread thread);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Foreground(int number, bool yes);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Here();
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern long Clock();
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Ask();
        // The program asks for something that this chip does not have: it stops, and says so
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Refuse(string what, string why);
        // The system the host says: Windows or Linux.  The folder the program runs in, as the host says it (dev32); without one: refused
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern bool Windows();
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string Folder();
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Print(string text, bool error);
        // The Message of an exception whose actual value is an object with a ToString of its own (dev34)
        [MethodImpl(MethodImplOptions.InternalCall)] static extern int Say(Exception e, string message);
        // the text of the class of an exception, when null is given: .NET 8 has none (csharp132.cs)
        public static string Unsaid(string message, string text) { return message ?? (Big("runtime", "", "", "") == "8" ? null : text); }
        public static void Tell(Exception e, object actual) { Say(e, e.Message + Environment.NewLine + "Actual value was " + actual.ToString() + "."); }
        // Regular expressions (dev36, src/CilRegex.cls)
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string RegexMake(string pattern, int options);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int[] RegexRun(string pattern, int options, string text, int from, int previous, int limit);
        // Whole numbers of any length (dev34, src/CilBig.cls): what to do with a, b and c, all as digits; and one in a format
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string Big(string what, string a, string b, string c);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string BigText(string digits, string format, IFormatProvider provider, int bytes);      // bytes: of an Int128; 0: a BigInteger
        // The chars of a text as an array, the same one each time (dev31); a pointer to item i of a list; a list of count items
        // System.Text.Json (dev37): src/CilJson.cls and src/CilShape.cls
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int[] JsonRead(string text, int flags, int deepest);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string JsonFault(string text, int flags, int deepest);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int[] JsonPlace(string text, int at);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string JsonText(string text, int from, int to, bool plain);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string JsonHalf(string text, int from, int to);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string JsonQuote(string text, int mode);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string JsonName(string text, string policy);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int[] JsonDate(string text);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern string JsonKey(Type type);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern object[] JsonShape(Type type);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern object[] JsonMembers(Type type);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern object[] JsonMaker(Type type);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern object JsonHelper(string template, Type a, Type b);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern bool JsonMark(Exception e, bool set);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern Type JsonBase(Type type);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern bool JsonIs(object value, Type type);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern D JsonBind<D>(object target, string owner, int method);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern P JsonField<P>(object target, string owner, int field);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int JsonPut<P>(object target, string owner, int field, P value);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern object JsonNew(Type type, int method, object[] values);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern char[] Chars(string text);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern ref T Item<T>(List<T> list, int i);
        [MethodImpl(MethodImplOptions.InternalCall)] internal static extern int Resize<T>(List<T> list, int count);
        static object[] Said(object[] a) { object[] b = a; for (int i = 0; i < a.Length; i++) if (Speaks(a[i])) { if (b == a) { b = new object[a.Length]; Array.Copy(a, b, a.Length); } b[i] = a[i].ToString(); } return b; }
        public static string Format(string format, object[] args) { return Format(null, format, args); }
        public static string Format(IFormatProvider provider, string format, object[] args) { return args == null || format == null ? Format0(provider, format, args) : Holes(provider, format, args); }
        // A hole whose value has a ToString of its own with a format: the text takes its place, and the hole keeps its width (dev26)
        static string Holes(IFormatProvider provider, string format, object[] args)
        {
            bool any = false; for (int i = 0; i < args.Length; i++) if (Formats(args[i])) any = true;
            if (!any) return Format0(provider, format, Said(args));
            object[] calm = new object[args.Length]; for (int i = 0; i < args.Length; i++) calm[i] = Formats(args[i]) ? "" : args[i];
            calm = Said(calm); Format0(provider, format, calm);      // what is wrong with the format is said first
            var all = new List<object>(); for (int i = 0; i < calm.Length; i++) all.Add(calm[i]);
            var s = new System.Text.StringBuilder(); int p = 0, n = format.Length;
            while (p < n)
            {
                char c = format[p];
                if (c != '{' || format[p + 1] == '{') { s.Append(c); p++; if (c == '{' || c == '}') { s.Append(c); p++; } continue; }
                int q = p + 1, k = 0; while (format[q] >= '0' && format[q] <= '9') k = 10 * k + format[q++] - '0';
                int r = q; while (format[r] != ':' && format[r] != '}') r++;
                int e = r; while (format[e] != '}') e++;
                if (Formats(args[k])) { s.Append('{').Append(all.Count).Append(format.Substring(q, r - q)).Append('}'); all.Add(((IFormattable)args[k]).ToString(e - r > 1 ? format.Substring(r + 1, e - r - 1) : null, provider)); }
                else s.Append(format.Substring(p, e + 1 - p));
                p = e + 1;
            }
            return Format0(provider, s.ToString(), all.ToArray());
        }
        public static string Concat(object[] args) { return Concat0(args == null ? args : Said(args)); }
        public static int HashOf<T>(T v) { if (v == null) return 0; return Own(v) ? v.GetHashCode() : Number(v); }
        public static int HashOf<T>(IEqualityComparer<T> c, T v) { return c == null ? HashOf(v) : v == null ? 0 : c.GetHashCode(v); }
        public static bool Same<T>(IEqualityComparer<T> c, T a, T b) { return c == null ? EqualityComparer<T>.Default.Equals(a, b) : c.Equals(a, b); }
        public static IEqualityComparer<T> Plain<T>(IEqualityComparer<T> c) { return object.ReferenceEquals(c, EqualityComparer<T>.Default) ? null : c; }
        // new T() for Lazy<T>: what the constructor throws is inside a TargetInvocationException, as Activator has it (dev26)
        public static T Fresh<T>() { try { return Activator.CreateInstance<T>(); } catch (MissingMethodException) { throw new MissingMemberException("The lazily-initialized type does not have a public, parameterless constructor."); } }
        public static string Text<T>(T v) { return v == null ? "" : v.ToString(); }
        public static void Need(object o, string name) { if (o == null) throw new ArgumentNullException(name); }
        public static Exception Changed() { return new InvalidOperationException("Collection was modified; enumeration operation may not execute."); }
        public static Exception Negative(string name, int value) { return new ArgumentOutOfRangeException(name, value, name + " ('" + value + "') must be a non-negative value."); }
        // CopyTo: the checks of the collections, whose texts differ (measured: csharp65.cs)
        public static void Room(Array array, int index, int count, string name) { Need(array, "array"); if (index < 0) throw Negative(name, index); if (array.Length - index < count) throw new ArgumentException("Destination array is not long enough to copy all the items in the collection. Check array index and length."); }
        public static void RoomOfKeys(Array array, int index, int count) { Need(array, "array"); if (index < 0 || index > array.Length) throw new ArgumentOutOfRangeException("index", "Non-negative number required."); Room(array, index, count, "index"); }
        public static void RoomOfLine(Array array, int index, int count, bool tell)
        {
            Need(array, "array"); const string text = "Index was out of range. Must be non-negative and less than or equal to the size of the collection.";
            if (index < 0 || index > array.Length) { if (tell) throw new ArgumentOutOfRangeException("arrayIndex", index, text); throw new ArgumentOutOfRangeException("arrayIndex", text); }
            if (array.Length - index < count) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
        }
        public static Exception Moved() { return new InvalidOperationException("Collection was modified after the enumerator was instantiated."); }
        public static Exception NotNow() { return new InvalidOperationException("Enumeration has either not started or has already finished."); }
    }
    // The order in which .NET compares and moves the elements decides where equal ones end, so it is done here in the same order:
    // insertion for up to 16, else a partition around the middle of three, and a heap when the partitions go too deep.
    public static class Sorter
    {
        public static void Sort<T>(T[] k, int from, int count, Comparison<T> c)
        {
            if (count < 2) return;
            try { int log = 0; for (int n = count; n > 1; n >>= 1) log++; Intro(k, from, count, 2 * (log + 1), c); }
            catch (Exception e) { throw new InvalidOperationException("Failed to compare two elements in the array.", e); }
        }
        static void Order<T>(T[] k, Comparison<T> c, int i, int j) { if (c(k[i], k[j]) > 0) { T t = k[i]; k[i] = k[j]; k[j] = t; } }
        static void Intro<T>(T[] k, int o, int n, int limit, Comparison<T> c)
        {
            while (n > 1)
            {
                if (n <= 16)
                {
                    if (n == 2) { Order(k, c, o, o + 1); return; }
                    if (n == 3) { Order(k, c, o, o + 1); Order(k, c, o, o + 2); Order(k, c, o + 1, o + 2); return; }
                    for (int i = 0; i < n - 1; i++) { T t = k[o + i + 1]; int j = i; while (j >= 0 && c(t, k[o + j]) < 0) { k[o + j + 1] = k[o + j]; j--; } k[o + j + 1] = t; }
                    return;
                }
                if (limit == 0) { Heap(k, o, n, c); return; }
                limit--;
                int p = Part(k, o, n, c);
                Intro(k, o + p + 1, n - (p + 1), limit, c);
                n = p;
            }
        }
        static void Swap<T>(T[] k, int i, int j) { T t = k[i]; k[i] = k[j]; k[j] = t; }
        static int Part<T>(T[] k, int o, int n, Comparison<T> c)
        {
            int hi = n - 1, mid = hi >> 1;
            Order(k, c, o, o + mid); Order(k, c, o, o + hi); Order(k, c, o + mid, o + hi);
            T pivot = k[o + mid]; Swap(k, o + mid, o + hi - 1);
            int l = 0, r = hi - 1;
            while (l < r)
            {
                while (c(k[o + ++l], pivot) < 0) ;
                while (c(pivot, k[o + --r]) < 0) ;
                if (l >= r) break;
                Swap(k, o + l, o + r);
            }
            if (l != hi - 1) Swap(k, o + l, o + hi - 1);
            return l;
        }
        static void Heap<T>(T[] k, int o, int n, Comparison<T> c)
        {
            for (int i = n >> 1; i >= 1; i--) Down(k, o, i, n, c);
            for (int i = n; i > 1; i--) { Swap(k, o, o + i - 1); Down(k, o, 1, i - 1, c); }
        }
        static void Down<T>(T[] k, int o, int i, int n, Comparison<T> c)
        {
            T d = k[o + i - 1];
            while (i <= n >> 1)
            {
                int child = 2 * i;
                if (child < n && c(k[o + child - 1], k[o + child]) < 0) child++;
                if (!(c(d, k[o + child - 1]) < 0)) break;
                k[o + i - 1] = k[o + child - 1]; i = child;
            }
            k[o + i - 1] = d;
        }
        public static Comparison<T> By<T>(IComparer<T> c) { if (c == null) return (x, y) => Comparer<T>.Default.Compare(x, y); return (x, y) => c.Compare(x, y); }
    }
    // Members of List<T> that call the program back.  The first argument is the list; the name and the other arguments are those of .NET.
    public static class ListMore
    {
        static void Me(object me) { if (me == null) throw new NullReferenceException(); }
        static void Match(object m) { Kernel.Need(m, "match"); }
        static Exception Range(string name, string text) { return new ArgumentOutOfRangeException(name, text); }
        public static List<T> New<T>(IEnumerable<T> collection) { Kernel.Need(collection, "collection"); var l = new List<T>(); foreach (T x in collection) l.Add(x); return l; }
        public static void AddRange<T>(List<T> me, IEnumerable<T> collection) { Me(me); Kernel.Need(collection, "collection"); if (object.ReferenceEquals(me, collection)) collection = me.ToArray(); foreach (T x in collection) me.Add(x); }
        public static void InsertRange<T>(List<T> me, int index, IEnumerable<T> collection) { Me(me); Kernel.Need(collection, "collection"); if (index < 0 || index > me.Count) throw Range("index", "Index was out of range. Must be non-negative and less than or equal to the size of the collection."); if (object.ReferenceEquals(me, collection)) collection = me.ToArray(); foreach (T x in collection) me.Insert(index++, x); }
        public static void ForEach<T>(List<T> me, Action<T> action) { Me(me); Kernel.Need(action, "action"); foreach (T x in me) action(x); }
        public static T Find<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); for (int i = 0; i < me.Count; i++) if (match(me[i])) return me[i]; return default(T); }
        public static T FindLast<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); for (int i = me.Count - 1; i >= 0; i--) if (match(me[i])) return me[i]; return default(T); }
        public static int FindIndex<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); int n = me.Count; for (int i = 0; i < n; i++) if (match(me[i])) return i; return -1; }
        public static int FindLastIndex<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); for (int i = me.Count - 1; i >= 0; i--) if (match(me[i])) return i; return -1; }
        public static List<T> FindAll<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); var r = new List<T>(); for (int i = 0; i < me.Count; i++) if (match(me[i])) r.Add(me[i]); return r; }
        public static bool Exists<T>(List<T> me, Predicate<T> match) { return FindIndex(me, match) != -1; }
        public static bool TrueForAll<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); for (int i = 0; i < me.Count; i++) if (!match(me[i])) return false; return true; }
        public static int RemoveAll<T>(List<T> me, Predicate<T> match) { Me(me); Match(match); int n = me.Count, kept = 0; var a = new T[n]; for (int i = 0; i < n; i++) { T x = me[i]; if (!match(x)) a[kept++] = x; } if (kept == n) return 0; me.Clear(); for (int i = 0; i < kept; i++) me.Add(a[i]); return n - kept; }
        static void Span(int index, int count, int size) { if (index < 0) throw Range("index", "Non-negative number required."); if (count < 0) throw Range("count", "Non-negative number required."); if (size - index < count) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection."); }
        public static System.Collections.ObjectModel.ReadOnlyCollection<T> AsReadOnly<T>(List<T> l) { return new System.Collections.ObjectModel.ReadOnlyCollection<T>(l); }      // dev28
        public static List<T> GetRange<T>(List<T> me, int index, int count) { Me(me); Span(index, count, me.Count); var r = new List<T>(); for (int i = 0; i < count; i++) r.Add(me[index + i]); return r; }
        public static void RemoveRange<T>(List<T> me, int index, int count) { Me(me); Span(index, count, me.Count); for (int i = 0; i < count; i++) me.RemoveAt(index); }
        public static List<U> ConvertAll<T, U>(List<T> me, Converter<T, U> converter) { Me(me); Kernel.Need(converter, "converter"); var r = new List<U>(); for (int i = 0; i < me.Count; i++) r.Add(converter(me[i])); return r; }
        static void Sorted<T>(List<T> me, int index, int count, Comparison<T> c) { var a = me.ToArray(); try { Sorter.Sort(a, index, count, c); } finally { for (int i = 0; i < a.Length; i++) me[i] = a[i]; } }
        public static void Sort<T>(List<T> me) { Me(me); Sorted(me, 0, me.Count, Sorter.By<T>(null)); }
        public static void Sort<T>(List<T> me, Comparison<T> comparison) { Me(me); Kernel.Need(comparison, "comparison"); if (me.Count > 1) Sorted(me, 0, me.Count, comparison); }
        public static void Sort<T>(List<T> me, IComparer<T> comparer) { Me(me); Sorted(me, 0, me.Count, Sorter.By(comparer)); }
        public static void Sort<T>(List<T> me, int index, int count, IComparer<T> comparer) { Me(me); Span(index, count, me.Count); Sorted(me, index, count, Sorter.By(comparer)); }
        public static int BinarySearch<T>(List<T> me, T item) { return BinarySearch(me, item, null); }
        public static int BinarySearch<T>(List<T> me, T item, IComparer<T> comparer) { Me(me); return ArrayMore.Search(me.ToArray(), item, Sorter.By(comparer)); }
        public static void CopyTo<T>(List<T> me, T[] array) { CopyTo(me, array, 0); }
        public static void CopyTo<T>(List<T> me, T[] array, int arrayIndex) { Me(me); Array.Copy(me.ToArray(), 0, array, arrayIndex, me.Count); }
        public static bool Contains<T>(List<T> me, T item) { return IndexOf(me, item) >= 0; }
        public static int IndexOf<T>(List<T> me, T item) { Me(me); for (int i = 0; i < me.Count; i++) if (EqualityComparer<T>.Default.Equals(me[i], item)) return i; return -1; }
        public static int LastIndexOf<T>(List<T> me, T item) { Me(me); for (int i = me.Count - 1; i >= 0; i--) if (EqualityComparer<T>.Default.Equals(me[i], item)) return i; return -1; }
        public static bool Remove<T>(List<T> me, T item) { int i = IndexOf(me, item); if (i < 0) return false; me.RemoveAt(i); return true; }
    }
    public static class ArrayMore
    {
        public static System.Collections.ObjectModel.ReadOnlyCollection<T> AsReadOnly<T>(T[] array) { Kernel.Need(array, "array"); return new System.Collections.ObjectModel.ReadOnlyCollection<T>(array); }      // dev28
        static void Me(object a) { Kernel.Need(a, "array"); }
        static void Match(object m) { Kernel.Need(m, "match"); }
        public static int Search<T>(T[] a, T item, Comparison<T> c)
        {
            int lo = 0, hi = a.Length - 1;
            try { while (lo <= hi) { int i = lo + ((hi - lo) >> 1); int r = c(a[i], item); if (r == 0) return i; if (r < 0) lo = i + 1; else hi = i - 1; } }
            catch (Exception e) { throw new InvalidOperationException("Failed to compare two elements in the array.", e); }
            return ~lo;
        }
        public static void Sort<T>(T[] array) { Me(array); Sorter.Sort(array, 0, array.Length, Sorter.By<T>(null)); }
        public static void Sort<T>(T[] array, Comparison<T> comparison) { Me(array); Kernel.Need(comparison, "comparison"); Sorter.Sort(array, 0, array.Length, comparison); }
        public static void Sort<T>(T[] array, IComparer<T> comparer) { Me(array); Sorter.Sort(array, 0, array.Length, Sorter.By(comparer)); }
        public static void Sort<T>(T[] array, int index, int length) { Sort(array, index, length, (IComparer<T>)null); }      // (dev31)
        public static void Sort<T>(T[] array, int index, int length, IComparer<T> comparer) { Kernel.Need(array, "array"); Range(array.Length, index, length); Sorter.Sort(array, index, length, Sorter.By(comparer)); }
        static void Range(int n, int index, int length)
        {
            if (index < 0) throw new ArgumentOutOfRangeException("index", "Non-negative number required.");
            if (length < 0) throw new ArgumentOutOfRangeException("length", "Non-negative number required.");
            if (n - index < length) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
        }
        // keys and what goes with them (dev31): the places are sorted by their keys
        public static void Sort<K, V>(K[] keys, V[] items) { Sort(keys, items, (IComparer<K>)null); }
        public static void Sort<K, V>(K[] keys, V[] items, IComparer<K> comparer) { Kernel.Need(keys, "keys"); Sort(keys, items, 0, keys.Length, comparer); }
        public static void Sort<K, V>(K[] keys, V[] items, int index, int length) { Sort(keys, items, index, length, (IComparer<K>)null); }
        public static void Sort<K, V>(K[] keys, V[] items, int index, int length, IComparer<K> comparer)
        {
            Kernel.Need(keys, "keys"); Range(keys.Length, index, length); if (items != null) Range(items.Length, index, length);
            if (length < 2) return;
            if (items == null) { Sort(keys, index, length, comparer); return; }
            var c = Sorter.By(comparer); var p = new int[length]; var k = new K[length]; var v = new V[length];
            for (int i = 0; i < length; i++) { p[i] = i; k[i] = keys[index + i]; v[i] = items[index + i]; }
            Sorter.Sort(p, 0, length, (x, y) => c(k[x], k[y]));
            for (int i = 0; i < length; i++) { keys[index + i] = k[p[i]]; items[index + i] = v[p[i]]; }
        }
        public static int BinarySearch<T>(T[] array, T value) { Me(array); return Search(array, value, Sorter.By<T>(null)); }
        public static int IndexOf<T>(T[] array, T value) { Me(array); for (int i = 0; i < array.Length; i++) if (EqualityComparer<T>.Default.Equals(array[i], value)) return i; return -1; }
        public static int LastIndexOf<T>(T[] array, T value) { Me(array); for (int i = array.Length - 1; i >= 0; i--) if (EqualityComparer<T>.Default.Equals(array[i], value)) return i; return -1; }
        public static T Find<T>(T[] array, Predicate<T> match) { Me(array); Match(match); for (int i = 0; i < array.Length; i++) if (match(array[i])) return array[i]; return default(T); }
        public static T FindLast<T>(T[] array, Predicate<T> match) { Me(array); Match(match); for (int i = array.Length - 1; i >= 0; i--) if (match(array[i])) return array[i]; return default(T); }
        public static int FindIndex<T>(T[] array, Predicate<T> match) { Me(array); Match(match); for (int i = 0; i < array.Length; i++) if (match(array[i])) return i; return -1; }
        public static T[] FindAll<T>(T[] array, Predicate<T> match) { Me(array); Match(match); var r = new List<T>(); for (int i = 0; i < array.Length; i++) if (match(array[i])) r.Add(array[i]); return r.ToArray(); }
        public static bool Exists<T>(T[] array, Predicate<T> match) { return FindIndex(array, match) != -1; }
        public static bool TrueForAll<T>(T[] array, Predicate<T> match) { Me(array); Match(match); for (int i = 0; i < array.Length; i++) if (!match(array[i])) return false; return true; }
        public static void ForEach<T>(T[] array, Action<T> action) { Me(array); Kernel.Need(action, "action"); for (int i = 0; i < array.Length; i++) action(array[i]); }
        public static U[] ConvertAll<T, U>(T[] array, Converter<T, U> converter) { Me(array); Kernel.Need(converter, "converter"); var r = new U[array.Length]; for (int i = 0; i < r.Length; i++) r[i] = converter(array[i]); return r; }
        public static void Fill<T>(T[] array, T value) { Me(array); for (int i = 0; i < array.Length; i++) array[i] = value; }
        public static void Resize<T>(ref T[] array, int newSize) { if (newSize < 0) throw new ArgumentOutOfRangeException("newSize", "Non-negative number required."); if (array == null) { array = new T[newSize]; return; } if (array.Length == newSize) return; var n = new T[newSize]; Array.Copy(array, n, array.Length < newSize ? array.Length : newSize); array = n; }
    }
    // Comparer<T>.Create
    class Told<T> : Comparer<T> { readonly Comparison<T> c; public Told(Comparison<T> comparison) { c = comparison; } public override int Compare(T x, T y) { return c(x, y); } }
    public static class ComparerMore { public static Comparer<T> Create<T>(Comparison<T> comparison) { Kernel.Need(comparison, "comparison"); return new Told<T>(comparison); } }
    public static class StringMore
    {
        public static string Join<T>(string separator, IEnumerable<T> values) { Kernel.Need(values, "values"); var s = new System.Text.StringBuilder(); bool first = true; foreach (T x in values) { if (!first) s.Append(separator); first = false; s.Append(Kernel.Text(x)); } return s.ToString(); }
        public static string Join<T>(char separator, IEnumerable<T> values) { return Join<T>(separator.ToString(), values); }
        public static string Join(string separator, params object[] values) { return Join<object>(separator, values); }
        public static string Join(char separator, params object[] values) { return Join<object>(separator.ToString(), values); }
        public static string Join(string separator, IEnumerable<string> values) { return Join<string>(separator, values); }
        public static string Format(IFormatProvider provider, string format, params object[] args) { return Kernel.Format(provider, format, args); }
        public static System.Text.StringBuilder AppendJoin<T>(System.Text.StringBuilder me, string separator, IEnumerable<T> values) { if (me == null) throw new NullReferenceException(); return me.Append(Join<T>(separator, values)); }
        public static System.Text.StringBuilder AppendJoin(System.Text.StringBuilder me, string separator, params object[] values) { return AppendJoin<object>(me, separator, values); }
        public static System.Text.StringBuilder AppendJoin(System.Text.StringBuilder me, string separator, params string[] values) { return AppendJoin<string>(me, separator, values); }
        public static System.Text.StringBuilder AppendJoin<T>(System.Text.StringBuilder me, char separator, IEnumerable<T> values) { return AppendJoin<T>(me, separator.ToString(), values); }
        public static System.Text.StringBuilder AppendJoin(System.Text.StringBuilder me, char separator, params object[] values) { return AppendJoin<object>(me, separator.ToString(), values); }
        public static System.Text.StringBuilder AppendJoin(System.Text.StringBuilder me, char separator, params string[] values) { return AppendJoin<string>(me, separator.ToString(), values); }
        public static System.Text.StringBuilder AppendFormat(System.Text.StringBuilder me, IFormatProvider provider, string format, object[] args) { return me.Append(Kernel.Format(provider, format, args)); }
        public static string Format(string format, params object[] args) { return Kernel.Format(format, args); }
        public static string Concat(params object[] args) { return Kernel.Concat(args); }
        public static string Concat<T>(IEnumerable<T> values) { return Join<T>("", values); }
        public static string Concat(IEnumerable<string> values) { return Join<string>("", values); }
    }
}
namespace System
{
    public abstract class StringComparer : IComparer<string>, IEqualityComparer<string>
    {
        static readonly StringComparer ordinal = new Plain(false), ignore = new Plain(true);
        public static StringComparer Ordinal { get { return ordinal; } }
        public static StringComparer OrdinalIgnoreCase { get { return ignore; } }
        public abstract int Compare(string x, string y); public abstract bool Equals(string x, string y); public abstract int GetHashCode(string obj);
        sealed class Plain : StringComparer
        {
            readonly bool fold; public Plain(bool f) { fold = f; }
            string F(string s) { return fold && s != null ? s.ToUpperInvariant() : s; }
            public override int Compare(string x, string y) { return fold ? string.Compare(x, y, StringComparison.OrdinalIgnoreCase) : string.CompareOrdinal(x, y); }
            public override bool Equals(string x, string y) { return fold ? string.Equals(x, y, StringComparison.OrdinalIgnoreCase) : x == y; }
            public override int GetHashCode(string obj) { Alchemy.Kernel.Need(obj, "obj"); return Alchemy.Kernel.HashOf(F(obj)); }
        }
    }
}
