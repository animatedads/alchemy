using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Threading;
using System.Threading.Tasks;
class Box { public int N; public async Task Add(int k) { await Task.CompletedTask; N += k; } public virtual async Task<string> Name() { return await Task.FromResult("box" + N); } }
class Big : Box { public override async Task<string> Name() { string s = await base.Name(); return s + "!"; } }
struct Two { public int A; public string B; public async Task<int> Sum(int k) { int x = A; await Task.CompletedTask; return x + k; } }
class P {
    static SqlConnection c;
    static string S(object o) { if (o == null) return "null"; if (o is DBNull) return "DBNull"; return o.GetType().Name + ":" + o; }
    static void How(string what, Func<Task> f) { Task t; try { t = f(); } catch (Exception e) { Console.WriteLine(what + " THROWS " + e.GetType().Name + " " + e.Message.Replace("\n", " | ")); return; } string s = what + " " + t.Status + " " + t.IsCompleted + t.IsFaulted + t.IsCanceled + t.IsCompletedSuccessfully; try { t.Wait(); } catch (Exception e) { s += " " + e.GetType().Name + " [" + e.Message.Replace("\n", " | ") + "] " + e.InnerException.GetType().Name + " " + (t.Exception.InnerException == e.InnerException); } Console.WriteLine(s); }
    static async Task Throws(int k) { if (k == 0) throw new InvalidOperationException("zero"); await Task.CompletedTask; if (k == 1) throw new ArgumentException("one"); Console.WriteLine("no throw " + k); }
    static async Task<int> Deep(int k) { if (k == 0) return 0; return 1 + await Deep(k - 1); }
    static async Task<int> Clean() { int k = 0; try { k = 1; await Throws(1); k = 2; } catch (ArgumentException e) { k += 10; await Task.CompletedTask; Console.WriteLine("in catch " + e.Message); } finally { await Task.CompletedTask; k += 100; } return k; }
    static async Task<int> Rethrow() { try { await Throws(0); return 1; } finally { await Task.CompletedTask; Console.WriteLine("in finally"); } }
    static async void Fire() { await Task.CompletedTask; Console.WriteLine("fired"); }
    static async Task<List<string>> All() { var l = new List<string>(); for (int i = 1; i <= 3; i++) { using (var q = new SqlCommand("SELECT Name FROM Staff WHERE Id = @i", c)) { q.Parameters.AddWithValue("@i", i); l.Add((string)await q.ExecuteScalarAsync().ConfigureAwait(false)); } } return l; }
    static async Task<int> Main(string[] args) {
        c = new SqlConnection(args[0]);
        How("scalar closed", () => new SqlCommand("SELECT 1", c).ExecuteScalarAsync());
        How("nonquery closed", () => new SqlCommand("SELECT 1", c).ExecuteNonQueryAsync()); How("reader closed", () => new SqlCommand("SELECT 1", c).ExecuteReaderAsync());
        How("scalar none", () => new SqlCommand("SELECT 1").ExecuteScalarAsync()); How("nonquery none", () => new SqlCommand("SELECT 1").ExecuteNonQueryAsync()); How("reader none", () => new SqlCommand("SELECT 1").ExecuteReaderAsync());
        How("open empty", () => new SqlConnection().OpenAsync());
        How("open", () => c.OpenAsync()); How("open twice", () => c.OpenAsync());
        How("scalar text", () => new SqlCommand("", c).ExecuteScalarAsync()); How("nonquery text", () => new SqlCommand("", c).ExecuteNonQueryAsync()); How("reader text", () => new SqlCommand("", c).ExecuteReaderAsync());
        How("scalar error", () => new SqlCommand("SELECT * FROM Nope", c).ExecuteScalarAsync()); How("nonquery error", () => new SqlCommand("SELECT * FROM Nope", c).ExecuteNonQueryAsync()); How("reader error", () => new SqlCommand("SELECT * FROM Nope", c).ExecuteReaderAsync());
        SqlDataReader r = await new SqlCommand("SELECT Id, Name FROM Staff ORDER BY Id; SELECT 1/0", c).ExecuteReaderAsync(CommandBehavior.Default, CancellationToken.None);
        How("busy", () => new SqlCommand("SELECT 1", c).ExecuteScalarAsync()); How("busy nonquery", () => new SqlCommand("SELECT 1", c).ExecuteNonQueryAsync());
        Console.WriteLine(await r.ReadAsync() + " " + await r.IsDBNullAsync(0) + " " + await r.GetFieldValueAsync<int>(0) + " " + r.GetFieldValue<string>(1));
        How("next error", () => r.NextResultAsync()); r.Close(); How("read closed", () => r.ReadAsync()); How("next closed", () => r.NextResultAsync());
        using (var t = c.BeginTransaction()) { How("transaction", () => new SqlCommand("SELECT 1", c).ExecuteScalarAsync()); }
        How("throws 0", () => Throws(0)); How("throws 1", () => Throws(1)); How("throws 2", () => Throws(2));
        try { await Throws(0); } catch (InvalidOperationException e) { Console.WriteLine("await gives " + e.Message); }
        Console.WriteLine(await Deep(12) + " " + await Clean()); try { await Rethrow(); } catch (Exception e) { Console.WriteLine(e.GetType().Name); }
        Fire(); var b = new Big(); await b.Add(4); await b.Add(5); Console.WriteLine(await b.Name() + " " + b.N); var w = new Two { A = 3 }; Console.WriteLine(await w.Sum(4));
        foreach (string s in await All()) Console.Write(s + ","); Console.WriteLine();
        Func<int, Task<int>> f = async x => { await Task.CompletedTask; return x * 2; }; Console.WriteLine(await f(21));
        Task<int> a1 = Deep(1), a2 = Deep(2); await Task.WhenAll(a1, a2); int[] both = await Task.WhenAll(a1, a2, f(4)); Console.WriteLine(both.Length + " " + both[0] + both[1] + both[2]);
        try { await Task.WhenAll(Throws(0), Throws(1)); } catch (Exception e) { Console.WriteLine("all " + e.GetType().Name + " " + e.Message); }
        Console.WriteLine(Task.CompletedTask.Status + " " + Task.FromResult("x").Result); decimal m = (decimal)(await new SqlCommand("SELECT Amount FROM Pay WHERE Id = 1", c).ExecuteScalarAsync()); Console.WriteLine(m);
        How("from exception", () => Task.FromException(new Exception("made"))); 
        await c.CloseAsync2(); Console.WriteLine(c.State); await Throws(0); return 7;
    }
}
static class X { public static Task CloseAsync2(this SqlConnection c) { c.Close(); return Task.CompletedTask; } }
