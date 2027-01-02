/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesReading.cls: a reading as an instrument shows it and a tester      */
/* writes it down:                                                            */
/*   0.35    that                                                             */
/*   >200    more than the instrument can show; also typed 200+ or over 200   */
/*   <0.01   less than it can show                                            */
/*   N/A     there is nothing to measure                                      */
/*   LIM     not tested, as agreed                                            */
/* A reading beyond the range is not a number, and is never used as one.  It  */
/* has a least and a most, and a limit is kept only when the right one of the */
/* two keeps it: >200 is at least 1; >0.5 is not shown to be at most 1.09.    */
::class NotNotesReading public
::constant BEYOND 999999999          -- the most of >200: above every limit there is

/* As it is kept; "" when it is no reading.                                   */
::method tidy class
  use strict arg typed
  text = typed~string~strip~upper
  if .array~of("N/A", "NA", "N.A.", "N/A.")~hasItem(text) then return "N/A"
  if .array~of("LIM", "LIM.", "L.I.M.")~hasItem(text) then return "LIM"
  sign = ""
  select
    when text~left(2) == ">=" then parse value ">" text~substr(3) with sign text
    when text~left(1) == ">" then parse value ">" text~substr(2) with sign text
    when text~left(5) == "OVER " then parse value ">" text~substr(6) with sign text
    when text~left(2) == "<=" then parse value "<" text~substr(3) with sign text
    when text~left(1) == "<" then parse value "<" text~substr(2) with sign text
    when text~left(6) == "UNDER " then parse value "<" text~substr(7) with sign text
    when text~right(1) == "+" then parse value ">" text~left(text~length - 1) with sign text
    otherwise nop
  end
  number = text~strip
  if number~verify("0123456789.") > 0 | \number~datatype("N") then return ""
  if number~left(1) == "." then number = "0" || number
  return sign || number~strip("T", ".")
/* Was something read?  Not for N/A, LIM and nothing.                         */
::method isRead class
  use strict arg typed
  kept = self~tidy(typed)
  return kept \== "" & kept \== "N/A" & kept \== "LIM"
/* The number, when it is one; else .nil.                                     */
::method exact class
  use strict arg typed
  kept = self~tidy(typed)
  if kept~datatype("N") then return kept
  return .nil
::method least class
  use strict arg typed
  if \self~isRead(typed) then return .nil
  kept = self~tidy(typed)
  if kept~left(1) == "<" then return 0
  return kept~strip("L", ">")
::method most class
  use strict arg typed
  if \self~isRead(typed) then return .nil
  kept = self~tidy(typed)
  if kept~left(1) == ">" then return self~BEYOND
  return kept~strip("L", "<")
::method module_version class
  return "0.1-dev19"
::method module_lastChanged class
  return "2027-01-02"
