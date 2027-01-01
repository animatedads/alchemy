// Maths.cs - members of Math, MathF and of the integers that the chip does not have itself, and BitOperations (dev29).
// Measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp95.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Numerics;
namespace Alchemy
{
    public static class MathMore
    {
        static Exception Order<T>(T min, T max) { return new ArgumentException("'" + min + "' cannot be greater than " + max + "."); }
        public static int Clamp(int value, int min, int max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static long Clamp(long value, long min, long max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static uint Clamp(uint value, uint min, uint max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static ulong Clamp(ulong value, ulong min, ulong max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static short Clamp(short value, short min, short max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static ushort Clamp(ushort value, ushort min, ushort max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static byte Clamp(byte value, byte min, byte max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static sbyte Clamp(sbyte value, sbyte min, sbyte max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static double Clamp(double value, double min, double max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static float Clamp(float value, float min, float max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static decimal Clamp(decimal value, decimal min, decimal max) { if (min > max) throw Order(min, max); return value < min ? min : value > max ? max : value; }
        public static uint Max(uint val1, uint val2) { return val1 >= val2 ? val1 : val2; } public static uint Min(uint val1, uint val2) { return val1 <= val2 ? val1 : val2; }
        public static ulong Max(ulong val1, ulong val2) { return val1 >= val2 ? val1 : val2; } public static ulong Min(ulong val1, ulong val2) { return val1 <= val2 ? val1 : val2; }
        public static short Max(short val1, short val2) { return val1 >= val2 ? val1 : val2; } public static short Min(short val1, short val2) { return val1 <= val2 ? val1 : val2; }
        public static ushort Max(ushort val1, ushort val2) { return val1 >= val2 ? val1 : val2; } public static ushort Min(ushort val1, ushort val2) { return val1 <= val2 ? val1 : val2; }
        public static byte Max(byte val1, byte val2) { return val1 >= val2 ? val1 : val2; } public static byte Min(byte val1, byte val2) { return val1 <= val2 ? val1 : val2; }
        public static sbyte Max(sbyte val1, sbyte val2) { return val1 >= val2 ? val1 : val2; } public static sbyte Min(sbyte val1, sbyte val2) { return val1 <= val2 ? val1 : val2; }
        public static short Abs(short value) { if (value < 0) { value = (short)-value; if (value < 0) throw new OverflowException("Negating the minimum value of a twos complement number is invalid."); } return value; } public static int Sign(short value) { return value < 0 ? -1 : value > 0 ? 1 : 0; }
        public static sbyte Abs(sbyte value) { if (value < 0) { value = (sbyte)-value; if (value < 0) throw new OverflowException("Negating the minimum value of a twos complement number is invalid."); } return value; } public static int Sign(sbyte value) { return value < 0 ? -1 : value > 0 ? 1 : 0; }
        public static (int Quotient, int Remainder) DivRem(int left, int right) { int q = (left / right); return (q, (left - q * right)); }
        public static bool IsEvenInteger(int value) { return (value & 1) == 0; } public static bool IsOddInteger(int value) { return (value & 1) != 0; }
        public static (long Quotient, long Remainder) DivRem(long left, long right) { long q = (left / right); return (q, (left - q * right)); }
        public static bool IsEvenInteger(long value) { return (value & 1) == 0; } public static bool IsOddInteger(long value) { return (value & 1) != 0; }
        public static (uint Quotient, uint Remainder) DivRem(uint left, uint right) { uint q = (left / right); return (q, (left - q * right)); }
        public static bool IsEvenInteger(uint value) { return (value & 1) == 0; } public static bool IsOddInteger(uint value) { return (value & 1) != 0; }
        public static (ulong Quotient, ulong Remainder) DivRem(ulong left, ulong right) { ulong q = (left / right); return (q, (left - q * right)); }
        public static bool IsEvenInteger(ulong value) { return (value & 1) == 0; } public static bool IsOddInteger(ulong value) { return (value & 1) != 0; }
        public static (short Quotient, short Remainder) DivRem(short left, short right) { short q = (short)(left / right); return (q, (short)(left - q * right)); }
        public static bool IsEvenInteger(short value) { return (value & 1) == 0; } public static bool IsOddInteger(short value) { return (value & 1) != 0; }
        public static (ushort Quotient, ushort Remainder) DivRem(ushort left, ushort right) { ushort q = (ushort)(left / right); return (q, (ushort)(left - q * right)); }
        public static bool IsEvenInteger(ushort value) { return (value & 1) == 0; } public static bool IsOddInteger(ushort value) { return (value & 1) != 0; }
        public static (byte Quotient, byte Remainder) DivRem(byte left, byte right) { byte q = (byte)(left / right); return (q, (byte)(left - q * right)); }
        public static bool IsEvenInteger(byte value) { return (value & 1) == 0; } public static bool IsOddInteger(byte value) { return (value & 1) != 0; }
        public static (sbyte Quotient, sbyte Remainder) DivRem(sbyte left, sbyte right) { sbyte q = (sbyte)(left / right); return (q, (sbyte)(left - q * right)); }
        public static bool IsEvenInteger(sbyte value) { return (value & 1) == 0; } public static bool IsOddInteger(sbyte value) { return (value & 1) != 0; }
        public static int DivRem(int a, int b, out int result) { int q = a / b; result = a - q * b; return q; } public static long DivRem(long a, long b, out long result) { long q = a / b; result = a - q * b; return q; }
        public static long BigMul(int a, int b) { return (long)a * b; }
        public static ulong BigMul(ulong a, ulong b, out ulong low)
        {
            ulong al = (uint)a, ah = a >> 32, bl = (uint)b, bh = b >> 32, mull = al * bl, t = ah * bl + (mull >> 32), tl = al * bh + (uint)t;
            low = tl << 32 | (uint)mull; return ah * bh + (t >> 32) + (tl >> 32);
        }
        public static long BigMul(long a, long b, out long low) { ulong l; ulong h = BigMul((ulong)a, (ulong)b, out l); low = (long)l; return (long)h - ((a >> 63) & b) - ((b >> 63) & a); }
        static long Bits(double x) { return BitConverter.DoubleToInt64Bits(x); } static double Made(long b) { return BitConverter.Int64BitsToDouble(b); } static int Bits(float x) { return BitConverter.SingleToInt32Bits(x); } static float Made(int b) { return BitConverter.Int32BitsToSingle(b); }
        public static double CopySign(double x, double y) { return Made((Bits(x) & long.MaxValue) | (Bits(y) & long.MinValue)); } public static float CopySign(float x, float y) { return Made((Bits(x) & int.MaxValue) | (Bits(y) & int.MinValue)); }
        public static double BitIncrement(double x) { long b = Bits(x); if ((b & 0x7FF0000000000000) == 0x7FF0000000000000) return b == unchecked((long)0xFFF0000000000000) ? double.MinValue : x; return b == long.MinValue ? double.Epsilon : Made(b < 0 ? b - 1 : b + 1); }
        public static double BitDecrement(double x) { long b = Bits(x); if ((b & 0x7FF0000000000000) == 0x7FF0000000000000) return b == 0x7FF0000000000000 ? double.MaxValue : x; return b == 0 ? -double.Epsilon : Made(b < 0 ? b + 1 : b - 1); }
        public static float BitIncrement(float x) { int b = Bits(x); if ((b & 0x7F800000) == 0x7F800000) return b == unchecked((int)0xFF800000) ? float.MinValue : x; return b == int.MinValue ? float.Epsilon : Made(b < 0 ? b - 1 : b + 1); }
        public static float BitDecrement(float x) { int b = Bits(x); if ((b & 0x7F800000) == 0x7F800000) return b == 0x7F800000 ? float.MaxValue : x; return b == 0 ? -float.Epsilon : Made(b < 0 ? b + 1 : b - 1); }
        static double Two(int n) { return Made((long)(1023 + n) << 52); }
        public static double ScaleB(double x, int n)
        {
            double y = x;
            if (n > 1023) { y *= Two(1023); n -= 1023; if (n > 1023) { y *= Two(1023); n -= 1023; if (n > 1023) n = 1023; } }
            else if (n < -1022) { y *= Two(-1022) * Two(53); n += 969; if (n < -1022) { y *= Two(-1022) * Two(53); n += 969; if (n < -1022) n = -1022; } }
            return y * Two(n);
        }
        public static int ILogB(double x) { if (double.IsNaN(x) || double.IsInfinity(x)) return int.MaxValue; if (x == 0) return int.MinValue; long b = Bits(x) & long.MaxValue; int e = (int)(b >> 52); if (e > 0) return e - 1023; int n = -1022; while ((b & 0x10000000000000) == 0) { b <<= 1; n--; } return n; }
        public static double MaxMagnitude(double x, double y) { double a = Math.Abs(x), b = Math.Abs(y); return a > b || double.IsNaN(a) ? x : a == b ? Bits(x) < 0 ? y : x : y; } public static double MinMagnitude(double x, double y) { double a = Math.Abs(x), b = Math.Abs(y); return a < b || double.IsNaN(a) ? x : a == b ? Bits(x) < 0 ? x : y : y; }
        public static float MaxMagnitude(float x, float y) { float a = Math.Abs(x), b = Math.Abs(y); return a > b || float.IsNaN(a) ? x : a == b ? Bits(x) < 0 ? y : x : y; } public static float MinMagnitude(float x, float y) { float a = Math.Abs(x), b = Math.Abs(y); return a < b || float.IsNaN(a) ? x : a == b ? Bits(x) < 0 ? x : y : y; }
        public static double IEEERemainder(double x, double y)
        {
            if (double.IsNaN(x)) return x; if (double.IsNaN(y)) return y;
            double r = x % y; if (double.IsNaN(r)) return double.NaN; if (r == 0 && Bits(x) < 0) return -0.0;
            double a = r - Math.Abs(y) * Math.Sign(x);
            if (Math.Abs(a) == Math.Abs(r)) { double d = x / y; return Math.Abs(Math.Round(d)) > Math.Abs(d) ? a : r; }
            return Math.Abs(a) < Math.Abs(r) ? a : r;
        }
        public static (double Sin, double Cos) SinCos(double x) { return (Math.Sin(x), Math.Cos(x)); } public static (float Sin, float Cos) SinCos(float x) { return (MathF.Sin(x), MathF.Cos(x)); }
        public static int PopCount(int value) { return BitOperations.PopCount((uint)value); } public static long PopCount(long value) { return BitOperations.PopCount((ulong)value); }
        static Exception Negative() { return new ArgumentOutOfRangeException("value", "Non-negative number required."); }
        public static int Log2(int value) { if (value < 0) throw Negative(); return BitOperations.Log2((uint)value); } public static long Log2(long value) { if (value < 0) throw Negative(); return BitOperations.Log2((ulong)value); }
        public static bool IsPow2(int value) { return value > 0 && (value & (value - 1)) == 0; } public static bool IsPow2(long value) { return value > 0 && (value & (value - 1)) == 0; }
    }
}
namespace System.Numerics
{
    public static class BitOperations
    {
        public static int PopCount(uint value) { value -= (value >> 1) & 0x55555555u; value = (value & 0x33333333u) + ((value >> 2) & 0x33333333u); return (int)((((value + (value >> 4)) & 0x0F0F0F0Fu) * 0x01010101u) >> 24); } public static int PopCount(ulong value) { return PopCount((uint)value) + PopCount((uint)(value >> 32)); }
        public static int LeadingZeroCount(uint value) { if (value == 0) return 32; int n = 0; if (value >> 16 == 0) { n = 16; value <<= 16; } if (value >> 24 == 0) { n += 8; value <<= 8; } if (value >> 28 == 0) { n += 4; value <<= 4; } if (value >> 30 == 0) { n += 2; value <<= 2; } return value >> 31 == 0 ? n + 1 : n; } public static int LeadingZeroCount(ulong value) { uint h = (uint)(value >> 32); return h == 0 ? 32 + LeadingZeroCount((uint)value) : LeadingZeroCount(h); }
        public static int TrailingZeroCount(uint value) { return value == 0 ? 32 : 31 - LeadingZeroCount(value & (~value + 1)); } public static int TrailingZeroCount(int value) { return TrailingZeroCount((uint)value); } public static int TrailingZeroCount(ulong value) { uint l = (uint)value; return l == 0 ? 32 + TrailingZeroCount((uint)(value >> 32)) : TrailingZeroCount(l); } public static int TrailingZeroCount(long value) { return TrailingZeroCount((ulong)value); }
        public static int Log2(uint value) { return value == 0 ? 0 : 31 - LeadingZeroCount(value); } public static int Log2(ulong value) { return value == 0 ? 0 : 63 - LeadingZeroCount(value); }
        public static uint RotateLeft(uint value, int offset) { return (value << offset) | (value >> (32 - offset)); } public static uint RotateRight(uint value, int offset) { return (value >> offset) | (value << (32 - offset)); } public static ulong RotateLeft(ulong value, int offset) { return (value << offset) | (value >> (64 - offset)); } public static ulong RotateRight(ulong value, int offset) { return (value >> offset) | (value << (64 - offset)); }
        public static bool IsPow2(int value) { return value > 0 && (value & (value - 1)) == 0; } public static bool IsPow2(uint value) { return value != 0 && (value & (value - 1)) == 0; } public static bool IsPow2(long value) { return value > 0 && (value & (value - 1)) == 0; } public static bool IsPow2(ulong value) { return value != 0 && (value & (value - 1)) == 0; }
        public static uint RoundUpToPowerOf2(uint value) { if (value == 0) return 0; int n = LeadingZeroCount(value - 1); return n == 0 ? 0 : 1u << (32 - n); } public static ulong RoundUpToPowerOf2(ulong value) { if (value == 0) return 0; int n = LeadingZeroCount(value - 1); return n == 0 ? 0 : 1ul << (64 - n); }
    }
}
