// csharp27: NextResult, client transactions, Parameters.Add with a type (dev17)
// The login is the first argument of the program; it is not written here.
using System;
using System.Data;
using System.Data.SqlClient;
class Program {
  static void Try(string what, Action act) {
    try { act(); }
    catch (SqlException e) { Console.WriteLine(what + " SqlException " + e.Number + " " + e.Message); }
    catch (Exception e) { Console.WriteLine(what + " " + e.GetType().Name + ": " + e.Message); }
  }
  static SqlCommand Q(string s, SqlConnection c) { return new SqlCommand(s, c); }
  static void Main(string[] a) {
    var c = new SqlConnection(a[0]);
    c.Open();
    Q("CREATE DATABASE Two", c).ExecuteNonQuery();
    c.ChangeDatabase("Two");
    Q("CREATE TABLE T (Id INT NOT NULL, Name NVARCHAR(50) NULL, Total DECIMAL(10,2) NULL, Made DATETIME2 NULL, Old DATETIME NULL, Open1 BIT NULL, Big BIGINT NULL, W FLOAT NULL, Due DATE NULL)", c).ExecuteNonQuery();
    var ins = Q("INSERT INTO T VALUES (@id, @name, @total, @made, @old, @open, @big, @w, @due)", c);
    ins.Parameters.Add("@id", SqlDbType.Int).Value = 1;
    ins.Parameters.Add("@name", SqlDbType.NVarChar, 5).Value = "Robertson";
    ins.Parameters.Add("@total", SqlDbType.Decimal).Value = 20.5m;
    ins.Parameters["@total"].Precision = 10;
    ins.Parameters["@total"].Scale = 2;
    ins.Parameters.Add("@made", SqlDbType.DateTime2).Value = new DateTime(2026, 12, 31, 4, 5, 6, 124);
    ins.Parameters.Add("@old", SqlDbType.DateTime).Value = new DateTime(2026, 12, 31, 4, 5, 6, 124);
    ins.Parameters.Add("@open", SqlDbType.Bit).Value = true;
    ins.Parameters.Add("@big", SqlDbType.BigInt).Value = DBNull.Value;
    ins.Parameters.Add("@w", SqlDbType.Float).Value = 2.25;
    ins.Parameters.Add("@due", SqlDbType.Date).Value = new DateTime(2026, 2, 28, 13, 0, 0);
    Console.WriteLine("rows " + ins.ExecuteNonQuery() + " of " + ins.Parameters.Count);
    ins.Parameters["@id"].Value = 2;
    ins.Parameters["@name"].Value = DBNull.Value;
    Console.WriteLine("rows " + ins.ExecuteNonQuery());
    using (var r = Q("SELECT * FROM T ORDER BY Id", c).ExecuteReader()) {
      while (r.Read()) Console.WriteLine(r[0] + "|" + r[1] + "|" + r[2] + "|" + r.GetDateTime(3).ToString("HH:mm:ss.fffffff") + "|" + r.GetDateTime(4).ToString("HH:mm:ss.fffffff") + "|" + r[5] + "|" + r.IsDBNull(6) + "|" + r[7] + "|" + r.GetDateTime(8).ToString("yyyy-MM-dd HH:mm"));
    }
    using (var r = Q("SELECT 1 AS A; SELECT 'two' AS B, 3 AS C; SELECT Id FROM T WHERE Id > 9", c).ExecuteReader()) {
      r.Read(); Console.WriteLine(r.GetName(0) + "=" + r[0]);
      Console.WriteLine("next " + r.NextResult() + " " + r.FieldCount + " " + r.HasRows);
      r.Read(); Console.WriteLine(r.GetName(0) + "=" + r[0] + " " + r.GetName(1) + "=" + r[1]);
      Console.WriteLine("next " + r.NextResult() + " " + r.FieldCount + " " + r.HasRows + " " + r.Read());
      Console.WriteLine("next " + r.NextResult() + " " + r.FieldCount + " " + r.Read());
      Console.WriteLine("next " + r.NextResult());
    }
    var t = c.BeginTransaction();
    Try("no tx", () => Q("SELECT 1", c).ExecuteNonQuery());
    Try("parallel", () => c.BeginTransaction());
    var del = new SqlCommand("DELETE FROM T WHERE Id = 1", c, t);
    Console.WriteLine("deleted " + del.ExecuteNonQuery());
    t.Rollback();
    Console.WriteLine("after rollback " + Q("SELECT COUNT(*) FROM T", c).ExecuteScalar());
    Try("commit done", () => t.Commit());
    Try("rollback done", () => t.Rollback());
    t = c.BeginTransaction();
    var del2 = Q("DELETE FROM T WHERE Id = 1", c);
    del2.Transaction = t;
    Console.WriteLine("deleted " + del2.ExecuteNonQuery());
    t.Commit();
    Console.WriteLine("after commit " + Q("SELECT COUNT(*) FROM T", c).ExecuteScalar());
    Console.WriteLine("stale " + del2.ExecuteNonQuery());
    using (var u = c.BeginTransaction()) { new SqlCommand("DELETE FROM T", c, u).ExecuteNonQuery(); }
    Console.WriteLine("after dispose " + Q("SELECT COUNT(*) FROM T", c).ExecuteScalar());
    var v = c.BeginTransaction();
    new SqlCommand("DELETE FROM T", c, v).ExecuteNonQuery();
    c.Close();
    c.Open();
    c.ChangeDatabase("Two");
    Console.WriteLine("after close " + Q("SELECT COUNT(*) FROM T", c).ExecuteScalar());
    Try("closed commit", () => v.Commit());
    Console.WriteLine("end");
  }
}
