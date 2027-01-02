using System;
using System.Data;
using System.Data.SqlClient;
class P {
    static int n; static SqlConnection c;
    static void T(Func<string> f) { n++; try { Console.WriteLine(n + " " + f()); } catch (Exception e) { Console.WriteLine(n + " " + e.GetType().Name + " " + e.Message.Replace("\n", " | ")); } }
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    static void Main(string[] args) {
        c = new SqlConnection(args[0]); c.Open();
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @id", c); q.Parameters.Add("@id", SqlDbType.Int).Value = 1; q.Prepare(); string a = (string)q.ExecuteScalar(); q.Parameters["@id"].Value = 2; return a + ", " + q.ExecuteScalar(); });
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @id", c); q.Parameters.AddWithValue("@id", 1); q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Name = @n", c); q.Parameters.Add("@n", SqlDbType.NVarChar).Value = "ann"; q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Name = @n", c); q.Parameters.Add("@n", SqlDbType.NVarChar, 10).Value = "ann"; q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT @d", c); q.Parameters.Add("@d", SqlDbType.Decimal).Value = 1m; q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT 1", c); q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { new SqlCommand("SELECT 1").Prepare(); return "?"; });
        T(() => { var q = new SqlCommand("sp_who", c) { CommandType = CommandType.StoredProcedure }; return "" + q.ExecuteNonQuery() + " " + q.CommandType + " " + q.CommandText; });
        T(() => { var q = new SqlCommand("dbo.Nothing", c) { CommandType = CommandType.StoredProcedure }; q.Parameters.AddWithValue("@a", 1); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("Staff", c) { CommandType = CommandType.TableDirect }; return S(q.ExecuteScalar()); });
        T(() => S(new SqlCommand("CREATE PROCEDURE Raise @who NVARCHAR(30), @by INT AS UPDATE Pay SET Amount = Amount + @by WHERE Id IN (SELECT Id FROM Staff WHERE Name = @who)", c).ExecuteNonQuery()));
        T(() => S(new SqlCommand("CREATE PROCEDURE Who @id INT AS SELECT Name, Department FROM Staff WHERE Id = @id", c).ExecuteNonQuery()));
        T(() => { var q = new SqlCommand("Raise", c) { CommandType = CommandType.StoredProcedure }; q.Parameters.AddWithValue("@who", "ann"); q.Parameters.AddWithValue("@by", 5); return q.ExecuteNonQuery() + " " + S(new SqlCommand("SELECT Amount FROM Pay WHERE Id = 1", c).ExecuteScalar()); });
        T(() => { var q = new SqlCommand("Who", c) { CommandType = CommandType.StoredProcedure }; q.Parameters.AddWithValue("@id", 2); using (var r = q.ExecuteReader()) { r.Read(); return r.GetString(0) + " " + r["Department"] + " " + r.Read() + " " + r.RecordsAffected; } });
        T(() => { var q = new SqlCommand("Who", c) { CommandType = CommandType.StoredProcedure }; var a = new DataTable(); q.Parameters.AddWithValue("@id", 3); new SqlDataAdapter(q).Fill(a); return a.Rows.Count + " " + a.Rows[0]["Name"]; });
        T(() => { var q = new SqlCommand("Who", c) { CommandType = CommandType.StoredProcedure }; return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("Who", c) { CommandType = CommandType.StoredProcedure }; q.Parameters.AddWithValue("@nope", 1); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("sp_columns", c) { CommandType = CommandType.StoredProcedure }; q.Parameters.AddWithValue("@table_name", "Staff"); q.Parameters.AddWithValue("@column_name", "Name"); var a = new DataTable(); new SqlDataAdapter(q).Fill(a); string t = a.Rows.Count + ""; foreach (DataRow r in a.Rows) t += " " + r["COLUMN_NAME"]; return t; });
        T(() => { var a = new DataSet(); return "" + a.Tables[0]; }); T(() => { var a = new DataSet(); a.Tables.Add(new DataTable("x")); return a.Tables.Count + " " + a.Tables["X"] + " " + a.Tables.Contains("y"); });
        T(() => Environment.Version.Major >= 8 ? "ok" : "?");
        Console.WriteLine("end");
    }
}
