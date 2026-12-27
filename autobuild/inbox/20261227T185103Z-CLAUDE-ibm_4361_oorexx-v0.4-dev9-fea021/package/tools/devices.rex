/* Compare the devices MVS was generated for with those of a configuration.  rexx devices.rex CONF FOLDER STATE [all]
   MVS keeps a unit control block (UCB) for every device: X'FF' at 2, the unit address at 4, its name in characters at 13,
   the type at 16, the volume serial at 28. Lines: "missing" is known to MVS and not here, "unknown" is here and not known to MVS.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir file all .
c=.S370Configuration~read(conf)~in(dir)~offline; m=c~build; .S370State~load(m,file); u=.S370Guest~units(m~cpu)
lack=.array~new; extra=.array~new; by=.directory~new
do n over u~allIndexes~sort
  k=.S370Guest~kind(u[n]["type"]); have=c~entries[n]\==.nil; if all\="" then say n u[n]["type"] left(k,10) left(u[n]["volume"],6) u[n]["status"] word("- here",have+1)
  if \have then do; x=u[n]["type"] k; if by[x]==.nil then by[x]=""; by[x]=by[x] n; end
end
say u~items "devices known to MVS"; do x over by~allIndexes~sort; say "missing" x":" by[x]; end
do n over c~entries~allIndexes~sort; if u[n]==.nil then say "unknown to MVS:" n c~entries[n]["kind"]; end
::requires "S370State.cls"
::requires "S370Configuration.cls"
::requires "S370Guest.cls"
