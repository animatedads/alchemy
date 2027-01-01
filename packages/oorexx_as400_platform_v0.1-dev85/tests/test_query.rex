/* test_query.rex - queries of SQL: capitals, set operations, equal names, ORDER BY a number, HAVING, functions.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP"); o = .j~do(c); end; .local~q = .As400SqlSession~new(.j)
do t over .array~of("create table item (id integer, qty integer, name varchar(8))", "create table ords (id integer, num integer, name varchar(8))", "insert into item values (1, 3, 'bolt'), (1, 4, 'Nut'), (2, 5, 'gear'), (3, -7, 'cog')", "insert into ords values (1, 7, 'x'), (1, 8, 'y'), (3, 9, 'z')"); ignore = .q~execute(t); end
say "small letters are capitals"
call is "select id from item where id in (select id from ords)", "1;1;3", "in a subquery, which found nothing until v0.1-dev83"; call is "select id from item where id not in (select id from ords where num > 7)", "2", "NOT IN"
call is "select name from item where name = 'Nut'", "Nut", "a text stays as it is"; call is "select Qty as Much from item where Id = 2", "5", "a mixed name"; call heads "select Qty as Much from item", "MUCH"
call is "delete from ords where id in (select id from item where qty = 5)", "0", "nothing is deleted that should not be"; call is "select count(*) from item where not id in (select id from ords)", "1", "NOT x IN"
say "equal names"
call is "select name, name from item where id = 2", "gear|gear", "a column twice"; call is "select i.name, o.name, i.id, o.id from item i join ords o on o.id = i.id where o.num = 9", "cog|z|3|3", "one name in two files"; call heads "select i.name, o.name from item i join ords o on o.id = i.id", "NAME NAME"
call is "select * from item i join ords o on o.id = i.id where o.num = 9", "3|-7|cog|3|9|z", "* of a join, in the order of the files"; call is "select o.*, i.qty from item i join ords o on o.id = i.id where o.num = 9", "3|9|z|-7", "o.*"; call is "select item.*, 1 from item where id = 2", "2|5|gear|1", "item.*, and a number"
call is "select * from item, ords where item.id = ords.id and num = 9", "3|-7|cog|3|9|z", "with a comma"
say "ORDER BY"
call is "select name, qty from item order by 2 desc", "gear|5;Nut|4;bolt|3;cog|-7", "a number"; call is "select qty * 2, name from item order by 1", "-14|cog;6|bolt;8|Nut;10|gear", "a number of what is computed"; call is "select qty * 2 as twice from item order by twice desc fetch first 2 rows only", "10;8", "a name from AS, and FETCH FIRST"
call is "select id from item order by qty", "3;1;1;2", "a column that is not in the list"; call is "select id from item order by qty * -1", "2;1;1;3", "what is computed and not in the list"; call is "select name, name from item order by qty, 1 desc fetch first 2 rows only", "cog|cog;bolt|bolt", "both"; call is "select sum(qty) from item group by id order by id desc", "-7;5;7", "the column of the group"; call refuses "select id from item order by 2", "-125 42805"; call is "select name, name from item order by 1 fetch first 1 row only", "Nut|Nut", "with a column twice"
call is "select id, count(*) from item group by id order by 2 desc, 1", "1|2;2|1;3|1", "in groups"
say "UNION and its sisters"
call is "select id from item union select id from ords", "1;2;3", "UNION"; call is "select id from item union all select id from ords", "1;1;2;3;1;1;3", "UNION ALL keeps the doubles"; call is "select id from item union all select id from ords union select 1 from item", "1;2;3", "from the left"
call is "select qty from item union all select num from ords where num = 9", "3;4;5;-7;9", "columns of other names"; call is "select id from item except select id from ords", "2", "EXCEPT"; call is "select id from item intersect select id from ords", "1;3", "INTERSECT"; call is "select id from ords union all select id from item intersect select 2 from item", "1;1;3;2", "INTERSECT goes first"
call is "select id as n, name from item union select num, name from ords order by n desc, name fetch first 3 rows only", "9|z;8|y;7|x", "ORDER BY and FETCH FIRST are for the whole"; call is "select name from item union select name from ords order by 1 offset 1 rows", "bolt;cog;gear;x;y;z", "OFFSET"; call heads "select id as n from item union select num from ords", "N"
call is "(select id from item where id = 1) union (select num from ords where num = 7)", "1;7", "in brackets"; call is "select qty + id from item where id = 2 union select (num) from ords where num = 7", "7", "computed beside a column"
call refuses "select id from item union select id, num from ords", "-421 42826"; call refuses "select id from item union select name from ords", "-415 42825"; call refuses "select id from item union select id from ords order by num", "-125 42805"
say "groups"
call is "select id from item group by id having id = 1", "1", "HAVING of a column of GROUP BY"; call is "select id, sum(qty) from item where qty > 3 or qty = 3 group by id having id < 3 and sum(qty) > 5", "1|7", "beside a sum, and WHERE with OR"; call is "select id, sum(qty) + id from item group by id order by id", "1|8;2|7;3|-4", "a column beside a sum"; call is "select id, sum(id), count(id) from item group by id order by id", "1|2|2;2|2|1;3|3|1", "a sum of the column of GROUP BY"
call is "select id from item where id in (select id from ords group by id having id = 1)", "1;1", "HAVING in a subquery"; call is "select id from item where id not in (select id from item group by id having id < 3)", "3", "and NOT IN, which would have found all"
call is "select x.s from (select id, sum(qty) + id as s from item group by id) x order by x.s", "-4;7;8", "a column beside a sum in a table in brackets"; call is "insert into ords (id, num, name) select id, sum(qty) + id, 'new' from item group by id having id = 2", "1", "in INSERT"; call is "select * from ords where name = 'new'", "2|7|new", "  what it stored"; call is "delete from ords where id in (select id from item group by id having id = 2)", "1", "in DELETE"
say "functions"
call is "select abs(qty), mod(qty, 2), sign(qty), integer(qty / 2), ceiling(1.2), floor(-1.2), power(2, 10), sqrt(9) from item where id = 3", "7|-1|-1|-3|2|-2|1024|3", "numbers"; call is "select id from item where abs(qty) = 7", "3", "in WHERE"; call refuses "select mod(qty, 0) from item", ""
call is "select id from item where coalesce(qty, 0) = 5", "2", "COALESCE in WHERE"; call is "select id from item where ifnull(nullif(qty, 5), 99) = 99", "2", "IFNULL and NULLIF"
say "as a command"
o = .j~do("RUNSQL SQL('select id, id from item union select num, num from ords order by 1')"); call check "RUNSQL shows it", o~ok & o~text~pos("ID") > 0 & o~text~pos("6 records") > 0, o~text; o = .j~do("RUNSQL SQL('select name from item where id = 99')"); call check "no record: still the right heading", o~text~pos("NAME") > 0 & o~text~pos("QTY") = 0, o~text
o = .s~newJob("B", "QSECOFR"); ignore = .j~do("CRTUSRPRF ANN"); ignore = .j~do("GRTOBJAUT SHOP/ORDS *FILE *PUBLIC *EXCLUDE"); a = .s~newJob("A", "ANN"); ignore = a~do("CHGCURLIB SHOP"); o = a~do("RUNSQL SQL('select id from item union select id from ords')"); call check "each part needs its rights", \o~ok, o~text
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
