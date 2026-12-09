#!/usr/bin/env rexx
/* material.rex - put a file into this machine's Estate Jobs material store,
 * run by "estate.rex put" under the verified namespace (it needs Storage
 * Fabric, which estate.rex itself never loads).
 *
 * Prints one line: MATERIAL <objectId> <sha256> <bytes>
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
parse arg root verb file name .
if root == "" | verb \== "put" | file == "" then do
  say "material.rex is run by: rexx bin/estate.rex put <file> [name]"
  exit 2
end
signal on syntax name failed
config = .EstateConfig~new(root)
.EstateLog~setup(.EstateFiles~join(config~stateDir, "estate.log"))
if \.EstateFiles~exists(file) then do
  .EstateLog~error("PUT", "no file" file)
  exit 1
end
if name == "" then name = filespec("name", file)
ignore = .EstateCrypto~install(config)
store = .EstateMaterialStore~new(config)
ref = store~put(file, name)
.EstateLog~progress("PUT", file "stored as" ref~objectId "(" || ref~sizeBytes "bytes)")
say "MATERIAL" ref~objectId ref~sha256 ref~sizeBytes
exit 0

failed:
  co = condition("O")
  .EstateLog~error("PUT", "failed:" co["MESSAGE"] "(line" co["POSITION"] || ")")
  exit 1

::requires "EstateMaterial.cls"
::requires "EstateLog.cls"
