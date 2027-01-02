// JsonMore.cs - System.Text.Json: converters of the program, Utf8JsonReader, Utf8JsonWriter, JsonNode (dev38).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.Json.Serialization;
namespace System.Text.Json
{
    public struct JsonReaderOptions
    {
        int depth; JsonCommentHandling comments;
        public bool AllowTrailingCommas { get; set; }
        public int MaxDepth { get { return depth; } set { if (value < 0) throw new ArgumentOutOfRangeException("value", "Max depth must be positive."); depth = value; } }
        public JsonCommentHandling CommentHandling { get { return comments; } set { if (value == JsonCommentHandling.Allow) Alchemy.Kernel.Refuse("JsonCommentHandling.Allow for Utf8JsonReader", "Disallow and Skip are served."); comments = value; } }
        internal int Flags { get { return (comments == JsonCommentHandling.Skip ? 1 : 0) + (AllowTrailingCommas ? 2 : 0); } }
    }
    public ref struct Utf8JsonReader
    {
        internal readonly string text; internal readonly int[] t; internal int i; internal readonly int flags, deepest;
        public Utf8JsonReader(ReadOnlySpan<byte> jsonData, JsonReaderOptions options = default) { text = Encoding.UTF8.GetString(jsonData.ToArray()); flags = options.Flags; deepest = options.MaxDepth == 0 ? 64 : options.MaxDepth; t = Alchemy.Kernel.JsonRead(text, flags, deepest); i = -1; }
        internal Utf8JsonReader(Alchemy.JsonTake r) { text = r.text; t = r.t; i = r.i; flags = r.flags; deepest = r.deepest; }
        internal Alchemy.JsonTake Take(JsonSerializerOptions o) { return new Alchemy.JsonTake(text, t, i, o, flags, deepest); }
        internal int K { get { return i < 0 ? -1 : t[4 * i]; } }
        static JsonTokenType Of(int k) { switch (k) { case 1: return JsonTokenType.StartObject; case 2: return JsonTokenType.EndObject; case 3: return JsonTokenType.StartArray; case 4: return JsonTokenType.EndArray; case 5: return JsonTokenType.PropertyName; case 6: return JsonTokenType.String; case 7: return JsonTokenType.Number; case 8: return JsonTokenType.True; case 9: return JsonTokenType.False; case 10: return JsonTokenType.Null; default: return JsonTokenType.None; } }
        public JsonTokenType TokenType { get { return Of(K); } }
        public int CurrentDepth { get { int d = 0; for (int k = 0; k < i; k++) { int x = t[4 * k]; if (x == 1 || x == 3) d++; else if (x == 2 || x == 4) d--; } int y = K; return y == 2 || y == 4 ? d - 1 : d; } }
        public long TokenStartIndex { get { return i < 0 ? 0 : t[4 * i + 1]; } }
        public long BytesConsumed { get { if (i < 0) return 0; int k = 4 * i; return t[k] == 5 ? t[k + 3] : t[k] == 1 || t[k] == 3 ? t[k + 1] + 1 : t[k + 2]; } }
        public bool IsFinalBlock { get { return true; } }
        public bool HasValueSequence { get { return false; } }
        string Inner { get { int k = 4 * i; if (t[k] == 1 || t[k] == 3) return t[k] == 1 ? "{" : "["; int q = t[k] == 5 || t[k] == 6 ? 1 : 0; return Alchemy.Kernel.JsonText(text, t[k + 1] + q, t[k + 2] - q, false); } }
        public ReadOnlySpan<byte> ValueSpan { get { if (i < 0) return default; return new ReadOnlySpan<byte>(Encoding.UTF8.GetBytes(Inner)); } }
        public bool ValueIsEscaped { get { int k = K; return (k == 5 || k == 6) && Inner.IndexOf('\\') >= 0; } }
        public bool Read()
        {
            int k = 4 * (i + 1); if (k >= t.Length) return false;
            if (t[k] == 0) { var p = Alchemy.Kernel.JsonPlace(text, t[k + 1]); throw new JsonReaderException(Alchemy.Kernel.JsonFault(text, flags, deepest) + " LineNumber: " + p[0] + " | BytePositionInLine: " + p[1] + ".", p[0], p[1]); }
            i++; return true;
        }
        public void Skip() { if (K == 5) Read(); int k = K; if (k != 1 && k != 3) return; int open = 1; while (open > 0) { Read(); k = K; if (k == 1 || k == 3) open++; else if (k == 2 || k == 4) open--; } }
        public bool TrySkip() { Skip(); return true; }
        static Exception Marked(Exception e) { Alchemy.Kernel.JsonMark(e, true); return e; }
        Exception Not(string what) { return Marked(new InvalidOperationException("Cannot get the value of a token type '" + TokenType + "' as " + what + ".")); }
        static Exception Odd(string m) { return Marked(new FormatException(m)); }
        public string GetString()
        {
            int k = K; if (k == 10) return null; if (k != 5 && k != 6) throw Not("a string"); k = 4 * i;
            string s = Alchemy.Kernel.JsonText(text, t[k + 1] + 1, t[k + 2] - 1, true); if (s == null) throw Marked(new InvalidOperationException(Alchemy.Kernel.JsonHalf(text, t[k + 1] + 1, t[k + 2] - 1))); return s;
        }
        public bool GetBoolean() { int k = K; if (k == 8) return true; if (k == 9) return false; throw Not("a boolean"); }
        public bool ValueTextEquals(string text) { int k = K; if (k != 5 && k != 6) throw new InvalidOperationException("Cannot compare the value of a token type '" + TokenType + "' to text."); return GetString() == (text ?? ""); }
        string Number() { if (K != 7) throw Not("a number"); int k = 4 * i; return Alchemy.Kernel.JsonText(text, t[k + 1], t[k + 2], false); }
        static Exception Range(string old, string name) { return Odd("Either the JSON value is not in a supported format, or is out of bounds for " + (Environment.Version.Major >= 11 ? "the " + name + " type" : old) + "."); }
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
        public int GetInt32() { int v; if (!TryGetInt32(out v)) throw Range("an Int32", "Int32"); return v; }
        public long GetInt64() { long v; if (!TryGetInt64(out v)) throw Range("an Int64", "Int64"); return v; }
        public short GetInt16() { short v; if (!TryGetInt16(out v)) throw Range("an Int16", "Int16"); return v; }
        public sbyte GetSByte() { sbyte v; if (!TryGetSByte(out v)) throw Range("a signed byte", "SByte"); return v; }
        public byte GetByte() { byte v; if (!TryGetByte(out v)) throw Range("an unsigned byte", "Byte"); return v; }
        public ushort GetUInt16() { ushort v; if (!TryGetUInt16(out v)) throw Range("a UInt16", "UInt16"); return v; }
        public uint GetUInt32() { uint v; if (!TryGetUInt32(out v)) throw Range("a UInt32", "UInt32"); return v; }
        public ulong GetUInt64() { ulong v; if (!TryGetUInt64(out v)) throw Range("a UInt64", "UInt64"); return v; }
        public double GetDouble() { double v; if (!TryGetDouble(out v)) throw Range("a Double", "Double"); return v; }
        public float GetSingle() { float v; if (!TryGetSingle(out v)) throw Range("a Single", "Single"); return v; }
        public decimal GetDecimal() { decimal v; if (!TryGetDecimal(out v)) throw Environment.Version.Major >= 11 ? Range("", "Decimal") : Odd("The JSON value is either too large or too small for a Decimal."); return v; }
        string Text() { if (K != 6) throw Not("a string"); return GetString(); }
        static Exception Format(string name) { return Odd("The JSON value is not in a supported " + name + " format."); }
        public bool TryGetDateTime(out DateTime value) { return Alchemy.JsonDates.Read(Text(), out value); }
        public bool TryGetDateTimeOffset(out DateTimeOffset value) { return Alchemy.JsonDates.Read(Text(), out value); }
        public bool TryGetGuid(out Guid value) { return Alchemy.JsonDates.Read(Text(), out value); }
        public bool TryGetBytesFromBase64(out byte[] value) { value = Alchemy.JsonDates.Bytes(Text()); return value != null; }
        public DateTime GetDateTime() { DateTime v; if (!TryGetDateTime(out v)) throw Format("DateTime"); return v; }
        public DateTimeOffset GetDateTimeOffset() { DateTimeOffset v; if (!TryGetDateTimeOffset(out v)) throw Format("DateTimeOffset"); return v; }
        public Guid GetGuid() { Guid v; if (!TryGetGuid(out v)) throw Format("Guid"); return v; }
        public byte[] GetBytesFromBase64() { byte[] v; if (!TryGetBytesFromBase64(out v)) throw Odd("Cannot decode JSON text that is not encoded as valid Base64 to bytes."); return v; }
        // the value that stands here, as a text of its own; the reader goes to its last token
        internal string Value() { if (i < 0 || K == 5) Read(); int a = t[4 * i + 1]; Skip(); return Alchemy.Kernel.JsonText(text, a, t[4 * i + 2], false); }
    }
    public struct JsonWriterOptions
    {
        int depth, size; char indent; string line; bool sized;
        public JavaScriptEncoder Encoder { get; set; }
        public bool Indented { get; set; }
        public bool SkipValidation { get; set; }
        public int MaxDepth { get { return depth; } set { if (value < 0) throw new ArgumentOutOfRangeException("value", "Max depth must be positive."); depth = value; } }
        public char IndentCharacter { get { return indent == 0 ? ' ' : indent; } set { if (value != ' ' && value != '\t') throw new ArgumentOutOfRangeException("value", "Supported indentation characters are space and horizontal tab."); indent = value; } }
        public int IndentSize { get { return sized ? size : 2; } set { if (value < 0 || value > 127) throw new ArgumentOutOfRangeException("value", "Indentation size must be between 0 and 127."); size = value; sized = true; } }
        public string NewLine { get { return line ?? "\n"; } set { if (value == null) throw new ArgumentNullException("value"); if (value != "\n" && value != "\r\n") throw new ArgumentOutOfRangeException("value", "New line can be only \"\\n\" or \"\\r\\n\"."); line = value; } }
    }
    public sealed class Utf8JsonWriter : IDisposable
    {
        StringBuilder sb; readonly Stream to; JsonWriterOptions o; readonly int mode, under; readonly bool inside; long sent; int depth; readonly List<bool> lists = new List<bool>(); JsonTokenType last; bool some;      // some: something stands in this { or [
        public Utf8JsonWriter(Stream utf8Json, JsonWriterOptions options = default) { if (utf8Json == null) throw new ArgumentNullException("utf8Json"); to = utf8Json; sb = new StringBuilder(); o = options; mode = o.Encoder == null ? 0 : o.Encoder.mode; }
        internal Utf8JsonWriter(StringBuilder sb, JsonSerializerOptions s, int under) { this.sb = sb; this.under = under; inside = true; o = new JsonWriterOptions { Indented = s.WriteIndented, Encoder = s.Encoder, IndentCharacter = s.IndentCharacter, IndentSize = s.IndentSize, NewLine = s.NewLine }; mode = s.Mode; }
        public JsonWriterOptions Options { get { return o; } }
        public int CurrentDepth { get { return under + depth; } }
        public long BytesPending { get { return sb == null ? 0 : Encoding.UTF8.GetByteCount(sb.ToString()); } }
        public long BytesCommitted { get { return sent; } }
        StringBuilder B { get { if (sb == null) throw new NullReferenceException(); return sb; } }
        public void Flush() { if (inside) return; if (sb == null) throw new ObjectDisposedException("Utf8JsonWriter"); if (sb.Length == 0) return; var b = Encoding.UTF8.GetBytes(sb.ToString()); to.Write(b, 0, b.Length); sent += b.Length; sb.Clear(); }
        public void Dispose() { if (sb == null || inside) return; Flush(); sb = null; sent = 0; }
        public void Reset() { if (inside) return; sb = new StringBuilder(); sent = 0; depth = 0; lists.Clear(); last = JsonTokenType.None; some = false; }
        bool InObject { get { return depth > 0 && !lists[depth - 1]; } }
        static Exception No(string m) { return new InvalidOperationException(m); }
        void Line() { sb.Append(o.NewLine).Append(o.IndentCharacter, (under + depth) * o.IndentSize); }
        void Before(bool open)                                 // a value comes, or a { or [
        {
            var b = B; bool named = last == JsonTokenType.PropertyName;
            if (!o.SkipValidation)
            {
                if (InObject && !named) throw No(open ? "Cannot write the start of an object or array without a property name. Current token type is '" + last + "'." : "Cannot write a JSON value within an object without a property name. Current token type is '" + last + "'.");
                if (depth == 0 && last != JsonTokenType.None) throw No((open ? "Cannot write the start of an object or array after a single JSON value or outside of an existing closed object/array." : "Cannot write a JSON value after a single JSON value or outside of an existing closed object/array.") + " Current token type is '" + last + "'.");
            }
            if (named) return;
            if (some) b.Append(','); if (o.Indented && depth > 0) Line(); some = true;
        }
        void Value(JsonTokenType k, string s) { Before(false); sb.Append(s); last = k; some = true; }
        void Start(bool list)
        {
            int most = o.MaxDepth == 0 ? 1000 : o.MaxDepth; if (under + depth >= most) throw No("CurrentDepth (" + (under + depth) + ") is equal to or larger than the maximum allowed depth of " + most + ". Cannot write the next JSON object or array.");
            Before(true); sb.Append(list ? '[' : '{'); if (depth < lists.Count) lists[depth] = list; else lists.Add(list); depth++; some = false; last = list ? JsonTokenType.StartArray : JsonTokenType.StartObject;
        }
        void End(bool list)
        {
            var b = B; char c = list ? ']' : '}';
            if (!o.SkipValidation) { if (depth == 0 || lists[depth - 1] != list) throw No("'" + c + "' is invalid without a matching open."); if (last == JsonTokenType.PropertyName) throw No("'" + c + "' is invalid following a property name."); }
            if (depth > 0) depth--; if (o.Indented && some) Line(); b.Append(c); some = true; last = list ? JsonTokenType.EndArray : JsonTokenType.EndObject;
        }
        string Quoted(string s) { return Alchemy.Kernel.JsonQuote(s, mode); }
        public void WriteStartObject() { Start(false); }
        public void WriteStartArray() { Start(true); }
        public void WriteEndObject() { End(false); }
        public void WriteEndArray() { End(true); }
        public void WritePropertyName(string propertyName)
        {
            if (propertyName == null) throw new ArgumentNullException("propertyName"); var b = B;
            if (!o.SkipValidation) { if (!InObject) throw No("Cannot write a JSON property within an array or as the first JSON token. Current token type is '" + last + "'."); if (last == JsonTokenType.PropertyName) throw No("Cannot write a JSON property name following another property name. A JSON value is missing."); }
            if (some) b.Append(','); if (o.Indented) Line(); b.Append(Quoted(propertyName)).Append(o.Indented ? ": " : ":"); some = true; last = JsonTokenType.PropertyName;
        }
        public void WriteStartObject(string propertyName) { WritePropertyName(propertyName); Start(false); }
        public void WriteStartArray(string propertyName) { WritePropertyName(propertyName); Start(true); }
        public void WriteNullValue() { Value(JsonTokenType.Null, "null"); }
        public void WriteBooleanValue(bool value) { Value(value ? JsonTokenType.True : JsonTokenType.False, value ? "true" : "false"); }
        public void WriteStringValue(string value) { if (value == null) WriteNullValue(); else Value(JsonTokenType.String, Quoted(value)); }
        public void WriteStringValue(ReadOnlySpan<char> value) { Value(JsonTokenType.String, Quoted(value.ToString())); }
        static readonly CultureInfo I = CultureInfo.InvariantCulture;
        static string Show(DateTime v) { return "\"" + v.ToString("yyyy-MM-ddTHH:mm:ss.FFFFFFFK", I) + "\""; }
        static string Show(DateTimeOffset v) { return "\"" + v.ToString("yyyy-MM-ddTHH:mm:ss.FFFFFFFzzz", I) + "\""; }
        public void WriteStringValue(DateTime value) { Value(JsonTokenType.String, Show(value)); }
        public void WriteStringValue(DateTimeOffset value) { Value(JsonTokenType.String, Show(value)); }
        public void WriteStringValue(Guid value) { Value(JsonTokenType.String, "\"" + value + "\""); }
        public void WriteBase64StringValue(ReadOnlySpan<byte> bytes) { Value(JsonTokenType.String, "\"" + Convert.ToBase64String(bytes.ToArray()) + "\""); }
        void Number(string s) { Value(JsonTokenType.Number, s); }
        internal static Exception NotANumber() { return new ArgumentException(".NET number values such as positive and negative infinity cannot be written as valid JSON. To make it work when using 'JsonSerializer', consider specifying 'JsonNumberHandling.AllowNamedFloatingPointLiterals' (see https://" + (Environment.Version.Major >= 9 ? "learn" : "docs") + ".microsoft.com/dotnet/api/system.text.json.serialization.jsonnumberhandling)."); }
        public void WriteNumberValue(int value) { Number(value.ToString(I)); }
        public void WriteNumberValue(long value) { Number(value.ToString(I)); }
        public void WriteNumberValue(uint value) { Number(value.ToString(I)); }
        public void WriteNumberValue(ulong value) { Number(value.ToString(I)); }
        public void WriteNumberValue(decimal value) { Number(value.ToString(I)); }
        public void WriteNumberValue(double value) { if (double.IsNaN(value) || double.IsInfinity(value)) throw NotANumber(); Number(value.ToString(I)); }
        public void WriteNumberValue(float value) { if (float.IsNaN(value) || float.IsInfinity(value)) throw NotANumber(); Number(value.ToString(I)); }
        public void WriteNumber(string propertyName, int value) { WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteNumber(string propertyName, long value) { WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteNumber(string propertyName, uint value) { WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteNumber(string propertyName, ulong value) { WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteNumber(string propertyName, decimal value) { WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteNumber(string propertyName, double value) { if (double.IsNaN(value) || double.IsInfinity(value)) throw NotANumber(); WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteNumber(string propertyName, float value) { if (float.IsNaN(value) || float.IsInfinity(value)) throw NotANumber(); WritePropertyName(propertyName); WriteNumberValue(value); }
        public void WriteString(string propertyName, string value) { WritePropertyName(propertyName); WriteStringValue(value); }
        public void WriteString(string propertyName, DateTime value) { WritePropertyName(propertyName); WriteStringValue(value); }
        public void WriteString(string propertyName, DateTimeOffset value) { WritePropertyName(propertyName); WriteStringValue(value); }
        public void WriteString(string propertyName, Guid value) { WritePropertyName(propertyName); WriteStringValue(value); }
        public void WriteBase64String(string propertyName, ReadOnlySpan<byte> bytes) { WritePropertyName(propertyName); WriteBase64StringValue(bytes); }
        public void WriteBoolean(string propertyName, bool value) { WritePropertyName(propertyName); WriteBooleanValue(value); }
        public void WriteNull(string propertyName) { WritePropertyName(propertyName); WriteNullValue(); }
        public void WriteRawValue(string json, bool skipInputValidation = false)
        {
            if (json == null) throw new ArgumentNullException("json"); if (json.Length == 0) throw new ArgumentException("The JSON value of length 0 is too large or empty and not supported."); int k = 7;
            if (!skipInputValidation) { var d = JsonDocument.Parse(json); k = d.t[0]; }
            Value(k == 1 ? JsonTokenType.EndObject : k == 3 ? JsonTokenType.EndArray : k == 6 ? JsonTokenType.String : k == 8 ? JsonTokenType.True : k == 9 ? JsonTokenType.False : k == 10 ? JsonTokenType.Null : JsonTokenType.Number, json);
        }
        public void WriteCommentValue(string value) { if (value == null) throw new ArgumentNullException("value"); if (value.IndexOf("*/") >= 0) throw new ArgumentException("Cannot write a comment value which contains the end of comment delimiter."); if (o.Indented) Alchemy.Kernel.Refuse("a comment in an indented JSON text", "Without Indented it is served."); B.Append("/*").Append(value).Append("*/"); }
        // a value that JsonForm writes
        internal void Form(Alchemy.JsonForm f, object v, Type type, JsonSerializerOptions s)
        {
            Before(false); var w = new Alchemy.JsonWrite(s, sb, under + depth, o, mode); int at = sb.Length;
            w.Go(f, v); char c = sb[at]; last = c == '{' ? JsonTokenType.EndObject : c == '[' ? JsonTokenType.EndArray : c == '"' ? JsonTokenType.String : c == 't' ? JsonTokenType.True : c == 'f' ? JsonTokenType.False : c == 'n' ? JsonTokenType.Null : JsonTokenType.Number; some = true;
        }
        internal void Element(JsonElement e) { Before(false); new Alchemy.JsonWrite(JsonSerializerOptions.Default, sb, under + depth, o, mode).Element(e); var k = e.ValueKind; last = k == JsonValueKind.Object ? JsonTokenType.EndObject : k == JsonValueKind.Array ? JsonTokenType.EndArray : k == JsonValueKind.String ? JsonTokenType.String : k == JsonValueKind.Number ? JsonTokenType.Number : k == JsonValueKind.True ? JsonTokenType.True : k == JsonValueKind.False ? JsonTokenType.False : JsonTokenType.Null; some = true; }
        internal bool Done { get { return depth == 0; } }
    }
}
namespace System.Text.Json.Serialization
{
    public abstract class JsonConverter<T> : JsonConverter
    {
        protected internal JsonConverter() { }
        public override Type Type { get { return typeof(T); } }
        public virtual bool HandleNull { get { return false; } }
        internal override bool Nulls { get { return HandleNull; } }
        public override bool CanConvert(Type typeToConvert) { return typeToConvert == typeof(T); }
        public abstract T Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options);
        public abstract void Write(Utf8JsonWriter writer, T value, JsonSerializerOptions options);
        public virtual T ReadAsPropertyName(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options) { var f = Alchemy.JsonForm.For(typeof(T), JsonSerializerOptions.Default); var r = reader.Take(options); return (T)f.FromKey(r, reader.GetString()); }
        public virtual void WriteAsPropertyName(Utf8JsonWriter writer, T value, JsonSerializerOptions options) { writer.WritePropertyName(Alchemy.JsonForm.For(typeof(T), JsonSerializerOptions.Default).Key(value)); }
        internal override Alchemy.JsonForm Form() { return new Alchemy.JsonOwn<T>(this); }
    }
}
namespace System.Text.Json.Nodes
{
    public struct JsonNodeOptions { public bool PropertyNameCaseInsensitive { get; set; } }
    public abstract class JsonNode
    {
        internal JsonNode up; internal JsonNodeOptions? how;
        internal JsonNode() { }
        protected static int As { get { return Environment.Version.Major; } }
        public JsonNodeOptions? Options { get { return how == null && up != null ? up.Options : how; } }
        public JsonNode Parent { get { return up; } }
        public JsonNode Root { get { var n = this; while (n.up != null) n = n.up; return n; } }
        Exception Must(string kind) { return new InvalidOperationException("The node must be of type '" + kind + "'."); }
        public JsonObject AsObject() { var o = this as JsonObject; if (o == null) throw Must("JsonObject"); return o; }
        public JsonArray AsArray() { var o = this as JsonArray; if (o == null) throw Must("JsonArray"); return o; }
        public JsonValue AsValue() { var o = this as JsonValue; if (o == null) throw Must("JsonValue"); return o; }
        public JsonNode this[string propertyName] { get { return AsObject().Item(propertyName); } set { AsObject().Put(propertyName, value); } }
        public JsonNode this[int index] { get { var o = this as JsonObject; if (o != null && As >= 9) return o.At(index); return AsArray().Item(index); } set { var o = this as JsonObject; if (o != null && As >= 9) Alchemy.Kernel.Refuse("setting a property of a JsonObject by its number", "Use its name."); AsArray().Put(index, value); } }
        public virtual T GetValue<T>() { throw new InvalidOperationException("The node must be of type 'JsonValue'."); }
        public JsonValueKind GetValueKind() { return Kind(); }
        internal abstract JsonValueKind Kind();
        internal abstract void Put(Utf8JsonWriter w, JsonSerializerOptions o);
        internal abstract JsonNode Copy();
        public abstract void WriteTo(Utf8JsonWriter writer, JsonSerializerOptions options = null);
        public JsonNode DeepClone() { return Copy(); }
        internal void Join(JsonNode parent)
        {
            if (up != null) throw new InvalidOperationException("The node already has a parent.");
            for (var p = parent; p != null; p = p.up) if (ReferenceEquals(p, this)) throw new InvalidOperationException("A node cycle was detected.");
            up = parent;
        }
        internal abstract string Step(JsonNode child);
        public string GetPath() { string s = ""; var n = this; while (n.up != null) { s = n.up.Step(n) + s; n = n.up; } return "$" + s; }
        public string GetPropertyName() { var o = up as JsonObject; if (o == null) throw new InvalidOperationException("The node must have a parent node of type 'JsonObject'."); return o.NameOf(this); }
        public int GetElementIndex() { var o = up as JsonArray; if (o == null) throw new InvalidOperationException("The node must have a parent node of type 'JsonArray'."); return o.IndexOf(this); }
        public void ReplaceWith<T>(T value)
        {
            var o = up as JsonObject; if (o != null) { o.Put(o.NameOf(this), JsonValue.From(value)); return; }
            var a = up as JsonArray; if (a != null) a.Put(a.IndexOf(this), JsonValue.From(value));
        }
        internal string Text(JsonSerializerOptions o) { var sb = new StringBuilder(); var w = new Utf8JsonWriter(sb, o, 0); Put(w, o); return sb.ToString(); }
        public string ToJsonString(JsonSerializerOptions options = null) { return Text(options ?? JsonSerializerOptions.Default); }
        static readonly JsonSerializerOptions wide = new JsonSerializerOptions { WriteIndented = true };
        public override string ToString() { return Text(wide); }
        public static JsonNode Parse(string json, JsonNodeOptions? nodeOptions = null, JsonDocumentOptions documentOptions = default) { if (json == null) throw new ArgumentNullException("json"); return From(JsonDocument.Parse(json, documentOptions).RootElement, nodeOptions); }
        public static JsonNode Parse(Stream utf8Json, JsonNodeOptions? nodeOptions = null, JsonDocumentOptions documentOptions = default) { return From(JsonDocument.Parse(utf8Json, documentOptions).RootElement, nodeOptions); }
        public static JsonNode Parse(ref Utf8JsonReader reader, JsonNodeOptions? nodeOptions = null) { return From(JsonElement.ParseValue(ref reader), nodeOptions); }
        internal static JsonNode From(JsonElement e, JsonNodeOptions? how)
        {
            switch (e.ValueKind) { case JsonValueKind.Null: return null; case JsonValueKind.Object: return new JsonObject(e, how); case JsonValueKind.Array: return new JsonArray(e, how); default: return JsonValue.Of(e, how); }
        }
        static string Same(string n)                           // a number without what does not count
        {
            string s = n.ToUpperInvariant(), sign = ""; int e = 0, k = s.IndexOf('E'); if (k >= 0) { e = int.Parse(s.Substring(k + 1), NumberStyles.AllowLeadingSign); s = s.Substring(0, k); }
            if (s[0] == '-') { sign = "-"; s = s.Substring(1); } k = s.IndexOf('.'); if (k >= 0) { e -= s.Length - k - 1; s = s.Remove(k, 1); }
            string t = s.TrimEnd('0'); e += s.Length - t.Length; t = t.TrimStart('0'); return t == "" ? "0" : sign + t + "E" + e;
        }
        public static bool DeepEquals(JsonNode node1, JsonNode node2)
        {
            if (node1 == null || node2 == null) return node1 == null && node2 == null;
            var a = node1 as JsonObject; if (a != null) { var b = node2 as JsonObject; if (b == null || a.Count != b.Count) return false; foreach (var p in a) { JsonNode v; if (!b.TryGetPropertyValue(p.Key, out v) || !DeepEquals(p.Value, v)) return false; } return true; }
            var c = node1 as JsonArray; if (c != null) { var d = node2 as JsonArray; if (d == null || c.Count != d.Count) return false; for (int k = 0; k < c.Count; k++) if (!DeepEquals(c[k], d[k])) return false; return true; }
            if (!(node2 is JsonValue)) return false; var x = node1.Kind(); if (x != node2.Kind()) return false;
            string s = node1.ToJsonString(), t = node2.ToJsonString(); if (s == t) return true; if (x == JsonValueKind.Object || x == JsonValueKind.Array) return DeepEquals(Parse(s), Parse(t)); return x == JsonValueKind.Number && As >= 9 && Same(s) == Same(t);
        }
        // the conversions of C#
        public static implicit operator JsonNode(bool value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(bool? value) { return JsonValue.Create(value); }
        public static explicit operator bool(JsonNode value) { return value.GetValue<bool>(); }
        public static explicit operator bool?(JsonNode value) { return value == null ? (bool?)null : value.GetValue<bool>(); }
        public static implicit operator JsonNode(byte value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(byte? value) { return JsonValue.Create(value); }
        public static explicit operator byte(JsonNode value) { return value.GetValue<byte>(); }
        public static explicit operator byte?(JsonNode value) { return value == null ? (byte?)null : value.GetValue<byte>(); }
        public static implicit operator JsonNode(char value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(char? value) { return JsonValue.Create(value); }
        public static explicit operator char(JsonNode value) { return value.GetValue<char>(); }
        public static explicit operator char?(JsonNode value) { return value == null ? (char?)null : value.GetValue<char>(); }
        public static implicit operator JsonNode(DateTime value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(DateTime? value) { return JsonValue.Create(value); }
        public static explicit operator DateTime(JsonNode value) { return value.GetValue<DateTime>(); }
        public static explicit operator DateTime?(JsonNode value) { return value == null ? (DateTime?)null : value.GetValue<DateTime>(); }
        public static implicit operator JsonNode(DateTimeOffset value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(DateTimeOffset? value) { return JsonValue.Create(value); }
        public static explicit operator DateTimeOffset(JsonNode value) { return value.GetValue<DateTimeOffset>(); }
        public static explicit operator DateTimeOffset?(JsonNode value) { return value == null ? (DateTimeOffset?)null : value.GetValue<DateTimeOffset>(); }
        public static implicit operator JsonNode(decimal value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(decimal? value) { return JsonValue.Create(value); }
        public static explicit operator decimal(JsonNode value) { return value.GetValue<decimal>(); }
        public static explicit operator decimal?(JsonNode value) { return value == null ? (decimal?)null : value.GetValue<decimal>(); }
        public static implicit operator JsonNode(double value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(double? value) { return JsonValue.Create(value); }
        public static explicit operator double(JsonNode value) { return value.GetValue<double>(); }
        public static explicit operator double?(JsonNode value) { return value == null ? (double?)null : value.GetValue<double>(); }
        public static implicit operator JsonNode(Guid value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(Guid? value) { return JsonValue.Create(value); }
        public static explicit operator Guid(JsonNode value) { return value.GetValue<Guid>(); }
        public static explicit operator Guid?(JsonNode value) { return value == null ? (Guid?)null : value.GetValue<Guid>(); }
        public static implicit operator JsonNode(short value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(short? value) { return JsonValue.Create(value); }
        public static explicit operator short(JsonNode value) { return value.GetValue<short>(); }
        public static explicit operator short?(JsonNode value) { return value == null ? (short?)null : value.GetValue<short>(); }
        public static implicit operator JsonNode(int value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(int? value) { return JsonValue.Create(value); }
        public static explicit operator int(JsonNode value) { return value.GetValue<int>(); }
        public static explicit operator int?(JsonNode value) { return value == null ? (int?)null : value.GetValue<int>(); }
        public static implicit operator JsonNode(long value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(long? value) { return JsonValue.Create(value); }
        public static explicit operator long(JsonNode value) { return value.GetValue<long>(); }
        public static explicit operator long?(JsonNode value) { return value == null ? (long?)null : value.GetValue<long>(); }
        public static implicit operator JsonNode(sbyte value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(sbyte? value) { return JsonValue.Create(value); }
        public static explicit operator sbyte(JsonNode value) { return value.GetValue<sbyte>(); }
        public static explicit operator sbyte?(JsonNode value) { return value == null ? (sbyte?)null : value.GetValue<sbyte>(); }
        public static implicit operator JsonNode(float value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(float? value) { return JsonValue.Create(value); }
        public static explicit operator float(JsonNode value) { return value.GetValue<float>(); }
        public static explicit operator float?(JsonNode value) { return value == null ? (float?)null : value.GetValue<float>(); }
        public static implicit operator JsonNode(ushort value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(ushort? value) { return JsonValue.Create(value); }
        public static explicit operator ushort(JsonNode value) { return value.GetValue<ushort>(); }
        public static explicit operator ushort?(JsonNode value) { return value == null ? (ushort?)null : value.GetValue<ushort>(); }
        public static implicit operator JsonNode(uint value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(uint? value) { return JsonValue.Create(value); }
        public static explicit operator uint(JsonNode value) { return value.GetValue<uint>(); }
        public static explicit operator uint?(JsonNode value) { return value == null ? (uint?)null : value.GetValue<uint>(); }
        public static implicit operator JsonNode(ulong value) { return JsonValue.Create(value); }
        public static implicit operator JsonNode(ulong? value) { return JsonValue.Create(value); }
        public static explicit operator ulong(JsonNode value) { return value.GetValue<ulong>(); }
        public static explicit operator ulong?(JsonNode value) { return value == null ? (ulong?)null : value.GetValue<ulong>(); }
        public static implicit operator JsonNode(string value) { return JsonValue.Create(value); }
        public static explicit operator string(JsonNode value) { return value == null ? null : value.GetValue<string>(); }
    }
    public sealed class JsonObject : JsonNode, IDictionary<string, JsonNode>
    {
        List<string> names; List<JsonNode> values; JsonElement? raw;
        public JsonObject(JsonNodeOptions? options = null) { how = options; names = new List<string>(); values = new List<JsonNode>(); }
        internal JsonObject(JsonElement e, JsonNodeOptions? options) { raw = e; how = options; }
        public static JsonObject Create(JsonElement element, JsonNodeOptions? options = null) { if (element.ValueKind == JsonValueKind.Null) return null; if (element.ValueKind != JsonValueKind.Object) throw new InvalidOperationException("The element must be of type 'Object'."); return new JsonObject(element, options); }
        void Need() { if (names != null) return; var e = raw.Value; names = new List<string>(); values = new List<JsonNode>(); try { foreach (var p in e.EnumerateObject()) Add(p.Name, From(p.Value, how)); } catch (ArgumentException) { names = null; values = null; throw; } raw = null; }
        int Find(string n) { Need(); var h = Options; var c = h != null && h.Value.PropertyNameCaseInsensitive ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal; for (int k = 0; k < names.Count; k++) if (string.Equals(names[k], n, c)) return k; return -1; }
        internal JsonNode At(int k) { Need(); return values[k]; }
        internal string NameOf(JsonNode n) { Need(); for (int k = 0; k < values.Count; k++) if (ReferenceEquals(values[k], n)) return names[k]; return null; }
        internal override string Step(JsonNode child) { var s = new StringBuilder(); Alchemy.JsonForm.Step(s, NameOf(child)); return s.ToString(); }
        internal JsonNode Item(string n) { if (n == null) throw new ArgumentNullException("propertyName"); int k = Find(n); return k < 0 ? null : values[k]; }
        internal void Put(string n, JsonNode v)
        {
            if (n == null) throw new ArgumentNullException("propertyName"); int k = Find(n);
            if (k >= 0) { if (ReferenceEquals(values[k], v)) return; if (values[k] != null) values[k].up = null; values[k] = v; } else { names.Add(n); values.Add(v); }
            if (v != null) v.Join(this);
        }
        public int Count { get { Need(); return names.Count; } }
        public void Add(string propertyName, JsonNode value) { if (propertyName == null) throw new ArgumentNullException("propertyName"); if (Find(propertyName) >= 0) throw new ArgumentException("An item with the same key has already been added. Key: " + propertyName, As >= 9 ? "key" : "propertyName"); names.Add(propertyName); values.Add(value); if (value != null) value.Join(this); }
        public void Add(KeyValuePair<string, JsonNode> property) { Add(property.Key, property.Value); }
        public bool Remove(string propertyName) { if (propertyName == null) throw new ArgumentNullException("propertyName"); int k = Find(propertyName); if (k < 0) return false; if (values[k] != null) values[k].up = null; names.RemoveAt(k); values.RemoveAt(k); return true; }
        public bool ContainsKey(string propertyName) { if (propertyName == null) throw new ArgumentNullException("propertyName"); return Find(propertyName) >= 0; }
        public bool TryGetPropertyValue(string propertyName, out JsonNode jsonNode) { if (propertyName == null) throw new ArgumentNullException("propertyName"); int k = Find(propertyName); jsonNode = k < 0 ? null : values[k]; return k >= 0; }
        bool IDictionary<string, JsonNode>.TryGetValue(string key, out JsonNode value) { return TryGetPropertyValue(key, out value); }
        ICollection<string> IDictionary<string, JsonNode>.Keys { get { Need(); return new List<string>(names); } }
        ICollection<JsonNode> IDictionary<string, JsonNode>.Values { get { Need(); return new List<JsonNode>(values); } }
        bool ICollection<KeyValuePair<string, JsonNode>>.IsReadOnly { get { return false; } }
        bool ICollection<KeyValuePair<string, JsonNode>>.Contains(KeyValuePair<string, JsonNode> p) { int k = Find(p.Key); return k >= 0 && ReferenceEquals(values[k], p.Value); }
        bool ICollection<KeyValuePair<string, JsonNode>>.Remove(KeyValuePair<string, JsonNode> p) { return Remove(p.Key); }
        void ICollection<KeyValuePair<string, JsonNode>>.CopyTo(KeyValuePair<string, JsonNode>[] a, int at) { Need(); for (int k = 0; k < names.Count; k++) a[at + k] = new KeyValuePair<string, JsonNode>(names[k], values[k]); }
        public void Clear() { Need(); foreach (var v in values) if (v != null) v.up = null; names.Clear(); values.Clear(); }
        public IEnumerator<KeyValuePair<string, JsonNode>> GetEnumerator() { Need(); int n = names.Count; for (int k = 0; k < names.Count; k++) { yield return new KeyValuePair<string, JsonNode>(names[k], values[k]); if (names.Count != n) throw new InvalidOperationException("Collection was modified; enumeration operation may not execute."); } }
        IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        internal override JsonValueKind Kind() { return JsonValueKind.Object; }
        internal override JsonNode Copy() { if (raw != null) return new JsonObject(raw.Value, how); var o = new JsonObject(how); for (int k = 0; k < names.Count; k++) o.Add(names[k], values[k] == null ? null : values[k].DeepClone()); return o; }
        internal override void Put(Utf8JsonWriter w, JsonSerializerOptions o) { if (raw != null) { w.Element(raw.Value); return; } w.WriteStartObject(); for (int k = 0; k < names.Count; k++) { w.WritePropertyName(names[k]); if (values[k] == null) w.WriteNullValue(); else values[k].Put(w, o); } w.WriteEndObject(); }
        public override void WriteTo(Utf8JsonWriter writer, JsonSerializerOptions options = null) { if (writer == null) throw new ArgumentNullException("writer"); Put(writer, options ?? JsonSerializerOptions.Default); }
    }
    public sealed class JsonArray : JsonNode, IList<JsonNode>
    {
        List<JsonNode> l; JsonElement? raw;
        public JsonArray(JsonNodeOptions? options = null) { how = options; l = new List<JsonNode>(); }
        public JsonArray(params JsonNode[] items) { l = new List<JsonNode>(); foreach (var x in items) Add(x); }
        public JsonArray(JsonNodeOptions options, params JsonNode[] items) { how = options; l = new List<JsonNode>(); foreach (var x in items) Add(x); }
        internal JsonArray(JsonElement e, JsonNodeOptions? options) { raw = e; how = options; }
        public static JsonArray Create(JsonElement element, JsonNodeOptions? options = null) { if (element.ValueKind == JsonValueKind.Null) return null; if (element.ValueKind != JsonValueKind.Array) throw new InvalidOperationException("The element must be of type 'Array'."); return new JsonArray(element, options); }
        void Need() { if (l != null) return; var e = raw.Value; raw = null; l = new List<JsonNode>(); foreach (var x in e.EnumerateArray()) Add(From(x, how)); }
        internal override string Step(JsonNode child) { return "[" + IndexOf(child) + "]"; }
        internal JsonNode Item(int k) { Need(); return l[k]; }
        internal void Put(int k, JsonNode v) { Need(); var old = l[k]; if (v != null) v.Join(this); if (old != null) old.up = null; l[k] = v; }
        public int Count { get { Need(); return l.Count; } }
        bool ICollection<JsonNode>.IsReadOnly { get { return false; } }
        public void Add(JsonNode item) { Need(); if (item != null) item.Join(this); l.Add(item); }
        public void Add<T>(T value) { Add(JsonValue.From(value)); }
        public void Insert(int index, JsonNode item) { Need(); if (index < 0 || index > l.Count) throw new ArgumentOutOfRangeException("index", "Index must be within the bounds of the List."); if (item != null) item.Join(this); l.Insert(index, item); }
        public void RemoveAt(int index) { Need(); var old = l[index]; l.RemoveAt(index); if (old != null) old.up = null; }
        public bool Remove(JsonNode item) { int k = IndexOf(item); if (k < 0) return false; RemoveAt(k); return true; }
        public int IndexOf(JsonNode item) { Need(); for (int k = 0; k < l.Count; k++) if (ReferenceEquals(l[k], item)) return k; return -1; }
        public bool Contains(JsonNode item) { return IndexOf(item) >= 0; }
        public void Clear() { Need(); foreach (var v in l) if (v != null) v.up = null; l.Clear(); }
        void ICollection<JsonNode>.CopyTo(JsonNode[] array, int index) { Need(); l.CopyTo(array, index); }
        public IEnumerable<T> GetValues<T>() { foreach (var x in this) yield return x == null ? (T)(object)null : x.GetValue<T>(); }
        public IEnumerator<JsonNode> GetEnumerator() { Need(); return ((IEnumerable<JsonNode>)l).GetEnumerator(); }
        IEnumerator IEnumerable.GetEnumerator() { return GetEnumerator(); }
        internal override JsonValueKind Kind() { return JsonValueKind.Array; }
        internal override JsonNode Copy() { if (raw != null) return new JsonArray(raw.Value, how); var o = new JsonArray(how); foreach (var x in l) o.Add(x == null ? null : x.DeepClone()); return o; }
        internal override void Put(Utf8JsonWriter w, JsonSerializerOptions o) { if (raw != null) { w.Element(raw.Value); return; } w.WriteStartArray(); foreach (var x in l) if (x == null) w.WriteNullValue(); else x.Put(w, o); w.WriteEndArray(); }
        public override void WriteTo(Utf8JsonWriter writer, JsonSerializerOptions options = null) { if (writer == null) throw new ArgumentNullException("writer"); Put(writer, options ?? JsonSerializerOptions.Default); }
    }
    public abstract class JsonValue : JsonNode
    {
        internal JsonValue() { }
        public abstract bool TryGetValue<T>(out T value);
        internal override string Step(JsonNode child) { return ""; }
        public override void WriteTo(Utf8JsonWriter writer, JsonSerializerOptions options = null) { if (writer == null) throw new ArgumentNullException("writer"); Put(writer, options ?? JsonSerializerOptions.Default); }
        internal static JsonValue Of(JsonElement e, JsonNodeOptions? how) { if (As >= 9) return new JsonValueOfElement(e, how); return new JsonValuePrimitive<JsonElement>(e, how); }
        internal static JsonNode From<T>(T value) { if (value == null) return null; object v = value; var n = v as JsonNode; if (n != null) return n; if (v is JsonElement) return JsonNode.From((JsonElement)v, null); return Create<T>(value); }
        public static JsonValue Create<T>(T value, JsonNodeOptions? options = null)
        {
            if (value == null) return null; object v = value;
            if (v is JsonElement) { var e = (JsonElement)v; if (e.ValueKind == JsonValueKind.Null) return null; if (e.ValueKind == JsonValueKind.Object || e.ValueKind == JsonValueKind.Array) throw new InvalidOperationException("The element cannot be an object or array."); return Of(e, options); }
            if (v is JsonNode) throw new ArgumentException("A JsonNode cannot be used as a value.");
            if (v is string || v is int || v is bool || v is double || v is long || v is decimal || v is float || v is byte || v is short || v is sbyte || v is ushort || v is uint || v is ulong || v is char || v is DateTime || v is DateTimeOffset || v is Guid || v is TimeSpan || v is DateOnly || v is TimeOnly) return new JsonValuePrimitive<T>(value, options);
            return new JsonValueCustomized<T>(value, options);
        }
        public static JsonValue Create(bool value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<bool>(value, options); }
        public static JsonValue Create(bool? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<bool>(value.Value, options); }
        public static JsonValue Create(byte value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<byte>(value, options); }
        public static JsonValue Create(byte? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<byte>(value.Value, options); }
        public static JsonValue Create(char value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<char>(value, options); }
        public static JsonValue Create(char? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<char>(value.Value, options); }
        public static JsonValue Create(DateTime value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<DateTime>(value, options); }
        public static JsonValue Create(DateTime? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<DateTime>(value.Value, options); }
        public static JsonValue Create(DateTimeOffset value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<DateTimeOffset>(value, options); }
        public static JsonValue Create(DateTimeOffset? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<DateTimeOffset>(value.Value, options); }
        public static JsonValue Create(decimal value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<decimal>(value, options); }
        public static JsonValue Create(decimal? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<decimal>(value.Value, options); }
        public static JsonValue Create(double value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<double>(value, options); }
        public static JsonValue Create(double? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<double>(value.Value, options); }
        public static JsonValue Create(Guid value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<Guid>(value, options); }
        public static JsonValue Create(Guid? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<Guid>(value.Value, options); }
        public static JsonValue Create(short value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<short>(value, options); }
        public static JsonValue Create(short? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<short>(value.Value, options); }
        public static JsonValue Create(int value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<int>(value, options); }
        public static JsonValue Create(int? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<int>(value.Value, options); }
        public static JsonValue Create(long value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<long>(value, options); }
        public static JsonValue Create(long? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<long>(value.Value, options); }
        public static JsonValue Create(sbyte value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<sbyte>(value, options); }
        public static JsonValue Create(sbyte? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<sbyte>(value.Value, options); }
        public static JsonValue Create(float value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<float>(value, options); }
        public static JsonValue Create(float? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<float>(value.Value, options); }
        public static JsonValue Create(ushort value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<ushort>(value, options); }
        public static JsonValue Create(ushort? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<ushort>(value.Value, options); }
        public static JsonValue Create(uint value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<uint>(value, options); }
        public static JsonValue Create(uint? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<uint>(value.Value, options); }
        public static JsonValue Create(ulong value, JsonNodeOptions? options = null) { return new JsonValuePrimitive<ulong>(value, options); }
        public static JsonValue Create(ulong? value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<ulong>(value.Value, options); }
        public static JsonValue Create(string value, JsonNodeOptions? options = null) { return value == null ? null : new JsonValuePrimitive<string>(value, options); }
        public static JsonValue Create(JsonElement value, JsonNodeOptions? options = null) { return Create<JsonElement>(value, options); }
        public static JsonValue Create(JsonElement? value, JsonNodeOptions? options = null) { return value == null ? null : Create<JsonElement>(value.Value, options); }
        // ---- a value read from a text ----
        internal static bool Get<T>(JsonElement e, out T value, out bool known)
        {
            known = true; object r = null; var t = typeof(T); bool number = e.ValueKind == JsonValueKind.Number, text = e.ValueKind == JsonValueKind.String;
            if (t == typeof(JsonElement) || t == typeof(object)) r = e;
            else if (t == typeof(int) || t == typeof(int?)) { known = number; int v; if (number && e.TryGetInt32(out v)) r = v; }
            else if (t == typeof(long) || t == typeof(long?)) { known = number; long v; if (number && e.TryGetInt64(out v)) r = v; }
            else if (t == typeof(double) || t == typeof(double?)) { known = number; double v; if (number && e.TryGetDouble(out v)) r = v; }
            else if (t == typeof(decimal) || t == typeof(decimal?)) { known = number; decimal v; if (number && e.TryGetDecimal(out v)) r = v; }
            else if (t == typeof(float) || t == typeof(float?)) { known = number; float v; if (number && e.TryGetSingle(out v)) r = v; }
            else if (t == typeof(short) || t == typeof(short?)) { known = number; short v; if (number && e.TryGetInt16(out v)) r = v; }
            else if (t == typeof(byte) || t == typeof(byte?)) { known = number; byte v; if (number && e.TryGetByte(out v)) r = v; }
            else if (t == typeof(sbyte) || t == typeof(sbyte?)) { known = number; sbyte v; if (number && e.TryGetSByte(out v)) r = v; }
            else if (t == typeof(ushort) || t == typeof(ushort?)) { known = number; ushort v; if (number && e.TryGetUInt16(out v)) r = v; }
            else if (t == typeof(uint) || t == typeof(uint?)) { known = number; uint v; if (number && e.TryGetUInt32(out v)) r = v; }
            else if (t == typeof(ulong) || t == typeof(ulong?)) { known = number; ulong v; if (number && e.TryGetUInt64(out v)) r = v; }
            else if (t == typeof(string)) { known = text; if (text) r = e.GetString(); }
            else if (t == typeof(bool) || t == typeof(bool?)) { known = e.ValueKind == JsonValueKind.True || e.ValueKind == JsonValueKind.False; if (known) r = e.GetBoolean(); }
            else if (t == typeof(char) || t == typeof(char?)) { string s = text ? e.GetString() : ""; known = s.Length == 1; if (known) r = s[0]; }
            else if (t == typeof(DateTime) || t == typeof(DateTime?)) { known = text; DateTime v; if (text && e.TryGetDateTime(out v)) r = v; }
            else if (t == typeof(DateTimeOffset) || t == typeof(DateTimeOffset?)) { known = text; DateTimeOffset v; if (text && e.TryGetDateTimeOffset(out v)) r = v; }
            else if (t == typeof(Guid) || t == typeof(Guid?)) { known = text; Guid v; if (text && e.TryGetGuid(out v)) r = v; }
            else known = false;
            if (r == null) { value = default(T); return false; } value = (T)r; return true;
        }
        internal static T Get<T>(JsonElement e) { T v; bool known; if (Get(e, out v, out known)) return v; if (known && As < 9) throw new FormatException("One of the identified items was in an invalid format."); throw new InvalidOperationException("An element of type '" + e.ValueKind + "' cannot be converted to a '" + typeof(T) + "'."); }
    }
    public sealed class JsonValueOfElement : JsonValue
    {
        readonly JsonElement e;
        internal JsonValueOfElement(JsonElement e, JsonNodeOptions? how) { this.e = e; this.how = how; }
        public override bool TryGetValue<T>(out T value) { bool k; return Get(e, out value, out k); }
        public override T GetValue<T>() { return Get<T>(e); }
        internal override JsonValueKind Kind() { return e.ValueKind; }
        internal override JsonNode Copy() { return new JsonValueOfElement(e, how); }
        internal override void Put(Utf8JsonWriter w, JsonSerializerOptions o) { w.Element(e); }
        public override string ToString() { return e.ValueKind == JsonValueKind.String ? e.GetString() : ToJsonString(); }
    }
    public abstract class JsonValueOf<V> : JsonValue
    {
        protected readonly V v;
        protected JsonValueOf(V v, JsonNodeOptions? how) { this.v = v; this.how = how; }
        public override bool TryGetValue<T>(out T value) { object x = v; if (x is JsonElement) { bool k; return Get((JsonElement)x, out value, out k); } if (x is T) { value = (T)x; return true; } value = default(T); return false; }
        public override T GetValue<T>() { object x = v; if (x is JsonElement) return Get<T>((JsonElement)x); if (x is T) return (T)x; throw new InvalidOperationException("A value of type '" + typeof(V) + "' cannot be converted to a '" + typeof(T) + "'."); }
        internal override void Put(Utf8JsonWriter w, JsonSerializerOptions o) { object x = v; if (x is JsonElement) { w.Element((JsonElement)x); return; } w.Form(Alchemy.JsonForm.For(typeof(V), o), x, typeof(V), o); }
        internal override JsonValueKind Kind() { object x = v; if (x is JsonElement) return ((JsonElement)x).ValueKind; char c = ToJsonString()[0]; return c == '"' ? JsonValueKind.String : c == '{' ? JsonValueKind.Object : c == '[' ? JsonValueKind.Array : c == 't' ? JsonValueKind.True : c == 'f' ? JsonValueKind.False : c == 'n' ? JsonValueKind.Null : JsonValueKind.Number; }
        public override string ToString() { object x = v; if (x is string) return (string)x; if (x is JsonElement && ((JsonElement)x).ValueKind == JsonValueKind.String) return ((JsonElement)x).GetString(); return base.ToString(); }
    }
    public sealed class JsonValuePrimitive<V> : JsonValueOf<V> { internal JsonValuePrimitive(V v, JsonNodeOptions? how) : base(v, how) { } internal override JsonNode Copy() { return new JsonValuePrimitive<V>(v, how); } }
    public sealed class JsonValueCustomized<V> : JsonValueOf<V> { internal JsonValueCustomized(V v, JsonNodeOptions? how) : base(v, how) { } internal override JsonNode Copy() { return JsonNode.Parse(ToJsonString()); } }
}
namespace Alchemy
{
    // the converter of the program for a type
    public sealed class JsonOwn<T> : JsonForm
    {
        readonly JsonConverter<T> c; public JsonOwn(JsonConverter<T> c) { this.c = c; }
        Exception Amiss(JsonTake r) { return r.Say("The converter '" + c.GetType() + "' read too much or not enough."); }
        public override object Read(JsonTake r)
        {
            int kind = r.Kind, at = r.i; if (kind == 10 && !c.HandleNull && default(T) == null) { r.i++; return null; }
            var rd = new Utf8JsonReader(r); object v;
            try { v = c.Read(ref rd, type, o); }
            catch (JsonReaderException) { r.Broken(); throw; }
            catch (JsonException e) { r.i = rd.i; if (e.path == null) { if (e.own == null) throw r.Bad(type, e.InnerException); r.Fill(e); } throw; }
            catch (NotSupportedException e) { r.i = rd.i; r.Say(e, type); throw; }
            catch (Exception e) { if (!Kernel.JsonMark(e, false)) throw; r.i = rd.i; throw r.Bad(type, e); }
            r.i = rd.i; int k = r.Kind;
            if (kind == 1 || kind == 3) { if (k != kind + 1 || r.t[4 * at + 3] != rd.i + 1) throw Amiss(r); } else if (rd.i != at) throw Amiss(r);
            r.i++; return v;
        }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null && !c.HandleNull) { w.sb.Append("null"); return; }
            var x = w.Writer(); T t = v == null ? default(T) : (T)v;
            try { c.Write(x, t, o); }
            catch (JsonException e) { if (e.path == null) { string p = w.Path(); if (e.own == null) throw new JsonException("The object or value could not be serialized. Path: " + p + ".", p, null, null, e.InnerException); e.path = p; } throw; }
            catch (NotSupportedException e) { if (e.Message.IndexOf(" Path: ") >= 0) throw; throw new NotSupportedException(e.Message + (e.Message.IndexOf(type.ToString()) >= 0 ? "" : " The unsupported member type is located on type '" + type + "'.") + " Path: " + w.Path() + ".", e); }
            if (!x.Done) throw new JsonException("The converter '" + c.GetType() + "' wrote too much or not enough. Path: " + w.Path() + ".", w.Path(), null, null);
        }
        public override string Key(object v) { var sb = new StringBuilder(); var w = new Utf8JsonWriter(sb, JsonSerializerOptions.Default, 0); w.WriteStartObject(); c.WriteAsPropertyName(w, (T)v, o); string s = sb.ToString(); return JsonElement.Plain(s, 1, s.Length - 1); }
        public override object FromKey(JsonTake r, string s) { var rd = new Utf8JsonReader(r); return c.ReadAsPropertyName(ref rd, type, o); }
    }
    // what GetConverter gives for a type that has none of the program's
    public sealed class JsonInner<T> : JsonConverter<T>
    {
        JsonForm F(JsonSerializerOptions o) { return JsonForm.For(typeof(T), o); }
        public override bool HandleNull { get { return true; } }
        public override T Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
        {
            var r = reader.Take(options); object v;
            try { v = F(options).Read(r); } catch (JsonException e) { reader.i = Math.Min(r.i, r.t.Length / 4 - 1); if (e.InnerException == null || e is JsonReaderException) throw; Kernel.JsonMark(e.InnerException, true); throw e.InnerException; }
            reader.i = r.i - 1; return v == null ? default(T) : (T)v;
        }
        public override void Write(Utf8JsonWriter writer, T value, JsonSerializerOptions options) { writer.Form(F(options), value, typeof(T), options); }
    }
    public sealed class JsonNodes : JsonForm
    {
        readonly string what; public JsonNodes(string what) { this.what = what; }
        public override object Read(JsonTake r)
        {
            int k = r.Kind; if (k == 10) { r.i++; return null; }
            if (what == "JsonObject" && k != 1 || what == "JsonArray" && k != 3 || what == "JsonValue" && (k == 1 || k == 3)) throw r.Bad(type);
            return JsonNode.From(r.Element(), o.PropertyNameCaseInsensitive ? new JsonNodeOptions { PropertyNameCaseInsensitive = true } : (JsonNodeOptions?)null);
        }
        public override void Write(JsonWrite w, object v) { if (v == null) w.sb.Append("null"); else ((JsonNode)v).Put(w.Writer(), o); }
    }
    // a class with [JsonDerivedType]
    public sealed class JsonMany1 { public Type type; public object tag; public JsonForm form; }
    public sealed class JsonPoly : JsonForm
    {
        readonly string name; readonly int unknown; readonly bool lax; readonly List<JsonMany1> all = new List<JsonMany1>(); readonly JsonThing self; readonly string kind;
        public JsonPoly(string kind, int own, object[] s) { this.kind = kind; self = new JsonThing(kind, own); name = (string)s[2]; unknown = (int)s[3]; lax = (int)s[4] != 0; for (int k = 5; k < s.Length; k += 2) { string g = (string)s[k + 1]; all.Add(new JsonMany1 { type = (Type)s[k], tag = g == "" ? null : g[0] == 'S' ? g.Substring(1) : (object)int.Parse(g.Substring(1)) }); } }
        public override void Begin() { self.type = type; self.o = o; self.numbers = numbers; }
        JsonForm Form(JsonMany1 m) { if (m.form == null) { if (m.type == type) m.form = self; else { var f = For(m.type, o); var p = f as JsonPoly; m.form = p != null ? p.self : f; } } return m.form; }
        JsonMany1 Of(Type t) { foreach (var m in all) if (m.type == t) return m; return null; }
        public override void Write(JsonWrite w, object v)
        {
            if (v == null) { w.sb.Append("null"); return; }
            var t = v.GetType(); var m = Of(t);
            if (m == null && t != type)
            {
                if (unknown == 0) throw new NotSupportedException("Runtime type '" + t + "' is not supported by polymorphic type '" + type + "'.");
                if (unknown == 2) for (var b = t.BaseType; b != null && m == null; b = b.BaseType) m = Of(b);
            }
            if (m == null) { self.Write(w, v); return; }
            var f = Form(m); if (m.tag != null) { if (!(f is JsonThing)) Kernel.Refuse("the derived type " + m.type + " in JSON, which is no class with properties", "Its name cannot be written."); w.tag = m.tag; w.tagName = name; }
            f.Write(w, v);
        }
        public override object Read(JsonTake r)
        {
            if (kind != "struct" && ReadNull(r)) return null; if (r.Kind != 1) throw r.Bad(type);
            int at = r.i; r.i++; if (r.Kind != 5) { r.i = at; Abstract(r, at); return self.Read(r); }
            string n = r.Plain(); var s = new JsonStep { name = n }; r.path.Add(s);
            if (n == "$id" || n == "$ref" || n == "$type" && name != "$type" || n == "$values") throw r.Say(Late);
            if (n == name)
            {
                r.i++; int k = r.Kind; if (k != 6 && k != 7) throw r.Say("The '$id', '$ref' or '$type' metadata properties must be JSON strings. Current token type is '" + r.Token() + "'.");
                string g = k == 6 ? r.Plain2() : r.Raw(); JsonMany1 m = null; foreach (var x in all) if (x.tag != null && (k == 6 ? x.tag as string == g : x.tag is int && x.tag.ToString() == g)) m = x;
                r.path.RemoveAt(r.path.Count - 1); if (m == null && !lax) { r.i++; int next = r.Kind; } if (m == null && !lax) throw r.Say("Read unrecognized type discriminator id '" + g + "'.");
                var f = m == null ? self : Form(m); var h = f as JsonThing; if (h == null) Kernel.Refuse("the derived type " + m.type + " in JSON, which is no class with properties", "It cannot be read.");
                return h.Rest(r, name, true);
            }
            if (n.StartsWith("$")) throw r.Say("Properties that start with '$' are not allowed in types that support metadata. Either " + (As >= 10 ? "replace" : "escape") + " the character or disable reference preservation and polymorphic deserialization.");
            r.path.RemoveAt(r.path.Count - 1); Abstract(r, at); r.i = at + 1; return self.Rest(r, name, false);
        }
        internal const string Late = "The metadata property is either not supported by the type or is not the first property in the deserialized JSON object.";
        void Abstract(JsonTake r, int at) { if (As >= 9 && (kind == "interface" || kind == "abstract")) throw new NotSupportedException("The JSON payload for polymorphic interface or abstract type '" + type + "' must specify a type discriminator."); }
    }
}
