// System.Text.Json: what is refused by name, a case at a time
using System; using System.Collections.Generic; using System.Text; using System.Text.Json; using System.Text.Json.Nodes; using System.Text.Json.Serialization;
record Point(int X, int Y); class Own : JsonConverter<int> { public override int Read(ref Utf8JsonReader r, Type t, JsonSerializerOptions o) { return r.GetInt32() + 1; } public override void Write(Utf8JsonWriter w, int v, JsonSerializerOptions o) { w.WriteNumberValue(v + 1); } }
class A { [JsonConverter(typeof(Own))] public int X { get; set; } } [JsonDerivedType(typeof(C), "c")] class B { public int Q { get; set; } } class C : B { } class D { [JsonObjectCreationHandling(JsonObjectCreationHandling.Populate)] public List<int> L { get; } = new(); } class E { public Uri U { get; set; } }
class P { static void Main(string[] a) { Console.Write("begin,"); switch (a[0]) {
case "0": Console.Write(JsonSerializer.Serialize(5, new JsonSerializerOptions { Converters = { new Own() } })); break;
case "1": Console.Write(JsonSerializer.Serialize(new A())); break;
case "2": Console.Write(JsonSerializer.Serialize(new D(), new JsonSerializerOptions { ReferenceHandler = ReferenceHandler.Preserve })); break;
case "3": Console.Write(JsonNode.Parse("{\"a\":1}")["a"]); break;
case "4": { var ms = new System.IO.MemoryStream(); using (var w = new Utf8JsonWriter(ms)) w.WriteNumberValue(1); Console.Write(ms.Length); break; }
case "5": Console.Write(JsonSerializer.Serialize<B>(new C())); break;
case "6": Console.Write(JsonSerializer.Serialize(new Dictionary<Point, int> { [new Point(1, 2)] = 3 }).Length); break;
case "7": Console.Write(JsonSerializer.Deserialize<E>("{\"U\":\"x/y\"}").U); break;
case "8": Console.Write(JsonSerializer.Deserialize<D>("{\"L\":[1]}").L.Count); break;
case "9": Console.Write(JsonSerializer.Deserialize<E>("{\"U\":\"http://a.b/c\"}").U.Host + JsonSerializer.Serialize(new { L = new List<Point> { new(1, 2) } })); break;
case "10": foreach (var s in new[] { "AbCD", "ABcDE", "abCD", "A B", "AB C", "IDs2GO", "ÀÉa", "A1BC" }) Console.Write(JsonNamingPolicy.CamelCase.ConvertName(s) + "|" + JsonNamingPolicy.SnakeCaseLower.ConvertName(s) + " "); break;
case "11": foreach (var s in new[] { "2027-01-02T03:04:05-03:30", "2027-01-02T03:04-03", "0001-01-01T00:00+01:00", "2027-02-29", "2027-01-02T24:00", "2027-01-02T03:04:05.1234567899-00:00", "2027-01-02T03:04:60", "2027-01-02 03:04", "2027-01-02T03:04+15:00", "2027-1-2", "2027-01-02T03:04:05.", "2027-01-02T03", "2027-01-02T03:04z", "9999-12-31T23:59:59-01:00", "2027-01-02T03:04:05+0230" }) { var t = "\"" + s + "\""; string q; try { q = JsonSerializer.Deserialize<DateTimeOffset>(t).ToString("o"); } catch (JsonException) { q = "-"; } try { var d = JsonSerializer.Deserialize<DateTime>(t); q += " " + d.ToString("o") + d.Kind; } catch (JsonException) { q += " -"; } Console.Write(q + ";"); } break;
case "12": { var r = new Utf8JsonReader(Encoding.UTF8.GetBytes("/*a*/1"), new JsonReaderOptions { CommentHandling = JsonCommentHandling.Allow }); r.Read(); Console.Write(r.TokenType); break; }
} Console.WriteLine(); } }
