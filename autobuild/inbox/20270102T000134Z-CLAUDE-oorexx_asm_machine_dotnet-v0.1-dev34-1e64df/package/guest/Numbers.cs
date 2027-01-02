// Numbers.cs - what a type parameter with INumber<T>, IBinaryInteger<T>, IFloatingPoint<T> and the like can ask of a number of the base
// library (dev32): X.Zero, a + b, X.CreateChecked(v).  One class for each type, Alchemy.NumInt32 and so on; the chip finds the member
// by its name (CilCpu.cls, staticVirtual).  Written by a script from one pattern.  Measured on .NET 10 and 11 (csharp111.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Globalization;
namespace Alchemy
{
    public static class NumInt32
    {
        public static int op_Addition(int a, int b) { return unchecked((int)(a + b)); }
        public static int op_CheckedAddition(int a, int b) { return checked((int)(a + b)); }
        public static int op_Subtraction(int a, int b) { return unchecked((int)(a - b)); }
        public static int op_CheckedSubtraction(int a, int b) { return checked((int)(a - b)); }
        public static int op_Multiply(int a, int b) { return unchecked((int)(a * b)); }
        public static int op_CheckedMultiply(int a, int b) { return checked((int)(a * b)); }
        public static int op_Division(int a, int b) { return unchecked((int)(a / b)); }
        public static int op_CheckedDivision(int a, int b) { return checked((int)(a / b)); }
        public static int op_Modulus(int a, int b) { return (int)(a % b); }
        public static int op_UnaryNegation(int a) { return unchecked((int)(-a)); }
        public static int op_CheckedUnaryNegation(int a) { return checked((int)(-a)); }
        public static int op_UnaryPlus(int a) { return a; }
        public static int op_Increment(int a) { return unchecked((int)(a + 1)); }
        public static int op_CheckedIncrement(int a) { return checked((int)(a + 1)); }
        public static int op_Decrement(int a) { return unchecked((int)(a - 1)); }
        public static int op_CheckedDecrement(int a) { return checked((int)(a - 1)); }
        public static bool op_LessThan(int a, int b) { return a < b; }
        public static bool op_LessThanOrEqual(int a, int b) { return a <= b; }
        public static bool op_GreaterThan(int a, int b) { return a > b; }
        public static bool op_GreaterThanOrEqual(int a, int b) { return a >= b; }
        public static bool op_Equality(int a, int b) { return a == b; }
        public static bool op_Inequality(int a, int b) { return a != b; }
        public static int get_Zero() { return (int)0; }
        public static int get_One() { return (int)1; }
        public static int get_AdditiveIdentity() { return (int)0; }
        public static int get_MultiplicativeIdentity() { return (int)1; }
        public static int get_NegativeOne() { return -1; }
        public static int get_Radix() { return 2; }
        public static int get_MinValue() { return int.MinValue; }
        public static int get_MaxValue() { return int.MaxValue; }
        public static int Abs(int a) { return Math.Abs(a); }
        public static int Max(int a, int b) { return Math.Max(a, b); }
        public static int MaxNumber(int a, int b) { return Math.Max(a, b); }
        public static int Min(int a, int b) { return Math.Min(a, b); }
        public static int MinNumber(int a, int b) { return Math.Min(a, b); }
        public static int Sign(int a) { return Math.Sign(a); }
        public static int Clamp(int v, int min, int max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(int a) { return a < 0; }
        public static bool IsPositive(int a) { return !IsNegative(a); }
        public static bool IsZero(int a) { return a == 0; }
        public static bool IsNaN(int a) { return false; }
        public static bool IsInfinity(int a) { return false; }
        public static bool IsPositiveInfinity(int a) { return false; }
        public static bool IsNegativeInfinity(int a) { return false; }
        public static bool IsFinite(int a) { return true; }
        public static bool IsInteger(int a) { return true; }
        public static bool IsEvenInteger(int a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(int a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(int a) { return !IsNaN(a); }
        public static int Parse(string s, IFormatProvider p) { return int.Parse(s, p); }
        public static int Parse(string s, NumberStyles st, IFormatProvider p) { return int.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out int r) { return int.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out int r) { return int.TryParse(s, st, p, out r); }
        public static int Parse(ReadOnlySpan<char> s, IFormatProvider p) { return int.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out int r) { return int.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static int op_BitwiseAnd(int a, int b) { return (int)(a & b); }
        public static int op_BitwiseOr(int a, int b) { return (int)(a | b); }
        public static int op_ExclusiveOr(int a, int b) { return (int)(a ^ b); }
        public static int op_OnesComplement(int a) { return unchecked((int)~a); }
        public static int op_LeftShift(int a, int n) { return unchecked((int)(a << (n & 31))); }
        public static int op_RightShift(int a, int n) { return (int)(a >> (n & 31)); }
        public static int op_UnsignedRightShift(int a, int n) { return unchecked((int)((uint)a >> (n & 31))); }
        public static int PopCount(int a) { uint x = unchecked((uint)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (int)n; }
        public static int LeadingZeroCount(int a) { uint x = unchecked((uint)a); int n = 32; while (x != 0) { n--; x >>= 1; } return (int)n; }
        public static int TrailingZeroCount(int a) { if (a == 0) return (int)32; uint x = unchecked((uint)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (int)n; }
        public static int Log2(int a) { if (a < 0) throw new ArgumentOutOfRangeException("value", "Non-negative number required."); int n = 0; while (a > 1) { n++; a >>= 1; } return (int)n; }
        public static bool IsPow2(int a) { return a > 0 && (a & (a - 1)) == 0; }
        public static int RotateLeft(int a, int n) { n &= 31; uint x = unchecked((uint)a); return unchecked((int)(x << n | x >> (32 - n & 31))); }
        public static int RotateRight(int a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<int, int> DivRem(int a, int b) { int q = (int)(a / b); return new ValueTuple<int, int>(q, (int)(a - q * b)); }
        public static int GetByteCount(int a) { return 4; }
        public static int CreateChecked<O>(O v) { object o = v; if (o is int) return checked((int)(int)o); if (o is uint) return checked((int)(uint)o); if (o is long) return checked((int)(long)o); if (o is ulong) return checked((int)(ulong)o); if (o is short) return checked((int)(short)o); if (o is ushort) return checked((int)(ushort)o); if (o is byte) return checked((int)(byte)o); if (o is sbyte) return checked((int)(sbyte)o); if (o is char) return checked((int)(char)o); if (o is double) return checked((int)(double)o); if (o is float) return checked((int)(float)o); if (o is decimal) return checked((int)(decimal)o); throw new NotSupportedException(); }
        public static int CreateSaturating<O>(O v) { object o = v; if (o is int) return (int)o; if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static int Near(decimal d) { return d < int.MinValue ? int.MinValue : d > int.MaxValue ? int.MaxValue : (int)d; }
        static int Near(double d) { return d != d ? (int)0 : d <= (double)int.MinValue ? int.MinValue : d >= (double)int.MaxValue ? int.MaxValue : (int)d; }
        public static int CreateTruncating<O>(O v) { object o = v; if (o is int) return (int)o; if (o is uint) return unchecked((int)(uint)o); if (o is long) return unchecked((int)(long)o); if (o is ulong) return unchecked((int)(ulong)o); if (o is short) return unchecked((int)(short)o); if (o is ushort) return unchecked((int)(ushort)o); if (o is byte) return unchecked((int)(byte)o); if (o is sbyte) return unchecked((int)(sbyte)o); if (o is char) return unchecked((int)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumUInt32
    {
        public static uint op_Addition(uint a, uint b) { return unchecked((uint)(a + b)); }
        public static uint op_CheckedAddition(uint a, uint b) { return checked((uint)(a + b)); }
        public static uint op_Subtraction(uint a, uint b) { return unchecked((uint)(a - b)); }
        public static uint op_CheckedSubtraction(uint a, uint b) { return checked((uint)(a - b)); }
        public static uint op_Multiply(uint a, uint b) { return unchecked((uint)(a * b)); }
        public static uint op_CheckedMultiply(uint a, uint b) { return checked((uint)(a * b)); }
        public static uint op_Division(uint a, uint b) { return unchecked((uint)(a / b)); }
        public static uint op_CheckedDivision(uint a, uint b) { return checked((uint)(a / b)); }
        public static uint op_Modulus(uint a, uint b) { return (uint)(a % b); }
        public static uint op_UnaryNegation(uint a) { return unchecked((uint)(-a)); }
        public static uint op_CheckedUnaryNegation(uint a) { return checked((uint)(-a)); }
        public static uint op_UnaryPlus(uint a) { return a; }
        public static uint op_Increment(uint a) { return unchecked((uint)(a + 1)); }
        public static uint op_CheckedIncrement(uint a) { return checked((uint)(a + 1)); }
        public static uint op_Decrement(uint a) { return unchecked((uint)(a - 1)); }
        public static uint op_CheckedDecrement(uint a) { return checked((uint)(a - 1)); }
        public static bool op_LessThan(uint a, uint b) { return a < b; }
        public static bool op_LessThanOrEqual(uint a, uint b) { return a <= b; }
        public static bool op_GreaterThan(uint a, uint b) { return a > b; }
        public static bool op_GreaterThanOrEqual(uint a, uint b) { return a >= b; }
        public static bool op_Equality(uint a, uint b) { return a == b; }
        public static bool op_Inequality(uint a, uint b) { return a != b; }
        public static uint get_Zero() { return (uint)0; }
        public static uint get_One() { return (uint)1; }
        public static uint get_AdditiveIdentity() { return (uint)0; }
        public static uint get_MultiplicativeIdentity() { return (uint)1; }
        public static int get_Radix() { return 2; }
        public static uint get_MinValue() { return uint.MinValue; }
        public static uint get_MaxValue() { return uint.MaxValue; }
        public static uint Abs(uint a) { return a; }
        public static uint Max(uint a, uint b) { return Math.Max(a, b); }
        public static uint MaxNumber(uint a, uint b) { return Math.Max(a, b); }
        public static uint Min(uint a, uint b) { return Math.Min(a, b); }
        public static uint MinNumber(uint a, uint b) { return Math.Min(a, b); }
        public static int Sign(uint a) { return a == 0 ? 0 : 1; }
        public static uint Clamp(uint v, uint min, uint max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(uint a) { return false; }
        public static bool IsPositive(uint a) { return !IsNegative(a); }
        public static bool IsZero(uint a) { return a == 0; }
        public static bool IsNaN(uint a) { return false; }
        public static bool IsInfinity(uint a) { return false; }
        public static bool IsPositiveInfinity(uint a) { return false; }
        public static bool IsNegativeInfinity(uint a) { return false; }
        public static bool IsFinite(uint a) { return true; }
        public static bool IsInteger(uint a) { return true; }
        public static bool IsEvenInteger(uint a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(uint a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(uint a) { return !IsNaN(a); }
        public static uint Parse(string s, IFormatProvider p) { return uint.Parse(s, p); }
        public static uint Parse(string s, NumberStyles st, IFormatProvider p) { return uint.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out uint r) { return uint.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out uint r) { return uint.TryParse(s, st, p, out r); }
        public static uint Parse(ReadOnlySpan<char> s, IFormatProvider p) { return uint.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out uint r) { return uint.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static uint op_BitwiseAnd(uint a, uint b) { return (uint)(a & b); }
        public static uint op_BitwiseOr(uint a, uint b) { return (uint)(a | b); }
        public static uint op_ExclusiveOr(uint a, uint b) { return (uint)(a ^ b); }
        public static uint op_OnesComplement(uint a) { return unchecked((uint)~a); }
        public static uint op_LeftShift(uint a, int n) { return unchecked((uint)(a << (n & 31))); }
        public static uint op_RightShift(uint a, int n) { return (uint)(a >> (n & 31)); }
        public static uint op_UnsignedRightShift(uint a, int n) { return unchecked((uint)((uint)a >> (n & 31))); }
        public static uint PopCount(uint a) { uint x = unchecked((uint)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (uint)n; }
        public static uint LeadingZeroCount(uint a) { uint x = unchecked((uint)a); int n = 32; while (x != 0) { n--; x >>= 1; } return (uint)n; }
        public static uint TrailingZeroCount(uint a) { if (a == 0) return (uint)32; uint x = unchecked((uint)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (uint)n; }
        public static uint Log2(uint a) { int n = 0; while (a > 1) { n++; a >>= 1; } return (uint)n; }
        public static bool IsPow2(uint a) { return a > 0 && (a & (a - 1)) == 0; }
        public static uint RotateLeft(uint a, int n) { n &= 31; uint x = unchecked((uint)a); return unchecked((uint)(x << n | x >> (32 - n & 31))); }
        public static uint RotateRight(uint a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<uint, uint> DivRem(uint a, uint b) { uint q = (uint)(a / b); return new ValueTuple<uint, uint>(q, (uint)(a - q * b)); }
        public static int GetByteCount(uint a) { return 4; }
        public static uint CreateChecked<O>(O v) { object o = v; if (o is int) return checked((uint)(int)o); if (o is uint) return checked((uint)(uint)o); if (o is long) return checked((uint)(long)o); if (o is ulong) return checked((uint)(ulong)o); if (o is short) return checked((uint)(short)o); if (o is ushort) return checked((uint)(ushort)o); if (o is byte) return checked((uint)(byte)o); if (o is sbyte) return checked((uint)(sbyte)o); if (o is char) return checked((uint)(char)o); if (o is double) return checked((uint)(double)o); if (o is float) return checked((uint)(float)o); if (o is decimal) return checked((uint)(decimal)o); throw new NotSupportedException(); }
        public static uint CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return (uint)o; if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static uint Near(decimal d) { return d < uint.MinValue ? uint.MinValue : d > uint.MaxValue ? uint.MaxValue : (uint)d; }
        static uint Near(double d) { return d != d ? (uint)0 : d <= (double)uint.MinValue ? uint.MinValue : d >= (double)uint.MaxValue ? uint.MaxValue : (uint)d; }
        public static uint CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((uint)(int)o); if (o is uint) return (uint)o; if (o is long) return unchecked((uint)(long)o); if (o is ulong) return unchecked((uint)(ulong)o); if (o is short) return unchecked((uint)(short)o); if (o is ushort) return unchecked((uint)(ushort)o); if (o is byte) return unchecked((uint)(byte)o); if (o is sbyte) return unchecked((uint)(sbyte)o); if (o is char) return unchecked((uint)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumInt64
    {
        public static long op_Addition(long a, long b) { return unchecked((long)(a + b)); }
        public static long op_CheckedAddition(long a, long b) { return checked((long)(a + b)); }
        public static long op_Subtraction(long a, long b) { return unchecked((long)(a - b)); }
        public static long op_CheckedSubtraction(long a, long b) { return checked((long)(a - b)); }
        public static long op_Multiply(long a, long b) { return unchecked((long)(a * b)); }
        public static long op_CheckedMultiply(long a, long b) { return checked((long)(a * b)); }
        public static long op_Division(long a, long b) { return unchecked((long)(a / b)); }
        public static long op_CheckedDivision(long a, long b) { return checked((long)(a / b)); }
        public static long op_Modulus(long a, long b) { return (long)(a % b); }
        public static long op_UnaryNegation(long a) { return unchecked((long)(-a)); }
        public static long op_CheckedUnaryNegation(long a) { return checked((long)(-a)); }
        public static long op_UnaryPlus(long a) { return a; }
        public static long op_Increment(long a) { return unchecked((long)(a + 1)); }
        public static long op_CheckedIncrement(long a) { return checked((long)(a + 1)); }
        public static long op_Decrement(long a) { return unchecked((long)(a - 1)); }
        public static long op_CheckedDecrement(long a) { return checked((long)(a - 1)); }
        public static bool op_LessThan(long a, long b) { return a < b; }
        public static bool op_LessThanOrEqual(long a, long b) { return a <= b; }
        public static bool op_GreaterThan(long a, long b) { return a > b; }
        public static bool op_GreaterThanOrEqual(long a, long b) { return a >= b; }
        public static bool op_Equality(long a, long b) { return a == b; }
        public static bool op_Inequality(long a, long b) { return a != b; }
        public static long get_Zero() { return (long)0; }
        public static long get_One() { return (long)1; }
        public static long get_AdditiveIdentity() { return (long)0; }
        public static long get_MultiplicativeIdentity() { return (long)1; }
        public static long get_NegativeOne() { return -1; }
        public static int get_Radix() { return 2; }
        public static long get_MinValue() { return long.MinValue; }
        public static long get_MaxValue() { return long.MaxValue; }
        public static long Abs(long a) { return Math.Abs(a); }
        public static long Max(long a, long b) { return Math.Max(a, b); }
        public static long MaxNumber(long a, long b) { return Math.Max(a, b); }
        public static long Min(long a, long b) { return Math.Min(a, b); }
        public static long MinNumber(long a, long b) { return Math.Min(a, b); }
        public static int Sign(long a) { return Math.Sign(a); }
        public static long Clamp(long v, long min, long max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(long a) { return a < 0; }
        public static bool IsPositive(long a) { return !IsNegative(a); }
        public static bool IsZero(long a) { return a == 0; }
        public static bool IsNaN(long a) { return false; }
        public static bool IsInfinity(long a) { return false; }
        public static bool IsPositiveInfinity(long a) { return false; }
        public static bool IsNegativeInfinity(long a) { return false; }
        public static bool IsFinite(long a) { return true; }
        public static bool IsInteger(long a) { return true; }
        public static bool IsEvenInteger(long a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(long a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(long a) { return !IsNaN(a); }
        public static long Parse(string s, IFormatProvider p) { return long.Parse(s, p); }
        public static long Parse(string s, NumberStyles st, IFormatProvider p) { return long.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out long r) { return long.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out long r) { return long.TryParse(s, st, p, out r); }
        public static long Parse(ReadOnlySpan<char> s, IFormatProvider p) { return long.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out long r) { return long.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static long op_BitwiseAnd(long a, long b) { return (long)(a & b); }
        public static long op_BitwiseOr(long a, long b) { return (long)(a | b); }
        public static long op_ExclusiveOr(long a, long b) { return (long)(a ^ b); }
        public static long op_OnesComplement(long a) { return unchecked((long)~a); }
        public static long op_LeftShift(long a, int n) { return unchecked((long)(a << (n & 63))); }
        public static long op_RightShift(long a, int n) { return (long)(a >> (n & 63)); }
        public static long op_UnsignedRightShift(long a, int n) { return unchecked((long)((ulong)a >> (n & 63))); }
        public static long PopCount(long a) { ulong x = unchecked((ulong)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (long)n; }
        public static long LeadingZeroCount(long a) { ulong x = unchecked((ulong)a); int n = 64; while (x != 0) { n--; x >>= 1; } return (long)n; }
        public static long TrailingZeroCount(long a) { if (a == 0) return (long)64; ulong x = unchecked((ulong)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (long)n; }
        public static long Log2(long a) { if (a < 0) throw new ArgumentOutOfRangeException("value", "Non-negative number required."); int n = 0; while (a > 1) { n++; a >>= 1; } return (long)n; }
        public static bool IsPow2(long a) { return a > 0 && (a & (a - 1)) == 0; }
        public static long RotateLeft(long a, int n) { n &= 63; ulong x = unchecked((ulong)a); return unchecked((long)(x << n | x >> (64 - n & 63))); }
        public static long RotateRight(long a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<long, long> DivRem(long a, long b) { long q = (long)(a / b); return new ValueTuple<long, long>(q, (long)(a - q * b)); }
        public static int GetByteCount(long a) { return 8; }
        public static long CreateChecked<O>(O v) { object o = v; if (o is int) return checked((long)(int)o); if (o is uint) return checked((long)(uint)o); if (o is long) return checked((long)(long)o); if (o is ulong) return checked((long)(ulong)o); if (o is short) return checked((long)(short)o); if (o is ushort) return checked((long)(ushort)o); if (o is byte) return checked((long)(byte)o); if (o is sbyte) return checked((long)(sbyte)o); if (o is char) return checked((long)(char)o); if (o is double) return checked((long)(double)o); if (o is float) return checked((long)(float)o); if (o is decimal) return checked((long)(decimal)o); throw new NotSupportedException(); }
        public static long CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return (long)o; if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static long Near(decimal d) { return d < long.MinValue ? long.MinValue : d > long.MaxValue ? long.MaxValue : (long)d; }
        static long Near(double d) { return d != d ? (long)0 : d <= (double)long.MinValue ? long.MinValue : d >= (double)long.MaxValue ? long.MaxValue : (long)d; }
        public static long CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((long)(int)o); if (o is uint) return unchecked((long)(uint)o); if (o is long) return (long)o; if (o is ulong) return unchecked((long)(ulong)o); if (o is short) return unchecked((long)(short)o); if (o is ushort) return unchecked((long)(ushort)o); if (o is byte) return unchecked((long)(byte)o); if (o is sbyte) return unchecked((long)(sbyte)o); if (o is char) return unchecked((long)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumUInt64
    {
        public static ulong op_Addition(ulong a, ulong b) { return unchecked((ulong)(a + b)); }
        public static ulong op_CheckedAddition(ulong a, ulong b) { return checked((ulong)(a + b)); }
        public static ulong op_Subtraction(ulong a, ulong b) { return unchecked((ulong)(a - b)); }
        public static ulong op_CheckedSubtraction(ulong a, ulong b) { return checked((ulong)(a - b)); }
        public static ulong op_Multiply(ulong a, ulong b) { return unchecked((ulong)(a * b)); }
        public static ulong op_CheckedMultiply(ulong a, ulong b) { return checked((ulong)(a * b)); }
        public static ulong op_Division(ulong a, ulong b) { return unchecked((ulong)(a / b)); }
        public static ulong op_CheckedDivision(ulong a, ulong b) { return checked((ulong)(a / b)); }
        public static ulong op_Modulus(ulong a, ulong b) { return (ulong)(a % b); }
        public static ulong op_UnaryNegation(ulong a) { return unchecked((ulong)(0 - a)); }
        public static ulong op_CheckedUnaryNegation(ulong a) { return checked((ulong)(0 - a)); }
        public static ulong op_UnaryPlus(ulong a) { return a; }
        public static ulong op_Increment(ulong a) { return unchecked((ulong)(a + 1)); }
        public static ulong op_CheckedIncrement(ulong a) { return checked((ulong)(a + 1)); }
        public static ulong op_Decrement(ulong a) { return unchecked((ulong)(a - 1)); }
        public static ulong op_CheckedDecrement(ulong a) { return checked((ulong)(a - 1)); }
        public static bool op_LessThan(ulong a, ulong b) { return a < b; }
        public static bool op_LessThanOrEqual(ulong a, ulong b) { return a <= b; }
        public static bool op_GreaterThan(ulong a, ulong b) { return a > b; }
        public static bool op_GreaterThanOrEqual(ulong a, ulong b) { return a >= b; }
        public static bool op_Equality(ulong a, ulong b) { return a == b; }
        public static bool op_Inequality(ulong a, ulong b) { return a != b; }
        public static ulong get_Zero() { return (ulong)0; }
        public static ulong get_One() { return (ulong)1; }
        public static ulong get_AdditiveIdentity() { return (ulong)0; }
        public static ulong get_MultiplicativeIdentity() { return (ulong)1; }
        public static int get_Radix() { return 2; }
        public static ulong get_MinValue() { return ulong.MinValue; }
        public static ulong get_MaxValue() { return ulong.MaxValue; }
        public static ulong Abs(ulong a) { return a; }
        public static ulong Max(ulong a, ulong b) { return Math.Max(a, b); }
        public static ulong MaxNumber(ulong a, ulong b) { return Math.Max(a, b); }
        public static ulong Min(ulong a, ulong b) { return Math.Min(a, b); }
        public static ulong MinNumber(ulong a, ulong b) { return Math.Min(a, b); }
        public static int Sign(ulong a) { return a == 0 ? 0 : 1; }
        public static ulong Clamp(ulong v, ulong min, ulong max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(ulong a) { return false; }
        public static bool IsPositive(ulong a) { return !IsNegative(a); }
        public static bool IsZero(ulong a) { return a == 0; }
        public static bool IsNaN(ulong a) { return false; }
        public static bool IsInfinity(ulong a) { return false; }
        public static bool IsPositiveInfinity(ulong a) { return false; }
        public static bool IsNegativeInfinity(ulong a) { return false; }
        public static bool IsFinite(ulong a) { return true; }
        public static bool IsInteger(ulong a) { return true; }
        public static bool IsEvenInteger(ulong a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(ulong a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(ulong a) { return !IsNaN(a); }
        public static ulong Parse(string s, IFormatProvider p) { return ulong.Parse(s, p); }
        public static ulong Parse(string s, NumberStyles st, IFormatProvider p) { return ulong.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out ulong r) { return ulong.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out ulong r) { return ulong.TryParse(s, st, p, out r); }
        public static ulong Parse(ReadOnlySpan<char> s, IFormatProvider p) { return ulong.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out ulong r) { return ulong.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static ulong op_BitwiseAnd(ulong a, ulong b) { return (ulong)(a & b); }
        public static ulong op_BitwiseOr(ulong a, ulong b) { return (ulong)(a | b); }
        public static ulong op_ExclusiveOr(ulong a, ulong b) { return (ulong)(a ^ b); }
        public static ulong op_OnesComplement(ulong a) { return unchecked((ulong)~a); }
        public static ulong op_LeftShift(ulong a, int n) { return unchecked((ulong)(a << (n & 63))); }
        public static ulong op_RightShift(ulong a, int n) { return (ulong)(a >> (n & 63)); }
        public static ulong op_UnsignedRightShift(ulong a, int n) { return unchecked((ulong)((ulong)a >> (n & 63))); }
        public static ulong PopCount(ulong a) { ulong x = unchecked((ulong)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (ulong)n; }
        public static ulong LeadingZeroCount(ulong a) { ulong x = unchecked((ulong)a); int n = 64; while (x != 0) { n--; x >>= 1; } return (ulong)n; }
        public static ulong TrailingZeroCount(ulong a) { if (a == 0) return (ulong)64; ulong x = unchecked((ulong)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (ulong)n; }
        public static ulong Log2(ulong a) { int n = 0; while (a > 1) { n++; a >>= 1; } return (ulong)n; }
        public static bool IsPow2(ulong a) { return a > 0 && (a & (a - 1)) == 0; }
        public static ulong RotateLeft(ulong a, int n) { n &= 63; ulong x = unchecked((ulong)a); return unchecked((ulong)(x << n | x >> (64 - n & 63))); }
        public static ulong RotateRight(ulong a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<ulong, ulong> DivRem(ulong a, ulong b) { ulong q = (ulong)(a / b); return new ValueTuple<ulong, ulong>(q, (ulong)(a - q * b)); }
        public static int GetByteCount(ulong a) { return 8; }
        public static ulong CreateChecked<O>(O v) { object o = v; if (o is int) return checked((ulong)(int)o); if (o is uint) return checked((ulong)(uint)o); if (o is long) return checked((ulong)(long)o); if (o is ulong) return checked((ulong)(ulong)o); if (o is short) return checked((ulong)(short)o); if (o is ushort) return checked((ulong)(ushort)o); if (o is byte) return checked((ulong)(byte)o); if (o is sbyte) return checked((ulong)(sbyte)o); if (o is char) return checked((ulong)(char)o); if (o is double) return checked((ulong)(double)o); if (o is float) return checked((ulong)(float)o); if (o is decimal) return checked((ulong)(decimal)o); throw new NotSupportedException(); }
        public static ulong CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return (ulong)o; if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static ulong Near(decimal d) { return d < ulong.MinValue ? ulong.MinValue : d > ulong.MaxValue ? ulong.MaxValue : (ulong)d; }
        static ulong Near(double d) { return d != d ? (ulong)0 : d <= (double)ulong.MinValue ? ulong.MinValue : d >= (double)ulong.MaxValue ? ulong.MaxValue : (ulong)d; }
        public static ulong CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((ulong)(int)o); if (o is uint) return unchecked((ulong)(uint)o); if (o is long) return unchecked((ulong)(long)o); if (o is ulong) return (ulong)o; if (o is short) return unchecked((ulong)(short)o); if (o is ushort) return unchecked((ulong)(ushort)o); if (o is byte) return unchecked((ulong)(byte)o); if (o is sbyte) return unchecked((ulong)(sbyte)o); if (o is char) return unchecked((ulong)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumInt16
    {
        public static short op_Addition(short a, short b) { return unchecked((short)(a + b)); }
        public static short op_CheckedAddition(short a, short b) { return checked((short)(a + b)); }
        public static short op_Subtraction(short a, short b) { return unchecked((short)(a - b)); }
        public static short op_CheckedSubtraction(short a, short b) { return checked((short)(a - b)); }
        public static short op_Multiply(short a, short b) { return unchecked((short)(a * b)); }
        public static short op_CheckedMultiply(short a, short b) { return checked((short)(a * b)); }
        public static short op_Division(short a, short b) { return unchecked((short)(a / b)); }
        public static short op_CheckedDivision(short a, short b) { return checked((short)(a / b)); }
        public static short op_Modulus(short a, short b) { return (short)(a % b); }
        public static short op_UnaryNegation(short a) { return unchecked((short)(-a)); }
        public static short op_CheckedUnaryNegation(short a) { return checked((short)(-a)); }
        public static short op_UnaryPlus(short a) { return a; }
        public static short op_Increment(short a) { return unchecked((short)(a + 1)); }
        public static short op_CheckedIncrement(short a) { return checked((short)(a + 1)); }
        public static short op_Decrement(short a) { return unchecked((short)(a - 1)); }
        public static short op_CheckedDecrement(short a) { return checked((short)(a - 1)); }
        public static bool op_LessThan(short a, short b) { return a < b; }
        public static bool op_LessThanOrEqual(short a, short b) { return a <= b; }
        public static bool op_GreaterThan(short a, short b) { return a > b; }
        public static bool op_GreaterThanOrEqual(short a, short b) { return a >= b; }
        public static bool op_Equality(short a, short b) { return a == b; }
        public static bool op_Inequality(short a, short b) { return a != b; }
        public static short get_Zero() { return (short)0; }
        public static short get_One() { return (short)1; }
        public static short get_AdditiveIdentity() { return (short)0; }
        public static short get_MultiplicativeIdentity() { return (short)1; }
        public static short get_NegativeOne() { return -1; }
        public static int get_Radix() { return 2; }
        public static short get_MinValue() { return short.MinValue; }
        public static short get_MaxValue() { return short.MaxValue; }
        public static short Abs(short a) { return Math.Abs(a); }
        public static short Max(short a, short b) { return Math.Max(a, b); }
        public static short MaxNumber(short a, short b) { return Math.Max(a, b); }
        public static short Min(short a, short b) { return Math.Min(a, b); }
        public static short MinNumber(short a, short b) { return Math.Min(a, b); }
        public static int Sign(short a) { return Math.Sign(a); }
        public static short Clamp(short v, short min, short max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(short a) { return a < 0; }
        public static bool IsPositive(short a) { return !IsNegative(a); }
        public static bool IsZero(short a) { return a == 0; }
        public static bool IsNaN(short a) { return false; }
        public static bool IsInfinity(short a) { return false; }
        public static bool IsPositiveInfinity(short a) { return false; }
        public static bool IsNegativeInfinity(short a) { return false; }
        public static bool IsFinite(short a) { return true; }
        public static bool IsInteger(short a) { return true; }
        public static bool IsEvenInteger(short a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(short a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(short a) { return !IsNaN(a); }
        public static short Parse(string s, IFormatProvider p) { return short.Parse(s, p); }
        public static short Parse(string s, NumberStyles st, IFormatProvider p) { return short.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out short r) { return short.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out short r) { return short.TryParse(s, st, p, out r); }
        public static short Parse(ReadOnlySpan<char> s, IFormatProvider p) { return short.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out short r) { return short.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static short op_BitwiseAnd(short a, short b) { return (short)(a & b); }
        public static short op_BitwiseOr(short a, short b) { return (short)(a | b); }
        public static short op_ExclusiveOr(short a, short b) { return (short)(a ^ b); }
        public static short op_OnesComplement(short a) { return unchecked((short)~a); }
        public static short op_LeftShift(short a, int n) { return unchecked((short)(a << (n & 15))); }
        public static short op_RightShift(short a, int n) { return (short)(a >> (n & 15)); }
        public static short op_UnsignedRightShift(short a, int n) { return unchecked((short)((ushort)a >> (n & 15))); }
        public static short PopCount(short a) { ushort x = unchecked((ushort)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (short)n; }
        public static short LeadingZeroCount(short a) { ushort x = unchecked((ushort)a); int n = 16; while (x != 0) { n--; x >>= 1; } return (short)n; }
        public static short TrailingZeroCount(short a) { if (a == 0) return (short)16; ushort x = unchecked((ushort)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (short)n; }
        public static short Log2(short a) { if (a < 0) throw new ArgumentOutOfRangeException("value", "Non-negative number required."); int n = 0; while (a > 1) { n++; a >>= 1; } return (short)n; }
        public static bool IsPow2(short a) { return a > 0 && (a & (a - 1)) == 0; }
        public static short RotateLeft(short a, int n) { n &= 15; ushort x = unchecked((ushort)a); return unchecked((short)(x << n | x >> (16 - n & 15))); }
        public static short RotateRight(short a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<short, short> DivRem(short a, short b) { short q = (short)(a / b); return new ValueTuple<short, short>(q, (short)(a - q * b)); }
        public static int GetByteCount(short a) { return 2; }
        public static short CreateChecked<O>(O v) { object o = v; if (o is int) return checked((short)(int)o); if (o is uint) return checked((short)(uint)o); if (o is long) return checked((short)(long)o); if (o is ulong) return checked((short)(ulong)o); if (o is short) return checked((short)(short)o); if (o is ushort) return checked((short)(ushort)o); if (o is byte) return checked((short)(byte)o); if (o is sbyte) return checked((short)(sbyte)o); if (o is char) return checked((short)(char)o); if (o is double) return checked((short)(double)o); if (o is float) return checked((short)(float)o); if (o is decimal) return checked((short)(decimal)o); throw new NotSupportedException(); }
        public static short CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return (short)o; if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static short Near(decimal d) { return d < short.MinValue ? short.MinValue : d > short.MaxValue ? short.MaxValue : (short)d; }
        static short Near(double d) { return d != d ? (short)0 : d <= (double)short.MinValue ? short.MinValue : d >= (double)short.MaxValue ? short.MaxValue : (short)d; }
        public static short CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((short)(int)o); if (o is uint) return unchecked((short)(uint)o); if (o is long) return unchecked((short)(long)o); if (o is ulong) return unchecked((short)(ulong)o); if (o is short) return (short)o; if (o is ushort) return unchecked((short)(ushort)o); if (o is byte) return unchecked((short)(byte)o); if (o is sbyte) return unchecked((short)(sbyte)o); if (o is char) return unchecked((short)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumUInt16
    {
        public static ushort op_Addition(ushort a, ushort b) { return unchecked((ushort)(a + b)); }
        public static ushort op_CheckedAddition(ushort a, ushort b) { return checked((ushort)(a + b)); }
        public static ushort op_Subtraction(ushort a, ushort b) { return unchecked((ushort)(a - b)); }
        public static ushort op_CheckedSubtraction(ushort a, ushort b) { return checked((ushort)(a - b)); }
        public static ushort op_Multiply(ushort a, ushort b) { return unchecked((ushort)(a * b)); }
        public static ushort op_CheckedMultiply(ushort a, ushort b) { return checked((ushort)(a * b)); }
        public static ushort op_Division(ushort a, ushort b) { return unchecked((ushort)(a / b)); }
        public static ushort op_CheckedDivision(ushort a, ushort b) { return checked((ushort)(a / b)); }
        public static ushort op_Modulus(ushort a, ushort b) { return (ushort)(a % b); }
        public static ushort op_UnaryNegation(ushort a) { return unchecked((ushort)(-a)); }
        public static ushort op_CheckedUnaryNegation(ushort a) { return checked((ushort)(-a)); }
        public static ushort op_UnaryPlus(ushort a) { return a; }
        public static ushort op_Increment(ushort a) { return unchecked((ushort)(a + 1)); }
        public static ushort op_CheckedIncrement(ushort a) { return checked((ushort)(a + 1)); }
        public static ushort op_Decrement(ushort a) { return unchecked((ushort)(a - 1)); }
        public static ushort op_CheckedDecrement(ushort a) { return checked((ushort)(a - 1)); }
        public static bool op_LessThan(ushort a, ushort b) { return a < b; }
        public static bool op_LessThanOrEqual(ushort a, ushort b) { return a <= b; }
        public static bool op_GreaterThan(ushort a, ushort b) { return a > b; }
        public static bool op_GreaterThanOrEqual(ushort a, ushort b) { return a >= b; }
        public static bool op_Equality(ushort a, ushort b) { return a == b; }
        public static bool op_Inequality(ushort a, ushort b) { return a != b; }
        public static ushort get_Zero() { return (ushort)0; }
        public static ushort get_One() { return (ushort)1; }
        public static ushort get_AdditiveIdentity() { return (ushort)0; }
        public static ushort get_MultiplicativeIdentity() { return (ushort)1; }
        public static int get_Radix() { return 2; }
        public static ushort get_MinValue() { return ushort.MinValue; }
        public static ushort get_MaxValue() { return ushort.MaxValue; }
        public static ushort Abs(ushort a) { return a; }
        public static ushort Max(ushort a, ushort b) { return Math.Max(a, b); }
        public static ushort MaxNumber(ushort a, ushort b) { return Math.Max(a, b); }
        public static ushort Min(ushort a, ushort b) { return Math.Min(a, b); }
        public static ushort MinNumber(ushort a, ushort b) { return Math.Min(a, b); }
        public static int Sign(ushort a) { return a == 0 ? 0 : 1; }
        public static ushort Clamp(ushort v, ushort min, ushort max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(ushort a) { return false; }
        public static bool IsPositive(ushort a) { return !IsNegative(a); }
        public static bool IsZero(ushort a) { return a == 0; }
        public static bool IsNaN(ushort a) { return false; }
        public static bool IsInfinity(ushort a) { return false; }
        public static bool IsPositiveInfinity(ushort a) { return false; }
        public static bool IsNegativeInfinity(ushort a) { return false; }
        public static bool IsFinite(ushort a) { return true; }
        public static bool IsInteger(ushort a) { return true; }
        public static bool IsEvenInteger(ushort a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(ushort a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(ushort a) { return !IsNaN(a); }
        public static ushort Parse(string s, IFormatProvider p) { return ushort.Parse(s, p); }
        public static ushort Parse(string s, NumberStyles st, IFormatProvider p) { return ushort.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out ushort r) { return ushort.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out ushort r) { return ushort.TryParse(s, st, p, out r); }
        public static ushort Parse(ReadOnlySpan<char> s, IFormatProvider p) { return ushort.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out ushort r) { return ushort.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static ushort op_BitwiseAnd(ushort a, ushort b) { return (ushort)(a & b); }
        public static ushort op_BitwiseOr(ushort a, ushort b) { return (ushort)(a | b); }
        public static ushort op_ExclusiveOr(ushort a, ushort b) { return (ushort)(a ^ b); }
        public static ushort op_OnesComplement(ushort a) { return unchecked((ushort)~a); }
        public static ushort op_LeftShift(ushort a, int n) { return unchecked((ushort)(a << (n & 15))); }
        public static ushort op_RightShift(ushort a, int n) { return (ushort)(a >> (n & 15)); }
        public static ushort op_UnsignedRightShift(ushort a, int n) { return unchecked((ushort)((ushort)a >> (n & 15))); }
        public static ushort PopCount(ushort a) { ushort x = unchecked((ushort)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (ushort)n; }
        public static ushort LeadingZeroCount(ushort a) { ushort x = unchecked((ushort)a); int n = 16; while (x != 0) { n--; x >>= 1; } return (ushort)n; }
        public static ushort TrailingZeroCount(ushort a) { if (a == 0) return (ushort)16; ushort x = unchecked((ushort)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (ushort)n; }
        public static ushort Log2(ushort a) { int n = 0; while (a > 1) { n++; a >>= 1; } return (ushort)n; }
        public static bool IsPow2(ushort a) { return a > 0 && (a & (a - 1)) == 0; }
        public static ushort RotateLeft(ushort a, int n) { n &= 15; ushort x = unchecked((ushort)a); return unchecked((ushort)(x << n | x >> (16 - n & 15))); }
        public static ushort RotateRight(ushort a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<ushort, ushort> DivRem(ushort a, ushort b) { ushort q = (ushort)(a / b); return new ValueTuple<ushort, ushort>(q, (ushort)(a - q * b)); }
        public static int GetByteCount(ushort a) { return 2; }
        public static ushort CreateChecked<O>(O v) { object o = v; if (o is int) return checked((ushort)(int)o); if (o is uint) return checked((ushort)(uint)o); if (o is long) return checked((ushort)(long)o); if (o is ulong) return checked((ushort)(ulong)o); if (o is short) return checked((ushort)(short)o); if (o is ushort) return checked((ushort)(ushort)o); if (o is byte) return checked((ushort)(byte)o); if (o is sbyte) return checked((ushort)(sbyte)o); if (o is char) return checked((ushort)(char)o); if (o is double) return checked((ushort)(double)o); if (o is float) return checked((ushort)(float)o); if (o is decimal) return checked((ushort)(decimal)o); throw new NotSupportedException(); }
        public static ushort CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return (ushort)o; if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static ushort Near(decimal d) { return d < ushort.MinValue ? ushort.MinValue : d > ushort.MaxValue ? ushort.MaxValue : (ushort)d; }
        static ushort Near(double d) { return d != d ? (ushort)0 : d <= (double)ushort.MinValue ? ushort.MinValue : d >= (double)ushort.MaxValue ? ushort.MaxValue : (ushort)d; }
        public static ushort CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((ushort)(int)o); if (o is uint) return unchecked((ushort)(uint)o); if (o is long) return unchecked((ushort)(long)o); if (o is ulong) return unchecked((ushort)(ulong)o); if (o is short) return unchecked((ushort)(short)o); if (o is ushort) return (ushort)o; if (o is byte) return unchecked((ushort)(byte)o); if (o is sbyte) return unchecked((ushort)(sbyte)o); if (o is char) return unchecked((ushort)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumByte
    {
        public static byte op_Addition(byte a, byte b) { return unchecked((byte)(a + b)); }
        public static byte op_CheckedAddition(byte a, byte b) { return checked((byte)(a + b)); }
        public static byte op_Subtraction(byte a, byte b) { return unchecked((byte)(a - b)); }
        public static byte op_CheckedSubtraction(byte a, byte b) { return checked((byte)(a - b)); }
        public static byte op_Multiply(byte a, byte b) { return unchecked((byte)(a * b)); }
        public static byte op_CheckedMultiply(byte a, byte b) { return checked((byte)(a * b)); }
        public static byte op_Division(byte a, byte b) { return unchecked((byte)(a / b)); }
        public static byte op_CheckedDivision(byte a, byte b) { return checked((byte)(a / b)); }
        public static byte op_Modulus(byte a, byte b) { return (byte)(a % b); }
        public static byte op_UnaryNegation(byte a) { return unchecked((byte)(-a)); }
        public static byte op_CheckedUnaryNegation(byte a) { return checked((byte)(-a)); }
        public static byte op_UnaryPlus(byte a) { return a; }
        public static byte op_Increment(byte a) { return unchecked((byte)(a + 1)); }
        public static byte op_CheckedIncrement(byte a) { return checked((byte)(a + 1)); }
        public static byte op_Decrement(byte a) { return unchecked((byte)(a - 1)); }
        public static byte op_CheckedDecrement(byte a) { return checked((byte)(a - 1)); }
        public static bool op_LessThan(byte a, byte b) { return a < b; }
        public static bool op_LessThanOrEqual(byte a, byte b) { return a <= b; }
        public static bool op_GreaterThan(byte a, byte b) { return a > b; }
        public static bool op_GreaterThanOrEqual(byte a, byte b) { return a >= b; }
        public static bool op_Equality(byte a, byte b) { return a == b; }
        public static bool op_Inequality(byte a, byte b) { return a != b; }
        public static byte get_Zero() { return (byte)0; }
        public static byte get_One() { return (byte)1; }
        public static byte get_AdditiveIdentity() { return (byte)0; }
        public static byte get_MultiplicativeIdentity() { return (byte)1; }
        public static int get_Radix() { return 2; }
        public static byte get_MinValue() { return byte.MinValue; }
        public static byte get_MaxValue() { return byte.MaxValue; }
        public static byte Abs(byte a) { return a; }
        public static byte Max(byte a, byte b) { return Math.Max(a, b); }
        public static byte MaxNumber(byte a, byte b) { return Math.Max(a, b); }
        public static byte Min(byte a, byte b) { return Math.Min(a, b); }
        public static byte MinNumber(byte a, byte b) { return Math.Min(a, b); }
        public static int Sign(byte a) { return a == 0 ? 0 : 1; }
        public static byte Clamp(byte v, byte min, byte max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(byte a) { return false; }
        public static bool IsPositive(byte a) { return !IsNegative(a); }
        public static bool IsZero(byte a) { return a == 0; }
        public static bool IsNaN(byte a) { return false; }
        public static bool IsInfinity(byte a) { return false; }
        public static bool IsPositiveInfinity(byte a) { return false; }
        public static bool IsNegativeInfinity(byte a) { return false; }
        public static bool IsFinite(byte a) { return true; }
        public static bool IsInteger(byte a) { return true; }
        public static bool IsEvenInteger(byte a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(byte a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(byte a) { return !IsNaN(a); }
        public static byte Parse(string s, IFormatProvider p) { return byte.Parse(s, p); }
        public static byte Parse(string s, NumberStyles st, IFormatProvider p) { return byte.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out byte r) { return byte.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out byte r) { return byte.TryParse(s, st, p, out r); }
        public static byte Parse(ReadOnlySpan<char> s, IFormatProvider p) { return byte.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out byte r) { return byte.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static byte op_BitwiseAnd(byte a, byte b) { return (byte)(a & b); }
        public static byte op_BitwiseOr(byte a, byte b) { return (byte)(a | b); }
        public static byte op_ExclusiveOr(byte a, byte b) { return (byte)(a ^ b); }
        public static byte op_OnesComplement(byte a) { return unchecked((byte)~a); }
        public static byte op_LeftShift(byte a, int n) { return unchecked((byte)(a << (n & 7))); }
        public static byte op_RightShift(byte a, int n) { return (byte)(a >> (n & 7)); }
        public static byte op_UnsignedRightShift(byte a, int n) { return unchecked((byte)((byte)a >> (n & 7))); }
        public static byte PopCount(byte a) { byte x = unchecked((byte)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (byte)n; }
        public static byte LeadingZeroCount(byte a) { byte x = unchecked((byte)a); int n = 8; while (x != 0) { n--; x >>= 1; } return (byte)n; }
        public static byte TrailingZeroCount(byte a) { if (a == 0) return (byte)8; byte x = unchecked((byte)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (byte)n; }
        public static byte Log2(byte a) { int n = 0; while (a > 1) { n++; a >>= 1; } return (byte)n; }
        public static bool IsPow2(byte a) { return a > 0 && (a & (a - 1)) == 0; }
        public static byte RotateLeft(byte a, int n) { n &= 7; byte x = unchecked((byte)a); return unchecked((byte)(x << n | x >> (8 - n & 7))); }
        public static byte RotateRight(byte a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<byte, byte> DivRem(byte a, byte b) { byte q = (byte)(a / b); return new ValueTuple<byte, byte>(q, (byte)(a - q * b)); }
        public static int GetByteCount(byte a) { return 1; }
        public static byte CreateChecked<O>(O v) { object o = v; if (o is int) return checked((byte)(int)o); if (o is uint) return checked((byte)(uint)o); if (o is long) return checked((byte)(long)o); if (o is ulong) return checked((byte)(ulong)o); if (o is short) return checked((byte)(short)o); if (o is ushort) return checked((byte)(ushort)o); if (o is byte) return checked((byte)(byte)o); if (o is sbyte) return checked((byte)(sbyte)o); if (o is char) return checked((byte)(char)o); if (o is double) return checked((byte)(double)o); if (o is float) return checked((byte)(float)o); if (o is decimal) return checked((byte)(decimal)o); throw new NotSupportedException(); }
        public static byte CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return (byte)o; if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static byte Near(decimal d) { return d < byte.MinValue ? byte.MinValue : d > byte.MaxValue ? byte.MaxValue : (byte)d; }
        static byte Near(double d) { return d != d ? (byte)0 : d <= (double)byte.MinValue ? byte.MinValue : d >= (double)byte.MaxValue ? byte.MaxValue : (byte)d; }
        public static byte CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((byte)(int)o); if (o is uint) return unchecked((byte)(uint)o); if (o is long) return unchecked((byte)(long)o); if (o is ulong) return unchecked((byte)(ulong)o); if (o is short) return unchecked((byte)(short)o); if (o is ushort) return unchecked((byte)(ushort)o); if (o is byte) return (byte)o; if (o is sbyte) return unchecked((byte)(sbyte)o); if (o is char) return unchecked((byte)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumSByte
    {
        public static sbyte op_Addition(sbyte a, sbyte b) { return unchecked((sbyte)(a + b)); }
        public static sbyte op_CheckedAddition(sbyte a, sbyte b) { return checked((sbyte)(a + b)); }
        public static sbyte op_Subtraction(sbyte a, sbyte b) { return unchecked((sbyte)(a - b)); }
        public static sbyte op_CheckedSubtraction(sbyte a, sbyte b) { return checked((sbyte)(a - b)); }
        public static sbyte op_Multiply(sbyte a, sbyte b) { return unchecked((sbyte)(a * b)); }
        public static sbyte op_CheckedMultiply(sbyte a, sbyte b) { return checked((sbyte)(a * b)); }
        public static sbyte op_Division(sbyte a, sbyte b) { return unchecked((sbyte)(a / b)); }
        public static sbyte op_CheckedDivision(sbyte a, sbyte b) { return checked((sbyte)(a / b)); }
        public static sbyte op_Modulus(sbyte a, sbyte b) { return (sbyte)(a % b); }
        public static sbyte op_UnaryNegation(sbyte a) { return unchecked((sbyte)(-a)); }
        public static sbyte op_CheckedUnaryNegation(sbyte a) { return checked((sbyte)(-a)); }
        public static sbyte op_UnaryPlus(sbyte a) { return a; }
        public static sbyte op_Increment(sbyte a) { return unchecked((sbyte)(a + 1)); }
        public static sbyte op_CheckedIncrement(sbyte a) { return checked((sbyte)(a + 1)); }
        public static sbyte op_Decrement(sbyte a) { return unchecked((sbyte)(a - 1)); }
        public static sbyte op_CheckedDecrement(sbyte a) { return checked((sbyte)(a - 1)); }
        public static bool op_LessThan(sbyte a, sbyte b) { return a < b; }
        public static bool op_LessThanOrEqual(sbyte a, sbyte b) { return a <= b; }
        public static bool op_GreaterThan(sbyte a, sbyte b) { return a > b; }
        public static bool op_GreaterThanOrEqual(sbyte a, sbyte b) { return a >= b; }
        public static bool op_Equality(sbyte a, sbyte b) { return a == b; }
        public static bool op_Inequality(sbyte a, sbyte b) { return a != b; }
        public static sbyte get_Zero() { return (sbyte)0; }
        public static sbyte get_One() { return (sbyte)1; }
        public static sbyte get_AdditiveIdentity() { return (sbyte)0; }
        public static sbyte get_MultiplicativeIdentity() { return (sbyte)1; }
        public static sbyte get_NegativeOne() { return -1; }
        public static int get_Radix() { return 2; }
        public static sbyte get_MinValue() { return sbyte.MinValue; }
        public static sbyte get_MaxValue() { return sbyte.MaxValue; }
        public static sbyte Abs(sbyte a) { return Math.Abs(a); }
        public static sbyte Max(sbyte a, sbyte b) { return Math.Max(a, b); }
        public static sbyte MaxNumber(sbyte a, sbyte b) { return Math.Max(a, b); }
        public static sbyte Min(sbyte a, sbyte b) { return Math.Min(a, b); }
        public static sbyte MinNumber(sbyte a, sbyte b) { return Math.Min(a, b); }
        public static int Sign(sbyte a) { return Math.Sign(a); }
        public static sbyte Clamp(sbyte v, sbyte min, sbyte max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(sbyte a) { return a < 0; }
        public static bool IsPositive(sbyte a) { return !IsNegative(a); }
        public static bool IsZero(sbyte a) { return a == 0; }
        public static bool IsNaN(sbyte a) { return false; }
        public static bool IsInfinity(sbyte a) { return false; }
        public static bool IsPositiveInfinity(sbyte a) { return false; }
        public static bool IsNegativeInfinity(sbyte a) { return false; }
        public static bool IsFinite(sbyte a) { return true; }
        public static bool IsInteger(sbyte a) { return true; }
        public static bool IsEvenInteger(sbyte a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(sbyte a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(sbyte a) { return !IsNaN(a); }
        public static sbyte Parse(string s, IFormatProvider p) { return sbyte.Parse(s, p); }
        public static sbyte Parse(string s, NumberStyles st, IFormatProvider p) { return sbyte.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out sbyte r) { return sbyte.TryParse(s, NumberStyles.Integer, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out sbyte r) { return sbyte.TryParse(s, st, p, out r); }
        public static sbyte Parse(ReadOnlySpan<char> s, IFormatProvider p) { return sbyte.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out sbyte r) { return sbyte.TryParse(s.ToString(), NumberStyles.Integer, p, out r); }
        public static sbyte op_BitwiseAnd(sbyte a, sbyte b) { return (sbyte)(a & b); }
        public static sbyte op_BitwiseOr(sbyte a, sbyte b) { return (sbyte)(a | b); }
        public static sbyte op_ExclusiveOr(sbyte a, sbyte b) { return (sbyte)(a ^ b); }
        public static sbyte op_OnesComplement(sbyte a) { return unchecked((sbyte)~a); }
        public static sbyte op_LeftShift(sbyte a, int n) { return unchecked((sbyte)(a << (n & 7))); }
        public static sbyte op_RightShift(sbyte a, int n) { return (sbyte)(a >> (n & 7)); }
        public static sbyte op_UnsignedRightShift(sbyte a, int n) { return unchecked((sbyte)((byte)a >> (n & 7))); }
        public static sbyte PopCount(sbyte a) { byte x = unchecked((byte)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (sbyte)n; }
        public static sbyte LeadingZeroCount(sbyte a) { byte x = unchecked((byte)a); int n = 8; while (x != 0) { n--; x >>= 1; } return (sbyte)n; }
        public static sbyte TrailingZeroCount(sbyte a) { if (a == 0) return (sbyte)8; byte x = unchecked((byte)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (sbyte)n; }
        public static sbyte Log2(sbyte a) { if (a < 0) throw new ArgumentOutOfRangeException("value", "Non-negative number required."); int n = 0; while (a > 1) { n++; a >>= 1; } return (sbyte)n; }
        public static bool IsPow2(sbyte a) { return a > 0 && (a & (a - 1)) == 0; }
        public static sbyte RotateLeft(sbyte a, int n) { n &= 7; byte x = unchecked((byte)a); return unchecked((sbyte)(x << n | x >> (8 - n & 7))); }
        public static sbyte RotateRight(sbyte a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<sbyte, sbyte> DivRem(sbyte a, sbyte b) { sbyte q = (sbyte)(a / b); return new ValueTuple<sbyte, sbyte>(q, (sbyte)(a - q * b)); }
        public static int GetByteCount(sbyte a) { return 1; }
        public static sbyte CreateChecked<O>(O v) { object o = v; if (o is int) return checked((sbyte)(int)o); if (o is uint) return checked((sbyte)(uint)o); if (o is long) return checked((sbyte)(long)o); if (o is ulong) return checked((sbyte)(ulong)o); if (o is short) return checked((sbyte)(short)o); if (o is ushort) return checked((sbyte)(ushort)o); if (o is byte) return checked((sbyte)(byte)o); if (o is sbyte) return checked((sbyte)(sbyte)o); if (o is char) return checked((sbyte)(char)o); if (o is double) return checked((sbyte)(double)o); if (o is float) return checked((sbyte)(float)o); if (o is decimal) return checked((sbyte)(decimal)o); throw new NotSupportedException(); }
        public static sbyte CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return (sbyte)o; if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near((decimal)(decimal)o); throw new NotSupportedException(); }
        static sbyte Near(decimal d) { return d < sbyte.MinValue ? sbyte.MinValue : d > sbyte.MaxValue ? sbyte.MaxValue : (sbyte)d; }
        static sbyte Near(double d) { return d != d ? (sbyte)0 : d <= (double)sbyte.MinValue ? sbyte.MinValue : d >= (double)sbyte.MaxValue ? sbyte.MaxValue : (sbyte)d; }
        public static sbyte CreateTruncating<O>(O v) { object o = v; if (o is int) return unchecked((sbyte)(int)o); if (o is uint) return unchecked((sbyte)(uint)o); if (o is long) return unchecked((sbyte)(long)o); if (o is ulong) return unchecked((sbyte)(ulong)o); if (o is short) return unchecked((sbyte)(short)o); if (o is ushort) return unchecked((sbyte)(ushort)o); if (o is byte) return unchecked((sbyte)(byte)o); if (o is sbyte) return (sbyte)o; if (o is char) return unchecked((sbyte)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return Near(decimal.Truncate((decimal)o)); throw new NotSupportedException(); }
    }
    public static class NumChar
    {
        public static char op_Addition(char a, char b) { return unchecked((char)(a + b)); }
        public static char op_CheckedAddition(char a, char b) { return checked((char)(a + b)); }
        public static char op_Subtraction(char a, char b) { return unchecked((char)(a - b)); }
        public static char op_CheckedSubtraction(char a, char b) { return checked((char)(a - b)); }
        public static char op_Multiply(char a, char b) { return unchecked((char)(a * b)); }
        public static char op_CheckedMultiply(char a, char b) { return checked((char)(a * b)); }
        public static char op_Division(char a, char b) { return unchecked((char)(a / b)); }
        public static char op_CheckedDivision(char a, char b) { return checked((char)(a / b)); }
        public static char op_Modulus(char a, char b) { return (char)(a % b); }
        public static char op_UnaryNegation(char a) { return unchecked((char)(-a)); }
        public static char op_CheckedUnaryNegation(char a) { return checked((char)(-a)); }
        public static char op_UnaryPlus(char a) { return a; }
        public static char op_Increment(char a) { return unchecked((char)(a + 1)); }
        public static char op_CheckedIncrement(char a) { return checked((char)(a + 1)); }
        public static char op_Decrement(char a) { return unchecked((char)(a - 1)); }
        public static char op_CheckedDecrement(char a) { return checked((char)(a - 1)); }
        public static bool op_LessThan(char a, char b) { return a < b; }
        public static bool op_LessThanOrEqual(char a, char b) { return a <= b; }
        public static bool op_GreaterThan(char a, char b) { return a > b; }
        public static bool op_GreaterThanOrEqual(char a, char b) { return a >= b; }
        public static bool op_Equality(char a, char b) { return a == b; }
        public static bool op_Inequality(char a, char b) { return a != b; }
        public static char get_Zero() { return (char)0; }
        public static char get_One() { return (char)1; }
        public static char get_AdditiveIdentity() { return (char)0; }
        public static char get_MultiplicativeIdentity() { return (char)1; }
        public static int get_Radix() { return 2; }
        public static char get_MinValue() { return char.MinValue; }
        public static char get_MaxValue() { return char.MaxValue; }
        public static char Abs(char a) { return a; }
        public static char Max(char a, char b) { return (char)Math.Max((int)a, (int)b); }
        public static char MaxNumber(char a, char b) { return (char)Math.Max((int)a, (int)b); }
        public static char Min(char a, char b) { return (char)Math.Min((int)a, (int)b); }
        public static char MinNumber(char a, char b) { return (char)Math.Min((int)a, (int)b); }
        public static int Sign(char a) { return a == 0 ? 0 : 1; }
        public static char Clamp(char v, char min, char max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(char a) { return false; }
        public static bool IsPositive(char a) { return !IsNegative(a); }
        public static bool IsZero(char a) { return a == 0; }
        public static bool IsNaN(char a) { return false; }
        public static bool IsInfinity(char a) { return false; }
        public static bool IsPositiveInfinity(char a) { return false; }
        public static bool IsNegativeInfinity(char a) { return false; }
        public static bool IsFinite(char a) { return true; }
        public static bool IsInteger(char a) { return true; }
        public static bool IsEvenInteger(char a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(char a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(char a) { return !IsNaN(a); }
        public static char op_BitwiseAnd(char a, char b) { return (char)(a & b); }
        public static char op_BitwiseOr(char a, char b) { return (char)(a | b); }
        public static char op_ExclusiveOr(char a, char b) { return (char)(a ^ b); }
        public static char op_OnesComplement(char a) { return unchecked((char)~a); }
        public static char op_LeftShift(char a, int n) { return unchecked((char)(a << (n & 15))); }
        public static char op_RightShift(char a, int n) { return (char)(a >> (n & 15)); }
        public static char op_UnsignedRightShift(char a, int n) { return unchecked((char)((ushort)a >> (n & 15))); }
        public static char PopCount(char a) { ushort x = unchecked((ushort)a); int n = 0; while (x != 0) { n += (int)(x & 1); x >>= 1; } return (char)n; }
        public static char LeadingZeroCount(char a) { ushort x = unchecked((ushort)a); int n = 16; while (x != 0) { n--; x >>= 1; } return (char)n; }
        public static char TrailingZeroCount(char a) { if (a == 0) return (char)16; ushort x = unchecked((ushort)a); int n = 0; while ((x & 1) == 0) { n++; x >>= 1; } return (char)n; }
        public static char Log2(char a) { int n = 0; while (a > 1) { n++; a >>= 1; } return (char)n; }
        public static bool IsPow2(char a) { return a > 0 && (a & (a - 1)) == 0; }
        public static char RotateLeft(char a, int n) { n &= 15; ushort x = unchecked((ushort)a); return unchecked((char)(x << n | x >> (16 - n & 15))); }
        public static char RotateRight(char a, int n) { return RotateLeft(a, -n); }
        public static ValueTuple<char, char> DivRem(char a, char b) { char q = (char)(a / b); return new ValueTuple<char, char>(q, (char)(a - q * b)); }
        public static int GetByteCount(char a) { return 2; }
    }
    public static class NumDouble
    {
        public static double op_Addition(double a, double b) { return unchecked((double)(a + b)); }
        public static double op_CheckedAddition(double a, double b) { return checked((double)(a + b)); }
        public static double op_Subtraction(double a, double b) { return unchecked((double)(a - b)); }
        public static double op_CheckedSubtraction(double a, double b) { return checked((double)(a - b)); }
        public static double op_Multiply(double a, double b) { return unchecked((double)(a * b)); }
        public static double op_CheckedMultiply(double a, double b) { return checked((double)(a * b)); }
        public static double op_Division(double a, double b) { return unchecked((double)(a / b)); }
        public static double op_CheckedDivision(double a, double b) { return checked((double)(a / b)); }
        public static double op_Modulus(double a, double b) { return (double)(a % b); }
        public static double op_UnaryNegation(double a) { return unchecked((double)(-a)); }
        public static double op_CheckedUnaryNegation(double a) { return checked((double)(-a)); }
        public static double op_UnaryPlus(double a) { return a; }
        public static double op_Increment(double a) { return unchecked((double)(a + 1)); }
        public static double op_CheckedIncrement(double a) { return checked((double)(a + 1)); }
        public static double op_Decrement(double a) { return unchecked((double)(a - 1)); }
        public static double op_CheckedDecrement(double a) { return checked((double)(a - 1)); }
        public static bool op_LessThan(double a, double b) { return a < b; }
        public static bool op_LessThanOrEqual(double a, double b) { return a <= b; }
        public static bool op_GreaterThan(double a, double b) { return a > b; }
        public static bool op_GreaterThanOrEqual(double a, double b) { return a >= b; }
        public static bool op_Equality(double a, double b) { return a == b; }
        public static bool op_Inequality(double a, double b) { return a != b; }
        public static double get_Zero() { return (double)0; }
        public static double get_One() { return (double)1; }
        public static double get_AdditiveIdentity() { return (double)0; }
        public static double get_MultiplicativeIdentity() { return (double)1; }
        public static double get_NegativeOne() { return -1; }
        public static int get_Radix() { return 2; }
        public static double get_MinValue() { return double.MinValue; }
        public static double get_MaxValue() { return double.MaxValue; }
        public static double Abs(double a) { return Math.Abs(a); }
        public static double Max(double a, double b) { return Math.Max(a, b); }
        public static double MaxNumber(double a, double b) { if (double.IsNaN(a)) return b; if (double.IsNaN(b)) return a; return Math.Max(a, b); }
        public static double Min(double a, double b) { return Math.Min(a, b); }
        public static double MinNumber(double a, double b) { if (double.IsNaN(a)) return b; if (double.IsNaN(b)) return a; return Math.Min(a, b); }
        public static int Sign(double a) { return Math.Sign(a); }
        public static double Clamp(double v, double min, double max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(double a) { return BitConverter.DoubleToInt64Bits(a) < 0; }
        public static bool IsPositive(double a) { return !IsNegative(a); }
        public static bool IsZero(double a) { return a == 0; }
        public static bool IsNaN(double a) { return double.IsNaN(a); }
        public static bool IsInfinity(double a) { return double.IsInfinity(a); }
        public static bool IsPositiveInfinity(double a) { return double.IsPositiveInfinity(a); }
        public static bool IsNegativeInfinity(double a) { return double.IsNegativeInfinity(a); }
        public static bool IsFinite(double a) { return double.IsFinite(a); }
        public static bool IsInteger(double a) { return !double.IsInfinity(a) && Math.Truncate(a) == a; }
        public static bool IsEvenInteger(double a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(double a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(double a) { return !IsNaN(a); }
        public static double Parse(string s, IFormatProvider p) { return double.Parse(s, p); }
        public static double Parse(string s, NumberStyles st, IFormatProvider p) { return double.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out double r) { return double.TryParse(s, NumberStyles.Float | NumberStyles.AllowThousands, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out double r) { return double.TryParse(s, st, p, out r); }
        public static double Parse(ReadOnlySpan<char> s, IFormatProvider p) { return double.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out double r) { return double.TryParse(s.ToString(), NumberStyles.Float | NumberStyles.AllowThousands, p, out r); }
        public static double Floor(double a) { return Math.Floor(a); }
        public static double Ceiling(double a) { return Math.Ceiling(a); }
        public static double Truncate(double a) { return Math.Truncate(a); }
        public static double Round(double a) { return Math.Round(a); }
        public static double Round(double a, int d) { return Math.Round(a, d); }
        public static double Round(double a, MidpointRounding r) { return Math.Round(a, r); }
        public static double Round(double a, int d, MidpointRounding r) { return Math.Round(a, d, r); }
        public static double Sqrt(double a) { return Math.Sqrt(a); }
        public static double Cbrt(double a) { return Math.Cbrt(a); }
        public static double Exp(double a) { return Math.Exp(a); }
        public static double Log(double a) { return Math.Log(a); }
        public static double Log2(double a) { return Math.Log2(a); }
        public static double Log10(double a) { return Math.Log10(a); }
        public static double Sin(double a) { return Math.Sin(a); }
        public static double Cos(double a) { return Math.Cos(a); }
        public static double Tan(double a) { return Math.Tan(a); }
        public static double Asin(double a) { return Math.Asin(a); }
        public static double Acos(double a) { return Math.Acos(a); }
        public static double Atan(double a) { return Math.Atan(a); }
        public static double Sinh(double a) { return Math.Sinh(a); }
        public static double Cosh(double a) { return Math.Cosh(a); }
        public static double Tanh(double a) { return Math.Tanh(a); }
        public static double Asinh(double a) { return Math.Asinh(a); }
        public static double Acosh(double a) { return Math.Acosh(a); }
        public static double Atanh(double a) { return Math.Atanh(a); }
        public static double Pow(double a, double b) { return Math.Pow(a, b); }
        public static double Log(double a, double b) { return Math.Log(a, b); }
        public static double Atan2(double a, double b) { return Math.Atan2(a, b); }
        public static double get_Epsilon() { return double.Epsilon; }
        public static double get_NaN() { return double.NaN; }
        public static double get_PositiveInfinity() { return double.PositiveInfinity; }
        public static double get_NegativeInfinity() { return double.NegativeInfinity; }
        public static double get_Pi() { return Math.PI; }
        public static double get_E() { return Math.E; }
        public static double get_Tau() { return Math.Tau; }
        public static double get_NegativeZero() { return -0.0; }
        public static double CreateChecked<O>(O v) { object o = v; if (o is int) return checked((double)(int)o); if (o is uint) return checked((double)(uint)o); if (o is long) return checked((double)(long)o); if (o is ulong) return checked((double)(ulong)o); if (o is short) return checked((double)(short)o); if (o is ushort) return checked((double)(ushort)o); if (o is byte) return checked((double)(byte)o); if (o is sbyte) return checked((double)(sbyte)o); if (o is char) return checked((double)(char)o); if (o is double) return checked((double)(double)o); if (o is float) return checked((double)(float)o); if (o is decimal) return checked((double)(decimal)o); throw new NotSupportedException(); }
        public static double CreateSaturating<O>(O v) { object o = v; if (o is int) return (double)(int)o; if (o is uint) return (double)(uint)o; if (o is long) return (double)(long)o; if (o is ulong) return (double)(ulong)o; if (o is short) return (double)(short)o; if (o is ushort) return (double)(ushort)o; if (o is byte) return (double)(byte)o; if (o is sbyte) return (double)(sbyte)o; if (o is char) return (double)(char)o; if (o is double) return (double)o; if (o is float) return (double)(float)o; if (o is decimal) return (double)(decimal)o; throw new NotSupportedException(); }
        public static double CreateTruncating<O>(O v) { object o = v; if (o is int) return (double)(int)o; if (o is uint) return (double)(uint)o; if (o is long) return (double)(long)o; if (o is ulong) return (double)(ulong)o; if (o is short) return (double)(short)o; if (o is ushort) return (double)(ushort)o; if (o is byte) return (double)(byte)o; if (o is sbyte) return (double)(sbyte)o; if (o is char) return (double)(char)o; if (o is double) return (double)o; if (o is float) return (double)(float)o; if (o is decimal) return (double)(decimal)o; throw new NotSupportedException(); }
    }
    public static class NumSingle
    {
        public static float op_Addition(float a, float b) { return unchecked((float)(a + b)); }
        public static float op_CheckedAddition(float a, float b) { return checked((float)(a + b)); }
        public static float op_Subtraction(float a, float b) { return unchecked((float)(a - b)); }
        public static float op_CheckedSubtraction(float a, float b) { return checked((float)(a - b)); }
        public static float op_Multiply(float a, float b) { return unchecked((float)(a * b)); }
        public static float op_CheckedMultiply(float a, float b) { return checked((float)(a * b)); }
        public static float op_Division(float a, float b) { return unchecked((float)(a / b)); }
        public static float op_CheckedDivision(float a, float b) { return checked((float)(a / b)); }
        public static float op_Modulus(float a, float b) { return (float)(a % b); }
        public static float op_UnaryNegation(float a) { return unchecked((float)(-a)); }
        public static float op_CheckedUnaryNegation(float a) { return checked((float)(-a)); }
        public static float op_UnaryPlus(float a) { return a; }
        public static float op_Increment(float a) { return unchecked((float)(a + 1)); }
        public static float op_CheckedIncrement(float a) { return checked((float)(a + 1)); }
        public static float op_Decrement(float a) { return unchecked((float)(a - 1)); }
        public static float op_CheckedDecrement(float a) { return checked((float)(a - 1)); }
        public static bool op_LessThan(float a, float b) { return a < b; }
        public static bool op_LessThanOrEqual(float a, float b) { return a <= b; }
        public static bool op_GreaterThan(float a, float b) { return a > b; }
        public static bool op_GreaterThanOrEqual(float a, float b) { return a >= b; }
        public static bool op_Equality(float a, float b) { return a == b; }
        public static bool op_Inequality(float a, float b) { return a != b; }
        public static float get_Zero() { return (float)0; }
        public static float get_One() { return (float)1; }
        public static float get_AdditiveIdentity() { return (float)0; }
        public static float get_MultiplicativeIdentity() { return (float)1; }
        public static float get_NegativeOne() { return -1; }
        public static int get_Radix() { return 2; }
        public static float get_MinValue() { return float.MinValue; }
        public static float get_MaxValue() { return float.MaxValue; }
        public static float Abs(float a) { return Math.Abs(a); }
        public static float Max(float a, float b) { return Math.Max(a, b); }
        public static float MaxNumber(float a, float b) { if (double.IsNaN(a)) return b; if (double.IsNaN(b)) return a; return Math.Max(a, b); }
        public static float Min(float a, float b) { return Math.Min(a, b); }
        public static float MinNumber(float a, float b) { if (double.IsNaN(a)) return b; if (double.IsNaN(b)) return a; return Math.Min(a, b); }
        public static int Sign(float a) { return Math.Sign(a); }
        public static float Clamp(float v, float min, float max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(float a) { return BitConverter.SingleToInt32Bits(a) < 0; }
        public static bool IsPositive(float a) { return !IsNegative(a); }
        public static bool IsZero(float a) { return a == 0; }
        public static bool IsNaN(float a) { return float.IsNaN(a); }
        public static bool IsInfinity(float a) { return float.IsInfinity(a); }
        public static bool IsPositiveInfinity(float a) { return float.IsPositiveInfinity(a); }
        public static bool IsNegativeInfinity(float a) { return float.IsNegativeInfinity(a); }
        public static bool IsFinite(float a) { return float.IsFinite(a); }
        public static bool IsInteger(float a) { return !double.IsInfinity(a) && Math.Truncate(a) == a; }
        public static bool IsEvenInteger(float a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(float a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(float a) { return !IsNaN(a); }
        public static float Parse(string s, IFormatProvider p) { return float.Parse(s, p); }
        public static float Parse(string s, NumberStyles st, IFormatProvider p) { return float.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out float r) { return float.TryParse(s, NumberStyles.Float | NumberStyles.AllowThousands, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out float r) { return float.TryParse(s, st, p, out r); }
        public static float Parse(ReadOnlySpan<char> s, IFormatProvider p) { return float.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out float r) { return float.TryParse(s.ToString(), NumberStyles.Float | NumberStyles.AllowThousands, p, out r); }
        public static float Floor(float a) { return MathF.Floor(a); }
        public static float Ceiling(float a) { return MathF.Ceiling(a); }
        public static float Truncate(float a) { return MathF.Truncate(a); }
        public static float Round(float a) { return MathF.Round(a); }
        public static float Round(float a, int d) { return MathF.Round(a, d); }
        public static float Round(float a, MidpointRounding r) { return MathF.Round(a, r); }
        public static float Round(float a, int d, MidpointRounding r) { return MathF.Round(a, d, r); }
        public static float Sqrt(float a) { return MathF.Sqrt(a); }
        public static float Cbrt(float a) { return MathF.Cbrt(a); }
        public static float Exp(float a) { return MathF.Exp(a); }
        public static float Log(float a) { return MathF.Log(a); }
        public static float Log2(float a) { return MathF.Log2(a); }
        public static float Log10(float a) { return MathF.Log10(a); }
        public static float Sin(float a) { return MathF.Sin(a); }
        public static float Cos(float a) { return MathF.Cos(a); }
        public static float Tan(float a) { return MathF.Tan(a); }
        public static float Asin(float a) { return MathF.Asin(a); }
        public static float Acos(float a) { return MathF.Acos(a); }
        public static float Atan(float a) { return MathF.Atan(a); }
        public static float Sinh(float a) { return MathF.Sinh(a); }
        public static float Cosh(float a) { return MathF.Cosh(a); }
        public static float Tanh(float a) { return MathF.Tanh(a); }
        public static float Asinh(float a) { return MathF.Asinh(a); }
        public static float Acosh(float a) { return MathF.Acosh(a); }
        public static float Atanh(float a) { return MathF.Atanh(a); }
        public static float Pow(float a, float b) { return MathF.Pow(a, b); }
        public static float Log(float a, float b) { return MathF.Log(a, b); }
        public static float Atan2(float a, float b) { return MathF.Atan2(a, b); }
        public static float get_Epsilon() { return float.Epsilon; }
        public static float get_NaN() { return float.NaN; }
        public static float get_PositiveInfinity() { return float.PositiveInfinity; }
        public static float get_NegativeInfinity() { return float.NegativeInfinity; }
        public static float get_Pi() { return MathF.PI; }
        public static float get_E() { return MathF.E; }
        public static float get_Tau() { return MathF.Tau; }
        public static float get_NegativeZero() { return -0.0f; }
        public static float CreateChecked<O>(O v) { object o = v; if (o is int) return checked((float)(int)o); if (o is uint) return checked((float)(uint)o); if (o is long) return checked((float)(long)o); if (o is ulong) return checked((float)(ulong)o); if (o is short) return checked((float)(short)o); if (o is ushort) return checked((float)(ushort)o); if (o is byte) return checked((float)(byte)o); if (o is sbyte) return checked((float)(sbyte)o); if (o is char) return checked((float)(char)o); if (o is double) return checked((float)(double)o); if (o is float) return checked((float)(float)o); if (o is decimal) return checked((float)(decimal)o); throw new NotSupportedException(); }
        public static float CreateSaturating<O>(O v) { object o = v; if (o is int) return (float)(int)o; if (o is uint) return (float)(uint)o; if (o is long) return (float)(long)o; if (o is ulong) return (float)(ulong)o; if (o is short) return (float)(short)o; if (o is ushort) return (float)(ushort)o; if (o is byte) return (float)(byte)o; if (o is sbyte) return (float)(sbyte)o; if (o is char) return (float)(char)o; if (o is double) return (float)(double)o; if (o is float) return (float)o; if (o is decimal) return (float)(decimal)o; throw new NotSupportedException(); }
        public static float CreateTruncating<O>(O v) { object o = v; if (o is int) return (float)(int)o; if (o is uint) return (float)(uint)o; if (o is long) return (float)(long)o; if (o is ulong) return (float)(ulong)o; if (o is short) return (float)(short)o; if (o is ushort) return (float)(ushort)o; if (o is byte) return (float)(byte)o; if (o is sbyte) return (float)(sbyte)o; if (o is char) return (float)(char)o; if (o is double) return (float)(double)o; if (o is float) return (float)o; if (o is decimal) return (float)(decimal)o; throw new NotSupportedException(); }
    }
    public static class NumDecimal
    {
        public static decimal op_Addition(decimal a, decimal b) { return unchecked((decimal)(a + b)); }
        public static decimal op_CheckedAddition(decimal a, decimal b) { return checked((decimal)(a + b)); }
        public static decimal op_Subtraction(decimal a, decimal b) { return unchecked((decimal)(a - b)); }
        public static decimal op_CheckedSubtraction(decimal a, decimal b) { return checked((decimal)(a - b)); }
        public static decimal op_Multiply(decimal a, decimal b) { return unchecked((decimal)(a * b)); }
        public static decimal op_CheckedMultiply(decimal a, decimal b) { return checked((decimal)(a * b)); }
        public static decimal op_Division(decimal a, decimal b) { return unchecked((decimal)(a / b)); }
        public static decimal op_CheckedDivision(decimal a, decimal b) { return checked((decimal)(a / b)); }
        public static decimal op_Modulus(decimal a, decimal b) { return (decimal)(a % b); }
        public static decimal op_UnaryNegation(decimal a) { return unchecked((decimal)(-a)); }
        public static decimal op_CheckedUnaryNegation(decimal a) { return checked((decimal)(-a)); }
        public static decimal op_UnaryPlus(decimal a) { return a; }
        public static decimal op_Increment(decimal a) { return unchecked((decimal)(a + 1)); }
        public static decimal op_CheckedIncrement(decimal a) { return checked((decimal)(a + 1)); }
        public static decimal op_Decrement(decimal a) { return unchecked((decimal)(a - 1)); }
        public static decimal op_CheckedDecrement(decimal a) { return checked((decimal)(a - 1)); }
        public static bool op_LessThan(decimal a, decimal b) { return a < b; }
        public static bool op_LessThanOrEqual(decimal a, decimal b) { return a <= b; }
        public static bool op_GreaterThan(decimal a, decimal b) { return a > b; }
        public static bool op_GreaterThanOrEqual(decimal a, decimal b) { return a >= b; }
        public static bool op_Equality(decimal a, decimal b) { return a == b; }
        public static bool op_Inequality(decimal a, decimal b) { return a != b; }
        public static decimal get_Zero() { return (decimal)0; }
        public static decimal get_One() { return (decimal)1; }
        public static decimal get_AdditiveIdentity() { return (decimal)0; }
        public static decimal get_MultiplicativeIdentity() { return (decimal)1; }
        public static decimal get_NegativeOne() { return -1; }
        public static int get_Radix() { return 10; }
        public static decimal get_MinValue() { return decimal.MinValue; }
        public static decimal get_MaxValue() { return decimal.MaxValue; }
        public static decimal Abs(decimal a) { return Math.Abs(a); }
        public static decimal Max(decimal a, decimal b) { return Math.Max(a, b); }
        public static decimal MaxNumber(decimal a, decimal b) { return Math.Max(a, b); }
        public static decimal Min(decimal a, decimal b) { return Math.Min(a, b); }
        public static decimal MinNumber(decimal a, decimal b) { return Math.Min(a, b); }
        public static int Sign(decimal a) { return Math.Sign(a); }
        public static decimal Clamp(decimal v, decimal min, decimal max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return v < min ? min : v > max ? max : v; }
        public static bool IsNegative(decimal a) { return decimal.GetBits(a)[3] < 0; }
        public static bool IsPositive(decimal a) { return !IsNegative(a); }
        public static bool IsZero(decimal a) { return a == 0; }
        public static bool IsNaN(decimal a) { return false; }
        public static bool IsInfinity(decimal a) { return false; }
        public static bool IsPositiveInfinity(decimal a) { return false; }
        public static bool IsNegativeInfinity(decimal a) { return false; }
        public static bool IsFinite(decimal a) { return true; }
        public static bool IsInteger(decimal a) { return Math.Truncate(a) == a; }
        public static bool IsEvenInteger(decimal a) { return IsInteger(a) && a % 2 == 0; }
        public static bool IsOddInteger(decimal a) { return IsInteger(a) && a % 2 != 0; }
        public static bool IsRealNumber(decimal a) { return !IsNaN(a); }
        public static decimal Parse(string s, IFormatProvider p) { return decimal.Parse(s, p); }
        public static decimal Parse(string s, NumberStyles st, IFormatProvider p) { return decimal.Parse(s, st, p); }
        public static bool TryParse(string s, IFormatProvider p, out decimal r) { return decimal.TryParse(s, NumberStyles.Number, p, out r); }
        public static bool TryParse(string s, NumberStyles st, IFormatProvider p, out decimal r) { return decimal.TryParse(s, st, p, out r); }
        public static decimal Parse(ReadOnlySpan<char> s, IFormatProvider p) { return decimal.Parse(s.ToString(), p); }
        public static bool TryParse(ReadOnlySpan<char> s, IFormatProvider p, out decimal r) { return decimal.TryParse(s.ToString(), NumberStyles.Number, p, out r); }
        public static decimal Floor(decimal a) { return Math.Floor(a); }
        public static decimal Ceiling(decimal a) { return Math.Ceiling(a); }
        public static decimal Truncate(decimal a) { return Math.Truncate(a); }
        public static decimal Round(decimal a) { return Math.Round(a); }
        public static decimal Round(decimal a, int d) { return Math.Round(a, d); }
        public static decimal Round(decimal a, MidpointRounding r) { return Math.Round(a, r); }
        public static decimal Round(decimal a, int d, MidpointRounding r) { return Math.Round(a, d, r); }
        public static decimal CreateChecked<O>(O v) { object o = v; if (o is int) return checked((decimal)(int)o); if (o is uint) return checked((decimal)(uint)o); if (o is long) return checked((decimal)(long)o); if (o is ulong) return checked((decimal)(ulong)o); if (o is short) return checked((decimal)(short)o); if (o is ushort) return checked((decimal)(ushort)o); if (o is byte) return checked((decimal)(byte)o); if (o is sbyte) return checked((decimal)(sbyte)o); if (o is char) return checked((decimal)(char)o); if (o is double) return checked((decimal)(double)o); if (o is float) return checked((decimal)(float)o); if (o is decimal) return checked((decimal)(decimal)o); throw new NotSupportedException(); }
        public static decimal CreateSaturating<O>(O v) { object o = v; if (o is int) return Near((decimal)(int)o); if (o is uint) return Near((decimal)(uint)o); if (o is long) return Near((decimal)(long)o); if (o is ulong) return Near((decimal)(ulong)o); if (o is short) return Near((decimal)(short)o); if (o is ushort) return Near((decimal)(ushort)o); if (o is byte) return Near((decimal)(byte)o); if (o is sbyte) return Near((decimal)(sbyte)o); if (o is char) return Near((decimal)(char)o); if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return (decimal)o; throw new NotSupportedException(); }
        static decimal Near(decimal d) { return d; }
        static decimal Near(double d) { return d != d ? (decimal)0 : d <= (double)decimal.MinValue ? decimal.MinValue : d >= (double)decimal.MaxValue ? decimal.MaxValue : (decimal)d; }
        public static decimal CreateTruncating<O>(O v) { object o = v; if (o is int) return (decimal)(int)o; if (o is uint) return (decimal)(uint)o; if (o is long) return (decimal)(long)o; if (o is ulong) return (decimal)(ulong)o; if (o is short) return (decimal)(short)o; if (o is ushort) return (decimal)(ushort)o; if (o is byte) return (decimal)(byte)o; if (o is sbyte) return (decimal)(sbyte)o; if (o is char) return (decimal)(char)o; if (o is double) return Near((double)(double)o); if (o is float) return Near((double)(float)o); if (o is decimal) return (decimal)o; throw new NotSupportedException(); }
    }
}
