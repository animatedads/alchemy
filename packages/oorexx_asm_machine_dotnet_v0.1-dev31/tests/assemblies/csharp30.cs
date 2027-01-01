using System;
using System.Data.SqlClient;
class P {
    static void Main(string[] args) {
        string[] all = {
            "Server=a;Database=b", "Server=a;;Database='x;y';", "Server=\"q\"\"r\";Database=d", "data source=a;initial catalog=c;Integrated Security=SSPI",
            "Server=a;Banana=1", "Server=a;Database", "Server=a;Connect Timeout=x", "Server=a;Connect Timeout=-1", "Server=a;Encrypt=maybe", "Server=a;Integrated Security=perhaps",
            "Server=a;Pooling=false;Application Name=t;TrustServerCertificate=true;Persist Security Info=false;Workstation ID=w;Packet Size=8000;Max Pool Size=5;Min Pool Size=1;Current Language=us_english",
            "Server='a;Database=b", "Server='a' x;Database=b", "=5", "Server=a;Database=b;Database=c", " Server = a ; Database = c " };
        foreach (string s in all) {
            try { var c = new SqlConnection(s); Console.WriteLine("ok [" + c.DataSource + "] [" + c.Database + "] " + c.ConnectionTimeout); }
            catch (Exception e) { Console.WriteLine(e.GetType().Name + ": " + e.Message); }
        }
    }
}
