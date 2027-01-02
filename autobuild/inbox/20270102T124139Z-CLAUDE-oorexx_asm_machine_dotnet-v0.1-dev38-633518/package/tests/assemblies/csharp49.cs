using System;
class P { static bool Has<T>(object o) { return o is T; } static void Main() { Console.WriteLine("asked"); Console.WriteLine(Has<ISpanFormattable>(5)); } }
