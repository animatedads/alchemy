// Helpers.cs - static members of the base library that a compiler or a careful program calls (dev32): ThrowIfNull and the like, the
// TimeSpan.From... with whole numbers of .NET 9.  The chip finds them by their name, as those of SpanMore (CilGenerics.cls, standIn).
// Measured on .NET 10 and 11 (csharp110.cs).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
namespace Alchemy
{
    public static partial class SpanMore
    {
        static string N(object v) { return v == null ? "null" : v.ToString(); }
        // the value as its text: the chip has no ActualValue, and asks no object for its text here
        static Exception Bad(string name, object v, string what) { return new ArgumentOutOfRangeException(name, v == null ? null : N(v), name + " ('" + N(v) + "') must " + what); }
        public static void ArgumentNullException_ThrowIfNull(object argument, string paramName) { if (argument == null) throw new ArgumentNullException(paramName); }
        public static void ArgumentException_ThrowIfNullOrEmpty(string argument, string paramName) { if (argument == null) throw new ArgumentNullException(paramName); if (argument.Length == 0) throw new ArgumentException("The value cannot be an empty string.", paramName); }
        public static void ArgumentException_ThrowIfNullOrWhiteSpace(string argument, string paramName) { if (argument == null) throw new ArgumentNullException(paramName); if (string.IsNullOrWhiteSpace(argument)) throw new ArgumentException("The value cannot be an empty string or composed entirely of whitespace.", paramName); }
        static bool Minus<T>(T v) { object o = v; if (o is double) return NumDouble.IsNegative((double)o); if (o is float) return NumSingle.IsNegative((float)o); return Comparer<T>.Default.Compare(v, default(T)) < 0; }
        static bool Nought<T>(T v) { return Comparer<T>.Default.Compare(v, default(T)) == 0; }
        public static void ArgumentOutOfRangeException_ThrowIfNegative<T>(T value, string paramName) { if (Minus(value)) throw Bad(paramName, value, "be a non-negative value."); }
        public static void ArgumentOutOfRangeException_ThrowIfNegativeOrZero<T>(T value, string paramName) { if (Minus(value) || Nought(value)) throw Bad(paramName, value, "be a non-negative and non-zero value."); }
        public static void ArgumentOutOfRangeException_ThrowIfZero<T>(T value, string paramName) { if (Nought(value)) throw Bad(paramName, value, "be a non-zero value."); }
        public static void ArgumentOutOfRangeException_ThrowIfEqual<T>(T value, T other, string paramName) { if (EqualityComparer<T>.Default.Equals(value, other)) throw Bad(paramName, value, "not be equal to '" + N(other) + "'."); }
        public static void ArgumentOutOfRangeException_ThrowIfNotEqual<T>(T value, T other, string paramName) { if (!EqualityComparer<T>.Default.Equals(value, other)) throw Bad(paramName, value, "be equal to '" + N(other) + "'."); }
        public static void ArgumentOutOfRangeException_ThrowIfGreaterThan<T>(T value, T other, string paramName) where T : IComparable<T> { if (value.CompareTo(other) > 0) throw Bad(paramName, value, "be less than or equal to '" + N(other) + "'."); }
        public static void ArgumentOutOfRangeException_ThrowIfGreaterThanOrEqual<T>(T value, T other, string paramName) where T : IComparable<T> { if (value.CompareTo(other) >= 0) throw Bad(paramName, value, "be less than '" + N(other) + "'."); }
        public static void ArgumentOutOfRangeException_ThrowIfLessThan<T>(T value, T other, string paramName) where T : IComparable<T> { if (value.CompareTo(other) < 0) throw Bad(paramName, value, "be greater than or equal to '" + N(other) + "'."); }
        public static void ArgumentOutOfRangeException_ThrowIfLessThanOrEqual<T>(T value, T other, string paramName) where T : IComparable<T> { if (value.CompareTo(other) <= 0) throw Bad(paramName, value, "be greater than '" + N(other) + "'."); }
        public static void ObjectDisposedException_ThrowIf(bool condition, object instance) { if (condition) throw new ObjectDisposedException(instance == null ? null : instance.GetType().FullName); }
        public static void ObjectDisposedException_ThrowIf(bool condition, Type type) { if (condition) throw new ObjectDisposedException(type == null ? null : type.FullName); }
        static TimeSpan Us(decimal microseconds) { if (microseconds > 922337203685477580m || microseconds < -922337203685477580m) throw new ArgumentOutOfRangeException(null, "TimeSpan overflowed because the duration is too long."); return new TimeSpan((long)microseconds * 10); }
        public static TimeSpan TimeSpan_FromDays(int days) { return Us(days * 86400000000m); }
        public static TimeSpan TimeSpan_FromDays(int days, int hours, long minutes, long seconds, long milliseconds, long microseconds) { return Us(days * 86400000000m + hours * 3600000000m + minutes * 60000000m + seconds * 1000000m + milliseconds * 1000m + microseconds); }
        public static TimeSpan TimeSpan_FromHours(int hours) { return Us(hours * 3600000000m); }
        public static TimeSpan TimeSpan_FromHours(int hours, long minutes, long seconds, long milliseconds, long microseconds) { return Us(hours * 3600000000m + minutes * 60000000m + seconds * 1000000m + milliseconds * 1000m + microseconds); }
        public static TimeSpan TimeSpan_FromMinutes(long minutes) { return Us(minutes * 60000000m); }
        public static TimeSpan TimeSpan_FromMinutes(long minutes, long seconds, long milliseconds, long microseconds) { return Us(minutes * 60000000m + seconds * 1000000m + milliseconds * 1000m + microseconds); }
        public static TimeSpan TimeSpan_FromSeconds(long seconds) { return Us(seconds * 1000000m); }
        public static TimeSpan TimeSpan_FromSeconds(long seconds, long milliseconds, long microseconds) { return Us(seconds * 1000000m + milliseconds * 1000m + microseconds); }
        public static TimeSpan TimeSpan_FromMilliseconds(long milliseconds) { return Us(milliseconds * 1000m); }
        public static TimeSpan TimeSpan_FromMilliseconds(long milliseconds, long microseconds) { return Us(milliseconds * 1000m + microseconds); }
        public static TimeSpan TimeSpan_FromMicroseconds(long microseconds) { return Us(microseconds); }
    }
}
namespace System.Runtime.InteropServices
{
    public readonly struct OSPlatform : IEquatable<OSPlatform>
    {
        readonly string n;
        OSPlatform(string n) { this.n = n; }
        public static OSPlatform FreeBSD { get { return new OSPlatform("FREEBSD"); } }
        public static OSPlatform Linux { get { return new OSPlatform("LINUX"); } }
        public static OSPlatform OSX { get { return new OSPlatform("OSX"); } }
        public static OSPlatform Windows { get { return new OSPlatform("WINDOWS"); } }
        public static OSPlatform Create(string osPlatform) { if (osPlatform == null) throw new ArgumentNullException("osPlatform"); if (osPlatform.Length == 0) throw new ArgumentException("The value cannot be an empty string.", "osPlatform"); return new OSPlatform(osPlatform); }
        public bool Equals(OSPlatform other) { return string.Equals(n, other.n, StringComparison.OrdinalIgnoreCase); }
        public override bool Equals(object obj) { return obj is OSPlatform && Equals((OSPlatform)obj); }
        public override int GetHashCode() { return n == null ? 0 : n.ToUpperInvariant().GetHashCode(); }
        public override string ToString() { return n ?? ""; }
        public static bool operator ==(OSPlatform left, OSPlatform right) { return left.Equals(right); }
        public static bool operator !=(OSPlatform left, OSPlatform right) { return !left.Equals(right); }
    }
    public static class RuntimeInformation
    {
        public static bool IsOSPlatform(OSPlatform osPlatform) { return osPlatform == (Alchemy.Kernel.Windows() ? OSPlatform.Windows : OSPlatform.Linux); }
    }
}
namespace System
{
    // Equal things give equal numbers; .NET has other numbers in every run, so no program can count on one
    public struct HashCode
    {
        int h;
        public void Add<T>(T value) { h = unchecked(h * 31 + Alchemy.Kernel.HashOf(value) + 17); }
        public void Add<T>(T value, System.Collections.Generic.IEqualityComparer<T> comparer) { h = unchecked(h * 31 + Alchemy.Kernel.HashOf(comparer, value) + 17); }
        public int ToHashCode() { return h; }
        public static int Combine<T1>(T1 v1) { var c = new HashCode(); c.Add(v1); return c.h; }
        public static int Combine<T1, T2>(T1 v1, T2 v2) { var c = new HashCode(); c.Add(v1); c.Add(v2); return c.h; }
        public static int Combine<T1, T2, T3>(T1 v1, T2 v2, T3 v3) { var c = new HashCode(); c.Add(v1); c.Add(v2); c.Add(v3); return c.h; }
        public static int Combine<T1, T2, T3, T4>(T1 v1, T2 v2, T3 v3, T4 v4) { var c = new HashCode(); c.Add(v1); c.Add(v2); c.Add(v3); c.Add(v4); return c.h; }
        public static int Combine<T1, T2, T3, T4, T5>(T1 v1, T2 v2, T3 v3, T4 v4, T5 v5) { var c = new HashCode(); c.Add(v1); c.Add(v2); c.Add(v3); c.Add(v4); c.Add(v5); return c.h; }
        public static int Combine<T1, T2, T3, T4, T5, T6>(T1 v1, T2 v2, T3 v3, T4 v4, T5 v5, T6 v6) { var c = new HashCode(); c.Add(v1); c.Add(v2); c.Add(v3); c.Add(v4); c.Add(v5); c.Add(v6); return c.h; }
        public static int Combine<T1, T2, T3, T4, T5, T6, T7>(T1 v1, T2 v2, T3 v3, T4 v4, T5 v5, T6 v6, T7 v7) { var c = new HashCode(); c.Add(v1); c.Add(v2); c.Add(v3); c.Add(v4); c.Add(v5); c.Add(v6); c.Add(v7); return c.h; }
        public static int Combine<T1, T2, T3, T4, T5, T6, T7, T8>(T1 v1, T2 v2, T3 v3, T4 v4, T5 v5, T6 v6, T7 v7, T8 v8) { var c = new HashCode(); c.Add(v1); c.Add(v2); c.Add(v3); c.Add(v4); c.Add(v5); c.Add(v6); c.Add(v7); c.Add(v8); return c.h; }
    }
}
namespace System.Threading
{
    // .NET 9: what lock takes in place of an object
    public sealed class Lock
    {
        readonly object gate = new object();
        static Exception Free() { return new SynchronizationLockException("The calling thread does not hold the lock."); }
        public bool IsHeldByCurrentThread { get { return Monitor.IsEntered(gate); } }
        public void Enter() { Monitor.Enter(gate); }
        public bool TryEnter() { return Monitor.TryEnter(gate); }
        public bool TryEnter(int millisecondsTimeout) { if (millisecondsTimeout < -1) throw new ArgumentOutOfRangeException("millisecondsTimeout", (object)millisecondsTimeout, "millisecondsTimeout ('" + millisecondsTimeout + "') must be greater than or equal to '-1'."); return Monitor.TryEnter(gate, millisecondsTimeout); }
        public bool TryEnter(TimeSpan timeout) { return Monitor.TryEnter(gate, timeout); }
        public void Exit() { if (!Monitor.IsEntered(gate)) throw Free(); Monitor.Exit(gate); }
        public Scope EnterScope() { Enter(); return new Scope(this); }
        public ref struct Scope { Lock l; internal Scope(Lock l) { this.l = l; } public void Dispose() { var x = l; if (x != null) { l = null; x.Exit(); } } }
    }
}
