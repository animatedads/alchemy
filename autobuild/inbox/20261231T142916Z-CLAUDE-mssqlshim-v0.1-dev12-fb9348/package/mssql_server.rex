#!/usr/bin/env rexx
/* mssql_server.rex - start the SQL Server lookalike.   rexx mssql_server.rex DATABASE_ROOT [PORT [HOST]] */
parse arg root port host
if root = "" then do; say "usage: rexx mssql_server.rex DATABASE_ROOT [PORT [HOST]]"; exit 1; end
if port = "" then port = 1433
if host = "" then host = "127.0.0.1"
server = .TdsServer~new(root, host, port)
server~serve
::requires "TdsServer.cls"
