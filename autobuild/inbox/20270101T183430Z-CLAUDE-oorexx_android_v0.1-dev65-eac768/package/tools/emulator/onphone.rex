/* each check inside the app; its lines into onphone.log */
names = arg(1)
log = .stream~new("onphone.log"); log~open("write replace")
.local~phonelog = log
old = .output~destination(.Tee~new(.output~current, log))
do name over names~makeArray(" ")
  log~lineout("=====" name)
  call one name
  log~lineout("----- ended" name)
end
.output~destination
log~close
say "ONPHONE DONE"
return
one: procedure
  parse arg name
  signal on any name bad
  call (name".rex")
  return
bad:
  c = condition("O")
  m = ""; if c~hasIndex("MESSAGE") then m = c~message
  say "PROGRAM ERROR" condition("C") m "line" c~position
  return
::class Tee subclass OutputStream
::method init
  expose a b
  use arg a, b
::method lineout; expose a b; use arg line = ""; b~lineout(line); b~flush; return a~lineout(line)
::method say; expose a b; use arg line = ""; b~lineout(line); b~flush; return a~lineout(line)
::method charout; expose a b; use arg text = ""; b~charout(text); return a~charout(text)
