/* check_clash.rex - does a class of ours have a method by accident that the
   class of another package below it has too? It happened twice: flat, in the
   .NET library, and named, in the SQL Server. Ours then hides theirs, and the
   fault shows far away. What is meant stands in the list.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2 Jan 2027. */
meant = .directory~new; seen = 0; bad = 0
/* ours is what lies in our src, whatever the folder above it is called: Autobuild calls it run-... */
ours = .context~package~loadPackage("AdSchema.cls")~name; ours = ours~left(ours~lastPos("/"))
call mean "AdNetLibrary", "MODELLED SERVE SHOWNOBJECT"; call mean "AdNetDoor", "BINARY"; call mean "AdNetCpu", "BIND OP_NEWOBJ UNHANDLED"
call mean "AdSqlSwitch", "SET"; call mean "AdWebSwitch", "SET"
call mean "AdConversation", "ADD DELETE MODIFY MODIFYDN SEARCH"; call mean "AdPersonality", "IMPORTADD IMPORTMODIFY PROJECT"; call mean "AdAuthenticator", "BIND"; call mean "AdLdapServer", "POLLPERSISTENTOPERATIONS ROOTDSE"; call mean "AdAuthority", "AUTHORIZE"
call mean "CageDcNet", "CMDLETS NATIVES"; call mean "CageNoNet", "NATIVES RUN"; call mean "CageAdCard", "RESOLVENAME"
call mean "AdTdsClient", "CLOSE MESSAGE SEND"
call mean "AdSqlSession", "GROUND HIDESYSTEM PERFORM PROCEDURE SELECTIN STATEMENTS"
do file over .array~of("AdSql.cls", "AdSqlNet.cls", "AdDotNet.cls", "AdWeb.cls", "AdNet.cls", "AdNetCmd.cls", "AdPersonality.cls", "VirtualAd.cls")
  pack = .context~package~loadPackage(file)
  do c over pack~classes~allItems
    above = .set~new; x = c~superClass
    do while x \== .nil, x \== .object; if x~package == .nil then leave; if \x~package~name~abbrev(ours) then above = above~union(names(x)); x = x~superClass; end
    if above~items = 0 then iterate; seen += 1; both = ""
    do n over names(c)~intersection(above)~allItems~sort; if wordpos(n, "INIT STRING MODULE_VERSION MODULE_LASTCHANGED") = 0 then both = both n; end
    want = meant~at(c~id); if want == .nil then want = ""
    if both~strip <> want then do; bad += 1; say "FAIL" c~id "hides:" both~strip || ". Meant:" want; end
  end
end
if bad > 0 then exit 1
say "PASS clash:" seen "checks"
exit 0
mean: meant[arg(1)~upper] = arg(2); return
::routine names
  use strict arg c
  s = .set~new; it = c~methods(c); do while it~available; s~put(it~index); it~next; end; return s
