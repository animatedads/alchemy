using System;
using System.Data;
using System.Data.SqlClient;
class P {
    static SqlConnection c; static int n; static bool over;
    static void T(Func<string> f) { n++; if (n > 6 && !over && c.State == ConnectionState.Closed) { Console.WriteLine("(reopened)"); c.Open(); } try { Console.WriteLine(n + " " + f()); } catch (SqlException e) { Console.WriteLine(n + " SqlException " + e.Number + " " + e.Message.Replace("\n", " | ")); } catch (Exception e) { Console.WriteLine(n + " " + e.GetType().Name + " " + e.Message); } }
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    static object One(SqlDbType t, object v) { var q = new SqlCommand("SELECT @p", c); q.Parameters.Add("@p", t).Value = v; return q.ExecuteScalar(); }
    static SqlDataReader R(string s) { return new SqlCommand(s, c).ExecuteReader(); }
    static string Closed(string s, Func<SqlDataReader, object> f) { var r = R(s); r.Read(); r.Close(); return S(f(r)); }
    static string Open(string s, Func<SqlDataReader, object> f) { var r = R(s); try { return S(f(r)); } finally { r.Close(); } }
    static void Main(string[] args) {
        c = new SqlConnection();
        T(() => "[" + c.ConnectionString + "] [" + c.DataSource + "] [" + c.Database + "] " + c.ConnectionTimeout);
        T(() => { c.ConnectionString = "Server=x;Password=p;Database=q"; return "[" + c.ConnectionString + "] [" + c.DataSource + "] [" + c.Database + "]"; });
        T(() => { c.ConnectionString = null; return "[" + c.ConnectionString + "]"; });
        T(() => { c.ConnectionString = args[0]; c.Open(); return c.State + " " + c.Database; });
        T(() => (c.ConnectionString == args[0]) + " " + c.ConnectionString.Contains("Password"));
        T(() => { var q = c.CreateCommand(); return "[" + q.CommandText + "] " + (q.Connection == c) + " " + (q.Transaction == null) + " " + q.CommandTimeout + " " + q.CommandType + " " + q.Parameters.Count; });
        T(() => { var q = c.CreateCommand(); q.CommandTimeout = 7; q.CommandType = CommandType.Text; return q.CommandTimeout + " " + q.CommandType; });
        T(() => { var q = new SqlCommand("SELECT 1", c); q.CommandTimeout = -1; return "?"; });
        T(() => { var q = new SqlCommand("SELECT @i", c); q.Parameters.AddWithValue("i", 4); return q.Parameters["i"].ParameterName + " " + S(q.ExecuteScalar()) + " " + S(q.Parameters[0].Value); });
        T(() => { var q = new SqlCommand("SELECT @i", c); q.Parameters.AddWithValue("i", 4); return q.Parameters["@i"].ParameterName; });
        T(() => { var q = new SqlCommand("SELECT @i", c); q.Parameters.AddWithValue("@I", 4); return q.Parameters["@i"].ParameterName + " " + S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT @i", c); return "" + q.Parameters[0]; });
        T(() => { var q = new SqlCommand("SELECT @i", c); q.Parameters.AddWithValue("@i", 4); q.Parameters.Clear(); q.Parameters.AddWithValue("@i", 5); return q.Parameters.Count + " " + S(q.ExecuteScalar()) + " " + q.Parameters.Contains("@i") + " " + q.Parameters.Contains("@j"); });
        T(() => { var q = new SqlCommand("SELECT @i", c); var p = q.CreateParameter(); p.ParameterName = "@i"; p.SqlDbType = SqlDbType.Int; p.Value = 6; q.Parameters.Add(p); return S(q.ExecuteScalar()) + " " + p.SqlDbType + " " + p; });
        T(() => { var q = new SqlCommand("SELECT 1; SELECT * FROM Nope", c); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT Id FROM Staff WHERE Id = 77; SELECT * FROM Nope", c); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT 1; SELECT * FROM Nope", c); return S(q.ExecuteNonQuery()); });
        T(() => { var q = new SqlCommand("UPDATE Staff SET Name = Name; SELECT 1/0", c); return S(q.ExecuteReader()); });
        // conversions of a parameter's value
        foreach (var t in new[] { SqlDbType.Int, SqlDbType.BigInt, SqlDbType.SmallInt, SqlDbType.TinyInt, SqlDbType.Bit, SqlDbType.Decimal, SqlDbType.Float, SqlDbType.NVarChar })
            foreach (object v in new object[] { "12", " 7 ", "abc", "", "true", 3, 5L, 2.5, 1.25m, true, 300 })
                T(() => t + " " + S(v) + " -> " + S(One(t, v)));
        foreach (var t in new[] { SqlDbType.Char, SqlDbType.NChar, SqlDbType.VarChar }) T(() => t + " -> [" + S(One(t, "ab")) + "]");
        foreach (var t in new[] { SqlDbType.Money, SqlDbType.SmallMoney }) T(() => t + " -> " + S(One(t, 12.5m)));
        T(() => "Real -> " + S(One(SqlDbType.Real, 1.5f)));
        T(() => "SmallDateTime -> " + S(One(SqlDbType.SmallDateTime, new DateTime(2026, 2, 3, 4, 5, 31))));
        // readers
        T(() => Closed("SELECT Id FROM Staff", r => r.FieldCount)); T(() => Closed("SELECT Id FROM Staff", r => r.HasRows)); T(() => Closed("SELECT Id FROM Staff", r => r.NextResult()));
        T(() => Closed("SELECT Id FROM Staff", r => r.GetName(0))); T(() => Closed("SELECT Id FROM Staff", r => r.GetValue(0))); T(() => Closed("SELECT Id FROM Staff", r => r["Id"])); T(() => Closed("SELECT Id FROM Staff", r => r.IsDBNull(0)));
        T(() => Closed("SELECT Id FROM Staff", r => r.GetOrdinal("Id"))); T(() => Closed("SELECT Id FROM Staff", r => r.GetFieldType(0).Name)); T(() => Closed("SELECT Id FROM Staff", r => r.GetDataTypeName(0))); T(() => Closed("SELECT Id FROM Staff", r => r.RecordsAffected));
        T(() => Closed("UPDATE Staff SET Name = Name; SELECT Id FROM Staff; UPDATE Staff SET Name = Name WHERE Id = 1", r => r.RecordsAffected));
        T(() => Open("UPDATE Staff SET Name = Name; SELECT Id FROM Staff; UPDATE Staff SET Name = Name WHERE Id = 1", r => { string s = "" + r.RecordsAffected; while (r.Read()) { } s += " " + r.RecordsAffected; s += " " + r.NextResult() + " " + r.RecordsAffected; return s; }));
        T(() => Open("UPDATE Staff SET Name = Name", r => r.RecordsAffected + " " + r.FieldCount + " " + r.HasRows + " " + r.Read()));
        T(() => Open("SELECT Id FROM Staff WHERE Id = 1", r => r.GetName(1))); T(() => Open("SELECT Id FROM Staff WHERE Id = 1", r => r.GetName(-1))); T(() => Open("SELECT Id FROM Staff WHERE Id = 1", r => r.GetFieldType(3)));
        T(() => Open("SELECT Id FROM Staff WHERE Id = 1", r => { r.Read(); return r.GetInt32(-1); })); T(() => Open("SELECT Id FROM Staff WHERE Id = 1", r => { r.Read(); r.Read(); return r.GetInt32(0); })); T(() => Open("SELECT Id FROM Staff WHERE Id = 1", r => r.GetInt32(9)));
        T(() => Open("SELECT Id AS a, Name AS A FROM Staff WHERE Id = 1", r => { r.Read(); return r["A"] + " " + r["a"] + " " + r.GetOrdinal("A"); }));
        T(() => Open("SELECT Id, Name FROM Staff WHERE Id = 1", r => { r.Read(); var a = new object[3]; int k = r.GetValues(a); return k + " " + S(a[0]) + " " + S(a[1]) + " " + S(a[2]); }));
        T(() => Open("UPDATE Staff SET Name = Name", r => r.GetName(0))); T(() => Open("UPDATE Staff SET Name = Name", r => r.GetOrdinal("x")));
        // behaviours
        foreach (var b in new[] { CommandBehavior.Default, CommandBehavior.SingleResult, CommandBehavior.SingleRow, CommandBehavior.SequentialAccess, CommandBehavior.CloseConnection })
            T(() => { string s = "" + b; using (var r = new SqlCommand("SELECT Id FROM Staff ORDER BY Id; SELECT 9 AS nine", c).ExecuteReader(b)) { int k = 0; while (r.Read()) k++; s += " " + k + " " + r.FieldCount; s += " " + r.NextResult() + " " + r.FieldCount; } s += " " + c.State; if (c.State == ConnectionState.Closed) c.Open(); return s; });
        // errors
        foreach (string s in new[] { "SELECT * FROM Nope", "SELECT 1/0", "INSERT INTO Pay (Id) VALUES (9)", "SELECT 1\nSELECT * FROM Nope", "SELEKT 1", "SELECT 1/0; SELECT * FROM Nope" })
            try { new SqlCommand(s, c).ExecuteNonQuery(); Console.WriteLine("none"); }
            catch (SqlException e) {
                Console.WriteLine(e.Errors.Count + " " + e.Number + "/" + e.Class + "/" + e.State + " line " + e.LineNumber + " [" + e.Procedure + "] " + e.Source + " " + (e.Server == c.DataSource) + " " + (e.Errors[0].Message == e.Message));
                foreach (SqlError x in e.Errors) Console.WriteLine("  " + x.Number + "/" + x.Class + "/" + x.State + " line " + x.LineNumber + " [" + x.Procedure + "] " + x.Source + " " + (x.Server == c.DataSource) + " " + x);
                T(() => e.Errors[5].Message);
            }
        // transactions
        T(() => { var t = c.BeginTransaction(); string s = (t.Connection == c) + " " + t.IsolationLevel; t.Commit(); return s + " " + (t.Connection == null); });
        T(() => { using (var t = c.BeginTransaction(IsolationLevel.Serializable)) return "" + t.IsolationLevel; });
        T(() => { using (var t = c.BeginTransaction()) { var q = new SqlCommand("SELECT 1", c, t); string s = "" + (q.Transaction == t); t.Rollback(); return s + " " + (q.Transaction == null); } });
        over = true; c.Dispose(); T(() => c.State + " [" + c.ConnectionString + "] [" + c.Database + "]"); T(() => { c.Open(); return "?"; });
        Console.WriteLine("end");
    }
}
