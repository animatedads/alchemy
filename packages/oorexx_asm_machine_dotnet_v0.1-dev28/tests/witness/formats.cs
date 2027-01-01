// formats.cs COUNT SEED - random numbers in random formats, one a line: kind, value, format and the text, for tests/test_formats.rex (dev26).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System; using System.Globalization; using System.Text;
class P {
    static string Hex(string s) { var b = new StringBuilder(); foreach (byte x in Encoding.UTF8.GetBytes(s)) b.Append(x.ToString("X2")); return b.ToString(); }
    static void Main(string[] a) {
        int count = int.Parse(a[0]); var r = new Random(int.Parse(a[1])); string abc = "00##..,,%;;E+-'\"\\ xe0#0,.0#"; string std = "CDEFGNPRXBcdefgnprxb";
        for (int i = 0; i < count; i++) {
            string f; if (r.Next(3) == 0) { f = std[r.Next(std.Length)] + (r.Next(4) == 0 ? "" : r.Next(r.Next(2) == 0 ? 5 : 22).ToString()); } else { var b = new StringBuilder(); int n = 1 + r.Next(11); for (int k = 0; k < n; k++) b.Append(abc[r.Next(abc.Length)]); f = b.ToString(); }
            string v, t, kind; Func<string> go;
            switch (r.Next(5)) {
                case 0: { int x = r.Next(3) == 0 ? r.Next(-50, 50) : (int)(r.NextInt64() >> r.Next(32, 60)); v = x.ToString(); kind = "W4"; go = () => x.ToString(f); break; }
                case 1: { long x = r.NextInt64(long.MinValue, long.MaxValue) >> r.Next(0, 60); v = x.ToString(); kind = "W8"; go = () => x.ToString(f); break; }
                case 2: { var x = new decimal(r.Next(), r.Next(3) == 0 ? r.Next() : 0, r.Next(4) == 0 ? r.Next() : 0, r.Next(2) == 0, (byte)r.Next(r.Next(2) == 0 ? 6 : 29)); v = x.ToString(); kind = "D0"; go = () => x.ToString(f); break; }
                case 3: { double x = r.Next(3) == 0 ? r.Next(-2000, 2000) / 16.0 : r.Next(2) == 0 ? (r.NextDouble() - 0.5) * Math.Pow(10, r.Next(-6, 12)) : BitConverter.Int64BitsToDouble(r.NextInt64(long.MinValue, long.MaxValue)); if (Math.Abs(x) < 1e-290) x = 0; v = BitConverter.DoubleToUInt64Bits(x).ToString(); kind = "F8"; go = () => x.ToString(f); break; }
                default: { float x = r.Next(2) == 0 ? r.Next(-2000, 2000) / 8f : (float)((r.NextDouble() - 0.5) * Math.Pow(10, r.Next(-6, 12))); v = BitConverter.SingleToUInt32Bits(x).ToString(); kind = "F4"; go = () => x.ToString(f); break; }
            }
            try { t = go(); } catch (FormatException) { t = "INVALID"; }
            Console.WriteLine(kind + " " + v + " " + Hex(f) + " " + Hex(t));
        }
    }
}
