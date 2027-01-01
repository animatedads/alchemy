using System;
using System.Data.SqlClient;
// who is paid what: pay.exe "Server=SQL1;Database=Payroll;Integrated Security=true" NAME
class PayList
{
    static int Main(string[] args)
    {
        try
        {
            using (SqlConnection c = new SqlConnection(args[0]))
            {
                c.Open();
                Console.WriteLine(c.State + " on " + c.DataSource + ", database " + c.Database);
                SqlCommand q = new SqlCommand("SELECT s.Id, s.Name, p.Amount, p.Paid FROM Staff s JOIN Pay p ON p.Id = s.Id WHERE s.Name = @name", c);
                q.Parameters.AddWithValue("@name", args[1]);
                int rows = 0;
                using (SqlDataReader r = q.ExecuteReader())
                    while (r.Read())
                    {
                        rows++;
                        string paid = r.IsDBNull(3) ? "not yet" : r["Paid"].ToString();
                        Console.WriteLine(r.GetInt32(0) + " " + r.GetString(1) + " " + r["Amount"] + " " + paid);
                    }
                return rows == 0 ? 1 : 0;
            }
        }
        catch (SqlException e)
        {
            Console.WriteLine("SQL error " + e.Number + ": " + e.Message);
            return 2;
        }
    }
}
