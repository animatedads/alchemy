/* StarfallMusic.cls -- the gaming API's first example with music.  Nothing in Starfall is changed.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                     */
::class StarfallMusic public subclass Starfall
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::method init                            -- PACK: the folder of the music
  expose pack
  use strict arg pack
  self~init:super
::method setup
  expose pack
  self~setup:super
  self~musicTo(.GameMusic~new(pack))
::requires "Starfall.cls"
::requires "GameMusic.cls"
