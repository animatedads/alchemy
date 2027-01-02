using System;
using System.Data;
using System.Data.SqlClient;
using System.Threading.Tasks;
class P {
    static int n; static SqlConnection c;
    static void T(Func<string> f) { n++; try { Console.WriteLine(n + " " + f()); } catch (Exception e) { Console.WriteLine(n + " " + e.GetType().Name + " " + e.Message.Replace("\n", " | ")); } }
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    static async Task<int> Count(string table) { using (var q = new SqlCommand("SELECT COUNT(*) FROM " + table, c)) { object o = await q.ExecuteScalarAsync(); return (int)o; } }
    static async Task<string> Names() { string s = ""; using (var r = await new SqlCommand("SELECT Name FROM Staff ORDER BY Id", c).ExecuteReaderAsync()) while (await r.ReadAsync()) s += r.GetString(0) + ";"; await Task.CompletedTask; return s; }
    static async Task Both() { int a = await Count("Staff"); Console.WriteLine("staff " + a); try { await Count("Nope"); } catch (SqlException e) { Console.WriteLine("caught " + e.Number); } finally { Console.WriteLine("finally"); } Console.WriteLine(await Names()); }
    static async Task<int> Main(string[] args) {
        c = new SqlConnection(args[0]); await c.OpenAsync(); Console.WriteLine(c.State);
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @id", c); q.Parameters.Add("@id", SqlDbType.Int).Value = 1; q.Prepare(); string a = (string)q.ExecuteScalar(); q.Parameters["@id"].Value = 2; return a + ", " + q.ExecuteScalar(); });
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @id", c); q.Parameters.AddWithValue("@id", 1); q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT Name FROM Staff WHERE Name = @n", c); q.Parameters.Add("@n", SqlDbType.NVarChar).Value = "ann"; q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT @d", c); q.Parameters.Add("@d", SqlDbType.Decimal).Value = 1m; q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT 1", c); q.Prepare(); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("SELECT 1"); q.Prepare(); return "?"; });
        T(() => { var q = new SqlCommand("sp_who", c) { CommandType = CommandType.StoredProcedure }; return "" + q.ExecuteNonQuery(); });
        T(() => { var q = new SqlCommand("dbo.Nothing", c) { CommandType = CommandType.StoredProcedure }; q.Parameters.AddWithValue("@a", 1); return S(q.ExecuteScalar()); });
        T(() => { var q = new SqlCommand("Staff", c) { CommandType = CommandType.TableDirect }; return S(q.ExecuteScalar()); });
        T(() => { using (var r = new SqlCommand("SELECT Name FROM Staff ORDER BY Id", c).ExecuteReaderAsync().GetAwaiter().GetResult()) { bool b = r.ReadAsync().GetAwaiter().GetResult(); return b + r.GetString(0) + r.ReadAsync().Result + r.GetString(0) + r.NextResultAsync().Result + r.IsClosed; } });
        T(() => S(new SqlCommand("SELECT 5", c).ExecuteScalarAsync().Result) + " " + new SqlCommand("UPDATE Staff SET Name = Name", c).ExecuteNonQueryAsync().Result);
        T(() => S(new SqlCommand("SELECT * FROM Nope", c).ExecuteScalarAsync().Result));
        T(() => S(new SqlCommand("SELECT * FROM Nope", c).ExecuteScalarAsync().GetAwaiter().GetResult()));
        T(() => { var t = new SqlCommand("SELECT 1", c).ExecuteScalarAsync(); t.Wait(); return t.IsCompleted + " " + t.Status + " " + t.IsFaulted; });
        T(() => { var t = Count("Staff"); return t.Result + " " + Task.FromResult(4).Result; });
        await Both();
        try { await new SqlCommand("SELECT 1").ExecuteScalarAsync(); } catch (Exception e) { Console.WriteLine(e.GetType().Name + " " + e.Message); }
        c.Close(); Console.WriteLine("end " + c.State); return 3;
    }
}
