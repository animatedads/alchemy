// csharp21.cs - 0.1-dev14: foreach over a System.Array (Enum.GetValues), GetHashCode of an int16 enum, and
// Type.IsAssignableFrom, IsSubclassOf, IsInstanceOfType.  With an argument: the two cases that are refused by name.
// Architecture: Tom Dyer.  Written by Claude (Sonnet 5.6).
using System;
using System.Collections;
using System.Collections.Generic;
enum Colour { Red, Green, Blue }
enum S16 : short { Lo = short.MinValue, M2 = -2, M = -1, Z = 0, P = 1, K = 1000, Hi = short.MaxValue }
enum B8 : byte { One = 1, Top = 200 }
interface IA { }
interface IB : IA { }
class Animal : IB { }
class Dog : Animal { }
class Oops : ArgumentException { }
struct Pt : IA { public int X; }
class Program
{
    static void Fail(Exception e) { Console.WriteLine("! " + e.GetType().Name + " | " + e.Message); }
    static void Cur(IEnumerator e) { try { Console.WriteLine(e.Current); } catch (InvalidOperationException x) { Fail(x); } }
    static void Main(string[] args)
    {
        if (args.Length > 0) Console.WriteLine("asked: " + args[0]);
        if (args.Length > 0 && args[0] == "arrays") Console.WriteLine(typeof(int[]).IsAssignableFrom(typeof(uint[])));
        if (args.Length > 0 && args[0] == "unknown") Console.WriteLine(typeof(Guid).IsInstanceOfType("x"));
        foreach (S16 v in Enum.GetValues(typeof(S16))) Console.WriteLine((short)v + " " + v + " " + v.GetHashCode());
        foreach (Colour c in Enum.GetValues(typeof(Colour))) Console.WriteLine(c);
        foreach (B8 c in Enum.GetValues(typeof(B8))) Console.WriteLine(c + " " + (byte)c);
        Array a = Enum.GetValues(typeof(Colour));
        IEnumerator e = a.GetEnumerator();
        Console.WriteLine(e.GetType().FullName + " " + (e is IDisposable) + " " + (e is ICloneable) + " " + (e is IEnumerator) + " " + e);
        Cur(e);
        while (e.MoveNext()) Console.WriteLine(e.Current + " " + e.Current.GetType().Name);
        Cur(e); Console.WriteLine(e.MoveNext()); Cur(e);
        e.Reset(); Cur(e); e.MoveNext(); Cur(e);
        Console.WriteLine(object.ReferenceEquals(e.Current, e.Current) + " " + object.ReferenceEquals(a.GetEnumerator(), a.GetEnumerator()) + " " + e.Equals(e));
        IEnumerator e2 = a.GetEnumerator(); ((Colour[])a)[0] = Colour.Blue;
        e2.MoveNext(); Console.WriteLine(e2.Current);
        Array ints = new int[] { 5, 6 }; foreach (object o in ints) Console.WriteLine(o.GetType().Name + " " + o);
        Array empty = new int[0]; IEnumerator e3 = empty.GetEnumerator(); Console.WriteLine(e3.MoveNext()); Cur(e3);
        Array strs = new string[] { "a", null }; foreach (object o in strs) Console.WriteLine(o == null ? "nul" : o.GetType().Name + " " + o);
        Array bs = new bool[] { true, false }; foreach (bool o in bs) Console.WriteLine(o);
        Array cs = new char[] { 'q' }; foreach (object o in cs) Console.WriteLine(o.GetType().Name + " " + o);
        Array ds = new double[] { 1.5 }; foreach (object o in ds) Console.WriteLine(o.GetType().Name + " " + o);
        Array ps = new Pt[] { new Pt { X = 3 }, default(Pt) }; foreach (Pt o in ps) Console.WriteLine(o.X);
        Array ems = new Colour[2]; foreach (object o in ems) Console.WriteLine(o.GetType().Name + " " + o);
        foreach (int n in ints) { foreach (int m in ints) Console.Write(n + m + " "); } Console.WriteLine();
        Array nul = null; try { foreach (object o in nul) Console.WriteLine(o); } catch (NullReferenceException x) { Fail(x); }

        Type[] ts = { typeof(object), typeof(ValueType), typeof(Enum), typeof(Array), typeof(Animal), typeof(Dog), typeof(IA), typeof(IB), typeof(Pt), typeof(Colour), typeof(int), typeof(uint), typeof(string), typeof(Exception), typeof(ArgumentNullException), typeof(List<int>), typeof(List<uint>), typeof(long), typeof(Oops), typeof(ArgumentException) };
        for (int i = 0; i < ts.Length; i++)
        {
            string s1 = "", s2 = "";
            for (int j = 0; j < ts.Length; j++) { s1 += ts[i].IsAssignableFrom(ts[j]) ? "1" : "0"; s2 += ts[i].IsSubclassOf(ts[j]) ? "1" : "0"; }
            Console.WriteLine("A " + ts[i].Name + " " + s1); Console.WriteLine("S " + ts[i].Name + " " + s2);
        }
        // arrays against themselves, object and Array
        Type[] arrs = { typeof(int[]), typeof(Dog[]), typeof(Colour[]) };
        foreach (Type t in arrs)
            Console.WriteLine(t.Name + " " + t.IsAssignableFrom(t) + " " + typeof(object).IsAssignableFrom(t) + " " + typeof(Array).IsAssignableFrom(t) + " " + typeof(IA).IsAssignableFrom(t) + " " + typeof(Dog).IsAssignableFrom(t) + " " + t.IsAssignableFrom(typeof(Dog)) + " " + t.IsSubclassOf(typeof(Array)) + " " + t.IsSubclassOf(typeof(object)) + " " + t.IsSubclassOf(typeof(IA)) + " " + t.IsSubclassOf(t));
        Console.WriteLine(typeof(int).IsAssignableFrom(null));
        try { Console.WriteLine(typeof(int).IsSubclassOf(null)); } catch (ArgumentNullException x) { Fail(x); }
        Console.WriteLine(typeof(object).IsInstanceOfType(null) + " " + typeof(Animal).IsInstanceOfType(new Dog()) + " " + typeof(Dog).IsInstanceOfType(new Animal()) + " " + typeof(IA).IsInstanceOfType(new Pt()));
        Console.WriteLine(typeof(int).IsInstanceOfType(Colour.Red) + " " + typeof(Colour).IsInstanceOfType(Colour.Red) + " " + typeof(Enum).IsInstanceOfType(Colour.Red) + " " + typeof(int).IsInstanceOfType(5) + " " + typeof(uint).IsInstanceOfType(5) + " " + typeof(ValueType).IsInstanceOfType(5));
        Console.WriteLine(typeof(string).IsInstanceOfType("s") + " " + typeof(Exception).IsInstanceOfType(new Oops()) + " " + typeof(Array).IsInstanceOfType(new int[1]) + " " + typeof(object).IsInstanceOfType(typeof(int)));
        Type kind = typeof(int).GetType();
        Console.WriteLine(typeof(Type).IsInstanceOfType(typeof(int)) + " " + typeof(System.Reflection.MemberInfo).IsAssignableFrom(kind) + " " + typeof(Colour).IsInstanceOfType(typeof(int)) + " " + typeof(ValueType).IsAssignableFrom(kind) + " " + typeof(IA).IsAssignableFrom(kind) + " " + typeof(object).IsAssignableFrom(kind) + " " + typeof(string).IsInstanceOfType(kind));
        Type none = null;
        try { Console.WriteLine(none.IsAssignableFrom(typeof(int))); } catch (NullReferenceException x) { Fail(x); }
        try { Console.WriteLine(none.IsSubclassOf(typeof(int))); } catch (NullReferenceException x) { Fail(x); }
        try { Console.WriteLine(none.IsInstanceOfType(1)); } catch (NullReferenceException x) { Fail(x); }
        Console.WriteLine("done");
    }
}
