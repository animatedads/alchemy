// Json.cs - System.Text.Json: JsonSerializer, JsonSerializerOptions, JsonDocument, JsonElement (dev37).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
// What goes over the characters of a text is in src/CilJson.cls, what is read from the metadata in src/CilShape.cls.  Here: the order of things.
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
namespace System.Text.Encodings.Web
{
    public abstract class TextEncoder { internal int mode; }
    public class JavaScriptEncoder : TextEncoder
    {
        internal JavaScriptEncoder(int mode) { this.mode = mode; }
        static readonly JavaScriptEncoder plain = new JavaScriptEncoder(0), relaxed = new JavaScriptEncoder(1);
        public static JavaScriptEncoder Default { get { return plain; } }
        public static JavaScriptEncoder UnsafeRelaxedJsonEscaping { get { return relaxed; } }
    }
}
namespace System.Text.Json
{
    public class JsonException : Exception
    {
        internal string path, own; internal long? line, place;
        public JsonException() { }
        public JsonException(string message) : base(message) { own = message; }
        public JsonException(string message, Exception inner) : base(message, inner) { own = message; }
        public JsonException(string message, string path, long? lineNumber, long? bytePositionInLine) : base(message) { own = message; this.path = path; line = lineNumber; place = bytePositionInLine; }
        public JsonException(string message, string path, long? lineNumber, long? bytePositionInLine, Exception inner) : base(message, inner) { own = message; this.path = path; line = lineNumber; place = bytePositionInLine; }
        public string Path { get { return path; } }
        public long? LineNumber { get { return line; } }
        public long? BytePositionInLine { get { return place; } }
    }
    public sealed class JsonReaderException : JsonException { public JsonReaderException(string message, long line, long place) : base(message, null, line, place) { } }
    public abstract class JsonNamingPolicy
    {
        sealed class Named : JsonNamingPolicy { readonly string how; public Named(string how) { this.how = how; } public override string ConvertName(string name) { return Alchemy.Kernel.JsonName(name, how); } }
        static readonly JsonNamingPolicy camel = new Named("camel"), snake = new Named("snake"), SNAKE = new Named("SNAKE"), kebab = new Named("kebab"), KEBAB = new Named("KEBAB");
        protected JsonNamingPolicy() { }
        public static JsonNamingPolicy CamelCase { get { return camel; } }
        public static JsonNamingPolicy SnakeCaseLower { get { return snake; } }
        public static JsonNamingPolicy SnakeCaseUpper { get { return SNAKE; } }
        public static JsonNamingPolicy KebabCaseLower { get { return kebab; } }
        public static JsonNamingPolicy KebabCaseUpper { get { return KEBAB; } }
        public abstract string ConvertName(string name);
    }
    public struct JsonDocumentOptions
    {
        int depth; JsonCommentHandling comments;
        public bool AllowTrailingCommas { get; set; }
        public int MaxDepth { get { return depth; } set { if (value < 0) throw new ArgumentOutOfRangeException("value", "Max depth must be positive."); depth = value; } }
        public JsonCommentHandling CommentHandling { get { return comments; } set { if (value > JsonCommentHandling.Skip || value < 0) throw new ArgumentOutOfRangeException("value", "Comments cannot be stored in a JsonDocument, only the Skip and Disallow comment handling modes are supported."); comments = value; } }
        internal int Flags { get { return (comments == JsonCommentHandling.Skip ? 1 : 0) + (AllowTrailingCommas ? 2 : 0); } }
    }
    public sealed class JsonSerializerOptions
    {
        internal Dictionary<string, Alchemy.JsonForm> forms = new Dictionary<string, Alchemy.JsonForm>(); bool locked; readonly List<JsonConverter> converters = new List<JsonConverter>();
        JsonNamingPolicy names, keys; System.Text.Encodings.Web.JavaScriptEncoder encoder; ReferenceHandler references; JsonIgnoreCondition ignore; JsonNumberHandling numbers; JsonCommentHandling comments; int depth, size = 2; char indent = ' '; string line = "\n"; bool commas, indented, fields, anyCase, noReadOnly, noReadOnlyFields;
        public JsonSerializerOptions() { }
        public JsonSerializerOptions(JsonSerializerDefaults defaults) { if (defaults == JsonSerializerDefaults.Web) { anyCase = true; names = JsonNamingPolicy.CamelCase; numbers = JsonNumberHandling.AllowReadingFromString; } else if (defaults != JsonSerializerDefaults.General) Alchemy.Kernel.Refuse("JsonSerializerDefaults.Strict", "General and Web are served."); }
        public JsonSerializerOptions(JsonSerializerOptions options)
        {
            if (options == null) throw new ArgumentNullException("options");
            var o = options; names = o.names; keys = o.keys; encoder = o.encoder; references = o.references; ignore = o.ignore; numbers = o.numbers; comments = o.comments; depth = o.depth; size = o.size; indent = o.indent; line = o.line; commas = o.commas; indented = o.indented; fields = o.fields; anyCase = o.anyCase; noReadOnly = o.noReadOnly; noReadOnlyFields = o.noReadOnlyFields;
            foreach (var c in o.converters) converters.Add(c);
        }
        static readonly JsonSerializerOptions plain = Locked(new JsonSerializerOptions()); static JsonSerializerOptions web;
        static JsonSerializerOptions Locked(JsonSerializerOptions o) { o.locked = true; return o; }
        public static JsonSerializerOptions Default { get { return plain; } }
        public static JsonSerializerOptions Web { get { if (web == null) web = Locked(new JsonSerializerOptions(JsonSerializerDefaults.Web)); return web; } }
        internal void Use() { locked = true; }
        void Set() { if (locked) throw new InvalidOperationException("This JsonSerializerOptions instance is read-only or has already been used in serialization or deserialization."); }
        public bool IsReadOnly { get { return locked; } }
        public void MakeReadOnly(bool populateMissingResolver) { locked = true; }
        public IList<JsonConverter> Converters { get { return converters; } }
        internal List<JsonConverter> Own { get { return converters; } }
        public JsonNamingPolicy PropertyNamingPolicy { get { return names; } set { Set(); names = value; } }
        public JsonNamingPolicy DictionaryKeyPolicy { get { return keys; } set { Set(); keys = value; } }
        public System.Text.Encodings.Web.JavaScriptEncoder Encoder { get { return encoder; } set { Set(); encoder = value; } }
        public ReferenceHandler ReferenceHandler { get { return references; } set { Set(); references = value; } }
        public JsonIgnoreCondition DefaultIgnoreCondition { get { return ignore; } set { Set(); if (value == JsonIgnoreCondition.Always) throw new ArgumentException("The value cannot be 'JsonIgnoreCondition.Always'."); ignore = value; } }
        public JsonNumberHandling NumberHandling { get { return numbers; } set { Set(); numbers = value; } }
        public JsonCommentHandling ReadCommentHandling { get { return comments; } set { Set(); if (value > JsonCommentHandling.Skip || value < 0) throw new ArgumentOutOfRangeException("value", "Comments cannot be stored when deserializing objects, only the Skip and Disallow comment handling modes are supported."); comments = value; } }
        public int MaxDepth { get { return depth; } set { Set(); if (value < 0) throw new ArgumentOutOfRangeException("value", "Max depth must be positive."); depth = value; } }
        public bool AllowTrailingCommas { get { return commas; } set { Set(); commas = value; } }
        public bool WriteIndented { get { return indented; } set { Set(); indented = value; } }
        public bool IncludeFields { get { return fields; } set { Set(); fields = value; } }
        public bool PropertyNameCaseInsensitive { get { return anyCase; } set { Set(); anyCase = value; } }
        public bool IgnoreReadOnlyProperties { get { return noReadOnly; } set { Set(); noReadOnly = value; } }
        public bool IgnoreReadOnlyFields { get { return noReadOnlyFields; } set { Set(); noReadOnlyFields = value; } }
        public char IndentCharacter { get { return indent; } set { if (value != ' ' && value != '\t') throw new ArgumentOutOfRangeException("value", "Supported indentation characters are space and horizontal tab."); Set(); indent = value; } }
        public int IndentSize { get { return size; } set { if (value < 0 || value > 127) throw new ArgumentOutOfRangeException("value", "Indentation size must be between 0 and 127."); Set(); size = value; } }
        public string NewLine { get { return line; } set { if (value == null) throw new ArgumentNullException("value"); if (value != "\n" && value != "\r\n") throw new ArgumentOutOfRangeException("value", "New line can be only \"\\n\" or \"\\r\\n\"."); Set(); line = value; } }
        public JsonConverter GetConverter(Type typeToConvert)
        {
            if (typeToConvert == null) throw new ArgumentNullException("typeToConvert"); var c = Alchemy.JsonForm.Given(typeToConvert, this); if (c != null) return c;
            return (JsonConverter)Alchemy.Kernel.JsonHelper("Alchemy.JsonInner`1", typeToConvert, null);
        }
        internal int Deepest { get { return depth == 0 ? 64 : depth; } }
        internal int Flags { get { return (comments == JsonCommentHandling.Skip ? 1 : 0) + (commas ? 2 : 0); } }
        internal int Mode { get { return encoder == null ? 0 : encoder.mode; } }
    }
    public sealed class JsonDocument : IDisposable
    {
        internal string text; internal int[] t;
        internal JsonDocument(string text, int[] t) { this.text = text; this.t = t; }
        public static JsonDocument Parse(string json, JsonDocumentOptions options = default)
        {
            if (json == null) throw new ArgumentNullException("json");
            var d = new JsonDocument(json, Alchemy.Kernel.JsonRead(json, options.Flags, options.MaxDepth == 0 ? 64 : options.MaxDepth));
            int n = d.t.Length - 4; if (d.t[n] == 0) { var p = Alchemy.Kernel.JsonPlace(json, d.t[n + 1]); throw new JsonReaderException(Alchemy.Kernel.JsonFault(json, options.Flags, options.MaxDepth == 0 ? 64 : options.MaxDepth) + " LineNumber: " + p[0] + " | BytePositionInLine: " + p[1] + ".", p[0], p[1]); }
            return d;
        }
        public static JsonDocument Parse(Stream utf8Json, JsonDocumentOptions options = default) { if (utf8Json == null) throw new ArgumentNullException("utf8Json"); return Parse(new StreamReader(utf8Json).ReadToEnd(), options); }
        public static JsonDocument Parse(ReadOnlyMemory<byte> utf8Json, JsonDocumentOptions options = default) { return Parse(Encoding.UTF8.GetString(utf8Json.ToArray()), options); }
        public static JsonDocument ParseValue(ref Utf8JsonReader reader) { return Parse(reader.Value()); }
        public void WriteTo(Utf8JsonWriter writer) { RootElement.WriteTo(writer); }
        internal int[] Tokens { get { if (t == null) throw new ObjectDisposedException("JsonDocument"); return t; } }
        public JsonElement RootElement { get { return new JsonElement(this, 0); } }
        public void Dispose() { t = null; }
    }
    public readonly struct JsonElement
    {
        internal readonly JsonDocument d; internal readonly int i;
        internal JsonElement(JsonDocument d, int i) { this.d = d; this.i = i; }
        int[] T { get { if (d == null) throw new InvalidOperationException(); return d.Tokens; } }
        static JsonValueKind KindOf(int k) { switch (k) { case 1: return JsonValueKind.Object; case 3: return JsonValueKind.Array; case 6: case 5: return JsonValueKind.String; case 7: return JsonValueKind.Number; case 8: return JsonValueKind.True; case 9: return JsonValueKind.False; default: return JsonValueKind.Null; } }
        public JsonValueKind ValueKind { get { return d == null ? JsonValueKind.Undefined : KindOf(d.Tokens[4 * i]); } }
        int Need(int kind) { var t = T; if (t[4 * i] != kind) throw Not(KindOf(kind).ToString(), t); return 4 * i; }
        Exception Not(string wanted, int[] t) { return new InvalidOperationException("The requested operation requires an element of type '" + wanted + "', but the target element has type '" + KindOf(t[4 * i]) + "'."); }
        static Exception Wrong() { return new FormatException("One of the identified items was in an invalid format."); }
        internal string Raw() { var t = T; int k = 4 * i, e = k; if (t[k] == 1 || t[k] == 3) e = 4 * (t[k + 3] - 1); return Alchemy.Kernel.JsonText(d.text, t[k + 1], t[e + 2], false); }
        internal static string Plain(string text, int from, int to) { string s = Alchemy.Kernel.JsonText(text, from + 1, to - 1, true); if (s == null) throw new InvalidOperationException(Alchemy.Kernel.JsonHalf(text, from + 1, to - 1)); return s; }
        public string GetRawText() { return Raw(); }
        public string GetString() { var t = T; if (t[4 * i] == 10) return null; int k = Need(6); return Plain(d.text, t[k + 1], t[k + 2]); }
        public bool GetBoolean() { var t = T; int k = t[4 * i]; if (k == 8) return true; if (k == 9) return false; throw Not("Boolean", t); }
        string Number() { Need(7); return Raw(); }
        static readonly CultureInfo I = CultureInfo.InvariantCulture; const NumberStyles Whole = NumberStyles.AllowLeadingSign, Real = NumberStyles.Float;
        public bool TryGetInt32(out int value) { return int.TryParse(Number(), Whole, I, out value); }
        public bool TryGetInt64(out long value) { return long.TryParse(Number(), Whole, I, out value); }
        public bool TryGetInt16(out short value) { return short.TryParse(Number(), Whole, I, out value); }
        public bool TryGetSByte(out sbyte value) { return sbyte.TryParse(Number(), Whole, I, out value); }
        public bool TryGetByte(out byte value) { return byte.TryParse(Number(), NumberStyles.None, I, out value); }
        public bool TryGetUInt16(out ushort value) { return ushort.TryParse(Number(), NumberStyles.None, I, out value); }
        public bool TryGetUInt32(out uint value) { return uint.TryParse(Number(), NumberStyles.None, I, out value); }
        public bool TryGetUInt64(out ulong value) { return ulong.TryParse(Number(), NumberStyles.None, I, out value); }
        public bool TryGetDouble(out double value) { return double.TryParse(Number(), Real, I, out value); }
        public bool TryGetSingle(out float value) { return float.TryParse(Number(), Real, I, out value); }
        public bool TryGetDecimal(out decimal value) { return decimal.TryParse(Number(), Real, I, out value); }
        public int GetInt32() { int v; if (!TryGetInt32(out v)) throw Wrong(); return v; }
        public long GetInt64() { long v; if (!TryGetInt64(out v)) throw Wrong(); return v; }
        public short GetInt16() { short v; if (!TryGetInt16(out v)) throw Wrong(); return v; }
        public sbyte GetSByte() { sbyte v; if (!TryGetSByte(out v)) throw Wrong(); return v; }
        public byte GetByte() { byte v; if (!TryGetByte(out v)) throw Wrong(); return v; }
        public ushort GetUInt16() { ushort v; if (!TryGetUInt16(out v)) throw Wrong(); return v; }
        public uint GetUInt32() { uint v; if (!TryGetUInt32(out v)) throw Wrong(); return v; }
        public ulong GetUInt64() { ulong v; if (!TryGetUInt64(out v)) throw Wrong(); return v; }
        public double GetDouble() { double v; if (!TryGetDouble(out v)) throw Wrong(); return v; }
        public float GetSingle() { float v; if (!TryGetSingle(out v)) throw Wrong(); return v; }
        public decimal GetDecimal() { decimal v; if (!TryGetDecimal(out v)) throw Wrong(); return v; }
        string Text() { Need(6); return GetString(); }
        public bool TryGetDateTime(out DateTime value) { return Alchemy.JsonDates.Read(Text(), out value); }
        public bool TryGetDateTimeOffset(out DateTimeOffset value) { return Alchemy.JsonDates.Read(Text(), out value); }
        public bool TryGetGuid(out Guid value) { return Alchemy.JsonDates.Read(Text(), out value); }
        public bool TryGetBytesFromBase64(out byte[] value) { value = Alchemy.JsonDates.Bytes(Text()); return value != null; }
        public DateTime GetDateTime() { DateTime v; if (!TryGetDateTime(out v)) throw Wrong(); return v; }
        public DateTimeOffset GetDateTimeOffset() { DateTimeOffset v; if (!TryGetDateTimeOffset(out v)) throw Wrong(); return v; }
        public Guid GetGuid() { Guid v; if (!TryGetGuid(out v)) throw Wrong(); return v; }
        public byte[] GetBytesFromBase64() { byte[] v; if (!TryGetBytesFromBase64(out v)) throw Wrong(); return v; }
        public bool ValueEquals(string text) { var t = T; if (t[4 * i] == 10) return text == null; return Text() == text; }
        public int GetArrayLength() { Need(3); var t = T; int n = 0, k = i + 1; while (t[4 * k] != 4) { n++; k = t[4 * k + 3]; } return n; }
        public int GetPropertyCount() { Need(1); var t = T; int n = 0, k = i + 1; while (t[4 * k] != 2) { n++; k = t[4 * (k + 1) + 3]; } return n; }
        public JsonElement this[int index] { get { Need(3); var t = T; int k = i + 1; if (index < 0) throw new IndexOutOfRangeException(); while (t[4 * k] != 4) { if (index-- == 0) return new JsonElement(d, k); k = t[4 * k + 3]; } throw new IndexOutOfRangeException(); } }
        public bool TryGetProperty(string propertyName, out JsonElement value)
        {
            if (propertyName == null) throw new ArgumentNullException("propertyName");
            Need(1); var t = T; int k = i + 1, found = -1;
            while (t[4 * k] != 2) { if (Plain(d.text, t[4 * k + 1], t[4 * k + 2]) == propertyName) found = k + 1; k = t[4 * (k + 1) + 3]; }      // the last one with this name
            value = found < 0 ? default(JsonElement) : new JsonElement(d, found); return found >= 0;
        }
        public JsonElement GetProperty(string propertyName) { JsonElement v; if (TryGetProperty(propertyName, out v)) return v; if (Environment.Version.Major >= 11) throw new KeyNotFoundException("The given key '" + propertyName + "' was not present in the dictionary."); throw new KeyNotFoundException(); }
        public ArrayEnumerator EnumerateArray() { Need(3); return new ArrayEnumerator(this); }
        public ObjectEnumerator EnumerateObject() { Need(1); return new ObjectEnumerator(this); }
        public static JsonElement ParseValue(ref Utf8JsonReader reader) { return JsonDocument.ParseValue(ref reader).RootElement; }
        public void WriteTo(Utf8JsonWriter writer) { if (writer == null) throw new ArgumentNullException("writer"); var t = T; writer.Element(this); }
        public JsonElement Clone() { var t = T; return new JsonElement(new JsonDocument(d.text, t), i); }
        public override string ToString() { if (d == null) return ""; switch (d.Tokens[4 * i]) { case 10: return ""; case 8: return "True"; case 9: return "False"; case 6: return GetString(); default: return Raw(); } }
        public struct ArrayEnumerator : IEnumerable<JsonElement>, IEnumerator<JsonElement>
        {
            readonly JsonElement of; int at;
            internal ArrayEnumerator(JsonElement of) { this.of = of; at = -1; }
            public JsonElement Current { get { return at < 0 ? default(JsonElement) : new JsonElement(of.d, at); } }
            object IEnumerator.Current { get { return Current; } }
            public bool MoveNext() { var t = of.d.Tokens; if (at == -2) return false; at = at < 0 ? of.i + 1 : t[4 * at + 3]; if (t[4 * at] == 4) { at = -2; return false; } return true; }
            public void Reset() { at = -1; }
            public void Dispose() { at = -2; }
            public ArrayEnumerator GetEnumerator() { return new ArrayEnumerator(of); }
            IEnumerator<JsonElement> IEnumerable<JsonElement>.GetEnumerator() { return GetEnumerator(); }
            IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        }
        public struct ObjectEnumerator : IEnumerable<JsonProperty>, IEnumerator<JsonProperty>
        {
            readonly JsonElement of; int at;
            internal ObjectEnumerator(JsonElement of) { this.of = of; at = -1; }
            public JsonProperty Current { get { return at < 0 ? default(JsonProperty) : new JsonProperty(new JsonElement(of.d, at + 1)); } }
            object IEnumerator.Current { get { return Current; } }
            public bool MoveNext() { var t = of.d.Tokens; if (at == -2) return false; at = at < 0 ? of.i + 1 : t[4 * (at + 1) + 3]; if (t[4 * at] == 2) { at = -2; return false; } return true; }
            public void Reset() { at = -1; }
            public void Dispose() { at = -2; }
            public ObjectEnumerator GetEnumerator() { return new ObjectEnumerator(of); }
            IEnumerator<JsonProperty> IEnumerable<JsonProperty>.GetEnumerator() { return GetEnumerator(); }
            IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        }
    }
    public readonly struct JsonProperty
    {
        readonly JsonElement v;
        internal JsonProperty(JsonElement v) { this.v = v; }
        public JsonElement Value { get { return v; } }
        public string Name { get { if (v.d == null) throw new InvalidOperationException(); var t = v.d.Tokens; int k = 4 * (v.i - 1); return JsonElement.Plain(v.d.text, t[k + 1], t[k + 2]); } }
        public void WriteTo(Utf8JsonWriter writer) { if (writer == null) throw new ArgumentNullException("writer"); writer.WritePropertyName(Name); writer.Element(v); }
        public bool NameEquals(string text) { return Name == text; }
        public override string ToString() { if (v.d == null) throw new InvalidOperationException(); var t = v.d.Tokens; int k = 4 * (v.i - 1), e = 4 * v.i; if (t[e] == 1 || t[e] == 3) e = 4 * (t[e + 3] - 1); return Alchemy.Kernel.JsonText(v.d.text, t[k + 1], t[e + 2], false); }
    }
    public static class JsonSerializer
    {
        public static bool IsReflectionEnabledByDefault { get { return true; } }
        static JsonSerializerOptions Of(JsonSerializerOptions o) { if (o == null) return JsonSerializerOptions.Default; o.Use(); return o; }
        static string Write(object v, Type type, JsonSerializerOptions o) { o = Of(o); var w = new Alchemy.JsonWrite(o); w.Root(v, type); return w.sb.ToString(); }
        static object Read(string text, int[] t, int at, Type type, JsonSerializerOptions o) { var r = new Alchemy.JsonTake(text, t, at, o); return r.Root(type); }
        static object Read(string text, Type type, JsonSerializerOptions o) { o = Of(o); return Read(text, Alchemy.Kernel.JsonRead(text, o.Flags, o.Deepest), 0, type, o); }
        static void Fits(object value, Type inputType) { if (inputType == null) throw new ArgumentNullException("inputType"); if (value != null && !Alchemy.Kernel.JsonIs(value, inputType)) throw new ArgumentException("The specified type " + inputType + " must derive from the specific value's type " + value.GetType() + "."); }
        public static string Serialize<TValue>(TValue value, JsonSerializerOptions options = null) { return Write(value, typeof(TValue), options); }
        public static string Serialize(object value, Type inputType, JsonSerializerOptions options = null) { Fits(value, inputType); return Write(value, inputType, options); }
        public static byte[] SerializeToUtf8Bytes<TValue>(TValue value, JsonSerializerOptions options = null) { return Encoding.UTF8.GetBytes(Write(value, typeof(TValue), options)); }
        public static byte[] SerializeToUtf8Bytes(object value, Type inputType, JsonSerializerOptions options = null) { Fits(value, inputType); return Encoding.UTF8.GetBytes(Write(value, inputType, options)); }
        public static void Serialize<TValue>(Stream utf8Json, TValue value, JsonSerializerOptions options = null) { if (utf8Json == null) throw new ArgumentNullException("utf8Json"); var b = SerializeToUtf8Bytes(value, options); utf8Json.Write(b, 0, b.Length); }
        public static JsonDocument SerializeToDocument<TValue>(TValue value, JsonSerializerOptions options = null) { return JsonDocument.Parse(Write(value, typeof(TValue), options)); }
        public static JsonElement SerializeToElement<TValue>(TValue value, JsonSerializerOptions options = null) { return SerializeToDocument(value, options).RootElement; }
        public static TValue Deserialize<TValue>(string json, JsonSerializerOptions options = null) { if (json == null) throw new ArgumentNullException("json"); return (TValue)Read(json, typeof(TValue), options); }
        public static object Deserialize(string json, Type returnType, JsonSerializerOptions options = null) { if (json == null) throw new ArgumentNullException("json"); if (returnType == null) throw new ArgumentNullException("returnType"); return Read(json, returnType, options); }
        public static TValue Deserialize<TValue>(Stream utf8Json, JsonSerializerOptions options = null) { if (utf8Json == null) throw new ArgumentNullException("utf8Json"); return (TValue)Read(new StreamReader(utf8Json).ReadToEnd(), typeof(TValue), options); }
        public static TValue Deserialize<TValue>(this JsonElement element, JsonSerializerOptions options = null) { return (TValue)Read(element.GetRawText(), typeof(TValue), options); }
        public static object Deserialize(this JsonElement element, Type returnType, JsonSerializerOptions options = null) { return Read(element.GetRawText(), returnType, options); }
        public static void Serialize<TValue>(Utf8JsonWriter writer, TValue value, JsonSerializerOptions options = null) { if (writer == null) throw new ArgumentNullException("writer"); options = Of(options); writer.Form(Alchemy.JsonForm.For(typeof(TValue), options), value, typeof(TValue), options); writer.Flush(); }
        public static void Serialize(Utf8JsonWriter writer, object value, Type inputType, JsonSerializerOptions options = null) { if (writer == null) throw new ArgumentNullException("writer"); Fits(value, inputType); options = Of(options); writer.Form(Alchemy.JsonForm.For(inputType, options), value, inputType, options); writer.Flush(); }
        static object Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions o)
        {
            o = Of(o); if (reader.i < 0 || reader.K == 5) reader.Read(); int at = reader.i; var all = reader.Take(o);
            try { reader.Skip(); } catch (JsonReaderException) { all.Broken(); }
            if (Environment.Version.Major >= 11) { all.i = at; return all.Part(type); }
            string s = Alchemy.Kernel.JsonText(reader.text, reader.t[4 * at + 1], reader.t[4 * reader.i + 2], false);      // until .NET 11 the places count from where the value begins
            return new Alchemy.JsonTake(s, Alchemy.Kernel.JsonRead(s, reader.flags, reader.deepest), 0, o, reader.flags, reader.deepest).Part(type);
        }
        public static TValue Deserialize<TValue>(ref Utf8JsonReader reader, JsonSerializerOptions options = null) { return (TValue)Read(ref reader, typeof(TValue), options); }
        public static object Deserialize(ref Utf8JsonReader reader, Type returnType, JsonSerializerOptions options = null) { if (returnType == null) throw new ArgumentNullException("returnType"); return Read(ref reader, returnType, options); }
        public static TValue Deserialize<TValue>(this System.Text.Json.Nodes.JsonNode node, JsonSerializerOptions options = null) { return (TValue)Read(node == null ? "null" : node.ToJsonString(), typeof(TValue), options); }
        public static object Deserialize(this System.Text.Json.Nodes.JsonNode node, Type returnType, JsonSerializerOptions options = null) { return Read(node == null ? "null" : node.ToJsonString(), returnType, options); }
        public static System.Text.Json.Nodes.JsonNode SerializeToNode<TValue>(TValue value, JsonSerializerOptions options = null) { return System.Text.Json.Nodes.JsonNode.Parse(Write(value, typeof(TValue), options)); }
        public static System.Text.Json.Nodes.JsonNode SerializeToNode(object value, Type inputType, JsonSerializerOptions options = null) { Fits(value, inputType); return System.Text.Json.Nodes.JsonNode.Parse(Write(value, inputType, options)); }
        public static TValue Deserialize<TValue>(this JsonDocument document, JsonSerializerOptions options = null) { if (document == null) throw new ArgumentNullException("document"); return (TValue)Read(document.RootElement.GetRawText(), typeof(TValue), options); }
        public static TValue Deserialize<TValue>(ReadOnlySpan<byte> utf8Json, JsonSerializerOptions options = null) { return (TValue)Read(Encoding.UTF8.GetString(utf8Json.ToArray()), typeof(TValue), options); }
        public static object Deserialize(ReadOnlySpan<byte> utf8Json, Type returnType, JsonSerializerOptions options = null) { if (returnType == null) throw new ArgumentNullException("returnType"); return Read(Encoding.UTF8.GetString(utf8Json.ToArray()), returnType, options); }
    }
}
namespace System.Text.Json.Serialization
{
    public abstract class JsonConverter { internal JsonConverter() { } public abstract Type Type { get; } public abstract bool CanConvert(Type typeToConvert); internal virtual bool Nulls { get { return false; } } internal virtual Alchemy.JsonForm Form() { return null; } }
    public abstract class JsonConverterFactory : JsonConverter { protected JsonConverterFactory() { } public override Type Type { get { return null; } } public abstract JsonConverter CreateConverter(Type typeToConvert, JsonSerializerOptions options); }
    public class JsonStringEnumConverter : JsonConverterFactory
    {
        internal JsonNamingPolicy names; internal bool numbers = true; internal Type only;
        public JsonStringEnumConverter() { }
        public JsonStringEnumConverter(JsonNamingPolicy namingPolicy = null, bool allowIntegerValues = true) { names = namingPolicy; numbers = allowIntegerValues; }
        public override bool CanConvert(Type typeToConvert) { return typeToConvert.IsEnum && (only == null || only == typeToConvert); }
        public override JsonConverter CreateConverter(Type typeToConvert, JsonSerializerOptions options) { Alchemy.Kernel.Refuse("JsonStringEnumConverter.CreateConverter", "The serializer asks it itself."); return null; }
    }
    public sealed class JsonStringEnumConverter<TEnum> : JsonStringEnumConverter where TEnum : struct
    {
        public JsonStringEnumConverter() { only = typeof(TEnum); }
        public JsonStringEnumConverter(JsonNamingPolicy namingPolicy = null, bool allowIntegerValues = true) : base(namingPolicy, allowIntegerValues) { only = typeof(TEnum); }
    }
    public abstract class ReferenceHandler
    {
        sealed class Cut : ReferenceHandler { } sealed class Kept : ReferenceHandler { }
        internal ReferenceHandler() { }
        static readonly ReferenceHandler cut = new Cut(), kept = new Kept();
        public static ReferenceHandler IgnoreCycles { get { return cut; } }
        public static ReferenceHandler Preserve { get { return kept; } }
    }
}
namespace Alchemy
{
    public static class JsonDates
    {
        static long late;
        static int[] Parts(string s) { var p = Kernel.JsonDate(s); late = 0; if (p != null && p[3] == 24 && p[4] + p[5] + p[6] == 0 && Environment.Version.Major >= 11) { p[3] = 0; late = 864000000000L; } return p; }      // 24:00 is the next day from .NET 11 on
        public static bool Read(string s, out DateTime v)
        {
            v = default(DateTime); var p = Parts(s); if (p == null) return false;
            if (p[0] < 1 || p[1] < 1 || p[1] > 12 || p[2] < 1 || p[2] > DateTime.DaysInMonth(p[0], p[1]) || p[3] > 23 || p[4] > 59 || p[5] > 59) return false;
            long t = new DateTime(p[0], p[1], p[2], p[3], p[4], p[5]).Ticks + p[6] + late;
            if (p[7] == 2) { t -= p[8] * 600000000L; if (t < 0 || t > 3155378975999999999L) return false; v = new DateTime(t, DateTimeKind.Utc).ToLocalTime(); return true; }
            v = new DateTime(t, p[7] == 1 ? DateTimeKind.Utc : DateTimeKind.Unspecified); return true;
        }
        public static bool Read(string s, out DateTimeOffset v)
        {
            v = default(DateTimeOffset); var p = Parts(s); if (p == null) return false; DateTime d; int kind = p[7];
            if (p[0] < 1 || p[1] < 1 || p[1] > 12 || p[2] < 1 || p[2] > DateTime.DaysInMonth(p[0], p[1]) || p[3] > 23 || p[4] > 59 || p[5] > 59) return false;
            d = new DateTime(new DateTime(p[0], p[1], p[2], p[3], p[4], p[5]).Ticks + p[6] + late);
            if (kind == 0) { v = new DateTimeOffset(d); return true; }
            long t = d.Ticks - p[8] * 600000000L; if (t < 0 || t > 3155378975999999999L) return false;
            v = new DateTimeOffset(d, TimeSpan.FromTicks(p[8] * 600000000L)); return true;
        }
        public static bool Read(string s, out Guid v) { v = Guid.Empty; return s.Length == 36 && s[8] == '-' && Guid.TryParse(s, out v); }
        public static byte[] Bytes(string s) { foreach (char c in s) if (c <= ' ') return null; try { return Convert.FromBase64String(s); } catch (FormatException) { return null; } }
    }
    // ---- writing ----
    public sealed class JsonWrite
    {
        public readonly StringBuilder sb; public readonly JsonSerializerOptions o; public readonly List<string> path = new List<string>(); readonly bool indented; int depth; readonly List<object> open; public object tag; public string tagName; readonly int mode, size; readonly char blank; readonly string line; readonly JsonSerializerOptions like;
        public JsonWrite(JsonSerializerOptions o, StringBuilder sb, int depth, JsonWriterOptions w, int mode) : this(o) { this.sb = sb; this.depth = depth; indented = w.Indented; this.mode = mode; size = w.IndentSize; blank = w.IndentCharacter; line = w.NewLine; if (indented != o.WriteIndented || mode != o.Mode || size != o.IndentSize || blank != o.IndentCharacter || line != o.NewLine) like = new JsonSerializerOptions { WriteIndented = indented, Encoder = w.Encoder, IndentSize = size, IndentCharacter = blank, NewLine = line }; else like = o; }
        public Utf8JsonWriter Writer() { return new Utf8JsonWriter(sb, like, depth); }
        public JsonWrite(JsonSerializerOptions o) { this.o = o; like = o; sb = new StringBuilder(); mode = o.Mode; size = o.IndentSize; blank = o.IndentCharacter; line = o.NewLine; indented = o.WriteIndented; if (o.ReferenceHandler != null) { if (o.ReferenceHandler == ReferenceHandler.Preserve) Kernel.Refuse("ReferenceHandler.Preserve", "IgnoreCycles is served."); open = new List<object>(); } }
        public string Path() { var s = new StringBuilder("$"); foreach (var n in path) JsonForm.Step(s, n); return s.ToString(); }
        public void Root(object v, Type type) { JsonForm f; try { f = JsonForm.For(type, o); } catch (NotSupportedException e) { throw new NotSupportedException(e.Message + " Path: " + Path() + ".", e); } Go(f, v); }
        public void Go(JsonForm f, object v) { try { f.Write(this, v); } catch (NotSupportedException e) { if (e.Message.IndexOf(" Path: ") >= 0) throw; throw new NotSupportedException(e.Message + " Path: " + Path() + ".", e); } }
        public bool Open(char c, object v)
        {
            if (open != null && v != null) { foreach (var x in open) if (ReferenceEquals(x, v)) { sb.Append("null"); return false; } }
            if (depth >= o.Deepest) throw new JsonException("A possible object cycle was detected. This can either be due to a cycle or if the object depth is larger than the maximum allowed depth of " + o.Deepest + ". Consider using ReferenceHandler.Preserve on JsonSerializerOptions to support cycles. Path: " + Path() + ".", Path(), null, null);
            if (open != null) open.Add(v); depth++; sb.Append(c); return true;
        }
        void Line() { sb.Append(line).Append(blank, depth * size); }
        public void Next(ref bool first) { if (!first) sb.Append(','); first = false; if (indented) Line(); }
        public void Close(char c, bool empty) { depth--; if (indented && !empty) Line(); sb.Append(c); if (open != null) open.RemoveAt(open.Count - 1); }
        public void Name(string n) { sb.Append(Kernel.JsonQuote(n, mode)).Append(indented ? ": " : ":"); }
        public void Text(string s) { sb.Append(Kernel.JsonQuote(s, mode)); }
        public void Element(JsonElement e)
        {
            if (e.d == null) throw new InvalidOperationException(); var t = e.d.Tokens;
            try { Element(e.d, e.i); } catch (InvalidOperationException x) { throw new JsonException("The object or value could not be serialized. Path: " + Path() + ".", Path(), null, null, x); }
        }
        void Element(JsonDocument d, int i)
        {
            var t = d.Tokens; bool first = true; int k = i + 1;
            switch (t[4 * i])
            {
                case 1: sb.Append('{'); depth++; while (t[4 * k] != 2) { Next(ref first); Name(JsonElement.Plain(d.text, t[4 * k + 1], t[4 * k + 2])); Element(d, k + 1); k = t[4 * (k + 1) + 3]; } depth--; if (indented && !first) Line(); sb.Append('}'); break;
                case 3: sb.Append('['); depth++; while (t[4 * k] != 4) { Next(ref first); Element(d, k); k = t[4 * k + 3]; } depth--; if (indented && !first) Line(); sb.Append(']'); break;
                case 6: Text(JsonElement.Plain(d.text, t[4 * i + 1], t[4 * i + 2])); break;
                default: sb.Append(Kernel.JsonText(d.text, t[4 * i + 1], t[4 * i + 2], false)); break;
            }
        }
    }
    // ---- reading ----
    public sealed class JsonStep { public string name; public int index = -1; }
    public sealed class JsonTake
    {
        public readonly string text; public readonly int[] t; public int i; public readonly JsonSerializerOptions o; public readonly List<JsonStep> path = new List<JsonStep>(); JsonDocument doc; public readonly int flags, deepest;
        public JsonTake(string text, int[] t, int at, JsonSerializerOptions o) { this.text = text; this.t = t; i = at; this.o = o; flags = o.Flags; deepest = o.Deepest; }
        public JsonTake(string text, int[] t, int at, JsonSerializerOptions o, int flags, int deepest) { this.text = text; this.t = t; i = at; this.o = o; this.flags = flags; this.deepest = deepest; }
        public void Broken() { i = t.Length / 4 - 1; throw Fault(); }
        public void Fill(JsonException e) { var p = Kernel.JsonPlace(text, End); e.path = Path(); e.line = p[0]; e.place = p[1]; }
        public void Say(NotSupportedException e, Type type) { if (e.Message.IndexOf(" Path: ") >= 0) return; throw new NotSupportedException(e.Message + (e.Message.IndexOf(type.ToString()) >= 0 ? "" : " The unsupported member type is located on type '" + type + "'.") + Where(Kernel.JsonPlace(text, End)), e); }
        public string Plain2() { return String(typeof(string)); }
        public int Kind { get { int k = 4 * i; if (k >= t.Length) return -1; if (t[k] == 0) throw Fault(); return t[k]; } }
        public int Next { get { return t[4 * i + 3]; } }
        public string Path() { var s = new StringBuilder("$"); foreach (var n in path) { if (n.index >= 0) s.Append('[').Append(n.index).Append(']'); else if (n.name != null) JsonForm.Step(s, n.name); } return s.ToString(); }
        public int pin = -1;      // the token whose place a fault names, when it is not the one that is read
        int End { get { int k = 4 * (pin >= 0 ? pin : i); if (k >= t.Length) k = t.Length - 4; return t[k] == 5 ? t[k + 3] : t[k] == 1 || t[k] == 3 ? t[k + 1] + 1 : t[k + 2]; } }
        string Where(int[] p) { return " Path: " + Path() + " | LineNumber: " + p[0] + " | BytePositionInLine: " + p[1] + "."; }
        Exception Fault() { var p = Kernel.JsonPlace(text, t[4 * i + 1]); string m = Kernel.JsonFault(text, flags, deepest); return new JsonException(m + Where(p), Path(), p[0], p[1], new JsonReaderException(m + " LineNumber: " + p[0] + " | BytePositionInLine: " + p[1] + ".", p[0], p[1])); }
        public Exception Bad(Type type, Exception inner = null) { return Say("The JSON value could not be converted to " + type + ".", inner); }
        public Exception Only(string m) { var p = Kernel.JsonPlace(text, End); return new JsonException(m, Path(), p[0], p[1]); }
        public Exception Say(string m, Exception inner = null) { var p = Kernel.JsonPlace(text, End); return new JsonException(m + Where(p), Path(), p[0], p[1], inner); }
        public string Token() { switch (Kind) { case 1: return "StartObject"; case 2: return "EndObject"; case 3: return "StartArray"; case 4: return "EndArray"; case 5: return "PropertyName"; case 6: return "String"; case 7: return "Number"; case 8: return "True"; case 9: return "False"; default: return "Null"; } }
        public Exception Not(Type type, string wanted) { return Bad(type, new InvalidOperationException("Cannot get the value of a token type '" + Token() + "' as " + wanted + ".")); }
        public string Raw() { return Kernel.JsonText(text, t[4 * i + 1], t[4 * i + 2], false); }
        public string Plain() { return JsonElement.Plain(text, t[4 * i + 1], t[4 * i + 2]); }
        public string String(Type type) { if (Kind != 6) throw Not(type, "a string"); string s = Kernel.JsonText(text, t[4 * i + 1] + 1, t[4 * i + 2] - 1, true); if (s == null) throw Bad(type, new InvalidOperationException(Kernel.JsonHalf(text, t[4 * i + 1] + 1, t[4 * i + 2] - 1))); return s; }
        public void Skip() { int k = Kind, end = Next; if (k == 1 || k == 3) { if (t[t.Length - 4] == 0 && end == 0) { i = t.Length / 4 - 1; throw Fault(); } } i = end; }
        public JsonElement Element() { if (doc == null) doc = new JsonDocument(text, t); int at = i; Skip(); return new JsonElement(doc, at); }
        public object Root(Type type)
        {
            object v = Part(type); int k = Kind; return v;
        }
        public object Part(Type type)
        {
            try { return JsonForm.For(type, o).Read(this); }
            catch (NotSupportedException e) { if (e.Message.IndexOf(" Path: ") >= 0) throw; throw new NotSupportedException(e.Message + Where(Kernel.JsonPlace(text, End)), e); }
        }
    }
    // ---- a type ----
    public abstract class JsonForm
    {
        protected static readonly CultureInfo I = CultureInfo.InvariantCulture;
        protected static int As { get { return Environment.Version.Major; } }
        public Type type; public JsonSerializerOptions o; public JsonNumberHandling numbers;
        public abstract object Read(JsonTake r);
        public abstract void Write(JsonWrite w, object v);
        public virtual string Key(object v) { throw NoKey(); }
        public virtual object FromKey(JsonTake r, string s) { throw NoKey(); }
        Exception NoKey() { Kernel.Refuse("a dictionary whose keys are " + type + " in JSON", "Keys that are text, numbers, enums, Guid, dates or bool are served."); return null; }
        public virtual bool Zero(object v) { return false; }
        public static void Step(StringBuilder s, string name) { if (name.IndexOfAny(special) >= 0 || As >= 11 && name.IndexOf('$') >= 0) s.Append("['").Append(name).Append("']"); else s.Append('.').Append(name); }
        static readonly char[] special = { '.', ' ', '\'', '/', '"', '[', ']', '(', ')', '\t', '\n', '\r', '\f', '\b', '\\', '\u0085', '\u2028', '\u2029' };
        public static JsonForm For(Type type, JsonSerializerOptions o)
        {
            string key = Kernel.JsonKey(type); JsonForm f;
            if (o.forms.TryGetValue(key, out f)) return f;
            var given = Given(type, o); var s = given == null ? Kernel.JsonShape(type) : null; string kind = given == null ? (string)s[0] : "own";
            if (given == null && (kind == "enum" && (int)s[2] == 2 || kind == "own")) { given = Made((Type)s[kind == "enum" ? 3 : 1], type, o, type.ToString()); kind = "own"; }
            switch (kind)
            {
                case "own": f = given.Form(); break;
                case "node": f = new JsonNodes((string)s[1]); break;
                case "object": f = new JsonAny(); break;
                case "bytes": f = new JsonBytes(); break;
                case "enum": f = new JsonEnum((int)s[2], type, o, ((string)s[1])[0] == 'u'); break;
                case "nullable": f = new JsonMaybe((Type)s[1]); break;
                case "array": f = new JsonList((Type)s[1], "Array"); break;
                case "list": f = new JsonList((Type)s[1], (string)s[2]); break;
                case "dictionary": f = new JsonMap((Type)s[1], (Type)s[2], (string)s[3]); break;
                case "pair": f = new JsonPair((Type)s[1], (Type)s[2]); break;
                case "class": case "struct": case "interface": case "abstract": f = s.Length > 2 ? new JsonPoly(kind, (int)s[1], s) : new JsonThing(kind, (int)s[1]); break;
                case "none": f = new JsonNone(s.Length > 1 ? (string)s[1] : type.ToString()); break;
                default: f = new JsonPlain(kind); break;
            }
            f.type = type; f.o = o; f.numbers = o.NumberHandling; o.forms[key] = f; f.Begin(); return f;
        }
        // a converter of the program among those of the options; a factory is asked for the one it makes
        public static JsonConverter Given(Type type, JsonSerializerOptions o) { foreach (var c in o.Own) if (!(c is JsonStringEnumConverter) && c.CanConvert(type)) return Of(c, type, o); return null; }
        static JsonConverter Of(JsonConverter c, Type type, JsonSerializerOptions o) { var f = c as JsonConverterFactory; if (f == null) return c; var m = f.CreateConverter(type, o); if (m == null) throw new InvalidOperationException("The converter '" + c.GetType() + "' cannot return a null value."); return m; }
        public static JsonConverter Made(Type converter, Type type, JsonSerializerOptions o, string where)
        {
            var c = (JsonConverter)Activator.CreateInstance(converter);
            if (!c.CanConvert(type)) { if (c is JsonStringEnumConverter) return null; throw new InvalidOperationException("The converter specified on '" + where + "' is not compatible with the type '" + type + "'."); }
            return Of(c, type, o);
        }
        public virtual void Begin() { }
        public virtual JsonForm With(JsonNumberHandling n) { return this; }
        protected void With(JsonForm f, JsonNumberHandling n) { f.type = type; f.o = o; f.numbers = n; }
        protected bool ReadNull(JsonTake r) { if (r.Kind != 10) return false; r.i++; return true; }
    }
    public sealed class JsonNone : JsonForm
    {
        readonly string name; public JsonNone(string name) { this.name = name; }
        Exception No() { return new NotSupportedException("Serialization and deserialization of '" + name + "' instances is not supported."); }
        public override object Read(JsonTake r) { if (ReadNull(r)) return null; throw No(); }
        public override void Write(JsonWrite w, object v) { if (v == null) { w.sb.Append("null"); return; } throw No(); }
    }
    public sealed class JsonAny : JsonForm
    {
        public override object Read(JsonTake r) { if (ReadNull(r)) return null; return r.Element(); }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null) { w.sb.Append("null"); return; }
            var t = v.GetType(); if (t == typeof(object)) { w.sb.Append("{}"); return; }
            var b = Kernel.JsonBase(t); For(b ?? t, o).Write(w, v);
        }
        public override string Key(object v) { var t = v.GetType(); return For(t, o).Key(v); }
    }
    public sealed class JsonMaybe : JsonForm
    {
        readonly Type of; JsonForm f; public JsonMaybe(Type of) { this.of = of; }
        public JsonMaybe(Type of, JsonForm f) { this.of = of; this.f = f; }
        public override void Begin() { f = For(of, o); }
        public override JsonForm With(JsonNumberHandling n) { var m = new JsonMaybe(of); With(m, n); m.f = f.With(n); return m; }
        public override object Read(JsonTake r) { if (ReadNull(r)) return null; try { return f.Read(r); } catch (JsonException e) when (e.Path == r.Path() && e.own.StartsWith("The JSON value could not be converted to " + of + ".")) { throw r.Bad(type, e.InnerException); } }
        public override void Write(JsonWrite w, object v) { if (v == null) w.sb.Append("null"); else f.Write(w, v); }
        public override string Key(object v) { return f.Key(v); }
    }
    public sealed class JsonBytes : JsonForm
    {
        public override object Read(JsonTake r) { if (ReadNull(r)) return null; var b = JsonDates.Bytes(r.String(type)); if (b == null) throw r.Bad(type, new FormatException("Cannot decode JSON text that is not encoded as valid Base64 to bytes.")); r.i++; return b; }
        public override void Write(JsonWrite w, object v) { if (v == null) w.sb.Append("null"); else w.sb.Append('"').Append(Convert.ToBase64String((byte[])v)).Append('"'); }
    }
    public sealed class JsonPlain : JsonForm
    {
        readonly string k; public JsonPlain(string k) { this.k = k; }
        public override JsonForm With(JsonNumberHandling n) { var p = new JsonPlain(k); With(p, n); return p; }
        static string Num(object v) { var f = v as IFormattable; return f.ToString(null, I); }
        string Show(object v)
        {
            switch (k)
            {
                case "bool": return (bool)v ? "true" : "false";
                case "System.DateTime": return ((DateTime)v).ToString("yyyy-MM-ddTHH:mm:ss.FFFFFFFK", I);
                case "System.DateTimeOffset": return ((DateTimeOffset)v).ToString("yyyy-MM-ddTHH:mm:ss.FFFFFFFzzz", I);
                case "System.DateOnly": return ((DateOnly)v).ToString("yyyy-MM-dd", I);
                case "System.TimeOnly": return ((TimeOnly)v).ToTimeSpan().ToString("c");
                case "System.TimeSpan": return ((TimeSpan)v).ToString("c");
                case "System.Uri": return ((Uri)v).OriginalString;
                case "char": case "string": case "System.Guid": case "System.Version": return v.ToString();
                default: return Num(v);
            }
        }
        bool IsNumber { get { return k != "bool" && k != "char" && k != "string" && (!k.StartsWith("System.") || k == "System.Decimal" || k == "System.Half" || k == "System.Int128" || k == "System.UInt128"); } }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null) { w.sb.Append("null"); return; }
            if (k == "bool") { w.sb.Append(Show(v)); return; }
            if (k == "System.Text.Json.JsonElement") { w.Element((JsonElement)v); return; }
            if (k == "System.Text.Json.JsonDocument") { w.Element(((JsonDocument)v).RootElement); return; }
            if (k == "System.DateTime" || k == "System.DateTimeOffset") { w.sb.Append('"').Append(Show(v)).Append('"'); return; }
            if (!IsNumber) { w.Text(Show(v)); return; }
            bool odd = false; if (k == "float64") { double d = (double)v; odd = double.IsNaN(d) || double.IsInfinity(d); } else if (k == "float32") { float d = (float)v; odd = float.IsNaN(d) || float.IsInfinity(d); }
            if (odd && (numbers & JsonNumberHandling.AllowNamedFloatingPointLiterals) == 0) throw new ArgumentException(".NET number values such as positive and negative infinity cannot be written as valid JSON. To make it work when using 'JsonSerializer', consider specifying 'JsonNumberHandling.AllowNamedFloatingPointLiterals' (see https://" + (Environment.Version.Major >= LearnFrom ? "learn" : "docs") + ".microsoft.com/dotnet/api/system.text.json.serialization.jsonnumberhandling).");
            if (odd || (numbers & JsonNumberHandling.WriteAsString) != 0) w.sb.Append('"').Append(Num(v)).Append('"'); else w.sb.Append(Num(v));
        }
        const int LearnFrom = 9;
        public override string Key(object v) { if (k == "bool") return (bool)v ? "True" : "False"; return Show(v); }
        public override bool Zero(object v)
        {
            switch (k) { case "string": case "System.Uri": case "System.Version": return false; case "bool": return !(bool)v; case "char": return (char)v == 0; case "float64": return (double)v == 0; case "float32": return (float)v == 0; case "System.Decimal": return (decimal)v == 0; case "System.Guid": return (Guid)v == Guid.Empty; case "System.DateTime": return (DateTime)v == default(DateTime); case "System.DateTimeOffset": return (DateTimeOffset)v == default(DateTimeOffset); case "System.TimeSpan": return (TimeSpan)v == TimeSpan.Zero; case "System.DateOnly": return (DateOnly)v == default(DateOnly); case "System.TimeOnly": return (TimeOnly)v == default(TimeOnly); case "System.Text.Json.JsonElement": return ((JsonElement)v).ValueKind == JsonValueKind.Undefined; default: return Num(v) == "0"; }
        }
        object Number(string s)
        {
            const NumberStyles N = NumberStyles.AllowLeadingSign, U = NumberStyles.None, F = NumberStyles.Float;
            switch (k)
            {
                case "int32": { int v; return int.TryParse(s, N, I, out v) ? (object)v : null; }
                case "int64": { long v; return long.TryParse(s, N, I, out v) ? (object)v : null; }
                case "int16": { short v; return short.TryParse(s, N, I, out v) ? (object)v : null; }
                case "int8": { sbyte v; return sbyte.TryParse(s, N, I, out v) ? (object)v : null; }
                case "uint8": { byte v; return byte.TryParse(s, U, I, out v) ? (object)v : null; }
                case "uint16": { ushort v; return ushort.TryParse(s, U, I, out v) ? (object)v : null; }
                case "uint32": { uint v; return uint.TryParse(s, U, I, out v) ? (object)v : null; }
                case "uint64": { ulong v; return ulong.TryParse(s, U, I, out v) ? (object)v : null; }
                case "float64": { double v; return double.TryParse(s, F, I, out v) ? (object)v : null; }
                case "float32": { float v; return float.TryParse(s, F, I, out v) ? (object)v : null; }
                case "System.Decimal": { decimal v; return decimal.TryParse(s, F, I, out v) ? (object)v : null; }
                default: Kernel.Refuse("reading " + k + " from JSON", "The plain numbers, decimal, and the types of dates are read."); return null;
            }
        }
        static readonly char[] wordy = { 'n', 'N', '\u221e' };
        string Called()
        {
            if (Environment.Version.Major >= 11) return "the " + type.Name + " type";
            switch (k) { case "uint8": return "an unsigned byte"; case "int8": return "a signed byte"; case "int32": case "int64": case "int16": return "an " + type.Name; default: return "a " + type.Name; }
        }
        object Value(string s)
        {
            switch (k)
            {
                case "string": return s;
                case "char": return s.Length == 1 ? (object)s[0] : null;
                case "bool": { bool v; return bool.TryParse(s, out v) ? (object)v : null; }
                case "System.DateTime": { DateTime v; return JsonDates.Read(s, out v) ? (object)v : null; }
                case "System.DateTimeOffset": { DateTimeOffset v; return JsonDates.Read(s, out v) ? (object)v : null; }
                case "System.Guid": { Guid v; return JsonDates.Read(s, out v) ? (object)v : null; }
                case "System.TimeSpan": { TimeSpan v = TimeSpan.Zero; return (As >= 9 || s.IndexOf(':') > 0) && TimeSpan.TryParseExact(s, "c", I, out v) ? (object)v : null; }
                case "System.DateOnly": { DateOnly v; return DateOnly.TryParseExact(s, "yyyy-MM-dd", I, DateTimeStyles.None, out v) ? (object)v : null; }
                case "System.TimeOnly": { TimeSpan v = TimeSpan.Zero; return s.IndexOf(':') > 0 && TimeSpan.TryParseExact(s, "c", I, out v) && v >= TimeSpan.Zero && v.Days == 0 ? (object)TimeOnly.FromTimeSpan(v) : null; }
                case "System.Uri": { Uri v; if (s.StartsWith("/")) Kernel.Refuse("an address that begins with / read from JSON", "Write it with its scheme."); if (Uri.TryCreate(s, UriKind.Absolute, out v)) return v; Kernel.Refuse("an address that is not absolute read from JSON", "Write it with its scheme."); return null; }
                case "System.Version": { Version v; return Version.TryParse(s, out v) && v.ToString() == s ? v : null; }
                default: return Number(s);
            }
        }
        public override object FromKey(JsonTake r, string s) { object v = Value(s); if (v == null && k == "char") throw r.Not(type, "a char"); if (v == null) throw r.Bad(type, new FormatException(IsNumber ? "Either the JSON value is not in a supported format, or is out of bounds for " + Called() + "." : "The JSON value is not in a supported " + type.Name + " format.")); return v; }
        public override object Read(JsonTake r)
        {
            int kind = r.Kind; object v;
            if (k == "System.Text.Json.JsonElement") return r.Element();
            if (k == "System.Text.Json.JsonDocument") { if (kind == 10) { var n = r.Element(); return n.d.text == null ? null : JsonDocument.Parse("null"); } return JsonDocument.Parse(r.Element().GetRawText()); }
            if (kind == 10 && (k == "string" || k == "System.Uri" || k == "System.Version")) { r.i++; return null; }
            if (k == "bool") { if (kind != 8 && kind != 9) throw r.Not(type, "a boolean"); r.i++; return kind == 8; }
            if (IsNumber)
            {
                if (kind == 6 && (k == "float64" || k == "float32") && (numbers & JsonNumberHandling.AllowNamedFloatingPointLiterals) != 0) { string n = r.String(type); double d = 0; if (n == "NaN") d = double.NaN; else if (n == "Infinity") d = double.PositiveInfinity; else if (n == "-Infinity") d = double.NegativeInfinity; if (d != 0) { r.i++; return k == "float64" ? (object)d : (object)(float)d; } }
                string s; if (kind == 6 && (numbers & JsonNumberHandling.AllowReadingFromString) != 0) { s = r.String(type); if (s.Length == 0 || s[0] <= ' ' || s.IndexOfAny(wordy) >= 0 || s[s.Length - 1] <= ' ') s = "x"; } else { if (kind != 7) throw r.Not(type, "a number"); s = r.Raw(); }
                v = Number(s); if (v == null && k == "System.Decimal" && As < 11) throw r.Bad(type, new FormatException("The JSON value is either too large or too small for a Decimal.")); if (v == null) throw r.Bad(type, new FormatException("Either the JSON value is not in a supported format, or is out of bounds for " + Called() + ".")); r.i++; return v;
            }
            string x = r.String(type); v = Value(x);
            if (v == null) { if (k == "char") throw r.Not(type, "a char"); if (k == "System.Uri" || k == "System.Version" && As >= 11) throw r.Bad(type); throw r.Bad(type, new FormatException("The JSON value is not in a supported " + (k == "System.Version" && As < 9 ? "TimeSpan" : type.Name) + " format."));      /* .NET 8 says TimeSpan for a Version */ }
            r.i++; return v;
        }
    }
    public sealed class JsonEnum : JsonForm
    {
        bool words, digits = true, natural; JsonNamingPolicy names;
        public JsonEnum(int how, Type type, JsonSerializerOptions o, bool natural)
        {
            this.natural = natural;
            words = how == 1; foreach (var c in o.Own) { var e = c as JsonStringEnumConverter; if (e != null && (e.only == null || e.only == type)) { words = true; names = e.names; digits = e.numbers; break; } }
        }
        JsonEnum(bool words) { this.words = words; }
        public JsonForm Words() { var e = new JsonEnum(true); With(e, numbers); e.natural = natural; return e; }
        static string Digits(object v) { return ((Enum)v).ToString("D"); }
        string Name(object v) { string s = v.ToString(); if (names == null || char.IsDigit(s[0]) || s[0] == '-') return s; var l = s.Split(", "); for (int k = 0; k < l.Length; k++) l[k] = names.ConvertName(l[k]); return string.Join(", ", l); }
        static bool Plain(string s) { return s.Length > 0 && (char.IsDigit(s[0]) || s[0] == '-'); }
        public override void Write(JsonWrite w, object v)
        {
            if (!words) { if ((numbers & JsonNumberHandling.WriteAsString) != 0) w.sb.Append('"').Append(Digits(v)).Append('"'); else w.sb.Append(Digits(v)); return; }
            string s = Name(v); if (!Plain(s)) { w.Text(s); return; }
            if (!digits) throw new JsonException("The object or value could not be serialized. Path: " + w.Path() + ".", w.Path(), null, null); w.sb.Append(s);
        }
        public override string Key(object v) { return Name(v); }
        public override bool Zero(object v) { return Digits(v) == "0"; }
        object Of(string s) { if (As >= 9 && s.Length > 1 && s[s.Length - 1] == ',') s = s.Substring(0, s.Length - 1); foreach (string n in Enum.GetNames(type)) if (names != null && string.Equals(names.ConvertName(n), s, StringComparison.OrdinalIgnoreCase)) return Enum.Parse(type, n); object v; if (s.Length > 0 && Enum.TryParse(type, s, true, out v)) return v; return null; }
        public override object FromKey(JsonTake r, string s) { object v = Of(s); if (v == null) throw r.Bad(type); return v; }
        public override object Read(JsonTake r)
        {
            int kind = r.Kind; object v = null;
            if (kind == 6 && words) { string s = r.String(type); if (digits || As < 9 || !Plain(s)) v = Of(s); }
            else if (kind == 7 && (!words || digits) || kind == 6 && !words && (numbers & JsonNumberHandling.AllowReadingFromString) != 0) { string s = kind == 7 ? r.Raw() : r.String(type); if (Plain(s) && !(natural && s[0] == '-') && s[s.Length - 1] > ' ' && s.IndexOfAny(new[] { '.', 'e', 'E' }) < 0) { object x; if (Enum.TryParse(type, s, false, out x)) v = x; } }
            if (v == null) throw r.Bad(type); r.i++; return v;
        }
    }
    // ---- collections: what needs the type of the elements is a class with that type ----
    public abstract class JsonMany { public abstract IEnumerable<object> All(object v); public abstract object Make(List<object> l, string how, Type type); }
    public sealed class JsonMany<T> : JsonMany
    {
        public override IEnumerable<object> All(object v) { foreach (T x in (IEnumerable<T>)v) yield return x; }
        public override object Make(List<object> l, string how, Type type)
        {
            switch (how)
            {
                case "Array": { var a = new T[l.Count]; for (int k = 0; k < a.Length; k++) a[k] = (T)l[k]; return a; }
                case "List": { var a = new List<T>(); foreach (var x in l) a.Add((T)x); return a; }
                case "HashSet": { var a = new HashSet<T>(); foreach (var x in l) a.Add((T)x); return a; }
                case "Queue": { var a = new Queue<T>(); foreach (var x in l) a.Enqueue((T)x); return a; }
                case "Stack": { var a = new Stack<T>(); foreach (var x in l) a.Push((T)x); return a; }
                case "LinkedList": { var a = new LinkedList<T>(); foreach (var x in l) a.AddLast((T)x); return a; }
                case "SortedSet": { var a = new SortedSet<T>(); foreach (var x in l) a.Add((T)x); return a; }
                default: { object o = Activator.CreateInstance(type); var a = (ICollection<T>)o; foreach (var x in l) a.Add((T)x); return o; }
            }
        }
    }
    public sealed class JsonList : JsonForm
    {
        readonly Type of; readonly string how; JsonForm f; JsonMany many; public JsonList(Type of, string how) { this.of = of; this.how = how; }
        public override void Begin() { f = For(of, o); many = (JsonMany)Kernel.JsonHelper("Alchemy.JsonMany`1", of, null); }
        public override JsonForm With(JsonNumberHandling n) { var m = new JsonList(of, how); With(m, n); m.f = f.With(n); m.many = many; return m; }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null) { w.sb.Append("null"); return; }
            if (!w.Open('[', v)) return; bool first = true;
            foreach (object x in many.All(v)) { w.Next(ref first); f.Write(w, x); }
            w.Close(']', first);
        }
        public override object Read(JsonTake r)
        {
            if (ReadNull(r)) return null;
            if (r.Kind != 3) throw r.Bad(type);
            if (how == "") throw new NotSupportedException("The collection type '" + type + "' is abstract, an interface, or is read only, and could not be instantiated and populated.");
            var l = new List<object>(); var s = new JsonStep { index = 0 }; r.path.Add(s); r.i++;
            while (r.Kind != 4) { l.Add(f.Read(r)); s.index++; }
            r.path.RemoveAt(r.path.Count - 1); r.i++; return many.Make(l, how, type);
        }
    }
    public abstract class JsonBoth { public abstract object Make(List<object> keys, List<object> values, string how, Type type); public abstract void Split(object v, List<object> keys, List<object> values); public abstract object Pair(object k, object v); public abstract object First(object p); public abstract object Second(object p); public abstract void Put(object d, object k, object v); }
    public sealed class JsonBoth<K, V> : JsonBoth
    {
        public override object Make(List<object> keys, List<object> values, string how, Type type)
        {
            switch (how)
            {
                case "Dictionary": { var d = new Dictionary<K, V>(); for (int k = 0; k < keys.Count; k++) d[(K)keys[k]] = (V)values[k]; return d; }
                case "SortedDictionary": { var d = new SortedDictionary<K, V>(); for (int k = 0; k < keys.Count; k++) d[(K)keys[k]] = (V)values[k]; return d; }
                case "SortedList": { var d = new SortedList<K, V>(); for (int k = 0; k < keys.Count; k++) d[(K)keys[k]] = (V)values[k]; return d; }
                default: { object o = Activator.CreateInstance(type); var d = (IDictionary<K, V>)o; for (int k = 0; k < keys.Count; k++) d[(K)keys[k]] = (V)values[k]; return o; }
            }
        }
        public override void Split(object v, List<object> keys, List<object> values) { foreach (KeyValuePair<K, V> p in (IEnumerable<KeyValuePair<K, V>>)v) { keys.Add(p.Key); values.Add(p.Value); } }
        public override object Pair(object k, object v) { return new KeyValuePair<K, V>(k == null ? default(K) : (K)k, v == null ? default(V) : (V)v); }
        public override object First(object p) { return ((KeyValuePair<K, V>)p).Key; }
        public override object Second(object p) { return ((KeyValuePair<K, V>)p).Value; }
        public override void Put(object d, object k, object v) { ((IDictionary<K, V>)d)[(K)k] = (V)v; }
    }
    public sealed class JsonMap : JsonForm
    {
        readonly Type a, b; readonly string how; JsonForm k, f; public JsonBoth both; public JsonMap(Type a, Type b, string how) { this.a = a; this.b = b; this.how = how; }
        public override void Begin() { k = For(a, o); f = For(b, o); both = (JsonBoth)Kernel.JsonHelper("Alchemy.JsonBoth`2", a, b); }
        public override JsonForm With(JsonNumberHandling n) { var m = new JsonMap(a, b, how); With(m, n); m.k = k; m.f = f.With(n); m.both = both; return m; }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null) { w.sb.Append("null"); return; }
            if (!w.Open('{', v)) return; bool first = true; Inside(w, v, ref first, true); w.Close('}', first);
        }
        public void Inside(JsonWrite w, object v, ref bool first, bool policy)
        {
            var keys = new List<object>(); var values = new List<object>(); both.Split(v, keys, values);
            for (int n = 0; n < keys.Count; n++) { w.Next(ref first); string s = k.Key(keys[n]); if (policy && o.DictionaryKeyPolicy != null && (k is JsonPlain && type != null && keys[n] is string || k is JsonEnum)) s = o.DictionaryKeyPolicy.ConvertName(s); w.Name(s); f.Write(w, values[n]); }
        }
        public object Value(JsonTake r) { return f.Read(r); }
        public override object Read(JsonTake r)
        {
            if (ReadNull(r)) return null;
            if (r.Kind != 1) throw r.Bad(type);
            if (how == "") throw new NotSupportedException("The collection type '" + type + "' is abstract, an interface, or is read only, and could not be instantiated and populated.");
            var keys = new List<object>(); var values = new List<object>(); var s = new JsonStep(); r.path.Add(s); r.i++;
            while (r.Kind != 2) { string n = r.Plain(); s.name = n; object key = k.FromKey(r, n); r.i++; object v = f.Read(r); keys.Add(key); values.Add(v); }
            r.path.RemoveAt(r.path.Count - 1); r.i++; return both.Make(keys, values, how, type);
        }
    }
    public sealed class JsonPair : JsonForm
    {
        readonly Type a, b; JsonForm x, y; JsonBoth both; public JsonPair(Type a, Type b) { this.a = a; this.b = b; }
        public override void Begin() { x = For(a, o); y = For(b, o); both = (JsonBoth)Kernel.JsonHelper("Alchemy.JsonBoth`2", a, b); }
        string Named(string s) { return o.PropertyNamingPolicy == null ? s : o.PropertyNamingPolicy.ConvertName(s); }
        public override void Write(JsonWrite w, object v) { w.Open('{', null); bool first = true; w.Next(ref first); w.Name(Named("Key")); x.Write(w, both.First(v)); w.Next(ref first); w.Name(Named("Value")); y.Write(w, both.Second(v)); w.Close('}', false); }
        public override object Read(JsonTake r)
        {
            if (r.Kind != 1) throw r.Bad(type); object k = null, v = null; var s = new JsonStep(); r.path.Add(s); r.i++; var how = o.PropertyNameCaseInsensitive ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal;
            while (r.Kind != 2) { string n = r.Plain(); s.name = n; r.i++; if (string.Equals(n, Named("Key"), how)) k = x.Read(r); else if (string.Equals(n, Named("Value"), how)) v = y.Read(r); else r.Skip(); s.name = null; }
            r.path.RemoveAt(r.path.Count - 1); r.i++; return both.Pair(k, v);
        }
    }
    // ---- a class or struct with properties ----
    public abstract class JsonMember { public abstract object Get(object o, string owner, int get, int field); public abstract void Set(object o, string owner, int set, int field, object v); public abstract object None(); public abstract bool IsNone(object v); }
    public sealed class JsonMember<P> : JsonMember
    {
        public override object Get(object o, string owner, int get, int field) { if (field != 0) return Kernel.JsonField<P>(o, owner, field); return Kernel.JsonBind<Func<P>>(o, owner, get)(); }
        public override void Set(object o, string owner, int set, int field, object v) { P p = v == null ? default(P) : (P)v; if (field != 0) Kernel.JsonPut<P>(o, owner, field, p); else Kernel.JsonBind<Action<P>>(o, owner, set)(p); }
        public override object None() { return default(P); }
        public override bool IsNone(object v) { return EqualityComparer<P>.Default.Equals(v == null ? default(P) : (P)v, default(P)); }
    }
    public sealed class JsonPart
    {
        public string name, json, owner; public Type type, own; public int get, set, field, flags, order, numbers; public JsonForm form; public JsonMember at; public int parameter = -1;
        public bool Required { get { return (flags & 8) != 0; } }
        public object Get(object o) { return at.Get(o, owner, get, field); }
        public void Set(object o, object v) { at.Set(o, owner, set, field, v); }
    }
    public sealed class JsonThing : JsonForm
    {
        readonly string kind; readonly int own; readonly List<JsonPart> parts = new List<JsonPart>(); JsonPart rest; object[] maker; object[] defaults; bool ready;
        public JsonThing(string kind, int own) { this.kind = kind; this.own = own; }
        JsonForm Own(JsonPart p)
        {
            var s = Kernel.JsonShape(p.type); var t = (string)s[0] == "nullable" ? (Type)s[1] : null; JsonForm f; string where = type + "." + p.name;
            if (t != null && !((JsonConverter)Activator.CreateInstance(p.own)).CanConvert(p.type)) { f = Made(p.own, t, o, where).Form(); f.type = t; f.o = o; f.numbers = o.NumberHandling; f = new JsonMaybe(t, f); }
            else f = Made(p.own, p.type, o, where).Form();
            f.type = p.type; f.o = o; f.numbers = o.NumberHandling; return f;
        }
        void Ready()
        {
            if (ready) return; parts.Clear();
            var m = Kernel.JsonMembers(type); var l = new List<JsonPart>(); bool sorted = false;
            for (int k = 0; k < m.Length; k += 11)
            {
                var p = new JsonPart { name = (string)m[k], json = (string)m[k + 1], type = (Type)m[k + 2], get = (int)m[k + 3], set = (int)m[k + 4], field = (int)m[k + 5], flags = (int)m[k + 6], order = (int)m[k + 7], numbers = (int)m[k + 8], owner = (string)m[k + 9], own = (Type)m[k + 10] };
                if (p.field != 0 && !o.IncludeFields && (p.flags & 4) == 0) continue;
                if (p.order != 0) sorted = true;
                if (p.json == null) p.json = o.PropertyNamingPolicy == null ? p.name : o.PropertyNamingPolicy.ConvertName(p.name);
                l.Add(p);
            }
            if (sorted) l = l.OrderBy(p => p.order).ToList();
            foreach (var p in l)
            {
                if ((p.flags & 32) != 0) { if (p.Required) throw new InvalidOperationException("JsonPropertyInfo '" + p.json + "' defined in type '" + type + "' is marked required but does not specify a setter."); parts.Add(p); continue; }
                p.at = (JsonMember)Kernel.JsonHelper("Alchemy.JsonMember`1", p.type, null); p.form = p.own == null ? For(p.type, o) : Own(p);
                int n = p.numbers >= 0 ? p.numbers : own; if (n >= 0) p.form = p.form.With((JsonNumberHandling)n);
                if ((p.flags & 512) != 0) { var e = p.form as JsonEnum; if (e == null) Kernel.Refuse("[JsonConverter(typeof(JsonStringEnumConverter))] on " + p.name + ", which is no enum", "It is served on a property that is an enum."); p.form = e.Words(); }
                if ((p.flags & 256) != 0) { if (!(p.form is JsonMap)) Kernel.Refuse("[JsonExtensionData] on " + p.name + ", which is no dictionary", "Dictionary<string, object> and Dictionary<string, JsonElement> are served."); rest = p; continue; }
                foreach (var q in parts) if ((q.flags & 32) == 0 && string.Equals(q.json, p.json, o.PropertyNameCaseInsensitive ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal)) throw new InvalidOperationException("The JSON property name for '" + type + "." + p.json + "' collides with another property.");
                parts.Add(p);
            }
            if (kind == "class" || kind == "struct")
            {
                var c = Kernel.JsonMaker(type);
                for (int k = 1; k + 3 < c.Length; k += 4)
                {
                    JsonPart one = null; string n = (string)c[k];
                    foreach (var p in parts) if (p.at != null && string.Equals(p.name, n, StringComparison.OrdinalIgnoreCase) && p.type == (Type)c[k + 1]) { if (one != null) throw new InvalidOperationException("Members '" + (As >= 9 ? p : one).name + "' and '" + (As >= 9 ? one : p).name + "' on type '" + type + "' cannot both bind with parameter '" + n + "' in the deserialization constructor."); one = p; }
                }
            }
            ready = true;
        }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null) { w.sb.Append("null"); return; }
            Ready(); var tag = w.tag; w.tag = null; if (!w.Open('{', v)) return; bool first = true;
            if (tag != null) { w.Next(ref first); w.Name(w.tagName); if (tag is string) w.Text((string)tag); else w.sb.Append(tag); }
            foreach (var p in parts)
            {
                int f = p.flags; if ((f & (32 + 2048)) != 0) continue;
                if ((f & 1) == 0 && ((f & 4) == 0 || p.get == 0 && p.field == 0)) continue;
                bool readOnly = p.field != 0 ? (f & 1024) != 0 : (f & 2) == 0 && ((f & 4) == 0 || p.set == 0);
                if (readOnly && (f & 16) == 0 && !(p.form is JsonList) && !(p.form is JsonMap) && (p.field != 0 ? o.IgnoreReadOnlyFields : o.IgnoreReadOnlyProperties)) continue;
                object x = p.Get(v); var c = o.DefaultIgnoreCondition; bool never = (f & 16) != 0;
                if (x == null && ((f & (64 + 128)) != 0 || !never && (c == JsonIgnoreCondition.WhenWritingNull || c == JsonIgnoreCondition.WhenWritingDefault))) continue;
                if (x != null && ((f & 128) != 0 || !never && (f & 64) == 0 && c == JsonIgnoreCondition.WhenWritingDefault) && p.at.IsNone(x)) continue;
                w.Next(ref first); w.Name(p.json); w.path.Add(p.json); p.form.Write(w, x); w.path.RemoveAt(w.path.Count - 1);
            }
            if (rest != null) { object x = rest.Get(v); if (x != null) ((JsonMap)rest.form).Inside(w, x, ref first, false); }
            w.Close('}', first);
        }
        void Maker()
        {
            if (maker != null) return;
            if (kind == "interface" || kind == "abstract")
            {
                if (As >= 9) throw new NotSupportedException("Deserialization of interface or abstract types is not supported. Type '" + type + "'.");
                if (kind == "interface") throw new NotSupportedException("Deserialization of interface types is not supported. Type '" + type + "'.");
            }
            var m = Kernel.JsonMaker(type); int token = (int)m[0];
            if (token == -2) throw new InvalidOperationException("The type '" + type + "' cannot have more than one member that has the attribute 'System.Text.Json.Serialization.JsonConstructorAttribute'.");
            if (token == 0 || kind == "abstract") throw new NotSupportedException("Deserialization of types without a parameterless constructor, a singular parameterized constructor, or a parameterized constructor annotated with 'JsonConstructorAttribute' is not supported. Type '" + type + "'.");
            defaults = new object[(m.Length - 1) / 4];
            for (int k = 0; k < defaults.Length; k++)
            {
                string n = (string)m[4 * k + 1]; var t = (Type)m[4 * k + 2]; JsonPart found = null;
                foreach (var p in parts) if (string.Equals(p.name, n, StringComparison.OrdinalIgnoreCase) && p.type == t) { found = p; }
                if (found == null || (found.flags & 32) != 0 || found.at == null) { maker = null; throw new InvalidOperationException("Each parameter in the deserialization constructor on type '" + type + "' must bind to an object property or field on deserialization. " + (As >= 10 ? "Each parameter name and type must match with a property or field on the object. Fields are only considered when 'JsonSerializerOptions.IncludeFields' is enabled. The name match can be case-insensitive." : "Each parameter name must match with a property or field on the object. Fields are only considered when 'JsonSerializerOptions.IncludeFields' is enabled. The match can be case-insensitive.")); }
                found.parameter = k; defaults[k] = (int)m[4 * k + 3] == 1 ? Given(found, (string)m[4 * k + 4]) : found.at.None();
            }
            maker = m;
        }
        object Given(JsonPart p, string s)
        {
            if (s[0] == 'N') return p.at.None(); string v = s.Substring(2); if (s[0] == 'S') return v; var t = p.type;
            if (s[0] == 'F') { if (v.Length == 8) return BitConverter.Int32BitsToSingle(Convert.ToInt32(v, 16)); return BitConverter.Int64BitsToDouble(Convert.ToInt64(v, 16)); }
            if (t == typeof(bool)) return v != "0"; if (t == typeof(char)) return (char)int.Parse(v);
            var f = p.form; var shape = Kernel.JsonShape(t); if ((string)shape[0] == "nullable") { var inner = (Type)shape[1]; if (inner == typeof(bool)) return v != "0"; f = For(inner, o); }
            return f.FromKey(null, v);
        }
        public override object Read(JsonTake r)
        {
            if (kind != "struct" && ReadNull(r)) return null;
            if (r.Kind != 1) throw r.Bad(type);
            return Rest(r, null, false);
        }
        // the object from its { on, or from its first property; poly: how the type is called in it, tagged: that name has been read
        public object Rest(JsonTake r, string poly, bool tagged)
        {
            Ready(); Maker(); int token = (int)maker[0]; object made = null, extra = null; object[] args = null; List<JsonPart> late = null; List<object> values = null;
            if (defaults.Length == 0) made = Kernel.JsonNew(type, token, new object[0]); else { args = (object[])defaults.Clone(); late = new List<JsonPart>(); values = new List<object>(); }
            var s = new JsonStep(); r.path.Add(s); if (poly == null || tagged) r.i++; var seen = new List<JsonPart>(); var how = o.PropertyNameCaseInsensitive ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal;
            while (r.Kind != 2)
            {
                string n = r.Plain(); JsonPart p = null; foreach (var q in parts) if (string.Equals(q.json, n, how)) { p = q; break; }
                s.name = n;
                if (poly != null && (n == poly || n == "$type" || n == "$id" || n == "$ref")) { if (tagged && n == poly) throw r.Say(As >= 9 ? "Deserialized object contains a duplicate '" + n + "' metadata property." : "Deserialized object contains a duplicate type discriminator metadata property."); throw r.Say(JsonPoly.Late); }
                if (p == null)
                {
                    r.i++; if (rest == null) { r.Skip(); s.name = null; continue; }
                    if (extra == null) { extra = made == null ? null : rest.Get(made); if (extra == null) { extra = ((JsonMap)rest.form).both.Make(new List<object>(), new List<object>(), "Dictionary", rest.type); if (made != null) rest.Set(made, extra); else { late.Add(rest); values.Add(extra); } } }
                    ((JsonMap)rest.form).both.Put(extra, n, ((JsonMap)rest.form).Value(r)); s.name = null; continue;
                }
                s.name = p.json; r.i++; bool can = (p.flags & (32 + 4096)) == 0 && (p.parameter >= 0 && args != null || (p.field != 0 ? (p.flags & 1024) == 0 : p.set != 0 && ((p.flags & 2) != 0 || (p.flags & 4) != 0)));
                if (!can) { r.Skip(); s.name = null; continue; }
                object v;
                if (args != null && p.parameter < 0) { late.Add(p); values.Add(r.i); r.Skip(); s.name = null; if (p.Required) seen.Add(p); continue; }      // read when the object is there; a fault then names the place of its }
                if (p.parameter >= 0 && args != null && As < 11)       // until .NET 11 the fault of a value for the constructor names the class
                {
                    int deep = r.path.Count; try { v = p.form.Read(r); }
                    catch (JsonException e) { var i = e.InnerException; if (i == null || i is JsonException || r.path.Count != deep || !(i is InvalidOperationException || i is FormatException)) throw; throw r.Bad(type, i); }
                }
                else v = p.form.Read(r);
                if (p.parameter >= 0 && args != null) args[p.parameter] = v; else p.Set(made, v);
                if (p.Required) seen.Add(p); s.name = null;
            }
            r.path.RemoveAt(r.path.Count - 1);
            List<string> missing = null; foreach (var p in parts) if (p.Required && !seen.Contains(p)) { if (missing == null) missing = new List<string>(); missing.Add(p.json); }
            if (missing != null) throw r.Only(As >= 9 ? "JSON deserialization for type '" + type + "' was missing required properties including: '" + string.Join("', '", missing) + "'." : "JSON deserialization for type '" + type + "' was missing required properties, including the following: " + string.Join(", ", missing));
            if (made == null) { made = Kernel.JsonNew(type, token, args); int end = r.i; bool mine = r.pin < 0; if (mine) r.pin = end; r.path.Add(s);
                for (int k = 0; k < late.Count; k++) { if (late[k] == rest) { rest.Set(made, values[k]); continue; } s.name = late[k].json; r.i = (int)values[k]; late[k].Set(made, late[k].form.Read(r)); }
                r.path.RemoveAt(r.path.Count - 1); if (mine) r.pin = -1; r.i = end; }
            r.i++; return made;
        }
    }
}
