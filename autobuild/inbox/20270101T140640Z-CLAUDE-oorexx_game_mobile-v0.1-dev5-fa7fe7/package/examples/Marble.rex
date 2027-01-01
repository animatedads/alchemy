/* Marble.rex -- starts the game (Marble.cls says what it shows).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.  */
.GameWindow~new(.Marble~new, "Marble")~play
return 0
::requires "GameDialog.cls"
::requires "Marble.cls"
