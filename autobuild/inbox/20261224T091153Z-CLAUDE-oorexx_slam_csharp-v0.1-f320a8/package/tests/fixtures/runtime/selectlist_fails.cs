// throws InvalidCastException
// then prints 3 6
using System;
using System.Collections.Generic;
using System.Linq;
List<int> xs = new List<int> { 1, 2 };
List<int> ys = (List<int>) xs.Select(x => x * 3);
Console.WriteLine(string.Join(" ", ys));
