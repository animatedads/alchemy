using System; using System.Text;
class P { static void Main() { var b = new StringBuilder(); int last = -1, from = 0; for (int i = 0; i <= 65536; i++) { int c = i == 65536 ? -2 : (int)char.GetUnicodeCategory((char)i); if (c != last) { if (i > 0) b.Append("C " + from + " " + last + "\n"); last = c; from = i; } }
for (int i = 0; i < 65536; i++) { char c = (char)i, l = char.ToLowerInvariant(c), u = char.ToUpperInvariant(c); if (l != c) b.Append("L " + i + " " + (int)l + "\n"); if (u != c) b.Append("U " + i + " " + (int)u + "\n"); if (char.IsWhiteSpace(c)) b.Append("W " + i + "\n"); if (char.IsControl(c)) b.Append("O " + i + "\n"); double n = char.GetNumericValue(c); if (n != -1) b.Append("N " + i + " " + n + "\n"); } 
for (int i = 0x10000; i < 0x110000; i++) { } Console.Write(b); } }
