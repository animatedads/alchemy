using System;
using System.Data.SqlClient;
using System.Threading.Tasks;
class P {
    static SqlConnection c;
    static async Task<int> One() { return (int)await new SqlCommand("SELECT 1", c).ExecuteScalarAsync(); }
    static async Task Say(Task<int> t, string s) { int k = await t; Console.WriteLine(s + k); }
    static async Task Bad() { await Task.CompletedTask; throw new Exception("bad"); }
    static void Try(string w, Action a) { try { a(); Console.WriteLine(w + " fine"); } catch (Exception e) { Console.WriteLine(w + " " + e.GetType().Name + " " + e.Message); } }
    static async Task Main(string[] args) {
        c = new SqlConnection(args[0]);
        Try("sync before", () => new SqlCommand("SELECT 1", c).ExecuteScalar()); Try("async", () => new SqlCommand("SELECT 1", c).ExecuteScalarAsync().GetAwaiter().GetResult()); Try("sync after a fault", () => new SqlCommand("SELECT 1", c).ExecuteScalar());
        await c.OpenAsync(); await One(); c.Close(); Try("sync after a success", () => new SqlCommand("SELECT 1", c).ExecuteNonQuery()); c.Open();
        var t = One(); var a = Say(t, "a"); var b = Say(t, "b"); await a; await b;
        var bad = Bad(); Console.WriteLine((bad.Exception == bad.Exception) + " " + (bad.Exception.InnerException == bad.Exception.InnerException) + " " + bad.Exception.Message);
        AggregateException x = null, y = null; try { bad.Wait(); } catch (AggregateException e) { x = e; } try { bad.Wait(); } catch (AggregateException e) { y = e; } Console.WriteLine((x == y) + " " + (x.InnerException == y.InnerException));
        var all = Task.WhenAll(Bad(), Task.CompletedTask, Bad()); try { all.Wait(); } catch (AggregateException e) { Console.WriteLine(e.Message); } Console.WriteLine(all.Status);
        Console.WriteLine((await Task.WhenAll(new Task<int>[0])).Length);
        using (var r = await new SqlCommand("SELECT Id, Name FROM Staff WHERE Id = 1", c).ExecuteReaderAsync()) { await r.ReadAsync(); Console.WriteLine(r.GetFieldValue<object>(1) + " " + r.GetFieldValue<int>(0)); Try("cast", () => r.GetFieldValue<long>(0)); }
        Task<int> many = Task.FromResult(0); for (int i = 0; i < 30; i++) { int k = await many; many = One(); } Console.WriteLine("many " + await many);
    }
}
