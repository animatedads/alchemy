/* check_grid_service.rex - the readings Boston's resident service gave on  */
/* the grid are what read_story gives (v0.56). Architecture: Tom Dyer.      */
/* Code: Claude (Opus 5.5).                                                 */
/* usage: rexx tests/check_grid_service.rex <emulator events file>          */
/* Every "REPLY BOSTON rN: name=sha256:hex..." line (the emulator logs the  */
/* replies a recovery gave) must hold the start of the id Reader~readFile   */
/* gives reading that story from its folder. At least one must be there:   */
/* boston_service.scn kills the live after r9 is journalled.                */
parse arg events .
call bostonFastCrypto
home = .Reader~home
n = 0
fails = 0
s = .Stream~new(events)
if s~open('read') \== 'READY:' then do
  say 'FAIL no events file' events
  exit 1
end
do while s~lines > 0
  ln = s~linein
  p = ln~pos(' REPLY BOSTON r')
  if p = 0 then iterate
  parse value ln~substr(p + 13) with rid ':' nm '=sha256:' hex .
  if nm == '' | hex == '' then iterate
  nm = nm~strip
  dir = nm
  if nm == 'root' then dir = '.'
  rd = .Reader~new(home)
  rd~readFile(dir'/story.txt')
  id = .BostonReading~new(rd, .nil, nm)~id
  if id~substr(8, hex~length) \== hex then do
    say 'FAIL' rid nm': the service replied' hex', read_story gives' id~substr(8, hex~length)
    fails += 1
  end
  n += 1
end
s~close
if n = 0 then do
  say 'FAIL no recovered reply of BOSTON in the events'
  exit 1
end
if fails > 0 then exit 1
say 'PASS grid service readings:' n 'recovered reply(s), each the id read_story gives'
exit 0
::requires 'reading.cls'
::requires 'boston_crypto.cls'
