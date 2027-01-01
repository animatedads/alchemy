f = "/data/data/com.rasenfalcon.oorexx/files/m.wav"; b = "0010"x~copies(8000)
s = .stream~new(f); s~open("write replace"); s~charOut("RIFF" || (36 + b~length)~d2c(4)~reverse || "WAVEfmt " || 16~d2c(4)~reverse || "01000100"x || 8000~d2c(4)~reverse || 16000~d2c(4)~reverse || "02001000"x || "data" || b~length~d2c(4)~reverse || b); s~close
a = .Android
a~ask("sound.start"); a~ask("sound.load", "tune", f); a~ask("sound.load", "bang", f); a~ask("sound.music", "tune", 1)
call SysSleep 1; a~ask("sound.loop", "tune", 1, 0)
do 40; a~ask("sound.play", "bang", 1, 0); end
a~ask("sound.unload", "bang"); a~ask("sound.unload", "bang"); a~ask("sound.unload", "never")
signal on syntax; a~ask("sound.play", "bang", 1, 0); say "WRONG: still there"
back:
v = a~view("label"); n = v~id; a~ask("view.remove", n); a~ask("view.remove", n); a~ask("sound.end"); say "MUSIC DONE"; exit
syntax: say "gone:" condition("O")~message; signal back
::requires "android.cls"
