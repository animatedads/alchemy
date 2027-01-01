using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Threading.Tasks;
class P {
    static string cs; static int depth;
    static async Task<SqlConnection> Open() { var c = new SqlConnection(cs); Console.WriteLine("opening"); await c.OpenAsync(); Console.WriteLine("opened"); return c; }
    static async Task<string> Name(int id) {
        using (var c = await Open()) { using (var q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @i", c)) { q.Parameters.AddWithValue("@i", id); depth++; string s = (string)await q.ExecuteScalarAsync(); Console.WriteLine("got " + s + " " + depth); return s; } }
    }
    static async Task Rows(SqlConnection c, List<string> into) { using (var r = await new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id", c).ExecuteReaderAsync()) { while (await r.ReadAsync()) into.Add(r.GetInt32(0) + r.GetString(1)); } }
    static async Task<int> Fails(int k) { using (var c = await Open()) { try { return (int)await new SqlCommand(k == 0 ? "SELECT 1/0" : "SELECT " + k, c).ExecuteScalarAsync(); } finally { Console.WriteLine("closing " + k); } } }
    static async Task Nested(int n) { if (n == 0) { await Task.Yield(); Console.WriteLine("bottom"); return; } await Nested(n - 1); Console.WriteLine("up " + n); }
    static int Blocking() { return Fails(5).Result + Fails(6).GetAwaiter().GetResult(); }
    static async Task<int> Main(string[] args) {
        cs = args[0];
        Task<string> t = Name(1); Console.WriteLine("meanwhile " + t.IsCompleted + " " + t.Status); Console.WriteLine(await t + " " + t.IsCompleted + " " + t.Status);
        using (var c = await Open()) { var l = new List<string>(); Task r = Rows(c, l); Console.WriteLine("rows so far " + l.Count); await r; Console.WriteLine(string.Join(",", l)); }
        try { await Fails(0); } catch (SqlException e) { Console.WriteLine("failed " + e.Number); }
        Task<int> bad = Fails(0); Console.WriteLine("not yet " + bad.IsFaulted); try { bad.Wait(); } catch (AggregateException e) { Console.WriteLine(e.InnerException.GetType().Name + " " + bad.IsFaulted + " " + (bad.Exception == null)); }
        Console.WriteLine(await Fails(7)); Console.WriteLine(Blocking()); await Nested(3);
        string total = ""; for (int i = 1; i <= 3; i++) total += await Name(i) + ";"; Console.WriteLine(total + depth);
        Task<string> a = Name(2); string first = await a; string again = await a; Console.WriteLine(first == again);
        Func<Task> later = async () => { Console.WriteLine("lambda"); using (var c = await Open()) Console.WriteLine(c.State); }; await later();
        return depth;
    }
}
