/* ScreenWorkstation.cls -- a display file at work: a program sends its records
   to the estate's 5250 (the Terminal Machine) and gets back what was typed.

   For an engine it is an object with one method,
       exchange(file, format, operation, out) -> answer
   (the agreement with oorexx_asm_machine dev32, REQ-00015827).  A program that
   waits for a person cannot wait inside that call.  So with no answer there,
   exchange refuses (93.900 WAITING) and says so in waiting; the engine undoes
   the refused step, the person types (answer), and the same step is taken
   again.  No thread, no second run.

   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Terminal Machine: ChatGPT. */

::requires "ScreenModel.cls"
::requires "ScreenTarget.cls"
::requires "OodPluginViews.cls"

/* the Terminal Machine's package, loaded once; a text: why it is not here */
::routine screenTerminal public
  use strict arg folder
  if .local~hasIndex("OOD.SCREEN.TERMINAL") then return .local["OOD.SCREEN.TERMINAL"]
  why = ""
  do v over .array~of("oorexx_terminal_machine", "oorexx_terminal_machine_v0.22-candidate23")
    f = screenEstate(folder, v"/src")
    if f == "" then iterate
    signal on syntax name failed
    p = .context~package~loadPackage(f)
    signal off syntax
    .local["OOD.SCREEN.TERMINAL"] = p
    return p
  end
  return "oorexx_terminal_machine"
failed:
  return condition("O")~message
::routine screenEstate
  use strict arg dir, src
  signal on syntax name none
  return oodEstateUse(dir, .array~of("oorexx_crypto_v0.1/src", "alchemy_objects_v0.8/src", src), "DataStream5250.cls")
none:
  return ""

::class ScreenWorkstation public inherit ScreenModule
::attribute waiting get                    -- the ScreenRecord it waits at, or .nil
::attribute file get                       -- and its ScreenFile
::attribute history get                    -- .Array of .Array("shows" | "send", text)
::method init                              -- files: .Directory NAME -> ScreenFile
  expose machine target files model dec waiting file history answer gone drawn
  use strict arg machine, target, files
  waiting = .nil; file = .nil; answer = .nil; history = .array~new; gone = .false; drawn = .false
  model = .nil; dec = .nil
::method reset private
  expose machine model dec
  model = machine~findClass("PresentationSpace5250")~new
  dec = machine~findClass("DataStream5250Machine")~new(model, machine~findClass("CodePage037")~new)

::method exchange
  expose target files waiting file answer gone drawn history
  use strict arg fileName, format, operation, out
  a = .directory~new
  if gone then do; a["END"] = 1; return a; end
  file = files[fileName~upper]
  if file == .nil then raise syntax 93.900 array("There is no display file" fileName "in the project.")
  r = file~record(format)
  if r == .nil then raise syntax 93.900 array("The display file" fileName "has no record format" format".")
  shown = target~resolved(r, out)
  if operation \== "READ" & \drawn then self~draw(shown, out)
  if operation == "WRITE" then return a
  if answer == .nil then do
    waiting = shown; drawn = .true                                       -- (the same step comes again: not drawn twice)
    raise syntax 93.900 array("WAITING")
  end
  a = answer; answer = .nil; waiting = .nil; drawn = .false
  return a
::method draw private
  expose target file model dec history
  use strict arg record, out
  if model == .nil then self~reset
  clear = \record~hasKeyword("OVERLAY")
  if clear then self~reset
  values = .directory~new
  do f over record~fields
    if f~isConstant | f~usage == "I" then iterate
    v = out[f~name]
    if v == .nil then iterate
    t = target~shownAs(f, v)
    values[f~name] = t
    if t~strip \== "" & \f~hasWord("DSPATR", "ND") & f~row > 0 then history~append(.array~of("shows", t~strip))
  end
  s = target~stream(file, record, values, clear)
  if clear then do; res = dec~consume(s~left(2)); s = s~substr(3); if \res~ok then self~refused(res); end
  res = dec~consume(s)
  if \res~ok then self~refused(res)
::method refused private
  use strict arg res
  raise syntax 93.900 array("The 5250 refused the screen:" res~code res~message)

/* What the person did: NAME=text; NAME=text; KEY.  "" when it is taken, else why
   not, and then nothing was typed: the program never sees a mistake at the keys. */
::method answer
  expose target waiting file model answer history
  use strict arg input
  if waiting == .nil then return "No screen is waiting."
  typed = .array~new; key = "ENTER"; keys = 0
  do part over input~makeArray(";")
    if part~strip == "" then iterate
    if part~pos("=") = 0 then do; key = part~strip~upper; keys += 1; iterate; end
    parse var part name "=" v
    f = waiting~field(name~strip)
    if f == .nil then return "The record" waiting~name "has no field" name~strip~upper", or it is not shown now."
    if \f~inputCapable | f~hasWord("DSPATR", "PR") then return f~name "takes no input."
    v = v~strip
    if \f~hasWord("CHECK", "LC") then v = v~upper
    why = target~mayType(f, v)
    if why \== "" then return why
    typed~append(.array~of(f, v))
  end
  if keys > 1 then return "One key at a time."
  if key == "*END" then do; self~hangUp; history~append(.array~of("send", "*END")); return ""; end
  kind = target~keyKind(file, waiting, key)
  if kind == "" then return key "is not a key of the record" waiting~name"."
  a = .directory~new; a["AID"] = key
  numbers = .directory~new
  do x over typed
    f = x[1]
    if f~decimals == "" then do; a[f~name] = x[2]; iterate; end
    n = target~numberFrom(f, x[2])
    if n~word(1) == "!" then return n~subword(2)
    a[f~name] = n
  end
  do x over typed                                                        -- all of it may be typed: now on the terminal
    f = x[1]
    r = model~setCursor(f~row, f~column)
    r = model~setInputField("F" || ((f~row - 1) * file~columns + f~column)~right(4, "0"), "")
    if x[2] \== "" then r = model~typeAtCursor(x[2])
    if \r~ok then return "The 5250 refused it:" r~code r~message
  end
  r = model~queueReadModified(key)
  if \r~ok then return "The 5250 refused the key:" r~code r~message
  answer = a
  history~append(.array~of("send", input~strip))
  return ""
::method hangUp                            -- the workstation is gone
  expose gone waiting
  gone = .true; waiting = .nil
::method screen                            -- what stands on it, .Array of lines; inputs still empty as underlines
  expose model file waiting target
  out = .array~new
  if model == .nil then return out
  do i = 1 to file~rows; out~append(model~readLinearText(i, 1, file~columns)); end
  if waiting \== .nil then do f over waiting~fields
    if f~row = 0 | \f~inputCapable then iterate
    r = f~row; c = f~column
    do target~cells(f)
      if c > file~columns then do; c = 1; r += 1; end
      if out[r]~substr(c, 1) == " " | out[r]~substr(c, 1) == "00"x then out[r] = out[r]~overlay("_", c)
      c += 1
    end
  end
  return out
::method shows                             -- does that text stand on the screen?
  use strict arg text
  do l over self~screen; if l~pos(text) > 0 then return .true; end
  return .false
