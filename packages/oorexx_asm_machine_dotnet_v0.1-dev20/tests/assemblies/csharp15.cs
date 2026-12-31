// csharp15.cs - System.DateTime and System.TimeSpan as programs use them (0.1-dev11).
// Nothing here reads the clock: every line is the same on every run.  What the .NET runtime prints is csharp15.expected.
// Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
using System.Collections.Generic;
class P
{
    static void Main()
    {
        DateTime a = new DateTime(2026, 12, 31, 6, 45, 7), b = new DateTime(2024, 2, 29), c = new DateTime(2027, 1, 1, 13, 5, 9, 123);
        Console.WriteLine(a); Console.WriteLine(b); Console.WriteLine(c); Console.WriteLine(a.ToString()); Console.WriteLine(new DateTime()); Console.WriteLine(DateTime.MinValue + "|" + DateTime.MaxValue);
        Console.WriteLine(a.Year + " " + a.Month + " " + a.Day + " " + a.Hour + " " + a.Minute + " " + a.Second + " " + c.Millisecond + " " + a.DayOfYear + " " + a.Ticks + " " + c.Ticks);
        Console.WriteLine(a.DayOfWeek + " " + b.DayOfWeek + " " + (int)a.DayOfWeek + " " + (a.DayOfWeek == DayOfWeek.Thursday) + " " + a.Kind + " " + a.Date + " " + a.TimeOfDay + " " + c.TimeOfDay);
        Console.WriteLine(a.AddDays(1)); Console.WriteLine(a.AddDays(-365.5)); Console.WriteLine(a.AddHours(20)); Console.WriteLine(a.AddMinutes(90)); Console.WriteLine(a.AddSeconds(-8)); Console.WriteLine(c.AddMilliseconds(877).ToString("HH:mm:ss.fff"));
        Console.WriteLine(b.AddMonths(12)); Console.WriteLine(b.AddYears(1)); Console.WriteLine(b.AddYears(4)); Console.WriteLine(new DateTime(2026, 1, 31).AddMonths(1)); Console.WriteLine(new DateTime(2026, 3, 31).AddMonths(-1)); Console.WriteLine(a.AddMonths(-25)); Console.WriteLine(a.AddTicks(1).Ticks);
        Console.WriteLine(a.AddDays(0.1).ToString("o")); Console.WriteLine(a.AddSeconds(0.0004).ToString("o")); Console.WriteLine(a.AddSeconds(0.0006).ToString("o")); Console.WriteLine(a.AddMilliseconds(0.5).ToString("o")); Console.WriteLine(a.AddHours(1.0 / 3).ToString("o"));
        TimeSpan gap = c - a, day = TimeSpan.FromDays(1), odd = new TimeSpan(1, 2, 3, 4, 5), neg = a - c;
        Console.WriteLine(gap); Console.WriteLine(day); Console.WriteLine(odd); Console.WriteLine(neg); Console.WriteLine(TimeSpan.Zero); Console.WriteLine(new TimeSpan(12, 30, 0)); Console.WriteLine(new TimeSpan(1)); Console.WriteLine(new TimeSpan(100, 0, 0)); Console.WriteLine(TimeSpan.FromSeconds(0.5)); Console.WriteLine(TimeSpan.FromMilliseconds(1.5)); Console.WriteLine(TimeSpan.FromHours(-1.25)); Console.WriteLine(TimeSpan.FromMinutes(1.0 / 3));
        Console.WriteLine(odd.Days + " " + odd.Hours + " " + odd.Minutes + " " + odd.Seconds + " " + odd.Milliseconds + " " + odd.Ticks + " " + neg.Days + " " + neg.Hours + " " + neg.Seconds);
        Console.WriteLine(odd.TotalDays + " " + odd.TotalHours + " " + odd.TotalMinutes + " " + odd.TotalSeconds + " " + odd.TotalMilliseconds + " " + gap.TotalHours + " " + new TimeSpan(1).TotalSeconds + " " + new TimeSpan(7).TotalDays);
        Console.WriteLine((odd + day) + " " + (odd - day) + " " + (-odd) + " " + odd.Add(day) + " " + odd.Subtract(day) + " " + odd.Duration() + " " + neg.Duration() + " " + (odd > day) + " " + (odd == new TimeSpan(1, 2, 3, 4, 5)) + " " + odd.CompareTo(day));
        Console.WriteLine((a + day) + " " + (a - day) + " " + a.Add(odd) + " " + a.Subtract(odd) + " " + a.Subtract(b) + " " + (a - b).Days + " " + (a < c) + " " + (a == new DateTime(2026, 12, 31, 6, 45, 7)) + " " + a.CompareTo(c) + " " + DateTime.Compare(c, a) + " " + a.Equals(c) + " " + (a >= b));
        Console.WriteLine(DateTime.DaysInMonth(2024, 2) + " " + DateTime.DaysInMonth(2026, 2) + " " + DateTime.IsLeapYear(2000) + " " + DateTime.IsLeapYear(1900) + " " + DateTime.IsLeapYear(2028) + " " + new DateTime(2000, 1, 1).DayOfWeek + " " + new DateTime(1, 1, 1).DayOfWeek + " " + new DateTime(9999, 12, 31).DayOfYear + " " + new DateTime(630822816000000000).Year);
        Console.WriteLine(a.ToString("yyyy-MM-dd")); Console.WriteLine(a.ToString("yyyy-MM-dd HH:mm:ss")); Console.WriteLine(c.ToString("dd/MM/yy h:mm tt")); Console.WriteLine(c.ToString("d MMM yyyy, dddd")); Console.WriteLine(a.ToString("ddd d MMMM yyyy 'at' HH\\hmm"));
        Console.WriteLine(c.ToString("H:m:s.f ff fff ffff fffffff")); Console.WriteLine(a.ToString("hh:mm:ss tt")); Console.WriteLine(new DateTime(2026, 5, 9, 0, 3, 4).ToString("h:m:s tt M/d/y yy yyy yyyyy"));
        Console.WriteLine(a.ToString("o")); Console.WriteLine(a.ToString("s")); Console.WriteLine(a.ToString("d")); Console.WriteLine(a.ToString("D")); Console.WriteLine(a.ToString("t")); Console.WriteLine(a.ToString("T")); Console.WriteLine(a.ToString("g")); Console.WriteLine(a.ToString("G")); Console.WriteLine(a.ToString("f")); Console.WriteLine(a.ToString("F")); Console.WriteLine(a.ToString("u")); Console.WriteLine(a.ToString("M")); Console.WriteLine(a.ToString("Y")); Console.WriteLine(a.ToString("R"));
        Console.WriteLine(a.ToShortDateString() + "|" + a.ToLongDateString() + "|" + a.ToShortTimeString() + "|" + a.ToLongTimeString());
        Console.WriteLine($"{a:yyyy-MM-dd} {a:HH:mm} {gap} {a,25} {odd.TotalHours:F2} {String.Format("{0:dd.MM.yyyy}", b)}");
        Console.WriteLine(DateTime.Parse("2026-12-31")); Console.WriteLine(DateTime.Parse("2026-12-31 14:30:05")); Console.WriteLine(DateTime.Parse("2026-12-31T14:30:05").ToString("o")); Console.WriteLine(DateTime.Parse("2026-12-31T14:30:05.25").ToString("o")); Console.WriteLine(DateTime.Parse("12/31/2026")); Console.WriteLine(DateTime.Parse("12/31/2026 6:45:07"));
        DateTime p; Console.WriteLine(DateTime.TryParse("2026-02-30", out p) + " " + p + " " + DateTime.TryParse("2024-02-29 23:59:59", out p) + " " + p + " " + DateTime.TryParse("nonsense", out p));
        try { Console.WriteLine(new DateTime(2026, 2, 30)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(new DateTime(2026, 13, 1)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(new DateTime(2026, 1, 1, 24, 0, 0)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(DateTime.MaxValue.AddDays(1)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(DateTime.MinValue.AddTicks(-1)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(a.AddMonths(120001)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(DateTime.Parse("31/12/2026")); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(TimeSpan.FromDays(1e10)); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(TimeSpan.MaxValue + day); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(new DateTime(-1)); } catch (Exception e) { Console.WriteLine(e.Message); }
        Console.WriteLine(TimeSpan.MaxValue + " " + TimeSpan.MinValue + " " + TimeSpan.TicksPerDay + " " + TimeSpan.TicksPerSecond + " " + TimeSpan.FromDays(double.Epsilon) + " " + TimeSpan.FromSeconds(1.23456789));
        // what programs do with them
        DateTime due = new DateTime(2026, 12, 24).AddDays(30); int late = (new DateTime(2027, 2, 1) - due).Days;
        Console.WriteLine("due " + due.ToString("yyyy-MM-dd") + ", " + late + " days late, a " + due.DayOfWeek);
        DateTime born = new DateTime(1990, 7, 15), on = new DateTime(2026, 7, 14); int age = on.Year - born.Year; if (born > on.AddYears(-age)) age--; Console.WriteLine("age " + age);
        DateTime first = new DateTime(2027, 2, 1); DateTime last = first.AddMonths(1).AddDays(-1); int work = 0; for (DateTime x = first; x <= last; x = x.AddDays(1)) if (x.DayOfWeek != DayOfWeek.Saturday && x.DayOfWeek != DayOfWeek.Sunday) work++;
        Console.WriteLine("February 2027 ends on the " + last.Day + " and has " + work + " working days");
        var when = new List<DateTime> { c, a, b }; when.Sort(); foreach (DateTime w in when) Console.Write(w.ToString("yyyy-MM-dd") + " "); Console.WriteLine(when.Contains(new DateTime(2024, 2, 29)) + " " + when.IndexOf(a));
        var log = new Dictionary<DateTime, string> { { b, "leap" } }; log[a.Date] = "new year's eve"; Console.WriteLine(log[b] + ", " + log[new DateTime(2026, 12, 31)] + ", " + log.Count + ", " + log.ContainsKey(a));
        TimeSpan shift = new TimeSpan(8, 30, 0); TimeSpan total = TimeSpan.Zero; for (int k = 0; k < 5; k++) total += shift; Console.WriteLine("a week of work: " + total + ", " + total.TotalHours + " hours, " + (int)total.TotalMinutes + " minutes");
        object boxed = a; Console.WriteLine(boxed + " " + (boxed is DateTime) + " " + ((DateTime)boxed).Year + " " + boxed.Equals(a) + " " + new DateTime(2026, 12, 31, 6, 45, 7, DateTimeKind.Utc).Kind + " " + new DateTime(2026, 12, 31, 6, 45, 7, DateTimeKind.Utc).ToString("o") + " " + DateTime.SpecifyKind(a, DateTimeKind.Utc).ToString("u"));
    }
}
