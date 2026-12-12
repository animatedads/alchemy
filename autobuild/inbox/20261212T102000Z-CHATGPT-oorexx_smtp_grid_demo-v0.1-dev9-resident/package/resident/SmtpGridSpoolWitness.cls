/* Synthetic resident-service witness, NOT a production SMTP ingress/dispatcher.
 * Architecture Tom Dyer; coding ChatGPT. GridWorld owns storage and effects.
 * The host test script is the only issuer of the simulated peer operations.
 */
::class SmtpGridSpoolWitness public
::method init
  expose count
  count=0
::attribute state get
  expose count
  return count
::attribute state set
  expose count
  use strict arg count
::method effects
  use strict arg request
  if request~word(1)=="peer" then return "EXTERNAL"
  return "NONE"
::method handle
  expose count
  use strict arg request,world
  parse var request verb id fingerprint extra
  if id=="" | id~length>64 | id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")<>0 then return "REFUSED ID"
  if extra<>"" then return "REFUSED ARGUMENT"
  key="mail."||id
  prior=world~read(key)
  parse var prior oldDigest status
  select
    when verb=="admit" then do
      if fingerprint~length<>64 | fingerprint~verify("0123456789abcdef")<>0 then return "REFUSED DIGEST"
      if prior<>"" then do
        if oldDigest<>fingerprint then return "CONFLICT" id
        return "EXISTS" id
      end
      world~write(key,fingerprint "PENDING")
      count+=1
      return "ACCEPTED" id
    end
    when verb=="status" then do
      if fingerprint<>"" then return "REFUSED ARGUMENT"
      if prior=="" then return "MISSING" id
      if status=="ARMED" then status="UNCERTAIN"
      return "STATE" id status
    end
    when verb=="arm" then do
      if fingerprint<>"" then return "REFUSED ARGUMENT"
      if status<>"PENDING" then return "NO_NEW_ARM" id
      /* Durable conservative marker BEFORE the separate synthetic effect. */
      world~write(key,oldDigest "ARMED")
      return "ARMED" id
    end
    when verb=="peer" then do
      if fingerprint<>"" then return "REFUSED ARGUMENT"
      if status<>"ARMED" then return "NO_EFFECT" id
      /* Exactly one stable emulator request ID per spool in this witness.
       * GridWorld is the simulated peer, not an SMTP socket. An unresolved
       * effect remains ARMED; no fresh peer request may be issued for it. */
      world~send("smtp-peer."||id,oldDigest)
      world~write(key,oldDigest "DELIVERED")
      return "PEER_ACCEPTED" id
    end
    otherwise return "REFUSED VERB"
  end
