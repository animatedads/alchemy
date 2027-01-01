/* hands a file to the ooRexx app, then a PDF to whoever takes one; then sound */
d = .H~new; d~create(10, 10, 160, 110, "Handy", "CENTER"); d~execute("SHOWTOP")
::requires "ooDialog.cls"
::requires "intent.cls"
::class H subclass UserDialog
::method defineDialog
  self~createPushButton(101, 10, 8, 120, 16, , "Text to ooRexx", "one")
  self~createPushButton(102, 10, 28, 120, 16, , "Share PDF", "two")
  self~createPushButton(103, 10, 48, 120, 16, , "Sound", "three")
  self~createPushButton(1, 10, 68, 120, 16, , "Close", "ok")
::method folder
  return value("OOREXX_HOME",,"ENVIRONMENT") || .Android~info["filesDir"]
::method one
  f = self~folder"/a note.txt"; s = .stream~new(f); s~open("write replace"); s~lineOut("handed over by Handy"); s~close
  i = .Intent~new("SEND", , "text/plain")~attach(f); i~package = "com.rasenfalcon.oorexx"; i~start
  say "sent" f
::method two
  f = self~folder"/Visit 12.pdf"; s = .stream~new(f); s~open("write replace"); s~lineOut("%PDF-1.4"); s~close
  .Intent~shareFile(f, "Send the report", "Visit 12"); say "shared"
  signal on syntax; .Intent~openFile(f); say "opened"; return
  syntax: say "open:" condition("O")~message
::method three
  p = .js~page["__ood"]
  do n over .array~of(4000, 1600000)
    b = "0010"x~copies(n)
    w = "RIFF" || (36 + b~length)~d2c(4)~reverse || "WAVEfmt " || 16~d2c(4)~reverse || "01000100"x || 8000~d2c(4)~reverse || 16000~d2c(4)~reverse || "02001000"x || "data" || b~length~d2c(4)~reverse || b
    say n p~soundLoad("s"n, "data:audio/wav;base64," || w~encodeBase64) p~soundPlay("s"n, 1, 0, 0) p~soundCount("s"n)
  end
  call SysSleep 2; p~soundStop(""); say "stopped"
