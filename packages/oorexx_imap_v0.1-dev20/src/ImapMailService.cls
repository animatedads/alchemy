/* The IMAP service of the mail server: who may log in, what they may do, and which mail they see.
 * It puts together the parts that dev19 had only in a test: RF authentication, access roles, secured dispatch, zones, the
 * SMTP mail store and the TLS listener.  Nothing here is a fixture; the facts come from the operator's configuration.
 *   Users        a file of the operator (ImapUsers).  No password is in it, only a salted hash.
 *   Mailboxes    INBOX (signed) and INBOX-UNSIGNED (untrusted) of the user's own address.  The gateway filled them; no
 *                command of a client puts a mail into either.
 *   Zones        the node and its country as the operator states them.  The country of the READER is not known and is not
 *                claimed: the TLS connection ends on this node.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev20. */
::options digits 30

/* One user a line:   ADDRESS ACCESS pbkdf2-sha512$ITERATIONS$SALT$HASH     ACCESS is rw or ro; # starts a comment. */
::class ImapUsers public
::attribute list get
::method init
  expose list byName kdf
  use strict arg path,bridge
  list=.array~new; byName=.table~new; ids=.set~new; kdf=.ImapPasswordHash~new(bridge)
  if stream(path,"c","query exists")=="" then raise syntax 88.900 array("no users file" path)
  n=0
  do line over .stream~new(path)~~open("read shared")~makeArray
    n+=1; line=line~strip("T","0d"x)~strip
    if line=="" | line~left(1)=="#" then iterate
    parse var line address access hash rest
    address=.SmtpMailAddress~mailbox(address)
    if address==.nil | wordpos(access,"rw ro")=0 | rest\=="" | \.ImapPasswordHash~wellFormed(hash) then raise syntax 88.900 array("users file: line" n "is not ADDRESS rw|ro HASH")
    u=.directory~new; u["ADDRESS"]=address~lower; u["WRITE"]=(access=="rw"); u["HASH"]=hash; u["NUMBER"]=list~items+1
    u["ID"]=address~upper~translate(".","@")
    if ids~hasIndex(u["ID"]) then raise syntax 88.900 array("users file: line" n "names a user twice")
    ids~put(u["ID"]); byName[u["ADDRESS"]]=u; list~append(u)
  end
  if list~items=0 then raise syntax 88.900 array("users file: no user")
/* what RFAuthentication asks: a result with OK and PRINCIPALID */
::method bind
  expose byName kdf list
  use strict arg name,credential
  u=byName[name~strip~lower]; known=(u<>.nil)
  if \known then u=list[1]                      /* the same work for a name that does not exist */
  right=kdf~matches(credential,u["HASH"]) & known
  who="-"; if known then who=u["NUMBER"]
  if right then do; say "IMAP login ok user="who; return .ImapBindResult~new(.true,u["ID"]); end
  say "IMAP login refused user="who
  return .ImapBindResult~new(.false,"")

::class ImapBindResult
::attribute ok get
::attribute principalId get
::method init
  expose ok principalId
  use strict arg ok,principalId

/* PBKDF2-HMAC-SHA512 by OpenSSL.  The passwords are made by bin/imap_user.rex (125 random bits), not chosen by people, so
 * the number of iterations need not slow down a login. */
::class ImapPasswordHash public
::constant ITERATIONS 10000
::method init
  expose library
  use strict arg bridge
  library=.foreign~load(bridge)
::method derive private
  expose library
  use strict arg password,salt,iterations
  out=.foreign~buffer(64)
  if library~pbkdf2(password,password~length,salt,salt~length,iterations,library~sha512,64,out)<>1 then raise syntax 88.900 array("PBKDF2 failed")
  hash=out~hex~lower; out~close
  return hash
::method make
  use strict arg password
  s=.stream~new("/dev/urandom"); s~open("read binary"); salt=s~charIn(,16); s~close
  if salt~length<>16 then raise syntax 88.900 array("no random bytes")
  return "pbkdf2-sha512$"||self~ITERATIONS||"$"||salt~c2x~lower||"$"||self~derive(password,salt,self~ITERATIONS)
::method matches
  use strict arg password,hash
  if password=="" | password~length>1024 then return .false
  parse var hash . "$" iterations "$" salt "$" wanted
  return .SHA256~new(self~derive(password,salt~x2c,iterations))~digest==.SHA256~new(wanted)~digest
::method wellFormed class
  use strict arg hash
  parse var hash scheme "$" iterations "$" salt "$" wanted
  if scheme\=="pbkdf2-sha512" | \iterations~datatype("W") then return .false
  if iterations<1000 | iterations>5000000 | salt~length<>32 | wanted~length<>128 then return .false
  return (salt||wanted)~verify("0123456789abcdef")=0

::class ImapOwnMailboxes subclass ImapMailboxAuthority
::method init
  expose owner
  use strict arg owner
::method authorize
  expose owner
  use strict arg identity,action,mailbox="",context=.nil
  name=mailbox~strip~upper
  if identity~principalId\==owner | (name\=="" & name\=="INBOX" & name\=="INBOX-UNSIGNED") then return .ImapServerResult~failure("DENIED")
  return .ImapServerResult~success(.true)

::class ImapSurfaces
::method init
  expose byOwner
  use strict arg users,sealer,capabilities
  byOwner=.table~new
  do u over users~list
    surface=.ImapMailboxAccessSurface~new(sealer,capabilities,u["ID"],.ImapOwnMailboxes~new(u["ID"]))
    byOwner[u["ID"]]=.SecuredSurfaceRegistry~new~admit("MAILBOX",surface,"TENANT:"u["ID"],.ImapRFAction~allActions)~seal
  end
::method forPrincipal
  expose byOwner
  use strict arg principal,domain
  if domain\==.ImapRFAction~DOMAIN then return .nil
  return byOwner[principal]

/* The security effect of a method call by its owner.  The service adds no rule of its own here; roles, mailbox ownership and
 * zones decide before this. */
::class ImapSecurityEffects
::method forPrincipal
  use strict arg principal,domain
  return .ImapSecurityEffect~new(principal)
::class ImapSecurityEffect
::method init
  expose principal snapshot framework
  use strict arg principal
  snapshot=.SecuritySnapshot~new("IMAP-SERVICE",principal,.DateTime~new)~seal
  framework=.SecurityPolicyFramework~new("SECURITY","1",.DateTime~new-.TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
::method assessmentFor
  expose principal snapshot framework
  use strict arg subject,object,methodName,args,info
  if subject\==principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action=.SecurityActionSurface~new("INVOKE",subject,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",object~alchemyObjectId); action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)

::class ImapMailboxData
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg user,validity
  objectId="MAILBOX:"user["ID"]
  /* names the mailbox and its generation; the mail in it changes and is not hashed here */
  digest=.SHA256~new("imap.mailbox/1" user["ID"] user["ADDRESS"] validity)~digest

/* Where the work is done and where the mail is kept: this node.  Stated by the operator when the service was set up. */
::class ImapNodeZones
::method init
  expose book node footprint data revision
  use strict arg users,name,country,provider,countries,validity
  node="NODE:"name; footprint=.array~of(node,"PROVIDER:"provider,"WORKSPACE:"name); revision="imap-service-1"
  book=.StorageZoneBook~new; data=.table~new; until=(.DateTime~new+.TimeSpan~new(3650,0,0,0))~ticks
  do place over footprint; book~putEndpoint(.StorageZoneEndpoint~new(place,country,"operator configuration of this node",until)); end
  do u over users~list
    d=.ImapMailboxData~new(u,validity); data[u["ID"]]=d
    book~putPolicy(.StorageZonePolicy~new(d~objectId,d~digest,countries,"operator configuration of this service"))
  end
::method zoneBook
  expose book
  return book
::method contextFor
  expose node footprint data revision
  use strict arg credential,principal,domain,door,action,target,methodName,args
  if domain\==.ImapRFAction~DOMAIN | door\==.ImapRFAction~FRONT_DOOR | \data~hasIndex(principal) then return .nil
  e=.directory~new; now=.DateTime~new
  e["VERIFIED"]=.true; e["FROM"]=now-.TimeSpan~new(0,0,0,5); e["UNTIL"]=now+.TimeSpan~new(0,0,1,0)
  e["PRINCIPAL"]=principal; e["DOMAIN"]=domain; e["FRONT_DOOR"]=door; e["ACTION"]=action
  e["OBJECT_ID"]=target~alchemyObjectId; e["METHOD"]=methodName
  e["REVISION"]=revision; e["WORKGROUP"]="MAIL"; e["PROFILE"]="IMAP"
  e["INGRESS_ENDPOINT"]=node; e["EXECUTION_ENDPOINT"]=node
  e["FORWARD_ROUTE"]=.array~of(node); e["REVERSE_ROUTE"]=.array~of(node)
  e["EXECUTION_FOOTPRINT"]=footprint~copy; e["INGRESS_FOOTPRINT"]=footprint~copy
  e["DATA"]=.array~new
  if action=="IMAP_ENTER" then return e
  d=.directory~new; d["REF"]=data[principal]; d["SOURCE_ENDPOINT"]=node; d["SOURCE_FOOTPRINT"]=footprint~copy
  d["FORWARD_ROUTE"]=.array~of(node); d["REVERSE_ROUTE"]=.array~of(node)
  e["DATA"]~append(d)
  return e

::class ImapMailService public
::method init
  expose c users store listener host context
  use strict arg c                                     /* the configuration, a Directory */
  users=.ImapUsers~new(c["USERS"],c["OWNBRIDGES"]"/openssl_kdf.bridge.json")
  ids=.IdentityDirectory~new("RASENFALCON-MAIL")
  self~must(ids~createGroup("readers","cn=readers,ou=mail"),"group"); self~must(ids~createGroup("writers","cn=writers,ou=mail"),"group")
  do u over users~list
    self~must(ids~createPrincipal(u["ID"],"uid="u["ID"]",ou=mail","PERSON"),"user")
    self~must(ids~addGroupMember("readers",u["ID"]),"reader")
    if u["WRITE"] then self~must(ids~addGroupMember("writers",u["ID"]),"writer")
  end
  domain=.ImapRFAction~DOMAIN
  roles=.RFDirectoryRoles~new(ids,domain)~bindRole("MAIL_READ","readers")~bindRole("MAIL_MUTATE","writers")
  auth=.ImapRFIdentityAuthority~new(.RFAuthentication~new(users,roles,domain,86400))
  /* keys of this process, for seals that no other process reads; never written anywhere */
  ring=.CryptoMacKeyRing~new; ring~addKey("attribution",self~random)
  proofRing=.CryptoMacKeyRing~new; proofRing~addKey("access",self~random)
  signer=.AccessPermissionsSigner~new(proofRing,"access")
  since=.DateTime~new-.TimeSpan~new(0,0,0,2)
  zones=.ImapNodeZones~new(users,c["NODE"],c["COUNTRY"],c["PROVIDER"],c["COUNTRIES"],c["UIDVALIDITY"])
  config=.ImapRFConfiguration~new("IMAP-SERVICE","1","SERVICE","SERVICE",since,.nil,.ImapRFDirectoryBindingStore~new(.RoleBindingStore~new,roles),zones,c["COUNTRIES"])
  do role over .array~of("MAIL_READ","MAIL_MUTATE")
    config~defineRole(role,"1",role,c["COUNTRIES"])
    if role=="MAIL_READ" then actions=.ImapRFAction~readActions; else actions=.ImapRFAction~mutationActions
    do action over actions; config~grant(role,action,100,"ALLOW","IMAPMAILBOXACCESSSURFACE",action,"TENANT:{TENANT}"); end
  end
  do u over users~list; config~entryRule(domain,u["ID"]"-IMAP",100,"ALLOW",u["ID"]); end
  config~seal
  do u over users~list
    self~must(config~bindRole("R"u["NUMBER"],u["ID"],"MAIL_READ","TENANT:"u["ID"],since,.nil,"SERVICE",c["COUNTRIES"]),"read right")
    if u["WRITE"] then self~must(config~bindRole("W"u["NUMBER"],u["ID"],"MAIL_MUTATE","TENANT:"u["ID"],since,.nil,"SERVICE",c["COUNTRIES"]),"write right")
  end
  surfaces=.ImapSurfaces~new(users,.AlchemyMacSealer~new(ring),.AlchemyCapabilityAuthority~new(ring))
  service=.ImapRFService~new(config,auth,surfaces,.ImapSecurityEffects~new,ring,.AccessControlAuthority~new(signer,.AuthenticationVerifier~new(ring)),.PermissionAuthority~new(signer),.array~of(.ImapRFConnection~package))
  store=.StorageFabricSmtpStore~new(c["STORE"],.StorageCatalogue~new,"rasenfalcon-smtp","smtp-mail",c["CATALOGUE"])
  mailboxes=self~mailboxes
  tls=.SecureSocketServerConfig~new; tls~certificateFile=c["CERT"]; tls~privateKeyFile=c["KEY"]; tls~bridgeDirectory=c["TLSBRIDGES"]; tls~writeTimeout=60
  context=.SecureSocketServerContext~new(tls)
  places=.RegisteredSocketAddressProvider~new; places~register("imaps",.SocketAddresses~tcp(c["HOST"],c["PORT"]))
  sockets=.SocketProvider~new(places)~registerBinding("TCP",.RxSockTcpBinding~new)
  host=.ImapRFImapsListener~new(sockets,"imaps",context,auth,service,mailboxes)
::method must private
  use strict arg result,what
  if result~isA(.String) then ok=result; else ok=result~ok
  if ok\==.true then raise syntax 88.900 array("could not set up the" what)
::method random private
  s=.stream~new("/dev/urandom"); s~open("read binary"); b=s~charIn(,16); s~close
  if b~length<>16 then raise syntax 88.900 array("no random bytes")
  return b~c2x~lower
/* The state of each mailbox (flags, removed mails, message numbers) is made once, when its user is first served.  If it is
 * missing later it is lost, and making it again would give old mails new meanings: the service stops and says so. */
::method mailboxes private
  expose c users store
  state=c["STATE"]; call SysMkDir state
  if \.File~new(state)~isDirectory then raise syntax 88.900 array("no state folder" state)
  owners=.table~new; do u over users~list; owners[u["ID"]]=u["ADDRESS"]; end
  factory=.ImapSmtpWritableFactory~new(store,owners,c["UIDVALIDITY"],state,c["OWNBRIDGES"]"/posix_imap_metadata.bridge.json")
  made=.set~new; record=state"/made.tsv"
  if stream(record,"c","query exists")\=="" then do line over .stream~new(record)~~open("read shared")~makeArray; made~put(line); end
  do u over users~list; do name over .array~of("INBOX","INBOX-UNSIGNED")
    entry=u["ADDRESS"]||"09"x||name||"09"x||c["UIDVALIDITY"]
    if made~hasIndex(entry) then do
      r=factory~forPrincipal(u["ID"],.ImapRFAction~DOMAIN)~status(name)
      if \r~ok then raise syntax 88.900 array("the state of" name "of user" u["NUMBER"] "is lost or damaged ("r~code"): restore it, or set a new RF_IMAP_UIDVALIDITY")
      iterate
    end
    r=factory~provisionMailbox(u["ID"],name)
    if \r~ok then raise syntax 88.900 array("could not make the state of" name "of user" u["NUMBER"] "("r~code")")
    if lineout(record,entry)<>0 | lineout(record)<>0 then raise syntax 88.900 array("could not record" record)
  end; end
  return factory
::method serve
  expose c host context users
  use strict arg
  listener=host~listener
  if listener==.nil then raise syntax 88.900 array("cannot listen on" c["HOST"]":"c["PORT"])
  say "Rasen Falcon IMAP starting host="c["HOST"] "port="c["PORT"] "users="users~list~items "node="c["NODE"] "country="c["COUNTRY"]
  if c["READY"]\=="" then do; call lineout c["READY"],"READY"; call stream c["READY"],"c","close"; end
  self~start("watch",listener)
  host~serveAll(listener)
/* A changed users file: stop.  The MI starts the program again with the new users, and nobody who was removed stays on. */
::method watch unguarded
  expose c host
  use strict arg listener
  f=.File~new(c["USERS"]); was=f~lastModified~string f~length
  do forever
    call SysSleep c["WATCH"]
    f=.File~new(c["USERS"])
    if \f~exists then iterate
    if f~lastModified~string f~length\==was then leave
  end
  say "IMAP users file changed: starting again"
  call SysSleep .2
  /* EXIT here would end this activity only, and the sessions would go on.  The mailbox state is written to a new file and
     renamed, so a stop at any moment does no harm. */
  .foreign~load(c["OWNBRIDGES"]"/posix_imap_metadata.bridge.json")~quit(75)

::requires "ImapRFImapsListener.cls"
::requires "ImapSmtpWritableProvider.cls"
::requires "RxSockSocketBinding.cls"
::requires "IdentityDirectory.cls"
