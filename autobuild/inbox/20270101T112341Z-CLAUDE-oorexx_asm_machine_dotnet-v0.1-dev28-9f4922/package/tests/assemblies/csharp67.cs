using System; using System.Globalization;
class P { static void T(string w, Func<string> f) { string s; try { s = f(); } catch (Exception e) { s = e.GetType().Name + " " + e.Message; } Console.Write(w + "=" + s + "|"); }
 static void Main() {
  string[] fs = { "C", "C0", "c3", "D", "D5", "d12", "E", "e2", "E0", "E10", "F", "F0", "F5", "G", "G1", "G3", "g4", "G10", "G20", "N", "N0", "N3", "P", "P0", "p1", "R", "X", "x8", "B", "b12", "Z", "D1234", "0", "00000", "#", "#,##0.00", "#,#", "0.0#", "0.###", "#.##", "0,", "0,,.0", "#,##0,.0", "0%", "0.0 %", "0.00E+00", "0.0e0", "#E-0", "0E+000", "##0.0##E+0", "(000) 000-0000", "0;(0)", "0.0;-;zero", "#;neg #;nil", "0;;", "'a'0\"b;\"", "\\#0", "0.00 kg", "x", "0 x", "000,000", "0.0.0", ",0", "0,0.00", "%0", "0'", "\\", "-0", "+0;-0;0", "#,##0.00;[#,##0.00]", "E", "0E", "0e+x", ";", "00:00", "0‰", "", "G0", "F 2" };
  foreach (string f in fs) { Console.WriteLine("\n[" + f + "]"); string g = f;
   foreach (int x in new[] { 0, 5, -5, 1234567, -42, int.MinValue }) T("i" + x, () => x.ToString(g)); foreach (long x in new[] { 9876543210L, -1L }) T("l" + x, () => x.ToString(g)); T("b", () => ((byte)200).ToString(g)); T("s", () => ((short)-7).ToString(g)); T("u", () => 4000000000u.ToString(g)); T("ul", () => ulong.MaxValue.ToString(g));
   Console.WriteLine(); foreach (double x in new[] { 0.0, -0.0, 1.5, -2.5, 1234.5678, 0.000123456789, 1e20, -1.25e-10, 0.125, 0.5, 99.995, double.NaN, double.NegativeInfinity, 123456789012345680.0 }) T("d" + x, () => x.ToString(g)); foreach (float x in new[] { 0.1f, 1234567.8f, -3.5f }) T("f" + x, () => x.ToString(g));
   Console.WriteLine(); foreach (decimal x in new[] { 0m, 0.00m, 1.50m, -2.345m, 1234567.891m, -0.004m, 0.0000123m, 79228162514264337593543950335m }) T("m" + x, () => x.ToString(g)); }
 } }
