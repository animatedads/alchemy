using System; using System.IO; using System.Linq; using System.Text;
class P { static void Main(string[] a) { Console.Write("begin,"); switch (a[0]) {
case "0": Console.Write(new UTF8Encoding(false, true).GetString(new byte[] { 65, 0xFF })); break;
case "1": Console.Write(new StreamReader(new MemoryStream(new byte[] { 0xFF, 0xFE, 0, 0, 65, 0, 0, 0 })).ReadToEnd()); break;
case "2": Console.Write(Encoding.GetEncoding("koi8-r").WebName); break;
case "3": Console.Write(Encoding.GetEncoding(12000).WebName); break;
case "4": { var r = new BinaryReader(new MemoryStream(Encoding.UTF8.GetBytes("\U0001F600"))); Console.Write(r.ReadChar()); break; }
case "5": Console.Write(File.Exists("/etc/passwd")); break;
case "6": Console.Write(new StreamReader("/etc/passwd").ReadToEnd().Length); break;
case "7": { var m = new MemoryStream(); var w = new StreamWriter(m, Encoding.UTF8); w.Write('\uD83D'); w.Flush(); break; }
case "8": Console.Write(Encoding.UTF8.GetString(new byte[] { 65, 0xC3, 0xA9 }) + new UTF8Encoding(false, true).GetString(new byte[] { 65, 0xC3, 0xA9 })); break;
} Console.WriteLine(); } }
