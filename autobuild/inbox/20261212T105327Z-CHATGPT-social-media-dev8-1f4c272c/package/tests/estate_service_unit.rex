/* Actual r13938 unit for the resident-service contract used by the grid. */
service = .SocialEstateService~new
world = .SocialTestWorld~new
if service~effects('publish post1') <> 'EXTERNAL' then exit 11
if service~effects('audit snapshot') <> 'NONE' then exit 12
if service~effects('spend money') <> 'NONE' then exit 13
if service~handle('publish post1',world) <> 'simulated post1' then exit 14
if world~calls~items <> 1 then exit 15
if service~handle('spend money',world) <> 'denied paid-placement' then exit 16
if world~calls~items <> 1 then exit 17
snapshot = service~state
reconstructed = .SocialEstateService~new
reconstructed~state = snapshot
if reconstructed~state <> snapshot then exit 18
if reconstructed~handle('audit status',world) <> 'audit 3 1' then exit 19
say 'PASS estate service fixture: external effect marked, no ad spend, checkpoint restores, no live network'
exit 0
::class SocialTestWorld public
::method calls attribute
::method init
  expose calls
  calls = .array~new
::method send
  expose calls
  use strict arg kind, message
  calls~append(kind || ':' || message)
  return .true
::requires '../estate/SocialEstateService.cls'
