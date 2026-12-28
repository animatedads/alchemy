/* CppConnectorLibrary.cls - the adapter between the Rexxmas C++ interpreter and a shared library connector.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.
   The connector core (RexxmasConnector.cls, package oorexx_rexxmas_connector) is by Luna / ChatGPT; this file only uses it.

   use:  e = .CppEngine~new; e~addLibrary(.CppConnectorLibrary~new(connector)); e~run(source, input)
         connector is a LibraryConnector: a contract (which functions, which parameters) and a provider (modelled, dummy, native, recorded).
         connector~journal has the full events; e~foreignJournal has the short form of each call.

   What the adapter does for each call, by the contract and by nothing else:
     INT         the value of the argument, as a number. The width and the byte order of the guest do not go across.
     BYTES_IN    the bytes at the pointer, read with the checks of memcpy: bounds, lifetime, every byte set. A null pointer is refused.
     BYTES_OUT   the destination is looked at before the call (it must take that many bytes); after the call the bytes are written
                 through the checked writes, and the ids of those writes go to the connector (finishWrites).
     INT_OUT     the number is made into bytes in the byte order of the flavour and written the same way.
     RETURN_ARG  the argument itself is given back.  INT  a number of the contract's width.  VOID  nothing.
   Not there: CSTRING_IN and HANDLE (refused by name). */
::requires "CppInterpreter.cls"
::requires "RexxmasConnector.cls"

::class CppConnectorLibrary public subclass CppLibrary
::constant module_version "39.4"
::constant module_lastChanged "2026-12-28"
::attribute connector
::method init
  numeric digits 40
  use strict arg connector
  if \connector~isA(.LibraryConnector) then raise syntax 93.900 additional ("CppConnectorLibrary wants a LibraryConnector")
  self~init:super
  self~connector = connector
::method name
  numeric digits 40
  return self~connector~contract~library
::method headers                            /* the headers of the contract for C++; those for C where it has none */
  numeric digits 40
  all = self~connector~contract~headers
  if all~hasIndex("c++") then return all["c++"]
  if all~hasIndex("c") then return all["c"]
  return .directory~new
::method functionNames
  numeric digits 40
  names = ""; do name over self~connector~contract~functions; names = names name; end
  return strip(names)
::method call
  numeric digits 40
  use strict arg engine, name, args
  functions = self~connector~contract~functions
  if \functions~hasIndex(name) then return .nil
  f = functions[name]; params = f~params
  if args~items \= params~items then raise syntax 93.900 additional (name "takes" params~items "arguments - does not compile")
  at = .directory~new; do i = 1 to params~items; at[params[i]~name] = i; end
  values = .directory~new
  do i = 1 to params~items                                   /* the numbers first: a length is needed before its bytes */
    p = params[i]; if p~kind \== "INT" then iterate
    v = args[i]~value; if \datatype(v, "W") then raise syntax 93.900 additional (name ":" p~name "is no whole number - does not compile")
    values[p~name] = format(v, , 0)
  end
  given = ""
  do i = 1 to params~items
    p = params[i]
    select
      when p~kind == "INT" then nop
      when p~kind == "BYTES_IN" then do
        many = self~extentOf(p, values, name)
        if self~isNull(args[i]) then self~refuse(name "with" p~name "== NULL")
        values[p~name] = engine~bytesIn(args[i], many, name); given ||= values[p~name]
      end
      when p~kind == "BYTES_OUT" then do
        many = self~extentOf(p, values, name)
        if self~isNull(args[i]) then self~refuse(name "with" p~name "== NULL")
        self~roomFor(engine, args[i], many, name)
        values[p~name] = many~string
      end
      when p~kind == "INT_OUT" then do
        if self~isNull(args[i]) then self~refuse(name "with" p~name "== NULL")
        self~roomFor(engine, args[i], p~spec("bits") % 8, name)
        values[p~name] = "1"
      end
      otherwise self~refuse(name ": a parameter of the kind" p~kind)
    end
  end
  abi = .directory~new~~put(engine~dialect~abi, "name")~~put(engine~dialect~byteOrder, "byteOrder")~~put(engine~dialect~name, "flavour")
  abi~~put(32, "intBits")~~put(engine~dialect~longBits, "longBits")~~put(8 * engine~dialect~pointerBytes, "pointerBits")      /* the names that the Objective-C adapter has too */
  site = .directory~new~~put("rexxmas-cpp", "engine")~~put(.CppEngine~module_version, "engineVersion")~~put(abi, "guestAbi")
  line = engine~currentLine; if line~isA(.String) then site["line"] = line
  step = engine~steps; if step~isA(.String) then site["step"] = step
  answer = self~connector~call(name, values, site)
  outputs = answer~outputs; written = ""
  if outputs~items > 0 then written = self~commit(engine, name, params, args, outputs)      /* the answer is checked by the core; now the guest is written, and the core is told */
  provider = "?"; events = self~connector~journal; if events~items > 0 then provider = events[events~items]["providerId"] events[events~items]["providerKind"]
  engine~journalForeign(self~name, name, given, written, provider)
  r = f~returns
  select
    when r~kind == "RETURN_ARG" then do
      key = answer~returnValue; if datatype(key, "W") then self~lastBuilt = args[key]; else self~lastBuilt = args[at[key]]
    end
    when r~kind == "INT" then do
      type = "int"; if r~spec("bits") > 32 then type = "long"
      if \r~spec("signed") then do; if type == "int" then type = "unsigned"; else type = "unsigned long"; end
      self~lastBuilt = engine~convert(.CppValue~new("raw", answer~returnValue), type)
    end
    otherwise self~lastBuilt = .CppValue~new("void", 0)
  end
  return 1
::method commit                             /* the outputs into the guest through the checked writes; the ids of the writes go to the connector */
  numeric digits 40
  use strict arg engine, name, params, args, outputs
  seq = self~connector~journal~items; before = engine~eventId; written = ""
  signal on syntax name writeFailed
  do i = 1 to params~items
    p = params[i]; if \outputs~hasIndex(p~name) then iterate
    bytes = outputs[p~name]
    if p~kind == "INT_OUT" then bytes = .ConnectorInteger~encode(bytes, p~spec("bits"), p~spec("signed"), word("LE BE", 1 + (engine~dialect~byteOrder == "big")))
    engine~bytesOut(args[i], bytes, name); written ||= bytes
  end
  signal off syntax
  self~connector~finishWrites(seq, self~writeIds(engine, before), 1)
  return written
  writeFailed:
    said = condition("O")~message
    self~connector~finishWrites(seq, self~writeIds(engine, before), 0)
    raise syntax 93.900 additional (said)
::method writeIds
  numeric digits 40
  use strict arg engine, before
  ids = .array~new; do id = before + 1 to engine~eventId; ids~append(id); end
  return ids
::method extentOf                           /* how many bytes this parameter has: a fixed count, or the value of its length parameter */
  numeric digits 40
  use strict arg p, values, name
  many = p~spec("count"); key = p~spec("lengthParam")
  if key \== .nil then do; if \values~hasIndex(key) then self~refuse(name ": the length" key "of" p~name); many = values[key]; end
  if many == .nil then self~refuse(name ": no extent for" p~name)
  if \datatype(many, "W") | many < 0 then raise syntax 93.900 additional (name "with a length that is no count - UB refused")
  return many + 0
::method isNull
  numeric digits 40
  use strict arg value
  if value~value = .nil then return 1
  if value~value~isA(.String) then return value~value == 0
  return 0
::method roomFor                            /* the destination must be there and take so many bytes, before anything is called */
  numeric digits 40
  use strict arg engine, pointer, many, name
  if many = 0 then return
  dest = engine~leavesAt(pointer, many, name); last = dest[dest~items]
  if last["at"] + last["size"] > many then raise syntax 93.900 additional (name "that ends inside a" last["type"] "- not supported yet")
