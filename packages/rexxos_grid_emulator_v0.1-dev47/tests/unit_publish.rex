/* unit_publish.rex -- the service table's fence (rexxos_grid_emulator v0.1-dev8, asked by ChatGPT, REQ-00009569).
   Architecture: Tom Dyer.  Claude (Opus 5.5), grid chat.  A .LIVE service at the same epoch cannot change holder (the
   negative control); a higher epoch can; a .SPARE can at the same epoch (the live picks its backup at its own epoch). */
provider=gridInstallCrypto()
g=.Grid~new("", provider, 1)
fails=0
call check g~publish("J1.P1.LIVE", "MI1", 1), 1, "first holder at epoch 1"
call check g~publish("J1.P1.LIVE", "MI2", 1), 0, "same epoch, another holder: refused"
call check g~resolve("J1.P1.LIVE")=="MI1", 1, "MI1 still holds J1.P1.LIVE"
call check g~publish("J1.P1.LIVE", "MI1", 1), 1, "same epoch, same holder: accepted"
call check g~publish("J1.P1.LIVE", "MI2", 2), 1, "higher epoch, another holder: accepted"
call check g~publish("J1.P1.LIVE", "MI1", 1), 0, "lower epoch: refused"
call check g~publish("J1.P1.SPARE", "MI3", 2), 1, "spare at epoch 2"
call check g~publish("J1.P1.SPARE", "MI4", 2), 1, "a new spare at the same epoch: accepted"
g~stop
if fails>0 then do; say "FAIL unit_publish" fails; exit 1; end
say "PASS unit_publish"
exit 0
check: procedure expose fails
  use arg got, want, what
  if got==want then say "PASS" what
  else do; say "FAIL" what": got" got "want" want; fails+=1; end
  return
::requires "GridEmulator.cls"
