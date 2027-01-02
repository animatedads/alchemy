using System; using System.Globalization; using System.Numerics;
class P { static void Main(string[] a) { Console.Write("begin,"); switch (a[0]) {
case "0": Console.Write(BigInteger.Pow(10, 200000).IsZero); break;
case "1": Console.Write((BigInteger.Pow(10, 20000) * BigInteger.Pow(10, 20000)).IsZero); break;
case "2": Console.Write((BigInteger.One << 2000000).IsZero); break;
case "3": Console.Write(BigInteger.Parse("1.5", NumberStyles.Number)); break;
case "4": Console.Write(BigInteger.Parse("15", NumberStyles.Number)); break;
case "5": Console.Write(BigInteger.One.ToString("D99999").Length); break;
case "6": Console.Write(BigInteger.Pow(7, 12000).ToString().Length); break;
case "7": { BigInteger f = 1; for (int i = 2; i <= 400; i++) f *= i; Console.Write(f.ToString().Length + "," + f % 401); break; }
} Console.WriteLine(); } }
