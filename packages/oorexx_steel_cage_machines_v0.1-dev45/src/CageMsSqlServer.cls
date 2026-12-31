/* CageMsSqlServer.cls -- for a drawing of a cage:   uses CageMsSqlServer.cls   (v0.1-dev45)
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31, lane steel-cage-machines.
 * After that line a line "mssql NAME ip vlan N port P" is a Windows Server with Ganger, the SQL Server lookalike (package mssqlshim,
 * lane mssql-front) on port 1433. Every machine that is drawn after the "uses" line has sqlcmd, as if it had been installed
 * there, and every Windows machine has Invoke-Sqlcmd too. A machine that is drawn before the line has neither.
 * The classes are in CageMsSql.cls.
 */
.SteelCage~kind("mssql", .CageMsSqlServer); .CageLinuxPC~installers~append(.SqlTools)
::requires "CageMachines.cls"
::requires "CageMsSql.cls"

/* ------------------------------------------------------------------ in a drawing of a cage */
/*   mssql  SQL1  10.0.20.30 vlan 20 port 5  [words of the Windows machine]  [Databases in /real/folder.]
   A Windows Server with the SQL Server lookalike on port 1433 and sqlcmd on it. Without "Databases in" the databases are kept
   in a new folder below the cage's own (cage~root). Type at it as at any Windows machine. */
::class CageMsSqlServer public subclass CageWindowsPC
::constant module_version "0.1-dev45"
::constant module_lastChanged "2026-12-31"
::method standard; return "Windows Server 2022 with PowerShell 7.4."
::method about; return "Windows Server with Ganger, a SQL Server lookalike, on port 1433"
::method init
  expose front databases
  use strict arg cage, name, mac, ip, vlan, words
  folder = ""
  at = words~caselessPos("Databases in ")
  if at > 0 then do
    folder = words~substr(at + 13)~strip; if folder~right(1) == "." then folder = folder~left(folder~length - 1)
    words = words~left(at - 1)~strip
    if folder~left(1) == "$" then do
      parse var folder "$" var "/" rest
      v = value(var, , "ENVIRONMENT"); if v == "" then raise syntax 93.900 array("a machine of a cage:" name "keeps its databases in $" || var || ", and that is not set")
      folder = v; if rest \== "" then folder = v || "/" || rest
    end
  end
  self~init:super(cage, name, mac, ip, vlan, words)
  if folder == "" then folder = cage~root("mssql_" || name)
  if \SysIsFileDirectory(folder) then call SysMkDir folder
  databases = folder
  front = .MsSqlFront~new(self~machine, folder)
::method front
  expose front
  return front
::method holds                          /* the machine's own state and its databases, for the digest of a cage */
  expose databases
  return self~holds:super || "0a"x || cageFolderHolds(databases)


/* sqlcmd for every machine, Invoke-Sqlcmd for a Windows machine */
::class SqlTools public
::constant module_version "0.1-dev45"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  .SqlCmd~install(machine)
  if machine~kind == "windows" then .SqlServerModule~install(machine)
