using System;
using System.Data;
using System.Data.SqlClient;
// what the library does when it is used wrongly, and what types come back. Run on a real .NET runtime with Microsoft's
// client, and here: the lines must be the same. probe.exe CONNECTION
class Probe
{
    static int n = 0;
    static SqlConnection c;
    static string Shown(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.ToString(); }
    static string Try(int what)
    {
        SqlCommand q; SqlDataReader r; string s = "";
        switch (what)
        {
            case 1: return new SqlConnection().State.ToString();
            case 2: new SqlConnection().Open(); return "?";
            case 3: new SqlConnection("Server=x;Nonsense=1"); return "?";
            case 4: new SqlConnection("Server"); return "?";
            case 5: new SqlCommand("SELECT 1").ExecuteScalar(); return "?";
            case 6: new SqlCommand("SELECT 1", new SqlConnection("Server=x")).ExecuteScalar(); return "?";
            case 7: new SqlCommand("", c).ExecuteReader(); return "?";
            case 8: c.Open(); return "?";
            case 9: return Shown(new SqlCommand("SELECT Name FROM Staff WHERE Id = 99", c).ExecuteScalar());
            case 10: return Shown(new SqlCommand("SELECT Paid FROM Pay WHERE Id = 3", c).ExecuteScalar());
            case 11: return new SqlCommand("SELECT Id FROM Staff", c).ExecuteNonQuery().ToString();
            case 12: return new SqlCommand("UPDATE Staff SET Department = 'Sales' WHERE Id = 2; UPDATE Staff SET Department = 'Sales' WHERE Id = 2", c).ExecuteNonQuery().ToString();
            case 13: q = new SqlCommand("SELECT @a", c); q.Parameters.AddWithValue("@a", null); q.ExecuteScalar(); return "?";
            case 14: q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @id", c); q.Parameters.Add("@id", SqlDbType.Int).Value = "abc"; return Shown(q.ExecuteScalar());
            case 15: q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @id", c); q.Parameters.Add("@id", SqlDbType.Int).Value = "2"; return Shown(q.ExecuteScalar());
            case 16: q = new SqlCommand("SELECT 1", c); return Shown(q.Parameters["@x"]);
            case 17: r = new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id", c).ExecuteReader(); try { return r.GetInt32(0).ToString(); } finally { r.Close(); }
            case 18: r = new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id", c).ExecuteReader(); try { r.Read(); return r.GetString(0); } finally { r.Close(); }
            case 19: r = new SqlCommand("SELECT Paid, Id FROM Pay WHERE Id = 3", c).ExecuteReader(); try { r.Read(); return r.GetString(0); } finally { r.Close(); }
            case 20: r = new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id", c).ExecuteReader(); try { r.Read(); return Shown(r["Nope"]); } finally { r.Close(); }
            case 21: r = new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id", c).ExecuteReader(); try { r.Read(); return Shown(r[7]); } finally { r.Close(); }
            case 22: r = new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id", c).ExecuteReader(); try { new SqlCommand("SELECT 1", c).ExecuteScalar(); return "?"; } finally { r.Close(); }
            case 23: r = new SqlCommand("SELECT Id FROM Staff", c).ExecuteReader(); r.Close(); s = r.IsClosed.ToString(); r.Read(); return s;
            case 24: r = new SqlCommand("SELECT id, NAME FROM Staff WHERE Id = 1", c).ExecuteReader(); try { r.Read(); return r.GetOrdinal("name") + " " + r["ID"] + " " + r.GetName(1) + " " + r.HasRows + " " + r.FieldCount; } finally { r.Close(); }
            case 25: { SqlTransaction t = c.BeginTransaction(); try { new SqlCommand("SELECT 1", c).ExecuteScalar(); return "?"; } finally { t.Rollback(); } }
            case 26: { SqlTransaction t = c.BeginTransaction(); t.Commit(); t.Rollback(); return "?"; }
            case 27: { SqlTransaction t = c.BeginTransaction(); try { c.BeginTransaction(); return "?"; } finally { t.Dispose(); } }
            case 28: r = new SqlCommand("SELECT Id FROM Staff WHERE Id = 1; SELECT Name FROM Staff WHERE Id = 1", c).ExecuteReader(); try { r.Read(); s = r.GetInt32(0).ToString(); s += r.Read(); s += r.NextResult(); r.Read(); return s + r.GetString(0) + r.NextResult(); } finally { r.Close(); }
            case 29: new SqlCommand("SELECT 1; SELECT * FROM Nope", c).ExecuteReader().Close(); return "?";
            case 30: q = c.CreateCommand(); q.CommandText = "SELECT Id FROM Staff WHERE Name = @n AND Id = @i"; q.Parameters.Add(new SqlParameter("@n", "ANN")); q.Parameters.AddWithValue("i", 1L); return Shown(q.ExecuteScalar()) + " " + q.Parameters.Count + " " + q.Parameters["i"].ParameterName;
            case 31: q = new SqlCommand("INSERT INTO Pay (Id, Amount, Paid) VALUES (@a, @b, @c)", c); q.Parameters.AddWithValue("@a", 7); q.Parameters.AddWithValue("@b", 12.5); q.Parameters.AddWithValue("@c", DBNull.Value); return q.ExecuteNonQuery().ToString();
            case 32: return new SqlCommand("INSERT INTO Pay (Id, Amount) VALUES (7, 1)", c).ExecuteNonQuery().ToString();
            case 33: return new SqlCommand("DELETE FROM Pay WHERE Id = 7", c).ExecuteNonQuery().ToString();
            case 34: return Shown(new SqlCommand("SELECT Amount FROM Pay WHERE Id = 1", c).ExecuteScalar()) + " " + Shown(new SqlCommand("SELECT COUNT(*) FROM Pay", c).ExecuteScalar());
            case 35: return new SqlCommand("CREATE TABLE T35 (Id BIGINT NOT NULL, B BIT, S SMALLINT, F FLOAT)", c).ExecuteNonQuery().ToString();
            case 36: new SqlCommand("INSERT INTO T35 (Id, B, S, F) VALUES (5000000000, 1, 3, 2.5)", c).ExecuteNonQuery(); r = new SqlCommand("SELECT Id, B, S, F FROM T35", c).ExecuteReader(); try { r.Read(); return r.GetInt64(0) + " " + r.GetBoolean(1) + " " + r.GetInt16(2) + " " + r.GetDouble(3) + " " + r.GetDataTypeName(0) + " " + r.GetDataTypeName(1) + " " + r.GetDataTypeName(3); } finally { r.Close(); }
            case 37: r = new SqlCommand("SELECT Id FROM T35", c).ExecuteReader(); try { r.Read(); return r.GetInt32(0).ToString(); } finally { r.Close(); }
            case 38: new SqlCommand("DROP TABLE T35", c).ExecuteNonQuery(); return c.Database;
            case 39: c.ChangeDatabase("master"); s = c.Database; c.ChangeDatabase("Payroll"); return s + " " + c.Database;
            case 40: r = new SqlCommand("SELECT 1 AS a; SELECT * FROM Nope", c).ExecuteReader(); try { s = r.Read() + " " + r.Read(); s += " " + r.NextResult(); return s; } catch (SqlException e) { return s + " then " + e.Number; } finally { r.Close(); }
            case 41: q = new SqlCommand("SELECT @a", c); q.Parameters.AddWithValue("a", null); q.ExecuteScalar(); return "?";
            case 42: c.ConnectionString = "Server=y"; return "?";
            case 43: c.Close(); c.Close(); return c.State.ToString();
            case 44: c.CreateCommand().ExecuteNonQuery(); return "?";
            default: return "end";
        }
    }
    static void Main(string[] args)
    {
        c = new SqlConnection(args[0]);
        c.Open();
        for (n = 1; n <= 44; n++)
        {
            try { Console.WriteLine(n + " " + Try(n)); }
            catch (SqlException e) { Console.WriteLine(n + " SqlException " + e.Number + "/" + e.Class + "/" + e.State + " " + e.Message); }
            catch (IndexOutOfRangeException e) { Console.WriteLine(n + " IndexOutOfRange " + e.Message); }
            catch (InvalidCastException e) { Console.WriteLine(n + " InvalidCast " + e.Message); }
            catch (FormatException e) { Console.WriteLine(n + " Format " + e.Message); }
            catch (ArgumentException e) { Console.WriteLine(n + " Argument " + e.Message); }
            catch (InvalidOperationException e) { Console.WriteLine(n + " InvalidOperation " + e.Message); }
            catch (System.Data.SqlTypes.SqlNullValueException e) { Console.WriteLine(n + " SqlNullValue " + e.Message); }
        }
    }
}
