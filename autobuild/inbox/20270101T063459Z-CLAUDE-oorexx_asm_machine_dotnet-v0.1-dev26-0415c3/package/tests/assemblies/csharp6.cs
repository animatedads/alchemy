using System;
using System.Collections.Generic;
enum Colour { Red, Green = 5, Blue }
struct Point
{
    public int X, Y;
    public Point(int x, int y) { X = x; Y = y; }
    public int Sum() { return X + Y; }
    public void Move(int dx) { X += dx; }
    public override string ToString() { return "(" + X + "," + Y + ")"; }
}
class Program
{
    static Point Twice(Point p) { p.X *= 2; p.Y *= 2; return p; }
    static void Grow(ref Point p) { p.Move(100); }
    static void Main()
    {
        List<int> nums = new List<int>();
        for (int i = 1; i <= 6; i++) nums.Add(i * i);
        nums[2] = 100; nums.RemoveAt(0); nums.Insert(1, 7);
        int total = 0;
        foreach (int n in nums) total += n;
        Console.WriteLine(nums.Count + " numbers, total " + total + ", has 7: " + nums.Contains(7) + ", at " + nums.IndexOf(25));
        List<string> words = new List<string> { "pear", "apple", "fig" };
        words.Sort();
        foreach (string w in words) Console.Write(w + " ");
        Console.WriteLine();
        Dictionary<string, int> ages = new Dictionary<string, int>();
        ages["tom"] = 50; ages.Add("ann", 31); ages["tom"] = 51;
        int age;
        Console.WriteLine(ages.Count + " " + ages["tom"] + " " + ages.ContainsKey("bob") + " " + ages.TryGetValue("ann", out age) + " " + age);
        foreach (KeyValuePair<string, int> kv in ages) Console.WriteLine(kv.Key + "=" + kv.Value);
        try { Console.WriteLine(ages["nobody"]); }
        catch (KeyNotFoundException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(nums[99]); }
        catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); }
        Point p = new Point(3, 4);
        Point q = Twice(p);
        Grow(ref p);
        Console.WriteLine(p.Sum() + " " + q.Sum() + " " + p + " " + q);
        Point[] ps = new Point[2];
        ps[1].X = 9; ps[0] = q;
        Console.WriteLine(ps[0].X + ps[1].X);
        Colour c = Colour.Green;
        Console.WriteLine((int)c + " " + (c == Colour.Green) + " " + (int)(c + 1));
        Console.WriteLine($"{nums.Count} items, first {nums[0]}, {words[0]}!");
        Console.WriteLine(string.Format("{0}-{1}-{0}", "a", 12));
        try { nums.Insert(99, 1); } catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); }
        try { nums.RemoveAt(-1); } catch (ArgumentOutOfRangeException e) { Console.WriteLine(e.Message); }
        try { ages.Add("tom", 1); } catch (ArgumentException e) { Console.WriteLine(e.Message); }
        try { foreach (int n in nums) nums.Add(n); } catch (InvalidOperationException e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(string.Format("{0} {2}", 1, 2)); } catch (FormatException e) { Console.WriteLine(e.Message); }
        Dictionary<int, string> names = new Dictionary<int, string>();
        for (int i = 0; i < 5; i++) names[i * 10] = "n" + i;
        names.Remove(10); names.Remove(30); names[77] = "new"; names[88] = "newer"; names[99] = "newest";
        foreach (KeyValuePair<int, string> kv in names) Console.Write(kv.Key + ":" + kv.Value + " ");
        Console.WriteLine(names.Count + " " + names.Remove(1234));
        try { Console.WriteLine(names[5]); } catch (KeyNotFoundException e) { Console.WriteLine(e.Message); }
        int[] arr = nums.ToArray(); nums.Clear();
        Console.WriteLine(arr.Length + " " + nums.Count + " " + nums.Remove(3));
        List<int> order = new List<int> { 5, -3, 12, 0, 5 }; order.Sort(); order.Reverse();
        foreach (int n in order) Console.Write(n + " ");
        Console.WriteLine($"{{braces}} {true} {'c'} {12345678901L} {(string)null}|");
    }
}
