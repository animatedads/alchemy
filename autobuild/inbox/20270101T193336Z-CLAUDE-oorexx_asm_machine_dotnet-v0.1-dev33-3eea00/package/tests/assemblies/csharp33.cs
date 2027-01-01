using System;
using System.Data;
using System.Data.SqlClient;
class P {
    static SqlConnection c;
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    static void T(SqlDbType t, object v) { if (c.State == ConnectionState.Closed) { Console.WriteLine("(reopened)"); c.Open(); } try { var q = new SqlCommand("SELECT @p", c); q.Parameters.Add("@p", t).Value = v; Console.WriteLine(t + " " + S(v) + " -> " + S(q.ExecuteScalar())); } catch (Exception e) { Console.WriteLine(t + " " + S(v) + " " + e.GetType().Name + " " + e.Message); } }
    static void Main(string[] args) {
        string tail = args[0].Substring(args[0].IndexOf(';'));
        c = new SqlConnection(args[0]); c.Open(); Console.WriteLine(c.ConnectionString.Substring(c.ConnectionString.IndexOf(';')));
        c.Close(); Console.WriteLine(c.ConnectionString.Substring(c.ConnectionString.IndexOf(';')));
        c.ConnectionString = args[0] + ";Persist Security Info=true"; c.Open(); Console.WriteLine(c.ConnectionString == args[0] + ";Persist Security Info=true"); c.Close();
        c.ConnectionString = args[0].Replace("Password=", "pwd = ") + ";;Application Name='a;b'; "; c.Open(); Console.WriteLine(c.ConnectionString.Substring(c.ConnectionString.IndexOf(';')));
        foreach (object v in new object[] { "3000000000", "-4", "+4", "1.5", "1,000", "1e3", "0x10", 5000000000L, -5000000000L, 3.5, 2.5000001, -2.5, -3.5, 1e10, 3.5m, 0.5m, -1.5m, double.NaN, 'x', new Guid("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11"), new DateTime(2026, 1, 2) }) T(SqlDbType.Int, v);
        foreach (object v in new object[] { "-1.50", "+1.5", "1,000", "1e3", ".5", "5.", "$1", "-", 0.1, 1.0/3, 'x' }) T(SqlDbType.Decimal, v);
        foreach (object v in new object[] { "-1.50", "1,000", "1e3", ".5", 0.1m, 1.10m, 'x' }) T(SqlDbType.Float, v);
        foreach (object v in new object[] { "TRUE", " false ", "0", 0, 0.0, 0.5, 0m }) T(SqlDbType.Bit, v);
        foreach (object v in new object[] { -1, "256", 255.4, 255.5, "-0" }) T(SqlDbType.TinyInt, v);
        foreach (object v in new object[] { 40000, "40000" }) T(SqlDbType.SmallInt, v);
        foreach (object v in new object[] { "9223372036854775808", 9.3e18 }) T(SqlDbType.BigInt, v);
        foreach (object v in new object[] { 'x', 1.10m, 0.1, 1e20, false, (byte)4, new DateTime(2026, 1, 2, 3, 4, 5), new Guid("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11") }) T(SqlDbType.NVarChar, v);
        foreach (object v in new object[] { "12.5", 12, 1.23456m, 1.23455m, -1.5 }) T(SqlDbType.Money, v);
        foreach (object v in new object[] { 0.1f, 1.5, "1.5", 2 }) T(SqlDbType.Real, v);
        foreach (object v in new object[] { "2026-01-02", "nonsense", 5 }) T(SqlDbType.DateTime, v);
        T(SqlDbType.SmallDateTime, new DateTime(2026, 2, 3, 4, 5, 30)); T(SqlDbType.SmallDateTime, new DateTime(2026, 2, 3, 4, 5, 29));
        foreach (object v in new object[] { "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11", "zz", 5 }) T(SqlDbType.UniqueIdentifier, v);
        c.Close(); Q.More(args[0]); Console.WriteLine("end");
    }
}
class Q {
    public static void More(string cs) {
        var c = new SqlConnection(cs.Replace("Database=Payroll", "Database=Nowhere") + ";Pooling=false");
        try { c.Open(); } catch (SqlException e) { Console.WriteLine(e.Errors.Count + " " + e.Number + " " + e.State + " " + e.Class + " " + e.LineNumber); foreach (SqlError x in e.Errors) Console.WriteLine("  " + x.Number + "/" + x.Class + "/" + x.State + " line " + x.LineNumber + " [" + x.Message + "]"); }
        Console.WriteLine(c.State);
        c = new SqlConnection(cs); c.Open();
        foreach (Func<SqlDataReader, object> f in new Func<SqlDataReader, object>[] { r => r[0], r => r.GetInt32(0), r => r.GetString(1), r => r.GetValues(new object[2]) })
            try { var r = new SqlCommand("SELECT Id, Name FROM Staff", c).ExecuteReader(); r.Read(); r.Close(); Console.WriteLine(f(r)); } catch (Exception e) { Console.WriteLine(e.GetType().Name + " " + e.Message); }
        foreach (string s in new[] { "SELECT 1/0; SELECT 9", "SELECT 1; SELECT 1/0; SELECT 9" }) {
            try { Console.WriteLine("scalar " + new SqlCommand(s, c).ExecuteScalar()); } catch (SqlException e) { Console.WriteLine("scalar " + e.Number); }
            SqlDataReader r = null;
            try { r = new SqlCommand(s, c).ExecuteReader(); string t = "reader"; do { while (r.Read()) t += " " + r[0]; t += ";"; } while (r.NextResult()); Console.WriteLine(t); } catch (SqlException e) { Console.WriteLine("reader " + e.Number + " " + (r == null)); }
            if (r != null) { try { Console.WriteLine("again " + r.NextResult() + " " + r.FieldCount); } catch (Exception e) { Console.WriteLine("again " + e.GetType().Name + " " + e.Message); } r.Close(); }
        }
    }
}
