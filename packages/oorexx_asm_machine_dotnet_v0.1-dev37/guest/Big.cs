// Big.cs - System.Numerics.BigInteger (dev34).  The digits are a text, and src/CilBig.cls calculates: ooRexx has whole numbers of
// any length.  The structure of .NET shows through in a few places (>>>, the text of an overflow), which are measured: csharp127.cs,
// csharp128.cs on .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.CompilerServices;
using System.Text;
using Alchemy;
namespace System.Numerics
{
    public struct BigInteger : IFormattable, IComparable, IComparable<BigInteger>, IEquatable<BigInteger>
    {
        readonly string d;                     // null is 0: the digits, with a minus in front
        string D { get { return d ?? "0"; } }
        BigInteger(string digits, bool own) { d = digits; }
        static BigInteger Of(string digits) { return new BigInteger(digits, true); }
        // The operators without a body are done by the chip itself (CilCpu.cls, wide): a call of them is an operation of ooRexx
        static BigInteger Ask(string what, BigInteger a, BigInteger b) { return Of(Kernel.Big(what, a.D, b.D, "")); }
        static bool Later { get { return Kernel.Big("runtime", "", "", "").Length == 2 && string.CompareOrdinal(Kernel.Big("runtime", "", "", ""), "11") >= 0; } }
        static string Say(long v) { return v.ToString(CultureInfo.InvariantCulture); }
        static string Say(ulong v) { return v.ToString(CultureInfo.InvariantCulture); }
        public BigInteger(int value) { d = Say((long)value); }
        public BigInteger(uint value) { d = Say((ulong)value); }
        public BigInteger(long value) { d = Say(value); }
        public BigInteger(ulong value) { d = Say(value); }
        public BigInteger(float value) : this((double)value) { }
        public BigInteger(double value)
        {
            d = Kernel.Big("fromDouble", Say(unchecked((ulong)BitConverter.DoubleToInt64Bits(value))), "", "");
            if (d == "N") throw new OverflowException("The value is not a number."); if (d == "I") throw new OverflowException("BigInteger cannot represent infinity.");
        }
        public BigInteger(decimal value) { d = Kernel.Big("norm", value.ToString(CultureInfo.InvariantCulture), "", ""); }
        public BigInteger(byte[] value) { Kernel.Need(value, "value"); d = Read(value, false, false); }
        public BigInteger(ReadOnlySpan<byte> value, bool isUnsigned = false, bool isBigEndian = false) { d = Read(value.ToArray(), isUnsigned, isBigEndian); }
        static string Read(byte[] v, bool unsigned, bool big)
        {
            if (v.Length == 0) return "0"; var b = new StringBuilder(unsigned ? "00" : "");
            for (int i = 0; i < v.Length; i++) { int x = v[big ? i : v.Length - 1 - i]; b.Append("0123456789ABCDEF"[x >> 4]).Append("0123456789ABCDEF"[x & 15]); }
            return Kernel.Big("unhex", b.ToString(), "", "");
        }
        public static BigInteger Zero { get { return Of("0"); } }
        public static BigInteger One { get { return Of("1"); } }
        public static BigInteger MinusOne { get { return Of("-1"); } }
        public static BigInteger NegativeOne { get { return Of("-1"); } }
        public static BigInteger AdditiveIdentity { get { return Of("0"); } }
        public static BigInteger MultiplicativeIdentity { get { return Of("1"); } }
        public static int Radix { get { return 2; } }
        public int Sign { get { return d == null || d == "0" ? 0 : d[0] == '-' ? -1 : 1; } }
        public bool IsZero { get { return Sign == 0; } }
        public bool IsOne { get { return d == "1"; } }
        public bool IsEven { get { return (D[D.Length - 1] - '0') % 2 == 0; } }
        public bool IsPowerOfTwo { get { return Sign > 0 && Ask("and", this, this - One).IsZero; } }
        string Hex { get { return Kernel.Big("hex", D, "", ""); } }
        static OverflowException NoSign() { return new OverflowException("Negative values do not have an unsigned representation."); }
        public byte[] ToByteArray() { return ToByteArray(false, false); }
        public byte[] ToByteArray(bool isUnsigned = false, bool isBigEndian = false)
        {
            if (isUnsigned && Sign < 0) throw NoSign(); string h = Hex; if (isUnsigned && h.Length > 2 && h[0] == '0' && h[1] == '0') h = h.Substring(2);
            var r = new byte[h.Length / 2]; for (int i = 0; i < r.Length; i++) r[isBigEndian ? i : r.Length - 1 - i] = (byte)("0123456789ABCDEF".IndexOf(h[2 * i]) * 16 + "0123456789ABCDEF".IndexOf(h[2 * i + 1]));
            return r;
        }
        public int GetByteCount(bool isUnsigned = false) { if (isUnsigned && Sign < 0) throw NoSign(); return ToByteArray(isUnsigned).Length; }
        public bool TryWriteBytes(Span<byte> destination, out int bytesWritten, bool isUnsigned = false, bool isBigEndian = false)
        {
            var b = ToByteArray(isUnsigned, isBigEndian); bytesWritten = 0; if (b.Length > destination.Length) return false; for (int i = 0; i < b.Length; i++) destination[i] = b[i]; bytesWritten = b.Length; return true;
        }
        public long GetBitLength() { return int.Parse(Kernel.Big("bits", Sign < 0 ? (~this).D : D, "", "")); }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator +(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator -(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator *(BigInteger left, BigInteger right);
        public static BigInteger operator /(BigInteger dividend, BigInteger divisor) { if (divisor.IsZero) throw new DivideByZeroException(); return Ask("div", dividend, divisor); }
        public static BigInteger operator %(BigInteger dividend, BigInteger divisor) { if (divisor.IsZero) throw new DivideByZeroException(); return Ask("rem", dividend, divisor); }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator &(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator |(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator ^(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator ~(BigInteger value);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern BigInteger operator -(BigInteger value);
        public static BigInteger operator +(BigInteger value) { return value; }
        public static BigInteger operator ++(BigInteger value) { return value + One; }
        public static BigInteger operator --(BigInteger value) { return value - One; }
        static BigInteger Shift(string what, BigInteger v, int n) { return n == 0 ? v : Of(Kernel.Big(what, v.D, Say((long)Math.Abs((long)n)), what == "shru" ? Kernel.Big("runtime", "", "", "") : "")); }
        public static BigInteger operator <<(BigInteger value, int shift) { return Shift(shift < 0 ? "shr" : "shl", value, shift); }
        public static BigInteger operator >>(BigInteger value, int shift) { return Shift(shift < 0 ? "shl" : "shr", value, shift); }
        public static BigInteger operator >>>(BigInteger value, int shiftAmount) { return Shift(shiftAmount < 0 ? "shl" : "shru", value, shiftAmount); }
        public static BigInteger Add(BigInteger left, BigInteger right) { return left + right; }
        public static BigInteger Subtract(BigInteger left, BigInteger right) { return left - right; }
        public static BigInteger Multiply(BigInteger left, BigInteger right) { return left * right; }
        public static BigInteger Divide(BigInteger dividend, BigInteger divisor) { return dividend / divisor; }
        public static BigInteger Remainder(BigInteger dividend, BigInteger divisor) { return dividend % divisor; }
        public static BigInteger Negate(BigInteger value) { return -value; }
        public static BigInteger Abs(BigInteger value) { return Ask("abs", value, value); }
        public static BigInteger DivRem(BigInteger dividend, BigInteger divisor, out BigInteger remainder) { var q = dividend / divisor; remainder = dividend % divisor; return q; }
        public static (BigInteger Quotient, BigInteger Remainder) DivRem(BigInteger left, BigInteger right) { return (left / right, left % right); }
        public static BigInteger GreatestCommonDivisor(BigInteger left, BigInteger right) { return Ask("gcd", left, right); }
        static void Floor(string name, int v) { if (v < 0) throw new ArgumentOutOfRangeException(name, v, name + " ('" + v + "') must be a non-negative value."); }
        public static BigInteger Pow(BigInteger value, int exponent) { Floor("exponent", exponent); return Of(Kernel.Big("pow", value.D, Say((long)exponent), "")); }
        public static BigInteger ModPow(BigInteger value, BigInteger exponent, BigInteger modulus)
        {
            if (exponent.Sign < 0) throw new ArgumentOutOfRangeException("exponent", exponent, "exponent ('" + exponent + "') must be a non-negative value.");
            if (modulus.IsZero) throw new DivideByZeroException(); return Of(Kernel.Big("modpow", value.D, exponent.D, modulus.D));
        }
        public static BigInteger Max(BigInteger left, BigInteger right) { return left.CompareTo(right) < 0 ? right : left; }
        public static BigInteger Min(BigInteger left, BigInteger right) { return left.CompareTo(right) <= 0 ? left : right; }
        public static BigInteger MaxMagnitude(BigInteger x, BigInteger y) { int c = Abs(x).CompareTo(Abs(y)); return c > 0 ? x : c < 0 ? y : x.Sign < 0 ? y : x; }
        public static BigInteger MinMagnitude(BigInteger x, BigInteger y) { int c = Abs(x).CompareTo(Abs(y)); return c < 0 ? x : c > 0 ? y : x.Sign < 0 ? x : y; }
        public static BigInteger Clamp(BigInteger value, BigInteger min, BigInteger max) { if (min > max) throw new ArgumentException("'" + min + "' cannot be greater than " + max + "."); return value < min ? min : value > max ? max : value; }
        public static BigInteger CopySign(BigInteger value, BigInteger sign) { return value.Sign < 0 == sign.Sign < 0 ? value : -value; }
        public static bool IsPow2(BigInteger value) { return value.IsPowerOfTwo; }
        public static bool IsEvenInteger(BigInteger value) { return value.IsEven; }
        public static bool IsOddInteger(BigInteger value) { return !value.IsEven; }
        public static bool IsNegative(BigInteger value) { return value.Sign < 0; }
        public static bool IsPositive(BigInteger value) { return value.Sign >= 0; }
        public static BigInteger Log2(BigInteger value) { if (value.Sign < 0) throw new ArgumentOutOfRangeException("value", "Non-negative number required."); return value.IsZero ? value : new BigInteger(int.Parse(Kernel.Big("bits", value.D, "", "")) - 1); }
        public static BigInteger TrailingZeroCount(BigInteger value) { if (value.IsZero) return new BigInteger(32); return new BigInteger(int.Parse(Kernel.Big("bits", (value & -value).D, "", "")) - 1); }
        public static double Log(BigInteger value) { return Log(value, Math.E); }
        public static double Log10(BigInteger value) { return Log(value, 10); }
        public static double Log(BigInteger value, double baseValue)
        {
            if (value.Sign < 0 || baseValue == 1) return double.NaN; if (double.IsPositiveInfinity(baseValue)) return value.IsOne ? 0 : double.NaN;
            if (baseValue == 0 && !value.IsOne) return double.NaN;
            if (value <= new BigInteger(int.MaxValue)) return Math.Log((int)value, baseValue);
            ulong top = ulong.Parse(Kernel.Big("top", value.D, "", "")); return Math.Log(top, baseValue) + (value.GetUp() - 64) / Math.Log(baseValue, 2);
        }
        long GetUp() { return int.Parse(Kernel.Big("bits", D, "", "")); }
        public static int Compare(BigInteger left, BigInteger right) { return left.CompareTo(right); }
        internal static int Order(string a, string b)
        {
            if (a == b) return 0; bool m = a[0] == '-', n = b[0] == '-'; if (m != n) return m ? -1 : 1;
            int c = a.Length != b.Length ? (a.Length < b.Length ? -1 : 1) : string.CompareOrdinal(a, b) < 0 ? -1 : 1; return m ? -c : c;
        }
        public int CompareTo(BigInteger other) { return Order(D, other.D); }
        public int CompareTo(long other) { return Order(D, Say(other)); }
        public int CompareTo(ulong other) { return Order(D, Say(other)); }
        public int CompareTo(object obj) { if (obj == null) return 1; if (!(obj is BigInteger)) throw new ArgumentException("The parameter must be a BigInteger.", "obj"); return CompareTo((BigInteger)obj); }
        public bool Equals(BigInteger other) { return D == other.D; }
        public bool Equals(long other) { return D == Say(other); }
        public bool Equals(ulong other) { return D == Say(other); }
        public override bool Equals(object obj) { return obj is BigInteger && Equals((BigInteger)obj); }
        public override int GetHashCode() { return Kernel.HashOf(D); }
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator ==(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator !=(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator <(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator <=(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator >(BigInteger left, BigInteger right);
        [MethodImpl(MethodImplOptions.InternalCall)] public static extern bool operator >=(BigInteger left, BigInteger right);
        public static bool operator ==(BigInteger left, long right) { return left.CompareTo(right) == 0; }
        public static bool operator !=(BigInteger left, long right) { return left.CompareTo(right) != 0; }
        public static bool operator <(BigInteger left, long right) { return left.CompareTo(right) < 0; }
        public static bool operator <=(BigInteger left, long right) { return left.CompareTo(right) <= 0; }
        public static bool operator >(BigInteger left, long right) { return left.CompareTo(right) > 0; }
        public static bool operator >=(BigInteger left, long right) { return left.CompareTo(right) >= 0; }
        public static bool operator ==(BigInteger left, ulong right) { return left.CompareTo(right) == 0; }
        public static bool operator !=(BigInteger left, ulong right) { return left.CompareTo(right) != 0; }
        public static bool operator <(BigInteger left, ulong right) { return left.CompareTo(right) < 0; }
        public static bool operator <=(BigInteger left, ulong right) { return left.CompareTo(right) <= 0; }
        public static bool operator >(BigInteger left, ulong right) { return left.CompareTo(right) > 0; }
        public static bool operator >=(BigInteger left, ulong right) { return left.CompareTo(right) >= 0; }
        public static bool operator ==(long left, BigInteger right) { return 0 == right.CompareTo(left); }
        public static bool operator !=(long left, BigInteger right) { return 0 != right.CompareTo(left); }
        public static bool operator <(long left, BigInteger right) { return 0 < right.CompareTo(left); }
        public static bool operator <=(long left, BigInteger right) { return 0 <= right.CompareTo(left); }
        public static bool operator >(long left, BigInteger right) { return 0 > right.CompareTo(left); }
        public static bool operator >=(long left, BigInteger right) { return 0 >= right.CompareTo(left); }
        public static bool operator ==(ulong left, BigInteger right) { return 0 == right.CompareTo(left); }
        public static bool operator !=(ulong left, BigInteger right) { return 0 != right.CompareTo(left); }
        public static bool operator <(ulong left, BigInteger right) { return 0 < right.CompareTo(left); }
        public static bool operator <=(ulong left, BigInteger right) { return 0 <= right.CompareTo(left); }
        public static bool operator >(ulong left, BigInteger right) { return 0 > right.CompareTo(left); }
        public static bool operator >=(ulong left, BigInteger right) { return 0 >= right.CompareTo(left); }
        public static implicit operator BigInteger(byte value) { return new BigInteger((ulong)value); }
        public static implicit operator BigInteger(sbyte value) { return new BigInteger((long)value); }
        public static implicit operator BigInteger(short value) { return new BigInteger((long)value); }
        public static implicit operator BigInteger(ushort value) { return new BigInteger((ulong)value); }
        public static implicit operator BigInteger(int value) { return new BigInteger((long)value); }
        public static implicit operator BigInteger(uint value) { return new BigInteger((ulong)value); }
        public static implicit operator BigInteger(long value) { return new BigInteger((long)value); }
        public static implicit operator BigInteger(ulong value) { return new BigInteger((ulong)value); }
        public static implicit operator BigInteger(char value) { return new BigInteger((ulong)value); }
        public static explicit operator BigInteger(float value) { return new BigInteger(value); }
        public static explicit operator BigInteger(double value) { return new BigInteger(value); }
        public static explicit operator BigInteger(decimal value) { return new BigInteger(value); }
        public static implicit operator BigInteger(Int128 value) { return Of(value.D); }
        public static implicit operator BigInteger(UInt128 value) { return Of(value.D); }
        public static explicit operator Int128(BigInteger value) { string s = Kernel.Big("norm", value.D, "", "s"); if (s == "!") throw Far("an Int128"); return Int128.Of(s); }
        public static explicit operator UInt128(BigInteger value) { if (value.Sign < 0 && value.Inside) throw new OverflowException(); string s = Kernel.Big("norm", value.D, "", "u"); if (s == "!") throw Far("a UInt128"); return UInt128.Of(s); }
        static readonly BigInteger limb = Of("4294967295"), wide = Of("18446744073709551615");
        static OverflowException Far(string what) { return new OverflowException("Value was either too large or too small for " + what + "."); }
        // the texts hang on how .NET keeps the number: one limb (of 32 bits, from .NET 11 of 64) above 0 is cast as such
        bool OneLimb { get { return Sign > 0 && this <= (Later ? wide : limb); } }
        int Small() { if (CompareTo((long)int.MinValue) >= 0 && CompareTo((long)int.MaxValue) <= 0) return int.Parse(D, CultureInfo.InvariantCulture); if (OneLimb) throw new OverflowException(); throw Far("an Int32"); }
        bool Inside { get { return CompareTo(-(long)int.MaxValue) >= 0 && CompareTo((long)int.MaxValue) <= 0; } }
        public static explicit operator int(BigInteger value) { return value.Small(); }
        public static explicit operator byte(BigInteger value) { return checked((byte)value.Small()); }
        public static explicit operator sbyte(BigInteger value) { return checked((sbyte)value.Small()); }
        public static explicit operator short(BigInteger value) { return checked((short)value.Small()); }
        public static explicit operator ushort(BigInteger value) { return checked((ushort)value.Small()); }
        public static explicit operator char(BigInteger value) { return checked((char)value.Small()); }
        public static explicit operator uint(BigInteger value) { if (value.Inside) return checked((uint)value.Small()); if (value.Sign > 0 && value <= limb) return uint.Parse(value.D, CultureInfo.InvariantCulture); if (value.OneLimb) throw new OverflowException(); throw Far("a UInt32"); }
        public static explicit operator long(BigInteger value) { if (value.CompareTo(long.MinValue) < 0 || value.CompareTo(long.MaxValue) > 0) throw Far("an Int64"); return long.Parse(value.D, CultureInfo.InvariantCulture); }
        public static explicit operator ulong(BigInteger value) { if (value.Sign < 0 && value.Inside) throw new OverflowException(); if (value.Sign < 0 || value > wide) throw Far("a UInt64"); return ulong.Parse(value.D, CultureInfo.InvariantCulture); }
        public static explicit operator decimal(BigInteger value) { if (Abs(value) > Of("79228162514264337593543950335")) throw Far("a Decimal"); return decimal.Parse(value.D, CultureInfo.InvariantCulture); }
        public static explicit operator double(BigInteger value) { return BitConverter.Int64BitsToDouble(unchecked((long)ulong.Parse(Kernel.Big("toDouble", value.D, "", "")))); }
        public static explicit operator float(BigInteger value) { return (float)(double)value; }
        public override string ToString() { return D; }
        public string ToString(string format) { return ToString(format, null); }
        public string ToString(IFormatProvider provider) { return ToString(null, provider); }
        public string ToString(string format, IFormatProvider provider)
        {
            if (string.IsNullOrEmpty(format)) return D; char f = format[0], u = char.ToUpperInvariant(f); int n = -1; bool plain = u >= 'A' && u <= 'Z';
            for (int i = 1; i < format.Length && plain; i++) { if (format[i] < '0' || format[i] > '9') plain = false; else { n = (n < 0 ? 0 : n) * 10 + format[i] - '0'; if (n > 999999999) throw new FormatException("Format specifier was invalid."); } }
            if (plain && (u == 'G' || u == 'D' || u == 'R'))
            {
                string s = D; bool m = s[0] == '-'; if (m) s = s.Substring(1); if (n > 30000) Kernel.Refuse("BigInteger.ToString with " + n + " digits", "Up to 30000 digits are written."); return (m ? "-" : "") + (n > s.Length ? new string('0', n - s.Length) : "") + s;
            }
            if (plain && (u == 'X' || u == 'B' && string.CompareOrdinal(Kernel.Big("runtime", "", "", ""), "8") != 0))
            {
                string h = Hex; if (n > 30000) Kernel.Refuse("BigInteger.ToString with " + n + " digits", "Up to 30000 digits are written."); char z = Sign < 0 ? 'F' : '0';
                if (u == 'B') { var b = new StringBuilder(); foreach (char c in h) { int v = "0123456789ABCDEF".IndexOf(c); for (int k = 8; k > 0; k /= 2) b.Append((v & k) != 0 ? '1' : '0'); } h = b.ToString(); z = Sign < 0 ? '1' : '0'; }
                int i = 0; while (i + 1 < h.Length && h[i] == z && Top(h[i + 1], u == 'B') == (Sign < 0)) i++; h = h.Substring(i);
                if (Sign == 0) h = "0"; if (n > h.Length) h = new string(z, n - h.Length) + h; return f == 'x' ? h.ToLowerInvariant() : h;
            }
            return Kernel.BigText(D, format, provider, 0);
        }
        static bool Top(char c, bool bit) { return bit ? c == '1' : c >= '8'; }
        static FormatException Bad() { return new FormatException("The value could not be parsed."); }
        public static BigInteger Parse(string value) { return Parse(value, NumberStyles.Integer, null); }
        public static BigInteger Parse(string value, NumberStyles style) { return Parse(value, style, null); }
        public static BigInteger Parse(string value, IFormatProvider provider) { return Parse(value, NumberStyles.Integer, provider); }
        public static BigInteger Parse(string value, NumberStyles style, IFormatProvider provider) { Style(style); Kernel.Need(value, "value"); string s = Take(value, style); if (s == null) throw Bad(); return Of(s); }
        public static BigInteger Parse(ReadOnlySpan<char> value, NumberStyles style = NumberStyles.Integer, IFormatProvider provider = null) { Style(style); string s = Take(value.ToString(), style); if (s == null) throw Bad(); return Of(s); }
        public static BigInteger Parse(ReadOnlySpan<char> s, IFormatProvider provider) { return Parse(s, NumberStyles.Integer, provider); }
        public static bool TryParse(string value, out BigInteger result) { return TryParse(value, NumberStyles.Integer, null, out result); }
        public static bool TryParse(string value, IFormatProvider provider, out BigInteger result) { return TryParse(value, NumberStyles.Integer, provider, out result); }
        public static bool TryParse(string value, NumberStyles style, IFormatProvider provider, out BigInteger result) { Style(style); string s = value == null ? null : Take(value, style); result = Of(s ?? "0"); return s != null; }
        public static bool TryParse(ReadOnlySpan<char> value, out BigInteger result) { return TryParse(value.ToString(), out result); }
        static void Style(NumberStyles s)
        {
            int v = (int)s; if (v < 0 || v > 2047 || v > 1023 && string.CompareOrdinal(Kernel.Big("runtime", "", "", ""), "8") == 0) throw new ArgumentException("An undefined NumberStyles value is being used.", "style");
            if (v > 1023) Kernel.Refuse("NumberStyles.AllowBinarySpecifier for a BigInteger", "Decimal and hexadecimal digits are read.");
            if ((v & 512) != 0 && (v & ~515) != 0) throw new ArgumentException(Later ? "With the AllowHexSpecifier or AllowBinarySpecifier bit set in the enum bit field, the only other valid bits that can be combined into the enum value must be AllowLeadingWhite and AllowTrailingWhite."
                : "With the AllowHexSpecifier bit set in the enum bit field, the only other valid bits that can be combined into the enum value must be a subset of those in HexNumber.", "style");
        }
        internal static void StyleOf(NumberStyles s) { Style(s); }
        // for Int128 and UInt128: null: no number; "!": more hexadecimal digits than there is room for
        internal static string TakeWide(string t, NumberStyles style, bool signed)
        {
            if (((int)style & 512) == 0) return Take(t, style);
            string h = Take(t, style); if (h == null) return null; h = t.Trim().TrimStart('0').ToUpperInvariant(); if (h.Length > 32) return "!";
            h = Kernel.Big("unhex", "0" + h, "", ""); return signed ? Kernel.Big("norm", h, "", "S") : h;
        }
        static bool White(char c) { return c == ' ' || c >= '\t' && c <= '\r'; }
        // the digits as they are kept, or null: it is no number in this style
        static string Take(string t, NumberStyles style)
        {
            int v = (int)style, b = 0, e = t.Length; if (t.IndexOf('\0') >= 0) Kernel.Refuse("a text with a zero character as a BigInteger", "");
            if ((v & 1) != 0) while (b < e && White(t[b])) b++; if ((v & 2) != 0) while (e > b && White(t[e - 1])) e--;
            string s = t.Substring(b, e - b); if (s.Length == 0) return null;
            if ((v & 512) != 0) { string h = s.ToUpperInvariant(); foreach (char c in h) if (!(c >= '0' && c <= '9' || c >= 'A' && c <= 'F')) return null; return Kernel.Big("unhex", h, "", ""); }
            if ((v & ~(1 | 2 | 4 | 8 | 64)) != 0) foreach (char c in s) if (!(c >= '0' && c <= '9')) { if (c == '-' || c == '+' || c == ',' && (v & 64) != 0) continue; Kernel.Refuse("the text \"" + t + "\" as a BigInteger with NumberStyles " + v, "Digits, white space, signs and the signs between thousands are read."); }
            bool minus = false, signed = false;
            if ((v & 4) != 0 && (s[0] == '-' || s[0] == '+')) { minus = s[0] == '-'; signed = true; s = s.Substring(1); }
            if ((v & 8) != 0 && !signed && s.Length > 0 && (s[s.Length - 1] == '-' || s[s.Length - 1] == '+')) { minus = s[s.Length - 1] == '-'; s = s.Substring(0, s.Length - 1); }
            if ((v & 64) != 0 && s.Length > 0 && s[0] != ',') s = s.Replace(",", "");
            if (s.Length == 0) return null; foreach (char c in s) if (c < '0' || c > '9') return null;
            return Kernel.Big("norm", (minus ? "-" : "") + s, "", "");
        }
        // generic maths: a + b, N.Zero and the like find the members above by their names (dev32)
        public static BigInteger CreateChecked<TOther>(TOther value)
        {
            object o = value; if (o is BigInteger) return (BigInteger)o; if (o is int) return (int)o; if (o is long) return (long)o; if (o is uint) return (uint)o; if (o is ulong) return (ulong)o; if (o is short) return (short)o; if (o is ushort) return (ushort)o;
            if (o is byte) return (byte)o; if (o is sbyte) return (sbyte)o; if (o is char) return (char)o; if (o is double) return new BigInteger((double)o); if (o is float) return new BigInteger((float)o); if (o is decimal) return new BigInteger((decimal)o);
            if (o is Int128) return (Int128)o; if (o is UInt128) return (UInt128)o;
            Kernel.Refuse("BigInteger.CreateChecked of this type", "The numbers of C# are taken."); return Zero;
        }
    }
}
