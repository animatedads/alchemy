// Offset.cs - DateTimeOffset for the .NET chip (dev27): a DateTime in UTC and an offset in minutes.  Its texts come from the chip
// (CilDateText.cls).  Every check and text was measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp82.cs, csharp86.cs).
// The machine has no time zone: local time is UTC.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Globalization;
using Alchemy;
namespace System
{
    public struct DateTimeOffset : IComparable, IFormattable, IComparable<DateTimeOffset>, IEquatable<DateTimeOffset>
    {
        public static readonly DateTimeOffset MinValue = new DateTimeOffset(0L, TimeSpan.Zero), MaxValue = new DateTimeOffset(DateTime.MaxValue.Ticks, TimeSpan.Zero), UnixEpoch = new DateTimeOffset(621355968000000000, TimeSpan.Zero);
        readonly DateTime utc; readonly int minutes;
        static int Checked(TimeSpan offset) { long t = offset.Ticks; if (t % 600000000 != 0) throw new ArgumentException("Offset must be specified in whole minutes.", "offset"); if (t < -504000000000 || t > 504000000000) throw new ArgumentOutOfRangeException("offset", "Offset must be within plus or minus 14 hours."); return (int)(t / 600000000); }
        static DateTime Utc(long clock, int m) { long t = clock - m * 600000000L; if (t < 0 || t > 3155378975999999999) throw new ArgumentOutOfRangeException("offset", "The UTC time represented when the offset is applied must be between year 0 and 10,000."); return new DateTime(t, DateTimeKind.Utc); }
        DateTimeOffset(DateTime u, int m) { utc = u; minutes = m; }
        public DateTimeOffset(DateTime dateTime) { minutes = 0; utc = DateTime.SpecifyKind(dateTime, DateTimeKind.Utc); }
        public DateTimeOffset(DateTime dateTime, TimeSpan offset)
        {
            if (dateTime.Kind == DateTimeKind.Local) { if (offset != TimeSpan.Zero) throw new ArgumentException("The UTC Offset of the local dateTime parameter does not match the offset argument.", "offset"); }
            else if (dateTime.Kind == DateTimeKind.Utc) { if (offset != TimeSpan.Zero) throw new ArgumentException("The UTC Offset for Utc DateTime instances must be 0.", "offset"); }
            minutes = Checked(offset); utc = Utc(dateTime.Ticks, minutes);
        }
        public DateTimeOffset(long ticks, TimeSpan offset) { minutes = Checked(offset); utc = Utc(new DateTime(ticks).Ticks, minutes); }
        public DateTimeOffset(int year, int month, int day, int hour, int minute, int second, TimeSpan offset) { minutes = Checked(offset); utc = Utc(new DateTime(year, month, day, hour, minute, second).Ticks, minutes); }
        public DateTimeOffset(int year, int month, int day, int hour, int minute, int second, int millisecond, TimeSpan offset) { minutes = Checked(offset); utc = Utc(new DateTime(year, month, day, hour, minute, second, millisecond).Ticks, minutes); }
        public static DateTimeOffset Now { get { return new DateTimeOffset(DateTime.UtcNow, 0); } }
        public static DateTimeOffset UtcNow { get { return new DateTimeOffset(DateTime.UtcNow, 0); } }
        public DateTime DateTime { get { return new DateTime(utc.Ticks + minutes * 600000000L); } }
        public DateTime UtcDateTime { get { return DateTime.SpecifyKind(utc, DateTimeKind.Utc); } }
        public DateTime LocalDateTime { get { return DateTime.SpecifyKind(utc, DateTimeKind.Local); } }
        public TimeSpan Offset { get { return new TimeSpan(minutes * 600000000L); } }
        public int TotalOffsetMinutes { get { return minutes; } }
        public DateTime Date { get { return DateTime.Date; } }
        public int Year { get { return DateTime.Year; } } public int Month { get { return DateTime.Month; } } public int Day { get { return DateTime.Day; } } public int Hour { get { return DateTime.Hour; } } public int Minute { get { return DateTime.Minute; } } public int Second { get { return DateTime.Second; } } public int Millisecond { get { return DateTime.Millisecond; } } public int Microsecond { get { return DateTime.Microsecond; } } public int Nanosecond { get { return DateTime.Nanosecond; } }
        public DayOfWeek DayOfWeek { get { return DateTime.DayOfWeek; } } public int DayOfYear { get { return DateTime.DayOfYear; } } public TimeSpan TimeOfDay { get { return DateTime.TimeOfDay; } }
        public long Ticks { get { return DateTime.Ticks; } } public long UtcTicks { get { return utc.Ticks; } }
        DateTimeOffset At(DateTime clock) { return new DateTimeOffset(Utc(clock.Ticks, minutes), minutes); }
        public DateTimeOffset Add(TimeSpan timeSpan) { return At(DateTime.Add(timeSpan)); } public DateTimeOffset AddDays(double days) { return At(DateTime.AddDays(days)); } public DateTimeOffset AddHours(double hours) { return At(DateTime.AddHours(hours)); } public DateTimeOffset AddMinutes(double minutes) { return At(DateTime.AddMinutes(minutes)); } public DateTimeOffset AddSeconds(double seconds) { return At(DateTime.AddSeconds(seconds)); } public DateTimeOffset AddMilliseconds(double milliseconds) { return At(DateTime.AddMilliseconds(milliseconds)); } public DateTimeOffset AddMicroseconds(double microseconds) { return At(DateTime.AddMicroseconds(microseconds)); } public DateTimeOffset AddTicks(long ticks) { return At(DateTime.AddTicks(ticks)); } public DateTimeOffset AddMonths(int months) { return At(DateTime.AddMonths(months)); } public DateTimeOffset AddYears(int years) { return At(DateTime.AddYears(years)); }
        public TimeSpan Subtract(DateTimeOffset value) { return new TimeSpan(utc.Ticks - value.utc.Ticks); } public DateTimeOffset Subtract(TimeSpan value) { return At(DateTime.Subtract(value)); }
        public DateTimeOffset ToOffset(TimeSpan offset) { int m = Checked(offset); long t = utc.Ticks + m * 600000000L; if (t < 0 || t > 3155378975999999999) throw new ArgumentOutOfRangeException("t", "The added or subtracted value results in an un-representable DateTime."); return new DateTimeOffset(utc, m); }
        public DateTimeOffset ToUniversalTime() { return new DateTimeOffset(utc, 0); } public DateTimeOffset ToLocalTime() { return new DateTimeOffset(utc, 0); }
        public long ToUnixTimeSeconds() { return utc.Ticks / 10000000 - 62135596800; } public long ToUnixTimeMilliseconds() { return utc.Ticks / 10000 - 62135596800000; }
        static Exception Unix(string name, long value, string text) { return Environment.Version.Major >= 10 ? new ArgumentOutOfRangeException(name, value, text) : new ArgumentOutOfRangeException(name, text); }
        public static DateTimeOffset FromUnixTimeSeconds(long seconds) { if (seconds < -62135596800 || seconds > 253402300799) throw Unix("seconds", seconds, "Valid values are between -62135596800 and 253402300799, inclusive."); return new DateTimeOffset(seconds * 10000000 + 621355968000000000, TimeSpan.Zero); }
        public static DateTimeOffset FromUnixTimeMilliseconds(long milliseconds) { if (milliseconds < -62135596800000 || milliseconds > 253402300799999) throw Unix("milliseconds", milliseconds, "Valid values are between -62135596800000 and 253402300799999, inclusive."); return new DateTimeOffset(milliseconds * 10000 + 621355968000000000, TimeSpan.Zero); }
        public static int Compare(DateTimeOffset first, DateTimeOffset second) { return DateTime.Compare(first.utc, second.utc); } public int CompareTo(DateTimeOffset other) { return DateTime.Compare(utc, other.utc); }
        int IComparable.CompareTo(object obj) { if (obj == null) return 1; if (!(obj is DateTimeOffset)) throw new ArgumentException("Object must be of type DateTimeOffset."); return CompareTo((DateTimeOffset)obj); }
        public bool Equals(DateTimeOffset other) { return utc == other.utc; } public override bool Equals(object obj) { return obj is DateTimeOffset && utc == ((DateTimeOffset)obj).utc; } public static bool Equals(DateTimeOffset first, DateTimeOffset second) { return first.utc == second.utc; } public bool EqualsExact(DateTimeOffset other) { return utc == other.utc && minutes == other.minutes; }
        public override int GetHashCode() { return utc.GetHashCode(); }
        public static implicit operator DateTimeOffset(DateTime dateTime) { return new DateTimeOffset(dateTime); }
        public static DateTimeOffset operator +(DateTimeOffset a, TimeSpan b) { return a.Add(b); } public static DateTimeOffset operator -(DateTimeOffset a, TimeSpan b) { return a.Subtract(b); } public static TimeSpan operator -(DateTimeOffset a, DateTimeOffset b) { return a.Subtract(b); }
        public static bool operator ==(DateTimeOffset a, DateTimeOffset b) { return a.utc == b.utc; } public static bool operator !=(DateTimeOffset a, DateTimeOffset b) { return a.utc != b.utc; } public static bool operator <(DateTimeOffset a, DateTimeOffset b) { return a.utc < b.utc; } public static bool operator <=(DateTimeOffset a, DateTimeOffset b) { return a.utc <= b.utc; } public static bool operator >(DateTimeOffset a, DateTimeOffset b) { return a.utc > b.utc; } public static bool operator >=(DateTimeOffset a, DateTimeOffset b) { return a.utc >= b.utc; }
        public override string ToString() { return ToString(null, null); } public string ToString(string format) { return ToString(format, null); } public string ToString(IFormatProvider formatProvider) { return ToString(null, formatProvider); }
        public string ToString(string format, IFormatProvider formatProvider) { return Kernel.DateText(Ticks, minutes, format, formatProvider); }
        static bool Read(string input, object format, bool exact, IFormatProvider provider, DateTimeStyles styles, bool quiet, out DateTimeOffset result)
        {
            long ticks; int m; result = default(DateTimeOffset); if (!Kernel.DateRead(input, format, exact, (int)styles, quiet, out ticks, out m, provider)) return false;
            long t = ticks - m * 600000000L; if (t < 0 || t > 3155378975999999999) { if (quiet) return false; throw new FormatException("The UTC representation of the date '" + input + "' falls outside the year range 1-9999."); }
            result = new DateTimeOffset(new DateTime(t, DateTimeKind.Utc), (styles & DateTimeStyles.AdjustToUniversal) != 0 ? 0 : m); return true;
        }
        public static DateTimeOffset Parse(string input) { return Parse(input, null, 0); } public static DateTimeOffset Parse(string input, IFormatProvider formatProvider) { return Parse(input, formatProvider, 0); }
        public static DateTimeOffset Parse(string input, IFormatProvider formatProvider, DateTimeStyles styles) { DateTimeOffset r; Read(input, null, false, formatProvider, styles, false, out r); return r; }
        public static bool TryParse(string input, out DateTimeOffset result) { return Read(input, null, false, null, 0, true, out result); } public static bool TryParse(string input, IFormatProvider formatProvider, out DateTimeOffset result) { return Read(input, null, false, formatProvider, 0, true, out result); }
        public static bool TryParse(string input, IFormatProvider formatProvider, DateTimeStyles styles, out DateTimeOffset result) { return Read(input, null, false, formatProvider, styles, true, out result); }
        public static DateTimeOffset ParseExact(string input, string format, IFormatProvider formatProvider) { return ParseExact(input, format, formatProvider, 0); }
        public static DateTimeOffset ParseExact(string input, string format, IFormatProvider formatProvider, DateTimeStyles styles) { DateTimeOffset r; Read(input, format, true, formatProvider, styles, false, out r); return r; } public static DateTimeOffset ParseExact(string input, string[] formats, IFormatProvider formatProvider, DateTimeStyles styles) { DateTimeOffset r; Read(input, formats, true, formatProvider, styles, false, out r); return r; }
        public static bool TryParseExact(string input, string format, IFormatProvider formatProvider, DateTimeStyles styles, out DateTimeOffset result) { return Read(input, format, true, formatProvider, styles, true, out result); } public static bool TryParseExact(string input, string[] formats, IFormatProvider formatProvider, DateTimeStyles styles, out DateTimeOffset result) { return Read(input, formats, true, formatProvider, styles, true, out result); }
    }
}
