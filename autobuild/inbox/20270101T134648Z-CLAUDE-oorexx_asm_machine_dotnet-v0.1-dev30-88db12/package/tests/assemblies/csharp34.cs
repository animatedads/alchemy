using System;
using System.Data.SqlClient;
class P {
    static void Main(string[] args) {
        using (var c = new SqlConnection(args[0])) {
            c.Open();
            using (var r = new SqlCommand("UPDATE Staff SET Name = Name; SELECT Id FROM Staff; UPDATE Staff SET Name = Name WHERE Id = 1", c).ExecuteReader()) {
                if (args.Length == 1) Console.WriteLine(r.RecordsAffected);
                while (r.NextResult()) { }
                Console.WriteLine(r.RecordsAffected);
            }
        }
    }
}
