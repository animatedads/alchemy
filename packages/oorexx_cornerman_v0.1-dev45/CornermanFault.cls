/* CornermanFault.cls - what the log may say about an error: number, ooRexx's own text for it, file and line. Never the message.
 * ooRexx puts the value itself into many messages (Nonnumeric value ("...") used in arithmetic operation), and that value may be a customer's text.
 * Found by the cornerman-teach chat, REQ-00016417.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-28.
 *   on an error:              c = condition("O");  log ... .CmFault~of(c)
 *   to pass an error on:      raise syntax 88.900 array("sign in with Claude", .CmFault~of(c))     the first place is what the log then names */
::class CmFault public
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::method of class
  use strict arg c
  a = c~additional
  if a \== .nil then if a~isA(.array) then if a~items > 1 then if a[2]~isA(.CmFault) then return a[2]
  return self~new(c)
::method fixed class                      /* words of the core itself, written in the code, with no value in them */
  use strict arg t
  return self~new(t)
::method init
  expose text
  use strict arg c
  if c~isA(.string) then do; text = c; return; end
  text = "error"
  if c~condition == "SYNTAX" then text = c~code errortext(c~code~trunc)
  else if c~condition~string~words <= 2, c~condition~string~length <= 40, c~condition~string~translate("", " _")~space(0)~datatype("A") then text = "condition" c~condition
  if c~package \== .nil then text = text "at" c~package~name~string~substr(c~package~name~lastPos("/") + 1)
  if c~position \== .nil then text = text "line" c~position
::method string
  expose text
  return text
::method makeString
  return self~string
