numeric digits 20
parse arg a b
call SysFileDelete "/tmp/st.db"; s=.RexxSqlSqliteSession~open("/tmp/st.db"); call e "PRAGMA journal_mode=OFF"; call e "PRAGMA synchronous=OFF"; call e "PRAGMA cache_size=-200000"
call e "CREATE TABLE jump(k TEXT PRIMARY KEY, v BLOB) WITHOUT ROWID"
n=20000; call e "BEGIN"; t=time("F"); do i=1 to n; r=s~executeBound("INSERT INTO jump VALUES(?,?)",.array~of(.array~of("CHAR","K"i),.array~of("BLOB",copies("AB"x,300)))); if r~status\="SUCCESS" & i=1 then say "insert" r~status r~message; end; call e "COMMIT"; say "insert small" format((time("F")-t)/n,,1) "us"
m=20000; t=time("F"); do i=1 to m; r=s~executeBound("SELECT v FROM jump WHERE k=?",.array~of(.array~of("CHAR","K"random(1,n)))); end; say "keyed lookup, 300 bytes" format((time("F")-t)/m,,1) "us" r~rowCount r~message r~rows[1]~values~makearray~toString~length
call e "CREATE TABLE block(h TEXT PRIMARY KEY, d BLOB) WITHOUT ROWID"
t=time("F"); call e "BEGIN"; do i=1 to 4000; r=s~executeBound("INSERT INTO block VALUES(?,?)",.array~of(.array~of("CHAR","H"i),.array~of("BLOB",copies(d2c(i,2),1024)))); end; call e "COMMIT"; say "insert 2048 bytes" format((time("F")-t)/4000,,1) "us"
t=time("F"); do i=1 to 4000; r=s~executeBound("SELECT d FROM block WHERE h=?",.array~of(.array~of("CHAR","H"i))); end; say "read 2048 bytes" format((time("F")-t)/4000,,1) "us" r~rows[1]~values~makearray~toString~length
t=time("F"); r=s~execute("SELECT d FROM block"); say "read 4000 blocks in one" format((time("F")-t)/4000,,1) "us a block" r~rowCount
exit
e: r=s~execute(arg(1)); if r~status\="SUCCESS" then say arg(1) r~status r~message; return
::requires "RexxSqlBackend.cls"
