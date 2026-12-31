using System;
using System.Data;
using System.Data.SqlClient;
class P {
    static void Main(string[] args) {
        using (var c = new SqlConnection(args[0])) {
            c.Open();
            new SqlCommand("CREATE TABLE ParT (Id int, N nvarchar(20) NULL)", c).ExecuteNonQuery();
            var cmd = new SqlCommand("INSERT INTO ParT VALUES (@id, @n)", c) { Parameters = { new SqlParameter("@id", 1), new SqlParameter("n", "one") } };
            Console.WriteLine(cmd.ExecuteNonQuery() + " " + cmd.Parameters.Count);
            var p = new SqlParameter("@id", SqlDbType.Int); p.Value = 2;
            var q = new SqlParameter("@n", SqlDbType.NVarChar, 3); q.Value = "three";
            cmd = new SqlCommand("INSERT INTO ParT VALUES (@id, @n)", c);
            SqlParameter back = cmd.Parameters.Add(p); cmd.Parameters.Add(q);
            Console.WriteLine((back == p) + " " + cmd.ExecuteNonQuery() + " " + cmd.Parameters["@n"].Value);
            object zero = 0;
            using (var r = new SqlCommand("SELECT Id, N FROM ParT WHERE Id > @min ORDER BY Id", c) { Parameters = { new SqlParameter("@min", zero) } }.ExecuteReader())
                while (r.Read()) Console.WriteLine(r.GetInt32(0) + " " + r.GetString(1));
            try { new SqlCommand("SELECT 1", c).Parameters.Add(p); Console.WriteLine("added"); } catch (ArgumentException e) { Console.WriteLine(e.Message); }
        }
        Console.WriteLine("end");
    }
}
