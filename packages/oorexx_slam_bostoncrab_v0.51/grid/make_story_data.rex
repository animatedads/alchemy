/* make_story_data.rex - Boston Crab's stories as job data for the grid     */
/* (v0.51). Architecture: Tom Dyer. Code: Claude (Opus 5.5).                */
/* usage: rexx grid/make_story_data.rex <out file> <story folder> ...       */
/* Writes each folder's story.txt as "##BOSTON-STORY## name", its           */
/* cast.words (if any) as one "##CAST## a|b|c" line, then the story's      */
/* lines, for grid/BostonReadJob.cls.                                       */
parse arg out dirs
o = .Stream~new(out)~~open('write replace')
/* the grid emulator drops a data file's first line (a CSV header) */
o~lineout('# Boston Crab stories for grid/BostonReadJob.cls, made by grid/make_story_data.rex; this first line is not read')
n = 0
do d over dirs~subWords
  nm = d
  if nm == '.' then nm = 'root'
  o~lineout('##BOSTON-STORY##' nm)
  cf = d'/cast.words'
  if SysFileExists(cf) then do
    c = ''
    s = .Stream~new(cf)~~open('read')
    do while s~lines > 0
      w = s~linein~strip
      if w \== '' then c = c'|'w
    end
    s~close
    o~lineout('##CAST##' c~substr(2))
  end
  s = .Stream~new(d'/story.txt')~~open('read')
  do while s~lines > 0
    o~lineout(s~linein)
  end
  s~close
  n += 1
end
o~close
say 'wrote' n 'stories to' out
