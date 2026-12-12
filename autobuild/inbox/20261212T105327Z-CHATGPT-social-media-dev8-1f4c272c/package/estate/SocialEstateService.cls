/* Social Media dev8 — standalone resident SERVICE fixture for the actual
 * RexxOS Grid Emulator (v0.1-dev17). The emulator owns the MI, MU, quorum,
 * service journal, outbound-effect fence and failover semantics. This class
 * does NOT use HTTP, credentials, platforms or paid placement. It exercises
 * the platform's EXTERNAL (non-replayable) effect semantics for social posts.
 * Do not deploy this demonstration class as a live social adapter. */
::class SocialEstateService public
::method init
  expose handled external
  handled = 0
  external = 0
::attribute state get
  expose handled external
  return handled external
::attribute state set
  expose handled external
  use strict arg snapshot
  parse var snapshot newHandled newExternal .
  if \datatype(newHandled,'W') | \datatype(newExternal,'W') then raise syntax 93.900 array('Invalid social service checkpoint')
  if newHandled < 0 | newExternal < 0 then raise syntax 93.900 array('Invalid social service counters')
  handled = newHandled
  external = newExternal
::method effects
  use strict arg request
  if request~word(1) == 'publish' then return 'EXTERNAL'
  return 'NONE'
::method handle
  expose handled external
  use strict arg request, world
  parse var request verb id .
  handled += 1
  select
    when verb == 'publish' then do
      if id == '' then return 'denied missing-id'
      /* This is the emulator's controlled outside-world fixture, not a
       * real provider. After EXTERNAL executes, a failover must answer
       * UNCERTAIN rather than issue the action a second time. */
      external += 1
      world~send('social-simulated',id)
      return 'simulated' id
    end
    when verb == 'audit' then return 'audit' handled external
    when verb == 'spend' then return 'denied paid-placement'
    otherwise return 'denied unsupported-operation'
  end
