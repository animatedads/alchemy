/* t04_columns.rex -- the column sheets against programs somebody else wrote:
   every line of a folder's fixed-form RPG is taken apart by its fields and put
   together again; it must come out the same, with nothing outside a field.
   With OpenRPG (github.com/danlong005/OpenRPG, MIT licence, read where it lies)
   only the programs count that IBM's compiler accepted on a real IBM i.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t04_columns.rex PLUGIN_FOLDER FOLDER [BASELINE.json]           */
parse arg pf folder baseline .
c = .RpgColumns~new(pf)
ok = .nil
if baseline \== "" then do
  s = .stream~new(baseline); j = .json~new~fromJson(s~charIn(1, s~chars)); s~close
  ok = .set~new
  do n over j["files"]~allIndexes; if j["files"][n]["verdict"] == "accept" then ok~put(n); end
end
call SysFileTree folder"/*", "f.", "FOS"
files = 0; lines = 0; outside = 0; askew = 0; broken = 0; slips = 0; by = .directory~new; shown = 0
do i = 1 to f.0
  name = filespec("name", f.i); d = rpgDialectOf(name)
  if d == "" | d == "dds" then iterate
  if ok \== .nil then if \ok~hasItem(name) then iterate
  kit = .RpgKit~new(c, d); state = ""; used = .false; n = 0
  s = .stream~new(f.i)
  do l over s~arrayIn
    n += 1; l = l~strip("T", "0d"x)
    st = kit~language~stateFor(l, state); state = st[1]
    if st[2] \== "SHEET" then iterate
    sh = c~sheetOf(st[3], l)
    if sh == .nil then iterate
    used = .true; lines += 1
    k = st[3] sh~id; if by[k] == .nil then by[k] = 0; by[k] = by[k] + 1
    a = c~outside(st[3], l); b = c~askew(st[3], l)
    if a~items > 0 then outside += 1
    if b~items > 0 then askew += 1
    if a~items + b~items > 0 then do; shown += 1; if shown <= 15 then do; t = ""; do x over b; t = t x[1]; end; say name":"n l "| outside" a~makeString("L", " ") "| askew" t; end; end
    new = l~left(6)
    if sh~id == "CX" | sh~id == "C" then do v over c~values(st[3], l); if v[1][1] == "OP" then new = c~put(st[3], new, "OP", v[2]); end
    if sh~id == "OR" | sh~id == "IR" | sh~id == "ID" then new = l        -- (what sort of line it is, is in its fields: put back over itself)
    do v over c~values(st[3], l); new = c~put(st[3], new, v[1][1], v[2]); end
    if new~left(80)~strip("T") \== l~left(80)~strip("T") & a~items = 0 & b~items = 0 then do; if d == "rpg" & new~left(74)~strip("T") == l~left(74)~strip("T") then iterate; broken += 1; say name":"n; say " <"l">"; say " <"new">"; end
  end
  s~close
  s = .stream~new(f.i); t = s~charIn(1, s~chars); s~close
  do x over rpgSlips(kit, t~changeStr("0d"x, "")); slips += 1; if slips <= 10 then say name":" x[5] x[3] x[4]; end
  if used then files += 1
end
t = ""; do k over by~allIndexes~sort; t = t k by[k]","; end
say "t04_columns:" files "programs," lines "lines by columns;" outside "with something outside a field," askew "on the wrong side," broken "not the same when put together," slips "marked by the editor"
say "  lines by sheet:" t~strip("T", ",")
exit broken + outside + slips
::requires "RpgPlugin.cls"
::requires "RpgLanguage.cls"
::requires "json.cls"
