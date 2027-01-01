using System; using System.IO;
class Where {
  static int Main(string[] a) {
    Console.WriteLine(Path.Combine("C:\\data", "pay.csv"));
    Console.WriteLine(Path.GetFileName("C:\\data\\old\\list.txt"));
    Console.WriteLine(Environment.NewLine.Length);
    Console.Error.WriteLine("no such list");
    Console.WriteLine(Environment.UserDomainName + "\\" + Environment.UserName);
    return 3;
  }
}
