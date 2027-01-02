// Texts.cs - TextReader, TextWriter, StringReader, StringWriter, and the writers Console.Out and Console.Error (dev32).
// Measured on .NET 10 and 11 (csharp113.cs).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Alchemy;
namespace System.IO
{
    public abstract class TextWriter : IDisposable, IAsyncDisposable
    {
        readonly IFormatProvider provider; protected char[] CoreNewLine = Kernel.Windows() ? new char[] { '\r', '\n' } : new char[] { '\n' };
        protected TextWriter() { }
        protected TextWriter(IFormatProvider formatProvider) { provider = formatProvider; }
        public static readonly TextWriter Null = new NullWriter();
        sealed class NullWriter : TextWriter { public override Encoding Encoding { get { return Encoding.Unicode; } } public override void Write(char value) { } public override void Write(string value) { } public override void WriteLine(string value) { } }
        public abstract Encoding Encoding { get; }
        public virtual IFormatProvider FormatProvider { get { return provider ?? CultureInfo.CurrentCulture; } }
        public virtual string NewLine { get { return new string(CoreNewLine); } set { CoreNewLine = (value ?? (Kernel.Windows() ? "\r\n" : "\n")).ToCharArray(); } }
        public virtual void Close() { Dispose(true); }
        protected virtual void Dispose(bool disposing) { }
        public void Dispose() { Dispose(true); }
        public virtual ValueTask DisposeAsync() { Dispose(); return default(ValueTask); }
        public virtual void Flush() { }
        public virtual void Write(char value) { }
        public virtual void Write(char[] buffer) { if (buffer != null) Write(buffer, 0, buffer.Length); }
        public virtual void Write(char[] buffer, int index, int count) { Part(buffer, index, count); for (int i = 0; i < count; i++) Write(buffer[index + i]); }
        internal static void Part(char[] buffer, int index, int count)
        {
            if (buffer == null) throw new ArgumentNullException("buffer");
            if (index < 0) throw new ArgumentOutOfRangeException("index", (object)index, "index ('" + index + "') must be a non-negative value.");
            if (count < 0) throw new ArgumentOutOfRangeException("count", (object)count, "count ('" + count + "') must be a non-negative value.");
            if (buffer.Length - index < count) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
        }
        public virtual void Write(ReadOnlySpan<char> buffer) { Write(buffer.ToArray()); }
        public virtual void Write(string value) { if (value != null) Write(value.ToCharArray()); }
        public virtual void Write(object value) { if (value == null) return; IFormattable f = value as IFormattable; Write(f != null ? f.ToString(null, FormatProvider) : value.ToString()); }
        public virtual void Write(StringBuilder value) { if (value != null) Write(value.ToString()); }
        public virtual void Write(bool value) { Write(value.ToString()); }
        public virtual void WriteLine(bool value) { Write(value); WriteLine(); }
        public virtual void WriteLine(char value) { Write(value); WriteLine(); }
        public virtual void Write(int value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(int value) { Write(value); WriteLine(); }
        public virtual void Write(uint value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(uint value) { Write(value); WriteLine(); }
        public virtual void Write(long value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(long value) { Write(value); WriteLine(); }
        public virtual void Write(ulong value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(ulong value) { Write(value); WriteLine(); }
        public virtual void Write(float value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(float value) { Write(value); WriteLine(); }
        public virtual void Write(double value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(double value) { Write(value); WriteLine(); }
        public virtual void Write(decimal value) { Write(value.ToString(FormatProvider)); }
        public virtual void WriteLine(decimal value) { Write(value); WriteLine(); }
        public virtual void Write(string format, object arg0) { Write(string.Format(FormatProvider, format, arg0)); }
        public virtual void Write(string format, object arg0, object arg1) { Write(string.Format(FormatProvider, format, arg0, arg1)); }
        public virtual void Write(string format, object arg0, object arg1, object arg2) { Write(string.Format(FormatProvider, format, arg0, arg1, arg2)); }
        public virtual void Write(string format, params object[] arg) { Write(string.Format(FormatProvider, format, arg)); }
        public virtual void Write(string format, ReadOnlySpan<object> arg) { Write(string.Format(FormatProvider, format, arg.ToArray())); }
        public virtual void WriteLine(string format, object arg0) { WriteLine(string.Format(FormatProvider, format, arg0)); }
        public virtual void WriteLine(string format, object arg0, object arg1) { WriteLine(string.Format(FormatProvider, format, arg0, arg1)); }
        public virtual void WriteLine(string format, object arg0, object arg1, object arg2) { WriteLine(string.Format(FormatProvider, format, arg0, arg1, arg2)); }
        public virtual void WriteLine(string format, params object[] arg) { WriteLine(string.Format(FormatProvider, format, arg)); }
        public virtual void WriteLine(string format, ReadOnlySpan<object> arg) { WriteLine(string.Format(FormatProvider, format, arg.ToArray())); }
        public virtual void WriteLine() { Write(CoreNewLine); }
        public virtual void WriteLine(char[] buffer) { Write(buffer); WriteLine(); }
        public virtual void WriteLine(char[] buffer, int index, int count) { Write(buffer, index, count); WriteLine(); }
        public virtual void WriteLine(ReadOnlySpan<char> buffer) { Write(buffer); WriteLine(); }
        public virtual void WriteLine(string value) { if (value != null) Write(value); Write(CoreNewLine); }
        public virtual void WriteLine(StringBuilder value) { Write(value); WriteLine(); }
        public virtual void WriteLine(object value) { if (value == null) { WriteLine(); return; } IFormattable f = value as IFormattable; WriteLine(f != null ? f.ToString(null, FormatProvider) : value.ToString()); }
        public virtual Task WriteAsync(char value) { Write(value); return Task.CompletedTask; }
        public virtual Task WriteAsync(string value) { Write(value); return Task.CompletedTask; }
        public Task WriteAsync(char[] buffer) { Write(buffer); return Task.CompletedTask; }
        public virtual Task WriteAsync(ReadOnlyMemory<char> buffer, CancellationToken cancellationToken = default(CancellationToken)) { if (cancellationToken.IsCancellationRequested) return Task.FromCanceled(cancellationToken); Write(buffer.Span); return Task.CompletedTask; }
        public virtual Task WriteLineAsync() { WriteLine(); return Task.CompletedTask; }
        public virtual Task WriteLineAsync(char value) { WriteLine(value); return Task.CompletedTask; }
        public virtual Task WriteLineAsync(string value) { WriteLine(value); return Task.CompletedTask; }
        public virtual Task FlushAsync() { Flush(); return Task.CompletedTask; }
    }
    public class StringWriter : TextWriter
    {
        readonly StringBuilder b; bool open = true;
        public StringWriter() : this(new StringBuilder(), null) { }
        public StringWriter(IFormatProvider formatProvider) : this(new StringBuilder(), formatProvider) { }
        public StringWriter(StringBuilder sb) : this(sb, null) { }
        public StringWriter(StringBuilder sb, IFormatProvider formatProvider) : base(formatProvider) { if (sb == null) throw new ArgumentNullException("sb"); b = sb; }
        void Live() { if (!open) throw new ObjectDisposedException(null, "Cannot write to a closed TextWriter."); }
        protected override void Dispose(bool disposing) { open = false; }
        public override Encoding Encoding { get { return Encoding.Unicode; } }
        public virtual StringBuilder GetStringBuilder() { return b; }
        public override void Write(char value) { Live(); b.Append(value); }
        public override void Write(char[] buffer, int index, int count) { Part(buffer, index, count); Live(); b.Append(buffer, index, count); }
        public override void Write(ReadOnlySpan<char> buffer) { Live(); b.Append(buffer.ToString()); }
        public override void Write(string value) { Live(); if (value != null) b.Append(value); }
        public override void WriteLine(ReadOnlySpan<char> buffer) { Live(); b.Append(buffer.ToString()); WriteLine(); }
        public override string ToString() { return b.ToString(); }
    }
    public abstract class TextReader : IDisposable
    {
        public static readonly TextReader Null = new StringReader("");
        public virtual void Close() { Dispose(true); }
        public void Dispose() { Dispose(true); }
        protected virtual void Dispose(bool disposing) { }
        public virtual int Peek() { return -1; }
        public virtual int Read() { return -1; }
        public virtual int Read(char[] buffer, int index, int count) { TextWriter.Part(buffer, index, count); int n = 0; while (n < count) { int c = Read(); if (c < 0) break; buffer[index + n++] = (char)c; } return n; }
        public virtual int Read(Span<char> buffer) { int n = 0; while (n < buffer.Length) { int c = Read(); if (c < 0) break; buffer[n++] = (char)c; } return n; }
        public virtual int ReadBlock(char[] buffer, int index, int count) { return Read(buffer, index, count); }
        public virtual string ReadToEnd() { var b = new StringBuilder(); int c; while ((c = Read()) >= 0) b.Append((char)c); return b.ToString(); }
        public virtual string ReadLine() { var b = new StringBuilder(); for (; ; ) { int c = Read(); if (c < 0) break; if (c == '\r' || c == '\n') { if (c == '\r' && Peek() == '\n') Read(); return b.ToString(); } b.Append((char)c); } return b.Length > 0 ? b.ToString() : null; }
        public virtual Task<string> ReadLineAsync() { return Task.FromResult(ReadLine()); }
        public virtual ValueTask<string> ReadLineAsync(CancellationToken cancellationToken) { if (cancellationToken.IsCancellationRequested) return new ValueTask<string>(Task.FromCanceled<string>(cancellationToken)); return new ValueTask<string>(ReadLine()); }
        public virtual Task<string> ReadToEndAsync() { return Task.FromResult(ReadToEnd()); }
    }
    public class StringReader : TextReader
    {
        string s; int at;
        public StringReader(string s) { if (s == null) throw new ArgumentNullException("s"); this.s = s; }
        void Live() { if (s == null) throw new ObjectDisposedException(null, "Cannot read from a closed TextReader."); }
        protected override void Dispose(bool disposing) { s = null; at = 0; }
        public override int Peek() { Live(); return at < s.Length ? s[at] : -1; }
        public override int Read() { Live(); return at < s.Length ? s[at++] : -1; }
        public override int Read(char[] buffer, int index, int count) { TextWriter.Part(buffer, index, count); Live(); int n = Math.Min(s.Length - at, count); for (int i = 0; i < n; i++) buffer[index + i] = s[at + i]; at += n; return n; }
        public override int Read(Span<char> buffer) { Live(); int n = Math.Min(s.Length - at, buffer.Length); for (int i = 0; i < n; i++) buffer[i] = s[at + i]; at += n; return n; }
        public override string ReadToEnd() { Live(); string r = s.Substring(at); at = s.Length; return r; }
        public override string ReadLine()
        {
            Live(); if (at >= s.Length) return null;
            int i = at; while (i < s.Length && s[i] != '\r' && s[i] != '\n') i++;
            string r = s.Substring(at, i - at); at = i;
            if (at < s.Length) { char c = s[at++]; if (c == '\r' && at < s.Length && s[at] == '\n') at++; }
            return r;
        }
    }
}
namespace Alchemy
{
    // Console.Out and Console.Error: what is written goes where that of Console.Write goes, or into the errors of the program
    public sealed class ConsoleWriter : System.IO.TextWriter
    {
        readonly bool error;
        ConsoleWriter(bool error) { this.error = error; }
        internal static readonly ConsoleWriter Out = new ConsoleWriter(false), Error = new ConsoleWriter(true);
        public override Encoding Encoding { get { return Encoding.UTF8; } }
        public override void Write(char value) { Kernel.Print(value.ToString(), error); }
        public override void Write(char[] buffer, int index, int count) { Part(buffer, index, count); Kernel.Print(new string(buffer, index, count), error); }
        public override void Write(string value) { if (value != null) Kernel.Print(value, error); }
    }
    public static partial class SpanMore
    {
        public static System.IO.TextWriter Console_get_Out() { return ConsoleWriter.Out; }
        public static System.IO.TextWriter Console_get_Error() { return ConsoleWriter.Error; }
    }
}
