/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution. A copy is also available at https://www.oorexx.org/license.html */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 2026-12-31.           */
/*----------------------------------------------------------------------------*/
/* oodnative.cls: ooDialog's renderer made of native Android views.
 *
 * ooDialog's layer (oodWeb.cls, unchanged) reaches a renderer through one
 * object and takes its events through one handler (the contract is written
 * down in the Qt6 lane's RENDERER_CONTRACT.md).  The page in the web view is
 * one such renderer; this class is another, written in ooRexx on the .Android
 * class (android.cls): Java holds no policy of it.
 *
 * Stage 1 (0.1-dev18): the dialog, static text, push button, check box, radio
 * button, group box, edit, list box, combo box, progress bar, the message
 * box, and their events.  What is not here yet answers as "nothing" and is
 * named once on the console, so a program still runs and the gap is seen.
 *
 * The state a program asks for (a text, a check, a selection, the items of a
 * list) is kept here in Rexx and kept current by the views' events, so asking
 * costs no crossing to Android.  What changes a view is posted and crosses
 * with the next batch.
 */

::requires "android.cls"

::class OodNativeRenderer public
::attribute handler get

::method init
  expose handler dialogs order events missing
  handler = .nil
  dialogs = .directory~new         -- by key
  order = .array~new               -- the keys, the top dialog last
  events = .queue~new              -- page events waiting for the pump
  missing = .set~new

::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2026-12-31"

/* ---- what js.cls needs ----------------------------------------------------- */

::method setHandler
  expose handler
  use strict arg handler
  .Android~onRoot("dialog", self, "boxAnswered")
  return "1"

::method typeof
  use strict arg name
  if self~hasMethod(name) & \.set~of("GDIBATCH", "GDISHOW")~hasIndex(name~upper) then return "function"
  return "undefined"

/* One event for the pump: views' events are taken and turned into the page
   events ooDialog's layer knows; .nil if none came in the time. */
::method nextEvent unguarded
  expose events handler
  use arg seconds = 0
  if events~items == 0 then do
    event = .Android~nextEvent(seconds)
    if event \== .nil then event~dispatch
  end
  fields = self~pull
  if fields == .nil then return .nil
  return .OodNativeEvent~new(handler, fields)

::method pull
  expose events
  if events~items == 0 then return .nil
  return events~pull

::method fire
  expose events
  use strict arg key, kind, id, code, extra = ""
  events~queue(.array~of(key~string, kind, id~string, code~string, extra~string))

/* what is not made yet: said once, answered as nothing */
::method unknown
  expose missing
  use arg name, arguments
  self~notYet("message" name)
  return ""

::method notYet
  expose missing
  use strict arg what
  if missing~hasIndex(what) then return
  missing~put(what)
  say "[ooDialog native renderer: not made yet:" what"]"

/* ---- measures -------------------------------------------------------------- */

::method screen
  size = .Android~rootSize
  return size[1] size[2]

/* the font size in sp for a size in points, as the page scales it (96/72, then 1.25) */
::method spOf
  use strict arg points
  if \points~datatype("N") then points = 8
  if points <= 0 then points = 8
  return format(points * 96 / 72 * 1.25, , 1)

/* the pixels of one dialog unit across and down, as Windows computes them from the font */
::method unitsOf
  use strict arg sp
  box = .Android~measure("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz", sp)
  fx = ((box[1] / 26 + 1) / 2)~trunc / 4
  fy = format(box[2], , 0) / 8
  if fx <= 0 then fx = 1
  if fy <= 0 then fy = 1
  return .array~of(fx, fy)

::method measure
  use strict arg text, fontName = "", fontSize = 8
  sp = self~spOf(fontSize)
  units = self~unitsOf(sp)
  box = .Android~measure(text, sp)
  lines = text~countStr("0a"x) + 1
  wide = box[1]; high = box[2] * lines
  return self~ceil(wide / units[1]) self~ceil(high / units[2]) self~ceil(wide) self~ceil(high) units[1] units[2]

/* a colour as the layer gives it (#rrggbb, or rgb(r, g, b)) as #rrggbb; "" for none */
::method colorOf
  use strict arg colour
  colour = colour~strip
  if colour~left(1) == "#" & colour~length == 7 then return colour
  if colour~left(4)~lower == "rgb(" then do
    parse var colour "(" red "," green "," blue ")"
    if red~strip~datatype("W") & green~strip~datatype("W") & blue~strip~datatype("W") then
      return "#" || red~strip~d2x(2)~lower || green~strip~d2x(2)~lower || blue~strip~d2x(2)~lower
  end
  return ""

::method ceil
  use strict arg number
  whole = number~trunc
  if number > whole then return whole + 1
  return whole

/* ---- dialogs --------------------------------------------------------------- */

::method create
  expose dialogs order
  use strict arg spec, controls = (.array~new)
  key = spec["key"]
  d = .OodNativeDialog~new(key, self)
  opts = self~text(spec["opts"])~upper
  d~opts = opts
  d~modal = (self~text(spec["modeless"]) == "")
  root = .Android~rootSize
  sp = self~spOf(self~text(spec["fontSize"]))
  units = self~unitsOf(sp)
  cx = spec["cx"]; cy = spec["cy"]
  /* a dialog wider than the screen gets a smaller font, down to six tenths, rather than be cut */
  if cx * units[1] > root[1] & root[1] > 0 then do
    sp = format(max(sp * 0.6, sp * root[1] / (cx * units[1])), , 1)
    units = self~unitsOf(sp)
  end
  d~sp = sp; d~fx = units[1]; d~fy = units[2]
  d~cx = cx; d~cy = cy
  wide = format(cx * d~fx, , 0); high = format(cy * d~fy, , 0)
  bar = .Android~dp(36)
  left = max(0, (root[1] - wide) % 2)
  top = max(0, (root[2] - high - bar) % 3)
  if \opts~caselessPos("CENTER") > 0 then do
    left = min(format(spec["x"] * d~fx, , 0), max(0, root[1] - wide))
    top = min(format(spec["y"] * d~fy, , 0), max(0, root[2] - high - bar))
  end
  d~left = left; d~top = top; d~wide = wide; d~high = high; d~bar = bar

  /* the frame: a shade behind a modal dialog, the dialog's panel, its title and its client area */
  if d~modal then do
    d~shade = .Android~view("panel")
    d~shade~placePx(0, 0, root[1], root[2])
    d~shade~color("", "#66000000")
    d~shade~visible = .false
  end
  d~frame = .Android~view("panel")
  d~frame~placePx(left, top, wide, high + bar)
  d~frame~color("", "#f0f0f0")
  d~frame~visible = .false
  d~title = .Android~view("label", d~frame)
  d~title~placePx(0, 0, wide - bar, bar)
  d~title~color("#ffffff", "#1976d2")
  d~title~font(15, .true)
  d~title~compact(.Android~dp(10))
  d~title~text = self~text(spec["title"])
  d~caption = self~text(spec["title"])
  d~closer = .Android~view("button", d~frame)
  d~closer~placePx(wide - bar, 0, bar, bar)
  d~closer~compact(0)
  d~closer~color("#ffffff", "#1976d2")
  d~closer~text = "X"
  d~closer~gravity("center")
  d~closer~on("click", d, "closePressed")
  if opts~caselessPos("NOMENU") > 0 then d~closer~visible = .false
  d~client = .Android~view("panel", d~frame)
  d~client~placePx(0, bar, wide, high)

  dialogs[key] = d
  order~append(key)
  do control over controls
    d~addControl(control)
  end
  return d~fx d~fy wide (high + bar)

::method text                      -- a value that may be missing, as a string
  use strict arg value
  if value == .nil then return ""
  return value~string

::method dialog
  expose dialogs
  use strict arg key
  return dialogs[key~string]

::method addControl
  use strict arg key, control
  d = self~dialog(key)
  if d == .nil then return "0"
  d~addControl(control)
  return "1"

::method show
  use strict arg key, how = ""
  d = self~dialog(key)
  if d == .nil then return "0"
  hide = how~upper~pos("HIDE") > 0
  d~frame~visible = \hide
  if d~shade \== .nil then d~shade~visible = \hide
  d~shown = \hide
  .Android~flush
  return "1"

::method destroy
  expose dialogs order
  use strict arg key
  d = self~dialog(key)
  if d == .nil then return "0"
  d~discard
  dialogs~remove(key~string)
  at = order~index(key)
  if at \== .nil then order~remove(at)
  order = order~makeArray
  .Android~flush
  return "1"

::method topDialog
  expose order
  if order~items == 0 then return "0"
  return order[order~items]

::method sub
  use strict arg key, id, code
  d = self~dialog(key)
  if d \== .nil then d~subs~put(id"."code)
  return "1"

/* ---- the message box --------------------------------------------------------
   Android's own; its answer comes back as the root's event "dialog" and is
   passed on as the page event MSGBOX(token, the button's Windows value). */
::method msgBox
  expose boxes
  use strict arg token, text, title = "", buttons = "OK", icon = ""
  if \var("BOXES") then boxes = .directory~new
  sets = .directory~new
  sets["OK"] = .array~of("OK 1")
  sets["OKCANCEL"] = .array~of("OK 1", "Cancel 2")
  sets["YESNO"] = .array~of("Yes 6", "No 7")
  sets["YESNOCANCEL"] = .array~of("Yes 6", "No 7", "Cancel 2")
  sets["RETRYCANCEL"] = .array~of("Retry 4", "Cancel 2")
  sets["ABORTRETRYIGNORE"] = .array~of("Abort 3", "Retry 4", "Ignore 5")
  sets["CANCELTRYCONTINUE"] = .array~of("Cancel 2", "Try Again 10", "Continue 11")
  set = sets[buttons~upper~space(0)]
  if set == .nil then set = sets["OK"]
  names = .array~of("", "", "")
  values = .array~new
  do i = 1 to set~items
    names[i] = set[i]~subWord(1, set[i]~words - 1)
    values[i] = set[i]~word(set[i]~words)
  end
  boxes["m"token] = values
  .Android~post("device.dialog", "m"token, title, text, names[1], names[2], names[3])
  .Android~flush
  return "1"

::method boxAnswered unguarded
  expose boxes
  use arg , extra
  parse var extra name pressed .
  if \var("BOXES") then return
  values = boxes~remove(name)
  if values == .nil then return
  token = name~substr(2)
  value = values[1]
  if pressed~datatype("W") then do
    if pressed >= 1 & pressed <= values~items then value = values[pressed]
    else if values~hasItem(2) then value = 2          -- dismissed: Cancel where there is one
  end
  self~fire(-token, "MSGBOX", token, value)

/* ---- messages and operations of controls ----------------------------------- */

::method msg
  use strict arg key, id, message, wParam = 0, lParam = 0
  d = self~dialog(key)
  if d == .nil then return "0"
  c = d~control(id)
  if c == .nil then return "0"
  return c~message(message, wParam, lParam)

::method op
  use strict arg key, id, name, a = "", b = "", c = ""
  d = self~dialog(key)
  if d == .nil then return ""
  if id == 0 then return d~operation(name, a, b, c)
  control = d~control(id)
  if control == .nil then do
    if name == "exists" then return "0"
    return ""
  end
  return control~operation(name, a, b, c)

/* ---- what has no native form yet, answered so that programs run -------------- */
::method setMenu
  self~notYet("menu bars")
  return "1"
::method popupMenu
  use strict arg token, x = 0, y = 0, records = ""
  self~notYet("popup menus")
  self~fire(-token, "MSGBOX", token, 0)
  return "1"
::method image;     return "1"
::method hasImage;  return "0"
::method windowAt;  return "0"
::method keyDown;   return "0"
::method keysDown;  return ""
::method deliver;   return "0"
::method dropName;  return ""
::method dropSize;  return "0"
::method dropFile;  return ""
::method dropPath;  return ""
::method dropFree;  return "1"
::method clipboard
  use strict arg operation, text = ""
  select case operation~lower
    when "get" then return .Android~clipboard
    when "set" then do; .Android~clipboard = text; return "1"; end
    when "empty" then do; .Android~clipboard = ""; return "1"; end
    when "has" then return (.Android~clipboard \== "")
    otherwise return ""
  end


/* A dialog on the Native tab. */
::class OodNativeDialog public
::attribute key get
::attribute opts
::attribute modal
::attribute sp
::attribute fx
::attribute fy
::attribute cx
::attribute cy
::attribute left
::attribute top
::attribute wide
::attribute high
::attribute bar
::attribute shade
::attribute frame
::attribute title
::attribute caption
::attribute closer
::attribute client
::attribute shown
::attribute subs get
::attribute group
::attribute defaultId
::attribute enabled

::method init
  expose key renderer controls all subs group shade shown defaultId enabled closable
  use strict arg key, renderer
  controls = .directory~new        -- by id, the controls with an id above 0
  all = .array~new
  subs = .set~new
  group = 0
  shade = .nil
  shown = .false
  defaultId = 1
  enabled = .true
  closable = .true

::method renderer
  expose renderer
  return renderer

::method control
  expose controls
  use strict arg id
  return controls[id~string]

::method all
  expose all
  return all

::method addControl
  expose controls all group
  use strict arg spec
  opts = self~renderer~text(spec["opts"])~upper
  if opts~wordPos("GROUP") > 0 then group = group + 1
  c = .OodNativeControl~new(self, spec, group)
  all~append(c)
  if c~id > 0 then controls[c~id~string] = c
  return c

/* a notification of a control goes to Rexx if the program asked for it, or always */
::method command
  expose key subs
  use strict arg c, code, always = .false
  if always | subs~hasIndex(c~id"."code) | subs~hasIndex(c~id".*") | subs~hasIndex("*."code) | subs~hasIndex("*.*") then
    self~renderer~fire(key, "CMD", c~id, code)

::method closePressed unguarded
  expose key closable
  if closable then self~renderer~fire(key, "CMD", 2, 0)

/* the dialog's own operations (a control id of 0) */
::method operation
  expose key closable
  use strict arg name, a, b, c
  select case name
    when "exists" then return "1"
    when "getText" then return self~caption
    when "setText" then do
      self~caption = a
      self~title~text = a
      return "1"
    end
    when "show" then do; self~frame~visible = .true; return "1"; end
    when "hide" then do; self~frame~visible = .false; return "1"; end
    when "isVisible" then return self~shown
    when "enable" then do; self~enabled = (a \== "0"); return "1"; end
    when "isEnabled" then return self~enabled
    when "focus", "top", "reposition" then return "1"
    when "focusId" then return "0"
    when "rect" then return self~left self~top (self~left + self~wide) (self~top + self~high + self~bar)
    when "clientRect" then return "0 0" self~wide self~high
    when "origin" then return self~left (self~top + self~bar) "1.000000"
    when "move" then do
      if a~datatype("N") & b~datatype("N") then do
        self~left = format(a, , 0); self~top = format(b, , 0)
        self~frame~placePx(self~left, self~top, self~wide, self~high + self~bar)
      end
      return "1"
    end
    when "size" then do
      if a~datatype("N") & b~datatype("N") then do
        self~wide = format(a, , 0); self~high = max(0, format(b, , 0) - self~bar)
        self~frame~placePx(self~left, self~top, self~wide, self~high + self~bar)
        self~title~placePx(0, 0, self~wide - self~bar, self~bar)
        self~closer~placePx(self~wide - self~bar, 0, self~bar, self~bar)
        self~client~placePx(0, self~bar, self~wide, self~high)
      end
      return "1"
    end
    when "closeBox" then do
      closable = (a \== "0")
      self~closer~enabled = closable
      return "1"
    end
    when "default" then do; self~defaultId = a; return "1"; end
    when "color" then do
      if a \== "" then self~client~color("", self~renderer~colorOf(a))
      return "1"
    end
    when "tab" then return "1"
    otherwise
      self~renderer~notYet("the dialog's operation" name)
      return ""
  end

::method discard
  expose all
  do c over all
    c~discard
  end
  self~client~remove
  self~closer~remove
  self~title~remove
  self~frame~remove
  if self~shade \== .nil then self~shade~remove

::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2026-12-31"


/* A control of a dialog: its view or views, and what the program may ask of it. */
::class OodNativeControl public
::attribute id get
::attribute kind get
::attribute opts get
::attribute group get

::method init
  expose dialog id kind opts group view extras text items selected checked value low high step,
         visible enabled modified cue x y wide tall radio
  use strict arg dialog, spec, group
  renderer = dialog~renderer
  kind = renderer~text(spec["kind"])
  id = spec["id"]
  if \id~datatype("W") then id = -1
  opts = renderer~text(spec["opts"])~upper
  text = renderer~text(spec["text"])
  items = .array~new
  selected = 0                     -- the selected item, counted from 1; 0 none
  checked = 0
  value = 0; low = 0; high = 100; step = 10
  visible = .true; enabled = .true; modified = .false; cue = ""
  extras = .array~new
  radio = .false
  x = format(spec["x"] * dialog~fx, , 0); y = format(spec["y"] * dialog~fy, , 0)
  wide = format(spec["cx"] * dialog~fx, , 0); tall = format(spec["cy"] * dialog~fy, , 0)
  parent = dialog~client
  pad = .Android~dp(4)
  select case kind
    when "BUTTON" then do
      view = .Android~view("button", parent)
      view~compact(pad)
      view~text = self~plain(text)
      view~on("click", self, "clicked")
      if self~has("DEFAULT") then dialog~defaultId = id
    end
    when "CHECK", "RADIO" then do
      radio = (kind == "RADIO")
      if radio then view = .Android~view("radio", parent)
      else view = .Android~view("check", parent)
      view~compact(0)
      view~text = self~plain(text)
      view~on("change", self, "toggled")
    end
    when "GROUP" then do
      /* Android has no group box: four thin panels are its frame, a label its text */
      half = dialog~fy * 4
      edge = max(1, .Android~dp(1))
      colour = "#a0a0a0"
      sides = .array~of(.array~of(x, y + half, wide, edge), .array~of(x, y + tall - edge, wide, edge),,
                        .array~of(x, y + half, edge, tall - half), .array~of(x + wide - edge, y + half, edge, tall - half))
      do side over sides
        line = .Android~view("panel", parent)
        line~placePx(format(side[1], , 0), format(side[2], , 0), format(side[3], , 0), format(side[4], , 0))
        line~color("", colour)
        extras~append(line)
      end
      view = .Android~view("label", parent)
      view~compact(pad)
      view~color("", "#f0f0f0")
      view~text = self~plain(text)
    end
    when "STATIC" then do
      view = .Android~view("label", parent)
      view~compact(0)
      across = "left"
      if self~has("CENTER") then across = "center"
      else if self~has("RIGHT") then across = "right"
      down = "top"
      if spec["cy"] <= 12 then down = "middle"
      view~gravity(across, down)
      view~text = self~plain(text)
      if self~has("NOTIFY") then view~on("click", self, "clicked")
    end
    when "EDIT" then do
      if self~has("MULTILINE") then view = .Android~view("memo", parent)
      else view = .Android~view("edit", parent)
      view~compact(pad)
      view~color("", "#ffffff")
      view~text = text
      view~on("change", self, "typed")
      if self~has("READONLY") then view~enabled = .false
    end
    when "LIST" then do
      view = .Android~view("list", parent)
      view~color("", "#ffffff")
      view~on("select", self, "chosen")
    end
    when "COMBO" then do
      view = .Android~view("combo", parent)
      view~on("select", self, "chosen")
    end
    when "PROGRESS" then view = .Android~view("progress", parent)
    otherwise
      renderer~notYet("the control" kind)
      view = .Android~view("label", parent)
      view~compact(pad)
      view~color("#607d8b", "#eceff1")
      view~text = "["kind~lower"]"
  end
  if kind == "GROUP" then do
    box = .Android~measure(self~plain(text), dialog~sp)
    view~placePx(x + .Android~dp(8), y, min(wide - .Android~dp(16), box[1] + 2 * pad), format(dialog~fy * 8, , 0))
  end
  else if kind == "COMBO" then view~placePx(x, y, wide, max(format(dialog~fy * 14, , 0), .Android~dp(32)))
  else view~placePx(x, y, wide, tall)
  if kind \== "LIST" & kind \== "COMBO" & kind \== "PROGRESS" then view~font(dialog~sp)
  if self~has("HIDDEN") then do
    visible = .false
    view~visible = .false
  end
  if self~has("DISABLED") then do
    enabled = .false
    view~enabled = .false
  end

::method has
  expose opts
  use strict arg word
  return opts~pos(word) > 0

/* a text without its accelerator mark: && is an ampersand */
::method plain
  use strict arg text
  out = .mutableBuffer~new
  i = 1
  do while i <= text~length
    ch = text~subChar(i)
    if ch == "&" then do
      if text~subChar(i + 1) == "&" then do
        out~append("&")
        i = i + 1
      end
    end
    else out~append(ch)
    i = i + 1
  end
  return out~string

::method dialog
  expose dialog
  return dialog

::method discard
  expose view extras
  do extra over extras
    extra~remove
  end
  view~remove

/* ---- the views' events ------------------------------------------------------ */

::method clicked unguarded
  expose dialog kind
  if kind == "STATIC" then dialog~command(self, 0, .true)
  else dialog~command(self, 0, .true)

::method toggled unguarded
  expose dialog checked radio group view
  use arg , extra
  if radio then do
    if extra \== 1 then do          -- a radio button is not put out by pressing it
      if checked == 1 then view~checked = .true
      return
    end
    do other over dialog~all
      if other \== self then other~radioOut(group)
    end
  end
  checked = extra
  dialog~command(self, 0, .true)

::method radioOut                  -- another radio button of the group was chosen
  expose radio group checked view
  use strict arg ofGroup
  if radio & group == ofGroup & checked == 1 then do
    checked = 0
    view~checked = .false
  end

::method typed unguarded
  expose dialog text modified opts view
  use arg , extra
  if extra == text then return     -- the program's own setText comes back as a change
  text = extra
  modified = .true
  dialog~command(self, 1024)       -- EN_UPDATE
  dialog~command(self, 768)        -- EN_CHANGE

::method chosen unguarded
  expose dialog kind selected
  use arg , extra
  selected = extra
  if kind == "COMBO" then do
    dialog~command(self, 9)        -- CBN_SELENDOK
    dialog~command(self, 1)        -- CBN_SELCHANGE
  end
  else dialog~command(self, 1)     -- LBN_SELCHANGE

/* ---- the Windows messages a program sends ------------------------------------ */

::method message
  expose dialog kind view checked items selected value low high step modified
  use strict arg message, w, l
  if \w~datatype("N") then w = 0
  if \l~datatype("N") then l = 0
  select
    when kind == "BUTTON" | kind == "CHECK" | kind == "RADIO" then select case message
      when 245 then do             -- BM_CLICK
        if kind \== "BUTTON" then self~setCheck(1 - (checked == 1))
        dialog~command(self, 0, .true)
        return "0"
      end
      when 240 then return checked -- BM_GETCHECK
      when 241 then do             -- BM_SETCHECK
        self~setCheck(w)
        return "0"
      end
      when 242 then return (checked == 1)   -- BM_GETSTATE
      when 243 then return "0"     -- BM_SETSTATE
      otherwise nop
    end
    when kind == "EDIT" then select case message
      when 184 then return modified         -- EM_GETMODIFY
      when 185 then do; modified = (w \= 0); return "0"; end   -- EM_SETMODIFY
      when 186 then return self~text~countStr("0a"x) + 1        -- EM_GETLINECOUNT
      when 207 then do; view~enabled = (w = 0); return "1"; end -- EM_SETREADONLY
      when 177, 197, 204, 183 then return "1"                   -- EM_SETSEL, EM_LIMITTEXT, EM_SETPASSWORDCHAR, EM_SCROLLCARET
      when 198, 210, 199 then return "0"                        -- EM_CANUNDO, EM_GETPASSWORDCHAR, EM_UNDO
      otherwise nop
    end
    when kind == "LIST" then select case message
      when 386 then do             -- LB_DELETESTRING
        if w < 0 | w >= items~items then return "-1"
        self~removeItem(w + 1)
        return items~items
      end
      when 388 then do; self~setItems(.array~new); return "0"; end   -- LB_RESETCONTENT
      when 390 then do             -- LB_SETCURSEL
        self~select(w + 1)
        return selected - 1
      end
      when 392 then return selected - 1     -- LB_GETCURSEL
      when 391 then return (selected == w + 1)   -- LB_GETSEL
      when 395 then return items~items      -- LB_GETCOUNT
      when 400 then return (selected > 0)   -- LB_GETSELCOUNT
      when 389 then do             -- LB_SETSEL
        if w \= 0 then self~select(l + 1)
        else if l < 0 | selected == l + 1 then self~select(0)
        return "0"
      end
      when 398, 404, 403, 407, 405 then return "0"
      otherwise nop
    end
    when kind == "COMBO" then select case message
      when 324 then do             -- CB_DELETESTRING
        if w < 0 | w >= items~items then return "-1"
        self~removeItem(w + 1)
        return items~items
      end
      when 326 then return items~items      -- CB_GETCOUNT
      when 327 then return selected - 1     -- CB_GETCURSEL
      when 331 then do; self~setItems(.array~new); return "0"; end   -- CB_RESETCONTENT
      when 334 then do             -- CB_SETCURSEL
        self~select(w + 1)
        return selected - 1
      end
      when 335, 322 then return "1"         -- CB_SHOWDROPDOWN, CB_SETEDITSEL
      when 343, 347, 349, 350 then return "0"
      otherwise nop
    end
    when kind == "PROGRESS" then select case message
      when 1025 then do; low = l // 65536; high = l % 65536; self~showValue; return "0"; end   -- PBM_SETRANGE: the low word, the high word
      when 1030 then do; low = w; high = l; self~showValue; return "0"; end   -- PBM_SETRANGE32
      when 1031 then do; if w \= 0 then return low; return high; end           -- PBM_GETRANGE
      when 1026 then do; old = value; value = w; self~showValue; return old; end        -- PBM_SETPOS
      when 1027 then do; old = value; value = value + w; self~showValue; return old; end -- PBM_DELTAPOS
      when 1028 then do; old = step; step = w; return old; end                 -- PBM_SETSTEP
      when 1029 then do            -- PBM_STEPIT
        old = value
        value = value + step
        if value > high then value = low + (value - high)
        self~showValue
        return old
      end
      when 1032 then return value  -- PBM_GETPOS
      otherwise return "0"
    end
    otherwise nop
  end
  dialog~renderer~notYet("message" message "of a" kind)
  return "0"

::method setCheck
  expose checked view
  use strict arg state
  checked = state
  view~checked = (state == 1)

::method showValue
  expose view value low high
  view~max = max(1, high - low)
  view~value = min(max(value - low, 0), max(1, high - low))

::method setItems
  expose items view selected
  use strict arg items
  if selected > items~items then selected = 0
  view~items = items
  if selected > 0 then view~selected = selected

::method removeItem
  expose items selected
  use strict arg index
  kept = .array~new
  do i = 1 to items~items
    if i \== index then kept~append(items[i])
  end
  if selected == index then selected = 0
  else if selected > index then selected = selected - 1
  self~setItems(kept)

::method insertItem
  expose items selected
  use strict arg at, itemText
  if at < 1 | at > items~items then do
    kept = items~copy
    kept~append(itemText)
    at = kept~items
  end
  else do
    kept = .array~new
    do i = 1 to items~items
      if i == at then kept~append(itemText)
      kept~append(items[i])
    end
    if selected >= at then selected = selected + 1
  end
  self~setItems(kept)
  return at

::method select
  expose items selected view kind
  use strict arg index
  if index < 1 | index > items~items then index = 0
  selected = index
  view~selected = index

::method text
  expose text kind items selected
  if kind == "LIST" | kind == "COMBO" then do
    if selected > 0 then return items[selected]
    return ""
  end
  return text

/* ---- the operations of ooDialog's layer -------------------------------------- */

::method operation
  expose dialog kind view text items selected visible enabled modified cue x y wide tall checked extras
  use strict arg name, a, b, c
  select case name
    when "exists" then return "1"
    when "kind" then return kind
    when "getText" then return self~text
    when "setText" then do
      if kind == "LIST" | kind == "COMBO" then return "1"
      text = a
      if kind == "EDIT" then do
        view~text = a
        dialog~command(self, 1024)
        dialog~command(self, 768)
      end
      else view~text = self~plain(a)
      return "1"
    end
    when "show" then do
      visible = .true
      view~visible = .true
      do extra over extras; extra~visible = .true; end
      return "1"
    end
    when "hide" then do
      visible = .false
      view~visible = .false
      do extra over extras; extra~visible = .false; end
      return "1"
    end
    when "isVisible" then return visible
    when "enable" then do
      enabled = (a \== "0")
      view~enabled = enabled
      return "1"
    end
    when "isEnabled" then return enabled
    when "focus" then do; view~focus; return "1"; end
    when "focusId" then return "0"
    when "rect" then do
      ox = dialog~left + x; oy = dialog~top + dialog~bar + y
      return ox oy (ox + wide) (oy + tall)
    end
    when "clientRect" then return "0 0" wide tall
    when "move" then do
      if a~datatype("N") & b~datatype("N") then do
        x = format(a, , 0); y = format(b, , 0)
        view~placePx(x, y, wide, tall)
      end
      return "1"
    end
    when "size" then do
      if a~datatype("N") & b~datatype("N") then do
        wide = format(a, , 0); tall = format(b, , 0)
        view~placePx(x, y, wide, tall)
      end
      return "1"
    end
    when "color" then do
      view~color(dialog~renderer~colorOf(b), dialog~renderer~colorOf(a))
      return "1"
    end
    when "cue" then do; cue = a; view~hint = a; return "1"; end
    when "getCue" then return cue
    when "add" then return self~insertItem(0, a) - 1
    when "insert" then do
      at = 0
      if a~datatype("W") then at = a + 1
      return self~insertItem(at, b) - 1
    end
    when "itemText" then do
      if \a~datatype("W") then return ""
      found = items[a + 1]
      if found == .nil then return ""
      return found
    end
    when "find" then do
      from = 0
      if b~datatype("W") then from = b + 1
      do pass = 1 to 2
        do i = from + 1 to items~items
          if c == "1" then do
            if items[i]~caselessEquals(a) then return i - 1
          end
          else if items[i]~caselessAbbrev(a) then return i - 1
        end
        from = 0
      end
      return -1
    end
    when "selItems" then do
      if selected > 0 then return selected
      return ""
    end
    when "sel" then return "1 1"
    when "replaceSel" then do
      text = text || a
      view~text = text
      modified = .true
      return "1"
    end
    when "line" then do
      lines = text~makeArray
      if \a~datatype("W") then return ""
      found = lines[a]
      if found == .nil then return ""
      return found
    end
    when "top", "tab", "default", "tabStops", "gbAlign", "font" then return "1"
    when "textSize" then do
      box = .Android~measure(a, dialog~sp)
      return box[1] box[2]
    end
    otherwise
      dialog~renderer~notYet("operation" name "of a" kind)
      return ""
  end

::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2026-12-31"


/* A page event for the pump: dispatch gives it to ooDialog's layer. */
::class OodNativeEvent public
::method init
  expose handler fields
  use strict arg handler, fields
::method dispatch
  expose handler fields
  if handler == .nil then return
  handler~target~sendWith(handler~message, fields)
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2026-12-31"
