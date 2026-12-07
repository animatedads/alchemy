/* Qualification-only class-path requirement. Architecture: Tom Dyer.
   A requirement is a space-separated list of file.cls:PublicClass tokens.
   This is trusted job metadata, not a general remote code loader.
   Real deployments use versioned, allowlisted capability manifests. */
::class Dependency public
::constant module_version "0.2-dev5"
::constant module_lastChanged "2026-12-07"
::method resolve class
  use strict arg token
  parse var token file ':' cls
  if file == '' | cls == '' | pos(':', cls) > 0 then return .nil
  if verify(file, 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-') > 0 then return .nil
  if verify(cls, 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_') > 0 then return .nil
  if right(translate(file),4) \== '.CLS' then return .nil
  path = SysSearchPath('REXX_PATH', file)
  if path == '' then return .nil
  signal on syntax name unavailable
  pkg = .Package~new(path)
  return pkg~findClass(cls)
unavailable:
  return .nil

::method available class
  use strict arg requirements
  do token over requirements~makeArray(' ')
    if token == '' then iterate
    if self~resolve(token) == .nil then return 0
  end
  return 1

::method require class
  use strict arg token
  c = self~resolve(token)
  if c == .nil then raise syntax 93.900 array('DEPENDENCY_UNAVAILABLE' token)
  return c
