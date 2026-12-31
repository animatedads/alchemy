/* RsView.cls - what a person has in front of him: lines, and things that he can use, by the names that he reads.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026. */
::class RsFault public
::attribute code get
::attribute text get
::method init; expose code text; use strict arg code, text
::method raise class; use strict arg code, text; raise syntax 93.900 array (self~new(code, text))
::method of class
  use strict arg object
  a = object["ADDITIONAL"]; if \a~isA(.array) then return .nil
  do x over a; if x~isA(.RsFault) then return x; end
  return .nil

::class RsControl public
::attribute kind get          /* textbox choice checkbox button link field */
::attribute label get
::attribute line get          /* the line that it stands on */
::attribute ref get           /* the target's own name for it: never in a manual */
::attribute value               /* may be changed: what was typed and not sent yet */
::attribute secret get
::method init; expose kind label line ref value secret; use strict arg kind, label, line, ref, value = "", secret = .false

::class RsView public
::attribute place get         /* a name for this screen, without numbers of one visit */
::attribute title get
::attribute lines get
::attribute controls get
::attribute notices
::attribute question         /* a box that waits for yes or no; "" when there is none */
::method init
  expose place title lines controls notices
  use strict arg place, title, lines, controls
  notices = .array~new; self~question = ""
::method text; expose lines; return lines~toString("L", "0a"x)
/* words on the screen, with blanks and line ends counted as one blank */
::method shows
  use strict arg words
  if self~question \== "" then if self~flat(self~question)~pos(self~flat(words)) > 0 then return .true
  return self~flat(self~text)~pos(self~flat(words)) > 0
::method flat private; use strict arg t; return t~translate(" ", "0a09"x || "A0"x)~space
/* the control with this label; near: the first one at or after the line that has these words */
::method find
  expose controls lines
  use strict arg label, near = ""
  all = .array~new; want = self~plain(label)
  do c over controls; if self~plain(c~label) == want then all~append(c); end
  if all~items = 0 then do
    names = .set~new; do c over controls; names~put(c~label); end
    .RsFault~raise("NOT_THERE", "there is nothing called """label""" on this screen. There is:" names~allItems~sort~toString("L", " | "))
  end
  if near \== "" then do
    at = 0; do i = 1 to lines~items; if self~flat(lines[i])~pos(self~flat(near)) > 0 then do; at = i; leave; end; end
    if at = 0 then .RsFault~raise("NOT_THERE", "the words """near""" are not on this screen")
    do c over all; if c~line >= at then return c; end
    .RsFault~raise("NOT_THERE", "there is no """label""" below """near"""")
  end
  if all~items > 1 then .RsFault~raise("WHICH_ONE", "there are" all~items "things called """label""". Say with near below which words the right one stands; a reader needs that too")
  return all[1]
::method plain private; use strict arg t; return self~flat(t)~lower
