using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
// typed values and a table in memory: total.exe CONNECTION RAISE
class Total
{
    static int Main(string[] args)
    {
        decimal raise = decimal.Parse(args[1]), sum = 0m;
        DateTime first = DateTime.MaxValue;
        using (SqlConnection c = new SqlConnection(args[0]))
        {
            try
            {
                c.Open();
                using (SqlDataReader r = new SqlCommand("SELECT Amount, Paid FROM Pay ORDER BY Id", c).ExecuteReader())
                    while (r.Read())
                    {
                        sum += r.GetDecimal(0);
                        if (!r.IsDBNull(1) && r.GetDateTime(1) < first) first = r.GetDateTime(1);
                    }
                Console.WriteLine("sum " + sum + ", with the raise " + (sum * (1 + raise / 100)).ToString("F2"));
                Console.WriteLine("first paid " + first.ToString("yyyy-MM-dd"));
                DataTable t = new DataTable();
                SqlCommand q = new SqlCommand("SELECT s.Name, p.Amount FROM Staff s JOIN Pay p ON p.Id = s.Id WHERE p.Amount > @least ORDER BY s.Name", c);
                q.Parameters.AddWithValue("@least", 2000m);
                new SqlDataAdapter(q).Fill(t);
                foreach (DataRow row in t.Rows) Console.WriteLine(row["Name"] + " " + (decimal)row["Amount"]);
                return t.Rows.Count;
            }
            catch (SqlException e)
            {
                Console.WriteLine("0x" + e.HResult.ToString("X8") + " " + e.Number + ": " + e.Message);
                return 1;
            }
        }
    }
}
