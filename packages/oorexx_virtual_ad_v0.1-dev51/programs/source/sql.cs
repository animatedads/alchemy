using System;
using System.Data;
using System.Data.SqlClient;
// any batch, and everything that comes back: sql.exe CONNECTION BATCH
class Batch
{
    static int Main(string[] args)
    {
        SqlConnection c = new SqlConnection(args[0]);
        try
        {
            c.Open();
            SqlDataReader r = new SqlCommand(args[1], c).ExecuteReader(CommandBehavior.CloseConnection);
            do
            {
                if (r.FieldCount == 0) continue;
                string head = "";
                for (int i = 0; i < r.FieldCount; i++) head += (i > 0 ? "|" : "") + r.GetName(i) + ":" + r.GetDataTypeName(i);
                Console.WriteLine(head);
                while (r.Read())
                {
                    string line = "";
                    for (int i = 0; i < r.FieldCount; i++) line += (i > 0 ? "|" : "") + (r[i] == DBNull.Value ? "NULL" : r.GetValue(i).ToString());
                    Console.WriteLine(line);
                }
            } while (r.NextResult());
            Console.WriteLine("changed: " + r.RecordsAffected);
            r.Close();
            Console.WriteLine(c.State);
            return 0;
        }
        catch (SqlException e) when (e.Number == 229)
        {
            Console.WriteLine("no permission: " + e.Message);
            return 5;
        }
        catch (SqlException e)
        {
            foreach (SqlError x in e.Errors) Console.WriteLine(x.Number + " class " + x.Class + ": " + x.Message);
            return e.Number;
        }
    }
}
