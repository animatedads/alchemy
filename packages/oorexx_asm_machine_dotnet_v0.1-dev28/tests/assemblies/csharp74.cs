using System;
class P { static void Main() { foreach (string s in new[] { "1", "17", "123", "2026", "202612", "20261231", "x", "", " ", "hello", "-1", "99999999999", "True" }) { try { var d = DateTime.Parse(s); Console.WriteLine("[" + s + "] " + d.ToString("s")); } catch (Exception e) { Console.WriteLine("[" + s + "] " + e.GetType().Name + " " + e.Message); } } } }
