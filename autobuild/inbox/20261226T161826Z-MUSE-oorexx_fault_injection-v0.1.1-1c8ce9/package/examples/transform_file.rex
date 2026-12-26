/* transform_file.rex - load a file, transform its contents, and write to disk */
parse arg infile outfile rest

if infile = "" | outfile = "" | rest \= "" then do
  say "Usage: rexx transform_file.rex INPUT_FILE OUTPUT_FILE"
  exit 1
end

signal on syntax name failed

inStream = .stream~new(infile)
if inStream~query("exists") = "" then do
  say "Error: input file not found:" infile
  exit 1
end

inStream~open("read")
content = inStream~charin(1, inStream~chars)
inStream~close

/* Example transformation: uppercase all characters */
transformed = content~upper

/* Replace an existing output file cleanly before writing */
outStream = .stream~new(outfile)
if outStream~query("exists") \= "" then do
  outStream~open("write replace")
  outStream~close
end

outStream~open("write")
outStream~charout(transformed)
outStream~close

say "Wrote" transformed~length "bytes to" outfile
exit 0

failed:
  co = condition("O")
  say "Error:" co~message
  exit 1
