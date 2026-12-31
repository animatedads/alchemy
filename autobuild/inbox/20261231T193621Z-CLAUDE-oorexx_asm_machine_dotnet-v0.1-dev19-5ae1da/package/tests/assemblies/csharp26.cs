// csharp26: a reader left open over Close, two column names that differ in case, two errors in one batch (dev16)
// The login is the first argument of the program; it is not written here.
using System;
using System.Data.SqlClient;
class Program {
  static void Main(string[] a) {
    var c = new SqlConnection(a[0]);
    c.Open();
    var r = new SqlCommand("SELECT 1 AS x, 2 AS X, 3 AS Abc", c).ExecuteReader();
    r.Read();
    Console.WriteLine("case " + r["x"] + " " + r["X"] + " " + r["abc"] + " " + r.GetOrdinal("X") + " " + r.GetOrdinal("ABC"));
    c.Close();
    Console.WriteLine("closed " + r.IsClosed + " " + c.State);
    c.Open();
    Console.WriteLine("after " + new SqlCommand("SELECT 5", c).ExecuteScalar());
    try { new SqlCommand("SELECT * FROM Nope1; SELECT * FROM Nope2", c).ExecuteNonQuery(); }
    catch (SqlException e) { Console.WriteLine("errors " + e.Number + " " + e.Message.Replace("\n", " | ")); }
    Console.WriteLine("end " + c.State);
  }
}
