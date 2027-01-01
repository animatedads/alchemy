/* CageMySqlServer.cls -- for a drawing of a cage:   uses CageMySqlServer.cls   (v0.1-dev41)
 * Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31, lane steel-cage-machines.
 * After that line a line "mysql NAME ip vlan N port P" is a Linux machine with NoSQLServer's own MySQL front (Ringer,
 * msqlshim's MySQLWireServer, unchanged) on port 3306. The front is put on the card by CageMySql.cls.
 * Without "Databases in /real/folder." the databases are kept in a new folder below the cage's own (cage~root).
 * Needs on the path of ooRexx: what CageMySql.cls needs.
 */
.SteelCage~kind("mysql", .CageMySqlServer)
::requires "CageMachines.cls"
::requires "CageMySql.cls"

::class CageMySqlServer public subclass CageLinuxPC
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::method about; return "Linux with Ringer, a MySQL front of NoSQLServer, on port 3306"
::method init
  expose front databases
  use strict arg cage, name, mac, ip, vlan, words
  folder = ""
  at = words~caselessPos("Databases in ")
  if at > 0 then do
    folder = words~substr(at + 13)~strip; if folder~right(1) == "." then folder = folder~left(folder~length - 1)
    words = words~left(at - 1)~strip
  end
  self~init:super(cage, name, mac, ip, vlan, words)
  if folder == "" then folder = cage~root("mysql_" || name)
  if \SysIsFileDirectory(folder) then call SysMkDir folder
  databases = folder
  front = .MySqlFront~new(self~machine, folder)
::method front
  expose front
  return front
::method holds
  expose databases
  return self~holds:super || "0a"x || cageFolderHolds(databases)
