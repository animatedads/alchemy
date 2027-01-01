using System;
using System.Data.SqlClient;
class P {
    static void Try(string what, Action a) { try { a(); } catch (Exception e) { Console.WriteLine(what + " " + e.GetType().Name + ": " + e.Message); } }
    static void Main(string[] args) {
        Console.WriteLine(typeof(SqlConnection).Assembly.GetName().Name + " " + typeof(SqlConnection).Assembly.GetName().Version);
        Guid g = new Guid("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11");
        Console.WriteLine(g);
        Console.WriteLine(g.ToString() + " " + g.ToString("N") + " " + g.ToString("B") + " " + g.ToString("P") + " " + g.ToString("D"));
        Guid h = Guid.Parse("{A0EEBC99-9C0B-4EF8-BB6D-6BB9BD380A11}");
        Guid i = new Guid(" (A0EEBC999C0B4EF8BB6D6BB9BD380A11) ".Trim().Trim('(', ')'));
        Console.WriteLine((g == h) + " " + (g != h) + " " + g.Equals(i) + " " + g.CompareTo(Guid.Empty) + " " + Guid.Empty.CompareTo(g) + " " + h);
        Console.WriteLine(Guid.Empty);
        Console.WriteLine(new Guid());
        object o = g, p = h;
        Console.WriteLine(o.Equals(p) + " " + (o == p) + " " + o);
        Console.WriteLine($"[{g}] " + string.Format("{0:N}", g));
        Guid r; bool ok = Guid.TryParse("nonsense", out r);
        Console.WriteLine(ok + " " + r);
        ok = Guid.TryParse("a0eebc999c0b4ef8bb6d6bb9bd380a11", out r);
        Console.WriteLine(ok + " " + r);
        Try("short", () => new Guid("1234"));
        Try("bad", () => Guid.Parse("zzeebc99-9c0b-4ef8-bb6d-6bb9bd380a11"));
        Try("null", () => new Guid((string)null));
        Console.WriteLine(Guid.NewGuid().ToString().Length + " " + (Guid.NewGuid() != Guid.NewGuid()) + " " + Guid.NewGuid().ToString()[14]);
        using (var c = new SqlConnection(args[0])) {
            c.Open();
            new SqlCommand("CREATE TABLE GuidT (Id int, Ref uniqueidentifier NULL, N nvarchar(5) NULL)", c).ExecuteNonQuery();
            var cmd = new SqlCommand("INSERT INTO GuidT VALUES (1, @r, N'a')", c); cmd.Parameters.AddWithValue("@r", g);
            Console.WriteLine(cmd.ExecuteNonQuery());
            cmd = new SqlCommand("INSERT INTO GuidT VALUES (2, @r, NULL)", c); cmd.Parameters.Add("@r", System.Data.SqlDbType.UniqueIdentifier).Value = DBNull.Value;
            Console.WriteLine(cmd.ExecuteNonQuery());
            using (var d = new SqlCommand("SELECT Id, Ref, N FROM GuidT ORDER BY Id", c).ExecuteReader()) {
                Console.WriteLine(d.GetFieldType(0).Name + " " + d.GetFieldType(1).Name + " " + d.GetFieldType(2).FullName);
                Console.WriteLine(d.GetDataTypeName(0) + " " + d.GetDataTypeName(1) + " " + d.GetDataTypeName(2));
                while (d.Read()) {
                    object v = d.GetValue(1);
                    Console.WriteLine(d.GetInt32(0) + " " + d.IsDBNull(1) + " [" + v + "]");
                    if (!d.IsDBNull(1)) { Guid q = d.GetGuid(1); Console.WriteLine((q == g) + " " + q + " " + ((Guid)d["Ref"]).ToString("N")); }
                }
            }
            object s = new SqlCommand("SELECT Ref FROM GuidT WHERE Id = 1", c).ExecuteScalar();
            Console.WriteLine(s + " " + (s is Guid) + " " + s.GetType().Name + " " + ((Guid)s == g));
        }
        Console.WriteLine("end");
    }
}
