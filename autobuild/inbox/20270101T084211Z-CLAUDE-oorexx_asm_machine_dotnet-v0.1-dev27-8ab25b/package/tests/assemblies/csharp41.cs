using System;
using System.Data.SqlClient;
using System.Threading.Tasks;
class P {
    static void Show(string w, Task t) { bool b = t.IsCompleted; t.Wait(); Console.WriteLine(w + " " + b); }
    static void Main(string[] args) {
        string cs = args[0];
        var a = new SqlConnection(cs); Show("first", a.OpenAsync()); var b = new SqlConnection(cs); Show("second, first open", b.OpenAsync()); a.Close();
        var c = new SqlConnection(cs); Show("one idle", c.OpenAsync()); var d = new SqlConnection(cs); Show("none idle", d.OpenAsync()); b.Dispose(); c.Close(); d.Close();
        for (int i = 0; i < 4; i++) { var e = new SqlConnection(cs); Show("idle " + (3 - i), e.OpenAsync()); }
        string np = cs + ";Pooling=false"; var f = new SqlConnection(np); Show("no pool", f.OpenAsync()); f.Close(); f = new SqlConnection(np); Show("no pool again", f.OpenAsync());
        string other = cs + ";Application Name=x"; var g = new SqlConnection(other); g.Open(); g.Close(); g = new SqlConnection(other); Show("after a plain Open", g.OpenAsync()); g.Close(); Show("the same object", g.OpenAsync());
        g.Close(); g.Open(); Show("query", new SqlCommand("SELECT 1", g).ExecuteScalarAsync());
    }
}
