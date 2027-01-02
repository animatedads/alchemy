using System;
interface IShape { int Area(); string Name { get; } }
abstract class Shape : IShape
{
    static int made;
    protected readonly int w;
    protected Shape(int w) { this.w = w; made++; }
    public abstract int Area();
    public virtual string Name { get { return "shape"; } }
    public static int Made { get { return made; } }
    public override string ToString() { return Name + " of " + Area(); }
}
class Square : Shape
{
    public Square(int w) : base(w) { }
    public override int Area() { return w * w; }
    public override string Name { get { return "square"; } }
}
class Rect : Shape
{
    readonly int h;
    public Rect(int w, int h) : base(w) { this.h = h; }
    public override int Area() { return w * h; }
}
class Counter
{
    public int Value;
    public long Total;
    public void Add(int n) { Value++; Total += n; }
}
class Program
{
    static readonly string[] names = { "zero", "one", "two" };
    static int Sum(IShape[] all) { int s = 0; foreach (IShape x in all) s += x.Area(); return s; }
    static void Bump(ref int v) { v += 100; }
    static void Main()
    {
        Shape[] shapes = { new Square(3), new Rect(2, 5), new Square(4) };
        foreach (Shape s in shapes) Console.WriteLine(s);
        Console.WriteLine("made " + Shape.Made);
        Console.WriteLine(Sum(shapes));
        Counter c = new Counter();
        for (int i = 1; i <= 10; i++) c.Add(i * i);
        Bump(ref c.Value);
        Console.WriteLine("value " + c.Value + ", total " + c.Total);
        object o = shapes[1];
        Console.WriteLine(o is Rect);
        Console.WriteLine(o is Square);
        Square q = o as Square;
        Console.WriteLine(q == null ? "not a square" : "a square");
        IShape i2 = (IShape)o;
        Console.WriteLine(i2.Name);
        object boxed = 42;
        int back = (int)boxed;
        Console.WriteLine(boxed);
        Console.WriteLine(back + 1);
        Console.WriteLine(names[2] + names.Length);
        bool flag = c.Total > 300; char ch = 'x'; long big = 1L << 40;
        Console.WriteLine("flag " + flag + " ch " + ch + " big " + big);
        Console.WriteLine(new object() == null);
    }
}
