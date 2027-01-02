// orders.cs -- a small shop program for the cage test "sqlnet". Architecture: Tom Dyer. Code: Claude (Opus 5.6).
// orders.exe CONNECTIONSTRING list | add NAME TOTAL | move FROM TO AMOUNT | make | bad
using System;
using System.Data.SqlClient;
class Program {
  static int Main(string[] a) {
    try {
      using (var c = new SqlConnection(a[0])) {
        c.Open();
        if (a[1] == "make") {
          new SqlCommand("CREATE TABLE Orders (Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY, Name NVARCHAR(40) NOT NULL, Total DECIMAL(10,2) NOT NULL)", c).ExecuteNonQuery();
          Console.WriteLine("made in " + c.Database);
        }
        else if (a[1] == "add") {
          var q = new SqlCommand("INSERT INTO Orders (Name, Total) VALUES (@name, @total)", c);
          q.Parameters.AddWithValue("@name", a[2]);
          q.Parameters.AddWithValue("@total", decimal.Parse(a[3]));
          Console.WriteLine("rows " + q.ExecuteNonQuery());
        }
        else if (a[1] == "move") {
          SqlTransaction t = c.BeginTransaction();
          foreach (string w in new string[] { a[2], a[3] }) {
            var q = new SqlCommand("UPDATE Orders SET Total = Total " + (w == a[2] ? "-" : "+") + " @d WHERE Name = @name", c, t);
            q.Parameters.AddWithValue("@d", decimal.Parse(a[4]));
            q.Parameters.AddWithValue("@name", w);
            if (q.ExecuteNonQuery() == 0) { t.Rollback(); Console.WriteLine("nobody called " + w + ", nothing moved"); return 3; }
          }
          t.Commit();
          Console.WriteLine("moved");
        }
        else if (a[1] == "bad") new SqlCommand("SELECT * FROM Nowhere", c).ExecuteReader();
        else {
          using (var r = new SqlCommand("SELECT Id, Name, Total FROM Orders ORDER BY Id", c).ExecuteReader())
            while (r.Read()) Console.WriteLine(r.GetInt32(0) + " " + r.GetString(1) + " " + r.GetDecimal(2));
          Console.WriteLine("count " + new SqlCommand("SELECT COUNT(*) FROM Orders", c).ExecuteScalar());
        }
      }
    }
    catch (SqlException e) { Console.WriteLine("SqlException " + e.Number + " " + e.Class + " " + e.State + " " + e.Message); return 2; }
    return 0;
  }
}
