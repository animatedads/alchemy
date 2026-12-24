/* check_transcript.rex - YouTubeTranscript on a sample in YouTube's copy   */
/* format (written for this test): times, spoken times, chapter marks that */
/* fall mid-sentence, and transcriber marks.                                */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
here = filespec('L', .context~package~name)
t = .YouTubeTranscript~fromFile(here'sample_transcript.txt')
fails = 0
checks = 0
call check t \== .nil, 'the sample loads'
call check t~captions~items = 6, '6 captions, got' t~captions~items
call check t~chapters~items = 2, '2 chapters'
call check t~captions[6]~start = 3735, '1:02:15 is 3735 seconds, got' t~captions[6]~start
call check t~captions[4]~chapter = 2, 'the caption after the mark is in chapter 2'
call check t~spoken(t~captions[1]) == 'Pippa opened the greenhouse door and lit the small', 'marks removed: "'t~spoken(t~captions[1])'"'
call check t~captions[1]~text~pos('[music]') > 0, 'the caption keeps its text as transcribed'
s = t~storyText
call check s~items = 4, '4 story lines, got' s~items
call check s[1] == '# Getting started', 'chapter 1 heading first'
call check s[2] == 'Pippa opened the greenhouse door and lit the small lantern. She checked the seedlings.', 'chapter 1 text: "'s[2]'"'
call check s[3] == '# The long night', 'the chapter 2 heading at the sentence end after its mark'
call check s[4] == 'The wind rose. Rosie closed the shutters and waited. By morning the lanterns were cold.', 'chapter 2 text: "'s[4]'"'
j = t~toJson
call check j~pos('"start": 3735') > 0, 'JSON carries start times'
jd = .json~fromJson(j)
call check jd['schema'] == 'alchemy.transcript.youtube/1', 'JSON schema, read back'
call check jd['captions']~items = 6, 'JSON captions, read back'
say 'check_transcript:' checks 'checks,' fails 'failed'
if fails > 0 then exit 1
exit 0
check: procedure expose fails checks
  use arg ok, what
  checks = checks + 1
  if ok then return
  fails = fails + 1
  say 'FAIL' what
  return
::requires 'transcript.cls'
::requires 'json.cls'
