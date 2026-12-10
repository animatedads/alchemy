/* check_grid_job.rex - Boston Crab's grid job gives the readings that       */
/* read_story gives (v0.51). Architecture: Tom Dyer. Code: Claude (Opus 5.5).*/
/* usage: rexx tests/check_grid_job.rex <story data file>                   */
/* For every story in the data (grid/make_story_data.rex), BostonReadJob's  */
/* step, which is handed the story's lines and cast and opens no story file,*/
/* must give the same reading id as Reader~readFile reading the story from  */
/* its folder. Then the job's add is checked to be order-free, as the grid  */
/* emulator combines parts in no fixed order.                               */
parse arg data .
call bostonFastCrypto
s = .Stream~new(data)~~open('read')
text = s~charIn(1, s~chars)
s~close
/* the grid drops a data file's first line; so does this test */
text = text~substr(text~pos('0a'x) + 1)
job = .BostonReadJob~new(text, 1)
fails = 0
total = job~zero
rev = job~zero
home = .Reader~home
do k = 1 to job~steps
  got = job~compute(k)
  parse var got nm '=' id
  dir = nm
  if nm == 'root' then dir = '.'
  rd = .Reader~new(home)
  rd~readFile(dir'/story.txt')
  want = .BostonReading~new(rd, .nil, dir'/story.txt')~id
  if id \== want then do
    say 'FAIL' nm': job' id 'but read_story' want
    fails += 1
  end
  total = job~add(total, got)
  rev = job~add(got, rev)
end
if total \== rev then do
  say 'FAIL add depends on order'
  fails += 1
end
say job~steps 'stories:' job~report(total)~word(1)
if fails > 0 then exit 1
say 'PASS grid job: every story handed in as data reads to the id read_story gives from its folder'
exit 0
::requires 'grid/BostonReadJob.cls'
::requires 'boston_crypto.cls'
