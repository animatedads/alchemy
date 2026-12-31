// csharp20.cs - where System.Type and System.Enum end in 0.1-dev13: each case is asked for by the first argument.
// Some are refused by name (tests/test_image.rex says which); the others print what the .NET runtime prints.
// Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
using System.Collections.Generic;
enum Kind { A = 1, Bee = 2 }
enum Small : short { One = 1 }
enum Sharp { S = 1 }
class Program
{
    static void Main(string[] args)
    {
        string what = args.Length > 0 ? args[0] : "";
        Console.WriteLine("asked: " + what);
        Kind k; Sharp s;
        if (what == "fullname") Console.WriteLine(typeof(List<Kind>).FullName);
        if (what == "genericname") Console.WriteLine(typeof(List<Kind>).Name + " " + typeof(List<Kind>));
        if (what == "guidvalue") Console.WriteLine(typeof(Guid).IsValueType);
        if (what == "guidname") Console.WriteLine(typeof(Guid).Name + " " + typeof(Guid).FullName + " " + typeof(Guid).Namespace);
        if (what == "hash16") Console.WriteLine(Small.One.GetHashCode());
        if (what == "hash32") Console.WriteLine(Kind.Bee.GetHashCode());
        if (what == "fold") Console.WriteLine(Enum.TryParse("\u017F", true, out s));
        if (what == "foldexact") Console.WriteLine(Enum.TryParse("\u017F", false, out s) + " " + Enum.TryParse("s", true, out s) + " " + s);
        if (what == "foldlong") { try { Console.WriteLine(Enum.Parse(typeof(Kind), "\u00C9\u00C9,a", true)); } catch (Exception e) { Console.WriteLine(e.Message); } }
        if (what == "values") foreach (Kind v in Enum.GetValues(typeof(Kind))) Console.WriteLine(v);
        if (what == "valuesgeneric") foreach (Kind v in Enum.GetValues<Kind>()) Console.WriteLine(v);
        if (what == "assignable") Console.WriteLine(typeof(object).IsAssignableFrom(typeof(string)));
        if (what == "samename") Console.WriteLine(Enum.TryParse("bee", true, out k) + " " + k + " " + Enum.IsDefined(typeof(Kind), "bee") + " " + Enum.GetName(typeof(Kind), 2) + " " + k.GetType().Name + " " + typeof(Kind).IsEnum);
        Console.WriteLine("done");
    }
}
