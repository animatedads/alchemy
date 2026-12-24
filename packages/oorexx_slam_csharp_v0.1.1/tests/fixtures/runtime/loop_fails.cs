// throws IndexOutOfRangeException
// then prints 6
using System;
int[] a = { 1, 2, 3 };
int sum = 0;
for (int i = 0; i <= a.Length; i++) { sum += a[i]; }
Console.WriteLine(sum);
