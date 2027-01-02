// Wide.cs - System.Int128 and System.UInt128 (dev34).  The digits are a text, as in Big.cs, and src/CilBig.cls calculates and cuts the
// result to 128 bits.  Written by a script from one pattern.  Measured on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1 (csharp129.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Numerics;
using System.Runtime.CompilerServices;
using System.Text;
using Alchemy;
namespace System
{
    public struct Int128 : IFormattable, IComparable, IComparable<Int128>, IEquatable<Int128>
    {
        readonly string d;                     // null is 0
        internal string D { get { return d ?? "0"; } }
        Int128(string digits) { d = digits; }
        internal static Int128 Of(string digits) { if (digits == "!") throw new OverflowException(); return new Int128(digits); }
        static Int128 Ask(string what, Int128 a, Int128 b, string cut) { return Of(Kernel.Big(what, a.D, b.D, cut)); }
        static string Say(long v) { return v.ToString(CultureInfo.InvariantCulture); }
        static string Say(ulong v) { return v.ToString(CultureInfo.InvariantCulture); }
        public Int128(ulong upper, ulong lower) { d = Kernel.Big("add", Kernel.Big("shl", Say(upper), "64", ""), Say(lower), "S"); }
        public static Int128 Zero { get { return Of("0"); } }
        public static Int128 One { get { return Of("1"); } }
        public static Int128 AdditiveIdentity { get { return Of("0"); } }
        public static Int128 MultiplicativeIdentity { get { return Of("1"); } }
        public static Int128 NegativeOne { get { return Of("-1"); } }
        public static Int128 MaxValue { get { return Of("170141183460469231731687303715884105727"); } }
        public static Int128 MinValue { get { return Of("-170141183460469231731687303715884105728"); } }
        public static int Radix { get { return 2; } }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator +(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator checked +(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator -(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator checked -(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator *(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator checked *(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        static void Nought(Int128 dividend, Int128 divisor)
        {
            if (divisor.D != "0") return; if (Kernel.Big("runtime", "", "", "") != "8") throw new DivideByZeroException();
            int n = int.Parse(Kernel.Big("bits", dividend.D, "", "")); if (n <= 64) throw new DivideByZeroException(); if (n <= 96) throw new IndexOutOfRangeException(); throw new ArgumentOutOfRangeException();
        }
        public static Int128 operator /(Int128 left, Int128 right) { Nought(left, right); return Ask("div", left, right, "s"); }
        public static Int128 operator checked /(Int128 left, Int128 right) { Nought(left, right); return Ask("div", left, right, "s"); }
        public static Int128 operator %(Int128 left, Int128 right) { Nought(left, right); return Ask("rem", left, right, ""); }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator &(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator |(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator ^(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator ~(Int128 value);      // by the chip itself (CilCpu.cls, wide)
        public static Int128 operator +(Int128 value) { return value; }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator -(Int128 value);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern Int128 operator checked -(Int128 value);      // by the chip itself (CilCpu.cls, wide)
        public static Int128 operator ++(Int128 value) { return value + One; }
        public static Int128 operator checked ++(Int128 value) { return checked(value + One); }
        public static Int128 operator --(Int128 value) { return value - One; }
        public static Int128 operator checked --(Int128 value) { return checked(value - One); }
        static string By(int n) { return Say((long)(n & 127)); }
        public static Int128 operator <<(Int128 value, int shiftAmount) { return Of(Kernel.Big("shl", value.D, By(shiftAmount), "S")); }
        public static Int128 operator >>(Int128 value, int shiftAmount) { return Of(Kernel.Big("shr", value.D, By(shiftAmount), "")); }
        public static Int128 operator >>>(Int128 value, int shiftAmount) { return Of(Kernel.Big("shr", value.Bits, By(shiftAmount), "S")); }
        string Bits { get { return Kernel.Big("low", D, "128", ""); } }        // as a number without a sign
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator ==(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator !=(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator <(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator <=(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator >(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator >=(Int128 left, Int128 right);      // by the chip itself (CilCpu.cls, wide)
        public int CompareTo(Int128 value) { return BigInteger.Order(D, value.D); }
        public int CompareTo(object value) { if (value == null) return 1; if (!(value is Int128)) throw new ArgumentException("Object must be of type Int128."); return CompareTo((Int128)value); }
        public bool Equals(Int128 other) { return D == other.D; }
        public override bool Equals(object obj) { return obj is Int128 && Equals((Int128)obj); }
        public override int GetHashCode() { return Kernel.HashOf(D); }
        static OverflowException Lowest() { return new OverflowException("Negating the minimum value of a twos complement number is invalid."); }
        public static Int128 Abs(Int128 value) { if (value == MinValue) throw Lowest(); return IsNegative(value) ? -value : value; }
        public static Int128 Max(Int128 x, Int128 y) { return x >= y ? x : y; }
        public static Int128 Min(Int128 x, Int128 y) { return x <= y ? x : y; }
        public static int Sign(Int128 value) { return value.D == "0" ? 0 : value.D[0] == '-' ? -1 : 1; }
        public static Int128 Clamp(Int128 value, Int128 min, Int128 max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return value < min ? min : value > max ? max : value; }
        public static Int128 CopySign(Int128 value, Int128 sign) { bool n = IsNegative(value); if (!IsNegative(sign)) { if (!n) return value; if (value == MinValue) throw Lowest(); return -value; } return n ? value : -value; }
        public static (Int128 Quotient, Int128 Remainder) DivRem(Int128 left, Int128 right) { return (left / right, left % right); }
        public static bool IsNegative(Int128 value) { return value.D[0] == '-'; }
        public static bool IsPositive(Int128 value) { return !IsNegative(value); }
        public static bool IsZero(Int128 value) { return value.D == "0"; }
        public static bool IsEvenInteger(Int128 value) { return (value.D[value.D.Length - 1] - '0') % 2 == 0; }
        public static bool IsOddInteger(Int128 value) { return !IsEvenInteger(value); }
        public static bool IsPow2(Int128 value) { return Sign(value) > 0 && (value & (value - One)) == Zero; }
        int Up { get { return int.Parse(Kernel.Big("bits", Bits, "", "")); } }
        public static Int128 LeadingZeroCount(Int128 value) { return Of(Say((long)(128 - value.Up))); }
        public static Int128 TrailingZeroCount(Int128 value) { if (value.D == "0") return Of("128"); return Of(Say((long)((value & -value).Up - 1))); }
        public static Int128 PopCount(Int128 value) { int n = 0; foreach (char c in Kernel.Big("hex", value.Bits, "", "")) { int v = "0123456789ABCDEF".IndexOf(c); while (v > 0) { n += v & 1; v >>= 1; } } return Of(Say((long)n)); }
        public static Int128 Log2(Int128 value) { if (IsNegative(value)) throw new ArgumentOutOfRangeException("value", "Non-negative number required."); return Of(Say((long)(value.D == "0" ? 0 : value.Up - 1))); }
        public static Int128 RotateLeft(Int128 value, int rotateAmount) { return (value << rotateAmount) | (value >>> -rotateAmount); }
        public static Int128 RotateRight(Int128 value, int rotateAmount) { return (value >>> rotateAmount) | (value << -rotateAmount); }
        public static implicit operator Int128(byte value) { return Of(Say((ulong)value)); }
        public static implicit operator Int128(char value) { return Of(Say((ulong)value)); }
        public static implicit operator Int128(short value) { return Of(Say((long)value)); }
        public static implicit operator Int128(int value) { return Of(Say((long)value)); }
        public static implicit operator Int128(long value) { return Of(Say((long)value)); }
        public static implicit operator Int128(sbyte value) { return Of(Say((long)value)); }
        public static implicit operator Int128(ushort value) { return Of(Say((ulong)value)); }
        public static implicit operator Int128(uint value) { return Of(Say((ulong)value)); }
        public static implicit operator Int128(ulong value) { return Of(Say((ulong)value)); }
        public static explicit operator Int128(decimal value) { return Of(Kernel.Big("norm", value.ToString(CultureInfo.InvariantCulture), "", "s")); }
        public static explicit operator Int128(double value) { return new Int128(Kernel.Big("saturate", Say(unchecked((ulong)BitConverter.DoubleToInt64Bits(value))), "S", "")); }
        public static explicit operator checked Int128(double value) { string s = Kernel.Big("fromDouble", Say(unchecked((ulong)BitConverter.DoubleToInt64Bits(value))), "", ""); if (s == "N" || s == "I") throw new OverflowException(); return Of(Kernel.Big("norm", s, "", "s")); }
        public static explicit operator Int128(float value) { return (Int128)(double)value; }
        public static explicit operator checked Int128(float value) { return checked((Int128)(double)value); }
        ulong Low(int bits) { return ulong.Parse(Kernel.Big("low", D, Say((long)bits), "")); }
        bool In(string low, string high) { return BigInteger.Order(D, low) >= 0 && BigInteger.Order(D, high) <= 0; }
        public static explicit operator byte(Int128 value) { return unchecked((byte)value.Low(8)); }
        public static explicit operator checked byte(Int128 value) { if (!value.In("0", "255")) throw new OverflowException(); return unchecked((byte)value.Low(8)); }
        public static explicit operator sbyte(Int128 value) { return unchecked((sbyte)value.Low(8)); }
        public static explicit operator checked sbyte(Int128 value) { if (!value.In("-128", "127")) throw new OverflowException(); return unchecked((sbyte)value.Low(8)); }
        public static explicit operator short(Int128 value) { return unchecked((short)value.Low(16)); }
        public static explicit operator checked short(Int128 value) { if (!value.In("-32768", "32767")) throw new OverflowException(); return unchecked((short)value.Low(16)); }
        public static explicit operator ushort(Int128 value) { return unchecked((ushort)value.Low(16)); }
        public static explicit operator checked ushort(Int128 value) { if (!value.In("0", "65535")) throw new OverflowException(); return unchecked((ushort)value.Low(16)); }
        public static explicit operator char(Int128 value) { return unchecked((char)value.Low(16)); }
        public static explicit operator checked char(Int128 value) { if (!value.In("0", "65535")) throw new OverflowException(); return unchecked((char)value.Low(16)); }
        public static explicit operator int(Int128 value) { return unchecked((int)value.Low(32)); }
        public static explicit operator checked int(Int128 value) { if (!value.In("-2147483648", "2147483647")) throw new OverflowException(); return unchecked((int)value.Low(32)); }
        public static explicit operator uint(Int128 value) { return unchecked((uint)value.Low(32)); }
        public static explicit operator checked uint(Int128 value) { if (!value.In("0", "4294967295")) throw new OverflowException(); return unchecked((uint)value.Low(32)); }
        public static explicit operator long(Int128 value) { return unchecked((long)value.Low(64)); }
        public static explicit operator checked long(Int128 value) { if (!value.In("-9223372036854775808", "9223372036854775807")) throw new OverflowException(); return unchecked((long)value.Low(64)); }
        public static explicit operator ulong(Int128 value) { return unchecked((ulong)value.Low(64)); }
        public static explicit operator checked ulong(Int128 value) { if (!value.In("0", "18446744073709551615")) throw new OverflowException(); return unchecked((ulong)value.Low(64)); }
        public static explicit operator UInt128(Int128 value) { return UInt128.Of(value.Bits); }
        public static explicit operator checked UInt128(Int128 value) { if (IsNegative(value)) throw new OverflowException(); return UInt128.Of(value.D); }
        public static explicit operator decimal(Int128 value) { if (!value.In("-79228162514264337593543950335", "79228162514264337593543950335")) throw new OverflowException("Value was either too large or too small for a Decimal."); return decimal.Parse(value.D, CultureInfo.InvariantCulture); }
        public static explicit operator double(Int128 value) { return BitConverter.Int64BitsToDouble(unchecked((long)ulong.Parse(Kernel.Big("wideDouble", value.D, "", "")))); }
        public static explicit operator float(Int128 value) { return value.In("-18446744073709551615", "18446744073709551615") ? IsNegative(value) ? -(float)ulong.Parse(value.D.Substring(1)) : (float)ulong.Parse(value.D) : (float)(double)value; }
        public override string ToString() { return D; }
        public string ToString(string format) { return ToString(format, null); }
        public string ToString(IFormatProvider provider) { return D; }
        public string ToString(string format, IFormatProvider provider) { return string.IsNullOrEmpty(format) ? D : Kernel.BigText(D, format, provider, 16); }
        static Exception Wrong(string s, string t) { return t == null ? new FormatException("The input string '" + s + "' was not in a correct format.") : new OverflowException("Value was either too large or too small for an Int128."); }
        static string Take(string s, NumberStyles style) { string t = BigInteger.TakeWide(s, style, true); return t == null || t == "!" ? t : Kernel.Big("norm", t, "", "s"); }
        public static Int128 Parse(string s) { Kernel.Need(s, "s"); BigInteger.StyleOf(NumberStyles.Integer); string t = Take(s, NumberStyles.Integer); if (t == null || t == "!") throw Wrong(s, t); return new Int128(t); }
        public static Int128 Parse(string s, NumberStyles style) { Kernel.Need(s, "s"); BigInteger.StyleOf(style); string t = Take(s, style); if (t == null || t == "!") throw Wrong(s, t); return new Int128(t); }
        public static Int128 Parse(string s, IFormatProvider provider) { Kernel.Need(s, "s"); BigInteger.StyleOf(NumberStyles.Integer); string t = Take(s, NumberStyles.Integer); if (t == null || t == "!") throw Wrong(s, t); return new Int128(t); }
        public static Int128 Parse(string s, NumberStyles style, IFormatProvider provider) { Kernel.Need(s, "s"); BigInteger.StyleOf(style); string t = Take(s, style); if (t == null || t == "!") throw Wrong(s, t); return new Int128(t); }
        public static Int128 Parse(ReadOnlySpan<char> s, IFormatProvider provider = null) { return Parse(s.ToString(), NumberStyles.Integer, provider); }
        public static bool TryParse(string s, out Int128 result) { return TryParse(s, NumberStyles.Integer, null, out result); }
        public static bool TryParse(string s, IFormatProvider provider, out Int128 result) { return TryParse(s, NumberStyles.Integer, provider, out result); }
        public static bool TryParse(ReadOnlySpan<char> s, out Int128 result) { return TryParse(s.ToString(), out result); }
        public static bool TryParse(string s, NumberStyles style, IFormatProvider provider, out Int128 result) { BigInteger.StyleOf(style); string t = s == null ? null : Take(s, style); bool good = t != null && t != "!"; result = new Int128(good ? t : "0"); return good; }
        public static Int128 CreateChecked<TOther>(TOther value) { return Of(Kernel.Big("norm", BigInteger.CreateChecked<TOther>(value).ToString(), "", "s")); }
        public static Int128 CreateTruncating<TOther>(TOther value) { return Of(Kernel.Big("norm", BigInteger.CreateChecked<TOther>(value).ToString(), "", "S")); }
    }
    public struct UInt128 : IFormattable, IComparable, IComparable<UInt128>, IEquatable<UInt128>
    {
        readonly string d;                     // null is 0
        internal string D { get { return d ?? "0"; } }
        UInt128(string digits) { d = digits; }
        internal static UInt128 Of(string digits) { if (digits == "!") throw new OverflowException(); return new UInt128(digits); }
        static UInt128 Ask(string what, UInt128 a, UInt128 b, string cut) { return Of(Kernel.Big(what, a.D, b.D, cut)); }
        static string Say(long v) { return v.ToString(CultureInfo.InvariantCulture); }
        static string Say(ulong v) { return v.ToString(CultureInfo.InvariantCulture); }
        public UInt128(ulong upper, ulong lower) { d = Kernel.Big("add", Kernel.Big("shl", Say(upper), "64", ""), Say(lower), "U"); }
        public static UInt128 Zero { get { return Of("0"); } }
        public static UInt128 One { get { return Of("1"); } }
        public static UInt128 AdditiveIdentity { get { return Of("0"); } }
        public static UInt128 MultiplicativeIdentity { get { return Of("1"); } }
        public static UInt128 MaxValue { get { return Of("340282366920938463463374607431768211455"); } }
        public static UInt128 MinValue { get { return Of("0"); } }
        public static int Radix { get { return 2; } }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator +(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator checked +(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator -(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator checked -(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator *(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator checked *(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        static void Nought(UInt128 dividend, UInt128 divisor)
        {
            if (divisor.D != "0") return; if (Kernel.Big("runtime", "", "", "") != "8") throw new DivideByZeroException();
            int n = int.Parse(Kernel.Big("bits", dividend.D, "", "")); if (n <= 64) throw new DivideByZeroException(); if (n <= 96) throw new IndexOutOfRangeException(); throw new ArgumentOutOfRangeException();
        }
        public static UInt128 operator /(UInt128 left, UInt128 right) { Nought(left, right); return Ask("div", left, right, "u"); }
        public static UInt128 operator checked /(UInt128 left, UInt128 right) { Nought(left, right); return Ask("div", left, right, "u"); }
        public static UInt128 operator %(UInt128 left, UInt128 right) { Nought(left, right); return Ask("rem", left, right, ""); }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator &(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator |(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator ^(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator ~(UInt128 value);      // by the chip itself (CilCpu.cls, wide)
        public static UInt128 operator +(UInt128 value) { return value; }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator -(UInt128 value);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern UInt128 operator checked -(UInt128 value);      // by the chip itself (CilCpu.cls, wide)
        public static UInt128 operator ++(UInt128 value) { return value + One; }
        public static UInt128 operator checked ++(UInt128 value) { return checked(value + One); }
        public static UInt128 operator --(UInt128 value) { return value - One; }
        public static UInt128 operator checked --(UInt128 value) { return checked(value - One); }
        static string By(int n) { return Say((long)(n & 127)); }
        public static UInt128 operator <<(UInt128 value, int shiftAmount) { return Of(Kernel.Big("shl", value.D, By(shiftAmount), "U")); }
        public static UInt128 operator >>(UInt128 value, int shiftAmount) { return Of(Kernel.Big("shr", value.D, By(shiftAmount), "")); }
        public static UInt128 operator >>>(UInt128 value, int shiftAmount) { return Of(Kernel.Big("shr", value.Bits, By(shiftAmount), "U")); }
        string Bits { get { return Kernel.Big("low", D, "128", ""); } }        // as a number without a sign
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator ==(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator !=(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator <(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator <=(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator >(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator >=(UInt128 left, UInt128 right);      // by the chip itself (CilCpu.cls, wide)
        public int CompareTo(UInt128 value) { return BigInteger.Order(D, value.D); }
        public int CompareTo(object value) { if (value == null) return 1; if (!(value is UInt128)) throw new ArgumentException("Object must be of type UInt128."); return CompareTo((UInt128)value); }
        public bool Equals(UInt128 other) { return D == other.D; }
        public override bool Equals(object obj) { return obj is UInt128 && Equals((UInt128)obj); }
        public override int GetHashCode() { return Kernel.HashOf(D); }
        public static UInt128 Max(UInt128 x, UInt128 y) { return x >= y ? x : y; }
        public static UInt128 Min(UInt128 x, UInt128 y) { return x <= y ? x : y; }
        public static int Sign(UInt128 value) { return value.D == "0" ? 0 : value.D[0] == '-' ? -1 : 1; }
        public static UInt128 Clamp(UInt128 value, UInt128 min, UInt128 max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return value < min ? min : value > max ? max : value; }
        public static (UInt128 Quotient, UInt128 Remainder) DivRem(UInt128 left, UInt128 right) { return (left / right, left % right); }
        public static bool IsNegative(UInt128 value) { return false; }
        public static bool IsPositive(UInt128 value) { return true; }
        public static bool IsZero(UInt128 value) { return value.D == "0"; }
        public static bool IsEvenInteger(UInt128 value) { return (value.D[value.D.Length - 1] - '0') % 2 == 0; }
        public static bool IsOddInteger(UInt128 value) { return !IsEvenInteger(value); }
        public static bool IsPow2(UInt128 value) { return Sign(value) > 0 && (value & (value - One)) == Zero; }
        int Up { get { return int.Parse(Kernel.Big("bits", Bits, "", "")); } }
        public static UInt128 LeadingZeroCount(UInt128 value) { return Of(Say((long)(128 - value.Up))); }
        public static UInt128 TrailingZeroCount(UInt128 value) { if (value.D == "0") return Of("128"); return Of(Say((long)((value & -value).Up - 1))); }
        public static UInt128 PopCount(UInt128 value) { int n = 0; foreach (char c in Kernel.Big("hex", value.Bits, "", "")) { int v = "0123456789ABCDEF".IndexOf(c); while (v > 0) { n += v & 1; v >>= 1; } } return Of(Say((long)n)); }
        public static UInt128 Log2(UInt128 value) { return Of(Say((long)(value.D == "0" ? 0 : value.Up - 1))); }
        public static UInt128 RotateLeft(UInt128 value, int rotateAmount) { return (value << rotateAmount) | (value >>> -rotateAmount); }
        public static UInt128 RotateRight(UInt128 value, int rotateAmount) { return (value >>> rotateAmount) | (value << -rotateAmount); }
        public static implicit operator UInt128(byte value) { return Of(Say((ulong)value)); }
        public static implicit operator UInt128(char value) { return Of(Say((ulong)value)); }
        public static explicit operator UInt128(short value) { return Of(Kernel.Big("low", Say((long)value), "128", "")); }
        public static explicit operator checked UInt128(short value) { if (value < 0) throw new OverflowException(); return Of(Say((long)value)); }
        public static explicit operator UInt128(int value) { return Of(Kernel.Big("low", Say((long)value), "128", "")); }
        public static explicit operator checked UInt128(int value) { if (value < 0) throw new OverflowException(); return Of(Say((long)value)); }
        public static explicit operator UInt128(long value) { return Of(Kernel.Big("low", Say((long)value), "128", "")); }
        public static explicit operator checked UInt128(long value) { if (value < 0) throw new OverflowException(); return Of(Say((long)value)); }
        public static explicit operator UInt128(sbyte value) { return Of(Kernel.Big("low", Say((long)value), "128", "")); }
        public static explicit operator checked UInt128(sbyte value) { if (value < 0) throw new OverflowException(); return Of(Say((long)value)); }
        public static implicit operator UInt128(ushort value) { return Of(Say((ulong)value)); }
        public static implicit operator UInt128(uint value) { return Of(Say((ulong)value)); }
        public static implicit operator UInt128(ulong value) { return Of(Say((ulong)value)); }
        public static explicit operator UInt128(decimal value) { return Of(Kernel.Big("norm", value.ToString(CultureInfo.InvariantCulture), "", "u")); }
        public static explicit operator UInt128(double value) { return new UInt128(Kernel.Big("saturate", Say(unchecked((ulong)BitConverter.DoubleToInt64Bits(value))), "U", "")); }
        public static explicit operator checked UInt128(double value) { string s = Kernel.Big("fromDouble", Say(unchecked((ulong)BitConverter.DoubleToInt64Bits(value))), "", ""); if (s == "N" || s == "I" || value < 0) throw new OverflowException(); return Of(Kernel.Big("norm", s, "", "u")); }
        public static explicit operator UInt128(float value) { return (UInt128)(double)value; }
        public static explicit operator checked UInt128(float value) { return checked((UInt128)(double)value); }
        ulong Low(int bits) { return ulong.Parse(Kernel.Big("low", D, Say((long)bits), "")); }
        bool In(string low, string high) { return BigInteger.Order(D, low) >= 0 && BigInteger.Order(D, high) <= 0; }
        public static explicit operator byte(UInt128 value) { return unchecked((byte)value.Low(8)); }
        public static explicit operator checked byte(UInt128 value) { if (!value.In("0", "255")) throw new OverflowException(); return unchecked((byte)value.Low(8)); }
        public static explicit operator sbyte(UInt128 value) { return unchecked((sbyte)value.Low(8)); }
        public static explicit operator checked sbyte(UInt128 value) { if (!value.In("-128", "127")) throw new OverflowException(); return unchecked((sbyte)value.Low(8)); }
        public static explicit operator short(UInt128 value) { return unchecked((short)value.Low(16)); }
        public static explicit operator checked short(UInt128 value) { if (!value.In("-32768", "32767")) throw new OverflowException(); return unchecked((short)value.Low(16)); }
        public static explicit operator ushort(UInt128 value) { return unchecked((ushort)value.Low(16)); }
        public static explicit operator checked ushort(UInt128 value) { if (!value.In("0", "65535")) throw new OverflowException(); return unchecked((ushort)value.Low(16)); }
        public static explicit operator char(UInt128 value) { return unchecked((char)value.Low(16)); }
        public static explicit operator checked char(UInt128 value) { if (!value.In("0", "65535")) throw new OverflowException(); return unchecked((char)value.Low(16)); }
        public static explicit operator int(UInt128 value) { return unchecked((int)value.Low(32)); }
        public static explicit operator checked int(UInt128 value) { if (!value.In("-2147483648", "2147483647")) throw new OverflowException(); return unchecked((int)value.Low(32)); }
        public static explicit operator uint(UInt128 value) { return unchecked((uint)value.Low(32)); }
        public static explicit operator checked uint(UInt128 value) { if (!value.In("0", "4294967295")) throw new OverflowException(); return unchecked((uint)value.Low(32)); }
        public static explicit operator long(UInt128 value) { return unchecked((long)value.Low(64)); }
        public static explicit operator checked long(UInt128 value) { if (!value.In("-9223372036854775808", "9223372036854775807")) throw new OverflowException(); return unchecked((long)value.Low(64)); }
        public static explicit operator ulong(UInt128 value) { return unchecked((ulong)value.Low(64)); }
        public static explicit operator checked ulong(UInt128 value) { if (!value.In("0", "18446744073709551615")) throw new OverflowException(); return unchecked((ulong)value.Low(64)); }
        public static explicit operator Int128(UInt128 value) { return Int128.Of(Kernel.Big("norm", value.D, "", "S")); }
        public static explicit operator checked Int128(UInt128 value) { return Int128.Of(Kernel.Big("norm", value.D, "", "s")); }
        public static explicit operator decimal(UInt128 value) { if (!value.In("-79228162514264337593543950335", "79228162514264337593543950335")) throw new OverflowException("Value was either too large or too small for a Decimal."); return decimal.Parse(value.D, CultureInfo.InvariantCulture); }
        public static explicit operator double(UInt128 value) { return BitConverter.Int64BitsToDouble(unchecked((long)ulong.Parse(Kernel.Big("wideDouble", value.D, "", "")))); }
        public static explicit operator float(UInt128 value) { return value.In("-18446744073709551615", "18446744073709551615") ? (float)ulong.Parse(value.D) : (float)(double)value; }
        public override string ToString() { return D; }
        public string ToString(string format) { return ToString(format, null); }
        public string ToString(IFormatProvider provider) { return D; }
        public string ToString(string format, IFormatProvider provider) { return string.IsNullOrEmpty(format) ? D : Kernel.BigText(D, format, provider, 16); }
        static Exception Wrong(string s, string t) { return t == null ? new FormatException("The input string '" + s + "' was not in a correct format.") : new OverflowException("Value was either too large or too small for a UInt128."); }
        static string Take(string s, NumberStyles style) { string t = BigInteger.TakeWide(s, style, false); return t == null || t == "!" ? t : Kernel.Big("norm", t, "", "u"); }
        public static UInt128 Parse(string s) { Kernel.Need(s, "s"); BigInteger.StyleOf(NumberStyles.Integer); string t = Take(s, NumberStyles.Integer); if (t == null || t == "!") throw Wrong(s, t); return new UInt128(t); }
        public static UInt128 Parse(string s, NumberStyles style) { Kernel.Need(s, "s"); BigInteger.StyleOf(style); string t = Take(s, style); if (t == null || t == "!") throw Wrong(s, t); return new UInt128(t); }
        public static UInt128 Parse(string s, IFormatProvider provider) { Kernel.Need(s, "s"); BigInteger.StyleOf(NumberStyles.Integer); string t = Take(s, NumberStyles.Integer); if (t == null || t == "!") throw Wrong(s, t); return new UInt128(t); }
        public static UInt128 Parse(string s, NumberStyles style, IFormatProvider provider) { Kernel.Need(s, "s"); BigInteger.StyleOf(style); string t = Take(s, style); if (t == null || t == "!") throw Wrong(s, t); return new UInt128(t); }
        public static UInt128 Parse(ReadOnlySpan<char> s, IFormatProvider provider = null) { return Parse(s.ToString(), NumberStyles.Integer, provider); }
        public static bool TryParse(string s, out UInt128 result) { return TryParse(s, NumberStyles.Integer, null, out result); }
        public static bool TryParse(string s, IFormatProvider provider, out UInt128 result) { return TryParse(s, NumberStyles.Integer, provider, out result); }
        public static bool TryParse(ReadOnlySpan<char> s, out UInt128 result) { return TryParse(s.ToString(), out result); }
        public static bool TryParse(string s, NumberStyles style, IFormatProvider provider, out UInt128 result) { BigInteger.StyleOf(style); string t = s == null ? null : Take(s, style); bool good = t != null && t != "!"; result = new UInt128(good ? t : "0"); return good; }
        public static UInt128 CreateChecked<TOther>(TOther value) { return Of(Kernel.Big("norm", BigInteger.CreateChecked<TOther>(value).ToString(), "", "u")); }
        public static UInt128 CreateTruncating<TOther>(TOther value) { return Of(Kernel.Big("norm", BigInteger.CreateChecked<TOther>(value).ToString(), "", "U")); }
    }
}
