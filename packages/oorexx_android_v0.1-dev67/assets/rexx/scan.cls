/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/* The decoder is ZXing (Apache License 2.0), see zxing/ in the package.      */
/*----------------------------------------------------------------------------*/
/* scan.cls: a bar code or a QR code read by the phone's camera, or from a picture.

     ::requires "scan.cls"

     code = .Scanner~scan                    -- the camera, until a code is read or the person goes back
     select
       when code~ok then say code~kind code~text
       when code~cancelled then say "nothing was scanned"
       otherwise say code~answer code~howToFix
     end

   The camera is optional, as all in access.cls is: without the permission the answer is
   "feature not currently accessible: ..." and the person is not asked.  To ask:
     .Access~of("CAMERA")~request

     .Scanner~scan("CODE_128 EAN_13", "Scan the outlet")      -- only these kinds; what stands above
     .Scanner~read("picture.jpg")                             -- a picture file; needs no permission

   Kinds: QR_CODE DATA_MATRIX AZTEC PDF_417 CODE_128 CODE_39 CODE_93 EAN_13 EAN_8 UPC_A UPC_E ITF CODABAR.
   "" is QR_CODE DATA_MATRIX CODE_128 CODE_39 CODE_93 EAN_13 EAN_8 UPC_A.  Name the others if you need
   them, and only then: in 150 pictures of a tilted CODE_128 each wrong answer came from UPC_E, and ITF
   need not have a check digit.  Fewer kinds are read faster and mistaken less.
   An EAN_13 code that begins with 0 is told as UPC_A, without the 0, if UPC_A is among the kinds.
   The text is UTF-8.  A code of lines counts when two pictures in a row say the same.
   No picture is kept, and none leaves the phone.                                         */

::requires "access.cls"

::class Scanner public
::constant ALL "QR_CODE DATA_MATRIX CODE_128 CODE_39 CODE_93 EAN_13 EAN_8 UPC_A"
::constant KNOWN "QR_CODE DATA_MATRIX AZTEC PDF_417 CODE_128 CODE_39 CODE_93 EAN_13 EAN_8 UPC_A UPC_E ITF CODABAR"

::method module_version class
  return "0.1-dev65"
::method module_lastChanged class
  return "2027-01-01"

::method kinds class private
  use strict arg wanted
  wanted = wanted~upper~space
  if wanted == "" then return self~ALL
  do kind over wanted~makeArray(" ")
    if self~KNOWN~wordPos(kind) == 0 then raise syntax 93.900 array (".Scanner: there is no kind of code called" kind)
  end
  return wanted

::method scan class unguarded
  use strict arg kinds = "", hint = "Hold the code in the frame", light = "Light", close = "Close"
  kinds = self~kinds(kinds)
  access = .Access~of("CAMERA")
  if \access~granted then return .CodeFound~new(.false, access)
  token = .Android~newToken
  .Android~post("scan.open", token, kinds, hint, light, close)
  found = self~found(access, .Android~waitForRoot("scanned", token))
  if found~ok then .Android~post("device.vibrate", 60)~flush
  return found

::method read class unguarded
  use strict arg path, kinds = ""
  kinds = self~kinds(kinds)
  path = .File~new(path)~absolutePath
  said = .Android~ask("scan.file", path, kinds)
  access = .Access~of("CAMERA")
  if said == "" then said = "-no code was found in the picture"
  if said~left(1) == "-" then return .CodeFound~new(.false, access)~~plain(said~substr(2)".")
  return self~found(access, said)

::method found class private
  use strict arg access, said
  if said == "" then return .CodeFound~new(.false, access)~~plain("nothing was scanned.")~~cancel
  if said~left(1) == "-" then return .CodeFound~new(.false, access, said~substr(2))
  parse var said 2 kind hex .
  return .CodeFound~new(.true, access)~~fill(kind, hex~x2c)

::class CodeFound subclass AccessAnswer
::attribute kind get
::attribute text get
::attribute cancelled get               -- .true: the person went back, or the app was left
::method init
  expose kind text cancelled plain
  kind = ""; text = ""; cancelled = .false; plain = ""
  forward class (super)
::method fill
  expose kind text
  use strict arg kind, text
::method cancel
  expose cancelled
  cancelled = .true
::method plain                          -- an answer that is no missing feature
  expose plain
  use strict arg plain
::method answer
  expose plain
  if plain \== "" then return plain
  return self~answer:super
::method howToFix
  expose plain
  if plain \== "" | self~access~granted then return ""
  return self~howToFix:super
