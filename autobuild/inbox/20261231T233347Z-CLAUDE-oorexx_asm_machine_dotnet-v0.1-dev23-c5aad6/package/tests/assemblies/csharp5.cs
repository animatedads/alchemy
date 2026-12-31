using System;
class MyError : Exception
{
    public readonly int Code;
    public MyError(string m, int code) : base(m) { Code = code; }
}
class Quiet : InvalidOperationException { }
class Program
{
    static int depth;
    static int Div(int a, int b) { return a / b; }
    static void Deep(int n)
    {
        try { if (n == 0) throw new MyError("bottom", 7); Deep(n - 1); }
        finally { depth++; }
    }
    static string Kind(int k)
    {
        try
        {
            try
            {
                switch (k)
                {
                    case 0: return "none";
                    case 1: Div(1, 0); break;
                    case 2: throw new ArgumentNullException("thing");
                    case 3: { int[] a = new int[2]; a[k] = 1; break; }
                    case 4: { object o = "text"; int n = (int)o; break; }
                    case 5: { string s = null; return s.Length.ToString(); }
                    case 6: throw new Quiet();
                    case 7: return int.Parse("12x").ToString();
                    case 8: { int big = int.MaxValue; return checked(big + k).ToString(); }
                    case 9: throw new InvalidOperationException("mine", new Exception("inner one"));
                    case 10: throw new Exception();
                    case 11: return int.Parse(null).ToString();
                    case 12: throw new ArgumentException("bad value", "p");
                    case 13: throw new NotSupportedException();
                    case 14: throw new ArgumentOutOfRangeException("index");
                    case 15: return int.Parse("99999999999").ToString();
                    case 16: throw new NotImplementedException();
                    case 17: throw new FormatException();
                }
                return "fell through";
            }
            catch (ArithmeticException e) { return "arithmetic: " + e.Message; }
            catch (ArgumentException e) { return "argument: " + e.Message; }
            finally { Console.Write("[f" + k + "]"); }
        }
        catch (InvalidOperationException e)
        {
            return "invalid: " + e.Message + (e.InnerException == null ? "" : " <- " + e.InnerException.Message);
        }
        catch (Exception e) { return "other: " + e.Message; }
    }
    static int Main()
    {
        for (int k = 0; k <= 17; k++) Console.WriteLine(Kind(k));
        try { Deep(5); }
        catch (MyError e) { Console.WriteLine(e.Message + " " + e.Code + " after " + depth + " finally blocks"); }
        try
        {
            try { throw new MyError("first", 1); }
            catch (MyError e) when (e.Code == 2) { Console.WriteLine("filtered"); }
            catch (MyError) { Console.WriteLine("caught, throwing on"); throw; }
            finally { Console.WriteLine("inner finally"); }
        }
        catch (Exception e) { Console.WriteLine("outer got " + e.Message + ", is MyError: " + (e is MyError)); }
        int r = 0;
        for (int i = 0; i < 3; i++)
        {
            try { if (i == 1) continue; r += 10; }
            finally { r += 1; }
        }
        Console.WriteLine(r);
        try { throw null; } catch (NullReferenceException e) { Console.WriteLine("null thrown: " + e.Message); }
        try { Console.WriteLine("before"); throw new MyError("at the end", 3); }
        finally { Console.WriteLine("last finally"); }
    }
}
