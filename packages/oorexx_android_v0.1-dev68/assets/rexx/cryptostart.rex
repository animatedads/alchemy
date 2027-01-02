/* cryptostart.rex: starts a program that brings its own crypto.cls, with the native library under it.
   An app of its own (tools/makeapp.rex) is started through it when its .rxa holds crypto.cls; the program
   needs no line for it.  If the library cannot be had, the program runs as before, in plain ooRexx.
   argument: the program's path, a tab, the program's own argument
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse arg program "09"x argument
call prepare
signal off any
if argument == "" then call (program)
else call (program) argument
if var("RESULT") then return result
return

prepare: procedure
  signal on any name without
  package = .context~package~loadPackage("CryptoNative.cls")
  say "crypto.cls on" package~findClass("CryptoNative")~library":" package~findClass("CryptoNative")~installed~?("yes", "no")
without:
  return
