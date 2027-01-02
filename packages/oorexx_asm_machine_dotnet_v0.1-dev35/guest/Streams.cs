// Streams.cs - Stream, MemoryStream, StreamReader, StreamWriter, BinaryReader, BinaryWriter (dev35).  A program can write a Stream of its
// own and see how often and for how much it is asked: the sizes here are those of .NET.  Measured: csharp133.cs, csharp134.cs on
// .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1.  There are no files: FileStream and File are not here.
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using Alchemy;
namespace System.IO
{
    public abstract class Stream : IDisposable, IAsyncDisposable
    {
        public static readonly Stream Null = new NullStream();
        sealed class NullStream : Stream
        {
            public override bool CanRead { get { return true; } } public override bool CanWrite { get { return true; } } public override bool CanSeek { get { return true; } }
            public override long Length { get { return 0; } } public override long Position { get { return 0; } set { } }
            public override void Flush() { } public override int Read(byte[] buffer, int offset, int count) { return 0; } public override int ReadByte() { return -1; }
            public override void Write(byte[] buffer, int offset, int count) { } public override void WriteByte(byte value) { } public override long Seek(long offset, SeekOrigin origin) { return 0; } public override void SetLength(long value) { }
            public override int Read(Span<byte> buffer) { return 0; } public override void Write(ReadOnlySpan<byte> buffer) { } protected override void Dispose(bool disposing) { }
        }
        public abstract bool CanRead { get; }
        public abstract bool CanWrite { get; }
        public abstract bool CanSeek { get; }
        public virtual bool CanTimeout { get { return false; } }
        public abstract long Length { get; }
        public abstract long Position { get; set; }
        static InvalidOperationException NoTime() { return new InvalidOperationException("Timeouts are not supported on this stream."); }
        public virtual int ReadTimeout { get { throw NoTime(); } set { throw NoTime(); } }
        public virtual int WriteTimeout { get { throw NoTime(); } set { throw NoTime(); } }
        public abstract void Flush();
        public abstract int Read(byte[] buffer, int offset, int count);
        public abstract long Seek(long offset, SeekOrigin origin);
        public abstract void SetLength(long value);
        public abstract void Write(byte[] buffer, int offset, int count);
        public static Stream Synchronized(Stream stream) { Kernel.Need(stream, "stream"); return stream; }
        // .NET lends arrays whose length is a power of two, and a Stream is asked for as much as fits
        static int Lent(int n) { int r = 16; while (r < n) r *= 2; return r; }
        public virtual int Read(Span<byte> buffer) { var b = new byte[buffer.Length]; int n = Read(b, 0, buffer.Length); if (n > buffer.Length) throw new IOException("Stream was too long."); for (int i = 0; i < n; i++) buffer[i] = b[i]; return n; }
        public virtual void Write(ReadOnlySpan<byte> buffer) { Write(buffer.ToArray(), 0, buffer.Length); }
        public virtual int ReadByte() { var b = new byte[1]; return Read(b, 0, 1) == 0 ? -1 : b[0]; }
        public virtual void WriteByte(byte value) { Write(new[] { value }, 0, 1); }
        internal static EndOfStreamException Ended() { return new EndOfStreamException("Unable to read beyond the end of the stream."); }
        public void ReadExactly(Span<byte> buffer) { Least(buffer, buffer.Length, true); }
        public void ReadExactly(byte[] buffer, int offset, int count) { ValidateBufferArguments(buffer, offset, count); Least(new Span<byte>(buffer, offset, count), count, true); }
        public int ReadAtLeast(Span<byte> buffer, int minimumBytes, bool throwOnEndOfStream = true)
        {
            if (minimumBytes < 0) throw new ArgumentOutOfRangeException("minimumBytes", "Non-negative number required."); if (buffer.Length < minimumBytes) throw new ArgumentOutOfRangeException("minimumBytes", "Must not be greater than the length of the buffer.");
            return Least(buffer, minimumBytes, throwOnEndOfStream);
        }
        int Least(Span<byte> buffer, int least, bool must)
        {
            int all = 0; while (all < least) { int n = Read(buffer.Slice(all)); if (n == 0) { if (must) throw Ended(); return all; } all += n; } return all;
        }
        public virtual void Close() { Dispose(true); }
        public void Dispose() { Close(); }
        protected virtual void Dispose(bool disposing) { }
        public virtual ValueTask DisposeAsync() { Dispose(); return default(ValueTask); }
        protected static void ValidateBufferArguments(byte[] buffer, int offset, int count)
        {
            Kernel.Need(buffer, "buffer"); if (offset < 0) throw new ArgumentOutOfRangeException("offset", "Non-negative number required.");
            if (count < 0 || count > buffer.Length - offset) throw new ArgumentOutOfRangeException("count", "Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
        }
        protected static void ValidateCopyToArguments(Stream destination, int bufferSize)
        {
            Kernel.Need(destination, "destination"); Size(bufferSize, "bufferSize");
            if (!destination.CanWrite) { if (destination.CanRead) throw new NotSupportedException("Stream does not support writing."); throw new ObjectDisposedException(destination.GetType().Name, "Cannot access a closed Stream."); }
        }
        internal static void Size(int n, string name) { if (n <= 0) throw new ArgumentOutOfRangeException(name, n, name + " ('" + n + "') must be a non-negative and non-zero value."); }
        int ForCopy() { if (!CanSeek) return 81920; long l = Length, p = Position; return l <= p ? 1 : l - p < 81920 ? (int)(l - p) : 81920; }
        public void CopyTo(Stream destination) { CopyTo(destination, ForCopy()); }
        public virtual void CopyTo(Stream destination, int bufferSize)
        {
            ValidateCopyToArguments(destination, bufferSize); if (!CanRead) { if (CanWrite) throw new NotSupportedException("Stream does not support reading."); throw new ObjectDisposedException(GetType().Name, "Cannot access a closed Stream."); }
            var b = new byte[Lent(bufferSize)]; int n; while ((n = Read(b, 0, b.Length)) != 0) destination.Write(b, 0, n);
        }
        // the work is done at once: nothing here waits for a disk or a line
        static Task Do(CancellationToken c, Action a) { if (c.IsCancellationRequested) return Task.FromCanceled(c); try { a(); return Task.CompletedTask; } catch (OperationCanceledException) { throw; } catch (Exception e) { return Task.FromException(e); } }
        public Task CopyToAsync(Stream destination) { return CopyToAsync(destination, ForCopy(), default(CancellationToken)); }
        public Task CopyToAsync(Stream destination, int bufferSize) { return CopyToAsync(destination, bufferSize, default(CancellationToken)); }
        public Task CopyToAsync(Stream destination, CancellationToken cancellationToken) { return CopyToAsync(destination, ForCopy(), cancellationToken); }
        public virtual Task CopyToAsync(Stream destination, int bufferSize, CancellationToken cancellationToken) { ValidateCopyToArguments(destination, bufferSize); return Do(cancellationToken, () => CopyTo(destination, bufferSize)); }
        public Task FlushAsync() { return FlushAsync(default(CancellationToken)); }
        public virtual Task FlushAsync(CancellationToken cancellationToken) { return Do(cancellationToken, Flush); }
        public Task<int> ReadAsync(byte[] buffer, int offset, int count) { return ReadAsync(buffer, offset, count, default(CancellationToken)); }
        public virtual Task<int> ReadAsync(byte[] buffer, int offset, int count, CancellationToken cancellationToken)
        {
            if (cancellationToken.IsCancellationRequested) return Task.FromCanceled<int>(cancellationToken); try { return Task.FromResult(Read(buffer, offset, count)); } catch (Exception e) { return Task.FromException<int>(e); }
        }
        public virtual ValueTask<int> ReadAsync(Memory<byte> buffer, CancellationToken cancellationToken = default(CancellationToken))
        {
            if (cancellationToken.IsCancellationRequested) return new ValueTask<int>(Task.FromCanceled<int>(cancellationToken)); var b = new byte[buffer.Length];
            try { int n = Read(b, 0, b.Length); new ReadOnlySpan<byte>(b, 0, n).CopyTo(buffer.Span); return new ValueTask<int>(n); } catch (Exception e) { return new ValueTask<int>(Task.FromException<int>(e)); }
        }
        public ValueTask ReadExactlyAsync(byte[] buffer, int offset, int count, CancellationToken cancellationToken = default(CancellationToken)) { ValidateBufferArguments(buffer, offset, count); return new ValueTask(Do(cancellationToken, () => ReadExactly(buffer, offset, count))); }
        public ValueTask ReadExactlyAsync(Memory<byte> buffer, CancellationToken cancellationToken = default(CancellationToken)) { return new ValueTask(Do(cancellationToken, () => ReadExactly(buffer.Span))); }
        public Task WriteAsync(byte[] buffer, int offset, int count) { return WriteAsync(buffer, offset, count, default(CancellationToken)); }
        public virtual Task WriteAsync(byte[] buffer, int offset, int count, CancellationToken cancellationToken) { return Do(cancellationToken, () => Write(buffer, offset, count)); }
        public virtual ValueTask WriteAsync(ReadOnlyMemory<byte> buffer, CancellationToken cancellationToken = default(CancellationToken)) { return new ValueTask(Do(cancellationToken, () => Write(buffer.ToArray(), 0, buffer.Length))); }
    }
    public class MemoryStream : Stream
    {
        byte[] b; readonly int origin; int at, length, room; readonly bool grows, shown; bool writes, open;
        public MemoryStream() : this(0) { }
        public MemoryStream(int capacity) { if (capacity < 0) throw new ArgumentOutOfRangeException("capacity", capacity, "capacity ('" + capacity + "') must be a non-negative value."); b = new byte[capacity]; room = capacity; grows = shown = writes = open = true; }
        public MemoryStream(byte[] buffer) : this(buffer, true) { }
        public MemoryStream(byte[] buffer, bool writable) { Kernel.Need(buffer, "buffer"); b = buffer; length = room = buffer.Length; writes = writable; open = true; }
        public MemoryStream(byte[] buffer, int index, int count) : this(buffer, index, count, true, false) { }
        public MemoryStream(byte[] buffer, int index, int count, bool writable) : this(buffer, index, count, writable, false) { }
        public MemoryStream(byte[] buffer, int index, int count, bool writable, bool publiclyVisible)
        {
            Kernel.Need(buffer, "buffer"); Floor(index, "index"); Floor(count, "count"); if (buffer.Length - index < count) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection.");
            b = buffer; origin = at = index; length = room = index + count; writes = writable; shown = publiclyVisible; open = true;
        }
        static void Floor(int v, string name) { if (v < 0) throw new ArgumentOutOfRangeException(name, v, name + " ('" + v + "') must be a non-negative value."); }
        void Live() { if (!open) throw new ObjectDisposedException(null, "Cannot access a closed Stream."); }
        void Writes() { if (!writes) throw new NotSupportedException("Stream does not support writing."); }
        public override bool CanRead { get { return open; } } public override bool CanSeek { get { return open; } } public override bool CanWrite { get { return writes; } }
        protected override void Dispose(bool disposing) { if (disposing) open = writes = false; }
        public override void Flush() { }
        void Room(int n)
        {
            if (n < 0) throw new IOException("Stream was too long."); if (n <= room) return;
            int c = Math.Max(n, 256); if (c < room * 2) c = room * 2; Set(c);
        }
        void Set(int c) { if (c == room) return; if (!grows) throw new NotSupportedException("Memory stream is not expandable."); var n = new byte[c]; Array.Copy(b, 0, n, 0, length); b = n; room = c; }
        public virtual int Capacity
        {
            get { Live(); return room - origin; }
            set { if (value < Length) throw new ArgumentOutOfRangeException("value", "capacity was less than the current size."); Live(); if (!grows && value != Capacity) throw new NotSupportedException("Memory stream is not expandable."); if (grows) Set(value); }
        }
        public override long Length { get { Live(); return length - origin; } }
        public override long Position
        {
            get { Live(); return at - origin; }
            set { if (value < 0) throw new ArgumentOutOfRangeException("value", value, "value ('" + value + "') must be a non-negative value."); Live(); if (value > 2147483591 - origin) Kernel.Refuse("MemoryStream.Position above 2147483591", ""); at = origin + (int)value; }
        }
        public virtual byte[] GetBuffer() { if (!shown) throw new UnauthorizedAccessException("MemoryStream's internal buffer cannot be accessed."); return b; }
        public virtual bool TryGetBuffer(out ArraySegment<byte> buffer) { buffer = shown ? new ArraySegment<byte>(b, origin, length - origin) : default(ArraySegment<byte>); return shown; }
        public virtual byte[] ToArray() { var r = new byte[length - origin]; Array.Copy(b, origin, r, 0, r.Length); return r; }
        public override int Read(byte[] buffer, int offset, int count) { ValidateBufferArguments(buffer, offset, count); Live(); int n = Math.Min(length - at, count); if (n <= 0) return 0; Array.Copy(b, at, buffer, offset, n); at += n; return n; }
        public override int Read(Span<byte> buffer) { Live(); int n = Math.Min(length - at, buffer.Length); if (n <= 0) return 0; for (int i = 0; i < n; i++) buffer[i] = b[at + i]; at += n; return n; }
        public override int ReadByte() { Live(); return at >= length ? -1 : b[at++]; }
        public override void CopyTo(Stream destination, int bufferSize) { ValidateCopyToArguments(destination, bufferSize); Live(); int p = at, n = length - at; if (n > 0) { at = length; destination.Write(b, p, n); } }
        public override long Seek(long offset, SeekOrigin origin)
        {
            Live(); if (offset > 2147483591 || offset < -2147483591) Kernel.Refuse("MemoryStream.Seek so far", "");
            if (origin < SeekOrigin.Begin || origin > SeekOrigin.End) throw new ArgumentException("Invalid seek origin."); long to = (origin == SeekOrigin.Begin ? this.origin : origin == SeekOrigin.Current ? at : length) + offset;
            if (to < this.origin) throw new IOException("An attempt was made to move the position before the beginning of the stream."); at = (int)to; return this.origin > 0 && Kernel.Big("runtime", "", "", "") != "11" ? at : at - this.origin;      // until .NET 10 it forgets where the part begins
        }
        public override void SetLength(long value)
        {
            if (value < 0 || value > 2147483591) throw new ArgumentOutOfRangeException("value", string.CompareOrdinal(Kernel.Big("runtime", "", "", ""), "11") == 0 ? "Stream length must be non-negative and less than the maximum array length 2147483591 - origin." : "Stream length must be non-negative and less than 2^31 - 1 - origin.");
            Writes(); int n = origin + (int)value, had = room; Room(n); if (had == room && n > length) Array.Clear(b, length, n - length); length = n; if (at > n) at = n;
        }
        void Before(int n) { int to = at + n; int gap = at - length, had = room; Room(to); if (to > length) { if (gap > 0 && had == room) Array.Clear(b, length, gap); length = to; } }
        public override void Write(byte[] buffer, int offset, int count) { ValidateBufferArguments(buffer, offset, count); Live(); Writes(); Before(count); Array.Copy(buffer, offset, b, at, count); at += count; }
        public override void Write(ReadOnlySpan<byte> buffer) { Live(); Writes(); Before(buffer.Length); for (int i = 0; i < buffer.Length; i++) b[at + i] = buffer[i]; at += buffer.Length; }
        public override void WriteByte(byte value) { Live(); Writes(); Before(1); b[at++] = value; }
        public virtual void WriteTo(Stream stream) { Kernel.Need(stream, "stream"); Live(); stream.Write(b, origin, length - origin); }
    }
    public class StreamReader : TextReader
    {
        public static readonly new StreamReader Null = new StreamReader(Stream.Null);
        Stream s; Encoding e; readonly byte[] bytes; byte[] tail = new byte[0]; int kept; string chars = ""; int at; bool look, mark, closed; readonly bool leave;
        public StreamReader(Stream stream) : this(stream, true) { }
        public StreamReader(Stream stream, bool detectEncodingFromByteOrderMarks) : this(stream, Encoding.UTF8, detectEncodingFromByteOrderMarks, 1024, false) { }
        public StreamReader(Stream stream, Encoding encoding) : this(stream, encoding, true, 1024, false) { }
        public StreamReader(Stream stream, Encoding encoding, bool detectEncodingFromByteOrderMarks) : this(stream, encoding, detectEncodingFromByteOrderMarks, 1024, false) { }
        public StreamReader(Stream stream, Encoding encoding, bool detectEncodingFromByteOrderMarks, int bufferSize) : this(stream, encoding, detectEncodingFromByteOrderMarks, bufferSize, false) { }
        public StreamReader(Stream stream, Encoding encoding = null, bool detectEncodingFromByteOrderMarks = true, int bufferSize = -1, bool leaveOpen = false)
        {
            Kernel.Need(stream, "stream"); if (!stream.CanRead) throw new ArgumentException("Stream was not readable."); if (bufferSize == -1) bufferSize = 1024; else Stream.Size(bufferSize, "bufferSize");
            s = stream; e = encoding ?? Encoding.UTF8; bytes = new byte[Math.Max(bufferSize, 128)]; look = detectEncodingFromByteOrderMarks; mark = e.GetPreamble().Length > 0; leave = leaveOpen;
        }
        public virtual Encoding CurrentEncoding { get { return e; } }
        public virtual Stream BaseStream { get { return s; } }
        void Live() { if (closed) throw new ObjectDisposedException("StreamReader", "Cannot read from a closed TextReader."); }
        public void DiscardBufferedData() { chars = ""; at = 0; kept = 0; tail = new byte[0]; }
        public bool EndOfStream { get { Live(); return at >= chars.Length && Fill() == 0; } }
        public override void Close() { Dispose(true); }
        protected override void Dispose(bool disposing) { if (closed) return; closed = true; if (disposing && !leave) s.Close(); chars = ""; at = 0; }
        // how many of the n bytes are whole characters; the others wait for the next part
        int Whole(byte[] bytes, int n)
        {
            if (e.CodePage == 1200 || e.CodePage == 1201) { n -= n % 2; if (n > 1) { int h = bytes[e.CodePage == 1200 ? n - 1 : n - 2]; if (h >= 0xD8 && h <= 0xDB) n -= 2; } return n; }
            if (e.CodePage != 65001) return n;
            for (int i = 1; i <= 3 && i <= n; i++) { int c = bytes[n - i]; if (c < 0x80) return n; if (c >= 0xC0) return (c >= 0xF0 ? 4 : c >= 0xE0 ? 3 : 2) > i ? n - i : n; }
            return n;
        }
        int Fill()
        {
            chars = ""; at = 0;
            do
            {
                int n = s.Read(bytes, kept, bytes.Length - kept); if (n == 0) { var left = tail; if (kept > 0) { left = new byte[kept]; Array.Copy(bytes, 0, left, 0, kept); kept = 0; } tail = new byte[0]; if (left.Length > 0) chars = e.GetString(left); return chars.Length; }
                n += kept; kept = 0; int from = 0;
                if (mark)
                {
                    var p = e.GetPreamble(); int k = 0; while (k < p.Length && k < n && p[k] == bytes[k]) k++;
                    if (k == n && k < p.Length) { kept = n; continue; }
                    mark = false; if (k == p.Length) { from = k; look = false; }
                }
                if (look && n - from >= 2)
                {
                    look = false; int a = bytes[0], b = bytes[1], c = n > 2 ? bytes[2] : -1, d = n > 3 ? bytes[3] : -1;
                    if (a == 0xFE && b == 0xFF) { e = Encoding.BigEndianUnicode; from = 2; }
                    else if (a == 0xFF && b == 0xFE) { if (c == 0 && d == 0) Kernel.Refuse("a StreamReader for UTF-32", "UTF-8, UTF-16, ASCII and Latin-1 are read."); e = Encoding.Unicode; from = 2; }
                    else if (a == 0xEF && b == 0xBB && c == 0xBF) { e = Encoding.UTF8; from = 3; }
                    else if (a == 0 && b == 0 && c == 0xFE && d == 0xFF) Kernel.Refuse("a StreamReader for UTF-32", "UTF-8, UTF-16, ASCII and Latin-1 are read.");
                    else if (n == 2) look = true;
                }
                var all = bytes; if (tail.Length > 0) { all = new byte[tail.Length + n - from]; Array.Copy(tail, 0, all, 0, tail.Length); Array.Copy(bytes, from, all, tail.Length, n - from); n = all.Length; from = 0; }
                int whole = Math.Max(Whole(all, n), from); chars = e.GetString(all, from, whole - from); tail = new byte[n - whole]; Array.Copy(all, whole, tail, 0, n - whole);
            } while (chars.Length == 0);
            return chars.Length;
        }
        public override int Peek() { Live(); if (at >= chars.Length && Fill() == 0) return -1; return chars[at]; }
        public override int Read() { Live(); if (at >= chars.Length && Fill() == 0) return -1; return chars[at++]; }
        public override int Read(char[] buffer, int index, int count)
        {
            TextWriter.Part(buffer, index, count); Live(); int all = 0;
            while (count > 0) { int n = chars.Length - at; if (n == 0) n = Fill(); if (n == 0) break; if (n > count) n = count; chars.CopyTo(at, buffer, index + all, n); at += n; all += n; count -= n; if (Short) break; }
            return all;
        }
        bool Short { get { return !(s is MemoryStream); } }      // a stream that gave less than it was asked for is not asked again at once
        public override int Read(Span<char> buffer) { var b = new char[buffer.Length]; int n = Read(b, 0, b.Length); for (int i = 0; i < n; i++) buffer[i] = b[i]; return n; }
        public override int ReadBlock(char[] buffer, int index, int count) { int all = 0, n; do { n = Read(buffer, index + all, count - all); all += n; } while (n > 0 && all < count); return all; }
        public override string ReadToEnd() { Live(); var b = new StringBuilder(); do { b.Append(chars, at, chars.Length - at); at = chars.Length; Fill(); } while (chars.Length > 0); return b.ToString(); }
        public override string ReadLine()
        {
            Live(); if (at >= chars.Length && Fill() == 0) return null; var b = new StringBuilder();
            do
            {
                int r = chars.IndexOf('\r', at), n = chars.IndexOf('\n', at), i = r < 0 ? n : n < 0 ? r : Math.Min(r, n);
                if (i >= 0) { b.Append(chars, at, i - at); bool cr = chars[i] == '\r'; at = i + 1; if (cr && (at < chars.Length || Fill() > 0) && chars[at] == '\n') at++; return b.ToString(); }
                b.Append(chars, at, chars.Length - at); at = chars.Length;
            } while (Fill() > 0);
            return b.ToString();
        }
    }
    public class StreamWriter : TextWriter
    {
        static readonly Encoding plain = new UTF8Encoding(false, true);
        public static readonly new StreamWriter Null = new StreamWriter(Stream.Null, plain, 128, true);
        readonly Stream s; readonly Encoding e; readonly char[] buffer; int n; bool marked, auto, closed; readonly bool leave;
        public StreamWriter(Stream stream) : this(stream, null, -1, false) { }
        public StreamWriter(Stream stream, Encoding encoding) : this(stream, encoding, -1, false) { }
        public StreamWriter(Stream stream, Encoding encoding, int bufferSize) : this(stream, encoding, bufferSize, false) { }
        public StreamWriter(Stream stream, Encoding encoding = null, int bufferSize = -1, bool leaveOpen = false)
        {
            Kernel.Need(stream, "stream"); if (!stream.CanWrite) throw new ArgumentException("Stream was not writable."); if (bufferSize == -1) bufferSize = 1024; else Stream.Size(bufferSize, "bufferSize");
            s = stream; e = encoding ?? plain; buffer = new char[Math.Max(bufferSize, 128)]; leave = leaveOpen; marked = s.CanSeek && s.Position > 0;
        }
        public override Encoding Encoding { get { return e; } }
        public virtual Stream BaseStream { get { return s; } }
        public virtual bool AutoFlush { get { return auto; } set { auto = value; if (value) Out(true, false); } }
        void Live() { if (closed) throw new ObjectDisposedException("StreamWriter", "Cannot write to a closed TextWriter."); }
        public override void Close() { Dispose(true); }
        protected override void Dispose(bool disposing) { if (closed) return; try { if (disposing) Out(true, true); } finally { closed = true; if (disposing && !leave) s.Close(); } }
        public override void Flush() { Live(); Out(true, true); }
        void Out(bool on, bool end)
        {
            Live(); if (n == 0 && !on && !end) return;
            if (!marked) { marked = true; var p = e.GetPreamble(); if (p.Length > 0) s.Write(p, 0, p.Length); }
            bool half = n > 0 && char.IsHighSurrogate(buffer[n - 1]); int k = half ? n - 1 : n; char last = half ? buffer[n - 1] : '\0';
            if (half && end) { if ((object)e == (object)plain) { n = 0; throw new EncoderFallbackException("Unable to translate Unicode character \\\\u" + ((int)last).ToString("X4") + " at index " + k + " to specified code page."); } Kernel.Refuse("half a pair of surrogates at the end of a StreamWriter", "Whole characters are written."); }
            var b = e.GetBytes(new string(buffer, 0, k)); n = 0; if (half) buffer[n++] = last; if (b.Length > 0) s.Write(b, 0, b.Length); if (on) s.Flush();
        }
        void Add(string t) { int i = 0; while (i < t.Length) { if (n == buffer.Length) Out(false, false); int k = Math.Min(buffer.Length - n, t.Length - i); t.CopyTo(i, buffer, n, k); n += k; i += k; } }
        public override void Write(char value) { Live(); if (n == buffer.Length) Out(false, false); buffer[n++] = value; if (auto) Out(true, false); }
        public override void Write(char[] buffer, int index, int count) { Part(buffer, index, count); Write(new string(buffer, index, count)); }
        public override void Write(ReadOnlySpan<char> buffer) { Write(buffer.ToString()); }
        public override void Write(string value) { Live(); if (value == null) return; Add(value); if (auto) Out(true, false); }
        public override void WriteLine(string value) { Live(); if (value != null) Add(value); Add(NewLine); if (auto) Out(true, false); }
        public override void WriteLine(ReadOnlySpan<char> buffer) { WriteLine(buffer.ToString()); }
    }
    public class BinaryReader : IDisposable
    {
        readonly Stream s; readonly Encoding e; readonly bool leave; bool closed;
        public BinaryReader(Stream input) : this(input, Encoding.UTF8, false) { }
        public BinaryReader(Stream input, Encoding encoding) : this(input, encoding, false) { }
        public BinaryReader(Stream input, Encoding encoding, bool leaveOpen) { Kernel.Need(input, "input"); Kernel.Need(encoding, "encoding"); if (!input.CanRead) throw new ArgumentException("Stream was not readable."); s = input; e = encoding; leave = leaveOpen; }
        public virtual Stream BaseStream { get { return s; } }
        public virtual void Close() { Dispose(true); }
        public void Dispose() { Dispose(true); }
        protected virtual void Dispose(bool disposing) { if (closed) return; if (disposing && !leave) s.Close(); closed = true; }
        void Live() { if (closed) throw new ObjectDisposedException(null, "Cannot access a closed Stream."); }
        byte[] Get(int n) { Live(); var b = new byte[n]; s.ReadExactly(b, 0, n); return b; }
        public virtual byte ReadByte() { Live(); int b = s.ReadByte(); if (b < 0) throw Stream.Ended(); return (byte)b; }
        public virtual sbyte ReadSByte() { return unchecked((sbyte)ReadByte()); }
        public virtual bool ReadBoolean() { return ReadByte() != 0; }
        public virtual short ReadInt16() { return BitConverter.ToInt16(Get(2), 0); }
        public virtual ushort ReadUInt16() { return BitConverter.ToUInt16(Get(2), 0); }
        public virtual int ReadInt32() { return BitConverter.ToInt32(Get(4), 0); }
        public virtual uint ReadUInt32() { return BitConverter.ToUInt32(Get(4), 0); }
        public virtual long ReadInt64() { return BitConverter.ToInt64(Get(8), 0); }
        public virtual ulong ReadUInt64() { return BitConverter.ToUInt64(Get(8), 0); }
        public virtual float ReadSingle() { return BitConverter.ToSingle(Get(4), 0); }
        public virtual double ReadDouble() { return BitConverter.ToDouble(Get(8), 0); }
        public virtual decimal ReadDecimal() { var b = Get(16); int f = BitConverter.ToInt32(b, 12); if ((f & 0x7F00FFFF) != 0 || (f >> 16 & 255) > 28) Kernel.Refuse("BinaryReader.ReadDecimal of bytes that are no decimal", ""); return new decimal(BitConverter.ToInt32(b, 0), BitConverter.ToInt32(b, 4), BitConverter.ToInt32(b, 8), f < 0, (byte)(f >> 16)); }
        static void Count(int n) { if (n < 0) throw new ArgumentOutOfRangeException("count", n, "count ('" + n + "') must be a non-negative value."); }
        public virtual byte[] ReadBytes(int count) { Count(count); Live(); var b = new byte[count]; int all = 0, n; while (all < count && (n = s.Read(b, all, count - all)) > 0) all += n; if (all < count) { var c = new byte[all]; Array.Copy(b, 0, c, 0, all); b = c; } return b; }
        public virtual int Read(byte[] buffer, int index, int count)
        {
            Kernel.Need(buffer, "buffer"); if (index < 0) throw new ArgumentOutOfRangeException("index", index, "index ('" + index + "') must be a non-negative value."); Count(count); if (buffer.Length - index < count) throw new ArgumentException("Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection."); Live(); return s.Read(buffer, index, count);
        }
        public virtual int Read(Span<byte> buffer) { Live(); return s.Read(buffer); }
        int held = -1;                         // the second half of a character above U+FFFF
        public virtual int Read()
        {
            Live(); if (held >= 0) { int h = held; held = -1; return h; } int c = s.ReadByte(); if (c < 0) return -1; int cp = e.CodePage;
            if (cp == 65001 && c < 128 || cp == 20127 && c < 128 || cp == 28591) return c;
            int more = cp == 1200 || cp == 1201 ? 1 : cp == 65001 && c >= 0xC2 ? c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : 1 : 0; var b = new byte[more + 1]; b[0] = (byte)c;
            for (int i = 1; i <= more; i++) { int x = s.ReadByte(); if (x < 0) Kernel.Refuse("a character cut off at the end of a BinaryReader", ""); b[i] = (byte)x; }
            if (more == 3) Kernel.Refuse("BinaryReader.Read of a character above U+FFFF", "ReadString and ReadBytes have them."); string t = e.GetString(b); return t[0];
        }
        public virtual int PeekChar() { Live(); if (!s.CanSeek) return -1; long p = s.Position; int c = Read(); s.Position = p; return c; }
        public virtual char ReadChar() { int c = Read(); if (c < 0) throw Stream.Ended(); return (char)c; }
        public virtual char[] ReadChars(int count) { Count(count); Live(); var l = new List<char>(); while (l.Count < count) { int c = Read(); if (c < 0) break; l.Add((char)c); } return l.ToArray(); }
        public virtual int Read(char[] buffer, int index, int count) { TextWriter.Part(buffer, index, count); Live(); var c = ReadChars(count); Array.Copy(c, 0, buffer, index, c.Length); return c.Length; }
        public virtual string ReadString() { Live(); int n = Read7BitEncodedInt(); if (n < 0) throw new IOException("BinaryReader encountered an invalid string length of " + n + " characters."); return n == 0 ? "" : e.GetString(Get(n)); }
        public int Read7BitEncodedInt()
        {
            uint r = 0; byte b; for (int k = 0; k < 28; k += 7) { b = ReadByte(); r |= (uint)(b & 127) << k; if (b <= 127) return unchecked((int)r); }
            b = ReadByte(); if (b > 15) throw Many(); return unchecked((int)(r | (uint)b << 28));
        }
        public long Read7BitEncodedInt64()
        {
            ulong r = 0; byte b; for (int k = 0; k < 63; k += 7) { b = ReadByte(); r |= (ulong)(b & 127) << k; if (b <= 127) return unchecked((long)r); }
            b = ReadByte(); if (b > 1) throw Many(); return unchecked((long)(r | (ulong)b << 63));
        }
        static FormatException Many() { return new FormatException("Too many bytes in what should have been a 7-bit encoded integer."); }
    }
    public class BinaryWriter : IDisposable, IAsyncDisposable
    {
        public static readonly BinaryWriter Null = new BinaryWriter(Stream.Null);
        protected Stream OutStream; readonly Encoding e; readonly bool leave;
        protected BinaryWriter() { OutStream = Stream.Null; e = Encoding.UTF8; }
        public BinaryWriter(Stream output) : this(output, Encoding.UTF8, false) { }
        public BinaryWriter(Stream output, Encoding encoding) : this(output, encoding, false) { }
        public BinaryWriter(Stream output, Encoding encoding, bool leaveOpen) { Kernel.Need(output, "output"); Kernel.Need(encoding, "encoding"); if (!output.CanWrite) throw new ArgumentException("Stream was not writable."); OutStream = output; e = encoding; leave = leaveOpen; }
        public virtual Stream BaseStream { get { Flush(); return OutStream; } }
        public virtual void Close() { Dispose(true); }
        public void Dispose() { Dispose(true); }
        protected virtual void Dispose(bool disposing) { if (!disposing) return; if (leave) OutStream.Flush(); else OutStream.Close(); }
        public virtual ValueTask DisposeAsync() { Dispose(); return default(ValueTask); }
        public virtual void Flush() { OutStream.Flush(); }
        public virtual long Seek(int offset, SeekOrigin origin) { return OutStream.Seek(offset, origin); }
        void Put(byte[] b) { OutStream.Write(b, 0, b.Length); }
        public virtual void Write(bool value) { OutStream.WriteByte((byte)(value ? 1 : 0)); }
        public virtual void Write(byte value) { OutStream.WriteByte(value); }
        public virtual void Write(sbyte value) { OutStream.WriteByte(unchecked((byte)value)); }
        public virtual void Write(byte[] buffer) { Kernel.Need(buffer, "buffer"); Put(buffer); }
        public virtual void Write(byte[] buffer, int index, int count) { OutStream.Write(buffer, index, count); }
        public virtual void Write(ReadOnlySpan<byte> buffer) { OutStream.Write(buffer); }
        public virtual void Write(char ch) { if (char.IsSurrogate(ch)) throw new ArgumentException("Unicode surrogate characters must be written out as pairs together in the same call, not individually. Consider passing in a character array instead."); Put(e.GetBytes(ch.ToString())); }
        public virtual void Write(char[] chars) { Kernel.Need(chars, "chars"); Put(e.GetBytes(new string(chars))); }
        public virtual void Write(char[] chars, int index, int count) { Put(e.GetBytes(new string(chars, index, count))); }
        public virtual void Write(ReadOnlySpan<char> chars) { Put(e.GetBytes(chars.ToString())); }
        public virtual void Write(short value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(ushort value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(int value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(uint value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(long value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(ulong value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(float value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(double value) { Put(BitConverter.GetBytes(value)); }
        public virtual void Write(decimal value) { var b = new byte[16]; var p = decimal.GetBits(value); for (int i = 0; i < 4; i++) Array.Copy(BitConverter.GetBytes(p[i]), 0, b, 4 * i, 4); Put(b); }
        public virtual void Write(string value) { Kernel.Need(value, "value"); var b = e.GetBytes(value); Write7BitEncodedInt(b.Length); Put(b); }
        public void Write7BitEncodedInt(int value) { uint v = unchecked((uint)value); while (v > 127) { Write((byte)(v & 127 | 128)); v >>= 7; } Write((byte)v); }
        public void Write7BitEncodedInt64(long value) { ulong v = unchecked((ulong)value); while (v > 127) { Write((byte)(v & 127 | 128)); v >>= 7; } Write((byte)v); }
    }
}
namespace Alchemy
{
    // members of Encoding that the chip does not have itself
    public static partial class SpanMore
    {
        static string Chars(char[] c, int i, int n) { Kernel.Need(c, "chars"); if (i < 0 || n < 0 || i + n > c.Length) Kernel.Refuse("a part of an array outside of it, for an Encoding", ""); return new string(c, i, n); }
        public static byte[] Encoding_GetBytes(Encoding e, char[] chars) { Kernel.Need(chars, "chars"); return e.GetBytes(new string(chars)); }
        public static byte[] Encoding_GetBytes(Encoding e, char[] chars, int index, int count) { return e.GetBytes(Chars(chars, index, count)); }
        public static int Encoding_GetBytes(Encoding e, string s, int charIndex, int charCount, byte[] bytes, int byteIndex)
        {
            Kernel.Need(s, "s"); Kernel.Need(bytes, "bytes"); if (charIndex < 0 || charCount < 0 || charIndex + charCount > s.Length || byteIndex < 0 || byteIndex > bytes.Length) Kernel.Refuse("Encoding.GetBytes outside of the text or the array", "");
            var b = e.GetBytes(s.Substring(charIndex, charCount)); if (b.Length > bytes.Length - byteIndex) throw new ArgumentException("The output byte buffer is too small to contain the encoded data, encoding codepage '" + e.CodePage + "' and fallback 'System.Text.Encoder" + (e.CodePage == 28591 ? "Latin1BestFit" : "Replacement") + "Fallback'.", "bytes");
            Array.Copy(b, 0, bytes, byteIndex, b.Length); return b.Length;
        }
        public static int Encoding_GetByteCount(Encoding e, char[] chars) { Kernel.Need(chars, "chars"); return e.GetByteCount(new string(chars)); }
        public static char[] Encoding_GetChars(Encoding e, byte[] bytes) { return e.GetString(bytes).ToCharArray(); }
        public static char[] Encoding_GetChars(Encoding e, byte[] bytes, int index, int count) { return e.GetString(bytes, index, count).ToCharArray(); }
        public static int Encoding_GetCharCount(Encoding e, byte[] bytes) { return e.GetString(bytes).Length; }
        public static bool Encoding_get_IsSingleByte(Encoding e) { return e.CodePage == 20127 || e.CodePage == 28591; }
        public static string Encoding_get_EncodingName(Encoding e) { int c = e.CodePage; return c == 65001 ? "Unicode (UTF-8)" : c == 20127 ? "US-ASCII" : c == 28591 ? "Western European (ISO)" : c == 1200 ? "Unicode" : "Unicode (Big-Endian)"; }
        static void Floor(string name, int v) { if (v < 0) Kernel.Refuse("Encoding.GetMax...Count(" + v + ")", ""); }
        public static int Encoding_GetMaxByteCount(Encoding e, int charCount) { Floor("charCount", charCount); int c = e.CodePage; return (charCount + 1) * (c == 65001 ? 3 : c < 1202 ? 2 : 1); }
        public static int Encoding_GetMaxCharCount(Encoding e, int byteCount) { Floor("byteCount", byteCount); int c = e.CodePage; return c == 65001 ? byteCount + 1 : c < 1202 ? (byteCount >> 1) + (byteCount & 1) + 1 : byteCount; }
        public static byte[] Encoding_Convert(Encoding srcEncoding, Encoding dstEncoding, byte[] bytes) { Kernel.Need(srcEncoding, "srcEncoding"); Kernel.Need(dstEncoding, "dstEncoding"); Kernel.Need(bytes, "bytes"); return dstEncoding.GetBytes(srcEncoding.GetString(bytes)); }
        public static Encoding Encoding_GetEncoding(int codepage)
        {
            switch (codepage) { case 0: return Encoding.Default; case 65001: return Encoding.UTF8; case 1200: return Encoding.Unicode; case 1201: return Encoding.BigEndianUnicode; case 20127: return Encoding.ASCII; case 28591: return Encoding.Latin1; }
            if (codepage < 0 || codepage > 65535) throw new ArgumentOutOfRangeException("codepage", "Valid values are between 0 and 65535, inclusive.");
            if (codepage == 12000 || codepage == 12001 || codepage == 65000) Kernel.Refuse("the encoding " + codepage, "UTF-8, UTF-16, ASCII and Latin-1 are modelled.");
            throw new NotSupportedException("No data is available for encoding " + codepage + ". For information on defining a custom encoding, see the documentation for the Encoding.RegisterProvider method.");
        }
        public static Encoding Encoding_GetEncoding(string name)
        {
            Kernel.Need(name, "name");
            switch (name.ToLowerInvariant()) { case "utf-8": return Encoding.UTF8; case "utf-16": case "unicode": case "utf-16le": return Encoding.Unicode; case "utf-16be": return Encoding.BigEndianUnicode; case "us-ascii": case "ascii": return Encoding.ASCII; case "iso-8859-1": case "latin1": return Encoding.Latin1; case "": case "utf8": case "x": case "windows-1252": break; default: Kernel.Refuse("Encoding.GetEncoding(\"" + name + "\")", "utf-8, utf-16, utf-16be, us-ascii and iso-8859-1 are known."); break; }
            throw new ArgumentException("'" + name + "' is not a supported encoding name. For information on defining a custom encoding, see the documentation for the Encoding.RegisterProvider method.", "name");
        }
    }
}
