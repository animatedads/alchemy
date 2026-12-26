/* transform_file_careful.rex - Gemini's transform, with the two
 * changes fault injection argues for: trap NOTREADY as well as
 * SYNTAX, and check what charout says it did not write. */
parse arg infile outfile rest

if infile = "" | outfile = "" | rest \= "" then do
  say "Usage: rexx transform_file_careful.rex INPUT_FILE OUTPUT_FILE"
  exit 1
end

signal on syntax name failed
signal on notready name failed

inStream = .stream~new(infile)
if inStream~query("exists") = "" then do
  say "Error: input file not found:" infile
  exit 1
end

inStream~open("read")
content = inStream~charin(1, inStream~chars)
inStream~close

transformed = content~upper

outStream = .stream~new(outfile)
if outStream~query("exists") \= "" then do
  outStream~open("write replace")
  outStream~close
end

outStream~open("write")
notWritten = outStream~charout(transformed)
if notWritten \= 0 then do
  say "Error:" notWritten "of" transformed~length ,
      "bytes not written to" outfile
  exit 1
end
outStream~close

say "Wrote" transformed~length "bytes to" outfile
exit 0

failed:
  say "Error:" condition("C") "on" condition("D")
  exit 1
