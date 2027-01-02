// Days.cs - DateOnly and TimeOnly for the .NET chip (dev29), over the texts of DateTime that the chip has (CilDateText.cls).
// Every check and text was measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp94.cs, csharp98.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Globalization;
using Alchemy;
namespace Alchemy
{
    static class DayParts
    {
        internal const long Ticks = 864000000000;
        // May the format stand for this part of a date?  not: the letters that may not be in it
        internal static bool Fits(string f, string not)
        {
            for (int i = 0; i < f.Length; i++)
            {
                char c = f[i];
                if (c == '\\') { if (++i >= f.Length) return false; }
                else if (c == '\'' || c == '"') { int e = i + 1; while (e < f.Length && f[e] != c) { if (f[e] == '\\') e++; e++; } if (e >= f.Length) return false; i = e; }
                else if (not.IndexOf(c) >= 0) return false;
            }
            return true;
        }
        internal static Exception Format() { return new FormatException("Input string was not in a correct format."); }
        static bool Has(string s, string part) { return s.ToUpperInvariant().IndexOf(part, StringComparison.Ordinal) >= 0; }
        // how the text was wrong: 0 not at all, 1 no such date or time, 2 it has parts of the other kind
        static int One(string s, string f, IFormatProvider p, DateTimeStyles styles, bool date, out long ticks)
        {
            int m; bool exact = f != null; if (f == "") { ticks = 0; return 1; }
            if (exact && f.Length == 1)
            {
                char c = f[0]; if ("dDfFgGmMoOrRstTuUyY".IndexOf(c) < 0) throw Format();
                if (c == 'o' || c == 'O') { f = date ? "yyyy-MM-dd" : "HH:mm:ss.fffffff"; p = CultureInfo.InvariantCulture; }
                if (c == 'r' || c == 'R') { f = date ? "ddd, dd MMM yyyy" : "HH:mm:ss"; p = CultureInfo.InvariantCulture; }
            }
            if (!Kernel.DateRead(s, f, exact, (int)styles | (date ? 0 : 8), true, out ticks, out m, p)) return 1;
            int colon = s.IndexOf(':'), sign = Math.Max(s.LastIndexOf('+'), s.LastIndexOf('-'));
            bool zone = Has(s, "Z") || Has(s, "GMT") || (colon >= 0 && sign > colon);
            if (exact) return zone || (!date && (f.IndexOf("MMM", StringComparison.Ordinal) >= 0 || (f.Length == 1 && "DfFmMUyY".IndexOf(f[0]) >= 0))) ? 2 : 0;
            string t = s.Trim(); bool iso = t.Length >= 16 && t[10] == 'T' && t[4] == '-';
            if (zone) return 2;
            if (iso) return 0;
            if (date) return colon >= 0 || Has(s, "AM") || Has(s, "PM") ? 2 : 0;
            if (ticks < Ticks) return t.IndexOf('/') >= 0 || t.IndexOf('-') >= 0 ? 2 : 0;
            for (int i = 0; i < t.Length; i++) if ((t[i] < '0' || t[i] > '9') && t[i] != ':' && t[i] != '.') return 2;      // 23:59:59.99999999 is the next day
            return colon >= 0 ? 0 : 2;
        }
        internal static bool Read(string s, string format, string[] formats, bool exact, IFormatProvider p, DateTimeStyles styles, bool quiet, bool date, out long ticks)
        {
            ticks = 0; string name = date ? "DateOnly" : "TimeOnly";
            if (s == null) { if (quiet) return false; throw new ArgumentNullException("s"); }
            if (((int)styles & ~7) != 0) { if (quiet) return false; throw new ArgumentException("The only allowed values for the styles are AllowWhiteSpaces, AllowTrailingWhite, AllowLeadingWhite, and AllowInnerWhite.", "style"); }
            int bad = 1;
            if (formats != null) { foreach (string f in formats) { if (f == null || f == "") { if (quiet) return false; throw new FormatException("Format specifier was invalid."); } bad = One(s, f, p, styles, date, out ticks); if (bad == 0) return true; } bad = 1; }
            else bad = One(s, exact ? format : null, p, styles, date, out ticks);
            if (bad == 0) return true; if (quiet) return false;
            throw new FormatException("String '" + s + (bad == 1 ? "' was not recognized as a valid " + name + "." : "' contains parts which are not specific to the " + name + "."));
        }
    }
}
namespace System
{
    public readonly struct DateOnly : IComparable, IFormattable, IComparable<DateOnly>, IEquatable<DateOnly>
    {
        readonly int day; DateOnly(DateTime t) { day = (int)(t.Ticks / DayParts.Ticks); }
        DateOnly(int d, bool own) { day = d; }
        public DateOnly(int year, int month, int day) { this.day = (int)(new DateTime(year, month, day).Ticks / DayParts.Ticks); }
        public static DateOnly MinValue { get { return default(DateOnly); } } public static DateOnly MaxValue { get { return new DateOnly(3652058, true); } }
        public static DateOnly FromDayNumber(int dayNumber) { if (dayNumber < 0 || dayNumber > 3652058) throw new ArgumentOutOfRangeException("dayNumber", dayNumber, "Day number must be between 0 and DateOnly.MaxValue.DayNumber."); return new DateOnly(dayNumber, true); }
        public static DateOnly FromDateTime(DateTime dateTime) { return new DateOnly(dateTime); }
        DateTime Start { get { return new DateTime(day * DayParts.Ticks); } }
        public int Year { get { return Start.Year; } } public int Month { get { return Start.Month; } } public int Day { get { return Start.Day; } }
        public DayOfWeek DayOfWeek { get { return (DayOfWeek)((day + 1) % 7); } } public int DayOfYear { get { return Start.DayOfYear; } } public int DayNumber { get { return day; } }
        public DateOnly AddDays(int value) { int n = day + value; if ((uint)n > 3652058) throw new ArgumentOutOfRangeException("value", "Value to add was out of range."); return new DateOnly(n, true); }
        public DateOnly AddMonths(int value) { return new DateOnly(Start.AddMonths(value)); } public DateOnly AddYears(int value) { return new DateOnly(Start.AddYears(value)); }
        public DateTime ToDateTime(TimeOnly time) { return new DateTime(day * DayParts.Ticks + time.Ticks); } public DateTime ToDateTime(TimeOnly time, DateTimeKind kind) { return new DateTime(day * DayParts.Ticks + time.Ticks, kind); }
        public void Deconstruct(out int year, out int month, out int day) { DateTime t = Start; year = t.Year; month = t.Month; day = t.Day; }
        public int CompareTo(DateOnly value) { return day < value.day ? -1 : day > value.day ? 1 : 0; } public int CompareTo(object value) { if (value == null) return 1; if (!(value is DateOnly)) throw new ArgumentException("Object must be of type DateOnly."); return CompareTo((DateOnly)value); }
        public bool Equals(DateOnly value) { return day == value.day; } public override bool Equals(object value) { return value is DateOnly && day == ((DateOnly)value).day; } public override int GetHashCode() { return day; }
        public static bool operator ==(DateOnly left, DateOnly right) { return left.day == right.day; } public static bool operator !=(DateOnly left, DateOnly right) { return left.day != right.day; }
        public static bool operator <(DateOnly left, DateOnly right) { return left.day < right.day; } public static bool operator >(DateOnly left, DateOnly right) { return left.day > right.day; } public static bool operator <=(DateOnly left, DateOnly right) { return left.day <= right.day; } public static bool operator >=(DateOnly left, DateOnly right) { return left.day >= right.day; }
        public string ToLongDateString() { return ToString("D", null); } public string ToShortDateString() { return ToString("d", null); } public override string ToString() { return ToString("d", null); } public string ToString(string format) { return ToString(format, null); } public string ToString(IFormatProvider provider) { return ToString("d", provider); }
        public string ToString(string format, IFormatProvider provider)
        {
            if (string.IsNullOrEmpty(format)) format = "d";
            if (format.Length == 1) { if (format == "o" || format == "O") { format = "yyyy'-'MM'-'dd"; provider = CultureInfo.InvariantCulture; } else if (format == "r" || format == "R") { format = "ddd, dd MMM yyyy"; provider = CultureInfo.InvariantCulture; } else if ("dDmMyY".IndexOf(format[0]) < 0) throw DayParts.Format(); }
            else if (!DayParts.Fits(format, ":tfFhHmszK")) throw DayParts.Format();
            return Start.ToString(format, provider);
        }
        static DateOnly Made(long ticks) { return new DateOnly((int)(ticks / DayParts.Ticks), true); }
        public static DateOnly Parse(string s) { return Parse(s, null, 0); } public static DateOnly Parse(string s, IFormatProvider provider) { return Parse(s, provider, 0); }
        public static DateOnly Parse(string s, IFormatProvider provider, DateTimeStyles style) { long t; DayParts.Read(s, null, null, false, provider, style, false, true, out t); return Made(t); }
        public static bool TryParse(string s, out DateOnly result) { return TryParse(s, null, 0, out result); } public static bool TryParse(string s, IFormatProvider provider, out DateOnly result) { return TryParse(s, provider, 0, out result); }
        public static bool TryParse(string s, IFormatProvider provider, DateTimeStyles style, out DateOnly result) { long t; bool b = DayParts.Read(s, null, null, false, provider, style, true, true, out t); result = b ? Made(t) : default(DateOnly); return b; }
        public static DateOnly ParseExact(string s, string format) { return ParseExact(s, format, null, 0); } public static DateOnly ParseExact(string s, string[] formats) { return ParseExact(s, formats, null, 0); }
        public static DateOnly ParseExact(string s, string format, IFormatProvider provider, DateTimeStyles style = 0) { Kernel.Need(s, "s"); Kernel.Need(format, "format"); long t; DayParts.Read(s, format, null, true, provider, style, false, true, out t); return Made(t); }
        public static DateOnly ParseExact(string s, string[] formats, IFormatProvider provider, DateTimeStyles style = 0) { Kernel.Need(s, "s"); Kernel.Need(formats, "formats"); long t; DayParts.Read(s, null, formats, true, provider, style, false, true, out t); return Made(t); }
        public static bool TryParseExact(string s, string format, out DateOnly result) { return TryParseExact(s, format, null, 0, out result); } public static bool TryParseExact(string s, string[] formats, out DateOnly result) { return TryParseExact(s, formats, null, 0, out result); }
        public static bool TryParseExact(string s, string format, IFormatProvider provider, DateTimeStyles style, out DateOnly result) { long t = 0; bool b = format != null && DayParts.Read(s, format, null, true, provider, style, true, true, out t); result = b ? Made(t) : default(DateOnly); return b; }
        public static bool TryParseExact(string s, string[] formats, IFormatProvider provider, DateTimeStyles style, out DateOnly result) { long t = 0; bool b = formats != null && DayParts.Read(s, null, formats, true, provider, style, true, true, out t); result = b ? Made(t) : default(DateOnly); return b; }
    }
    public readonly struct TimeOnly : IComparable, IFormattable, IComparable<TimeOnly>, IEquatable<TimeOnly>
    {
        readonly long ticks;
        public TimeOnly(long ticks) { if (ticks < 0 || ticks >= DayParts.Ticks) throw new ArgumentOutOfRangeException("ticks", "Ticks must be between 0 and and TimeOnly.MaxValue.Ticks."); this.ticks = ticks; }
        public TimeOnly(int hour, int minute) : this(hour, minute, 0) { } public TimeOnly(int hour, int minute, int second) { ticks = new DateTime(1, 1, 1, hour, minute, second).Ticks; }
        public TimeOnly(int hour, int minute, int second, int millisecond) { ticks = new DateTime(1, 1, 1, hour, minute, second, millisecond).Ticks; } public TimeOnly(int hour, int minute, int second, int millisecond, int microsecond) { ticks = new DateTime(1, 1, 1, hour, minute, second, millisecond, microsecond).Ticks; }
        public static TimeOnly MinValue { get { return default(TimeOnly); } } public static TimeOnly MaxValue { get { return new TimeOnly(DayParts.Ticks - 1); } }
        public int Hour { get { return (int)(ticks / 36000000000); } } public int Minute { get { return (int)(ticks / 600000000 % 60); } } public int Second { get { return (int)(ticks / 10000000 % 60); } } public int Millisecond { get { return (int)(ticks / 10000 % 1000); } } public int Microsecond { get { return (int)(ticks / 10 % 1000); } } public int Nanosecond { get { return (int)(ticks % 10) * 100; } } public long Ticks { get { return ticks; } }
        static TimeOnly Round(long t, out int days) { days = (int)(t / DayParts.Ticks); t %= DayParts.Ticks; if (t < 0) { t += DayParts.Ticks; days--; } return new TimeOnly(t); }
        public TimeOnly Add(TimeSpan value) { int n; return Round(ticks + value.Ticks % DayParts.Ticks, out n); } public TimeOnly Add(TimeSpan value, out int wrappedDays) { return Round(ticks + value.Ticks, out wrappedDays); }
        public TimeOnly AddHours(double value) { int n; return AddHours(value, out n); } public TimeOnly AddHours(double value, out int wrappedDays) { return Round(ticks + (long)(value * 36000000000), out wrappedDays); }
        public TimeOnly AddMinutes(double value) { int n; return AddMinutes(value, out n); } public TimeOnly AddMinutes(double value, out int wrappedDays) { return Round(ticks + (long)(value * 600000000), out wrappedDays); }
        public bool IsBetween(TimeOnly start, TimeOnly end) { return start.ticks <= end.ticks ? start.ticks <= ticks && end.ticks > ticks : start.ticks <= ticks || end.ticks > ticks; }
        public static TimeOnly FromTimeSpan(TimeSpan timeSpan) { return new TimeOnly(timeSpan.Ticks); } public static TimeOnly FromDateTime(DateTime dateTime) { return new TimeOnly(dateTime.Ticks % DayParts.Ticks); } public TimeSpan ToTimeSpan() { return new TimeSpan(ticks); }
        public void Deconstruct(out int hour, out int minute) { hour = Hour; minute = Minute; } public void Deconstruct(out int hour, out int minute, out int second) { hour = Hour; minute = Minute; second = Second; } public void Deconstruct(out int hour, out int minute, out int second, out int millisecond) { hour = Hour; minute = Minute; second = Second; millisecond = Millisecond; }
        public static TimeSpan operator -(TimeOnly t1, TimeOnly t2) { long t = t1.ticks - t2.ticks; return new TimeSpan(t < 0 ? t + DayParts.Ticks : t); }
        public int CompareTo(TimeOnly value) { return ticks < value.ticks ? -1 : ticks > value.ticks ? 1 : 0; } public int CompareTo(object value) { if (value == null) return 1; if (!(value is TimeOnly)) throw new ArgumentException("Object must be of type TimeOnly."); return CompareTo((TimeOnly)value); }
        public bool Equals(TimeOnly value) { return ticks == value.ticks; } public override bool Equals(object value) { return value is TimeOnly && ticks == ((TimeOnly)value).ticks; } public override int GetHashCode() { return ticks.GetHashCode(); }
        public static bool operator ==(TimeOnly left, TimeOnly right) { return left.ticks == right.ticks; } public static bool operator !=(TimeOnly left, TimeOnly right) { return left.ticks != right.ticks; }
        public static bool operator <(TimeOnly left, TimeOnly right) { return left.ticks < right.ticks; } public static bool operator >(TimeOnly left, TimeOnly right) { return left.ticks > right.ticks; } public static bool operator <=(TimeOnly left, TimeOnly right) { return left.ticks <= right.ticks; } public static bool operator >=(TimeOnly left, TimeOnly right) { return left.ticks >= right.ticks; }
        public string ToLongTimeString() { return ToString("T", null); } public string ToShortTimeString() { return ToString("t", null); } public override string ToString() { return ToString("t", null); } public string ToString(string format) { return ToString(format, null); } public string ToString(IFormatProvider provider) { return ToString("t", provider); }
        public string ToString(string format, IFormatProvider provider)
        {
            if (string.IsNullOrEmpty(format)) format = "t";
            if (format.Length == 1) { if (format == "o" || format == "O") { format = "HH':'mm':'ss'.'fffffff"; provider = CultureInfo.InvariantCulture; } else if (format == "r" || format == "R") { format = "HH':'mm':'ss"; provider = CultureInfo.InvariantCulture; } else if (format != "t" && format != "T") throw DayParts.Format(); }
            else if (!DayParts.Fits(format, "dMy/zk")) throw DayParts.Format();
            return new DateTime(ticks).ToString(format, provider);
        }
        public static TimeOnly Parse(string s) { return Parse(s, null, 0); } public static TimeOnly Parse(string s, IFormatProvider provider) { return Parse(s, provider, 0); }
        public static TimeOnly Parse(string s, IFormatProvider provider, DateTimeStyles style) { long t; DayParts.Read(s, null, null, false, provider, style, false, false, out t); return new TimeOnly(t % DayParts.Ticks); }
        public static bool TryParse(string s, out TimeOnly result) { return TryParse(s, null, 0, out result); } public static bool TryParse(string s, IFormatProvider provider, out TimeOnly result) { return TryParse(s, provider, 0, out result); }
        public static bool TryParse(string s, IFormatProvider provider, DateTimeStyles style, out TimeOnly result) { long t; bool b = DayParts.Read(s, null, null, false, provider, style, true, false, out t); result = b ? new TimeOnly(t % DayParts.Ticks) : default(TimeOnly); return b; }
        public static TimeOnly ParseExact(string s, string format) { return ParseExact(s, format, null, 0); } public static TimeOnly ParseExact(string s, string[] formats) { return ParseExact(s, formats, null, 0); }
        public static TimeOnly ParseExact(string s, string format, IFormatProvider provider, DateTimeStyles style = 0) { Kernel.Need(s, "s"); Kernel.Need(format, "format"); long t; DayParts.Read(s, format, null, true, provider, style, false, false, out t); return new TimeOnly(t % DayParts.Ticks); }
        public static TimeOnly ParseExact(string s, string[] formats, IFormatProvider provider, DateTimeStyles style = 0) { Kernel.Need(s, "s"); Kernel.Need(formats, "formats"); long t; DayParts.Read(s, null, formats, true, provider, style, false, false, out t); return new TimeOnly(t % DayParts.Ticks); }
        public static bool TryParseExact(string s, string format, out TimeOnly result) { return TryParseExact(s, format, null, 0, out result); } public static bool TryParseExact(string s, string[] formats, out TimeOnly result) { return TryParseExact(s, formats, null, 0, out result); }
        public static bool TryParseExact(string s, string format, IFormatProvider provider, DateTimeStyles style, out TimeOnly result) { long t = 0; bool b = format != null && DayParts.Read(s, format, null, true, provider, style, true, false, out t); result = b ? new TimeOnly(t % DayParts.Ticks) : default(TimeOnly); return b; }
        public static bool TryParseExact(string s, string[] formats, IFormatProvider provider, DateTimeStyles style, out TimeOnly result) { long t = 0; bool b = formats != null && DayParts.Read(s, null, formats, true, provider, style, true, false, out t); result = b ? new TimeOnly(t % DayParts.Ticks) : default(TimeOnly); return b; }
    }
}
