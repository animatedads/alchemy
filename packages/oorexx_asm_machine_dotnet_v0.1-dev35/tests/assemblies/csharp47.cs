using System;
class Chain<T> { public Chain<Chain<T>> Wrap() { return new Chain<Chain<T>>(); } }
class P { static void Deep<T>(int n, T v) { if (n > 0) Deep(n - 1, new[] { v }); else Console.WriteLine(typeof(T)); } static void Main() { Deep(3, 1); } }
