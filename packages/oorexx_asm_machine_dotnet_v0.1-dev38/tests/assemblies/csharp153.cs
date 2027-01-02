using System; using System.IO; using System.Text; using System.Text.Json;
class P {
 static void T(Func<object> f) { try { Console.WriteLine(f()); } catch (Exception e) { Console.WriteLine(e.GetType().Name + "|" + e.Message); } }
 static void Main() {
  Console.WriteLine(new JsonWriterOptions().IndentSize + " " + (int)new JsonWriterOptions().IndentCharacter); foreach (int n in new[] { 0, 1, 4, 128 }) T(() => { var m = new MemoryStream(); using (var w = new Utf8JsonWriter(m, new JsonWriterOptions { Indented = true, IndentSize = n, IndentCharacter = n == 1 ? '\t' : ' ' })) { w.WriteStartObject(); w.WriteNumber("a", 1); w.WriteStartArray("b"); w.WriteEndArray(); w.WriteEndObject(); } return Encoding.UTF8.GetString(m.ToArray()); });
 } }
