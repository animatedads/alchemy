/* Architecture: Tom Dyer. Coding: ChatGPT. Qualification fixture ONLY.
 * No SIP packets, credentials, phone numbers or chargeable operations.
 * GridService owns the journal, routing, failover and effect receipt.
 */
::class SipIntentFixture public
::method init
  expose a b
  a="NONE"; b="NONE"
::attribute state get
  expose a b
  return a b
::attribute state set
  expose a b
  use strict arg snapshot
  parse var snapshot a b
::method effects
  use strict arg request
  if request~word(1)=="originate" then return "EXTERNAL"
  return "NONE"
::method handle
  expose a b
  use strict arg request, world
  if request~words\==2 then return "INVALID"
  parse var request verb leg
  if leg\=="a" & leg\=="b" then return "INVALID"
  if leg=="a" then current=a
  else current=b
  select
    when verb=="status" then return "status" leg current
    when verb=="prepare" & current=="NONE" then next="PREPARED"
    when verb=="originate" & current=="PREPARED" then do
      world~send("mock-originate",leg)
      next="ORIGINATED"
    end
    when verb=="quarantine" & current=="PREPARED" then next="QUARANTINED"
    when verb=="finish" & current=="ORIGINATED" then next="FINISHED"
    otherwise return "REFUSED" leg current
  end
  if leg=="a" then a=next
  else b=next
  return verb leg next
