// csharp11.cs - casts of a double or a float to an integer that cannot hold it.  The result depends on the version
// of the .NET runtime (and before .NET 9 on the processor), so this program has one .expected file for each.
// Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
class Program
{
    static void Row(double q)
    {
        Console.WriteLine(q + ": " + (int)q + " " + (uint)q + " " + (long)q + " " + (ulong)q + " " + (byte)q + " " + (sbyte)q + " " + (short)q + " " + (ushort)q + " " + (int)(char)q + " " + (nint)q + " " + (nuint)q);
    }
    static void RowF(float q)
    {
        Console.WriteLine(q + "f: " + (int)q + " " + (uint)q + " " + (long)q + " " + (ulong)q + " " + (byte)q + " " + (sbyte)q + " " + (short)q + " " + (ushort)q + " " + (int)(char)q);
    }
    static void Main()
    {
        double[] ds = { 0.5, -0.5, -0.9, -1.0, -3.99, 127.9, 128.0, -128.9, -129.0, 255.9, 256.0, 300.7, 32767.9, 32768.0, -32768.9, -32769.0, 65535.9, 65536.0, 70000.2,
            2147483647.9, 2147483648.0, -2147483648.9, -2147483649.0, 4294967295.9, 4294967296.0, 3e9, -3e9, 1e10, -1e10, 1e18, -1e18,
            9223372036854775807.0, 9223372036854777856.0, -9223372036854775808.0, -9223372036854777856.0, 1.8e19, 1.8446744073709550e19, 1.8446744073709552e19, 2e19, -2e19, 1e50, -1e50,
            double.MaxValue, double.MinValue, double.PositiveInfinity, double.NegativeInfinity, double.NaN, -double.NaN, 4.9e-324, 9007199254740993.0, 123456789012.7 };
        foreach (double d in ds) Row(d);
        float[] fs = { 0.5f, -3.99f, 300.7f, -129f, 70000.2f, 2147483648f, -2147483904f, 4294967296f, 3e9f, -3e9f, 1e18f, 9.223372e18f, 1.8e19f, 1e30f, -1e30f, float.MaxValue, float.PositiveInfinity, float.NegativeInfinity, float.NaN };
        foreach (float f in fs) RowF(f);
    }
}
