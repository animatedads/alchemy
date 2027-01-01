// csharp13.cs - the functions of Math and MathF that have no exact result (0.1-dev9).
// Without an argument: every line is one that the .NET runtimes 8, 9, 10 and 11 print alike on Linux x64, and where
// what they print is the correctly rounded result (csharp13.expected).
// With the argument "beside": four calls where the runtime on Linux x64 (glibc 2.39) prints the float beside the
// correctly rounded one (csharp13.linux is what it printed; csharp13.rounded is the correctly rounded result).  Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
class P
{
    static void Show(string what, double v) { Console.WriteLine(what + " = " + v + " (" + BitConverter.DoubleToInt64Bits(v).ToString("X16") + ")"); }
    static void ShowF(string what, float v) { Console.WriteLine(what + " = " + v + " (" + BitConverter.SingleToInt32Bits(v).ToString("X8") + ")"); }
    static void Main(string[] args)
    {
        double inf = double.PositiveInfinity, nan = double.NaN, negZero = -0.0;
        if (args.Length > 0 && args[0] == "beside")
        {
            Show("Cbrt(27)", Math.Cbrt(27)); Show("Cbrt(2)", Math.Cbrt(2)); Show("Acosh(2)", Math.Acosh(2)); Show("Atanh(0.5)", Math.Atanh(0.5));
            return;
        }
        Show("Pow(2,10)", Math.Pow(2, 10)); Show("Pow(2,0.5)", Math.Pow(2, 0.5)); Show("Pow(10,-2)", Math.Pow(10, -2));
        Show("Pow(1.5,2.5)", Math.Pow(1.5, 2.5)); Show("Pow(-8,1/3)", Math.Pow(-8, 1.0 / 3)); Show("Pow(-2,3)", Math.Pow(-2, 3));
        Show("Pow(0,0)", Math.Pow(0, 0)); Show("Pow(9,0.5)", Math.Pow(9, 0.5)); Show("Pow(2,1024)", Math.Pow(2, 1024));
        Show("Pow(2,-1074)", Math.Pow(2, -1074)); Show("Pow(2,-1075)", Math.Pow(2, -1075)); Show("Pow(1.0000001,1e9)", Math.Pow(1.0000001, 1e9));
        Show("Pow(NaN,0)", Math.Pow(nan, 0)); Show("Pow(1,NaN)", Math.Pow(1, nan)); Show("Pow(-1,inf)", Math.Pow(-1, inf)); Show("Pow(-0,-3)", Math.Pow(negZero, -3));
        Show("Pow(134217729,2)", Math.Pow(134217729, 2)); Show("Pow(0.1,3)", Math.Pow(0.1, 3)); Show("Pow(4,1.5)", Math.Pow(4, 1.5));
        Show("Exp(1)", Math.Exp(1)); Show("Exp(0)", Math.Exp(0)); Show("Exp(-1)", Math.Exp(-1)); Show("Exp(709)", Math.Exp(709));
        Show("Exp(710)", Math.Exp(710)); Show("Exp(-745)", Math.Exp(-745)); Show("Exp(-746)", Math.Exp(-746)); Show("Exp(0.5)", Math.Exp(0.5));
        Show("Log(E)", Math.Log(Math.E)); Show("Log(10)", Math.Log(10)); Show("Log(0)", Math.Log(0)); Show("Log(-1)", Math.Log(-1)); Show("Log(1)", Math.Log(1));
        Show("Log(8,2)", Math.Log(8, 2)); Show("Log(100,10)", Math.Log(100, 10)); Show("Log(5,1)", Math.Log(5, 1)); Show("Log(1,0)", Math.Log(1, 0)); Show("Log(2,0)", Math.Log(2, 0));
        Show("Log10(1000)", Math.Log10(1000)); Show("Log10(2)", Math.Log10(2)); Show("Log2(1024)", Math.Log2(1024)); Show("Log2(10)", Math.Log2(10));
        Show("Sin(0)", Math.Sin(0)); Show("Sin(PI)", Math.Sin(Math.PI)); Show("Sin(PI/2)", Math.Sin(Math.PI / 2)); Show("Sin(1)", Math.Sin(1));
        Show("Sin(1e22)", Math.Sin(1e22)); Show("Sin(-0)", Math.Sin(negZero)); Show("Sin(inf)", Math.Sin(inf));
        Show("Cos(PI)", Math.Cos(Math.PI)); Show("Cos(1)", Math.Cos(1)); Show("Cos(1e300)", Math.Cos(1e300)); Show("Cos(PI/2)", Math.Cos(Math.PI / 2));
        Show("Tan(PI/4)", Math.Tan(Math.PI / 4)); Show("Tan(1)", Math.Tan(1)); Show("Tan(1e10)", Math.Tan(1e10));
        Show("Asin(1)", Math.Asin(1)); Show("Asin(0.5)", Math.Asin(0.5)); Show("Asin(2)", Math.Asin(2)); Show("Acos(-1)", Math.Acos(-1)); Show("Acos(0.5)", Math.Acos(0.5)); Show("Acos(1)", Math.Acos(1));
        Show("Atan(1)", Math.Atan(1)); Show("Atan(inf)", Math.Atan(inf)); Show("Atan(-1e300)", Math.Atan(-1e300));
        Show("Atan2(1,1)", Math.Atan2(1, 1)); Show("Atan2(-1,-1)", Math.Atan2(-1, -1)); Show("Atan2(0,-1)", Math.Atan2(0, -1)); Show("Atan2(-0,-1)", Math.Atan2(negZero, -1));
        Show("Atan2(inf,inf)", Math.Atan2(inf, inf)); Show("Atan2(3,4)", Math.Atan2(3, 4));
        Show("Sinh(1)", Math.Sinh(1)); Show("Cosh(1)", Math.Cosh(1)); Show("Tanh(1)", Math.Tanh(1)); Show("Tanh(30)", Math.Tanh(30));
        Show("Asinh(1)", Math.Asinh(1)); Show("Acosh(1.5)", Math.Acosh(1.5)); Show("Acosh(0.5)", Math.Acosh(0.5)); Show("Atanh(0.25)", Math.Atanh(0.25)); Show("Atanh(1)", Math.Atanh(1));
        Show("Cbrt(-8)", Math.Cbrt(-8)); Show("Cbrt(1000)", Math.Cbrt(1000)); Show("Cbrt(0.5)", Math.Cbrt(0.5));
        // what programs do with them
        Show("1000 at 5% a year for 10 years, monthly", 1000 * Math.Pow(1 + 0.05 / 12, 12 * 10));
        Show("the long side of 3 and 4", Math.Sqrt(Math.Pow(3, 2) + Math.Pow(4, 2)));
        Show("the sine of 30 degrees", Math.Sin(30 * Math.PI / 180));
        Show("half the power in decibels", 10 * Math.Log10(0.5));
        Show("bits for a million", Math.Ceiling(Math.Log2(1000000)));
        Show("the half-life after 3 periods", Math.Exp(-3 * Math.Log(2)));
        Console.WriteLine(Math.Pow(2, 0.5).ToString("F4") + " " + Math.Exp(1).ToString("N3") + " " + Math.Round(Math.Sin(1) * 1000));
        ShowF("MathF.Sin(1)", MathF.Sin(1f)); ShowF("MathF.Cos(1)", MathF.Cos(1f)); ShowF("MathF.Pow(2,0.5)", MathF.Pow(2f, 0.5f)); ShowF("MathF.Exp(1)", MathF.Exp(1f));
        ShowF("MathF.Log(10)", MathF.Log(10f)); ShowF("MathF.Sqrt(2)", MathF.Sqrt(2f)); ShowF("MathF.Atan2(1,-1)", MathF.Atan2(1f, -1f)); ShowF("MathF.Cbrt(27)", MathF.Cbrt(27f));
        ShowF("MathF.Log2(8)", MathF.Log2(8f)); ShowF("MathF.Tanh(0.5)", MathF.Tanh(0.5f)); ShowF("MathF.Floor(-2.5)", MathF.Floor(-2.5f)); ShowF("MathF.Pow(3,4)", MathF.Pow(3f, 4f));
        Console.WriteLine(BitConverter.Int64BitsToDouble(0x400921FB54442D18) + " " + BitConverter.Int32BitsToSingle(0x3F800000));
        try { Console.WriteLine(Math.Sign(nan)); }
        catch (ArithmeticException e) { Console.WriteLine("ArithmeticException: " + e.Message); }
    }
}
