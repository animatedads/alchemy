/* Force-align the engine's own exact author text, through Blasco's bridge.
   No acoustic guessing fallback is accepted here. Reuse Claude's
   dictionary and text normalisation; preserve even sub-30ms phones. */
numeric digits 16
parse arg learnerRoot wav transcript output
config=.LearnerConfig~new(learnerRoot)
.LearnerLog~setup(output".log",.false)
.LearnerHasher~setup("")
aligner=.PhoneAligner~new(config)
decoder=aligner~alignDecoder
s=.stream~new(transcript);s~open("read")
text=""
do while s~lines>0
  text=text s~linein
end
s~close
text=.VttReader~normalise(text)
if text=="" then raise syntax 88.900 array("Empty transcript")
if \aligner~inDictionary(decoder,text) then raise syntax 88.900 array("Transcript vocabulary needs explicit pronunciations")
wave=.py~import("wave")
w=wave~open(wav,"rb")
if w~getframerate<>16000 | w~getnchannels<>1 | w~getsampwidth<>2 then raise syntax 88.900 array("Expected 16 kHz mono PCM16 WAV")
n=w~getnframes
duration=trunc(n/16)
if duration<100 | duration>120000 then raise syntax 88.900 array("Align one authored take, <=120 seconds")
data=py.box("bytes",w~readframes(n));w~close
decoder~set_align_text(py.box("str",text))
decoder~start_utt
decoder~process_raw(data,.false,.true)
decoder~end_utt
if decoder~hyp==.nil then raise syntax 88.900 array("Word alignment failed")
decoder~set_alignment
decoder~start_utt
decoder~process_raw(data,.false,.true)
decoder~end_utt
alignment=decoder~get_alignment
if alignment==.nil then raise syntax 88.900 array("Phone alignment failed")
phones=.array~new;last=0;maxGap=0;covered=0
do e over alignment~phones
  a=e~start*10;b=min(duration,(e~start+e~duration)*10)
  if b<=a then iterate
  if a<last then raise syntax 88.900 array("Overlapping alignment")
  maxGap=max(maxGap,a-last)
  row=.directory~new;row["startMs"]=a;row["endMs"]=b;row["phone"]=aligner~normalise(e~name);row["method"]="aligned"
  phones~append(row);covered+=b-a;last=b
end
maxGap=max(maxGap,duration-last)
if phones~items<text~words | maxGap>80 | covered/duration<.95 then raise syntax 88.900 array("Incomplete forced alignment")
o=.directory~new;o["schema"]="performance-slam.author-alignment/1";o["method"]="transcript-forced";o["durationMs"]=duration;o["phones"]=phones;o["wordCount"]=text~words;o["audioSha256"]=.LearnerHasher~fileSha256(wav);o["transcriptSha256"]=.LearnerHasher~fileSha256(transcript);o["maxGapMs"]=maxGap;o["coveredMs"]=covered
.json~toJsonFile(output,o)
say "Author alignment:" text~words "words," phones~items "phones," covered "of" duration "ms"
exit 0
::requires "json.cls"
::requires "LearnerConfig.cls"
::requires "LearnerExtract.cls"
::requires "LearnerKit.cls"
::requires "LearnerLog.cls"
