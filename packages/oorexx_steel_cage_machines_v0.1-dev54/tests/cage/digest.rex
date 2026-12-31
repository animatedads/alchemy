/* digest.rex -- the databases of a server are part of what a cage compares (wish of lane steel-cage, REQ-00017549)
 * Architecture: Tom Dyer. Code: Claude (Sonnet 5.6). Run by test_cage.sh with mssql.cage.   rexx digest.rex DRAWING FOLDER */
parse arg file root
c = .SteelCage~fromFile(file, root)
fresh = c~digest
/* a machine reaches itself by its loopback names; a PowerShell table is written with the SQL module present (dev42) */
do line over .array~of('OFFICE: ping 127.0.0.1 -n 1|Reply from 127.0.0.1', 'WEB: ping -c 1 localhost|1 received', 'OFFICE: Test-NetConnection localhost -Port 5985|TcpTestSucceeded : True', -
                       'WEB: ssh user@localhost hostname|web', 'OFFICE: Get-Process| NPM(K)    PM(M)', 'WEB: grep root /etc/passwd|root:x:0:0', 'WEB: id|uid=', 'WEB: uname|Linux', 'OFFICE: whoami|office\user', 'OFFICE: tasklist|Image Name', -
                       'OFFICE: netstat -an|0.0.0.0:5985', 'OFFICE: sc query spooler|STATE', 'OFFICE: sc query winrm|4  RUNNING', 'SQL1: Stop-Service winrm; netstat -an|0.0.0.0:1433', 'OFFICE: Test-NetConnection SQL1 -Port 5985|False', 'SQL1: Start-Service winrm; netstat -an|0.0.0.0:5985', 'WEB: mkdir td; echo one > td/a; tar -cf t.tar td; tar -tf t.tar|td/a', 'WEB: mkdir to; tar -xf t.tar -C to; cat to/td/a|one', 'WEB: nc -zv sql1 1433|succeeded', 'WEB: nc -zv sql1 1|refused', 'WEB: echo aGkK > b64; base64 -d b64|hi', 'WEB: seq 2 9|9', 'WEB: seq 1 3 > s1; seq 2 4 > s2; diff s1 s2|1d0', 'WEB: cmp s1 s2|differ: byte 1', 'WEB: getent passwd root|root:x:0', 'OFFICE: net start|completed successfully', 'WEB: sudo useradd bob; id bob|uid=1002(bob)', -
                        'OFFICE: Get-ChildItem C:\|Mode                 LastWriteTime         Length Name')
  parse var line typed "|" wanted
  got = c~do(typed)
  if got~pos(wanted) = 0 then do; say "FAIL test_cage digest:" typed "->" got~left(300); exit 1; end
end
refused = c~do('OFFICE: New-Object System.Data.SqlClient.SqlConnection "Server=10.0.20.30"')
if refused~pos("is not modelled; here, use Invoke-Sqlcmd or sqlcmd") = 0 then do; say "FAIL test_cage digest: SqlConnection was not refused by name:" refused; exit 1; end
ignore = c~do('OFFICE: sqlcmd -S 10.0.20.30 -U sa -Q "create database shop"')
named = c~digest
ignore = c~do('OFFICE: sqlcmd -S 10.0.20.30 -U sa -d shop -Q "create table t (a int); insert into t values (1)"')
filled = c~digest
ignore = c~do('OFFICE: sqlcmd -S 10.0.20.30 -U sa -d shop -Q "update t set a = 7"')
changed = c~digest
ignore = c~rematch(c~steps~items)
undone = c~digest
if named~pos("database folder SHOP") > 0 & filled~pos("rows 1") > 0 & changed \== filled & fresh~pos("database folder SHOP") = 0 & undone == fresh then do
  say "PASS test_cage digest: a new database, a new row and a changed value are seen, a rematch takes them away, SqlConnection is refused by name, localhost answers"
  exit 0
end
say "FAIL test_cage digest:" (named~pos("database folder SHOP") > 0) (filled~pos("rows 1") > 0) (changed \== filled) (undone == fresh)
exit 1
::requires "SteelCage.cls"
