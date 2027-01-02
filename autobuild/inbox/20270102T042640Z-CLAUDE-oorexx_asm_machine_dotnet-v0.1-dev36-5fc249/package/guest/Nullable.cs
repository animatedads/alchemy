// Nullable.cs - Nullable<T> and the operators of LINQ on it, for the .NET chip (dev25).  What box, unbox.any and isinst do with a
// Nullable (ECMA-335 III.4.1, III.4.33, III.4.6) is done by the chip itself (CilCpu.cls, boxOf and nullableOf).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Collections.Generic;
using Alchemy;
namespace System
{
    public struct Nullable<T> where T : struct
    {
        readonly bool hasValue; internal T value;
        public Nullable(T value) { this.value = value; hasValue = true; }
        public bool HasValue { get { return hasValue; } }
        public T Value { get { if (!hasValue) throw new InvalidOperationException(Environment.Version.Major >= 11 ? "Cannot read the Value property of a Nullable object that has no value. Check HasValue before reading Value." : "Nullable object must have a value."); return value; } }
        public T GetValueOrDefault() { return value; }
        public T GetValueOrDefault(T defaultValue) { return hasValue ? value : defaultValue; }
        public override bool Equals(object other) { if (!hasValue) return other == null; if (other == null) return false; return value.Equals(other); }
        public override int GetHashCode() { return hasValue ? value.GetHashCode() : 0; }
        public override string ToString() { return hasValue ? value.ToString() : ""; }
        public static implicit operator Nullable<T>(T value) { return new Nullable<T>(value); }
        public static explicit operator T(Nullable<T> value) { return value.Value; }
    }
    public static class Nullable
    {
        public static int Compare<T>(Nullable<T> n1, Nullable<T> n2) where T : struct { if (n1.HasValue) return n2.HasValue ? Comparer<T>.Default.Compare(n1.value, n2.value) : 1; return n2.HasValue ? -1 : 0; }
        public static bool Equals<T>(Nullable<T> n1, Nullable<T> n2) where T : struct { if (n1.HasValue) return n2.HasValue && EqualityComparer<T>.Default.Equals(n1.value, n2.value); return !n2.HasValue; }
    }
}
