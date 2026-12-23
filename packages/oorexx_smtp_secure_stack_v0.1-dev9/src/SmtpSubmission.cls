/* SENDING MAIL: submission (port 587) and the outbound workers.
 * Who may send, and how a mail leaves:
 *   1 TLS first.  Then log in: with the person's certificate (AUTH EXTERNAL) or, for programs that cannot, with the password
 *     that also opens the mailbox (AUTH PLAIN or LOGIN).
 *   2 The mail must be signed (S/MIME) by the person who logged in, and From and MAIL FROM must be that person's address.
 *     The server never signs for anybody.
 *   3 The person must be in the operator's senders file, with the word GLOBAL: public Internet mail has no country, and the
 *     operator states that what this person sends is free to go anywhere.
 *   4 The mail passes the protected method SUBMITDRAFT of the estate's dispatcher (roles, access policy, zones), is stored,
 *     and only then is the client told 250.  Our own people get it in INBOX at once; the rest goes to the spool.
 *   5 A worker checks 2 and 3 again, signs a copy with DKIM and hands it to the receiver's mail server, over TLS with a
 *     certificate that names that server.  Without that it is not sent.
 * What could not be delivered comes back to its sender as a notice.  The notice is not signed, so it lands in
 * INBOX-UNSIGNED like all unsigned mail.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev9.  The parts it puts together: ChatGPT (dev4 to dev7.9). */
::options digits 30

/* The operator's file: one line ADDRESS GLOBAL for each person; # starts a comment.  Read again whenever it changed, so a
 * person who is taken out can send nothing more, also not what is waiting.  (Somebody new needs a new start.)
 * It is also the directory of roles for RFAuthentication and SmtpRoleReleaseAuthority, and the binding of a principal to its
 * address. */
::class SmtpSenders public
::attribute path get
::method init
  expose path byId domains stamp now
  use strict arg path,domains
  byId=.table~new; stamp=""
  do line over self~read
    byId[self~class~idFor(line)]=line
  end
  if byId~items=0 then raise syntax 88.900 array("senders file: nobody in it")
::method idFor class
  use strict arg address
  return address~upper~translate(".","@")
::method read private
  expose path domains
  if stream(path,"c","query exists")=="" then raise syntax 88.900 array("no senders file" path)
  list=.array~new; ids=.set~new; n=0
  do line over .stream~new(path)~~open("read shared")~makeArray
    n+=1; line=line~strip("T","0d"x)~strip
    if line=="" | line~left(1)=="#" then iterate
    parse var line address word rest
    a=.SmtpMailAddress~mailbox(address); if a<>.nil then a=a~lower
    if a==.nil | word\=="GLOBAL" | rest\=="" then raise syntax 88.900 array("senders file: line" n "is not ADDRESS GLOBAL")
    if a~verify("abcdefghijklmnopqrstuvwxyz0123456789._+-@")<>0 then raise syntax 88.900 array("senders file: line" n "has an address with characters that are not allowed")
    if \domains~hasItem(a~substr(a~pos("@")+1)) then raise syntax 88.900 array("senders file: line" n "is not an address of this server")
    if ids~hasIndex(self~class~idFor(a)) then raise syntax 88.900 array("senders file: line" n "names a person twice")
    ids~put(self~class~idFor(a)); list~append(a)
  end
  return list
::method ids
  expose byId
  return byId~allIndexes
::method fileStamp
  expose path
  f=.File~new(path)
  if \f~exists then return "-"
  return f~lastModified~string f~length
::method addressOf
  expose byId
  use strict arg id
  return byId[id]
/* in the list at the start, and in the file as it is now; a file that cannot be read lets nobody send */
::method maySend
  expose byId stamp now
  use strict arg id
  if \byId~hasIndex(id) then return .false
  signal on any name nobody
  s=self~fileStamp
  if s\==stamp then do
    now=.set~new; do a over self~read; now~put(self~class~idFor(a)); end
    stamp=s
  end
  return now~hasIndex(id)
nobody:
  stamp=""
  return .false
/* --- as directory roles --- */
::method active
  use strict arg principal,scope
  return self~maySend(principal)
::method rolesFor
  use strict arg principal,scope
  roles=.directory~new
  if self~maySend(principal) then roles["MAIL_SEND"]=.true
  return roles
/* --- as identity binding --- */
::method certificateIdentityFor
  use strict arg principal
  return self~addressOf(principal)
::method allowsSender
  use strict arg principal,from,reverse
  address=self~addressOf(principal)
  if address==.nil then return .false
  return from~lower==address & reverse~lower==address

/* What RFAuthentication asks: a password, or a ticket that the listener got for a certificate that TLS has checked. */
::class SmtpSubmitLogins public
::method init
  expose senders usersFile library tickets
  use strict arg senders,usersFile,bridgeDirectory
  tickets=.table~new; library=.nil
  if usersFile\=="" then library=.foreign~load(bridgeDirectory||"/openssl_kdf.bridge.json")
::method passwords
  expose library
  return library<>.nil
::method ticketFor
  expose tickets
  use strict arg address
  s=.stream~new("/dev/urandom"); s~open("read binary"); ticket="TICKET:"s~charIn(,32)~c2x; s~close
  if ticket~length<>71 then raise syntax 88.900 array("no random bytes")
  if tickets~items>1000 then tickets~empty
  tickets[ticket]=address
  return ticket
::method bind
  expose senders tickets
  use strict arg name,credential
  name=name~strip~lower; id=.SmtpSenders~idFor(name)
  address=tickets~remove(credential)
  if address<>.nil then right=(address==name)
  else right=self~password(name,credential)
  if right then right=(senders~addressOf(id)==name)
  if \right then id=""
  return .SmtpBindResult~new(right,id)
/* the users file of the IMAP service: ADDRESS rw|ro pbkdf2-sha512$ITERATIONS$SALT$HASH */
::method password private
  expose library usersFile
  use strict arg name,password
  if library==.nil | password=="" | password~length>1024 then return .false
  found=.false; first=.nil; mine=.nil
  do line over .stream~new(usersFile)~~open("read shared")~makeArray
    parse var line address . hash .
    parse var hash scheme "$" iterations "$" salt "$" wanted
    if address~left(1)=="#" | scheme\=="pbkdf2-sha512" | \iterations~datatype("W") | salt~length<>32 | wanted~length<>128 then iterate
    if first==.nil then first=.array~of(iterations,salt,wanted)
    if address~lower==name then mine=.array~of(iterations,salt,wanted)
  end
  if first==.nil then return .false
  use=mine; if mine==.nil then use=first                        /* the same work for a name that is not there */
  if use[1]<1 | use[1]>5000000 then return .false
  salt=use[2]~x2c; out=.foreign~buffer(64)
  if library~pbkdf2(password,password~length,salt,salt~length,use[1],library~sha512,64,out)<>1 then return .false
  hash=out~hex~lower; out~close
  return .SHA256~new(hash)~digest==.SHA256~new(use[3])~digest & mine<>.nil
::class SmtpBindResult
::attribute ok get
::attribute principalId get
::method init
  expose ok principalId
  use strict arg ok,principalId

/* A mail between DATA and the answer: held here under its owner, a name and its exact digest. */
::class SmtpSubmissionDrafts public
::method init
  expose held count
  held=.table~new; count=0
::method put
  expose held count
  use strict arg principal,message
  count+=1; id="S"count
  d=.directory~new; d["PRINCIPAL"]=principal; d["MESSAGE"]=message
  digest=.SmtpZoneDraftIdentity~digest(message)                  /* the same mail sent again has the same name */
  d["REF"]=.SmtpZoneDraftRef~new("SUBMISSION:"principal":"digest,digest)
  held[id]=d
  return id
::method drop
  expose held
  use strict arg id
  held~remove(id)
::method digestOf
  expose held
  use strict arg id
  return held[id]["REF"]~digest
::method mine private
  expose held
  use strict arg principal,id,revision
  if revision\=="1" then return .nil
  d=held[id]
  if d==.nil then return .nil
  if d["PRINCIPAL"]\==principal then return .nil
  return d
::method zoneReferenceFor
  use strict arg principal,id,revision
  d=self~mine(principal,id,revision)
  if d==.nil then return .nil
  return d["REF"]
::method loadFor
  use strict arg principal,id,revision
  d=self~mine(principal,id,revision)
  if d==.nil then return .SmtpResult~failure("DRAFT_NOT_AVAILABLE")
  return .SmtpResult~success(d["MESSAGE"])

/* The zone book of this server.  Places: as the operator states them.  The policy of a submitted mail is not kept: it
 * follows from the senders file each time it is asked, for the worker too, also after a new start. */
::class SmtpSubmissionZoneBook subclass StorageZoneBook
::method init
  expose senders
  use strict arg senders
  self~init:super
::method policy
  expose senders
  use strict arg ref
  parse value ref~objectId with kind ":" principal ":" rest
  if kind\=="SUBMISSION" | rest=="" then return .nil
  digest=ref~digest~string~lower
  if digest~length<>64 | digest~verify("0123456789abcdef")<>0 then return .nil
  if \senders~maySend(principal) then return .nil
  return .StorageZonePolicy~new(ref~objectId,digest,"GLOBAL","senders file of this server")

::class SmtpSubmissionZones public
::attribute footprint get
::method init
  expose book node footprint drafts resolver privateToo out back
  use strict arg senders,drafts,resolver,name,country,provider,privateToo=.false   /* privateToo: tests only, no setting */
  node="NODE:"name; footprint=.array~of(node,"PROVIDER:"provider,"WORKSPACE:"name)
  book=.SmtpSubmissionZoneBook~new(senders); until=(.DateTime~new+.TimeSpan~new(3650,0,0,0))~ticks
  do place over footprint; book~putEndpoint(.StorageZoneEndpoint~new(place,country,"operator configuration of this node",until)); end
  /* where a mail goes on the Internet is not known, and not claimed: it may be any country */
  do place over .array~of("ROUTE:INTERNET","DNS:SYSTEM","RECIPIENT:INTERNET")
    book~putEndpoint(.StorageZoneEndpoint~new(place,.StorageZoneCountries~known,"public Internet: any country",until))
  end
::method zoneBook
  expose book
  return book
/* the check before SUBMITDRAFT: done on this node, with a draft that lies on this node */
::method contextFor
  expose node footprint drafts
  use strict arg credential,principal,domain,door,action,target,methodName,args
  e=.directory~new; now=.DateTime~new
  e["VERIFIED"]=.true; e["FROM"]=now-.TimeSpan~new(0,0,0,5); e["UNTIL"]=now+.TimeSpan~new(0,0,1,0)
  e["PRINCIPAL"]=principal; e["DOMAIN"]=domain; e["FRONT_DOOR"]=door; e["ACTION"]=action
  e["OBJECT_ID"]=target~alchemyObjectId; e["METHOD"]=methodName
  e["REVISION"]="smtp-submission-1"; e["WORKGROUP"]="MAIL"; e["PROFILE"]="SUBMISSION"
  e["INGRESS_ENDPOINT"]=node; e["EXECUTION_ENDPOINT"]=node
  e["FORWARD_ROUTE"]=.array~of(node); e["REVERSE_ROUTE"]=.array~of(node)
  e["EXECUTION_FOOTPRINT"]=footprint~copy; e["INGRESS_FOOTPRINT"]=footprint~copy
  e["DATA"]=.array~new
  ref=.nil; if args~items=2 then ref=drafts~zoneReferenceFor(principal,args[1],args[2])
  if ref==.nil then return e
  d=.directory~new; d["REF"]=ref; d["SOURCE_ENDPOINT"]=node; d["SOURCE_FOOTPRINT"]=footprint~copy
  d["FORWARD_ROUTE"]=.array~of(node); d["REVERSE_ROUTE"]=.array~of(node)
  e["DATA"]~append(d)
  return e
::method publicDnsEvidence unguarded
  use strict arg ref,recipient
  e=self~evidence(ref,"DNS:SYSTEM"); e["RECIPIENT"]=recipient
  return e
/* ADDRESS is .nil when DNS has none for the host, or only addresses that are not public ones */
::method publicMxEvidence unguarded
  expose resolver privateToo
  use strict arg ref,host,port,recipients
  e=self~evidence(ref,"RECIPIENT:INTERNET")
  e["HOST"]=host; e["PORT"]=port; e["RECIPIENTS"]=recipients; e["ADDRESS"]=.nil
  r=resolver~addresses(host)
  if \r~ok then return e
  do address over r~value
    if privateToo | .SmtpResolver~isPublic(address) then do; e["ADDRESS"]=address; leave; end
  end
  return e
::method publicEvidenceCurrent unguarded
  use strict arg evidence
  return evidence["REVISION"]=="smtp-submission-1"
::method evidence private unguarded
  expose footprint
  use strict arg ref,destination
  e=.directory~new; e["VERIFIED"]=.true; e["OBJECT_ID"]=ref~objectId; e["DIGEST"]=ref~digest; e["REVISION"]="smtp-submission-1"
  e["FORWARD"]=footprint~copy~~append("ROUTE:INTERNET")~~append(destination)
  e["REVERSE"]=.array~of(destination,"ROUTE:INTERNET")~~appendAll(footprint)
  return e

/* What an outgoing mail must have; asked at submission and again before each attempt. */
::class SmtpSubmissionRules subclass SmtpPolicyInspector public
::method inspect
  use strict arg direction,session,message,context=.nil
  if direction\=="egress" then return .SmtpInspection~new(direction,"allow")
  text=message~content; end=text~pos("0d0a0d0a"x)
  if end=0 then return .SmtpInspection~new(direction,"reject","no header")
  seen.=0
  do line over text~left(end-1)~makeArray("0d0a"x)
    if line~left(1)==" " | line~left(1)=="09"x then iterate
    parse upper var line name ":"; seen.name+=1
  end
  parse value "DATE MESSAGE-ID BCC RESENT-BCC" with d m b rb
  if seen.d<>1 | seen.m<>1 then return .SmtpInspection~new(direction,"reject","one Date and one Message-ID are needed")
  if seen.b>0 | seen.rb>0 then return .SmtpInspection~new(direction,"reject","a Bcc line would show the hidden receivers")
  return .SmtpInspection~new(direction,"allow")

/* A mail that passed every check.  Its own store object is made once and found again by its digest: a client that did not
 * hear our 250 and sends the same mail again does not send it twice. */
::class SmtpSubmissionDelivery subclass StorageFabricSmtpDeliveryProvider public
::attribute woken
::method init
  expose store ledger objects woken
  use strict arg store,domains,mailboxes,ledger
  self~init:super(store,domains,.nil,mailboxes)
  objects=.table~new; woken=.false
  if stream(ledger,"c","query exists")\=="" then do line over .stream~new(ledger)~~open("read shared")~makeArray
    /* a last line cut short by a power failure is passed over; its mail had no 250 yet */
    parse var line digest object rest
    if digest~length=64 & object\=="" & rest=="" then objects[digest]=object
  end
::method relaySigned
  expose store ledger objects woken
  use strict arg session,message,recipients,evidence
  digest=message~metadata["smtp.zone.digest"]
  sender=.SmtpMailAddress~fromHeader(message~content)
  proof=.SmtpMessageSignatureEvidence~new(.true,.true,message~metadata["signature.certificateIdentity"],evidence~certificateId,evidence~profile,evidence~detail)
  class=.SmtpMailClassification~new(sender,proof)
  if class~trust\=="SIGNED" then return .SmtpResult~failure("RELAY_SIGNATURE_IDENTITY_MISMATCH")
  message~metadata["delivery.trust"]=class~trust; message~metadata["delivery.reason"]=class~reason
  message~metadata["delivery.sender"]=class~sender; message~metadata["delivery.mailbox"]=class~mailbox
  known=objects~hasIndex(digest)
  if known then message~metadata["storage.objectId"]=objects[digest]
  p=store~persist(session,message,"OUTBOUND")
  if \p~ok then return p
  if \known then do
    if lineout(ledger,digest p~value)<>0 | lineout(ledger)<>0 then return .SmtpResult~failure("STORAGE_LEDGER_WRITE_FAILED")
    objects[digest]=p~value
  end
  groups=self~classifyRecipients(message)
  do r over groups["local"]
    m=store~addMembership(p~value,self~mailboxOwner(r),class~mailbox)
    if \m~ok then return m
  end
  if groups["relay"]~items=0 then return .SmtpResult~success(p~value,"DELIVERED_DURABLE")
  spoolId="smtp-out-"digest
  if known then if store~loadSpool(spoolId)~ok then return .SmtpResult~success(spoolId,"SPOOLED_REPLAY")
  q=store~enqueue(spoolId,p~value,session,groups["relay"],evidence~certificateId)
  if \q~ok then return q
  message~metadata["spool.id"]=spoolId; woken=.true
  return .SmtpResult~success(spoolId,"SPOOLED_DURABLE")

/* The spool belongs to this process as long as it runs; its workers take turns by spool entry, not by the whole spool. */
::class SmtpProcessFence
::method init
  expose fence lease
  use strict arg root,bridgeDirectory
  fence=.SmtpLocalSpoolFence~new(root,bridgeDirectory)
  r=fence~acquire
  if \r~ok then raise syntax 88.900 array("another process works on this spool ("r~code")")
  lease=r~value
::method acquire
  return .SmtpResult~success(self,"DISPATCH_FENCE_SHARED")
::method release
  return .true

::class SmtpEffects
::method forPrincipal
  use strict arg principal,domain
  return .SmtpEffect~new(principal)
::class SmtpEffect
::method init
  expose principal snapshot framework
  use strict arg principal
  snapshot=.SecuritySnapshot~new("SMTP-SUBMISSION",principal,.DateTime~new)~seal
  framework=.SecurityPolicyFramework~new("SECURITY","1",.DateTime~new-.TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
::method assessmentFor
  expose principal snapshot framework
  use strict arg subject,object,methodName,args,info
  if subject\==principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action=.SecurityActionSurface~new("INVOKE",subject,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",object~alchemyObjectId); action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)

/* Puts it all together.  c: HOST PORT DOMAINS MAILBOXES STORE LEDGER NOTICES SENDERS USERS CERT KEY CLIENTCA NODE COUNTRY
 * PROVIDER HELO PUBLICCA SELECTOR DKIMKEY BRIDGES VERIFIER INBOUND EVENTS BANNER HOURLY WORKERS WATCH; tests may add DNS,
 * MXPORT, PRIVATETOO. */
::class SmtpSubmissionService public
::attribute worker get
::method zoneGateFor class                  /* the store needs it before the rest exists */
  use strict arg c
  c["SENDERLIST"]=.SmtpSenders~new(c["SENDERS"],c["DOMAINS"])
  if \c~hasIndex("DNS") then c["DNS"]=.SmtpResolver~new(c["BRIDGES"])
  c["DRAFTS"]=.SmtpSubmissionDrafts~new
  c["ZONES"]=.SmtpSubmissionZones~new(c["SENDERLIST"],c["DRAFTS"],c["DNS"],c["NODE"],c["COUNTRY"],c["PROVIDER"],c~hasIndex("PRIVATETOO"))
  return .SmtpPublicZoneGate~new(c["ZONES"],c["ZONES"]~footprint)
::method init
  expose c server worker
  use strict arg c
  senders=c["SENDERLIST"]; gate=c["STORE"]~publicZoneGate; scope="SMTP:MAIL"
  ring=.CryptoMacKeyRing~new; ring~addKey("attribution",self~random)      /* keys of this process only */
  proofs=.CryptoMacKeyRing~new; proofs~addKey("access",self~random)
  access=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofs,"access"),.AuthenticationVerifier~new(ring))
  policy=.AccessControlPolicy~new("SMTP-EMAIL-SEND","1","DENY",.DateTime~new-.TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")
  since=.DateTime~new-.TimeSpan~new(0,0,0,2)
  cfg=.AuthorizationConfiguration~new("MAIL","1","SERVICE","SERVICE",since,.nil,.nil,c["ZONES"])
  cfg~defineDomain(scope,c["COUNTRY"])
  cfg~allowSurface(scope,"SMTPSECUREDMAILSURFACE","SUBMITDRAFT")
  cfg~defineRole("MAIL_SEND","1","submit a signed mail",c["COUNTRY"])
  cfg~grant("MAIL_SEND","SEND",100,"ALLOW","SMTPSECUREDMAILSURFACE","SUBMITDRAFT",scope)
  cfg~entryRule(scope,"MAIL:ACTIVE",100,"ALLOW")
  cfg~action(scope,"submission","SEND","MAIL","SUBMITDRAFT",.array~of("draftId","revision"))
  cfg~seal
  n=0
  do id over senders~ids
    n+=1
    rule=.AccessControlRule~new("SEND-"n,100,"ALLOW",id,scope,"EMAIL_SEND"); rule~requireAttribute("RESOURCE_ID","SMTP:RELAY")
    rule~requireAttribute("MESSAGE_SIGNATURE_VERIFIED","1"); policy~addRule(rule~seal)
    if \cfg~bindRole("S"n,id,"MAIL_SEND",scope,since,.nil,"SERVICE",c["COUNTRY"]) then raise syntax 88.900 array("could not give the right to send")
  end
  policy~seal
  delivery=.SmtpSubmissionDelivery~new(c["STORE"],c["DOMAINS"],c["MAILBOXES"],c["LEDGER"])
  service=.SmtpSecuredServiceFactory~create(senders,.AccessPermissionsSmtpAuthorityV1~new(access,policy),senders,c["VERIFIER"],delivery,.SmtpSubmissionRules~new,.nil,c["EVENTS"])
  logins=.SmtpSubmitLogins~new(senders,c["USERS"],c["BRIDGES"])
  auth=.RFAuthentication~new(logins,senders,scope,3600)
  application=.SmtpApplicationAuthorization~start(cfg,auth,service,c["DRAFTS"],.AlchemyMacSealer~new(ring),.AlchemyCapabilityAuthority~new(ring),.SmtpEffects~new,ring,access,.PermissionAuthority~new(.AccessPermissionsSigner~new(proofs,"access")),.array~of(.SmtpSubmissionDoor~package),gate)
  tls=.SecureSocketServerConfig~new; tls~certificateFile=c["CERT"]; tls~privateKeyFile=c["KEY"]; tls~bridgeDirectory=c["BRIDGES"]
  tls~clientCAFile=c["CLIENTCA"]; tls~readTimeout=60; tls~writeTimeout=60
  server=.SmtpSubmitServer~new(c,application,auth,logins,delivery,.OpenSslSecureSocketServerProvider~new(tls))
  fence=.SmtpProcessFence~new(c["STORE"]~dispatchFenceRoot,c["BRIDGES"])
  relays=.array~new
  port=25; if c~hasIndex("MXPORT") then port=c["MXPORT"]
  do c["WORKERS"]
    relays~append(.SmtpInternetRelay~new(service,c["STORE"],c["HELO"],c["PUBLICCA"],c["DOMAINS"][1],c["SELECTOR"],c["DKIMKEY"],c["BRIDGES"],.SmtpTimedTcpConnector~new,,c["DNS"],port,fence))
  end
  worker=.SmtpOutboundWorker~new(c["STORE"],relays,delivery,c["INBOUND"],senders,c["NOTICES"],c["HELO"],c["DOMAINS"][1])
::method random private
  s=.stream~new("/dev/urandom"); s~open("read binary"); b=s~charIn(,16); s~close
  if b~length<>16 then raise syntax 88.900 array("no random bytes")
  return b~c2x~lower
::method begin                              /* listens and works; does not wait */
  expose c server worker
  use strict arg readyFile=""
  say "Rasen Falcon mail submission starting host="c["HOST"] "port="c["PORT"] "senders="c["SENDERLIST"]~ids~items "node="c["NODE"] "country="c["COUNTRY"] "workers="c["WORKERS"]
  server~start("serve",0,readyFile)
  worker~begin
  self~start("watch")
/* Somebody new may send, or a password file came: start again.  Not in the middle of handing over a mail: that would leave
 * a mail of which nobody can say whether it arrived. */
::method watch unguarded
  expose c worker
  was=c["SENDERLIST"]~fileStamp
  do forever
    call SysSleep c["WATCH"]
    now=c["SENDERLIST"]~fileStamp
    if now\==was then leave
  end
  say "SMTP senders file changed: starting again"
  worker~finish
  .foreign~load(c["BRIDGES"]"/libc_resolver.bridge.json")~quit(75)

/* Port 587. */
::class SmtpSubmitServer subclass SmtpWireServer public
::constant LOGINS 3
::method init
  expose c application auth logins delivery tls sent
  use strict arg c,application,auth,logins,delivery,tls
  self~init:super(delivery,c["HOST"],c["PORT"],c["BANNER"],tls)
  sent=.table~new
/* how many receivers this person has written to in this hour; .false when it would be too many */
::method allowance private
  expose sent c
  use strict arg id,n
  hour=date("S")time("H"); key=id hour
  if sent~items>1000 then sent~empty
  if \sent~hasIndex(key) then sent[key]=0
  if sent[key]+n>c["HOURLY"] then return .false
  sent[key]+=n
  return .true
::method serveClient unguarded
  expose c application auth logins delivery tls
  use strict arg socket
  transport=.SmtpTimedSocket~new(socket,self~IDLE_SECONDS,self~SESSION_SECONDS); reader=.SmtpLineReader~new(transport)
  secure=.false; ingress=.nil; me=""; id=""; token=""; certificates=.array~new; env=.nil; bad=0; tries=0
  signal on any name broken
  call reply "220" c["BANNER"] "ESMTP submission"
  do forever
    if bad>=self~MAX_REFUSALS then do; call reply "421 4.7.0 Too many errors"; leave; end
    line=reader~readLine(12288); if line==.nil then leave
    parse var line command argument; command=command~upper; argument=argument~strip
    select
      when command=="EHLO" | command=="HELO" then do
        env=.nil
        if command=="HELO" then do; call reply "250" c["BANNER"]; iterate; end
        call reply "250-"c["BANNER"]; call reply "250-SIZE" self~MAX_BYTES; call reply "250-8BITMIME"; call reply "250-ENHANCEDSTATUSCODES"
        if \secure then call reply "250-STARTTLS"
        else if ingress==.nil then do
          offer=""; if certificates~items>0 then offer=" EXTERNAL"
          if logins~passwords then offer||=" PLAIN LOGIN"
          if offer\=="" then call reply "250-AUTH"offer
        end
        call reply "250 HELP"
      end
      when command=="NOOP" then call reply "250 2.0.0 OK"
      when command=="RSET" then do; env=.nil; call reply "250 2.0.0 Reset"; end
      when command=="HELP" then call reply "214 2.0.0 STARTTLS, AUTH, then a mail that you signed (S/MIME)"
      when command=="QUIT" then do; call reply "221 2.0.0 Bye"; leave; end
      when command=="STARTTLS" then do
        if secure then do; bad+=1; call reply "503 5.5.1 TLS is on"; iterate; end
        call reply "220 2.0.0 Ready to start TLS"
        r=tls~upgradeServer(socket)
        if \r~ok then do; say "SMTP submission TLS refused"; leave; end
        certificates=r~value~peerEmails
        transport=.SmtpTimedSocket~new(.SecureSocketTransport~new(socket,r~value),self~IDLE_SECONDS,self~SESSION_SECONDS); reader~replaceTransport(transport); secure=.true; env=.nil
      end
      when \secure then do; bad+=1; call reply "530 5.7.0 Must issue a STARTTLS command first"; end
      when command=="AUTH" then do
        if ingress<>.nil then do; bad+=1; call reply "503 5.5.1 Already logged in"; iterate; end
        parse var argument mechanism initial; mechanism=mechanism~upper; name=""; secret=""
        select
          when mechanism=="EXTERNAL" & certificates~items>0 then do
            wish=answer(initial,"")
            if wish==.nil then do; bad+=1; call reply "501 5.5.2 Cancelled"; iterate; end
            /* the address asked for, or the first in the certificate that may send */
            do a over certificates
              a=a~lower
              if wish\=="" & wish~lower\==a then iterate
              if c["SENDERLIST"]~maySend(.SmtpSenders~idFor(a)) then do; name=a; secret=logins~ticketFor(a); leave; end
            end
          end
          when mechanism=="PLAIN" & logins~passwords then do
            text=answer(initial,"")
            if text==.nil then do; bad+=1; call reply "501 5.5.2 Cancelled"; iterate; end
            parse var text other "00"x name "00"x secret
            if other\=="" & other\==name then name=""
          end
          when mechanism=="LOGIN" & logins~passwords then do
            name=answer(initial,"Username:"~encodeBase64); if name<>.nil then secret=answer("","Password:"~encodeBase64)
            if name==.nil | secret==.nil then do; bad+=1; call reply "501 5.5.2 Cancelled"; iterate; end
          end
          otherwise do; bad+=1; call reply "504 5.5.4 Not a way to log in here"; iterate; end
        end
        name=name~strip~lower; token=.nil
        if name\=="" & secret\=="" then token=auth~login(name,secret)
        secret=""
        if token==.nil then do
          tries+=1; bad+=1; say "SMTP submission login refused by="mechanism
          call SysSleep 1
          call reply "535 5.7.8 Login refused"
          if tries>=self~LOGINS then leave
          iterate
        end
        me=name; id=.SmtpSenders~idFor(me); ingress=application~session(token,"submission")
        say "SMTP submission login ok by="mechanism
        call reply "235 2.7.0 Logged in"
      end
      when ingress==.nil then do; bad+=1; call reply "530 5.7.0 Log in first"; end
      when command=="MAIL" then do
        env=.nil
        if argument~left(5)~upper\=="FROM:" then path=.nil; else path=.SmtpMailAddress~path(argument~substr(6))
        if path==.nil then do; bad+=1; call reply "501 5.1.7 Bad sender address"; iterate; end
        if path[1]~lower\==me then do; bad+=1; call reply "553 5.7.1 The sender must be the address you logged in with"; iterate; end
        parse value path[2]~upper with "SIZE=" size .
        if size~datatype("W") then if size>self~MAX_BYTES then do; call reply "552 5.3.4 Message too large"; iterate; end
        env=.SmtpEnvelope~new(me); call reply "250 2.1.0 Sender OK"
      end
      when command=="RCPT" then do
        if env==.nil then do; bad+=1; call reply "503 5.5.1 Need MAIL FROM"; iterate; end
        if env~recipients~items>=self~MAX_RECIPIENTS then do; call reply "452 4.5.3 Too many recipients"; iterate; end
        if argument~left(3)~upper\=="TO:" then path=.nil; else path=.SmtpMailAddress~path(argument~substr(4))
        if path<>.nil then if path[1]=="" then path=.nil
        if path==.nil then do; bad+=1; call reply "501 5.1.3 Bad recipient address"; iterate; end
        if delivery~recipientStatus(path[1])=="UNKNOWN" then do; bad+=1; call reply "550 5.1.1 No such mailbox"; iterate; end
        if \env~recipients~hasItem(path[1]) then env~addRecipient(path[1])
        call reply "250 2.1.5 Recipient OK"
      end
      when command=="DATA" then do
        if env==.nil then ready=.false; else ready=(env~recipients~items>0)
        if \ready then do; bad+=1; call reply "503 5.5.1 Need MAIL FROM and RCPT TO"; iterate; end
        call reply "354 End data with <CRLF>.<CRLF>"
        mail=env; env=.nil
        text=self~readData(reader)
        if text==.nil then leave
        if text~isA(.Array) then do; call reply text[1]; iterate; end
        if \self~allowance(id,mail~recipients~items) then do; say "SMTP submission too many this hour"; call reply "451 4.7.1 Too many receivers in this hour, try again later"; iterate; end
        call reply self~submit(ingress,id,.SmtpMessage~new(mail,text))
      end
      otherwise do; bad+=1; call reply "502 5.5.2 Command not implemented"; end
    end
  end
  signal finished
broken:
  /* a client that went away, or a fault: this client only */
  o=condition("O"); say "SMTP submission client failure" o~condition o~code "line" sigl
finished:
  signal on any name gone
  if token<>.nil then if token\=="" then auth~revoke(token)
  transport~close
gone:
  return
reply:
  ignore=self~sendLine(transport,arg(1))        /* a client that has gone is seen at the next read */
  return
/* a line in Base64 that the client may have sent already; "=" is an empty one, "*" gives up */
answer: procedure expose self transport reader
  use strict arg given,question
  if given=="" then do
    if \self~sendLine(transport,"334" question) then return .nil
    given=reader~readLine(12288); if given==.nil then return .nil
  end
  if given=="*" then return .nil
  if given=="=" | given=="" then return ""
  signal on syntax name notBase64               /* and nothing of it on the console: it may be a password */
  return given~decodeBase64
notBase64:
  return .nil
::method submit private unguarded
  expose c
  use strict arg ingress,id,message
  drafts=c["DRAFTS"]; draft=.nil
  signal on any name failed
  draft=drafts~put(id,message); digest=drafts~digestOf(draft)
  detail=.table~new; detail["draftId"]=draft; detail["revision"]="1"
  r=.SmtpSubmissionDoor~send(ingress,detail)
  drafts~drop(draft)
  if r~ok then do; ok=r~value["ok"]; code=r~value["code"]; end
  else do; ok=.false; code=r~code; end
  say "SMTP submission" code "receivers="message~envelope~recipients~items "bytes="message~content~length
  if ok then return "250 2.0.0 Queued as" digest~left(16)
  select
    when code=="RELAY_MESSAGE_SIGNATURE_REQUIRED" then return "550 5.7.1 Not sent: sign the mail (S/MIME)"
    when code=="RELAY_MESSAGE_SIGNATURE_INVALID" then return "550 5.7.1 Not sent: the signature is not valid"
    when code=="RELAY_SIGNATURE_IDENTITY_MISMATCH" then return "550 5.7.1 Not sent: signed by somebody else"
    when code=="POLICY_REJECT" then return "550 5.6.0 Not sent: it needs one Date and one Message-ID, and no Bcc line"
    when wordpos(code,"EMAIL_SEND_NOT_AUTHORIZED METHOD_DENIED ACCESS_DENIED SESSION_DENIED ZONE_DENIED SMTP_PUBLIC_ZONE_DENIED")>0 then return "550 5.7.1 Not sent: you may not send this ("code")"
    otherwise return "451 4.3.0 Not taken now ("code"), try again later"
  end
failed:
  o=condition("O"); say "SMTP submission fault" o~code "line" sigl
  if draft<>.nil then drafts~drop(draft)
  return "451 4.3.0 Fault here, try again later"

/* Takes what is in the spool to the mail servers of its receivers; several at a time, each spool entry by one worker. */
::class SmtpOutboundWorker public
::constant TICK 30
::method init
  expose store relays delivery inbound senders notices helo domain told taken busy ending later
  use strict arg store,relays,delivery,inbound,senders,notices,helo,domain
  told=.set~new; taken=.set~new; busy=0; ending=.false; later=.table~new
  if stream(notices,"c","query exists")\=="" then do line over .stream~new(notices)~~open("read shared")~makeArray; told~put(line); end
::method begin
  expose relays
  do relay over relays; self~start("work",relay); end
::method work unguarded
  expose relays store delivery
  use strict arg relay
  first=(relay==relays[1]); last=0
  do until self~isEnding
    if first then if delivery~woken | time("T")-last>=self~TICK then do
      delivery~woken=.false; last=time("T")
      self~try("look")
    end
    id=self~take
    if id==.nil then do; call SysSleep .5; iterate; end
    self~try("handOver",relay,id)
    self~try("notice",id)
    self~giveBack(id)
  end
::method handOver private unguarded
  use strict arg relay,id
  r=relay~dispatcher~dispatch(id)
  if r~code\=="NOT_DUE" then say "SMTP outbound" r~code
/* one step; a fault in it does not end the worker */
::method try private unguarded
  use arg step,...
  signal on any name fault
  self~sendWith(step,arg(2,"A"))
  return
fault:
  o=condition("O"); say "SMTP outbound fault in" step o~condition o~code o~message
  call SysSleep 5
/* what is there to do: new mails first, so that a dead server's retries do not hold up a sign-in mail */
::method look private
  expose store list later taken
  fresh=.array~new; again=.array~new
  do id over store~openSpoolIds
    if taken~hasIndex(id) then iterate
    r=store~loadSpool(id); if \r~ok then iterate
    select
      when wordpos(r~value~state,"HELD UNCERTAIN")>0 then if \self~hasOpen(r~value) then iterate; else again~append(id)
      when r~value~state=="PENDING" then fresh~append(id)
      otherwise again~append(id)
    end
  end
  list=fresh~~appendAll(again)
::method hasOpen private
  expose store
  use strict arg spool
  states=store~recipientStates(spool~spoolId,spool~recipients)
  do r over spool~recipients
    s=states[r~string]; if s~isA(.Directory) then s=s["state"]
    if wordpos(s,"PENDING DEFERRED DISPATCHING")>0 then return .true
  end
  return .false
::method take private
  expose list taken busy ending
  if \var("list") | ending then return .nil
  do while list~items>0
    id=list~delete(1)
    if taken~hasIndex(id) then iterate
    taken~put(id); busy+=1
    return id
  end
  return .nil
::method giveBack private
  expose taken busy
  use strict arg id
  taken~remove(id); busy-=1
::method isEnding
  expose ending
  return ending
/* no new hand-over begins, and those that are going on may end (two minutes at most) */
::method finish unguarded
  expose ending busy
  ending=.true
  do 240 while busy>0; call SysSleep .5; end
/* Tells the sender what did not arrive, once for each receiver. */
::method notice private unguarded
  expose store inbound senders notices helo domain
  use strict arg spoolId
  r=store~loadSpool(spoolId); if \r~ok then return
  spool=r~value; states=store~recipientStates(spoolId,spool~recipients); lines=.array~new; keys=.array~new
  do who over spool~recipients
    s=states[who~string]; if \s~isA(.Directory) then iterate
    if wordpos(s["state"],"FAILED UNCERTAIN HELD")=0 then iterate
    key=spoolId who s["state"]; if self~isTold(key) then iterate
    keys~append(key); lines~append("  "who); why=self~plain(s["code"] s["detail"])
    select
      when s["state"]=="FAILED" then lines~append("    not delivered:" why)
      when s["state"]=="HELD" then lines~append("    not sent, and it will not be sent: no longer allowed ("why")")
      otherwise lines~append("    not known whether it arrived, and it is not sent again ("why")")
    end
  end
  if keys~items=0 then return
  say "SMTP outbound notice for" keys~items "receiver(s)"
  address=senders~addressOf(spool~principalId)
  if address<>.nil then do
    crlf="0d0a"x; m=store~loadMessage(spool~objectId); subject=""; when=""
    if m~ok then do; subject=self~headerOf(m~value~content,"SUBJECT"); when=self~headerOf(m~value~content,"DATE"); end
    t=.DateTime~new~toUtcTime
    text="From: Mail server <postmaster@"domain">"crlf"To: <"address">"crlf"Subject: Mail not delivered"crlf"Date:" t~dayName~left(3)"," t~day t~monthName~left(3) t~year time24(t) "+0000"crlf
    text||="Message-ID: <notice-"spoolId~right(16)"-"t~ticks"@"helo">"crlf"Auto-Submitted: auto-replied"crlf"MIME-Version: 1.0"crlf"Content-Type: text/plain; charset=us-ascii"crlf||crlf
    text||="Your mail of" when||crlf"  Subject:" subject||crlf"was not delivered to:"crlf||crlf||lines~makeString("L",crlf)crlf||crlf"This notice is from the mail server of" domain". It is not signed."crlf
    env=.SmtpEnvelope~new(""); env~addRecipient(address)
    d=inbound~acceptInbound(.SmtpSession~new("notice","","",.false,.false),.SmtpMessage~new(env,text),.false)
    if \d~ok then do; say "SMTP outbound notice not stored" d~code; return; end
  end
  self~nowTold(keys)
  return
time24: procedure
  use strict arg t
  return t~hours~right(2,0)":"t~minutes~right(2,0)":"t~seconds~right(2,0)
::method isTold private
  expose told
  use strict arg key
  return told~hasIndex(key)
::method nowTold private
  expose told notices
  use strict arg keys
  do key over keys; told~put(key); ignore=lineout(notices,key); end
  ignore=lineout(notices)
/* text of others in our notice: printable ASCII on one line */
::method plain private unguarded
  use strict arg text
  return text~left(min(text~length,300))~translate(" "~copies(32)xrange(" ","~")||"?"~copies(129),xrange("00"x,"ff"x))~space(1)
::method headerOf private unguarded
  use strict arg text,name
  end=text~pos("0d0a0d0a"x); if end=0 then return ""
  do line over text~left(end-1)~makeArray("0d0a"x)
    parse var line field ":" value
    if field~upper==name then return self~plain(value)
  end
  return ""

::requires "SmtpSubmissionDoor.cls"
::requires "SmtpApplicationAuthorization.cls"
::requires "SmtpAccessPermissionsBinding.cls"
::requires "SmtpInternetRelay.cls"
::requires "SmtpResolver.cls"
::requires "SmtpWireServer.cls"
::requires "SecureSocketOpenSslServer.cls"
::requires "SmtpDurableDelivery.cls"
::requires "RasenFalconAuth.cls"
::requires "crypto.cls"
::requires "foreign.cls"
