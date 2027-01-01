# programs

.NET programs for the machines of `models/addotnet.cage`, where they lie in `C:\tools`. Architecture: Tom Dyer.
C#: Claude (Opus 5.6), 31 December 2026. The sources are in `source/`.

They were compiled by Microsoft's C# compiler (Microsoft.Net.Compilers.Toolset 4.8.0, `-optimize+ -deterministic`) against
Microsoft's own reference libraries (Microsoft.NETCore.App.Ref, System.DirectoryServices and
System.DirectoryServices.AccountManagement, all 8.0.0, from NuGet). So the calls in them are those that a real program makes.
System.Data.SqlClient 4.8.6 and Microsoft.Data.SqlClient 5.2.2 were the references of the five that open a database.
They were not run on Windows.

| program | what it does |
|---|---|
| `whois.exe [NAME [GROUP]]` | who is it, and is he a direct member of the group? 0 yes, 1 no, 2 nobody, 3 no such group |
| `role.exe GROUP ...` | WindowsPrincipal.IsInRole: the groups in the ticket |
| `login.exe NAME PASSWORD` | what a login page does: ValidateCredentials |
| `find.exe FILTER ATTRIBUTE` | DirectorySearcher |
| `flags.exe NAME [USER PASSWORD]` | DirectoryEntry, casts, and a bind with another name |
| `phone.exe DN NUMBER` | writes an attribute: CommitChanges |
| `cast.exe NAME` | a common mistake: `(int)` of a number with 64 bits |
| `audit.exe GROUP` | who is in it, also through other groups; `using`, `foreach`, an exit code for each error |
| `tidy.exe DEPARTMENT OFFICE` | writes to many; a refusal does not stop the others |
| `groups.exe NAME` | GetGroups, GetAuthorizationGroups, memberOf |
| `roster.exe` | people in each department: List and Dictionary |
| `pay.exe CONNECTION NAME` | SqlConnection, a parameter, SqlDataReader, SqlException |
| `raise.exe CONNECTION DEPARTMENT PERCENT [ID]` | Microsoft.Data.SqlClient: SqlTransaction, all or nothing |
| `sql.exe CONNECTION BATCH` | any batch, with all results; `catch ... when` |
| `total.exe CONNECTION PERCENT` | GetDecimal, GetDateTime, decimal arithmetic, SqlDataAdapter and DataTable |
| `probe.exe CONNECTION` | 44 steps, most of them wrong use: also run on a real .NET, see `tests/witness` |
| `where.exe` | which system am I on? Path, NewLine, Console.Error, an exit code |
| `desk.exe unlock/password/title/join NAME [VALUE]` | the help desk |
