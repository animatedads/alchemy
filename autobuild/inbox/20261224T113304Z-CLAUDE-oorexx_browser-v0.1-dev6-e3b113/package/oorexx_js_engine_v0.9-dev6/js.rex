/* Rexxmas runner: rexx js.rex file.js | rexx js.rex -e "code" | stdin
   Module mode: rexx js.rex file.mjs, or --module before the file,
   -e code or stdin. Modules get top-level await, strict mode,
   import/export, and relative imports from the file's directory.
   Run from the package root, or set REXX_PATH to the src directory:
     REXX_PATH=src rexx js.rex examples/christmas.js
   Architecture/invitation: Tom Dyer. Idea: Gemini. Code: Muse. */
signal on syntax name failed
parse arg argLine
engine = .Rexxmas~new
engine~setLoopMode("real")
argLine = strip(argLine)
moduleMode = 0
if left(argLine, 9) = "--module " then do
  moduleMode = 1
  argLine = strip(substr(argLine, 10))
end
else if argLine = "--module" then do
  moduleMode = 1
  argLine = ""
end
filePath = ""
if left(argLine, 3) = "-e " then do
  code = strip(substr(argLine, 4))
  /* strip one layer of matching quotes if the shell left them */
  if length(code) >= 2 then do
    first = left(code, 1)
    last = right(code, 1)
    if first = last then do
      if first = '"' then code = substr(code, 2, length(code) - 2)
      if first = "'" then code = substr(code, 2, length(code) - 2)
    end
  end
end
else if argLine \== "" then do
  if argLine = "-" then code = readStdin()
  else do
    filePath = argLine
    code = readFile(argLine)
    if right(lower(filePath), 4) = ".mjs" then moduleMode = 1
  end
end
else do
  code = readStdin()
end
interp = engine~interpreter
if moduleMode then do
  if filePath \== "" then moduleUrl = absolutePath(filePath)
  else moduleUrl = directory()"/[eval].mjs"
  promise = interp~runModule(code, moduleUrl)
  engine~drainEventLoop
  out = .directory~new
  if interp~promiseState(promise) = "rejected" then do
    out["status"] = "throw"
    out["error"] = promise~jsGetOwn("[[PromiseResult]]")
    promise~defineHidden("[[PromiseHandled]]", .JSBoolean~true)
  end
  else do
    out["status"] = "ok"
    out["value"] = .JSUndefined~instance
  end
  out["unhandledRejections"] = engine~unhandledRejections
end
else do
  if filePath \== "" then interp~setScriptUrl(absolutePath(filePath))
  out = engine~runSafe(code)
end
unhandled = out["unhandledRejections"]
if unhandled~identityHash \== .nil~identityHash then do
  do reason over unhandled
    .error~lineout("UnhandledPromiseRejection: "engine~interpreter~errorToString(reason))
  end
end
engine~dispose
if out["status"] = "ok" then do
  if unhandled~identityHash \== .nil~identityHash then do
    if unhandled~items > 0 then exit 1
  end
  exit 0
end
if out["error"]~isA(.JSValue) then do
  .error~lineout(engine~interpreter~errorToString(out["error"]))
end
else .error~lineout(out["error"]~string)
exit 1

failed:
cond = condition('O')
.error~lineout("Rexxmas: "cond["MESSAGE"])
exit 1

::routine absolutePath
  use strict arg path
  if left(path, 1) = "/" then return path
  return directory()"/"path

::routine readFile
  use strict arg path
  stream = .stream~new(path)
  if stream~open("READ") \= "READY:" then do
    .error~lineout("Rexxmas: cannot open "path)
    exit 1
  end
  code = stream~charin(, stream~chars)
  stream~close
  return code

::routine readStdin
  code = ""
  do while lines() > 0
    code = code || linein() || "0a"x
  end
  return code

::requires "Rexxmas.cls"
