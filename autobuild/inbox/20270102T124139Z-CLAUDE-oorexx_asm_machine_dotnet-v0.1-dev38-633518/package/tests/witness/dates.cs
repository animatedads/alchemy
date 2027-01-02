// dates.cs COUNT SEED - random dates, spans, formats and texts, and what .NET makes of them (dev27).  Run with TZ=UTC.
// A line: what, arguments and the result in hexadecimal UTF-8.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System; using System.Globalization; using System.Text;
class P
{
    static Random r; static string Hex(string s) { return s.Length == 0 ? "-" : Convert.ToHexString(Encoding.UTF8.GetBytes(s)); }
    static string One(params string[] a) { return a[r.Next(a.Length)]; }
    static DateTime Day() { long t = r.NextInt64(DateTime.MinValue.Ticks, DateTime.MaxValue.Ticks); if (r.Next(3) > 0) t = new DateTime(1940 + r.Next(120), 1 + r.Next(12), 1 + r.Next(28), r.Next(24), r.Next(60), r.Next(60)).Ticks + (r.Next(2) == 0 ? 0 : r.Next(10000000)); if (r.Next(4) == 0) t -= t % TimeSpan.TicksPerDay; return new DateTime(t, (DateTimeKind)r.Next(3)); }
    static TimeSpan Span() { switch (r.Next(5)) { case 0: return new TimeSpan(r.NextInt64(long.MinValue, long.MaxValue)); case 1: return new TimeSpan(r.Next(-3, 30), r.Next(24), r.Next(60), r.Next(60)); case 2: return new TimeSpan(r.Next(-100000, 100000)); default: return new TimeSpan(r.Next(24), r.Next(60), r.Next(60)) + new TimeSpan(r.Next(2) * r.Next(10000000)); } }
    static string Piece(bool span) { if (span) return One("d", "dd", "ddd", "h", "hh", "m", "mm", "s", "ss", "f", "ff", "fff", "fffffff", "F", "FFF", "FFFFFFF", "\\:", "\\.", "\\:", "' '", "'h'", "%d", "%h", ":"); return One("d", "dd", "ddd", "dddd", "M", "MM", "MMM", "MMMM", "y", "yy", "yyy", "yyyy", "yyyyy", "h", "hh", "H", "HH", "m", "mm", "s", "ss", "f", "fff", "fffffff", "F", ".FFF", "FFFFFFF", "t", "tt", "z", "zz", "zzz", "K", "g", "/", "-", ":", " ", ",", ".", "'x y'", "\"T\"", "\\d", "T", "q", "%d", "%", "hhh", "'"); }
    static string Format(bool span) { if (!span && r.Next(5) == 0) return One("yyyy-MM-dd", "dd/MM/yyyy HH:mm", "d MMM yyyy", "yyyyMMddHHmmss", "ddd dd MMM yyyy h:mm tt", "yyyy-MM-ddTHH:mm:sszzz", "MM/dd/yy", "HH:mm:ss.FFF dd-MM-yyyy", "dddd d MMMM yyyy", "yyyy-MM-ddTHH:mm:ss.fffK"); if (r.Next(6) == 0) return span ? One("c", "t", "T", "g", "G", "x") : One("d", "D", "f", "F", "g", "G", "m", "M", "o", "O", "r", "R", "s", "t", "T", "u", "U", "y", "Y", "x", "K"); string f = ""; int n = 1 + r.Next(7); while (n-- > 0) f += Piece(span); return f; }
    static string Mutate(string s) { if (s.Length == 0 || r.Next(4) > 0) return s; int p = r.Next(s.Length); switch (r.Next(4)) { case 0: return s.Remove(p, 1); case 1: return s.Insert(p, One("0", "1", " ", ":", "x", "-")); case 2: return s + One(" ", "0", "Z", "x"); default: return s.Substring(0, p) + One("9", "3", " ", "a") + s.Substring(p + 1); } }
    static string N(int a) { return r.Next(2) == 0 ? a.ToString() : a.ToString("00"); }
    static string DateOf() { int y = r.Next(4) == 0 ? r.Next(100) : 1900 + r.Next(200), m = 1 + r.Next(r.Next(8) == 0 ? 14 : 12), d = 1 + r.Next(r.Next(8) == 0 ? 32 : 28); string Y = y < 100 ? y.ToString("00") : y.ToString(), mn = CultureInfo.InvariantCulture.DateTimeFormat.GetMonthName(Math.Min(m, 12)); if (r.Next(2) == 0) mn = mn.Substring(0, 3); string q = One("/", "-", ".", "/", "-"); switch (r.Next(12)) { case 0: case 1: case 2: return y + q + N(m) + q + N(d); case 3: case 4: case 5: return N(m) + q + N(d) + q + Y; case 6: return N(d) + " " + mn + " " + Y; case 7: return mn + " " + N(d) + ", " + Y; case 8: return N(d) + "-" + mn + "-" + Y; case 9: return One("Mon", "Tue", "Wednesday", "Fri", "Sun") + ", " + N(d) + " " + mn + " " + Y; case 10: return mn + " " + y; default: return y + "-" + N(m); } }
    static string TimeOf() { string s = N(r.Next(r.Next(8) == 0 ? 26 : 24)) + ":" + N(r.Next(r.Next(12) == 0 ? 62 : 60)); if (r.Next(2) == 0) s += ":" + N(r.Next(60)); if (r.Next(4) == 0 && s.Length > 6) s += "." + r.Next(100000); if (r.Next(5) == 0) s += One(" AM", " PM", "pm", " am"); return s; }
    static string Text() { string s = DateOf(); if (r.Next(2) == 0) s += One(" ", " ", "T", "  ") + TimeOf() + One("", "", "", "Z", " GMT", "+02:00", "-0530", " +1", "+01"); return s; }
    static string R(Func<string> f) { try { return Hex(f()); } catch (Exception e) { return "!" + Hex(e.GetType().Name + " " + e.Message); } }
    static void Main(string[] a)
    {
        int n = int.Parse(a[0]); r = new Random(int.Parse(a[1])); var inv = CultureInfo.InvariantCulture; var gb = new CultureInfo("en-GB"); var styles = new[] { 0, 0, 0, 7, 16, 64, 80, 128, 32 };
        for (int i = 0; i < n; i++)
        {
            bool b = r.Next(2) == 0; var c = b ? gb : inv; string g = b ? "gb" : "inv";
            switch (r.Next(8))
            {
                case 0: case 1: { var d = Day(); string f = Format(false); Console.WriteLine("T " + g + " " + d.Ticks + " " + (int)d.Kind + " " + Hex(f) + " " + R(() => d.ToString(f, c))); break; }
                case 2: { var d = Day(); int o = r.Next(-56, 57) * 15; if (d.Year < 2 || d.Year > 9998) break; var x = new DateTimeOffset(DateTime.SpecifyKind(d, 0), TimeSpan.FromMinutes(o)); string f = Format(false); Console.WriteLine("O " + g + " " + d.Ticks + " " + o + " " + Hex(f) + " " + R(() => x.ToString(f, c))); break; }
                case 3: case 4: { string s = Mutate(Text()); int st = styles[r.Next(styles.Length)]; if (st == 7) st = 0; Console.WriteLine("P " + g + " " + st + " " + Hex(s) + " - " + R(() => { var d = DateTime.Parse(s, c, (DateTimeStyles)st); return d.Ticks + "," + (int)d.Kind; })); break; }
                case 5: { var d = Day(); string f = Format(false), s; try { s = Mutate(d.ToString(f, c)); } catch (FormatException) { s = "1"; } int st = styles[r.Next(styles.Length)]; string z = R(() => { var x = DateTime.ParseExact(s, f, c, (DateTimeStyles)st); return x.Ticks + "," + (int)x.Kind; }); Console.WriteLine("X " + g + " " + st + " " + Hex(s) + " " + Hex(f) + " " + z); break; }
                case 6: { var t = Span(); string f = Format(true); Console.WriteLine("S " + g + " " + t.Ticks + " 0 " + Hex(f) + " " + R(() => t.ToString(f, c))); break; }
                default: { var t = Span(); string f = Format(true), s; try { s = Mutate(t.ToString(f, c)); } catch (FormatException) { s = "1"; } if (r.Next(2) == 0) { s = Mutate(t.ToString(One("c", "g", "G"), c)); Console.WriteLine("Q " + g + " 0 " + Hex(s) + " - " + R(() => TimeSpan.Parse(s, c).Ticks.ToString())); } else Console.WriteLine("E " + g + " 0 " + Hex(s) + " " + Hex(f) + " " + R(() => TimeSpan.ParseExact(s, f, c).Ticks.ToString())); break; }
            }
        }
    }
}
