// throws InvalidCastException
// then prints 1
using System;
using System.Linq;
string[] a = { "a", "bb" };
string[] b = (string[]) a.Where(x => x.Length > 1);
Console.WriteLine(b.Length);
