using System;
using Microsoft.Data.SqlClient;
// a rise for one department, all or nothing: raise.exe CONNECTION DEPARTMENT PERCENT [ID that must exist]
class Raise
{
    static void Main(string[] args)
    {
        using SqlConnection c = new SqlConnection(args[0]);
        c.Open();
        using SqlTransaction t = c.BeginTransaction();
        try
        {
            using SqlCommand q = c.CreateCommand();
            q.Transaction = t;
            q.CommandText = "UPDATE Pay SET Amount = Amount + Amount * @p / 100 WHERE Id IN (SELECT Id FROM Staff WHERE Department = @d)";
            q.Parameters.AddWithValue("@p", int.Parse(args[2]));
            q.Parameters.AddWithValue("d", args[1]);
            Console.WriteLine(q.ExecuteNonQuery() + " changed");
            if (args.Length > 3)
            {
                SqlCommand look = new SqlCommand("SELECT COUNT(*) FROM Staff WHERE Id = " + args[3], c, t);
                if ((int)look.ExecuteScalar() == 0) throw new InvalidOperationException("nobody has the number " + args[3]);
            }
            t.Commit();
            Console.WriteLine("committed");
        }
        catch (InvalidOperationException e)
        {
            t.Rollback();
            Console.WriteLine("rolled back: " + e.Message);
        }
    }
}
