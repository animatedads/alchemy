// throws ArgumentOutOfRangeException
// then prints 5
using System;
using System.Collections.Generic;
List<int> xs = new List<int> { 2, 3 };
int sum = 0;
for (int i = 0; i <= xs.Count; i++) sum += xs[i];
Console.WriteLine(sum);
