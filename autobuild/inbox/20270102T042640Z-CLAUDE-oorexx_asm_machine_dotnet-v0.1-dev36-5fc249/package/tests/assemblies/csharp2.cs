using System;
static class Sorts
{
    public static void Swap(ref int a, ref int b) { int t = a; a = b; b = t; }
    public static void Bubble(int[] v)
    {
        for (int i = 0; i < v.Length - 1; i++)
            for (int j = 0; j < v.Length - 1 - i; j++)
                if (v[j] > v[j + 1]) Swap(ref v[j], ref v[j + 1]);
    }
}
class Program
{
    static int Ackermann(int m, int n) { return m == 0 ? n + 1 : (n == 0 ? Ackermann(m - 1, 1) : Ackermann(m - 1, Ackermann(m, n - 1))); }
    static string Name(int k)
    {
        switch (k) { case 0: return "zero"; case 1: return "one"; case 2: return "two"; case 5: return "five"; default: return "many"; }
    }
    static uint Rotl(uint x, int r) { return (x << r) | (x >> (32 - r)); }
    static ulong Hash(string s)
    {
        ulong h = 14695981039346656037UL;
        for (int i = 0; i < s.Length; i++) { h ^= s[i]; h *= 1099511628211UL; }
        return h;
    }
    static int Main()
    {
        int x = 5, y = 9;
        Sorts.Swap(ref x, ref y);
        Console.WriteLine(x * 10 + y);
        Console.WriteLine(Ackermann(2, 3));
        for (int k = 0; k < 7; k++) { Console.Write(Name(k)); Console.Write(' '); }
        Console.WriteLine();
        Console.WriteLine(Rotl(0x80000001u, 4));
        long big = long.MaxValue; big = unchecked(big + 2);
        Console.WriteLine(big);
        int seventy = 70000; Console.WriteLine((short)seventy);
        int ones = -1; Console.WriteLine((byte)(ones & 0x1FF));
        bool[] flags = new bool[8]; flags[3] = true;
        int count = 0; for (int i = 0; i < flags.Length; i++) if (!flags[i]) count++;
        Console.WriteLine(count);
        long[] powers = new long[40]; powers[0] = 1;
        for (int i = 1; i < 40; i++) powers[i] = powers[i - 1] * 3;
        Console.WriteLine(powers[39]);
        Console.WriteLine(-17 / 5); Console.WriteLine(-17 % 5); Console.WriteLine(-17 >> 2); int neg = -17; Console.WriteLine((uint)neg >> 2);
        string line = Console.ReadLine();
        Console.WriteLine(line == null ? "no input" : string.Concat("read ", line));
        Console.WriteLine(int.Parse("  -123 ") + 23);
        int[] v = { 9, 3, 7, 1, 8, 2 };
        Sorts.Bubble(v);
        foreach (int e in v) { Console.Write(e); Console.Write(' '); }
        Console.WriteLine();
        Console.WriteLine(Hash("alchemy"));
        return 3;
    }
}
