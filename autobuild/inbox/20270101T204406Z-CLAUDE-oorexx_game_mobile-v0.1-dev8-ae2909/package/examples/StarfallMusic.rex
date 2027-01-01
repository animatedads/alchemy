/* StarfallMusic.rex [PACK] -- Starfall with the music of lane game-music: its package oorexx_game_music and a pack made with it, in the folder "music".
   Nothing in Starfall is changed.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
parse arg pack
if pack == "" then pack = "music"
.GameWindow~new(.StarfallMusic~new(pack~strip), "Starfall")~play
exit 0
::requires "GameDialog.cls"
::requires "StarfallMusic.cls"
