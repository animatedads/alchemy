/* check_grid_scenario.rex - what the grid reported for Boston's jobs is    */
/* what read_story gives (v0.55). Architecture: Tom Dyer.                   */
/* Code: Claude (Fable 5.2).                                                */
/* usage: rexx tests/check_grid_scenario.rex <emulator events file>         */
/* Each "PASS <job> ... readings=N name=hex16 ..." line of the emulator's   */
/* events must name every story of that job's data once, each with the      */
/* first 16 hex digits of the id Reader~readFile gives reading the story    */
/* from its folder: 20 for J1, 3 for J2. The emulator compares with its own */
/* undisturbed run of the job class; this compares with the Reader itself.  */
parse arg events .
call bostonFastCrypto
want = .Directory~new
want['J1'] = 20
want['J2'] = 3
seen = .Directory~new
fails = 0
home = .Reader~home
s = .Stream~new(events)
if s~open('read') \== 'READY:' then do
  say 'FAIL no events file' events
  exit 1
end
do while s~lines > 0
  ln = s~linein
  p = ln~pos(' PASS J')
  if p = 0 then iterate
  parse value ln~substr(p + 6) with job . 'readings=' n rest
  if \want~hasIndex(job) then iterate
  got = 0
  do w over rest~subWords
    if w~pos('=') < 2 then leave
    parse var w nm '=' hex
    if hex~length \== 16 then leave
    dir = nm
    if nm == 'root' then dir = '.'
    rd = .Reader~new(home)
    rd~readFile(dir'/story.txt')
    id = .BostonReading~new(rd, .nil, nm)~id
    parse var id 'sha256:' full
    if full~left(16) \== hex then do
      say 'FAIL' job nm': the grid reported' hex', read_story gives' full~left(16)
      fails += 1
    end
    got += 1
  end
  if n \== want[job] | got \== want[job] then do
    say 'FAIL' job': readings='n',' got 'checked, want' want[job]
    fails += 1
  end
  seen[job] = got
end
s~close
do job over want~allIndexes
  if \seen~hasIndex(job) then do
    say 'FAIL no PASS line for' job
    fails += 1
  end
end
if fails > 0 then exit 1
say 'PASS grid scenario readings: J1' seen['J1'] 'and J2' seen['J2'] 'stories, each the id read_story gives'
exit 0
::requires 'reading.cls'
::requires 'boston_crypto.cls'
