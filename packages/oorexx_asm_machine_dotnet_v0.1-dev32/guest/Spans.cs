// Spans.cs - Span<T>, ReadOnlySpan<T>, Memory<T>, ReadOnlyMemory<T>, MemoryExtensions, Index, Range and ArraySegment<T> for the
// .NET chip (dev31).  A span is a part of an array (a, from o on, n long).  Where .NET has memory that is no array the chip
// gives an array with the same in it: for the chars of a text, constant data and stackalloc.  A span of a variable, of a struct
// with [InlineArray] or of what is in a List has no array: a is null, and r points to the first element.
// Measured on .NET 8, 9, 10 and 11, which agree (tests/assemblies/csharp103.cs to csharp105.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text;
using Alchemy;
namespace Alchemy
{
    static class Bounds
    {
        internal static Exception Out() { return new ArgumentOutOfRangeException(); }
        internal static Exception Start() { return new ArgumentOutOfRangeException("start"); }
        internal static Exception Short() { return new ArgumentException("Destination is too short.", "destination"); }
    }
}
namespace System
{
    public readonly ref struct Span<T>
    {
        internal readonly T[] a; internal readonly int o, n; internal readonly ref T r;
        internal Span(T[] a, int o, int n, int plain) { this.a = a; this.o = o; this.n = n; }
        internal Span(ref T r, int n) { this.r = ref r; this.n = n; }
        static void Same(T[] array) { if (default(T) == null && array.GetType() != typeof(T[])) throw new ArrayTypeMismatchException(); }
        public Span(ref T reference) { r = ref reference; n = 1; }
        public Span(T[] array) { if (array == null) return; Same(array); a = array; n = array.Length; }
        public Span(T[] array, int start, int length) { if (array == null) { if (start != 0 || length != 0) throw Bounds.Out(); return; } Same(array); if ((uint)start > (uint)array.Length || (uint)length > (uint)(array.Length - start)) throw Bounds.Out(); a = array; o = start; n = length; }
        public int Length { get { return n; } }
        public bool IsEmpty { get { return n == 0; } }
        public static Span<T> Empty { get { return default(Span<T>); } }
        public ref T this[int index] { get { if ((uint)index >= (uint)n) throw new IndexOutOfRangeException(); if (a != null) return ref a[o + index]; return ref Unsafe.Add(ref Unsafe.AsRef(in r), index); } }
        public Span<T> Slice(int start) { if ((uint)start > (uint)n) throw Bounds.Out(); return Part(start, n - start); }
        public Span<T> Slice(int start, int length) { if ((uint)start > (uint)n || (uint)length > (uint)(n - start)) throw Bounds.Out(); return Part(start, length); }
        Span<T> Part(int start, int length) { if (a != null || n == 0) return new Span<T>(a, o + start, length, 0); return new Span<T>(ref Unsafe.Add(ref Unsafe.AsRef(in r), start), length); }
        public bool TryCopyTo(Span<T> destination)
        {
            if (n > destination.n) return false;
            if (n == 0) return true;
            if (a != null && destination.a != null) { Array.Copy(a, o, destination.a, destination.o, n); return true; }
            var b = ToArray(); for (int i = 0; i < n; i++) destination[i] = b[i];
            return true;
        }
        public void CopyTo(Span<T> destination) { if (!TryCopyTo(destination)) throw Bounds.Short(); }
        public T[] ToArray() { if (n == 0) return Array.Empty<T>(); var b = new T[n]; if (a != null) Array.Copy(a, o, b, 0, n); else for (int i = 0; i < n; i++) b[i] = this[i]; return b; }
        public static bool operator ==(Span<T> left, Span<T> right) { if (left.n != right.n || left.a != right.a) return false; if (left.a != null) return left.o == right.o; return left.n == 0 || Unsafe.AreSame(ref Unsafe.AsRef(in left.r), ref Unsafe.AsRef(in right.r)); }
        public static bool operator !=(Span<T> left, Span<T> right) { return !(left == right); }
        public override bool Equals(object obj) { throw new NotSupportedException("Equals() on Span and ReadOnlySpan is not supported. Use operator== instead."); }
        public override int GetHashCode() { throw new NotSupportedException("GetHashCode() on Span and ReadOnlySpan is not supported."); }
        public static implicit operator Span<T>(T[] array) { return new Span<T>(array); }
        public static implicit operator Span<T>(ArraySegment<T> segment) { return new Span<T>(segment.Array, segment.Offset, segment.Count); }
        public override string ToString() { if (typeof(T) == typeof(char)) return n == 0 ? "" : new string((char[])(object)(a ?? ToArray()), a == null ? 0 : o, n); return "System.Span<" + typeof(T).Name + ">[" + n + "]"; }
        public Enumerator GetEnumerator() { return new Enumerator(this); }
        public ref struct Enumerator
        {
            readonly Span<T> s; int i;
            internal Enumerator(Span<T> s) { this.s = s; i = -1; }
            public bool MoveNext() { if (i + 1 >= s.n) return false; i++; return true; }
            public ref T Current { get { return ref s[i]; } }
        }
        public void Clear() { Fill(default(T)); }
        public void Fill(T value) { if (a != null) { int e = o + n; for (int i = o; i < e; i++) a[i] = value; } else for (int i = 0; i < n; i++) this[i] = value; }
        public static implicit operator ReadOnlySpan<T>(Span<T> span) { return new ReadOnlySpan<T>(span); }
    }
    public readonly ref struct ReadOnlySpan<T>
    {
        internal readonly T[] a; internal readonly int o, n; internal readonly ref readonly T r;
        internal ReadOnlySpan(T[] a, int o, int n, int plain) { this.a = a; this.o = o; this.n = n; }
        internal ReadOnlySpan(ref T r, int n) { this.r = ref r; this.n = n; }
        static void Same(T[] array) { }
        public ReadOnlySpan(ref readonly T reference) { r = ref reference; n = 1; }
        internal ReadOnlySpan(Span<T> s) { a = s.a; o = s.o; n = s.n; r = ref s.r; }
        public ReadOnlySpan(T[] array) { if (array == null) return; Same(array); a = array; n = array.Length; }
        public ReadOnlySpan(T[] array, int start, int length) { if (array == null) { if (start != 0 || length != 0) throw Bounds.Out(); return; } Same(array); if ((uint)start > (uint)array.Length || (uint)length > (uint)(array.Length - start)) throw Bounds.Out(); a = array; o = start; n = length; }
        public int Length { get { return n; } }
        public bool IsEmpty { get { return n == 0; } }
        public static ReadOnlySpan<T> Empty { get { return default(ReadOnlySpan<T>); } }
        public ref readonly T this[int index] { get { if ((uint)index >= (uint)n) throw new IndexOutOfRangeException(); if (a != null) return ref a[o + index]; return ref Unsafe.Add(ref Unsafe.AsRef(in r), index); } }
        public ReadOnlySpan<T> Slice(int start) { if ((uint)start > (uint)n) throw Bounds.Out(); return Part(start, n - start); }
        public ReadOnlySpan<T> Slice(int start, int length) { if ((uint)start > (uint)n || (uint)length > (uint)(n - start)) throw Bounds.Out(); return Part(start, length); }
        ReadOnlySpan<T> Part(int start, int length) { if (a != null || n == 0) return new ReadOnlySpan<T>(a, o + start, length, 0); return new ReadOnlySpan<T>(ref Unsafe.Add(ref Unsafe.AsRef(in r), start), length); }
        public bool TryCopyTo(Span<T> destination)
        {
            if (n > destination.n) return false;
            if (n == 0) return true;
            if (a != null && destination.a != null) { Array.Copy(a, o, destination.a, destination.o, n); return true; }
            var b = ToArray(); for (int i = 0; i < n; i++) destination[i] = b[i];
            return true;
        }
        public void CopyTo(Span<T> destination) { if (!TryCopyTo(destination)) throw Bounds.Short(); }
        public T[] ToArray() { if (n == 0) return Array.Empty<T>(); var b = new T[n]; if (a != null) Array.Copy(a, o, b, 0, n); else for (int i = 0; i < n; i++) b[i] = this[i]; return b; }
        public static bool operator ==(ReadOnlySpan<T> left, ReadOnlySpan<T> right) { if (left.n != right.n || left.a != right.a) return false; if (left.a != null) return left.o == right.o; return left.n == 0 || Unsafe.AreSame(ref Unsafe.AsRef(in left.r), ref Unsafe.AsRef(in right.r)); }
        public static bool operator !=(ReadOnlySpan<T> left, ReadOnlySpan<T> right) { return !(left == right); }
        public override bool Equals(object obj) { throw new NotSupportedException("Equals() on Span and ReadOnlySpan is not supported. Use operator== instead."); }
        public override int GetHashCode() { throw new NotSupportedException("GetHashCode() on Span and ReadOnlySpan is not supported."); }
        public static implicit operator ReadOnlySpan<T>(T[] array) { return new ReadOnlySpan<T>(array); }
        public static implicit operator ReadOnlySpan<T>(ArraySegment<T> segment) { return new ReadOnlySpan<T>(segment.Array, segment.Offset, segment.Count); }
        public override string ToString() { if (typeof(T) == typeof(char)) return n == 0 ? "" : new string((char[])(object)(a ?? ToArray()), a == null ? 0 : o, n); return "System.ReadOnlySpan<" + typeof(T).Name + ">[" + n + "]"; }
        public Enumerator GetEnumerator() { return new Enumerator(this); }
        public ref struct Enumerator
        {
            readonly ReadOnlySpan<T> s; int i;
            internal Enumerator(ReadOnlySpan<T> s) { this.s = s; i = -1; }
            public bool MoveNext() { if (i + 1 >= s.n) return false; i++; return true; }
            public ref readonly T Current { get { return ref s[i]; } }
        }
    }
    public readonly struct Memory<T> : IEquatable<Memory<T>>
    {
        internal readonly T[] a; internal readonly int o, n;
        internal Memory(T[] a, int o, int n, int plain) { this.a = a; this.o = o; this.n = n; }
        public Memory(T[] array) { if (array == null) { a = null; o = n = 0; return; } if (default(T) == null && array.GetType() != typeof(T[])) throw new ArrayTypeMismatchException(); a = array; o = 0; n = array.Length; }
        public Memory(T[] array, int start, int length) { if (array == null) { if (start != 0 || length != 0) throw Bounds.Out(); a = null; o = n = 0; return; } if (default(T) == null && array.GetType() != typeof(T[])) throw new ArrayTypeMismatchException(); if ((uint)start > (uint)array.Length || (uint)length > (uint)(array.Length - start)) throw Bounds.Out(); a = array; o = start; n = length; }
        public int Length { get { return n; } }
        public bool IsEmpty { get { return n == 0; } }
        public static Memory<T> Empty { get { return default(Memory<T>); } }
        public Span<T> Span { get { return new Span<T>(a, o, n, 0); } }
        public Memory<T> Slice(int start) { if ((uint)start > (uint)n) throw new ArgumentOutOfRangeException("start"); return new Memory<T>(a, o + start, n - start, 0); }
        public Memory<T> Slice(int start, int length) { if ((uint)start > (uint)n || (uint)length > (uint)(n - start)) throw Bounds.Out(); return new Memory<T>(a, o + start, length, 0); }
        public void CopyTo(Memory<T> destination) { Span.CopyTo(destination.Span); }
        public bool TryCopyTo(Memory<T> destination) { return Span.TryCopyTo(destination.Span); }
        public T[] ToArray() { return Span.ToArray(); }
        public bool Equals(Memory<T> other) { return a == other.a && o == other.o && n == other.n; }
        public override bool Equals(object obj) { if (obj is ReadOnlyMemory<T>) return ((ReadOnlyMemory<T>)obj).Equals((ReadOnlyMemory<T>)this); return obj is Memory<T> && Equals((Memory<T>)obj); }
        public static implicit operator ReadOnlyMemory<T>(Memory<T> memory) { return new ReadOnlyMemory<T>(memory.a, memory.o, memory.n, 0); }
        public override int GetHashCode() { return a == null ? 0 : RuntimeHelpers.GetHashCode(a) ^ (o * 31 + n); }
        public static implicit operator Memory<T>(T[] array) { return new Memory<T>(array); }
        public static implicit operator Memory<T>(ArraySegment<T> segment) { return new Memory<T>(segment.Array, segment.Offset, segment.Count); }
        public override string ToString() { return typeof(T) == typeof(char) ? Span.ToString() : "System.Memory<" + typeof(T).Name + ">[" + n + "]"; }
    }
    public readonly struct ReadOnlyMemory<T> : IEquatable<ReadOnlyMemory<T>>
    {
        internal readonly T[] a; internal readonly int o, n;
        internal ReadOnlyMemory(T[] a, int o, int n, int plain) { this.a = a; this.o = o; this.n = n; }
        public ReadOnlyMemory(T[] array) { if (array == null) { a = null; o = n = 0; return; } a = array; o = 0; n = array.Length; }
        public ReadOnlyMemory(T[] array, int start, int length) { if (array == null) { if (start != 0 || length != 0) throw Bounds.Out(); a = null; o = n = 0; return; } if ((uint)start > (uint)array.Length || (uint)length > (uint)(array.Length - start)) throw Bounds.Out(); a = array; o = start; n = length; }
        public int Length { get { return n; } }
        public bool IsEmpty { get { return n == 0; } }
        public static ReadOnlyMemory<T> Empty { get { return default(ReadOnlyMemory<T>); } }
        public ReadOnlySpan<T> Span { get { return new ReadOnlySpan<T>(a, o, n, 0); } }
        public ReadOnlyMemory<T> Slice(int start) { if ((uint)start > (uint)n) throw new ArgumentOutOfRangeException("start"); return new ReadOnlyMemory<T>(a, o + start, n - start, 0); }
        public ReadOnlyMemory<T> Slice(int start, int length) { if ((uint)start > (uint)n || (uint)length > (uint)(n - start)) throw Bounds.Out(); return new ReadOnlyMemory<T>(a, o + start, length, 0); }
        public void CopyTo(Memory<T> destination) { Span.CopyTo(destination.Span); }
        public bool TryCopyTo(Memory<T> destination) { return Span.TryCopyTo(destination.Span); }
        public T[] ToArray() { return Span.ToArray(); }
        public bool Equals(ReadOnlyMemory<T> other) { return a == other.a && o == other.o && n == other.n; }
        public override bool Equals(object obj) { if (obj is ReadOnlyMemory<T>) return Equals((ReadOnlyMemory<T>)obj); return obj is Memory<T> && Equals((ReadOnlyMemory<T>)(Memory<T>)obj); }
        public override int GetHashCode() { return a == null ? 0 : RuntimeHelpers.GetHashCode(a) ^ (o * 31 + n); }
        public static implicit operator ReadOnlyMemory<T>(T[] array) { return new ReadOnlyMemory<T>(array); }
        public static implicit operator ReadOnlyMemory<T>(ArraySegment<T> segment) { return new ReadOnlyMemory<T>(segment.Array, segment.Offset, segment.Count); }
        public override string ToString() { return typeof(T) == typeof(char) ? Span.ToString() : "System.ReadOnlyMemory<" + typeof(T).Name + ">[" + n + "]"; }
    }
    public readonly struct Index : IEquatable<Index>
    {
        readonly int v;
        public Index(int value, bool fromEnd = false) { if (value < 0) throw Negative(value); v = fromEnd ? ~value : value; }
        Index(int v, int plain) { this.v = v; }
        static Exception Negative(int value) { return new ArgumentOutOfRangeException("value", "Non-negative number required."); }
        public static Index Start { get { return new Index(0, 0); } }
        public static Index End { get { return new Index(~0, 0); } }
        public static Index FromStart(int value) { if (value < 0) throw Negative(value); return new Index(value, 0); }
        public static Index FromEnd(int value) { if (value < 0) throw Negative(value); return new Index(~value, 0); }
        public int Value { get { return v < 0 ? ~v : v; } }
        public bool IsFromEnd { get { return v < 0; } }
        public int GetOffset(int length) { return v < 0 ? v + length + 1 : v; }
        public override bool Equals(object value) { return value is Index && v == ((Index)value).v; }
        public bool Equals(Index other) { return v == other.v; }
        public override int GetHashCode() { return v; }
        public static implicit operator Index(int value) { return FromStart(value); }
        public override string ToString() { return v < 0 ? "^" + Value.ToString() : v.ToString(); }
    }
    public readonly struct Range : IEquatable<Range>
    {
        readonly Index s, e;
        public Range(Index start, Index end) { s = start; e = end; }
        public Index Start { get { return s; } }
        public Index End { get { return e; } }
        public static Range StartAt(Index start) { return new Range(start, Index.End); }
        public static Range EndAt(Index end) { return new Range(Index.Start, end); }
        public static Range All { get { return new Range(Index.Start, Index.End); } }
        public override bool Equals(object value) { return value is Range && Equals((Range)value); }
        public bool Equals(Range other) { return s.Equals(other.s) && e.Equals(other.e); }
        public override int GetHashCode() { return s.GetHashCode() * 31 + e.GetHashCode(); }
        public override string ToString() { return s.ToString() + ".." + e.ToString(); }
        public ValueTuple<int, int> GetOffsetAndLength(int length) { int b = s.GetOffset(length), d = e.GetOffset(length); if ((uint)d > (uint)length || (uint)b > (uint)d) throw new ArgumentOutOfRangeException("length"); return new ValueTuple<int, int>(b, d - b); }
    }
    public readonly struct ArraySegment<T> : IList<T>, IReadOnlyList<T>
    {
        readonly T[] a; readonly int o, n;
        public static ArraySegment<T> Empty { get { return new ArraySegment<T>(new T[0]); } }
        public ArraySegment(T[] array) { if (array == null) throw new ArgumentNullException("array"); a = array; o = 0; n = array.Length; }
        public ArraySegment(T[] array, int offset, int count)
        {
            if (array == null) throw new ArgumentNullException("array");
            if (offset < 0) throw new ArgumentOutOfRangeException("offset", "Non-negative number required.");
            if (count < 0) throw new ArgumentOutOfRangeException("count", "Non-negative number required.");
            if ((uint)offset > (uint)array.Length || (uint)count > (uint)(array.Length - offset)) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
            a = array; o = offset; n = count;
        }
        public T[] Array { get { return a; } }
        public int Offset { get { return o; } }
        public int Count { get { return n; } }
        void Real() { if (a == null) throw new InvalidOperationException("The underlying array is null."); }
        static Exception At() { return new ArgumentOutOfRangeException("index", "Index was out of range. Must be non-negative and less than the size of the collection."); }
        static Exception Most() { return new ArgumentOutOfRangeException("index", "Index was out of range. Must be non-negative and less than or equal to the size of the collection."); }
        public T this[int index] { get { if ((uint)index >= (uint)n) throw At(); return a[o + index]; } set { if ((uint)index >= (uint)n) throw At(); a[o + index] = value; } }
        public ArraySegment<T> Slice(int index) { Real(); if ((uint)index > (uint)n) throw Most(); return new ArraySegment<T>(a, o + index, n - index); }
        public ArraySegment<T> Slice(int index, int count) { Real(); if ((uint)index > (uint)n || (uint)count > (uint)(n - index)) throw Most(); return new ArraySegment<T>(a, o + index, count); }
        public T[] ToArray() { Real(); var b = new T[n]; System.Array.Copy(a, o, b, 0, n); return b; }
        public void CopyTo(T[] destination) { CopyTo(destination, 0); }
        public void CopyTo(T[] destination, int destinationIndex) { Real(); System.Array.Copy(a, o, destination, destinationIndex, n); }
        public void CopyTo(ArraySegment<T> destination) { Real(); destination.Real(); if (n > destination.n) throw Bounds.Short(); System.Array.Copy(a, o, destination.a, destination.o, n); }
        public override bool Equals(object obj) { return obj is ArraySegment<T> && Equals((ArraySegment<T>)obj); }
        public bool Equals(ArraySegment<T> obj) { return a == obj.a && o == obj.o && n == obj.n; }
        public override int GetHashCode() { return a == null ? 0 : RuntimeHelpers.GetHashCode(a) ^ (o * 31 + n); }
        public static bool operator ==(ArraySegment<T> a, ArraySegment<T> b) { return a.Equals(b); }
        public static bool operator !=(ArraySegment<T> a, ArraySegment<T> b) { return !a.Equals(b); }
        public static implicit operator ArraySegment<T>(T[] array) { return array == null ? default(ArraySegment<T>) : new ArraySegment<T>(array); }
        int Find(T item) { Real(); var c = EqualityComparer<T>.Default; for (int i = 0; i < n; i++) if (c.Equals(a[o + i], item)) return i; return -1; }
        int IList<T>.IndexOf(T item) { return Find(item); }
        bool ICollection<T>.Contains(T item) { return Find(item) >= 0; }
        bool ICollection<T>.IsReadOnly { get { return true; } }
        void IList<T>.Insert(int index, T item) { throw new NotSupportedException(); }
        void IList<T>.RemoveAt(int index) { throw new NotSupportedException(); }
        void ICollection<T>.Add(T item) { throw new NotSupportedException(); }
        void ICollection<T>.Clear() { throw new NotSupportedException(); }
        bool ICollection<T>.Remove(T item) { throw new NotSupportedException(); }
        public Enumerator GetEnumerator() { Real(); return new Enumerator(a, o, n); }
        IEnumerator<T> IEnumerable<T>.GetEnumerator() { return GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        public struct Enumerator : IEnumerator<T>
        {
            readonly T[] a; readonly int s, e; int i;
            internal Enumerator(T[] a, int o, int n) { this.a = a; s = o; e = o + n; i = o - 1; }
            public bool MoveNext() { if (i < e) { i++; return i < e; } return false; }
            public T Current { get { if (i < s) throw new InvalidOperationException("Enumeration has not started. Call MoveNext."); if (i >= e) throw new InvalidOperationException("Enumeration already finished."); return a[i]; } }
            object IEnumerator.Current { get { return Current; } }
            void IEnumerator.Reset() { i = s - 1; }
            public void Dispose() { }
        }
    }
    public static class MemoryExtensions
    {
        static ReadOnlySpan<T> R<T>(Span<T> s) { return new ReadOnlySpan<T>(s); }
        static ReadOnlySpan<T> R<T>(T[] a) { return new ReadOnlySpan<T>(a, 0, a.Length, 0); }
        public static ReadOnlySpan<char> AsSpan(string text) { if (text == null) return default(ReadOnlySpan<char>); return new ReadOnlySpan<char>(Kernel.Chars(text), 0, text.Length, 0); }
        public static ReadOnlySpan<char> AsSpan(string text, int start) { if (text == null) { if (start != 0) throw Bounds.Start(); return default(ReadOnlySpan<char>); } if ((uint)start > (uint)text.Length) throw Bounds.Start(); return new ReadOnlySpan<char>(Kernel.Chars(text), start, text.Length - start, 0); }
        public static ReadOnlySpan<char> AsSpan(string text, int start, int length) { if (text == null) { if (start != 0 || length != 0) throw Bounds.Start(); return default(ReadOnlySpan<char>); } if ((uint)start > (uint)text.Length || (uint)length > (uint)(text.Length - start)) throw Bounds.Start(); return new ReadOnlySpan<char>(Kernel.Chars(text), start, length, 0); }
        public static ReadOnlySpan<char> AsSpan(string text, Index startIndex) { if (text == null) { if (!startIndex.Equals(Index.Start)) throw new ArgumentOutOfRangeException("startIndex"); return default(ReadOnlySpan<char>); } int k = startIndex.GetOffset(text.Length); if ((uint)k > (uint)text.Length) throw new ArgumentOutOfRangeException("startIndex"); return AsSpan(text, k); }
        public static ReadOnlySpan<char> AsSpan(string text, Range range) { if (text == null) { if (!range.Start.Equals(Index.Start) || !range.End.Equals(Index.Start)) throw new ArgumentNullException("text"); return default(ReadOnlySpan<char>); } var p = range.GetOffsetAndLength(text.Length); return AsSpan(text, p.Item1, p.Item2); }
        public static Span<T> AsSpan<T>(T[] array) { return new Span<T>(array); }
        public static Span<T> AsSpan<T>(T[] array, int start) { if (array == null) { if (start != 0) throw Bounds.Out(); return default(Span<T>); } if (default(T) == null && array.GetType() != typeof(T[])) throw new ArrayTypeMismatchException(); if ((uint)start > (uint)array.Length) throw Bounds.Out(); return new Span<T>(array, start, array.Length - start, 0); }
        public static Span<T> AsSpan<T>(T[] array, int start, int length) { return new Span<T>(array, start, length); }
        public static Span<T> AsSpan<T>(T[] array, Index startIndex) { if (array == null) { if (!startIndex.Equals(Index.Start)) throw new ArgumentNullException("array"); return default(Span<T>); } return AsSpan(array, startIndex.GetOffset(array.Length)); }
        public static Span<T> AsSpan<T>(T[] array, Range range) { if (array == null) { if (!range.Start.Equals(Index.Start) || !range.End.Equals(Index.Start)) throw new ArgumentNullException("array"); return default(Span<T>); } var p = range.GetOffsetAndLength(array.Length); return new Span<T>(array, p.Item1, p.Item2); }
        public static Span<T> AsSpan<T>(ArraySegment<T> segment) { return new Span<T>(segment.Array, segment.Offset, segment.Count); }
        public static Span<T> AsSpan<T>(ArraySegment<T> segment, int start) { if ((uint)start > (uint)segment.Count) throw Bounds.Start(); return new Span<T>(segment.Array, segment.Offset + start, segment.Count - start); }
        public static Span<T> AsSpan<T>(ArraySegment<T> segment, int start, int length) { if ((uint)start > (uint)segment.Count) throw Bounds.Start(); if ((uint)length > (uint)(segment.Count - start)) throw new ArgumentOutOfRangeException("length"); return new Span<T>(segment.Array, segment.Offset + start, length); }
        public static ReadOnlyMemory<char> AsMemory(string text) { if (text == null) return default(ReadOnlyMemory<char>); return new ReadOnlyMemory<char>(Kernel.Chars(text), 0, text.Length, 0); }
        public static ReadOnlyMemory<char> AsMemory(string text, int start) { var s = AsSpan(text, start); return new ReadOnlyMemory<char>(s.a, s.o, s.n, 0); }
        public static ReadOnlyMemory<char> AsMemory(string text, int start, int length) { var s = AsSpan(text, start, length); return new ReadOnlyMemory<char>(s.a, s.o, s.n, 0); }
        public static ReadOnlyMemory<char> AsMemory(string text, Range range) { var s = AsSpan(text, range); return new ReadOnlyMemory<char>(s.a, s.o, s.n, 0); }
        public static Memory<T> AsMemory<T>(T[] array) { return new Memory<T>(array); }
        public static Memory<T> AsMemory<T>(T[] array, int start) { var s = AsSpan(array, start); return new Memory<T>(s.a, s.o, s.n, 0); }
        public static Memory<T> AsMemory<T>(T[] array, int start, int length) { return new Memory<T>(array, start, length); }
        public static Memory<T> AsMemory<T>(T[] array, Range range) { var s = AsSpan(array, range); return new Memory<T>(s.a, s.o, s.n, 0); }
        public static void CopyTo<T>(T[] source, Span<T> destination) { new ReadOnlySpan<T>(source).CopyTo(destination); }
        public static void CopyTo<T>(T[] source, Memory<T> destination) { new ReadOnlySpan<T>(source).CopyTo(destination.Span); }

        // ---- looking for something.  A: is v one of the set (or, out, none of it)?
        static bool In<T>(T v, ReadOnlySpan<T> set) { var c = EqualityComparer<T>.Default; for (int i = 0; i < set.n; i++) if (c.Equals(set[i], v)) return true; return false; }
        static int First<T>(ReadOnlySpan<T> s, ReadOnlySpan<T> set, bool want) { for (int i = 0; i < s.n; i++) if (In(s[i], set) == want) return i; return -1; }
        static int Last<T>(ReadOnlySpan<T> s, ReadOnlySpan<T> set, bool want) { for (int i = s.n - 1; i >= 0; i--) if (In(s[i], set) == want) return i; return -1; }
        static bool Same<T>(ReadOnlySpan<T> s, int at, ReadOnlySpan<T> v) { var c = EqualityComparer<T>.Default; for (int i = 0; i < v.n; i++) if (!c.Equals(s[at + i], v[i])) return false; return true; }
        static bool Within<T>(T v, T low, T high) { var c = Comparer<T>.Default; return c.Compare(v, low) >= 0 && c.Compare(v, high) <= 0; }
        static int FirstIn<T>(ReadOnlySpan<T> s, T low, T high, bool want) { if (low == null) throw new ArgumentNullException("lowInclusive"); if (high == null) throw new ArgumentNullException("highInclusive"); for (int i = 0; i < s.n; i++) if (Within(s[i], low, high) == want) return i; return -1; }
        static int LastIn<T>(ReadOnlySpan<T> s, T low, T high, bool want) { if (low == null) throw new ArgumentNullException("lowInclusive"); if (high == null) throw new ArgumentNullException("highInclusive"); for (int i = s.n - 1; i >= 0; i--) if (Within(s[i], low, high) == want) return i; return -1; }
        public static int IndexOf<T>(ReadOnlySpan<T> span, T value) { var c = EqualityComparer<T>.Default; for (int i = 0; i < span.n; i++) if (c.Equals(span[i], value)) return i; return -1; }
        public static int IndexOf<T>(Span<T> span, T value) { return IndexOf(R(span), value); }
        public static int IndexOf<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> value) { for (int i = 0; i <= span.n - value.n; i++) if (Same(span, i, value)) return i; return -1; }
        public static int IndexOf<T>(Span<T> span, ReadOnlySpan<T> value) { return IndexOf(R(span), value); }
        public static int LastIndexOf<T>(ReadOnlySpan<T> span, T value) { var c = EqualityComparer<T>.Default; for (int i = span.n - 1; i >= 0; i--) if (c.Equals(span[i], value)) return i; return -1; }
        public static int LastIndexOf<T>(Span<T> span, T value) { return LastIndexOf(R(span), value); }
        public static int LastIndexOf<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> value) { for (int i = span.n - value.n; i >= 0; i--) if (Same(span, i, value)) return i; return -1; }
        public static int LastIndexOf<T>(Span<T> span, ReadOnlySpan<T> value) { return LastIndexOf(R(span), value); }
        public static bool Contains<T>(ReadOnlySpan<T> span, T value) { return IndexOf(span, value) >= 0; }
        public static bool Contains<T>(Span<T> span, T value) { return Contains(R(span), value); }
        public static int IndexOfAny<T>(ReadOnlySpan<T> span, T value0, T value1) { return First(span, R(new T[] { value0, value1 }), true); }
        public static int IndexOfAny<T>(Span<T> span, T value0, T value1) { return IndexOfAny(R(span), value0, value1); }
        public static int IndexOfAny<T>(ReadOnlySpan<T> span, T value0, T value1, T value2) { return First(span, R(new T[] { value0, value1, value2 }), true); }
        public static int IndexOfAny<T>(Span<T> span, T value0, T value1, T value2) { return IndexOfAny(R(span), value0, value1, value2); }
        public static int IndexOfAny<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { return First(span, values, true); }
        public static int IndexOfAny<T>(Span<T> span, ReadOnlySpan<T> values) { return IndexOfAny(R(span), values); }
        public static int LastIndexOfAny<T>(ReadOnlySpan<T> span, T value0, T value1) { return Last(span, R(new T[] { value0, value1 }), true); }
        public static int LastIndexOfAny<T>(Span<T> span, T value0, T value1) { return LastIndexOfAny(R(span), value0, value1); }
        public static int LastIndexOfAny<T>(ReadOnlySpan<T> span, T value0, T value1, T value2) { return Last(span, R(new T[] { value0, value1, value2 }), true); }
        public static int LastIndexOfAny<T>(Span<T> span, T value0, T value1, T value2) { return LastIndexOfAny(R(span), value0, value1, value2); }
        public static int LastIndexOfAny<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { return Last(span, values, true); }
        public static int LastIndexOfAny<T>(Span<T> span, ReadOnlySpan<T> values) { return LastIndexOfAny(R(span), values); }
        public static int IndexOfAnyExcept<T>(ReadOnlySpan<T> span, T value) { return First(span, R(new T[] { value }), false); }
        public static int IndexOfAnyExcept<T>(Span<T> span, T value) { return IndexOfAnyExcept(R(span), value); }
        public static int IndexOfAnyExcept<T>(ReadOnlySpan<T> span, T value0, T value1) { return First(span, R(new T[] { value0, value1 }), false); }
        public static int IndexOfAnyExcept<T>(Span<T> span, T value0, T value1) { return IndexOfAnyExcept(R(span), value0, value1); }
        public static int IndexOfAnyExcept<T>(ReadOnlySpan<T> span, T value0, T value1, T value2) { return First(span, R(new T[] { value0, value1, value2 }), false); }
        public static int IndexOfAnyExcept<T>(Span<T> span, T value0, T value1, T value2) { return IndexOfAnyExcept(R(span), value0, value1, value2); }
        public static int IndexOfAnyExcept<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { return First(span, values, false); }
        public static int IndexOfAnyExcept<T>(Span<T> span, ReadOnlySpan<T> values) { return IndexOfAnyExcept(R(span), values); }
        public static int LastIndexOfAnyExcept<T>(ReadOnlySpan<T> span, T value) { return Last(span, R(new T[] { value }), false); }
        public static int LastIndexOfAnyExcept<T>(Span<T> span, T value) { return LastIndexOfAnyExcept(R(span), value); }
        public static int LastIndexOfAnyExcept<T>(ReadOnlySpan<T> span, T value0, T value1) { return Last(span, R(new T[] { value0, value1 }), false); }
        public static int LastIndexOfAnyExcept<T>(Span<T> span, T value0, T value1) { return LastIndexOfAnyExcept(R(span), value0, value1); }
        public static int LastIndexOfAnyExcept<T>(ReadOnlySpan<T> span, T value0, T value1, T value2) { return Last(span, R(new T[] { value0, value1, value2 }), false); }
        public static int LastIndexOfAnyExcept<T>(Span<T> span, T value0, T value1, T value2) { return LastIndexOfAnyExcept(R(span), value0, value1, value2); }
        public static int LastIndexOfAnyExcept<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { return Last(span, values, false); }
        public static int LastIndexOfAnyExcept<T>(Span<T> span, ReadOnlySpan<T> values) { return LastIndexOfAnyExcept(R(span), values); }
        public static bool ContainsAny<T>(ReadOnlySpan<T> span, T value0, T value1) { return IndexOfAny(span, value0, value1) >= 0; }
        public static bool ContainsAny<T>(Span<T> span, T value0, T value1) { return ContainsAny(R(span), value0, value1); }
        public static bool ContainsAny<T>(ReadOnlySpan<T> span, T value0, T value1, T value2) { return IndexOfAny(span, value0, value1, value2) >= 0; }
        public static bool ContainsAny<T>(Span<T> span, T value0, T value1, T value2) { return ContainsAny(R(span), value0, value1, value2); }
        public static bool ContainsAny<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { return IndexOfAny(span, values) >= 0; }
        public static bool ContainsAny<T>(Span<T> span, ReadOnlySpan<T> values) { return ContainsAny(R(span), values); }
        public static bool ContainsAnyExcept<T>(ReadOnlySpan<T> span, T value) { return IndexOfAnyExcept(span, value) >= 0; }
        public static bool ContainsAnyExcept<T>(Span<T> span, T value) { return ContainsAnyExcept(R(span), value); }
        public static bool ContainsAnyExcept<T>(ReadOnlySpan<T> span, T value0, T value1) { return IndexOfAnyExcept(span, value0, value1) >= 0; }
        public static bool ContainsAnyExcept<T>(Span<T> span, T value0, T value1) { return ContainsAnyExcept(R(span), value0, value1); }
        public static bool ContainsAnyExcept<T>(ReadOnlySpan<T> span, T value0, T value1, T value2) { return IndexOfAnyExcept(span, value0, value1, value2) >= 0; }
        public static bool ContainsAnyExcept<T>(Span<T> span, T value0, T value1, T value2) { return ContainsAnyExcept(R(span), value0, value1, value2); }
        public static bool ContainsAnyExcept<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { return IndexOfAnyExcept(span, values) >= 0; }
        public static bool ContainsAnyExcept<T>(Span<T> span, ReadOnlySpan<T> values) { return ContainsAnyExcept(R(span), values); }
        public static int IndexOfAnyInRange<T>(ReadOnlySpan<T> span, T lowInclusive, T highInclusive) { return FirstIn(span, lowInclusive, highInclusive, true); }
        public static int IndexOfAnyInRange<T>(Span<T> span, T lowInclusive, T highInclusive) { return IndexOfAnyInRange(R(span), lowInclusive, highInclusive); }
        public static int IndexOfAnyExceptInRange<T>(ReadOnlySpan<T> span, T lowInclusive, T highInclusive) { return FirstIn(span, lowInclusive, highInclusive, false); }
        public static int IndexOfAnyExceptInRange<T>(Span<T> span, T lowInclusive, T highInclusive) { return IndexOfAnyExceptInRange(R(span), lowInclusive, highInclusive); }
        public static int LastIndexOfAnyInRange<T>(ReadOnlySpan<T> span, T lowInclusive, T highInclusive) { return LastIn(span, lowInclusive, highInclusive, true); }
        public static int LastIndexOfAnyInRange<T>(Span<T> span, T lowInclusive, T highInclusive) { return LastIndexOfAnyInRange(R(span), lowInclusive, highInclusive); }
        public static int LastIndexOfAnyExceptInRange<T>(ReadOnlySpan<T> span, T lowInclusive, T highInclusive) { return LastIn(span, lowInclusive, highInclusive, false); }
        public static int LastIndexOfAnyExceptInRange<T>(Span<T> span, T lowInclusive, T highInclusive) { return LastIndexOfAnyExceptInRange(R(span), lowInclusive, highInclusive); }
        public static bool ContainsAnyInRange<T>(ReadOnlySpan<T> span, T lowInclusive, T highInclusive) { return IndexOfAnyInRange(span, lowInclusive, highInclusive) >= 0; }
        public static bool ContainsAnyInRange<T>(Span<T> span, T lowInclusive, T highInclusive) { return ContainsAnyInRange(R(span), lowInclusive, highInclusive); }
        public static bool ContainsAnyExceptInRange<T>(ReadOnlySpan<T> span, T lowInclusive, T highInclusive) { return IndexOfAnyExceptInRange(span, lowInclusive, highInclusive) >= 0; }
        public static bool ContainsAnyExceptInRange<T>(Span<T> span, T lowInclusive, T highInclusive) { return ContainsAnyExceptInRange(R(span), lowInclusive, highInclusive); }
        public static bool SequenceEqual<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> other) { return span.n == other.n && Same(span, 0, other); }
        public static bool SequenceEqual<T>(Span<T> span, ReadOnlySpan<T> other) { return SequenceEqual(R(span), other); }
        public static bool SequenceEqual<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> other, IEqualityComparer<T> comparer) { if (span.n != other.n) return false; if (comparer == null) return Same(span, 0, other); for (int i = 0; i < span.n; i++) if (!comparer.Equals(span[i], other[i])) return false; return true; }
        public static bool SequenceEqual<T>(Span<T> span, ReadOnlySpan<T> other, IEqualityComparer<T> comparer) { return SequenceEqual(R(span), other, comparer); }
        public static int SequenceCompareTo<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> other) { var c = Comparer<T>.Default; for (int i = 0; i < span.n && i < other.n; i++) { int k = c.Compare(span[i], other[i]); if (k != 0) return k; } return span.n.CompareTo(other.n); }
        public static int SequenceCompareTo<T>(Span<T> span, ReadOnlySpan<T> other) { return SequenceCompareTo(R(span), other); }
        public static bool StartsWith<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> value) { return value.n <= span.n && Same(span, 0, value); }
        public static bool StartsWith<T>(Span<T> span, ReadOnlySpan<T> value) { return StartsWith(R(span), value); }
        public static bool EndsWith<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> value) { return value.n <= span.n && Same(span, span.n - value.n, value); }
        public static bool EndsWith<T>(Span<T> span, ReadOnlySpan<T> value) { return EndsWith(R(span), value); }
        public static int CommonPrefixLength<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> other) { var c = EqualityComparer<T>.Default; int i = 0; while (i < span.n && i < other.n && c.Equals(span[i], other[i])) i++; return i; }
        public static int CommonPrefixLength<T>(Span<T> span, ReadOnlySpan<T> other) { return CommonPrefixLength(R(span), other); }
        public static int CommonPrefixLength<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> other, IEqualityComparer<T> comparer) { if (comparer == null) return CommonPrefixLength(span, other); int i = 0; while (i < span.n && i < other.n && comparer.Equals(span[i], other[i])) i++; return i; }
        public static int CommonPrefixLength<T>(Span<T> span, ReadOnlySpan<T> other, IEqualityComparer<T> comparer) { return CommonPrefixLength(R(span), other, comparer); }
        public static int Count<T>(ReadOnlySpan<T> span, T value) { var c = EqualityComparer<T>.Default; int k = 0; for (int i = 0; i < span.n; i++) if (c.Equals(span[i], value)) k++; return k; }
        public static int Count<T>(Span<T> span, T value) { return Count(R(span), value); }
        public static int Count<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> value) { if (value.n == 0) return 0; int k = 0; for (int i = 0; i <= span.n - value.n; ) if (Same(span, i, value)) { k++; i += value.n; } else i++; return k; }
        public static int Count<T>(Span<T> span, ReadOnlySpan<T> value) { return Count(R(span), value); }
        // ---- of .NET 9 and 10: what a C# 14 compiler takes for arrays too
        static int First<T>(ReadOnlySpan<T> s, T v, IEqualityComparer<T> c) { if (c == null) c = EqualityComparer<T>.Default; for (int i = 0; i < s.n; i++) if (c.Equals(s[i], v)) return i; return -1; }
        public static bool Contains<T>(ReadOnlySpan<T> span, T value, IEqualityComparer<T> comparer) { return First(span, value, comparer) >= 0; }
        public static int IndexOf<T>(ReadOnlySpan<T> span, T value, IEqualityComparer<T> comparer) { return First(span, value, comparer); }
        public static int LastIndexOf<T>(ReadOnlySpan<T> span, T value, IEqualityComparer<T> comparer) { var c = comparer ?? EqualityComparer<T>.Default; for (int i = span.n - 1; i >= 0; i--) if (c.Equals(span[i], value)) return i; return -1; }
        public static bool StartsWith<T>(ReadOnlySpan<T> span, T value) { return span.n > 0 && EqualityComparer<T>.Default.Equals(span[0], value); }
        public static bool EndsWith<T>(ReadOnlySpan<T> span, T value) { return span.n > 0 && EqualityComparer<T>.Default.Equals(span[span.n - 1], value); }
        public static int CountAny<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> values) { int k = 0; for (int i = 0; i < span.n; i++) if (In(span[i], values)) k++; return k; }
        public static SpanSplitEnumerator<T> Split<T>(ReadOnlySpan<T> source, T separator) { return new SpanSplitEnumerator<T>(source, R(new T[] { separator }), 0); }
        public static SpanSplitEnumerator<T> Split<T>(ReadOnlySpan<T> source, ReadOnlySpan<T> separator) { return new SpanSplitEnumerator<T>(source, separator, 0); }
        public static SpanSplitEnumerator<T> SplitAny<T>(ReadOnlySpan<T> source, ReadOnlySpan<T> separators) { return new SpanSplitEnumerator<T>(source, separators, 1); }
        public ref struct SpanSplitEnumerator<T>
        {
            readonly ReadOnlySpan<T> s, sep; readonly int kind; int b, e, next; bool over;
            internal SpanSplitEnumerator(ReadOnlySpan<T> s, ReadOnlySpan<T> sep, int kind) { this.s = s; this.sep = sep; this.kind = kind; b = e = next = 0; over = false; }
            public ReadOnlySpan<T> Source { get { return s; } }
            public Range Current { get { return new Range(b, e); } }
            public SpanSplitEnumerator<T> GetEnumerator() { return this; }
            bool Hit(int i) { if (kind == 0) return Same(s, i, sep); if (sep.n == 0 && typeof(T) == typeof(char)) return char.IsWhiteSpace((char)(object)s[i]); return In(s[i], sep); }
            public bool MoveNext()
            {
                if (over) return false;
                int w = kind == 0 ? sep.n : 1; b = next;
                if (w > 0) for (int i = b; i <= s.n - w; i++) if (Hit(i)) { e = i; next = i + w; return true; }
                e = next = s.n; over = true; return true;
            }
        }
        // ---- a changed span
        public static void Reverse<T>(Span<T> span) { for (int i = 0, j = span.n - 1; i < j; i++, j--) { T v = span[i]; span[i] = span[j]; span[j] = v; } }
        public static void Replace<T>(Span<T> span, T oldValue, T newValue) { var c = EqualityComparer<T>.Default; for (int i = 0; i < span.n; i++) if (c.Equals(span[i], oldValue)) span[i] = newValue; }
        public static void Replace<T>(ReadOnlySpan<T> source, Span<T> destination, T oldValue, T newValue) { source.CopyTo(destination); Replace(destination.Slice(0, source.n), oldValue, newValue); }
        public static void Sort<T>(Span<T> span) { Sort(span, (IComparer<T>)null); }
        public static void Sort<T, TComparer>(Span<T> span, TComparer comparer) where TComparer : IComparer<T> { if (span.n < 2) return; if (span.a != null) { Array.Sort(span.a, span.o, span.n, comparer); return; } var b = span.ToArray(); Array.Sort(b, 0, b.Length, comparer); R(b).CopyTo(span); }
        public static void Sort<T>(Span<T> span, Comparison<T> comparison) { if (comparison == null) throw new ArgumentNullException("comparison"); if (span.n < 2) return; var b = span.ToArray(); Array.Sort(b, comparison); R(b).CopyTo(span); }
        public static void Sort<TKey, TValue>(Span<TKey> keys, Span<TValue> items) { Sort(keys, items, (IComparer<TKey>)null); }
        public static void Sort<TKey, TValue, TComparer>(Span<TKey> keys, Span<TValue> items, TComparer comparer) where TComparer : IComparer<TKey> { if (keys.n != items.n) throw new ArgumentException("Length of items must be same as length of keys."); if (keys.n < 2) return; var k = keys.ToArray(); var v = items.ToArray(); Array.Sort(k, v, comparer); R(k).CopyTo(keys); R(v).CopyTo(items); }
        public static void Sort<TKey, TValue>(Span<TKey> keys, Span<TValue> items, Comparison<TKey> comparison) { if (comparison == null) throw new ArgumentNullException("comparison"); Sort(keys, items, Comparer<TKey>.Create(comparison)); }
        static int Search<T, C>(ReadOnlySpan<T> s, C c) where C : IComparable<T> { int lo = 0, hi = s.n - 1; while (lo <= hi) { int i = (int)(((uint)hi + (uint)lo) >> 1); int k = c.CompareTo(s[i]); if (k == 0) return i; if (k > 0) lo = i + 1; else hi = i - 1; } return ~lo; }
        public static int BinarySearch<T>(ReadOnlySpan<T> span, IComparable<T> comparable) { if (comparable == null) throw new ArgumentNullException("comparable"); return Search(span, comparable); }
        public static int BinarySearch<T>(Span<T> span, IComparable<T> comparable) { return BinarySearch(R(span), comparable); }
        public static int BinarySearch<T, TComparable>(ReadOnlySpan<T> span, TComparable comparable) where TComparable : IComparable<T> { if (comparable == null) throw new ArgumentNullException("comparable"); return Search(span, comparable); }
        public static int BinarySearch<T, TComparable>(Span<T> span, TComparable comparable) where TComparable : IComparable<T> { return BinarySearch<T, TComparable>(R(span), comparable); }
        public static int BinarySearch<T, TComparer>(ReadOnlySpan<T> span, T value, TComparer comparer) where TComparer : IComparer<T> { if (comparer == null) throw new ArgumentNullException("comparer"); int lo = 0, hi = span.n - 1; while (lo <= hi) { int i = (int)(((uint)hi + (uint)lo) >> 1); int k = comparer.Compare(value, span[i]); if (k == 0) return i; if (k > 0) lo = i + 1; else hi = i - 1; } return ~lo; }
        public static int BinarySearch<T, TComparer>(Span<T> span, T value, TComparer comparer) where TComparer : IComparer<T> { return BinarySearch<T, TComparer>(R(span), value, comparer); }

        // ---- the ends cut off
        static ReadOnlySpan<T> Cut<T>(ReadOnlySpan<T> s, ReadOnlySpan<T> set, int ends) { int i = 0, j = s.n; if ((ends & 1) != 0) while (i < j && In(s[i], set)) i++; if ((ends & 2) != 0) while (j > i && In(s[j - 1], set)) j--; return s.Slice(i, j - i); }
        static ReadOnlySpan<char> Cut(ReadOnlySpan<char> s, int ends) { int i = 0, j = s.n; if ((ends & 1) != 0) while (i < j && char.IsWhiteSpace(s[i])) i++; if ((ends & 2) != 0) while (j > i && char.IsWhiteSpace(s[j - 1])) j--; return s.Slice(i, j - i); }
        static Span<T> Cut<T>(Span<T> s, ReadOnlySpan<T> set, int ends) { int i = Cut(R(s), set, 1).n; if ((ends & 1) == 0) i = s.n; var t = s.Slice(s.n - i); return (ends & 2) == 0 ? t : t.Slice(0, Cut(R(t), set, 2).n); }
        static Span<char> Cut(Span<char> s, int ends) { int i = (ends & 1) == 0 ? s.n : Cut(R(s), 1).n; var t = s.Slice(s.n - i); return (ends & 2) == 0 ? t : t.Slice(0, Cut(R(t), 2).n); }
        public static ReadOnlySpan<char> Trim(ReadOnlySpan<char> span) { return Cut(span, 3); }
        public static Span<char> Trim(Span<char> span) { return Cut(span, 3); }
        public static ReadOnlyMemory<char> Trim(ReadOnlyMemory<char> memory) { var s = Cut(memory.Span, 3); return new ReadOnlyMemory<char>(s.a, s.o, s.n, 0); }
        public static Memory<char> Trim(Memory<char> memory) { var s = Cut(memory.Span, 3); return new Memory<char>(s.a, s.o, s.n, 0); }
        public static ReadOnlySpan<char> Trim(ReadOnlySpan<char> span, char trimChar) { return Cut(span, R(new char[] { trimChar }), 3); }
        public static ReadOnlySpan<char> Trim(ReadOnlySpan<char> span, ReadOnlySpan<char> trimChars) { return trimChars.n == 0 ? Cut(span, 3) : Cut(span, trimChars, 3); }
        public static ReadOnlySpan<T> Trim<T>(ReadOnlySpan<T> span, T trimElement) { return Cut(span, R(new T[] { trimElement }), 3); }
        public static ReadOnlySpan<T> Trim<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> trimElements) { return Cut(span, trimElements, 3); }
        public static Span<T> Trim<T>(Span<T> span, T trimElement) { return Cut(span, R(new T[] { trimElement }), 3); }
        public static Span<T> Trim<T>(Span<T> span, ReadOnlySpan<T> trimElements) { return Cut(span, trimElements, 3); }
        public static ReadOnlySpan<char> TrimStart(ReadOnlySpan<char> span) { return Cut(span, 1); }
        public static Span<char> TrimStart(Span<char> span) { return Cut(span, 1); }
        public static ReadOnlyMemory<char> TrimStart(ReadOnlyMemory<char> memory) { var s = Cut(memory.Span, 1); return new ReadOnlyMemory<char>(s.a, s.o, s.n, 0); }
        public static Memory<char> TrimStart(Memory<char> memory) { var s = Cut(memory.Span, 1); return new Memory<char>(s.a, s.o, s.n, 0); }
        public static ReadOnlySpan<char> TrimStart(ReadOnlySpan<char> span, char trimChar) { return Cut(span, R(new char[] { trimChar }), 1); }
        public static ReadOnlySpan<char> TrimStart(ReadOnlySpan<char> span, ReadOnlySpan<char> trimChars) { return trimChars.n == 0 ? Cut(span, 1) : Cut(span, trimChars, 1); }
        public static ReadOnlySpan<T> TrimStart<T>(ReadOnlySpan<T> span, T trimElement) { return Cut(span, R(new T[] { trimElement }), 1); }
        public static ReadOnlySpan<T> TrimStart<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> trimElements) { return Cut(span, trimElements, 1); }
        public static Span<T> TrimStart<T>(Span<T> span, T trimElement) { return Cut(span, R(new T[] { trimElement }), 1); }
        public static Span<T> TrimStart<T>(Span<T> span, ReadOnlySpan<T> trimElements) { return Cut(span, trimElements, 1); }
        public static ReadOnlySpan<char> TrimEnd(ReadOnlySpan<char> span) { return Cut(span, 2); }
        public static Span<char> TrimEnd(Span<char> span) { return Cut(span, 2); }
        public static ReadOnlyMemory<char> TrimEnd(ReadOnlyMemory<char> memory) { var s = Cut(memory.Span, 2); return new ReadOnlyMemory<char>(s.a, s.o, s.n, 0); }
        public static Memory<char> TrimEnd(Memory<char> memory) { var s = Cut(memory.Span, 2); return new Memory<char>(s.a, s.o, s.n, 0); }
        public static ReadOnlySpan<char> TrimEnd(ReadOnlySpan<char> span, char trimChar) { return Cut(span, R(new char[] { trimChar }), 2); }
        public static ReadOnlySpan<char> TrimEnd(ReadOnlySpan<char> span, ReadOnlySpan<char> trimChars) { return trimChars.n == 0 ? Cut(span, 2) : Cut(span, trimChars, 2); }
        public static ReadOnlySpan<T> TrimEnd<T>(ReadOnlySpan<T> span, T trimElement) { return Cut(span, R(new T[] { trimElement }), 2); }
        public static ReadOnlySpan<T> TrimEnd<T>(ReadOnlySpan<T> span, ReadOnlySpan<T> trimElements) { return Cut(span, trimElements, 2); }
        public static Span<T> TrimEnd<T>(Span<T> span, T trimElement) { return Cut(span, R(new T[] { trimElement }), 2); }
        public static Span<T> TrimEnd<T>(Span<T> span, ReadOnlySpan<T> trimElements) { return Cut(span, trimElements, 2); }
        // ---- texts
        static string X(ReadOnlySpan<char> s) { return s.ToString(); }
        public static bool IsWhiteSpace(ReadOnlySpan<char> span) { for (int i = 0; i < span.n; i++) if (!char.IsWhiteSpace(span[i])) return false; return true; }
        static void Known(StringComparison c) { if ((uint)(int)c > 5) throw new ArgumentException("The string comparison type passed in is currently not supported.", "comparisonType"); }
        public static bool Equals(ReadOnlySpan<char> span, ReadOnlySpan<char> other, StringComparison comparisonType) { Known(comparisonType); return string.Equals(X(span), X(other), comparisonType); }
        public static int CompareTo(ReadOnlySpan<char> span, ReadOnlySpan<char> other, StringComparison comparisonType) { Known(comparisonType); return string.Compare(X(span), X(other), comparisonType); }
        public static bool Contains(ReadOnlySpan<char> span, ReadOnlySpan<char> value, StringComparison comparisonType) { return IndexOf(span, value, comparisonType) >= 0; }
        public static int IndexOf(ReadOnlySpan<char> span, ReadOnlySpan<char> value, StringComparison comparisonType) { Known(comparisonType); return X(span).IndexOf(X(value), comparisonType); }
        public static int LastIndexOf(ReadOnlySpan<char> span, ReadOnlySpan<char> value, StringComparison comparisonType) { Known(comparisonType); return X(span).LastIndexOf(X(value), comparisonType); }
        public static bool StartsWith(ReadOnlySpan<char> span, ReadOnlySpan<char> value, StringComparison comparisonType) { Known(comparisonType); return X(span).StartsWith(X(value), comparisonType); }
        public static bool EndsWith(ReadOnlySpan<char> span, ReadOnlySpan<char> value, StringComparison comparisonType) { Known(comparisonType); return X(span).EndsWith(X(value), comparisonType); }
        static int Put(string s, Span<char> destination) { if (s.Length > destination.n) return -1; AsSpan(s).TryCopyTo(destination); return s.Length; }
        public static int ToUpper(ReadOnlySpan<char> source, Span<char> destination, CultureInfo culture) { return Put(X(source).ToUpperInvariant(), destination); }
        public static int ToLower(ReadOnlySpan<char> source, Span<char> destination, CultureInfo culture) { return Put(X(source).ToLowerInvariant(), destination); }
        public static int ToUpperInvariant(ReadOnlySpan<char> source, Span<char> destination) { return Put(X(source).ToUpperInvariant(), destination); }
        public static int ToLowerInvariant(ReadOnlySpan<char> source, Span<char> destination) { return Put(X(source).ToLowerInvariant(), destination); }
        public static SpanLineEnumerator EnumerateLines(ReadOnlySpan<char> span) { return new SpanLineEnumerator(span); }
        public static SpanLineEnumerator EnumerateLines(Span<char> span) { return new SpanLineEnumerator(R(span)); }
        // kind 0: the text sep parts; 1: each char of sep does, and white space when there is none
        static int Divide(ReadOnlySpan<char> s, Span<Range> d, ReadOnlySpan<char> sep, int kind, StringSplitOptions options)
        {
            if (((int)options & ~3) != 0) throw new ArgumentException("Value of flags is invalid.", "options");
            if (d.n == 0) return 0;
            bool keep = ((int)options & 1) == 0, trim = ((int)options & 2) != 0;
            int from = 0, k = 0, w = kind == 0 ? sep.n : 1, p = 0;
            if (kind != 0 || w > 0) for (; p <= s.n - w; )
            {
                if (d.n == 1) break;
                bool hit = kind == 0 ? Same(s, p, sep) : sep.n == 0 ? char.IsWhiteSpace(s[p]) : In(s[p], sep);
                if (!hit) { p++; continue; }
                int b = from, e = p; if (trim) Ends(s, ref b, ref e);
                if (b != e || keep) { if (k >= d.n - 1) { from = b; break; } d[k++] = new Range(b, e); }
                p += w; from = p;
            }
            int x = from, y = s.n; if (trim) Ends(s, ref x, ref y);
            if (x != y || keep) d[k++] = new Range(x, y);
            return k;
        }
        static void Ends(ReadOnlySpan<char> s, ref int b, ref int e) { while (b < e && char.IsWhiteSpace(s[b])) b++; while (e > b && char.IsWhiteSpace(s[e - 1])) e--; }
        public static int Split(ReadOnlySpan<char> source, Span<Range> destination, char separator, StringSplitOptions options = StringSplitOptions.None) { return Divide(source, destination, R(new char[] { separator }), 0, options); }
        public static int Split(ReadOnlySpan<char> source, Span<Range> destination, ReadOnlySpan<char> separator, StringSplitOptions options = StringSplitOptions.None) { return Divide(source, destination, separator, 0, options); }
        public static int SplitAny(ReadOnlySpan<char> source, Span<Range> destination, ReadOnlySpan<char> separators, StringSplitOptions options = StringSplitOptions.None) { return Divide(source, destination, separators, 1, options); }
        public static int SplitAny(ReadOnlySpan<char> source, Span<Range> destination, ReadOnlySpan<string> separators, StringSplitOptions options = StringSplitOptions.None) { Kernel.Refuse("SplitAny with texts as separators", "With chars as separators it is modelled."); return 0; }
    }
}
namespace System.Collections.Generic
{
    public static class CollectionExtensions
    {
        public static void AddRange<T>(List<T> list, ReadOnlySpan<T> source) { InsertRange(list, list == null ? 0 : list.Count, source); }
        public static void InsertRange<T>(List<T> list, int index, ReadOnlySpan<T> source) { if (list == null) throw new ArgumentNullException("list"); if ((uint)index > (uint)list.Count) throw new ArgumentOutOfRangeException("index", "Index was out of range. Must be non-negative and less than or equal to the size of the collection."); if (source.Length > 0) list.InsertRange(index, source.ToArray()); }
        public static void CopyTo<T>(List<T> list, Span<T> destination) { if (list == null) throw new ArgumentNullException("list"); new ReadOnlySpan<T>(list.ToArray()).CopyTo(destination); }
        public static V GetValueOrDefault<K, V>(IReadOnlyDictionary<K, V> dictionary, K key) { return GetValueOrDefault(dictionary, key, default(V)); }
        public static V GetValueOrDefault<K, V>(IReadOnlyDictionary<K, V> dictionary, K key, V defaultValue) { if (dictionary == null) throw new ArgumentNullException("dictionary"); V v; return dictionary.TryGetValue(key, out v) ? v : defaultValue; }
        public static bool TryAdd<K, V>(IDictionary<K, V> dictionary, K key, V value) { if (dictionary == null) throw new ArgumentNullException("dictionary"); if (dictionary.ContainsKey(key)) return false; dictionary.Add(key, value); return true; }
    }
}
namespace System.Buffers
{
    public delegate void SpanAction<T, in TArg>(Span<T> span, TArg arg);
}
namespace System.Text
{
    public ref struct SpanLineEnumerator
    {
        ReadOnlySpan<char> rest, line; bool more;
        internal SpanLineEnumerator(ReadOnlySpan<char> s) { rest = s; line = default(ReadOnlySpan<char>); more = true; }
        public ReadOnlySpan<char> Current { get { return line; } }
        public SpanLineEnumerator GetEnumerator() { return this; }
        public bool MoveNext()
        {
            if (!more) return false;
            int i = 0; while (i < rest.n) { char c = rest[i]; if (c == '\n' || c == '\r' || c == '\f' || c == '\u0085' || c == '\u2028' || c == '\u2029') break; i++; }
            if (i >= rest.n) { line = rest; rest = default(ReadOnlySpan<char>); more = false; return true; }
            int w = 1; if (rest[i] == '\r' && i + 1 < rest.n && rest[i + 1] == '\n') w = 2;
            line = rest.Slice(0, i); rest = rest.Slice(i + w); return true;
        }
    }
}
namespace System.Runtime.InteropServices
{
    public static class MemoryMarshal
    {
        public static Span<T> CreateSpan<T>(ref T reference, int length) { if (length < 0) throw Bounds.Out(); return new Span<T>(ref reference, length); }
        public static ReadOnlySpan<T> CreateReadOnlySpan<T>(ref readonly T reference, int length) { if (length < 0) throw Bounds.Out(); return new ReadOnlySpan<T>(ref Unsafe.AsRef(in reference), length); }
        public static ref T GetReference<T>(Span<T> span) { if (span.n == 0) Kernel.Refuse("MemoryMarshal.GetReference of an empty span", "Of a span with elements it is modelled."); return ref span[0]; }
        public static ref T GetReference<T>(ReadOnlySpan<T> span) { if (span.n == 0) Kernel.Refuse("MemoryMarshal.GetReference of an empty span", "Of a span with elements it is modelled."); return ref Unsafe.AsRef(in span[0]); }
        public static ref T GetArrayDataReference<T>(T[] array) { if (array.Length == 0) Kernel.Refuse("MemoryMarshal.GetArrayDataReference of an empty array", "Of an array with elements it is modelled."); return ref array[0]; }
        public static IEnumerable<T> ToEnumerable<T>(ReadOnlyMemory<T> memory) { for (int i = 0; i < memory.n; i++) yield return memory.Span[i]; }
        public static bool TryGetArray<T>(ReadOnlyMemory<T> memory, out ArraySegment<T> segment) { segment = memory.a == null ? ArraySegment<T>.Empty : new ArraySegment<T>(memory.a, memory.o, memory.n); return true; }
    }
    public static class CollectionsMarshal
    {
        public static Span<T> AsSpan<T>(List<T> list) { if (list == null || list.Count == 0) return default(Span<T>); return new Span<T>(ref Kernel.Item(list, 0), list.Count); }
        public static void SetCount<T>(List<T> list, int count) { if (count < 0) throw new ArgumentOutOfRangeException("count", "Non-negative number required."); Kernel.Resize(list, count); }
    }
}
namespace Alchemy
{
    // The members of other classes that take or give a span.  The name is that of the class, _ and that of the member; the object comes first.
    public static partial class SpanMore
    {
        static string X(ReadOnlySpan<char> s) { return s.ToString(); }
        static string F(ReadOnlySpan<char> s) { return s.Length == 0 ? null : s.ToString(); }
        static bool Put(string s, Span<char> d, out int n) { n = 0; if (s.Length > d.Length) return false; MemoryExtensions.AsSpan(s).TryCopyTo(d); n = s.Length; return true; }
        public static ReadOnlySpan<char> String_op_Implicit(string value) { return MemoryExtensions.AsSpan(value); }
        public static string String_New(ReadOnlySpan<char> value) { return X(value); }
        public static string String_Concat(ReadOnlySpan<char> a, ReadOnlySpan<char> b) { return X(a) + X(b); }
        public static string String_Concat(ReadOnlySpan<char> a, ReadOnlySpan<char> b, ReadOnlySpan<char> c) { return X(a) + X(b) + X(c); }
        public static string String_Concat(ReadOnlySpan<char> a, ReadOnlySpan<char> b, ReadOnlySpan<char> c, ReadOnlySpan<char> d) { return X(a) + X(b) + X(c) + X(d); }
        public static void String_CopyTo(string s, Span<char> destination) { MemoryExtensions.AsSpan(s).CopyTo(destination); }
        public static bool String_TryCopyTo(string s, Span<char> destination) { return MemoryExtensions.AsSpan(s).TryCopyTo(destination); }
        public static string String_Create<S>(int length, S state, System.Buffers.SpanAction<char, S> action) { if (action == null) throw new ArgumentNullException("action"); if (length < 0) throw new ArgumentOutOfRangeException("length"); if (length == 0) return ""; var c = new char[length]; action(new Span<char>(c), state); return new string(c); }
        // the overloads with params ReadOnlySpan<T>, which a compiler takes from .NET 9 on
        public static string String_Concat(ReadOnlySpan<string> values) { return string.Concat(values.ToArray()); }
        public static string String_Concat(ReadOnlySpan<object> args) { return string.Concat(args.ToArray()); }
        public static string String_Join(string separator, ReadOnlySpan<string> value) { return string.Join(separator, value.ToArray()); }
        public static string String_Join(string separator, ReadOnlySpan<object> values) { return string.Join(separator, values.ToArray()); }
        public static string String_Join(char separator, ReadOnlySpan<string> value) { return string.Join(separator.ToString(), value.ToArray()); }
        public static string String_Join(char separator, ReadOnlySpan<object> values) { return string.Join(separator.ToString(), values.ToArray()); }
        public static string String_Format(string format, ReadOnlySpan<object> args) { return string.Format(format, args.ToArray()); }
        public static string String_Format(IFormatProvider provider, string format, ReadOnlySpan<object> args) { return string.Format(provider, format, args.ToArray()); }
        public static string[] String_Split(string s, ReadOnlySpan<char> separator) { return s.Split(separator.ToArray()); }
        public static StringBuilder StringBuilder_AppendJoin(StringBuilder b, string separator, ReadOnlySpan<string> values) { return b.Append(string.Join(separator, values.ToArray())); }
        public static StringBuilder StringBuilder_AppendJoin(StringBuilder b, string separator, ReadOnlySpan<object> values) { return b.Append(string.Join(separator, values.ToArray())); }
        public static StringBuilder StringBuilder_AppendJoin(StringBuilder b, char separator, ReadOnlySpan<string> values) { return b.Append(string.Join(separator.ToString(), values.ToArray())); }
        public static StringBuilder StringBuilder_AppendJoin(StringBuilder b, char separator, ReadOnlySpan<object> values) { return b.Append(string.Join(separator.ToString(), values.ToArray())); }
        public static StringBuilder StringBuilder_AppendFormat(StringBuilder b, string format, ReadOnlySpan<object> args) { return b.Append(string.Format(format, args.ToArray())); }
        public static StringBuilder StringBuilder_AppendFormat(StringBuilder b, IFormatProvider provider, string format, ReadOnlySpan<object> args) { return b.Append(string.Format(provider, format, args.ToArray())); }
        // Console.Write and WriteLine with a format
        public static void Console_WriteLine(string format, ReadOnlySpan<object> arg) { Console.WriteLine(string.Format(format, arg.ToArray())); }
        public static void Console_Write(string format, ReadOnlySpan<object> arg) { Console.Write(string.Format(format, arg.ToArray())); }
        static string Said(string format, object[] arg) { return arg == null ? string.Format(format, null, null) : string.Format(format, arg); }
        public static void Console_WriteLine(string format, object[] arg) { Console.WriteLine(Said(format, arg)); }
        public static void Console_Write(string format, object[] arg) { Console.Write(Said(format, arg)); }
        public static void Console_WriteLine(string format, object arg0) { Console.WriteLine(string.Format(format, arg0)); }
        public static void Console_Write(string format, object arg0) { Console.Write(string.Format(format, arg0)); }
        public static void Console_WriteLine(string format, object arg0, object arg1) { Console.WriteLine(string.Format(format, arg0, arg1)); }
        public static void Console_Write(string format, object arg0, object arg1) { Console.Write(string.Format(format, arg0, arg1)); }
        public static void Console_WriteLine(string format, object arg0, object arg1, object arg2) { Console.WriteLine(string.Format(format, arg0, arg1, arg2)); }
        public static void Console_Write(string format, object arg0, object arg1, object arg2) { Console.Write(string.Format(format, arg0, arg1, arg2)); }
        public static void Console_WriteLine(char[] buffer) { Console.WriteLine(new string(buffer)); }
        public static void Console_Write(char[] buffer) { Console.Write(new string(buffer)); }
        static string Part(char[] buffer, int index, int count)
        {
            if (buffer == null) throw new ArgumentNullException("buffer");
            if (index < 0) throw new ArgumentOutOfRangeException("index", (object)index, "index ('" + index + "') must be a non-negative value.");
            if (count < 0) throw new ArgumentOutOfRangeException("count", (object)count, "count ('" + count + "') must be a non-negative value.");
            if (buffer.Length - index < count) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
            return new string(buffer, index, count);
        }
        public static void Console_WriteLine(char[] buffer, int index, int count) { Console.WriteLine(Part(buffer, index, count)); }
        public static void Console_Write(char[] buffer, int index, int count) { Console.Write(Part(buffer, index, count)); }
        public static StringBuilder StringBuilder_Append(StringBuilder b, ReadOnlySpan<char> value) { return b.Append(X(value)); }
        public static StringBuilder StringBuilder_Insert(StringBuilder b, int index, ReadOnlySpan<char> value) { return b.Insert(index, X(value)); }
        public static string Encoding_GetString(Encoding e, ReadOnlySpan<byte> bytes) { return e.GetString(bytes.ToArray()); }
        public static int Encoding_GetByteCount(Encoding e, ReadOnlySpan<char> chars) { return e.GetByteCount(X(chars)); }
        public static int Encoding_GetBytes(Encoding e, ReadOnlySpan<char> chars, Span<byte> bytes) { var b = e.GetBytes(X(chars)); if (b.Length > bytes.Length) throw new ArgumentException("The output byte buffer is too small to contain the encoded data, encoding codepage '" + e.CodePage + "' and fallback '" + "System.Text.EncoderReplacementFallback" + "'.", "bytes"); new ReadOnlySpan<byte>(b).CopyTo(bytes); return b.Length; }
        public static string Convert_ToHexString(ReadOnlySpan<byte> bytes) { return Convert.ToHexString(bytes.ToArray()); }
        public static string Convert_ToBase64String(ReadOnlySpan<byte> bytes, Base64FormattingOptions options) { return Convert.ToBase64String(bytes.ToArray(), options); }
        public static T[] RuntimeHelpers_GetSubArray<T>(T[] array, Range range) { if (array == null) throw new ArgumentNullException("array"); var p = range.GetOffsetAndLength(array.Length); if (p.Item2 == 0) return Array.Empty<T>(); var b = new T[p.Item2]; Array.Copy(array, p.Item1, b, 0, b.Length); return b; }
        public static T Enum_Parse<T>(ReadOnlySpan<char> value) where T : struct { return Enum.Parse<T>(X(value)); }
        public static T Enum_Parse<T>(ReadOnlySpan<char> value, bool ignoreCase) where T : struct { return Enum.Parse<T>(X(value), ignoreCase); }
        public static bool Enum_TryParse<T>(ReadOnlySpan<char> value, out T result) where T : struct { return Enum.TryParse<T>(X(value), out result); }
        public static bool Enum_TryParse<T>(ReadOnlySpan<char> value, bool ignoreCase, out T result) where T : struct { return Enum.TryParse<T>(X(value), ignoreCase, out result); }
        public static bool Boolean_Parse(ReadOnlySpan<char> value) { return bool.Parse(X(value)); }
        public static bool Boolean_TryParse(ReadOnlySpan<char> value, out bool result) { return bool.TryParse(X(value), out result); }
        public static bool Boolean_TryFormat(ref bool v, Span<char> destination, out int charsWritten) { return Put(v.ToString(), destination, out charsWritten); }
        public static Guid Guid_Parse(ReadOnlySpan<char> value) { return Guid.Parse(X(value)); }
        public static bool Guid_TryParse(ReadOnlySpan<char> value, out Guid result) { return Guid.TryParse(X(value), out result); }
        public static bool Guid_TryFormat(ref Guid v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format) { return Put(v.ToString(F(format)), destination, out charsWritten); }
        public static DateTime DateTime_Parse(ReadOnlySpan<char> s, IFormatProvider provider, DateTimeStyles styles) { return DateTime.Parse(X(s), provider, styles); }
        public static bool DateTime_TryParse(ReadOnlySpan<char> s, out DateTime result) { return DateTime.TryParse(X(s), out result); }
        public static DateTime DateTime_ParseExact(ReadOnlySpan<char> s, ReadOnlySpan<char> format, IFormatProvider provider, DateTimeStyles style) { return DateTime.ParseExact(X(s), X(format), provider, style); }
        public static bool DateTime_TryParseExact(ReadOnlySpan<char> s, ReadOnlySpan<char> format, IFormatProvider provider, DateTimeStyles style, out DateTime result) { return DateTime.TryParseExact(X(s), X(format), provider, style, out result); }
        public static bool DateTime_TryFormat(ref DateTime v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static TimeSpan TimeSpan_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return TimeSpan.Parse(X(s), provider); }
        public static bool TimeSpan_TryParse(ReadOnlySpan<char> s, out TimeSpan result) { return TimeSpan.TryParse(X(s), out result); }
        public static bool TimeSpan_TryFormat(ref TimeSpan v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static int Int32_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return int.Parse(X(s), style, provider); }
        public static int Int32_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return int.Parse(X(s), provider); }
        public static bool Int32_TryParse(ReadOnlySpan<char> s, out int result) { return int.TryParse(X(s), out result); }
        public static bool Int32_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out int result) { return int.TryParse(X(s), style, provider, out result); }
        public static bool Int32_TryFormat(ref int v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static uint UInt32_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return uint.Parse(X(s), style, provider); }
        public static uint UInt32_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return uint.Parse(X(s), provider); }
        public static bool UInt32_TryParse(ReadOnlySpan<char> s, out uint result) { return uint.TryParse(X(s), out result); }
        public static bool UInt32_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out uint result) { return uint.TryParse(X(s), style, provider, out result); }
        public static bool UInt32_TryFormat(ref uint v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static long Int64_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return long.Parse(X(s), style, provider); }
        public static long Int64_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return long.Parse(X(s), provider); }
        public static bool Int64_TryParse(ReadOnlySpan<char> s, out long result) { return long.TryParse(X(s), out result); }
        public static bool Int64_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out long result) { return long.TryParse(X(s), style, provider, out result); }
        public static bool Int64_TryFormat(ref long v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static ulong UInt64_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return ulong.Parse(X(s), style, provider); }
        public static ulong UInt64_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return ulong.Parse(X(s), provider); }
        public static bool UInt64_TryParse(ReadOnlySpan<char> s, out ulong result) { return ulong.TryParse(X(s), out result); }
        public static bool UInt64_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out ulong result) { return ulong.TryParse(X(s), style, provider, out result); }
        public static bool UInt64_TryFormat(ref ulong v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static short Int16_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return short.Parse(X(s), style, provider); }
        public static short Int16_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return short.Parse(X(s), provider); }
        public static bool Int16_TryParse(ReadOnlySpan<char> s, out short result) { return short.TryParse(X(s), out result); }
        public static bool Int16_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out short result) { return short.TryParse(X(s), style, provider, out result); }
        public static bool Int16_TryFormat(ref short v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static ushort UInt16_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return ushort.Parse(X(s), style, provider); }
        public static ushort UInt16_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return ushort.Parse(X(s), provider); }
        public static bool UInt16_TryParse(ReadOnlySpan<char> s, out ushort result) { return ushort.TryParse(X(s), out result); }
        public static bool UInt16_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out ushort result) { return ushort.TryParse(X(s), style, provider, out result); }
        public static bool UInt16_TryFormat(ref ushort v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static byte Byte_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return byte.Parse(X(s), style, provider); }
        public static byte Byte_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return byte.Parse(X(s), provider); }
        public static bool Byte_TryParse(ReadOnlySpan<char> s, out byte result) { return byte.TryParse(X(s), out result); }
        public static bool Byte_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out byte result) { return byte.TryParse(X(s), style, provider, out result); }
        public static bool Byte_TryFormat(ref byte v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static sbyte SByte_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return sbyte.Parse(X(s), style, provider); }
        public static sbyte SByte_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return sbyte.Parse(X(s), provider); }
        public static bool SByte_TryParse(ReadOnlySpan<char> s, out sbyte result) { return sbyte.TryParse(X(s), out result); }
        public static bool SByte_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out sbyte result) { return sbyte.TryParse(X(s), style, provider, out result); }
        public static bool SByte_TryFormat(ref sbyte v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static double Double_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return double.Parse(X(s), style, provider); }
        public static double Double_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return double.Parse(X(s), provider); }
        public static bool Double_TryParse(ReadOnlySpan<char> s, out double result) { return double.TryParse(X(s), out result); }
        public static bool Double_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out double result) { return double.TryParse(X(s), style, provider, out result); }
        public static bool Double_TryFormat(ref double v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static float Single_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return float.Parse(X(s), style, provider); }
        public static float Single_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return float.Parse(X(s), provider); }
        public static bool Single_TryParse(ReadOnlySpan<char> s, out float result) { return float.TryParse(X(s), out result); }
        public static bool Single_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out float result) { return float.TryParse(X(s), style, provider, out result); }
        public static bool Single_TryFormat(ref float v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
        public static decimal Decimal_Parse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider) { return decimal.Parse(X(s), style, provider); }
        public static decimal Decimal_Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return decimal.Parse(X(s), provider); }
        public static bool Decimal_TryParse(ReadOnlySpan<char> s, out decimal result) { return decimal.TryParse(X(s), out result); }
        public static bool Decimal_TryParse(ReadOnlySpan<char> s, NumberStyles style, IFormatProvider provider, out decimal result) { return decimal.TryParse(X(s), style, provider, out result); }
        public static bool Decimal_TryFormat(ref decimal v, Span<char> destination, out int charsWritten, ReadOnlySpan<char> format, IFormatProvider provider) { return Put(v.ToString(F(format), provider), destination, out charsWritten); }
    }
}
