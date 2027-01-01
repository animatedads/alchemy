// Grids.cs - arrays with two to four dimensions, int[,] (dev32).  The chip has such an array as an object of Alchemy.Grid2<T> and so on: one
// array with all elements, the last index running fastest, and the lengths.  Nothing of a program sees the name: CilImage makes it of
// the type in the file, and cilRuntimeName gives System.Int32[,] back.  Measured on .NET 8 to 11 (csharp115.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
namespace Alchemy
{
    public abstract class Grid<T> : IEnumerable, ICloneable, ICollection
    {
        internal T[] a; internal int[] n;
        internal static Exception Off() { return new IndexOutOfRangeException(); }
        internal void Make(int[] lengths) { long k = 1; foreach (int x in lengths) { if (x < 0) throw new OverflowException(); k *= x; } if (k > int.MaxValue) throw new OutOfMemoryException("Array dimensions exceeded supported range."); n = lengths; a = new T[(int)k]; }
        public int Length { get { return a.Length; } }
        public long LongLength { get { return a.Length; } }
        public int Rank { get { return n.Length; } }
        int Dim(int d) { if ((uint)d >= (uint)n.Length) throw new IndexOutOfRangeException("Array does not have that many dimensions."); return n[d]; }
        public int GetLength(int dimension) { return Dim(dimension); }
        public long GetLongLength(int dimension) { return Dim(dimension); }
        public int GetLowerBound(int dimension) { Dim(dimension); return 0; }
        public int GetUpperBound(int dimension) { return Dim(dimension) - 1; }
        public bool IsFixedSize { get { return true; } }
        public bool IsReadOnly { get { return false; } }
        public bool IsSynchronized { get { return false; } }
        public object SyncRoot { get { return this; } }
        int ICollection.Count { get { return a.Length; } }
        public void CopyTo(Array array, int index) { throw new RankException("Only single dimensional arrays are supported for the requested action."); }
        public void Initialize() { }
        int Place(int[] i) { if (i.Length != n.Length) throw new ArgumentException("Indices length does not match the array rank."); int k = 0; for (int d = 0; d < n.Length; d++) { if ((uint)i[d] >= (uint)n[d]) throw Off(); k = k * n[d] + i[d]; } return k; }
        int Places(params int[] i) { if (i.Length != n.Length) throw new ArgumentException(i.Length == 1 ? "Array was not a one-dimensional array." : i.Length == 2 ? "Array was not a two-dimensional array." : "Array was not a three-dimensional array."); return Place(i); }
        void Put(int k, object v) { if (v == null) { a[k] = default(T); return; } if (!(v is T)) throw new InvalidCastException("Object cannot be stored in an array of this type."); a[k] = (T)v; }
        public object GetValue(params int[] indices) { if (indices == null) throw new ArgumentNullException("indices"); return a[Place(indices)]; }
        public object GetValue(int index) { return a[Places(index)]; }
        public object GetValue(int index1, int index2) { return a[Places(index1, index2)]; }
        public object GetValue(int index1, int index2, int index3) { return a[Places(index1, index2, index3)]; }
        public void SetValue(object value, params int[] indices) { if (indices == null) throw new ArgumentNullException("indices"); Put(Place(indices), value); }
        public void SetValue(object value, int index) { Put(Places(index), value); }
        public void SetValue(object value, int index1, int index2) { Put(Places(index1, index2), value); }
        public void SetValue(object value, int index1, int index2, int index3) { Put(Places(index1, index2, index3), value); }
        protected abstract Grid<T> Empty();
        public object Clone() { var g = Empty(); g.n = n; g.a = (T[])a.Clone(); return g; }
        public IEnumerator GetEnumerator() { return a.GetEnumerator(); }
    }
    public sealed class Grid2<T> : Grid<T>
    {
        int n0, n1;
        Grid2() { }
        public Grid2(int i0, int i1) { Make(new int[] { i0, i1 }); n0 = i0; n1 = i1; }
        protected override Grid<T> Empty() { var g = new Grid2<T>(); g.n0 = n0; g.n1 = n1; return g; }
        public T Get(int i0, int i1) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1) throw Off(); return a[(i0) * n1 + i1]; }
        public void Set(int i0, int i1, T v) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1) throw Off(); a[(i0) * n1 + i1] = v; }
        public ref T Address(int i0, int i1) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1) throw Off(); return ref a[(i0) * n1 + i1]; }
    }
    public sealed class Grid3<T> : Grid<T>
    {
        int n0, n1, n2;
        Grid3() { }
        public Grid3(int i0, int i1, int i2) { Make(new int[] { i0, i1, i2 }); n0 = i0; n1 = i1; n2 = i2; }
        protected override Grid<T> Empty() { var g = new Grid3<T>(); g.n0 = n0; g.n1 = n1; g.n2 = n2; return g; }
        public T Get(int i0, int i1, int i2) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1 || (uint)i2 >= (uint)n2) throw Off(); return a[((i0) * n1 + i1) * n2 + i2]; }
        public void Set(int i0, int i1, int i2, T v) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1 || (uint)i2 >= (uint)n2) throw Off(); a[((i0) * n1 + i1) * n2 + i2] = v; }
        public ref T Address(int i0, int i1, int i2) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1 || (uint)i2 >= (uint)n2) throw Off(); return ref a[((i0) * n1 + i1) * n2 + i2]; }
    }
    public sealed class Grid4<T> : Grid<T>
    {
        int n0, n1, n2, n3;
        Grid4() { }
        public Grid4(int i0, int i1, int i2, int i3) { Make(new int[] { i0, i1, i2, i3 }); n0 = i0; n1 = i1; n2 = i2; n3 = i3; }
        protected override Grid<T> Empty() { var g = new Grid4<T>(); g.n0 = n0; g.n1 = n1; g.n2 = n2; g.n3 = n3; return g; }
        public T Get(int i0, int i1, int i2, int i3) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1 || (uint)i2 >= (uint)n2 || (uint)i3 >= (uint)n3) throw Off(); return a[(((i0) * n1 + i1) * n2 + i2) * n3 + i3]; }
        public void Set(int i0, int i1, int i2, int i3, T v) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1 || (uint)i2 >= (uint)n2 || (uint)i3 >= (uint)n3) throw Off(); a[(((i0) * n1 + i1) * n2 + i2) * n3 + i3] = v; }
        public ref T Address(int i0, int i1, int i2, int i3) { if ((uint)i0 >= (uint)n0 || (uint)i1 >= (uint)n1 || (uint)i2 >= (uint)n2 || (uint)i3 >= (uint)n3) throw Off(); return ref a[(((i0) * n1 + i1) * n2 + i2) * n3 + i3]; }
    }
}
