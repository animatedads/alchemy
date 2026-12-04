/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   Normalize a decoder's 10ms intervals to controller input. 
   Decoder trailing unclassified time is explicitly labelled silence. */
numeric digits 20
parse arg input output duration
if input="" | output="" | \duration~datatype("N") then exit 2
f=.stream~new(input); o=.stream~new(output)
if f~open("read")\=="READY:" then exit 3
if o~open("write replace")\=="READY:" then exit 3
p=0; n=0
do while f~lines>0
  parse value f~linein with a "09"x b "09"x ph
  ph=ph~strip~lower
  if ph=="+nsn+" | ph=="+spn+" then ph="sil"
  if \a~datatype("N") | \b~datatype("N") | a<>p | b<=a then exit 4
  if b>duration then b=duration
  if a>=duration then leave
  o~lineout(a||"09"x||b||"09"x||ph)
  n+=1; p=b
end
if p<duration then o~lineout(p||"09"x||duration||"09"x||"sil")
f~close; o~close
say n "decoder intervals, trailing padding" duration-p "ms."
