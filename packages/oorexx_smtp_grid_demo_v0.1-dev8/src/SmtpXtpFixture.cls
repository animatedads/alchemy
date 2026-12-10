/* Test-only host composition for actual native XTP session service.
 * Uses the estate's native transport, no CLI transport/helper or clear fallback.
 * Architecture Tom Dyer. Coding ChatGPT. XTP & emulator Claude. */
::class SmtpXtpFixture public
::constant SERVICE "smtp.submit"
::constant ALIAS "SMTP.SUBMIT"
::constant ALICE "smtp-demo-alice"
::constant BOB "smtp-demo-bob"
::constant ALICE_KEY "0000000000a11ce1"
::constant BOB_KEY "000000000000b0b1"
::method provider class
  use strict arg principal="",listen=.false
  md=.directory~new
  md["XTP_MODE"]="session"; md["XTP_SERVICE"]=self~SERVICE
  md["XTP_PROTECTION"]="encrypt"; md["XTP_OPEN_TIMEOUT_MS"]=3000
  if listen then md["XTP_REQUIRE_PROTECTION"]=1
  else md["XTP_KEY_PRINCIPAL"]=principal
  addresses=.RegisteredSocketAddressProvider~new
  /* Host-only route peer name, resolved by libxtp. Never an app IP/port. */
  address=.SocketAddresses~xtp("MAILMI",.false,self~ALIAS,md)
  addresses~register(self~ALIAS,address)
  sp=.SocketProvider~new(addresses)
  sp~registerBinding("XTP",.RexxXtpSocketBinding~new(.XtpSocketBackend~new))
  return sp
::method keys class
  use strict arg path,count
  keys=.XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(path)))
  ignore=keys~require(self~SERVICE,"encrypt")
  loaded=keys~refresh
  if loaded["SOURCE"]<>"file" | loaded["COUNT"]<>count then raise syntax 88.900 array("Native XTP fixture keys not loaded")
  if keys~protectionOf(self~SERVICE)<>"encrypt" then raise syntax 88.900 array("XTP encryption profile missing")
  return keys
::method route class
  use strict arg principal
  return .XtpSession~serviceEvidence("MAILMI",self~SERVICE,principal,"encrypt","session")
::method bound class
  use strict arg session,role,principal,keyid
  e=session~evidence
  return e["SCHEMA"]=="xtp.protection.evidence/1" & e["BOUND"]=="session" & e["ROLE"]==role & e["SERVICE"]==self~SERVICE & e["PROTECTION"]=="encrypt" & e["PROFILE"]=="encrypt" & e["OPEN"]=="1" & e["KEYSTATE"]=="active" & e["KEYSOURCE"]=="file" & e["KEYPRINCIPAL"]==principal & e["KEYID"]==keyid & e["SUITE"]=="aes256gcm"
::method receive class
  use strict arg session
  bytes=session~read(1024,5000)
  if session~lastFlag<>"EOM" | bytes=="" then raise syntax 88.900 array("XTP fixture expected one bounded message")
  return bytes
::method transmit class
  use strict arg session,bytes
  if bytes=="" | bytes~length>1024 then raise syntax 88.900 array("XTP fixture message outside bound")
  if session~write(bytes,.true,5000)<>bytes~length then raise syntax 88.900 array("XTP fixture short write")
  return .true
::method finish class
  use strict arg session
  ignore=session~shutdown
  closed=session~close(5000)
  if \closed then raise syntax 88.900 array("XTP session failed clean close")
  return .true
::requires "XtpSocketProvider.cls"
::requires "XtpServiceKeys.cls"
::requires "SocketProvider.cls"
