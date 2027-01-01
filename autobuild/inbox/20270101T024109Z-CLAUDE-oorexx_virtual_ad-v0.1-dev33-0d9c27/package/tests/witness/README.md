# What Microsoft's own client says

Architecture: Tom Dyer. Made by Claude (Opus 5.6), 31 December 2026.

`probe.real.txt` is the output of `programs/probe.exe`, and `batches.real.txt` that of `programs/sql.exe` for the batch in
each line that begins with `>>`. Both ran on the .NET runtime 8.0.0 on Linux x64 with Microsoft's System.Data.SqlClient 4.8.6
(from NuGet), over a real socket, against Ganger (mssqlshim v0.1-dev4 as it was submitted, NoSQLServer v0.94-dev19) with the
tables of `models/payroll.sql`. `tests/test_sqlnet.rex` runs the same programs in the cage and compares line by line.

So they show that the library here behaves as Microsoft's does with the same server. They do not show what a real SQL Server
would answer. Lines 13 and 41 of the probe are the two that differ on purpose: a SQL Server refuses a parameter that was not supplied
with error 8178; Ganger takes it as NULL. The library here says 8178.
