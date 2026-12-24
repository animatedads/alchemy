// throws InvalidCastException
// then prints 2
using System;
using System.Collections.Generic;
using System.Linq;
int[] a = { 1, 1, 2 };
HashSet<int> s = (HashSet<int>) a.Distinct();
Console.WriteLine(s.Count);
