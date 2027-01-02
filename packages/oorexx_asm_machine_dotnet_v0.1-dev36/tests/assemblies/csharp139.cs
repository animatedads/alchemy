using System; using System.Linq; using System.Text; using System.Text.RegularExpressions;
class P { static void Main(string[] a) { Console.Write("begin,"); switch (a[0]) {
case "0": Console.Write(new Regex("a+b", RegexOptions.NonBacktracking).Match("xaab").Value); break;
case "1": Console.Write(Regex.IsMatch("\u13A0", @"\p{IsCherokee}")); break;
case "2": Console.Write("\U00010428".ToUpperInvariant() == "\U00010400"); break;
case "3": Console.Write(Regex.Replace("aXbX", "x", m => m.Index.ToString(), RegexOptions.IgnoreCase)); break;
case "4": try { Console.Write(Regex.IsMatch(new string('a', 40), "^(a+)+$x?b", RegexOptions.None, TimeSpan.FromMilliseconds(300))); } catch (RegexMatchTimeoutException e) { Console.Write(e.GetType().Name + "|" + e.Pattern + "|" + e.Input.Length + "|" + e.MatchTimeout + "|" + e.Message); } break;
case "5": Console.Write("é\u0420".ToUpperInvariant() + "É".ToLowerInvariant() + "ab\u0420\u0431".IndexOf("\u0411", StringComparison.OrdinalIgnoreCase) + "x\u0420b".IndexOf(" ", StringComparison.OrdinalIgnoreCase) + string.Compare("a", "D", StringComparison.OrdinalIgnoreCase)); break;
case "6": Console.Write(new Regex("(?<y>\\d+)", RegexOptions.Compiled | RegexOptions.CultureInvariant).Match("in 2027").Groups["y"].Value); break;
case "7": Console.Write(Regex.Escape("a.b*c d#") + Regex.Unescape(@"a\.b\x41")); break;
case "8": foreach (var q in new[] { "(?!(a)b)a", "(?!(a)b)a(\\1)?", "(?!(a)(b)c)ab(?(1)x|c*)", "(?<!(b)a)a", "(?:(?!(a)b)a|c)+", "(?!(?:(a)|b)+x)[ab]+" }) { var m = Regex.Match("abacab", q); Console.Write(m.Index + ":" + m.Length + m.Groups[1].Success + ";"); } break;
case "9": foreach (var q in new[] { "(?<n-o>a)(?<o>b)", "(?<n-o>a).(?<o>b)", "(?<n-o>a)..(?<o>b)", "(?<n-o>a.)(?<o>b)", "(?<=(?<n-o>a).(?<o>b))" }) { var m = Regex.Match("axb ab axxb", q, RegexOptions.RightToLeft); var g = m.Groups["n"]; Console.Write(m.Index + ":" + m.Length + "," + g.Index + ":" + g.Length + "," + g.Value + "," + m.Groups["o"].Success + ";"); } break;
case "10": Console.Write(Regex.Matches("\u1C89\u1C8A\uA7CB\u2427\u0041", "\\P{Cn}").Count + " " + char.GetUnicodeCategory('\u1C89')); break;
} Console.WriteLine(); } }
