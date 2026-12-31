// csharp25: the first slice of SqlClient (dev16): connection, command, parameters, reader, errors
// The login is the first argument of the program; it is not written here.
using System;
using System.Data;
using System.Data.SqlTypes;
#if MDS
using Microsoft.Data.SqlClient;
#else
using System.Data.SqlClient;
#endif
class Program {
  static void Say(string s) { Console.WriteLine(s); }
  static void Try(string what, Action act) {
    try { act(); }
    catch (SqlException e) { Say(what + " SqlException " + e.Number + " " + e.Class + " " + e.State + " " + e.Message); }
    catch (Exception e) { Say(what + " " + e.GetType().Name + ": " + e.Message); }
  }
  static void Main(string[] a) {
    string cs = a[0];
    var c = new SqlConnection(cs);
    Say("state " + c.State + " " + (c.State == ConnectionState.Closed) + " db " + c.Database);
    Try("closed", () => { new SqlCommand("SELECT 1", c).ExecuteScalar(); });
    c.Open();
    Say("state " + c.State + " " + (int)c.State + " db " + c.Database);
    Try("twice", () => c.Open());
    var one = new SqlCommand("SELECT 1", c);
    object o = one.ExecuteScalar();
    Say("scalar " + o + " " + o.GetType().Name + " " + ((int)o + 1));
    Say("create " + new SqlCommand("CREATE DATABASE Slice", c).ExecuteNonQuery());
    c.ChangeDatabase("Slice");
    Say("db " + c.Database);
    Say("table " + new SqlCommand("CREATE TABLE dbo.O (Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY, Name NVARCHAR(50) NOT NULL, Total DECIMAL(10,2) NOT NULL DEFAULT 0, Made DATETIME2 NULL, IsOpen BIT NOT NULL DEFAULT 1, Big BIGINT NULL, Weight FLOAT NULL, Small SMALLINT NULL, Tiny TINYINT NULL)", c).ExecuteNonQuery());
    var ins = new SqlCommand("INSERT INTO O (Name, Total, Made, Big, Weight, Small, Tiny) VALUES (@name, @total, @made, @big, @weight, @small, @tiny)", c);
    ins.Parameters.AddWithValue("@name", "Zoe");
    ins.Parameters.AddWithValue("@total", 10.50m);
    ins.Parameters.AddWithValue("@made", new DateTime(2026, 12, 31, 4, 5, 6, 123));
    ins.Parameters.AddWithValue("@big", 9000000000L);
    ins.Parameters.AddWithValue("@weight", 1.5);
    ins.Parameters.AddWithValue("@small", (short)-7);
    ins.Parameters.AddWithValue("@tiny", (byte)200);
    Say("rows " + ins.ExecuteNonQuery());
    var two = new SqlCommand("INSERT INTO O (Name, Total, Made, IsOpen) VALUES (@name, @total, @made, @open)", c);
    two.Parameters.AddWithValue("@name", "007");
    two.Parameters.AddWithValue("@total", 20m);
    two.Parameters.AddWithValue("@made", DBNull.Value);
    two.Parameters.AddWithValue("@open", false);
    Say("rows " + two.ExecuteNonQuery());
    Say("rows " + new SqlCommand("INSERT INTO O (Name, Total) VALUES ('Cy', 30), ('Di', 40.25)", c).ExecuteNonQuery());
    Say("update " + new SqlCommand("UPDATE O SET Total = Total + 0.25 WHERE Name = '007'", c).ExecuteNonQuery());
    Say("select " + new SqlCommand("SELECT * FROM O", c).ExecuteNonQuery());
    var sel = new SqlCommand();
    sel.Connection = c;
    sel.CommandText = "SELECT Id, Name, Total, Made, IsOpen, Big, Weight, Small, Tiny FROM O ORDER BY Id";
    Say("text " + sel.CommandText.Length);
    using (var r = sel.ExecuteReader()) {
      Say("fields " + r.FieldCount + " rows " + r.HasRows);
      for (int i = 0; i < r.FieldCount; i++) Say("name " + r.GetName(i) + " " + r.GetOrdinal(r.GetName(i)));
      Try("early", () => { Say("" + r.GetInt32(0)); });
      Try("busy", () => { new SqlCommand("SELECT 1", c).ExecuteScalar(); });
      if (r.Read()) {
        Say(r.GetInt32(0) + "|" + r.GetString(1) + "|" + r.GetDecimal(2) + "|" + r.GetDateTime(3).ToString("yyyy-MM-dd HH:mm:ss.fffffff") + "|" + r.GetBoolean(4) + "|" + r.GetInt64(5) + "|" + r.GetDouble(6) + "|" + r.GetInt16(7) + "|" + r.GetByte(8));
        Say("by name " + r["Name"] + " " + r["name"] + " " + r["Total"] + " " + r[0] + " " + r["IsOpen"] + " " + r.GetValue(2) + " " + r[3].GetType().Name + " " + r.GetValue(4).GetType().Name);
        Say("sum " + ((int)r["Id"] + 1) + " " + ((decimal)r["Total"] * 2) + " " + (string)r["Name"]);
        Try("wrong type", () => { Say("" + r.GetInt32(1)); });
        Try("no column", () => { Say("" + r["Nope"]); });
        Try("no ordinal", () => { Say("" + r.GetOrdinal("Nope")); });
        Try("past", () => { Say("" + r[99]); });
      }
      while (r.Read()) {
        Say(r["Id"] + " " + r.GetString(1) + " " + r.IsDBNull(3) + " " + r.IsDBNull(1) + " " + (r["Made"] == DBNull.Value) + " [" + r["Made"] + "] " + r["Total"]);
        Try("null", () => { Say("" + r.GetDateTime(3)); });
      }
      Try("after", () => { Say("" + r.GetInt32(0)); });
      Say("again " + r.Read());
    }
    var none = new SqlCommand("SELECT Name FROM O WHERE Id = @id", c);
    none.Parameters.AddWithValue("@id", 999);
    Say("none " + (none.ExecuteScalar() == null));
    object n = new SqlCommand("SELECT Weight FROM O WHERE Name = '007'", c).ExecuteScalar();
    Say("null " + (n == DBNull.Value) + " " + (n is DBNull) + " [" + n + "]");
    var r2 = new SqlCommand("SELECT Name FROM O WHERE Total >= 30 ORDER BY Total DESC", c).ExecuteReader();
    while (r2.Read()) Say("top " + r2.GetString(0));
    r2.Close();
    Say("closed " + r2.IsClosed);
    Try("read closed", () => r2.Read());
    Try("208", () => new SqlCommand("SELECT * FROM Nope", c).ExecuteNonQuery());
    Try("515", () => new SqlCommand("INSERT INTO O (Name) VALUES (NULL)", c).ExecuteNonQuery());
    Try("102", () => new SqlCommand("SELEC 1", c).ExecuteScalar());
    Try("208r", () => new SqlCommand("SELECT * FROM Nope", c).ExecuteReader());
    Say("still " + c.State + " " + new SqlCommand("SELECT COUNT(*) FROM O", c).ExecuteScalar());
    c.Close();
    Say("state " + c.State + " db " + c.Database);
    c.Close();
    using (var d = new SqlConnection(cs.Replace("Database=master", "Database=Slice"))) {
      d.Open(); Say("using " + d.State + " " + d.Database + " " + new SqlCommand("SELECT SUM(Total) FROM O", d).ExecuteScalar());
    }
    Try("4060", () => { var e = new SqlConnection(cs.Replace("Database=master", "Database=NoSuchDb") + "Pooling=false;"); e.Open(); });
    Say("end");
    new SqlCommand("SELEC 2", new SqlConnection(cs)).ExecuteNonQuery();
  }
}
