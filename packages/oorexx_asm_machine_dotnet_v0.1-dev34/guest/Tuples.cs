// Tuples.cs - ValueTuple and Tuple of one to seven, for the .NET chip (oorexx_asm_machine_dotnet, dev24).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
// GetHashCode: .NET gives another number in every run of a program, so this one is as good as any of them.
using System.Collections.Generic;
namespace System
{
    public struct ValueTuple<T1> : IEquatable<ValueTuple<T1>>, IComparable<ValueTuple<T1>>, IComparable
    {
        public T1 Item1;
        public ValueTuple(T1 item1) { Item1 = item1; }
        public bool Equals(ValueTuple<T1> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1> && Equals((ValueTuple<T1>)obj); }
        public int CompareTo(ValueTuple<T1> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ")"; }
    }
    public class Tuple<T1> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } }
        public Tuple(T1 item1) { m_Item1 = item1; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ")"; }
    }
    public struct ValueTuple<T1, T2> : IEquatable<ValueTuple<T1, T2>>, IComparable<ValueTuple<T1, T2>>, IComparable
    {
        public T1 Item1; public T2 Item2;
        public ValueTuple(T1 item1, T2 item2) { Item1 = item1; Item2 = item2; }
        public bool Equals(ValueTuple<T1, T2> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1, T2> && Equals((ValueTuple<T1, T2>)obj); }
        public int CompareTo(ValueTuple<T1, T2> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1, T2>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ")"; }
    }
    public class Tuple<T1, T2> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } } readonly T2 m_Item2; public T2 Item2 { get { return m_Item2; } }
        public Tuple(T1 item1, T2 item2) { m_Item1 = item1; m_Item2 = item2; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1, T2>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1, T2>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ")"; }
    }
    public struct ValueTuple<T1, T2, T3> : IEquatable<ValueTuple<T1, T2, T3>>, IComparable<ValueTuple<T1, T2, T3>>, IComparable
    {
        public T1 Item1; public T2 Item2; public T3 Item3;
        public ValueTuple(T1 item1, T2 item2, T3 item3) { Item1 = item1; Item2 = item2; Item3 = item3; }
        public bool Equals(ValueTuple<T1, T2, T3> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1, T2, T3> && Equals((ValueTuple<T1, T2, T3>)obj); }
        public int CompareTo(ValueTuple<T1, T2, T3> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1, T2, T3>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ")"; }
    }
    public class Tuple<T1, T2, T3> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } } readonly T2 m_Item2; public T2 Item2 { get { return m_Item2; } } readonly T3 m_Item3; public T3 Item3 { get { return m_Item3; } }
        public Tuple(T1 item1, T2 item2, T3 item3) { m_Item1 = item1; m_Item2 = item2; m_Item3 = item3; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1, T2, T3>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1, T2, T3>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ")"; }
    }
    public struct ValueTuple<T1, T2, T3, T4> : IEquatable<ValueTuple<T1, T2, T3, T4>>, IComparable<ValueTuple<T1, T2, T3, T4>>, IComparable
    {
        public T1 Item1; public T2 Item2; public T3 Item3; public T4 Item4;
        public ValueTuple(T1 item1, T2 item2, T3 item3, T4 item4) { Item1 = item1; Item2 = item2; Item3 = item3; Item4 = item4; }
        public bool Equals(ValueTuple<T1, T2, T3, T4> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1, T2, T3, T4> && Equals((ValueTuple<T1, T2, T3, T4>)obj); }
        public int CompareTo(ValueTuple<T1, T2, T3, T4> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1, T2, T3, T4>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ")"; }
    }
    public class Tuple<T1, T2, T3, T4> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } } readonly T2 m_Item2; public T2 Item2 { get { return m_Item2; } } readonly T3 m_Item3; public T3 Item3 { get { return m_Item3; } } readonly T4 m_Item4; public T4 Item4 { get { return m_Item4; } }
        public Tuple(T1 item1, T2 item2, T3 item3, T4 item4) { m_Item1 = item1; m_Item2 = item2; m_Item3 = item3; m_Item4 = item4; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1, T2, T3, T4>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1, T2, T3, T4>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ")"; }
    }
    public struct ValueTuple<T1, T2, T3, T4, T5> : IEquatable<ValueTuple<T1, T2, T3, T4, T5>>, IComparable<ValueTuple<T1, T2, T3, T4, T5>>, IComparable
    {
        public T1 Item1; public T2 Item2; public T3 Item3; public T4 Item4; public T5 Item5;
        public ValueTuple(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5) { Item1 = item1; Item2 = item2; Item3 = item3; Item4 = item4; Item5 = item5; }
        public bool Equals(ValueTuple<T1, T2, T3, T4, T5> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4) && EqualityComparer<T5>.Default.Equals(Item5, other.Item5); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1, T2, T3, T4, T5> && Equals((ValueTuple<T1, T2, T3, T4, T5>)obj); }
        public int CompareTo(ValueTuple<T1, T2, T3, T4, T5> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; c = Comparer<T5>.Default.Compare(Item5, other.Item5); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1, T2, T3, T4, T5>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); h = h * 31 + Alchemy.Kernel.HashOf(Item5); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ", " + Alchemy.Kernel.Text(Item5) + ")"; }
    }
    public class Tuple<T1, T2, T3, T4, T5> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } } readonly T2 m_Item2; public T2 Item2 { get { return m_Item2; } } readonly T3 m_Item3; public T3 Item3 { get { return m_Item3; } } readonly T4 m_Item4; public T4 Item4 { get { return m_Item4; } } readonly T5 m_Item5; public T5 Item5 { get { return m_Item5; } }
        public Tuple(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5) { m_Item1 = item1; m_Item2 = item2; m_Item3 = item3; m_Item4 = item4; m_Item5 = item5; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1, T2, T3, T4, T5>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4) && EqualityComparer<T5>.Default.Equals(Item5, other.Item5); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1, T2, T3, T4, T5>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; c = Comparer<T5>.Default.Compare(Item5, other.Item5); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); h = h * 31 + Alchemy.Kernel.HashOf(Item5); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ", " + Alchemy.Kernel.Text(Item5) + ")"; }
    }
    public struct ValueTuple<T1, T2, T3, T4, T5, T6> : IEquatable<ValueTuple<T1, T2, T3, T4, T5, T6>>, IComparable<ValueTuple<T1, T2, T3, T4, T5, T6>>, IComparable
    {
        public T1 Item1; public T2 Item2; public T3 Item3; public T4 Item4; public T5 Item5; public T6 Item6;
        public ValueTuple(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5, T6 item6) { Item1 = item1; Item2 = item2; Item3 = item3; Item4 = item4; Item5 = item5; Item6 = item6; }
        public bool Equals(ValueTuple<T1, T2, T3, T4, T5, T6> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4) && EqualityComparer<T5>.Default.Equals(Item5, other.Item5) && EqualityComparer<T6>.Default.Equals(Item6, other.Item6); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1, T2, T3, T4, T5, T6> && Equals((ValueTuple<T1, T2, T3, T4, T5, T6>)obj); }
        public int CompareTo(ValueTuple<T1, T2, T3, T4, T5, T6> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; c = Comparer<T5>.Default.Compare(Item5, other.Item5); if (c != 0) return c; c = Comparer<T6>.Default.Compare(Item6, other.Item6); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1, T2, T3, T4, T5, T6>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); h = h * 31 + Alchemy.Kernel.HashOf(Item5); h = h * 31 + Alchemy.Kernel.HashOf(Item6); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ", " + Alchemy.Kernel.Text(Item5) + ", " + Alchemy.Kernel.Text(Item6) + ")"; }
    }
    public class Tuple<T1, T2, T3, T4, T5, T6> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } } readonly T2 m_Item2; public T2 Item2 { get { return m_Item2; } } readonly T3 m_Item3; public T3 Item3 { get { return m_Item3; } } readonly T4 m_Item4; public T4 Item4 { get { return m_Item4; } } readonly T5 m_Item5; public T5 Item5 { get { return m_Item5; } } readonly T6 m_Item6; public T6 Item6 { get { return m_Item6; } }
        public Tuple(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5, T6 item6) { m_Item1 = item1; m_Item2 = item2; m_Item3 = item3; m_Item4 = item4; m_Item5 = item5; m_Item6 = item6; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1, T2, T3, T4, T5, T6>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4) && EqualityComparer<T5>.Default.Equals(Item5, other.Item5) && EqualityComparer<T6>.Default.Equals(Item6, other.Item6); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1, T2, T3, T4, T5, T6>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; c = Comparer<T5>.Default.Compare(Item5, other.Item5); if (c != 0) return c; c = Comparer<T6>.Default.Compare(Item6, other.Item6); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); h = h * 31 + Alchemy.Kernel.HashOf(Item5); h = h * 31 + Alchemy.Kernel.HashOf(Item6); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ", " + Alchemy.Kernel.Text(Item5) + ", " + Alchemy.Kernel.Text(Item6) + ")"; }
    }
    public struct ValueTuple<T1, T2, T3, T4, T5, T6, T7> : IEquatable<ValueTuple<T1, T2, T3, T4, T5, T6, T7>>, IComparable<ValueTuple<T1, T2, T3, T4, T5, T6, T7>>, IComparable
    {
        public T1 Item1; public T2 Item2; public T3 Item3; public T4 Item4; public T5 Item5; public T6 Item6; public T7 Item7;
        public ValueTuple(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5, T6 item6, T7 item7) { Item1 = item1; Item2 = item2; Item3 = item3; Item4 = item4; Item5 = item5; Item6 = item6; Item7 = item7; }
        public bool Equals(ValueTuple<T1, T2, T3, T4, T5, T6, T7> other) { return EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4) && EqualityComparer<T5>.Default.Equals(Item5, other.Item5) && EqualityComparer<T6>.Default.Equals(Item6, other.Item6) && EqualityComparer<T7>.Default.Equals(Item7, other.Item7); }
        public override bool Equals(object obj) { return obj is ValueTuple<T1, T2, T3, T4, T5, T6, T7> && Equals((ValueTuple<T1, T2, T3, T4, T5, T6, T7>)obj); }
        public int CompareTo(ValueTuple<T1, T2, T3, T4, T5, T6, T7> other) { int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; c = Comparer<T5>.Default.Compare(Item5, other.Item5); if (c != 0) return c; c = Comparer<T6>.Default.Compare(Item6, other.Item6); if (c != 0) return c; c = Comparer<T7>.Default.Compare(Item7, other.Item7); if (c != 0) return c; return 0; }
        int IComparable.CompareTo(object other) { if (other == null) return 1; return CompareTo((ValueTuple<T1, T2, T3, T4, T5, T6, T7>)other); }
        public override int GetHashCode() { int h = 17; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); h = h * 31 + Alchemy.Kernel.HashOf(Item5); h = h * 31 + Alchemy.Kernel.HashOf(Item6); h = h * 31 + Alchemy.Kernel.HashOf(Item7); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ", " + Alchemy.Kernel.Text(Item5) + ", " + Alchemy.Kernel.Text(Item6) + ", " + Alchemy.Kernel.Text(Item7) + ")"; }
    }
    public class Tuple<T1, T2, T3, T4, T5, T6, T7> : IComparable
    {
        readonly T1 m_Item1; public T1 Item1 { get { return m_Item1; } } readonly T2 m_Item2; public T2 Item2 { get { return m_Item2; } } readonly T3 m_Item3; public T3 Item3 { get { return m_Item3; } } readonly T4 m_Item4; public T4 Item4 { get { return m_Item4; } } readonly T5 m_Item5; public T5 Item5 { get { return m_Item5; } } readonly T6 m_Item6; public T6 Item6 { get { return m_Item6; } } readonly T7 m_Item7; public T7 Item7 { get { return m_Item7; } }
        public Tuple(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5, T6 item6, T7 item7) { m_Item1 = item1; m_Item2 = item2; m_Item3 = item3; m_Item4 = item4; m_Item5 = item5; m_Item6 = item6; m_Item7 = item7; }
        public override bool Equals(object obj) { var other = obj as Tuple<T1, T2, T3, T4, T5, T6, T7>; return other != null && EqualityComparer<T1>.Default.Equals(Item1, other.Item1) && EqualityComparer<T2>.Default.Equals(Item2, other.Item2) && EqualityComparer<T3>.Default.Equals(Item3, other.Item3) && EqualityComparer<T4>.Default.Equals(Item4, other.Item4) && EqualityComparer<T5>.Default.Equals(Item5, other.Item5) && EqualityComparer<T6>.Default.Equals(Item6, other.Item6) && EqualityComparer<T7>.Default.Equals(Item7, other.Item7); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; var other = (Tuple<T1, T2, T3, T4, T5, T6, T7>)obj; int c; c = Comparer<T1>.Default.Compare(Item1, other.Item1); if (c != 0) return c; c = Comparer<T2>.Default.Compare(Item2, other.Item2); if (c != 0) return c; c = Comparer<T3>.Default.Compare(Item3, other.Item3); if (c != 0) return c; c = Comparer<T4>.Default.Compare(Item4, other.Item4); if (c != 0) return c; c = Comparer<T5>.Default.Compare(Item5, other.Item5); if (c != 0) return c; c = Comparer<T6>.Default.Compare(Item6, other.Item6); if (c != 0) return c; c = Comparer<T7>.Default.Compare(Item7, other.Item7); if (c != 0) return c; return 0; }
        public override int GetHashCode() { int h = 19; h = h * 31 + Alchemy.Kernel.HashOf(Item1); h = h * 31 + Alchemy.Kernel.HashOf(Item2); h = h * 31 + Alchemy.Kernel.HashOf(Item3); h = h * 31 + Alchemy.Kernel.HashOf(Item4); h = h * 31 + Alchemy.Kernel.HashOf(Item5); h = h * 31 + Alchemy.Kernel.HashOf(Item6); h = h * 31 + Alchemy.Kernel.HashOf(Item7); return h; }
        public override string ToString() { return "(" + Alchemy.Kernel.Text(Item1) + ", " + Alchemy.Kernel.Text(Item2) + ", " + Alchemy.Kernel.Text(Item3) + ", " + Alchemy.Kernel.Text(Item4) + ", " + Alchemy.Kernel.Text(Item5) + ", " + Alchemy.Kernel.Text(Item6) + ", " + Alchemy.Kernel.Text(Item7) + ")"; }
    }
    public static class Tuple
    {
        public static Tuple<T1> Create<T1>(T1 item1) { return new Tuple<T1>(item1); }
        public static Tuple<T1, T2> Create<T1, T2>(T1 item1, T2 item2) { return new Tuple<T1, T2>(item1, item2); }
        public static Tuple<T1, T2, T3> Create<T1, T2, T3>(T1 item1, T2 item2, T3 item3) { return new Tuple<T1, T2, T3>(item1, item2, item3); }
        public static Tuple<T1, T2, T3, T4> Create<T1, T2, T3, T4>(T1 item1, T2 item2, T3 item3, T4 item4) { return new Tuple<T1, T2, T3, T4>(item1, item2, item3, item4); }
        public static Tuple<T1, T2, T3, T4, T5> Create<T1, T2, T3, T4, T5>(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5) { return new Tuple<T1, T2, T3, T4, T5>(item1, item2, item3, item4, item5); }
        public static Tuple<T1, T2, T3, T4, T5, T6> Create<T1, T2, T3, T4, T5, T6>(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5, T6 item6) { return new Tuple<T1, T2, T3, T4, T5, T6>(item1, item2, item3, item4, item5, item6); }
        public static Tuple<T1, T2, T3, T4, T5, T6, T7> Create<T1, T2, T3, T4, T5, T6, T7>(T1 item1, T2 item2, T3 item3, T4 item4, T5 item5, T6 item6, T7 item7) { return new Tuple<T1, T2, T3, T4, T5, T6, T7>(item1, item2, item3, item4, item5, item6, item7); }
    }
}
