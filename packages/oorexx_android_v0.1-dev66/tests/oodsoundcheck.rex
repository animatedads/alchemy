/* oodsoundcheck.rex: ooDialog's Play in native views, and the four sound calls under it.
   On the stand-in, which makes no sound: it says what was asked.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
d = .SoundCheck~new
d~create(10, 10, 120, 60, "Sound", "CENTER")
d~execute("SHOWTOP")
passed = 0; failed = 0
do row over d~results
  if row[1] then do; passed = passed + 1; say "PASS " row[2]; end
  else do; failed = failed + 1; say "FAIL " row[2]; end
end
say
say "OODSOUNDCHECK" passed "passed," failed "failed"
return failed
::requires "ooDialog.cls"
::class SoundCheck subclass UserDialog
::attribute results
::method defineDialog
  self~results = .array~new
  self~createPushButton(1, 10, 30, 50, 14, "DEFAULT", "OK")
::method note
  self~results~append(.array~of(arg(1), arg(2)))
::method wav                      -- 16 bits, one channel, 8000 a second
  use arg samples
  body = "0000"x~copies(samples)
  return "RIFF" || self~le(36 + body~length, 4) || "WAVEfmt " || self~le(16, 4) || self~le(1, 2) || self~le(1, 2) ||,
         self~le(8000, 4) || self~le(16000, 4) || self~le(2, 2) || self~le(16, 2) || "data" || self~le(body~length, 4) || body
::method le
  return arg(1)~d2c(arg(2))~reverse
::method initDialog
  self~start("drive")
::method drive unguarded
  page = .js~page["__ood"]
  url = "data:audio/wav;base64," || self~wav(4000)~encodeBase64
  self~note(page~typeof("soundPlay") == "function", "the renderer has the sound calls")
  self~note(page~soundPlay("a", 1, 0, 0) == 0, "a sound that is not loaded: 0")
  self~note(page~soundLoad("a", url) == 500, "half a second is 500 ms:" page~soundLoad("a", url))
  self~note(page~soundLoad("b", "data:audio/wav;base64," || "no sound"~encodeBase64) == 0, "no WAV: 0")
  page~soundPlay("a", 0.5, -1, 0); page~soundPlay("a", 1, 0, 0)
  self~note(page~soundCount("a") == 2, "two of one name sound at once:" page~soundCount("a"))
  call SysSleep 0.7
  self~note(page~soundCount("a") == 0, "and are over after their time:" page~soundCount("a"))
  page~soundPlay("a", 1, 0, 1)
  call SysSleep 0.7
  self~note(page~soundCount("a") == 1, "one that goes round is not over")
  page~soundStop("")
  self~note(page~soundCount("a") == 0, "all are ended")
  file = SysTempFileName("/tmp/snd?????") || ".wav"
  s = .stream~new(file); s~open("WRITE REPLACE"); s~charOut(self~wav(1600)); s~close
  self~note(play(file, "YES") == 0, "Play answers 0")
  self~note(page~soundCount("play") == 1, "and the sound is on")
  self~note(play("none.wav") == 1, "Play of a file that is not there answers 1")
  call time "R"
  self~note(play(file) == 0 & time("E") >= 0.19, "Play without YES waits for the end")
  call SysFileDelete file
  self~ok
