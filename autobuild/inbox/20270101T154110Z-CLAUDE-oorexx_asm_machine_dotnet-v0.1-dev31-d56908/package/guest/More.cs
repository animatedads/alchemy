// More.cs - Lazy<T>, Random with a seed, Stopwatch and FormattableString for the .NET chip (dev26).
// Every text and number was measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp68.cs, csharp70.cs).
// Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
using System.Collections.Generic;
using System.Threading;
using Alchemy;
namespace System
{
    public class EventArgs { public static readonly EventArgs Empty = new EventArgs(); }      // dev28
    public class Lazy<T>
    {
        Func<T> make; T value; bool made, busy; readonly int mode; Exception failed;
        public Lazy() : this(null, 2, false) { }
        public Lazy(T value) : this(null, 2, false) { this.value = value; made = true; }
        public Lazy(Func<T> valueFactory) : this(valueFactory, 2, true) { }
        public Lazy(bool isThreadSafe) : this(null, isThreadSafe ? 2 : 0, false) { }
        public Lazy(LazyThreadSafetyMode mode) : this(null, (int)mode, false) { }
        public Lazy(Func<T> valueFactory, bool isThreadSafe) : this(valueFactory, isThreadSafe ? 2 : 0, true) { }
        public Lazy(Func<T> valueFactory, LazyThreadSafetyMode mode) : this(valueFactory, (int)mode, true) { }
        Lazy(Func<T> f, int m, bool given) { if (given) Kernel.Need(f, "valueFactory"); if (m < 0 || m > 2) throw new ArgumentOutOfRangeException("mode", "The mode argument specifies an invalid value."); make = f; mode = m; }
        public bool IsValueCreated { get { return made; } }
        public T Value { get { return made ? value : Create(); } }
        T Create()
        {
            if (failed != null) throw failed;
            T v;
            if (make == null)
            {
                v = Kernel.Fresh<T>();
            }
            else if (mode == 1) v = make();            // PublicationOnly: a failure is forgotten
            else
            {
                if (busy) throw new InvalidOperationException("ValueFactory attempted to access the Value property of this instance.");
                busy = true;
                try { v = make(); } catch (Exception e) { failed = e; throw; }
            }
            if (!made) { value = v; made = true; make = null; }
            return value;
        }
        public override string ToString() { return made ? value.ToString() : "Value is not created."; }
    }
    // With a seed: the subtractive generator of Knuth (Seminumerical Algorithms, 3.2.2) as .NET has it.  Without one the numbers
    // of .NET are different in every run; here each such object gets the next seed, so a run can be repeated.
    public class Random
    {
        static int next = 20270101; static Random shared;
        readonly int[] line = new int[56]; int a, b;
        public static Random Shared { get { if (shared == null) shared = new Random(); return shared; } }
        public Random() : this(next++) { }
        public Random(int Seed)
        {
            int s = 161803398 - (Seed == int.MinValue ? int.MaxValue : Math.Abs(Seed)), k = 1, at = 0;
            line[55] = s;
            for (int i = 1; i < 55; i++) { if ((at += 21) >= 55) at -= 55; line[at] = k; k = s - k; if (k < 0) k += int.MaxValue; s = line[at]; }
            for (int j = 1; j < 5; j++) for (int i = 1; i < 56; i++) { int n = i + 30; if (n >= 55) n -= 55; line[i] -= line[1 + n]; if (line[i] < 0) line[i] += int.MaxValue; }
            b = 21;
        }
        int Draw()
        {
            if (++a >= 56) a = 1; if (++b >= 56) b = 1;
            int r = line[a] - line[b]; if (r == int.MaxValue) r--; if (r < 0) r += int.MaxValue;
            line[a] = r; return r;
        }
        static void Order(bool wrong) { if (wrong) throw new ArgumentOutOfRangeException("minValue", "'minValue' cannot be greater than maxValue."); }
        protected virtual double Sample() { return Draw() * (1.0 / int.MaxValue); }
        public virtual int Next() { return Draw(); }
        public virtual int Next(int maxValue) { if (maxValue < 0) throw Kernel.Negative("maxValue", maxValue); return (int)(Sample() * maxValue); }
        public virtual int Next(int minValue, int maxValue)
        {
            Order(minValue > maxValue); long range = (long)maxValue - minValue;
            if (range <= int.MaxValue) return (int)(Sample() * range) + minValue;
            int r = Draw(); if (Draw() % 2 == 0) r = -r;
            double d = r; d += int.MaxValue - 1; d /= 2 * (uint)int.MaxValue - 1;
            return (int)((long)(d * range) + minValue);
        }
        ulong Long() { return (uint)Next(1 << 22) | ((ulong)(uint)Next(1 << 22) << 22) | ((ulong)(uint)Next(1 << 20) << 44); }
        public virtual long NextInt64() { while (true) { ulong r = Long() >> 1; if (r != long.MaxValue) return (long)r; } }
        public virtual long NextInt64(long maxValue) { if (maxValue < 0) throw new ArgumentOutOfRangeException("maxValue", maxValue, "maxValue ('" + maxValue + "') must be a non-negative value."); return NextInt64(0, maxValue); }
        public virtual long NextInt64(long minValue, long maxValue)
        {
            Order(minValue > maxValue); ulong range = (ulong)(maxValue - minValue);
            if (range <= 1) return minValue;
            int bits = 0; for (ulong x = range - 1; x != 0; x >>= 1) bits++;
            while (true) { ulong r = Long() >> (64 - bits); if (r < range) return (long)r + minValue; }
        }
        public virtual float NextSingle() { while (true) { float f = (float)Sample(); if (f < 1.0f) return f; } }
        public virtual double NextDouble() { return Sample(); }
        public virtual void NextBytes(byte[] buffer) { Kernel.Need(buffer, "buffer"); for (int i = 0; i < buffer.Length; i++) buffer[i] = (byte)Draw(); }
        public void Shuffle<T>(T[] values) { Kernel.Need(values, "values"); int n = values.Length; for (int i = 0; i < n - 1; i++) { int j = Next(i, n); if (j != i) { T t = values[i]; values[i] = values[j]; values[j] = t; } } }
        public T[] GetItems<T>(T[] choices, int length) { Kernel.Need(choices, "choices"); if (length < 0) throw Kernel.Negative("length", length); if (choices.Length == 0) throw new ArgumentException("Span may not be empty.", "choices"); var r = new T[length]; for (int i = 0; i < length; i++) r[i] = choices[Next(choices.Length)]; return r; }
    }
    public abstract class FormattableString : IFormattable
    {
        public abstract string Format { get; } public abstract object[] GetArguments(); public abstract int ArgumentCount { get; } public abstract object GetArgument(int index);
        public abstract string ToString(IFormatProvider formatProvider);
        string IFormattable.ToString(string ignored, IFormatProvider formatProvider) { return ToString(formatProvider); }
        public static string Invariant(FormattableString formattable) { Kernel.Need(formattable, "formattable"); return formattable.ToString(Globalization.CultureInfo.InvariantCulture); }
        public static string CurrentCulture(FormattableString formattable) { Kernel.Need(formattable, "formattable"); return formattable.ToString(Globalization.CultureInfo.CurrentCulture); }
        public override string ToString() { return ToString(Globalization.CultureInfo.CurrentCulture); }
    }
}
namespace System.Runtime.CompilerServices
{
    public static class FormattableStringFactory
    {
        public static FormattableString Create(string format, params object[] arguments) { Kernel.Need(format, "format"); Kernel.Need(arguments, "arguments"); return new Concrete(format, arguments); }
        sealed class Concrete : FormattableString
        {
            readonly string format; readonly object[] args; public Concrete(string f, object[] a) { format = f; args = a; }
            public override string Format { get { return format; } } public override object[] GetArguments() { return args; } public override int ArgumentCount { get { return args.Length; } } public override object GetArgument(int index) { return args[index]; }
            public override string ToString(IFormatProvider formatProvider) { return Kernel.Format(formatProvider, format, args); }
        }
    }
}
namespace System.Diagnostics
{
    // The clock of the machine, which moves on by one millisecond at every reading (CilDateTime.cls)
    public class Stopwatch
    {
        public static readonly long Frequency = 1000000000; public static readonly bool IsHighResolution = true;
        long sum, from; bool running;
        public static long GetTimestamp() { return DateTime.UtcNow.Ticks * 100; }
        public static TimeSpan GetElapsedTime(long startingTimestamp) { return GetElapsedTime(startingTimestamp, GetTimestamp()); }
        public static TimeSpan GetElapsedTime(long startingTimestamp, long endingTimestamp) { return new TimeSpan((endingTimestamp - startingTimestamp) / 100); }
        public static Stopwatch StartNew() { var s = new Stopwatch(); s.Start(); return s; }
        public void Start() { if (!running) { from = GetTimestamp(); running = true; } }
        public void Stop() { if (running) { sum += GetTimestamp() - from; running = false; } }
        public void Reset() { sum = 0; running = false; from = 0; }
        public void Restart() { sum = 0; from = GetTimestamp(); running = true; }
        public bool IsRunning { get { return running; } }
        public long ElapsedTicks { get { return running ? sum + GetTimestamp() - from : sum; } }
        public long ElapsedMilliseconds { get { return ElapsedTicks / 1000000; } }
        public TimeSpan Elapsed { get { return new TimeSpan(ElapsedTicks / 100); } }
        public override string ToString() { return Elapsed.ToString(); }
    }
}
