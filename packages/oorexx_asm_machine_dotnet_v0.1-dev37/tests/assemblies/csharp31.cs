using System;
using System.Data.SqlClient;
class P {
    static void Main(string[] args) {
        using (var c = new SqlConnection(args[0])) {
            c.Open();
            new SqlCommand("CREATE TABLE WireT (Id bigint, S int, B bit, D decimal(10,2))", c).ExecuteNonQuery();
            var cmd = new SqlCommand("INSERT INTO WireT VALUES (@a, @b, @c, @d)", c);
            cmd.Parameters.AddWithValue("@a", 9000000000L); cmd.Parameters.AddWithValue("@b", (short)7); cmd.Parameters.AddWithValue("@c", true); cmd.Parameters.AddWithValue("@d", 1.25m);
            Console.WriteLine(cmd.ExecuteNonQuery());
            Console.WriteLine(new SqlCommand("INSERT INTO WireT VALUES (1, 2, 0, 3); SELECT Id FROM WireT; UPDATE WireT SET S = 5 WHERE Id = 1", c).ExecuteNonQuery());
            Console.WriteLine(new SqlCommand("SELECT Id FROM WireT", c).ExecuteNonQuery());
            using (var r = new SqlCommand("SELECT Id, D FROM WireT ORDER BY Id", c).ExecuteReader())
                while (r.Read()) Console.WriteLine(r.GetInt64(0) + " " + r.GetDecimal(1));
        }
        Console.WriteLine("end");
    }
}
