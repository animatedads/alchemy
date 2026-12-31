/* OcShare.cls -- libraries that the host adds: a C function of a library goes
 *  through a shared connector, and what crosses is checked and written down.
 *  Architecture: Tom Dyer (26 December 2026: connectors that are chosen one by
 *  one and shared by the C, C++ and Objective-C interpreters).
 *  Code: Claude (Opus 5.6), 2026-12-26.
 *  The connector is oorexx_rexxmas_connector v0.1 (code: Luna / ChatGPT). This
 *  file asks for none of its classes by name, so an engine without a library
 *  needs no connector.
 *
 *  e~addLibrary(connector)    a .LibraryConnector; e~libraries all of them
 *  r["library"]               the calls of the run, in order, each as the text
 *                             that .ConnectorCodec~decode reads
 *  A function of the program's own with the same name wins, then a dummy, then
 *  the library, then what the interpreter has itself.
 */
::requires "OcSundry.cls"
::options digits 60

::class OcShare public subclass OcSundry
::constant module_version "0.35"
::constant module_lastChanged "2026-12-29"
/* the program as it is laid out here: that of a Mac with an Apple chip. The
   names of the fields are those the C++ and C adapters use */
::method guestAbi unguarded
  d = .directory~new; do w over "name=macos-arm64-le byteOrder=little intBits=32 longBits=64 pointerBits=64"~makeArray(" "); parse var w k "=" v; d[k] = v; end
  return d

::method addLibrary unguarded
  expose shared
  use strict arg c
  do m over .array~of("contract", "call", "finishWrites", "journal"); if \c~hasMethod(m) then raise syntax 88.900 array("a connector has the method" m); end
  if \var("shared") then shared = .array~new
  do x over shared; if x~contract~library == c~contract~library then raise syntax 88.900 array("the library" x~contract~library "is there already"); end
  do n over c~contract~functions~allIndexes; do x over shared; if x~contract~functions~hasIndex(n) then raise syntax 88.900 array(n "is in" x~contract~library "and in" c~contract~library); end; end
  shared~append(c)
::method libraries unguarded
  expose shared
  if var("shared") then return shared~copy; return .array~new

/* name of a header -> its text, for #import <name> */
::method shelf unguarded
  expose shared
  d = .directory~new; if \var("shared") then return d
  do c over shared
    h = c~contract~headers
    do k over h~allIndexes; if wordpos(k~lower, "c objc") > 0 then do n over h[k]~allIndexes; d[n] = h[k][n]; end; end
  end
  return d

::method openMore unguarded
  expose shared from written seqs
  written = 0; from = .array~new; seqs = .directory~new              /* a connector copies its journal when it is asked for it */
  if var("shared") then do c over shared; from~append(c~journal~items); seqs[c~contract~library] = from~lastItem; end
  self~openMore:super

/* the calls of this run, one text each; by library, and in each in order */
::method shareTold unguarded
  expose shared from
  l = .array~new; if \var("shared") | \var("from") then return l
  do i = 1 to min(shared~items, from~items)
    j = shared[i]~journal; if j~items = from[i] then iterate
    codec = self~libPart(shared[i], "ConnectorCodec")
    do k = from[i] + 1 to j~items; l~append(codec~encode(j[k])); end
  end
  return l
::method libPart private unguarded                          /* a class that came with the connector */
  use strict arg c, name
  k = c~class; do while k \== .object; x = k~package~findClass(name); if x \== .nil then return x; k = k~superClass; end
  raise syntax 88.900 array("the connector brings no" name)

/* the calls of a recording instead of the libraries: nothing outside is asked */
::method playLibrary unguarded
  expose shared
  use strict arg texts
  if \var("shared") then shared = .array~new
  if shared~items = 0 then raise syntax 88.900 array("the run called a library: add its connector first, for the contract")
  codec = self~libPart(shared[1], "ConnectorCodec"); by = .directory~new
  do t over texts
    v = codec~decode(t); if \by~hasIndex(v["library"]) then by[v["library"]] = .array~new; by[v["library"]]~append(v)
    if v["status"] == "FAULT" then raise syntax 88.900 array("the call of" v["function"] "on line" v["site"]["line"] "failed in the provider: that cannot be played again")
  end
  do i = 1 to shared~items
    c = shared[i]; n = c~contract~library; l = .array~new; if by~hasIndex(n) then do; l = by[n]; by~remove(n); end
    do v over l; if v["contractVersion"] \== c~contract~contractVersion then raise syntax 88.900 array("the run used" n "with the contract" v["contractVersion"] || ", and here it is" c~contract~contractVersion); end
    ok = .array~new; do v over l; if v["status"] == "OK" then ok~append(v); end
    shared[i] = self~libPart(c, "LibraryConnector")~new(c~contract, self~libPart(c, "RecordedProvider")~new(ok))
  end
  do n over by~allIndexes; raise syntax 88.900 array("the run called" n || ": add its connector first, for the contract"); end

/* ---- a call ---- */
::method sharedBy private unguarded
  expose shared
  use strict arg w
  if \var("shared") then return .nil
  do c over shared; if c~contract~functions~hasIndex(w) then return c; end
  return .nil
::method cFunction unguarded
  use strict arg w
  if self~sharedBy(w) \== .nil then return .true; return self~cFunction:super(w)
::method callC unguarded
  expose written seqs
  use strict arg w, nodes
  c = self~sharedBy(w); if c == .nil then return self~callC:super(w, nodes)
  f = c~contract~functions[w]; ps = f~params; a = .array~new; do x over nodes; a~append(self~eval(x)); end
  if a~items \= ps~items then self~refuse("ARGUMENTS", w "takes" ps~items "argument(s) and is given" a~items)
  if self~callsWatched then do; x = self~watched(w, "", a, ""); if x \== .nil then return x; end
  /* everything is looked at before the library is asked */
  give = .directory~new; size = .directory~new; to = .directory~new
  do i = 1 to ps~items; p = ps[i]; if p~kind == "INT" then do; size[p~name] = self~convert(a[i], self~shareType(p)); give[p~name] = size[p~name]; end; end
  do i = 1 to ps~items
    p = ps[i]; who = w || ", argument" i
    select case p~kind
      when "INT" then nop
      when "BYTES_IN" then do
        n = self~extentOf(p, size); s = ""
        if n > 0 then do; self~memory(a[i], who); s = self~bytesAt(a[i], n); end
        give[p~name] = s
      end
      when "CSTRING_IN" then do; self~memory(a[i], who); give[p~name] = self~txt(a[i]); end
      when "BYTES_OUT" then do; n = self~extentOf(p, size); to[p~name] = self~libRoom(a[i], n, who); give[p~name] = n; end
      when "INT_OUT" then do
        n = p~spec("bits") % 8; q = self~libRoom(a[i], n, who); t = self~elemOf(q)
        if self~evSize(t) \= n then self~refuse("TYPE", who "is a pointer to" self~words(t) || ", and" w "writes" p~spec("bits") "bits")
        to[p~name] = q; give[p~name] = 1
      end
      otherwise self~refuse("LIBRARY", c~contract~library || ":" p~kind "for" w "is not known to this interpreter")
    end
  end
  site = .directory~new; site["guestAbi"] = self~guestAbi; site["engine"] = "rexxmas-objc"; site["engineVersion"] = self~module_version; site["line"] = self~line~string; site["step"] = self~steps~string
  lib = c~contract~library; seqs[lib] = seqs[lib] + 1
  r = self~shareAsk(c, w, give, site)
  if r~isA(.string) then self~refuse("LIBRARY", c~contract~library "and" w || ":" r)
  /* an answer is there whole; now it is written, and each place gets a number */
  ids = .array~new
  if to~items > 0 then do
    signal on syntax name broken
    do i = 1 to ps~items
      p = ps[i]; if \to~hasIndex(p~name) then iterate; v = r~outputs[p~name]; q = to[p~name]
      if p~kind == "INT_OUT" then v = (v // 2 ** p~spec("bits") + 2 ** p~spec("bits"))~d2c(p~spec("bits") % 8)~reverse
      k = max(1, self~evSize(self~elemOf(q))); if v \== "" then self~putBytes(q, v)
      do (v~length + k - 1) % k; written = written + 1; ids~append(written); end
    end
    signal off syntax
    if ids~items = 0 then do; written = written + 1; ids~append(written); end    /* nothing came: the call itself */
    c~finishWrites(seqs[lib], ids)
  end
  p = f~returns
  select case p~kind
    when "VOID" then return .OcV~new("void", .nil)
    when "INT" then return .OcV~new(self~shareType(p), r~returnValue)
    otherwise do
      k = p~spec("argument"); do i = 1 to ps~items; if ps[i]~name == k | i == k then leave; end
      q = a[i]~v; if q~isA(.OcPtr) then if self~elemOf(q) \== "" then return .OcV~new("^" || self~elemOf(q), q); return a[i]
    end
  end
broken:
  o = condition("O"); signal off syntax; c~finishWrites(seqs[lib], ids, 0); raise propagate

::method shareAsk private unguarded                        /* words when it is refused */
  use strict arg c, w, give, site
  signal on syntax name no
  return c~call(w, give, site)
no:
  return condition("O")~message
::method shareType private unguarded
  use strict arg p
  k = wordpos(p~spec("bits") p~spec("signed"), "8 1 8 0 16 1 16 0 32 1 32 0 64 1 64 0")
  if k = 0 then self~refuse("LIBRARY", "a number of" p~spec("bits") "bits is not known to this interpreter")
  return word("char uchar short ushort int uint long ulong", (k + 1) % 2)
::method extentOf private unguarded
  use strict arg p, size
  if p~spec("lengthParam") \== .nil then return size[p~spec("lengthParam")]; return p~spec("count")
::method libRoom private unguarded                          /* room for n bytes that may be written */
  use strict arg a, n, who
  if n = 0 & a~v == .nil then return .OcPtr~new(.array~new, 1)
  q = self~memory(a, who); if q~isA(.OcRaw) then do; if q~run == .nil then q = self~shaped(q, "^char"); else q = .OcPtr~new(q~run, 1); end
  if n = 0 then return q
  have = self~room(q); if n > have then self~refuse("OUT_OF_BOUNDS", who "is given room for" have "byte(s), and" n "are written")
  if self~objectType(self~elemOf(q)) then self~refuse("TYPE", who "is a pointer to objects")
  c = q~cells[q~at]; if \c~alive then self~gone(c); if c~const then self~refuse("CONST", c~name "is const, and" who "is written to")
  return q
