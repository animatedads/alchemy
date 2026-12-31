// csharp16.cs - the methods of string, char and StringBuilder that programs use most (0.1-dev12).
// What the .NET runtime prints is csharp16.expected.  Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
using System.Collections.Generic;
using System.Text;
class P
{
    static string Q(string s) { return s == null ? "null" : "[" + s + "]"; }
    static void Main()
    {
        string s = "  The quick brown fox, the lazy dog.  ", t = s.Trim(), e = "", u = "Zo\u00EB \u20AC5 \uD83D\uDE00!";
        Console.WriteLine(Q(t) + Q(s.TrimStart()) + Q(s.TrimEnd()) + Q("xxhixx".Trim('x')) + Q("\t a\r\n".Trim()) + Q(e.Trim()) + Q("--a-".TrimStart('-')) + Q("--a-".TrimEnd('-', 'a')));
        Console.WriteLine(t.Length + " " + t.Substring(4) + "|" + t.Substring(4, 5) + "|" + t.Substring(t.Length) + "|" + t.Substring(0, 0) + "|" + u.Length + " " + u.Substring(4, 2) + " " + u.Substring(7));
        Console.WriteLine(t.IndexOf('q') + " " + t.IndexOf("the") + " " + t.IndexOf("The") + " " + t.IndexOf('z', 30) + " " + t.IndexOf("o", 13) + " " + t.IndexOf("cat") + " " + t.IndexOf("") + " " + t.LastIndexOf('o') + " " + t.LastIndexOf("the") + " " + t.LastIndexOf("x!") + " " + t.IndexOf('T', 1) + " " + u.IndexOf('5') + " " + u.IndexOf('!'));
        Console.WriteLine(t.Contains("fox") + " " + t.Contains("Fox") + " " + t.Contains('q') + " " + t.Contains("") + " " + t.StartsWith("The") + " " + t.StartsWith("the") + " " + t.EndsWith("dog.") + " " + t.EndsWith('.') + " " + t.StartsWith('T') + " " + e.StartsWith("a") + " " + t.StartsWith(""));
        Console.WriteLine(t.ToUpper() + "|" + t.ToLower() + "|" + "MiXed 123".ToUpperInvariant() + "|" + "MiXed 123".ToLowerInvariant());
        Console.WriteLine(t.Replace("the", "a") + "|" + t.Replace('o', '0') + "|" + "aaa".Replace("aa", "b") + "|" + "abc".Replace("b", "") + "|" + "abc".Replace("x", "y") + "|" + u.Replace("\u20AC", "EUR "));
        Console.WriteLine(Q("7".PadLeft(3)) + Q("7".PadLeft(3, '0')) + Q("7".PadRight(3)) + Q("7".PadRight(3, '.')) + Q("1234".PadLeft(2)) + Q("abc".Insert(1, "XY")) + Q("abcdef".Remove(2)) + Q("abcdef".Remove(1, 3)) + Q(new string('-', 5)) + Q(new string(new char[] { 'o', 'k' })) + Q(string.Empty));
        string[] parts = "a,b,,c".Split(','); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = "a,b,,c".Split(',', StringSplitOptions.RemoveEmptyEntries); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = "one two;three  four".Split(' ', ';'); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = "one two;three  four".Split(new char[] { ' ', ';' }, StringSplitOptions.RemoveEmptyEntries); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = "k=v=w".Split('=', 2); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = "a--b--c".Split("--"); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = "".Split(','); Console.WriteLine(parts.Length + ":" + Q(parts[0])); parts = "abc".Split(','); Console.WriteLine(parts.Length + ":" + parts[0]); parts = " a  b ".Split(); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        parts = " a , b ".Split(',', StringSplitOptions.TrimEntries); Console.WriteLine(parts.Length + ":" + string.Join("|", parts));
        Console.WriteLine(string.Join(", ", new string[] { "x", null, "z" }) + "|" + string.Join("-", new List<string> { "p", "q" }) + "|" + string.Join("+", new List<int> { 1, 2, 3 }) + "|" + string.Join(";", new object[] { 1, "two", 3.5, null, 'c', true }) + "|" + string.Join(',', new int[] { 4, 5 }) + "|" + string.Join("", new string[0]) + "|" + string.Join(" ", "a", "b", "c") + "|" + string.Join("/", new List<decimal> { 1.50m, 2m }));
        Console.WriteLine(string.IsNullOrEmpty(null) + " " + string.IsNullOrEmpty("") + " " + string.IsNullOrEmpty(" ") + " " + string.IsNullOrWhiteSpace(" \t") + " " + string.IsNullOrWhiteSpace("a") + " " + string.IsNullOrWhiteSpace(null));
        Console.WriteLine("abc".Equals("abc") + " " + "abc".Equals("ABC") + " " + "abc".Equals("ABC", StringComparison.OrdinalIgnoreCase) + " " + string.Equals("a", "a") + " " + string.Equals(null, null) + " " + string.Equals("a", null) + " " + "abc".Equals((object)"abc") + " " + string.Equals("Ab", "aB", StringComparison.OrdinalIgnoreCase) + " " + "abc".Equals("abc", StringComparison.Ordinal));
        Console.WriteLine(string.CompareOrdinal("a", "b") + " " + string.CompareOrdinal("b", "a") + " " + string.CompareOrdinal("a", "a") + " " + string.CompareOrdinal("a", "B") + " " + string.CompareOrdinal("ab", "a") + " " + Math.Sign("apple".CompareTo("banana")) + " " + Math.Sign(string.Compare("pear", "peach")) + " " + string.Compare("same", "same") + " " + Math.Sign(string.Compare("a", "B", StringComparison.Ordinal)) + " " + Math.Sign(string.Compare("abc", "ABD", StringComparison.OrdinalIgnoreCase)));
        char[] cs = "hey".ToCharArray(); Array.Reverse(cs); Console.WriteLine(new string(cs) + " " + cs.Length + " " + "hey"[1] + " " + (int)'A' + " " + (char)66 + " " + (char)('a' + 2) + " " + 'x'.ToString() + " " + "abc".ToString() + " " + string.Concat("a", "b") + " " + ("a" + 'b' + 1));
        Console.WriteLine(char.IsDigit('7') + " " + char.IsDigit('x') + " " + char.IsLetter('x') + " " + char.IsLetter('7') + " " + char.IsLetterOrDigit('_') + " " + char.IsWhiteSpace(' ') + " " + char.IsWhiteSpace('\n') + " " + char.IsUpper('A') + " " + char.IsLower('A') + " " + char.ToUpper('a') + " " + char.ToLower('Q') + " " + char.IsPunctuation('!') + " " + char.ToUpperInvariant('z') + " " + char.GetNumericValue('8') + " " + (char.IsDigit("a1", 1)));
        var sb = new StringBuilder(); sb.Append("total: ").Append(42).Append(' ').Append(3.5).Append(' ').Append(true).Append(' ').Append(1.50m).Append(' ').Append('c', 3).Append(' ').Append(9000000000L).Append((object)" obj").Append((string)null);
        Console.WriteLine(sb.ToString() + "|" + sb.Length + "|" + sb[0] + "|" + sb);
        sb.Clear(); sb.AppendLine("first").AppendLine().Append("x=").AppendFormat("{0:F2} and {1,4}|", 2.5, 7).AppendFormat("{0}", "z"); Console.WriteLine(sb.ToString().Replace("\n", "\\n").Replace("\r", "\\r") + "|" + sb.Length);
        sb = new StringBuilder("hello world"); sb.Insert(0, ">> ").Replace("world", "there").Remove(3, 1).Replace('l', 'L'); sb.Length = sb.Length - 1; sb[0] = '#'; Console.WriteLine(sb + "|" + sb.Length + "|" + sb.ToString(1, 4) + "|" + new StringBuilder(64).Append("cap").ToString() + "|" + new StringBuilder().Length + "|" + sb.Equals(sb));
        sb = new StringBuilder(); for (int k = 0; k < 5; k++) { if (sb.Length > 0) sb.Append(", "); sb.Append(k * k); } Console.WriteLine(sb.ToString());
        try { Console.WriteLine("abc".Substring(4)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".Substring(1, 5)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".Substring(-1)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".Remove(5)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".Insert(9, "x")); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".Replace("", "x")); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".PadLeft(-1)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".IndexOf('a', 7)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { string n = null; Console.WriteLine(n.Trim()); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine("abc".Contains((string)null)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine(new StringBuilder("ab").Remove(1, 5)); } catch (Exception x) { Console.WriteLine(x.Message); }
        try { Console.WriteLine(new StringBuilder("ab")[5]); } catch (Exception x) { Console.WriteLine(x.Message); }
        // what programs do with them
        string csv = "name;qty;price\ntea;3;2.49\nmilk;2;0.89"; decimal sum = 0;
        foreach (string line in csv.Split('\n')) { string[] f = line.Split(';'); if (f[0] == "name") continue; sum += int.Parse(f[1]) * decimal.Parse(f[2]); Console.WriteLine(f[0].PadRight(6) + f[1].PadLeft(3) + (int.Parse(f[1]) * decimal.Parse(f[2])).ToString("F2").PadLeft(8)); }
        Console.WriteLine("sum".PadRight(9) + sum.ToString("F2").PadLeft(8));
        string title = "the quick brown fox"; var words = new List<string>(); foreach (string w in title.Split(' ')) words.Add(char.ToUpper(w[0]) + w.Substring(1)); Console.WriteLine(string.Join(" ", words));
        string path = "C:\\tools\\app\\report.final.txt"; int dot = path.LastIndexOf('.'), slash = path.LastIndexOf('\\'); Console.WriteLine(path.Substring(slash + 1, dot - slash - 1) + " " + path.Substring(dot + 1) + " " + path.Substring(0, slash) + " " + path.ToLower().EndsWith(".txt"));
        int vowels = 0; foreach (char c in title) if ("aeiou".IndexOf(c) >= 0) vowels++; string rev = ""; for (int k = title.Length - 1; k >= 0; k--) rev += title[k]; Console.WriteLine(vowels + " " + rev + " " + (rev.Length == title.Length));
    }
}
