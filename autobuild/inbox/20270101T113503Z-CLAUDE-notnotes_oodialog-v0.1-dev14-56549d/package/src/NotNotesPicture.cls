/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesPicture.cls: which attached files notNotes can show itself, and    */
/* how large a picture is.                                                    */

/* ---- what can be looked at, and how large is a picture? ------------------ */
::class NotNotesPicture public
::method kind class                  -- PICTURE, TEXT or ""
  use strict arg name
  extension = name~substr(name~lastPos(".") + 1)~lower
  if "png jpg jpeg gif"~wordPos(extension) > 0 then return "PICTURE"
  if "txt log md csv"~wordPos(extension) > 0 then return "TEXT"
  return ""
/* Width and height in pixels from the picture's own first bytes; "" when it  */
/* is not a picture of these kinds.                                           */
::method sizeOf class
  use strict arg bytes
  numeric digits 20
  select
    when bytes~left(8) == "89504E470D0A1A0A"x then size = bytes~substr(17, 4)~c2d bytes~substr(21, 4)~c2d
    when bytes~left(4) == "GIF8" then size = bytes~substr(7, 2)~reverse~c2d bytes~substr(9, 2)~reverse~c2d
    when bytes~left(2) == "FFD8"x then size = self~jpegSize(bytes)
    otherwise return ""
  end
  if size == "" then return ""
  if size~word(1) < 1 | size~word(2) < 1 | size~word(1) > 20000 | size~word(2) > 20000 then return ""
  return size
/* From marker to marker until the one that starts a frame (C0 to CF without  */
/* C4, C8 and CC), which has the height and the width.                        */
::method jpegSize private class
  use strict arg bytes
  at = 3
  do while at + 9 <= bytes~length
    if bytes~subChar(at) \== "FF"x then return ""
    marker = bytes~subChar(at + 1)
    if marker == "FF"x then do
      at += 1
      iterate
    end
    if marker >>= "C0"x & marker <<= "CF"x & "C4C8CC"x~pos(marker) = 0 then
      return bytes~substr(at + 7, 2)~c2d bytes~substr(at + 5, 2)~c2d
    length = bytes~substr(at + 2, 2)~c2d
    if length < 2 then return ""
    at += 2 + length
  end
  return ""
::method module_version class
  return "0.1-dev14"
::method module_lastChanged class
  return "2027-01-01"
