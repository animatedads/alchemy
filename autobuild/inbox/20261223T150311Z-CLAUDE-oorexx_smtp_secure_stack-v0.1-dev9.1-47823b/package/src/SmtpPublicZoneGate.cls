/* Public Internet mail has no sovereign residency guarantee. Only an
 * explicitly GLOBAL, immutable draft may enter this egress profile.
 * The same deployment-owned StorageZoneBook is used by the protected
 * method admission and this continuing asynchronous release gate.
 * No SMTP code writes policy, trusts request geography, or guesses a
 * country from IP/DNS. A restricted private mail service is a separate
 * attested route/storage composition, not a public SMTP exception. */
::class SmtpZoneDraftRef public
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest

::class SmtpZoneDraftIdentity public
::method digest class
  use strict arg message
  /* Delimit exact byte fields by length; envelope is part of the data
     classification, not just the MIME body. Order is preserved. */
  data="SMTP-DRAFT/1:"||self~field(message~envelope~mailFrom)
  data||=message~envelope~recipients~items||":"
  do recipient over message~envelope~recipients
    data||=self~field(recipient)
  end
  data||=self~field(message~content)
  req=.directory~new
  req["data_hex"]=.RuntimeImplementationSwitch~exactBytes(data)
  attempt=.RuntimeImplementationSwitch~invoke(.RuntimeOperationContract~new("crypto.sha256.digest/1","PURE","NONE"),req)
  if \attempt~handled then raise syntax 88.900 array("Native SMTP data digest unavailable")
  if attempt~evidence~providerId<>"foreign.openssl.crypto" then raise syntax 88.900 array("Unapproved SMTP data digest")
  digest=attempt~value~string~lower
  if digest~length<>64 | verify(digest,"0123456789abcdef")<>0 then raise syntax 88.900 array("Invalid SMTP data digest")
  return digest
::method field class private
  use strict arg bytes
  return bytes~length||":"||bytes

::class SmtpPublicZoneGate public
::method init
  expose authority footprint
  use strict arg authority,footprintArg
  if authority==.nil then raise syntax 88.900 array("Shared zone authority required")
  if \authority~zoneBook~isA(.StorageZoneBook) then raise syntax 88.900 array("Shared StorageZoneBook required")
  footprint=footprintArg~copy
  do kind over .array~of("NODE:","PROVIDER:","WORKSPACE:")
    found=.false
    do endpoint over footprint
      if endpoint~left(kind~length)=kind then found=.true
    end
    if \found then raise syntax 88.900 array("Spool physical footprint missing "||kind)
  end
::method admitReference
  expose authority footprint
  use strict arg ref
  signal on any name denied
  if ref==.nil then signal denied
  book=authority~zoneBook
  policy=book~policy(ref)
  if policy==.nil then signal denied
  if \policy~global then return .SmtpResult~failure("SMTP_PUBLIC_ZONE_RESTRICTED")
  verdict=book~check(ref,footprint)
  if \verdict~allowed then signal denied
  return .SmtpResult~success(ref,"SMTP_PUBLIC_ZONE_ADMITTED")
denied:
  return .SmtpResult~failure("SMTP_PUBLIC_ZONE_DENIED")
::method bindDraft
  use strict arg ref,message
  signal on any name denied
  r=self~admitReference(ref)
  if \r~ok then return r
  if ref~digest~lower<>.SmtpZoneDraftIdentity~digest(message) then return .SmtpResult~failure("SMTP_ZONE_DIGEST_MISMATCH")
  message~metadata["smtp.zone.objectId"]=ref~objectId
  message~metadata["smtp.zone.digest"]=ref~digest~lower
  return r
denied:
  return .SmtpResult~failure("SMTP_PUBLIC_ZONE_DENIED")
::method checkMessage
  use strict arg message
  signal on any name denied
  ref=self~reference(message)
  if ref==.nil then signal denied
  r=self~admitReference(ref)
  if \r~ok then return r
  if ref~digest<>.SmtpZoneDraftIdentity~digest(message) then return .SmtpResult~failure("SMTP_ZONE_DIGEST_MISMATCH")
  return r
denied:
  return .SmtpResult~failure("SMTP_PUBLIC_ZONE_DENIED")
::method reference private
  use strict arg message
  return self~referenceFromMetadata(message~metadata)
::method referenceFromMetadata
  use strict arg metadata
  id=metadata["smtp.zone.objectId"]; digest=metadata["smtp.zone.digest"]
  if id==.nil | digest==.nil then return .nil
  if id="" | digest="" then return .nil
  return .SmtpZoneDraftRef~new(id,digest)
::method dnsAllowed
  expose authority
  use strict arg message,recipient
  signal on any name denied
  ref=self~reference(message)
  if ref==.nil then return .false
  /* The trusted deployment attests the selected real resolver and both
     directions; it may provide no evidence. No fallback to public DNS. */
  evidence=authority~publicDnsEvidence(ref,recipient)
  if evidence==.nil then return .false
  if evidence["RECIPIENT"]\==recipient then return .false
  return self~currentRoute(ref,evidence,"DNS:")
denied:
  return .false
::method pinHop
  expose authority
  use strict arg message,hop,recipients
  signal on any name denied
  ref=self~reference(message)
  if ref==.nil then signal denied
  evidence=authority~publicMxEvidence(ref,hop~host,hop~port,recipients~copy)
  if evidence==.nil then signal denied
  if evidence["HOST"]<>hop~host | evidence["PORT"]<>hop~port then signal denied
  if evidence["RECIPIENTS"]~items<>recipients~items then signal denied
  do i=1 to recipients~items
    if evidence["RECIPIENTS"][i]\==recipients[i] then signal denied
  end
  address=evidence["ADDRESS"]
  /* dev9: no address (DNS did not answer, or no public one) says nothing about zones: try the next server, or later */
  if address==.nil then return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED","no public address for "||hop~host)
  if \self~currentRoute(ref,evidence,"RECIPIENT:") then signal denied
  /* A trusted provider must return a numeric address, never another DNS
     name. A fixed native parser (inet_pton) prevents name substitution. */
  if \self~numericAddress(address) then signal denied
  evidence=evidence~copy
  evidence["FORWARD"]=evidence["FORWARD"]~copy; evidence["REVERSE"]=evidence["REVERSE"]~copy
  evidence["RECIPIENTS"]=evidence["RECIPIENTS"]~copy
  permit=.SmtpPublicRoutePermit~new(self,ref,evidence,"RECIPIENT:")
  return .SmtpResult~success(.SmtpNextHop~new(hop~host,hop~port,hop~heloName,.true,address,permit),"SMTP_ROUTE_PINNED")
denied:
  return .SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED")
::method currentRoute
  expose authority footprint
  use strict arg ref,evidence,destinationKind
  signal on any name denied
  if \self~admitReference(ref)~ok then return .false
  if evidence["VERIFIED"]\==.true then return .false
  if evidence["OBJECT_ID"]\==ref~objectId | evidence["DIGEST"]\==ref~digest then return .false
  if evidence["REVISION"]==.nil then return .false
  if evidence["REVISION"]="" then return .false
  if \authority~publicEvidenceCurrent(evidence) then return .false
  book=authority~zoneBook
  do direction over .array~of("FORWARD","REVERSE")
    path=evidence[direction]
    if path==.nil then return .false
    if \path~isA(.Array) then return .false
    do endpoint over footprint
      if \path~hasItem(endpoint) then return .false
    end
    remote=.false; route=.false
    do endpoint over path
      if endpoint~left(destinationKind~length)=destinationKind then remote=.true
      if endpoint~left(6)="ROUTE:" then route=.true
    end
    if \remote | \route then return .false
    if \book~check(ref,path)~allowed then return .false
  end
  return .true
denied:
  return .false
::method numericAddress private
  use strict arg address
  lib=.nil; buffer=.nil
  signal on any name failed
  if address~class<>.String then return .false
  if address="" | verify(address,"0123456789abcdefABCDEF:.")<>0 then return .false
  bridge=value("RF_SMTP_BRIDGE_DIR",,"ENVIRONMENT")
  if bridge="" then bridge="bridge"
  lib=.foreign~load(bridge||"/posix_ip_parse.bridge.json")
  buffer=.foreign~buffer(16)
  ok=lib~inet_pton(2,address,buffer)=1
  if \ok then ok=lib~inet_pton(10,address,buffer)=1
  buffer~close; lib~close
  return ok
failed:
  if buffer<>.nil then buffer~close
  if lib<>.nil then lib~close
  return .false

::class SmtpPublicRoutePermit
::method init
  expose gate ref evidence kind
  use strict arg gate,ref,evidence,kind
::method check
  expose gate ref evidence kind
  return gate~currentRoute(ref,evidence,kind)

::class SmtpZonedHopTransport subclass SmtpRelayTransport public
::method init
  expose gate transport
  use strict arg gate,transport
::method deliver
  expose gate transport
  use strict arg hop,message,recipients
  r=gate~pinHop(message,hop,recipients)
  if \r~ok then return r
  return transport~deliver(r~value,message,recipients)

::requires "StorageZoning.cls"
::requires "RuntimeImplementationReference.cls"
::requires "SmtpOutboundDispatcher.cls"
::requires "foreign.cls"
