/* module_versions.rex -- dev11 gate (not a sealed expectation; declared on
 * lane sleeper-hold): every class in this package answers its own
 * ~module_version and ~module_lastChanged (Tom's standing rule), defined by
 * the class itself, not inherited.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-08.
 * Usage: rexx tests/module_versions.rex PACKAGEDIR
 * A class listed in tests/module_versions.held (file, class, reason) is
 * reported as "MV HELD", not failed: a sealed expectation pins its file.
 * Prints "MV PASS <n> classes" (with "<h> held") or one "MV FAIL <file> <class> <why>" line each. */
parse arg dir
dir = dir~strip
sep = .File~separator
if right(dir, 1) \= sep then dir = dir || sep
call SysFileTree dir || '*.cls', 'f.', 'FO'
call SysFileTree dir || 'tests' || sep || '*.cls', 't.', 'FO'
do i = 1 to t.0
  f.0 = f.0 + 1
  j = f.0
  f.j = t.i
end
held = .table~new
hf = dir || 'tests' || sep || 'module_versions.held'
if .File~new(hf)~exists then do l over .stream~new(hf)~arrayIn
  if l~strip = '' | l~left(1) = '#' then iterate
  parse var l hfile hclass reason
  held[hfile || ' ' || hclass~upper] = reason
end
nHeld = 0
n = 0
bad = 0
do i = 1 to f.0
  pkg = .context~package~loadPackage(f.i)
  do c over pkg~classes~allItems
    n = n + 1
    hk = filespec('name', f.i) c~id~upper
    if held~hasIndex(hk) then do
      nHeld = nHeld + 1
      say 'MV HELD' hk held[hk]
      iterate
    end
    do name over .array~of('MODULE_VERSION', 'MODULE_LASTCHANGED')
      /* its own instance method (a ::constant), or its own class method
         (protected surfaces, where a public instance method is refused) */
      m = c~instanceMethod(name)
      own = .false
      if m \== .nil then own = m~scope == c
      if \own then do
        cm = c~instanceMethod:.Object(name)
        if cm \== .nil then do
          sm = .nil
          if c~superClass \== .nil then sm = c~superClass~instanceMethod:.Object(name)
          own = cm \== sm
        end
      end
      why = ''
      if m == .nil & \c~hasMethod(name) then why = name 'missing'
      else if \own then why = name 'inherited, not its own'
      else do
        v = c~send(name)
        if v = '' then why = name 'empty'
      end
      if why <> '' then do
        bad = bad + 1
        say 'MV FAIL' filespec('name', f.i) c~id why
      end
    end
  end
end
if bad = 0 then say 'MV PASS' n 'classes,' nHeld 'held'
exit bad > 0
