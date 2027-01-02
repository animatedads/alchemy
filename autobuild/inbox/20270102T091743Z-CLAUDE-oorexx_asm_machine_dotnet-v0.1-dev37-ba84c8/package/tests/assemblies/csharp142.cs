// JSON texts made by chance, most of them wrong: what JsonDocument and JsonSerializer say.  COUNT SEED
using System; using System.Collections.Generic; using System.Linq; using System.Text; using System.Text.Json;
class Inner { public int Id { get; set; } public string Text { get; set; } } class Outer { public int A { get; set; } public int[] B { get; set; } public Inner C { get; set; } public Dictionary<string, Inner> D { get; set; } public List<Inner> E { get; set; } public double? F { get; set; } public bool G { get; set; } }
class P
{
    static Random r;
    static string V(int d, int k) { switch (k < 0 ? r.Next(d > 0 ? 11 : 8) : k) { case 0: return r.Next(-5, 200).ToString(); case 1: return new[] { "1.5", "-0", "0", "1e3", "2E-2", "-1.25e+1", "0.0", "12345678901" }[r.Next(8)]; case 2: return new[] { "\"a\"", "\"\"", "\"x y\"", "\"\\n\\u0041\"", "\"é\"", "\"\\\"\"", "\"\\ud83d\\ude00\"" }[r.Next(7)]; case 3: return "true"; case 4: return "false"; case 5: case 6: return "null"; case 7: return "5"; case 8: return "[" + string.Join(W() + "," + W(), Enumerable.Range(0, r.Next(4)).Select(_ => V(d - 1, -1))) + "]"; case 9: return "{" + string.Join("," + W(), Enumerable.Range(0, r.Next(4)).Select(_ => "\"" + "abcABC"[r.Next(6)] + "\":" + V(d - 1, -1))) + "}"; default: return O(d); } }
    static string W() { return new[] { "", "", "", " ", "\n", "\t", "\r\n " }[r.Next(7)]; }
    static string I(int d) { return "{" + string.Join(W() + ",", new[] { "\"Id\":" + V(0, r.Next(9) == 0 ? -1 : 0), "\"Text\"" + W() + ":" + W() + V(0, r.Next(9) == 0 ? -1 : 2), "\"z\":" + V(d, -1) }.Take(r.Next(4))) + W() + "}"; }
    static string O(int d) { var l = new List<string>(); if (r.Next(2) == 0) l.Add("\"A\":" + V(0, r.Next(6) == 0 ? -1 : 0)); if (r.Next(2) == 0) l.Add("\"B\":[" + W() + string.Join(",", Enumerable.Range(0, r.Next(4)).Select(_ => V(0, r.Next(9) == 0 ? -1 : 0))) + "]"); if (r.Next(2) == 0) l.Add("\"C\":" + I(d - 1)); if (r.Next(2) == 0) l.Add("\"D\":{\"k\":" + I(d - 1) + ",\"k 2\":" + I(0) + "}"); if (r.Next(2) == 0) l.Add("\"E\":[" + I(d - 1) + "," + W() + I(0) + "]"); if (r.Next(3) == 0) l.Add("\"F\":" + V(0, 1)); if (r.Next(3) == 0) l.Add("\"G\":" + V(0, 3)); if (r.Next(4) == 0) l.Add("\"Q\":" + V(d - 1, -1)); return "{" + string.Join("," + W(), l) + "}"; }
    static string Say(Exception e) { var j = e as JsonException; return e.GetType().Name + "|" + e.Message + (j == null ? "" : "|" + j.Path + "|" + j.LineNumber + "|" + j.BytePositionInLine); }
    static string Show(Inner i) { return i == null ? "null" : i.Id + "/" + i.Text; }
    static void Main(string[] a)
    {
        r = new Random(int.Parse(a[1])); string mess = "{}[]:,\"\\x1-.eE+/ tn0é\n";
        for (int n = int.Parse(a[0]); n > 0; n--)
        {
            var s = new StringBuilder(O(2)); for (int k = new[] { 0, 1, 1, 1, 2, 3 }[r.Next(6)]; k > 0 && s.Length > 0; k--) { int p = r.Next(s.Length); switch (r.Next(4)) { case 0: s.Remove(p, 1); break; case 1: s.Insert(p, mess[r.Next(mess.Length)]); break; case 2: s[p] = mess[r.Next(mess.Length)]; break; default: if (r.Next(3) == 0) s.Length = p; else s.Append(mess[r.Next(mess.Length)]); break; } }
            string t = s.ToString(), q; var o = new JsonSerializerOptions { AllowTrailingCommas = r.Next(3) == 0, ReadCommentHandling = r.Next(3) == 0 ? JsonCommentHandling.Skip : JsonCommentHandling.Disallow, PropertyNameCaseInsensitive = r.Next(4) == 0 };
            Console.WriteLine("T" + (o.AllowTrailingCommas ? 2 : 0) + (o.ReadCommentHandling == JsonCommentHandling.Skip ? 1 : 0) + " " + t.Replace("\r", "¬").Replace("\n", "¶"));
            try { using (var d = JsonDocument.Parse(t, new JsonDocumentOptions { AllowTrailingCommas = o.AllowTrailingCommas, CommentHandling = o.ReadCommentHandling })) q = d.RootElement.ValueKind + " " + (d.RootElement.ValueKind == JsonValueKind.Object ? d.RootElement.EnumerateObject().Count() : 0) + " " + JsonSerializer.Serialize(d.RootElement).Length; } catch (Exception e) { q = Say(e); } Console.WriteLine(" D " + q);
            try { var x = JsonSerializer.Deserialize<Outer>(t, o); q = x == null ? "null" : x.A + " " + (x.B == null ? "null" : string.Join(",", x.B)) + " " + Show(x.C) + " " + (x.D == null ? "null" : string.Join(",", x.D.Select(p => p.Key + "=" + Show(p.Value)))) + " " + (x.E == null ? "null" : string.Join(",", x.E.Select(Show))) + " " + x.F + x.G; } catch (Exception e) { q = Say(e); } Console.WriteLine(" S " + q.Replace("\n", "¶"));
        }
    }
}
