/* FtConnectorAdapter.cls - Fortran adapter to the Rexxmas
   library connector. Architecture: Tom Dyer. Connector core
   (RexxmasConnector.cls, vendored unmodified beside this file):
   Luna / ChatGPT, oorexx_rexxmas_connector v0.1. Adapter:
   Muse (Muse Spark 1.3), 27 December 2026.

   One contract, one journal, four languages. A connector
   library that C, C++ and Objective-C reach through their
   adapters, Fortran reaches through USE, with the same
   contract, the same provider and the same journal:

     conn = .OpenSslConnector~modelled   (or any LibraryConnector)
     .FtConnectorLibrary~new(conn, "OPENSSL")~register(engine)

     program t
       use openssl
       character*32 :: md
       call sha256(data, 3, md)
     end program

   Signature mapping, derived from the contract at registration:
     INT        -> INTEGER argument
     INT_OUT    -> INTEGER argument, copied back
     BYTES_IN   -> CHARACTER argument (extent from count or
                   lengthParam; padded/truncated to the extent)
     CSTRING_IN -> CHARACTER argument, Fortran blank padding
                   stripped at the boundary
     BYTES_OUT  -> CHARACTER argument, output copied back and
                   blank-padded to the target length
     INT return -> INTEGER function
     VOID or RETURN_ARG return -> subroutine; a RETURN_ARG
                   output arrives through its argument, as in
                   the C form the value is the buffer itself.
   Contract function names are upper-cased for Fortran; a clash
   after upper-casing, or a parameter kind with no Fortran
   mapping (HANDLE, secret, nullable, stateful), raises in the
   host at registration time, naming the function. The
   connector has no floating point, so neither does this
   adapter: REAL/COMPLEX libraries stay plain FtLibrary.

   Every call goes through LibraryConnector~call with
   guestAbi "fortran", so the journal records it beside the
   other languages' calls, and a RecordedProvider replays a
   Fortran run with no live provider. Output writes are
   committed to the argument array and finishWrites is called
   with the event sequence as audit evidence; the engine then
   copies back to the Fortran targets (its parameter and
   target checks run before the handler, so that copy cannot
   refuse). A connector refusal answers the program
   REFUSE LIBRARY_FAULT:<library>:<procedure>; the journal
   keeps the diagnostics for the host. */
::class FtConnectorLibrary public

::method init
  expose connector fortranName procs
  use strict arg connector, fortranName
  fortranName = fortranName~strip~translate
  procs = .directory~new
  contract = connector~contract
  do fname over contract~functions~allIndexes
    f = contract~functions[fname]
    if f~stateful then -
      raise syntax 98.930 additional ("stateful contract:" fname)
    local = fname~translate
    if local~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") \= 0 then -
      raise syntax 98.931 additional ("no Fortran name for:" fname)
    if procs~hasIndex(local) then -
      raise syntax 98.932 additional ("Fortran name clash:" local)
    argTypes = .array~new
    do p over f~params
      if p~spec("secret", 0) | p~spec("nullable", 0) then -
        raise syntax 98.933 additional ("unsupported contract:" fname p~name)
      select
        when p~kind = "INT" | p~kind = "INT_OUT" then -
          argTypes~append("INTEGER")
        when wordpos(p~kind, "BYTES_IN BYTES_OUT CSTRING_IN") > 0 then -
          argTypes~append("CHARACTER")
        otherwise -
          raise syntax 98.934 additional ( -
            "no Fortran mapping:" fname p~name p~kind)
      end
    end
    entry = .directory~new
    entry["contractName"] = fname
    entry["function"] = f
    entry["argTypes"] = argTypes
    procs[local] = entry
  end

::attribute connector get
::attribute fortranName get

::method register
  expose connector fortranName procs
  use strict arg engine
  lib = .FtLibrary~new(fortranName, self)
  do local over procs~allIndexes
    f = procs[local]["function"]
    if f~returns~kind = "INT" then -
      lib~function(local, "INTEGER", procs[local]["argTypes"], -
        "call_"local)
    else if wordpos(f~returns~kind, "VOID RETURN_ARG") > 0 then -
      lib~subroutine(local, procs[local]["argTypes"], "call_"local)
    else -
      raise syntax 98.935 additional ( -
        "no Fortran mapping: return" procs[local]["contractName"] -
        f~returns~kind)
  end
  engine~registerLibrary(lib)
  return engine

::method unknown
  expose connector procs
  use strict arg msg, msgArgs
  if \msg~translate~abbrev("CALL_") then -
    raise syntax 97.001 additional ("unknown method" msg)
  local = msg~substr(6)~translate
  entry = procs[local]
  f = entry["function"]
  args = msgArgs[1]
  values = .directory~new
  do j = 1 to f~params~items
    p = f~params[j]
    select
      when p~kind = "INT" then values[p~name] = args[j] || ""
      when p~kind = "INT_OUT" then values[p~name] = "1"
      when p~kind = "CSTRING_IN" then -
        values[p~name] = args[j]~strip("Trailing")
      when p~kind = "BYTES_IN" then do
        extent = self~extent(p, f, args)
        values[p~name] = left(args[j], extent)
      end
      when p~kind = "BYTES_OUT" then -
        values[p~name] = self~extent(p, f, args) || ""
      otherwise nop
    end
  end
  site = .directory~new
  site["guestAbi"] = "fortran"
  site["language"] = "FORTRAN"
  site["adapter"] = "FtConnectorAdapter/0.1"
  signal on syntax name connectorRefused
  answer = connector~call(entry["contractName"], values, site)
  signal off syntax
  outputs = 0
  do j = 1 to f~params~items
    p = f~params[j]
    if wordpos(p~kind, "BYTES_OUT INT_OUT") = 0 then iterate
    outputs = outputs + 1
    if p~kind = "INT_OUT" then args[j] = answer~outputs[p~name] + 0
    else args[j] = left(answer~outputs[p~name], -
      max(args[j]~length, answer~outputs[p~name]~length))
  end
  if outputs > 0 then do
    seq = connector~journal~items
    connector~finishWrites(seq, .array~of(seq), 1)
  end
  if f~returns~kind = "INT" then return answer~returnValue + 0
  return 0
  connectorRefused:
  signal off syntax
  raise syntax 98.937 additional (condition("O")~message)

::method extent private
  use strict arg p, f, args
  n = p~spec("count")
  if n \= .nil then return n
  key = p~spec("lengthParam")
  do j = 1 to f~params~items
    if f~params[j]~name = key then return args[j]
  end
  raise syntax 98.936 additional ("missing extent:" p~name)

::requires "FtLibrary.cls"
::requires "libraries/connector/RexxmasConnector.cls"
