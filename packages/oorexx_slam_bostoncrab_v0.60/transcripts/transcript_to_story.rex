/* transcript_to_story.rex - a YouTube transcript to story.txt (for Boston */
/* Crab) and captions.json (the timed captions, for a topic tracker).      */
/* usage: rexx transcript_to_story.rex <transcript.txt> <outdir>           */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
parse arg src outdir
t = .YouTubeTranscript~fromFile(src)
if t == .nil then do
  say 'cannot read' src
  exit 1
end
call SysMkDir outdir
call SysFileDelete outdir'/story.txt'
s = .Stream~new(outdir'/story.txt')~~open('write replace')
n = 0
do ln over t~storyText
  s~lineout(ln)
  n = n + 1
end
s~close
call SysFileDelete outdir'/captions.json'
j = .Stream~new(outdir'/captions.json')~~open('write replace')
j~charout(t~toJson)
j~lineout('')
j~close
w = 0
do c over t~captions
  w = w + t~spoken(c)~words
end
say t~captions~items 'captions,' t~chapters~items 'chapters,' w 'words,' t~noise~items 'marks removed;' n 'lines in story.txt'
::requires 'transcript.cls'
