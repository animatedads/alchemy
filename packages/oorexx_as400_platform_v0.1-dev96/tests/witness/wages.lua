-- a small payroll: tables, closures, strings, a pattern, floating point, a file
local staff = { {name="SMITH", hours=42, rate=10.5}, {name="JONES", hours=38, rate=14}, {name="BROWN", hours=8, rate=10} }
local function tax(limit, percent) return function(gross) if gross <= limit then return 0 end return (gross - limit) * percent / 100 end end
local due, total = tax(100, 20), 0
table.sort(staff, function(a, b) return a.name < b.name end)
local out = assert(io.open("wages.txt", "w"))
for i, p in ipairs(staff) do local g = p.hours * p.rate; total = total + g; out:write(string.format("%-8s%9.2f%8.2f\n", p.name, g, due(g))) end
out:close()
for l in io.lines("wages.txt") do print(l) end
print(string.format("%-8s%9.2f", "TOTAL", total), ("wages.txt"):gsub("%.txt$", ".old"))
print(math.maxinteger, 7 // 2, 7 / 2, 2^0.5, 10 % 3, 1e15, 0x7f << 4)
print(pcall(function() error({code = 42}) end))
print(select(2, pcall(error, "a fault")), #arg, arg[1])
