/* test_sqlwork.rex - queries that are done in steps: WITH, a SELECT in brackets behind FROM, sums of what is computed, CASE and EXISTS, two libraries.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CRTLIB OTHER", "CHGCURLIB SHOP"); o = .j~do(c); end; .local~q = .As400SqlSession~new(.j)
do t over .array~of("create table item (id integer, qty integer, name varchar(8))", "create table ords (id integer, num integer)", "insert into item values (1, 3, 'bolt'), (1, 4, 'nut'), (2, 5, null), (3, null, 'cog')", "insert into ords values (1, 7), (3, 9), (3, null), (null, 1)", "create table other/price (id integer, cost decimal(7, 2))", "insert into other/price values (1, 2.50), (2, 10.25)"); g = ask(t); call check "  ok:" t, \g~abbrev("ERROR"), g; end
say "sums of what is computed"
call is "select max(qty * 2), min(qty - 1), count(qty + 1), count(10) from item", "10|2|3|4", "MAX, MIN and COUNT"; call is "select id, max(qty * 2) as m from item group by id having max(qty * 2) > 6 order by m desc", "2|10;1|8", "with GROUP BY, HAVING and ORDER BY"
call is "select id * 2, count(distinct qty + 1) from item group by id * 2 order by 1", "2|2;4|1;6|0", "GROUP BY of what is computed"; call is "select i.id, max(i.qty + o.num) from item i join ords o on o.id = i.id group by i.id order by 1", "1|11;3|NULL", "over a join"
call is "select id from item group by id having not (count(*) = 2) order by id", "2;3", "HAVING NOT"; call is "select max(upper(name)) from item", "NUT", "a text"
say "WITH"
call is "with c as (select id, sum(qty) as s from item group by id) select * from c order by id", "1|7;2|5;3|NULL", "WITH"; call is "with c (x) as (select id + 1 from item where id > 1), d as (select x from c where x < 4) select i.name, d.x from d join item i on i.id = d.x", "cog|3", "two of them, with names, in a join"
call is "with r (n) as (select id from item where qty = 3 union all select n + 1 from r where n < 5) select n from r order by n", "1;2;3;4;5", "one that reads itself"; call is "with item as (select id from ords where num = 9) select * from item", "3", "a name that a table has as well"
call is "select id, qty from item where id = 2 union select * from (select 9 as a, 8 as b from item where id = 2) x order by 1", "2|5;9|8", "in a UNION"; call heads "with c (abc) as (select id from item) select abc as x, abc from c", "X ABC"
call refuses "with c as (select id + 1 from item) select * from c", "-153 42908"; call refuses "with c (a, b) as (select id from item) select * from c", "-158 42811"; call refuses "with r (n) as (select n from r) select * from r", "-345 42836"; .As400SqlWork~rounds = 20; call refuses "with r (n) as (select id from item union all select n from r) select * from r", ""; .As400SqlWork~rounds = 1000; call refuses "with c as (select nope from item) select * from c", "-206 42703"
say "a SELECT in brackets"
call is "select q.id, i.name from (select id, max(qty) as m from item group by id) q join item i on i.id = q.id and i.qty = q.m order by 1", "1|nut;2|NULL", "behind FROM, in a join"; call is "select x.p from table (select id, qty from item) as x (p, q) where x.q = 4", "1", "TABLE and names of its columns"
call is "select i.name from item i, (select id from ords where num = 9) o where o.id = i.id", "cog", "behind a comma"; call is "select count(*) from (select id from item union select num from ords) q", "6", "a UNION in it"; call is "select max(s) from (select sum(qty) as s from (select qty, id from item where qty > 3) a group by id) b", "5", "one in the other"
call refuses "select * from (select id from item)", "-104 42601"
say "CASE and EXISTS"
call is "select id from item where case when qty > 3 then 1 else 0 end = 1 order by id", "1;2", "CASE in WHERE"; call is "select * from item where case name when 'nut' then 1 end = 1", "1|4|nut", "with all columns, and none more"
call is "select i.name, case when i.id = 1 then o.num else i.id end from item i join ords o on o.id = i.id where o.num > 1 order by 1", "bolt|7;cog|3;nut|7", "CASE over a join"
call is "select id from item where exists (select * from ords where ords.id = item.id and num > 8) or qty = 5 order by id", "2;3", "EXISTS beside OR"; call is "select id from item where not exists (select 1 from ords where ords.id = item.qty) and id < 3 order by id", "1;2", "NOT EXISTS beside AND"
say "ORDER BY over a join"
call is "select i.name from item i join ords o on o.id = i.id where o.num = 7 order by i.qty desc", "nut;bolt", "by what the list does not show"; call is "select i.name, o.num from item i join ords o on o.id = i.id order by 2, 1 desc", "nut|7;bolt|7;cog|9;cog|NULL", "NULL is the last"; call is "select i.name from item i join ords o on o.id = i.id order by num desc, name fetch first 2 rows only", "cog;cog", "and the first of DESC"
call is "select i.id, sum(num) from item i, ords o where o.id = i.id group by i.id order by sum(num) desc", "1|14;3|9", "by a sum"; call is "select distinct i.id, o.num from item i join ords o on o.id = i.id order by i.id desc, o.num offset 1 rows", "3|NULL;1|7", "DISTINCT"; call is "select i.id + o.num from item i join ords o on o.id = i.id where num > 1 order by o.num, i.qty", "8;8;12", "beside what is computed"
call is "select * from item i join ords o on o.id = i.id where o.num = 7 order by i.qty * -1", "1|4|nut|1|7;1|3|bolt|1|7", "and with *"
say "two libraries"
call is "select i.name, p.cost from item i join other/price p on p.id = i.id order by 1", "bolt|2.50;nut|2.50;NULL|10.25", "a join"; call is "select name from item where id in (select id from other/price where cost > 3)", "NULL", "a subquery"; call is "select i.id, max(i.qty * p.cost) from item i, other/price p where p.id = i.id group by i.id order by 1", "1|10.00;2|51.25", "and sums of it"
say "one file twice behind a comma"
call is "select a.id, b.qty from item a, item b where a.id = b.id and a.id < 3 order by 1, 2", "1|3;1|3;1|4;1|4;2|5", "its WHERE counts, which was ignored in every version before"; call is "select count(*) from item a, item b where b.qty = 5", "4", "with a sum"; call is "select a.id, c.num from item a, item b, ords c where a.id = b.id and c.id = b.id and b.qty = 3", "1|7;1|7", "three files"
call is "select i.name, o.num from item i cross join ords o where o.num > 7 and i.id = 1 order by 1", "bolt|9;nut|9", "CROSS JOIN"; call is "select i.id, count(*) from item i cross join ords o where i.id = o.id group by i.id order by 1", "1|2;3|2", "  and in groups"
say "what stays behind"
call check "no file in QTEMP", .j~temporary~objects("*FILE")~items = 0, .j~temporary~objects("*FILE")~items; call is "select count(*) from item", "4", "the files are as they were"
o = .j~do("RUNSQL SQL('with c as (select id from item) select count(*) as n from c')"); call check "RUNSQL shows it", o~ok & o~text~pos("N") > 0, o~text; ignore = .j~do("CRTUSRPRF ANN"); ignore = .j~do("GRTOBJAUT OTHER/PRICE *FILE *PUBLIC *EXCLUDE"); ignore = .j~do("GRTOBJAUT SHOP/ORDS *FILE *PUBLIC *EXCLUDE"); a = .s~newJob("A", "ANN"); ignore = a~do("CHGCURLIB SHOP")
do t over .array~of("select i.id from item i join other/price p on p.id = i.id", "with c as (select id from ords) select * from c", "select max(num * 2) from ords"); o = a~do("RUNSQL SQL('"t"')"); call check "rights count: " t, \o~ok & o~text~pos("CPF2189") + o~text~pos("not authorized") > 0, o~text; end
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
ask: procedure; use arg t; signal on syntax; a = .q~execute(t); if \a~isQuery then return a~updateCount
  w = .array~new; do r over a~rows; l = .array~new; do i = 1 to a~columns~items; v = r[i]; if v == .nil then v = "NULL"; if v~datatype("N") then v = v + 0; l~append(v~strip("T")); end; w~append(l~toString("L", "|")); end; return w~toString("L", ";")
syntax: m = condition("O")~additional[1]; if m~isA(.As400Message) then do; x = as400SqlState(m); return "ERROR" x[2] x[1] m~string; end; return "ERROR" m
is: procedure; got = ask(arg(1)); call check arg(3)":" arg(1), got == arg(2), got " and not " arg(2); return
refuses: procedure; got = ask(arg(1)); call check "refused:" arg(1), got~abbrev(("ERROR" arg(2))~strip), got; return
heads: procedure; a = .q~execute(arg(1)); t = ""; i = 0; do c over a~columns; i += 1; t = t c~label(i); end; call check "names:" arg(1), t~strip == arg(2), t; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(500)~strip
  return
::requires "As400System.cls"
