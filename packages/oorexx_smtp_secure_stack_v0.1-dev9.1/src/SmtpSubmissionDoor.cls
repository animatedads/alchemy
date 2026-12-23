/* The gateway package of submission.  The estate's security manager guards every package that is given to the dispatcher as
 * a gateway, and denies it files and programs by default: so there is nothing here but the one call.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev9. */
::class SmtpSubmissionDoor public
::method send class unguarded
  use strict arg ingress,detail
  return ingress~invoke("SEND",detail)
