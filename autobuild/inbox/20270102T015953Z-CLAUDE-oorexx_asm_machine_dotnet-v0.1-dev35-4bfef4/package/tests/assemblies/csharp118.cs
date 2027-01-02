using System.Text; using System.Text.RegularExpressions;
var inventory = new List<Item> { new("Bolt", 0.25m, 400), new("Nut", 0.10m, 1200), new("Gear", 12.5m, 8) };
foreach (var (name, price, qty) in inventory) Console.WriteLine($"{name,-10}|{price,8:F2}|{qty,6:N0}");
Console.WriteLine(inventory[0]); Console.WriteLine(inventory[0] with { Qty = 1 } == inventory[0]);
var total = inventory.Sum(i => i.Price * i.Qty); Console.WriteLine($"Total {total:F2}");
string Kind(object o) => o switch { int n when n > 10 => "big", int => "small", string { Length: > 3 } s => "text " + s, null => "null", Item { Qty: < 10 } i => "rare " + i.Name, _ => "other" };
foreach (var o in new object?[] { 5, 50, "hello", "x", null, inventory[2] }) Console.WriteLine(Kind(o));
var groups = from i in inventory group i by i.Price > 1 into g orderby g.Key select new { g.Key, Names = string.Join(",", g.Select(x => x.Name)) };
foreach (var g in groups) Console.WriteLine(g);
Console.WriteLine("""
  {"raw": "string"}
  """);
var sb = new StringBuilder(); for (int i = 0; i < 3; i++) sb.Append(i).Append(';'); sb.AppendLine(); sb.Append($"x={sb.Length}"); Console.WriteLine(sb);
record Item(string Name, decimal Price, int Qty);
