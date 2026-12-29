/* Usage: rexx dialect.rex c90|c95|c99|c11|c17|c23|ile|ile-ansi|aix32|aix64 source.c */
parse arg mode path
if mode=="" | path=="" then do
  say "Usage: rexx dialect.rex c90|c95|c99|c11|c17|c23|ile|ile-ansi|aix32|aix64 source.c"
  exit 2
end
signal on syntax name refused
select
  when mode=="aix32" then do
    opts=.directory~new; opts["MODE"]="32"; flavour=.CDialectAix~new(opts)
  end
  when mode=="aix64" then flavour=.CDialectAix~new
  when mode=="ile" then flavour=.CDialectIle~new
  when mode=="ile-ansi" then do
    opts=.directory~new; opts["LANGLVL"]="ANSI"; flavour=.CDialectIle~new(opts)
  end
  otherwise flavour=.CDialect~new(mode)
end
f=.stream~new(path); if left(f~open("READ"),5)\=="READY" then do; say "Cannot open source"; exit 2; end
src=f~charin(1,f~chars); f~close
e=.CEngine~new; e~dialect=flavour
result=e~run(src)
if e~output\=="" then say e~output
say result
exit 0
refused:
say condition("O")~message
exit 1
::requires "CInterpreter.cls"
::requires "CDialectIle.cls"
::requires "CDialectAix.cls"
