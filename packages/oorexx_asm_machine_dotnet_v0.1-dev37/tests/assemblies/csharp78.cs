using System; using System.Globalization; using System.Text;
class Fm : IFormattable { public string ToString(string f, IFormatProvider p) { return "<" + (f == null ? "null" : "[" + f + "]") + (p == null ? "" : "!") + ">"; } }
class P { static void Main() { var gb = new CultureInfo("en-GB"); object fm = new Fm();
 try { 5.ToString("Q", gb); } catch (FormatException) { } Console.WriteLine(2.ToString("C") + double.PositiveInfinity + new DateTime(2026, 9, 2));
 try { string.Format(gb, "{0}{1:Q}", fm, 5); } catch (FormatException) { } Console.WriteLine(string.Format("{0}{1:C}", fm, 2) + 2.ToString("C"));
 Console.WriteLine(string.Format(gb, "{0}{1:C}", fm, 2) + string.Format("{0}{1:C}", fm, 2) + string.Format("{0:C}", 2)); Console.WriteLine($"{2:C}" + string.Create(gb, $"{2:C}{fm}") + $"{2:C}{fm}" + $"{fm:x}");
 foreach (string h in new[] { "E28241", "E2", "E282", "F09F98", "F09F9841", "C0AF", "EDA080", "80", "C3C3A9", "F8888080", "F4908080", "E08080", "41FF42", "F09F", "E282C3A9" }) { var b = Convert.FromHexString(h); Console.Write(h + "=" + BitConverter.ToString(Encoding.Unicode.GetBytes(Encoding.UTF8.GetString(b))) + " "); } Console.WriteLine();
 } }
