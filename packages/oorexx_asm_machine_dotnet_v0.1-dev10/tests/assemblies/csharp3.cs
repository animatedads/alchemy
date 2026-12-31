using System;
class Program
{
    static int Main(string[] args)
    {
        Console.Write("arguments: ");
        Console.WriteLine(args.Length);
        int total = 0;
        foreach (string a in args) { Console.WriteLine(string.Concat("[", a, "]")); total += a.Length; }
        if (args.Length > 0 && args[0] == "crash") { int zero = args.Length - args.Length; Console.WriteLine(10 / zero); }
        return total;
    }
}
