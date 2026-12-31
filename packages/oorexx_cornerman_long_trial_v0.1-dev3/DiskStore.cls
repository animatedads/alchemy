/* DiskStore.cls -- a store for the trial that outlives one agent: key -> text, one file for a key, in a folder. Not Cornerman's store.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
::class DiskStore public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-30"
::method init
  expose dir
  use strict arg dir
  x = SysMkDir(dir)
::method fileOf private
  expose dir
  use strict arg k
  return dir"/"k~c2x".e"
::method put
  use strict arg k, v
  s = .stream~new(self~fileOf(k)); s~open("write replace"); s~charOut(v~string); s~close; return .true
::method get
  use strict arg k
  f = self~fileOf(k); if \SysFileExists(f) then return .nil
  s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
::method remove
  use strict arg k
  f = self~fileOf(k); if \SysFileExists(f) then return .false
  x = SysFileDelete(f); return .true
