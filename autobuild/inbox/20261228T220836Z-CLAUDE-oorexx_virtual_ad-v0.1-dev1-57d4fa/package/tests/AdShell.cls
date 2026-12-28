/* AdShell.cls - for the tests of this package only: PsShell v0.24 with the
   module door that lane steel-cage-machines will give its own shell.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::class AdShell subclass PsShell public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-28"
::method addModule
  expose module
  use strict arg module
::method cmdlets
  expose module all
  if var("all") then return all
  all = self~cmdlets:super~copy
  do n over module~cmdlets~allIndexes; all[n] = module~cmdlets[n]; end
  return all
::method runCmd
  expose module
  use strict arg e, input
  if \e[4] then do
    low = e[2]~lower
    if \self~cmdlets~hasIndex(low), module~refuses(low) then self~nm("the cmdlet" e[2])
    if module~cmdlets~hasIndex(low) then do
      /* PsShell~bind refuses -WhatIf; it is taken out first */
      args = .array~new; dry = .false
      do a over e[3]
        if a[1] == "par" then if a[2]~length > 3 then if "whatif"~abbrev(a[2]~lower) then do; dry = .true; iterate; end
        args~append(a)
      end
      self~tick
      b = self~bind(args, module~cmdlets[low], e[2]); b["input"] = input
      if dry then b["named"]["whatif"] = .PsTrue
      return module~run(self, low, b)
    end
  end
  return self~runCmd:super(e, input)
::method str
  expose module
  use strict arg v
  if v~isA(.PsObj) then do
    t = module~text(self, v)
    if t \== .nil then return t
  end
  return self~str:super(v)
::method print
  expose module
  use strict arg x
  if x~isA(.PsObj) then do
    t = module~display(self, x)
    if t \== .nil then do; self~print:super(t~strip("T", "0a"x) || "0a"x); return; end
  end
  self~print:super(x)
::requires "PsShell.cls"
::requires "AdCmdlets.cls"
