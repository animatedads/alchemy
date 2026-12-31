// csharp14.cs - System.Decimal as programs use it (0.1-dev10).  What the .NET runtime prints is csharp14.expected.
// Architecture: Tom Dyer.  Written by Claude (Fable 5.2).
using System;
using System.Collections.Generic;
class Line { public string Name; public decimal Price; public int Count; }
class P
{
    const decimal Vat = 0.20m;
    static decimal total;
    static decimal Net(decimal gross, decimal rate) { return Math.Round(gross / (1 + rate), 2); }
    static decimal V(decimal x) { return x; }
    static double D(double x) { return x; }
    static float F(float x) { return x; }
    static void Main()
    {
        decimal a = V(1.10m), b = V(2.205m), zero = V(0m), one = V(1m), third = one / 3;
        Console.WriteLine(a + b); Console.WriteLine(a - b); Console.WriteLine(a * b); Console.WriteLine(b / a); Console.WriteLine(b % a);
        Console.WriteLine(-a); Console.WriteLine(a + 1); Console.WriteLine(V(1.10m) + V(1.1m)); Console.WriteLine(V(1.00m) * V(1.00m)); Console.WriteLine(V(0.0m) * V(0.00m));
        Console.WriteLine(third); Console.WriteLine(V(2m) / 3); Console.WriteLine(V(1.00m) / V(1m)); Console.WriteLine(V(6.0m) / V(2m)); Console.WriteLine(V(1m) / V(4m));
        Console.WriteLine(V(1m) / V(0.5m)); Console.WriteLine(V(10m) / V(4m)); Console.WriteLine(V(1.0m) / 8); Console.WriteLine(V(100m) / V(3m)); Console.WriteLine(third * 3);
        Console.WriteLine(V(7.5m) % V(2m)); Console.WriteLine(-V(7.5m) % V(2m)); Console.WriteLine(V(7.5m) % -V(2m)); Console.WriteLine(V(1m) % V(0.3m)); Console.WriteLine(V(5.00m) % V(2.5m));
        Console.WriteLine(V(decimal.MaxValue)); Console.WriteLine(V(decimal.MinValue)); Console.WriteLine(decimal.Zero + "|" + decimal.One + "|" + decimal.MinusOne);
        Console.WriteLine(V(decimal.MaxValue) - V(0.5m)); Console.WriteLine(V(decimal.MaxValue) - V(0.4m)); Console.WriteLine(V(decimal.MaxValue) / 3 + V(0.33333m));
        Console.WriteLine(V(79228162514264337593543950335m) + V(0.0m)); Console.WriteLine(V(7922816251426433759354395033.5m) + V(0.05m)); Console.WriteLine(V(7922816251426433759354395033.5m) + V(0.15m));
        Console.WriteLine(V(0.0000000000000000000000000001m) * V(0.1m)); Console.WriteLine(V(0.0000000000000000000000000005m) * V(0.1m)); Console.WriteLine(V(0.0000000000000000000000000015m) * V(0.1m));
        Console.WriteLine(V(1.2345678901234567890123456789m) * V(1.2345678901234567890123456789m)); Console.WriteLine(V(123456789.123456789m) * V(987654321.987654321m));
        try { Console.WriteLine(V(decimal.MaxValue) + 1); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine(V(decimal.MaxValue) * 2); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine(one / zero); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine(one % zero); } catch (Exception e) { Console.WriteLine(e.Message); }
        try { Console.WriteLine(V(decimal.MaxValue) / V(0.1m)); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine(V(decimal.MinValue) - 1); } catch (Exception e) { Console.WriteLine(e.Message); }
        Console.WriteLine((a == V(1.1m)) + " " + (a != b) + " " + (a < b) + " " + (a >= b) + " " + (V(1.0m) == V(1.00m)) + " " + V(1.0m).Equals(V(1.00m)) + " " + a.CompareTo(b) + " " + decimal.Compare(b, a));
        Console.WriteLine(-V(0.0m)); Console.WriteLine(V(0.00m)); Console.WriteLine(-zero); Console.WriteLine(V(0m) * -V(1m)); Console.WriteLine((-V(0.0m) == V(0m)) + " " + (-V(0.5m)).ToString());
        Console.WriteLine(Math.Round(V(2.5m)) + " " + Math.Round(V(3.5m)) + " " + Math.Round(-V(2.5m)) + " " + Math.Round(V(2.345m), 2) + " " + Math.Round(V(2.355m), 2) + " " + Math.Round(V(2.5m), MidpointRounding.AwayFromZero) + " " + Math.Round(V(2.345m), 2, MidpointRounding.AwayFromZero));
        Console.WriteLine(decimal.Round(V(1.005m), 2) + " " + decimal.Round(V(1.50m)) + " " + Math.Round(V(1.2m), 3) + " " + Math.Round(V(123.456m), 0) + " " + decimal.Round(-V(0.4m)));
        Console.WriteLine(Math.Floor(V(2.7m)) + " " + Math.Floor(-V(2.7m)) + " " + Math.Ceiling(V(2.1m)) + " " + Math.Ceiling(-V(2.1m)) + " " + Math.Truncate(-V(2.75m)) + " " + decimal.Truncate(V(2.75m)) + " " + Math.Floor(V(3.00m)) + " " + Math.Abs(-V(3.50m)) + " " + Math.Max(a, b) + " " + Math.Min(a, b) + " " + Math.Sign(-a));
        int i = 42; long big = 9000000000L; double d = 0.1; float f = 0.1f;
        decimal fromInt = i, fromLong = big; decimal fromDouble = (decimal)d, fromFloat = (decimal)f;
        Console.WriteLine(fromInt + " " + fromLong + " " + fromDouble + " " + fromFloat + " " + (decimal)(D(1.0) / 3) + " " + (decimal)D(1e20) + " " + (decimal)D(123456789.123456789) + " " + (decimal)D(1e-10) + " " + (decimal)F(2.5f) + " " + (decimal)(F(1f) / 3));
        Console.WriteLine((int)V(2.9m) + " " + (int)-V(2.9m) + " " + (long)V(12345678901.99m) + " " + (double)third + " " + (float)third + " " + (double)V(0.1m) + " " + (double)V(decimal.MaxValue) + " " + (byte)V(255.9m) + " " + (double)V(1.5m) + " " + (uint)V(3.5m));
        try { Console.WriteLine((int)V(3000000000m)); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine((decimal)D(1e30)); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine((decimal)D(double.NaN)); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine((byte)V(256m)); } catch (Exception e) { Console.WriteLine(e.Message); }
        Console.WriteLine(decimal.ToInt32(V(7.9m)) + " " + decimal.ToDouble(V(7.9m)) + " " + Convert.ToDecimal(5) + " " + Convert.ToDecimal("12.50") + " " + Convert.ToInt32(V(2.5m)) + " " + Convert.ToInt32(V(3.5m)) + " " + Convert.ToDouble(V(2.5m)) + " " + Convert.ToDecimal(2.5));
        Console.WriteLine(decimal.Parse("12.340") + " " + decimal.Parse("-0.5") + " " + decimal.Parse(" 7 ") + " " + decimal.Parse("1,234.5") + " " + decimal.Parse(".5") + " " + decimal.Parse("5.") + " " + decimal.Parse("+3") + " " + decimal.Parse("0.12345678901234567890123456789"));
        decimal parsed; Console.WriteLine(decimal.TryParse("19.99", out parsed) + " " + parsed + " " + decimal.TryParse("abc", out parsed) + " " + parsed + " " + decimal.TryParse("", out parsed) + " " + decimal.TryParse("1e5", out parsed));
        try { Console.WriteLine(decimal.Parse("x")); } catch (Exception e) { Console.WriteLine(e.Message); } try { Console.WriteLine(decimal.Parse("79228162514264337593543950336")); } catch (Exception e) { Console.WriteLine(e.Message); }
        decimal m = V(1234567.891m);
        Console.WriteLine(m.ToString("F2") + " " + m.ToString("N2") + " " + m.ToString("F0") + " " + m.ToString("N0") + " " + V(2.345m).ToString("F2") + " " + V(2.355m).ToString("F2") + " " + V(0.5m).ToString("F0") + " " + V(1.5m).ToString("F0") + " " + (-V(0.004m)).ToString("F2") + " " + V(1.5m).ToString("F4") + " " + (-V(1234.5m)).ToString("N1"));
        Console.WriteLine($"{m:F1}|{a,8}|{a,-8}|{b,10:F2}|{m:N3}|{zero:F2}");
        Console.WriteLine(String.Format("{0} at {1:F2} is {2:N2}", 3, V(19.99m), 3 * V(19.99m)));
        var lines = new List<Line> { new Line { Name = "tea", Price = V(2.49m), Count = 3 }, new Line { Name = "milk", Price = V(0.89m), Count = 2 }, new Line { Name = "cake", Price = V(12.00m), Count = 1 } };
        foreach (var l in lines) { decimal sum = l.Price * l.Count; total += sum; Console.WriteLine(l.Name + ": " + l.Count + " x " + l.Price + " = " + sum); }
        decimal vat = Math.Round(total * Vat, 2);
        Console.WriteLine("net " + total + ", VAT " + vat + ", gross " + (total + vat) + ", net again " + Net(total + vat, Vat));
        decimal[] parts = new decimal[3]; decimal share = Math.Round(V(100m) / 3, 2); for (int k = 0; k < 3; k++) parts[k] = share; parts[2] += V(100m) - share * 3;
        Console.WriteLine(parts[0] + " " + parts[1] + " " + parts[2] + " " + (parts[0] + parts[1] + parts[2]));
        decimal balance = V(1000m); for (int year = 1; year <= 3; year++) { balance *= V(1.05m); balance = Math.Round(balance, 2); Console.WriteLine("year " + year + ": " + balance); }
        decimal x = V(5m); x++; x += V(0.5m); x--; x *= 2; x /= 4; Console.WriteLine(x + " " + (x > 2 ? "big" : "small") + " " + (V(0.1m) + V(0.2m) == V(0.3m)) + " " + (0.1 + 0.2 == 0.3));
        var prices = new List<decimal> { V(3.5m), V(1.25m), V(10m), V(1.20m) }; prices.Sort(); foreach (decimal p in prices) Console.Write(p + " "); Console.WriteLine(prices.Contains(V(10.0m)) + " " + prices.IndexOf(V(1.250m)) + " " + prices.Count);
        var byName = new Dictionary<string, decimal> { { "a", V(1.5m) } }; byName["a"] += 2; byName["b"] = V(0.25m); Console.WriteLine(byName["a"] + " " + byName["b"] + " " + byName.Count);
        object boxed = V(1.50m); Console.WriteLine(boxed + " " + (boxed is decimal) + " " + ((decimal)boxed + 1) + " " + boxed.Equals(V(1.5m)));
        int[] bits = decimal.GetBits(-V(1.50m)); Console.WriteLine(bits[0] + " " + bits[1] + " " + bits[2] + " " + bits[3] + " " + new decimal(150, 0, 0, true, 2) + " " + new decimal(new int[] { 1, 0, 0, 0x001C0000 }) + " " + new decimal(2.5) + " " + new decimal(7));
    }
}
