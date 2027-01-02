/* CageOs4Server.cls -- for a drawing of a cage:   uses CageOs4Server.cls   (v0.1-dev41)
 * Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31, lane steel-cage-machines.
 * After that line a line
 *   alchemyos4 NAME ip vlan N port P [Library SHOP from /real/folder.] [Call STOCKRUN.] [Password WORD.]
 * is AlchemyOS4 (oorexx_as400_platform, unchanged) with its database server on port 8471 and its port mapper on 449.
 * Every Linux machine that is drawn after the "uses" line has isql and the driver for IBM i.
 * A line typed at NAME is a CL command, run in a job of QSECOFR on that system. WORD is the lab password of that system
 * (without "Password" it is LABONLY). It is a word of a drawing, never a password of anything real.
 * Needs on the path of ooRexx: what oorexx_as400_platform needs, and oorexx_crypto_auth.
 */
.SteelCage~kind("alchemyos4", .CageOs4Server); .CageLinuxPC~installers~append(.OdbcTools)
::requires "CageMachines.cls"
::requires "CageIbmi.cls"
::requires "CageOs4.cls"
::requires "As400System.cls"

::class CageOs4Server public subclass CageLinuxPC
::constant module_version "0.1-dev74"
::constant module_lastChanged "2026-12-31"
::method about; return "AlchemyOS4 with its database server on port 8471"
::method init
  expose front system job folder
  use strict arg cage, name, mac, ip, vlan, words
  password = "LABONLY"; library = ""; here = ""; program = ""
  /* the clauses of this kind end the line, in the order above; they are taken off from the end */
  at = words~caselessLastPos("Password ")
  if at > 0 then do; password = words~substr(at + 9)~strip~strip("T", "."); words = words~left(at - 1)~strip; end
  at = words~caselessLastPos("Call ")
  if at > 0 then do; program = words~substr(at + 5)~strip~strip("T", "."); words = words~left(at - 1)~strip; end
  at = words~caselessPos("Library ")
  if at > 0 then do
    parse value words~substr(at) with . library " from " here
    library = library~strip; here = here~strip~strip("T", "."); words = words~left(at - 1)~strip
    if library == "" | here == "" then raise syntax 93.900 array("a machine of a cage: write 'Library NAME from REAL-FOLDER.' on the line of" name)
    if here~left(1) == "$" then do
      parse var here "$" var "/" rest
      v = value(var, , "ENVIRONMENT"); if v == "" then raise syntax 93.900 array("a machine of a cage:" name "wants a folder from $" || var || ", and that is not set")
      here = v; if rest \== "" then here = v || "/" || rest
    end
    if \SysIsFileDirectory(here) then raise syntax 93.900 array("a machine of a cage:" name "wants the folder" here || ", and it is not there")
  end
  self~init:super(cage, name, mac, ip, vlan, words)
  folder = cage~root("os4_" || name)
  system = .As400System~new(folder)
  job = system~newJob("CONSOLE", "QSECOFR")
  if library \== "" then do
    ignore = system~attach(job, here, library); ignore = job~do("CHGCURLIB" library)
  end
  if program \== "" then ignore = job~do("CALL" program)
  front = .Os4DatabaseFront~new(self~machine, system, password)
::method front
  expose front
  return front
::method holds                          /* the machine's own state and the tables of its libraries, for the digest */
  expose folder
  return self~holds:super || "0a"x || cageFolderHolds(folder)
::method system
  expose system
  return system
::method do
  expose job
  use strict arg line
  return job~do(line)~text~strip("T", "0a"x)
::method where
  return self~machine~host~name

/* isql and the driver for every Linux machine (and Mac); Windows machines have neither here */
::class OdbcTools public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2026-12-31"
::method install class
  use strict arg machine
  if machine~kind \== "windows", machine~kind \== "aix" then .IbmiOdbc~install(machine)
