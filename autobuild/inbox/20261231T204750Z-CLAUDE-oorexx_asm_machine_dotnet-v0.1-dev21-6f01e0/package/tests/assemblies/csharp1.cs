using System;
class Program
{
    static int Gcd(int a, int b) { while (b != 0) { int t = a % b; a = b; b = t; } return a; }
    static long Fib(int n) { long a = 0, b = 1; for (int i = 0; i < n; i++) { long t = a + b; a = b; b = t; } return a; }
    static void Main()
    {
        Console.WriteLine("gcd " + "of 1071 and 462");
        Console.WriteLine(Gcd(1071, 462));
        Console.WriteLine(Fib(80));
        int[] a = new int[10];
        for (int i = 0; i < a.Length; i++) a[i] = i * i;
        int s = 0;
        foreach (int x in a) s += x;
        Console.WriteLine(s);
        uint u = 4000000000; u += 500000000;
        Console.WriteLine(u);
        Console.WriteLine(s > 100 ? "big" : "small");
        Console.WriteLine((char)('a' + 2));
        Console.WriteLine(s % 7 == 5);
    }
}
