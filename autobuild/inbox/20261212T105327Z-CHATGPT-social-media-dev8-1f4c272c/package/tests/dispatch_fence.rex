/* Dev8: an outbox checkpoint is not a distributed reservation. */
parse arg journalPath
if journalPath == '' then exit 90
journal = .SocialFilePublicationJournal~new(journalPath)
lib = .SocialLibrary~new
policyGrant = .SocialTestGrant~new
policyGrant~grant('publish')
lib~policy = .SocialPolicy~new(policyGrant)
registry = .SocialAdapterRegistry~new
adapter = .SocialTestAdapter~new('steam-test')
registry~register(adapter)
resolver = .SocialAdapterScopedResolver~new(registry)
authority = .SocialTestPublicationAuthority~new
surface = .SocialSurface~new('steam-test','gaming.review','app:900','public')
request = .SocialPublicationRequest~new('fence:1','brand:1','account:1',surface,'publish','cms:1','v1','Post','approval:1','intent:1','story:1')
authority~permit(request)
offer = .SocialScopedCapability~new('steam-test','account:1',surface~key,'publish','rev:1','test',.true,100,0)
adapter~permit(offer)
ticket = .SocialPublicationReceipt~new(request)
journal~save(ticket)
ticket~status = 'dispatching'
journal~save(ticket)
/* An unconfigured fleet may have a perfectly valid outbox and still MUST NOT send. */
defaultDeny = .SocialDispatchGuard~new(authority,resolver,lib~policy,journal)
call mustDeny defaultDeny,request
/* Test-only fence is SHARED by the two simulated MI guards. */
fence = .SocialTestDispatchFence~new
miLondon = .SocialDispatchGuard~new(authority,resolver,lib~policy,journal,fence)
miManchester = .SocialDispatchGuard~new(authority,resolver,lib~policy,journal,fence)
if miLondon~admit('publish',request~context) <> .true then exit 11
call mustDeny miManchester,request
if fence~reservations~items <> 1 then exit 12
/* A rebuilt guard is still refused the same id. */
miRebuilt = .SocialDispatchGuard~new(authority,resolver,lib~policy,journal,fence)
call mustDeny miRebuilt,request
adapter~revoke(offer)
call mustDeny miRebuilt,request
if adapter~operations~items <> 0 then exit 13
say 'PASS dispatch fence: deny default, shared reservation, competing MI and restart refused, revocation denied'
exit 0
mustDeny: procedure
  use arg guard, request
  signal on syntax name rejected
  granted = guard~admit('publish',request~context)
  exit 97
  rejected:
  return
::requires 'SocialAdapterContract.cls'
