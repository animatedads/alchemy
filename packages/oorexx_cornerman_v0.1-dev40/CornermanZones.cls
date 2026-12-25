/* CornermanZones.cls -- the zone authority for Cornerman's nodes: a zone
 * file Tom signs, the shared StorageZoneBook built from it, and the trusted
 * zone adapter that the zonal authorization gate asks about each call
 *
 *  Architecture: Tom Dyer (7 Dec 2026 19:57: zonal role authorization;
 *                19:58: a Tom-signed zone file is the zone authority for
 *                Cornerman's nodes; companies declare where their clients
 *                are)
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          StorageZoning.cls (StorageZoneBook, StorageZonePolicy,
 *                StorageZoneEndpoint, StorageZoneCountries) as pinned by
 *                Memory Fabric candidate8 and consumed by Alchemy Secured
 *                Dispatch v0.1-dev6; ChatGPT
 *  Expectations: tests/zones/expected.txt ZN02-ZN08 (REQ-00008427);
 *                dev9: tests/doors/expected.txt DZ02-DZ13 (REQ-00008609)
 *
 *  The zone file, <secrets>/zone.book, one per node:
 *
 *    CORNERMAN-ZONE-BOOK 1
 *    ZONE UKEU EUUK                    a zone and its countries (EU, EUUK,
 *    ZONE US GLOBAL                    GLOBAL or two-letter codes)
 *    ROLE CORNERMAN.COMPANY.ADMIN EUUK the admin role's countries
 *    DOMAIN CORNERMAN.MCP GLOBAL       dev9: each front door's country ceiling
 *    DOMAIN CORNERMAN.WEB GLOBAL
 *    ROLE CORNERMAN.USER GLOBAL        dev9: the door roles' countries
 *    ROLE CORNERMAN.USER.READONLY GLOBAL
 *    MODEL openai NODE:model-openai PROVIDER:openai WORKSPACE:openai-api ROUTE:https-openai
 *                                      dev9: where a second-opinion provider
 *                                      runs; its four endpoints are listed too
 *    THIS NODE:london1 PROVIDER:clouvider-lon WORKSPACE:london1-state ROUTE:https-london1 UKEU
 *    ENDPOINT NODE:london1 GB 1798761600 clouvider contract 2026-114
 *    ENDPOINT PROVIDER:clouvider-lon GB 1798761600 ...
 *    ENDPOINT WORKSPACE:london1-state GB 1798761600 ...
 *    ENDPOINT ROUTE:https-london1 GB 1798761600 ...
 *    ENDPOINT RECIPIENT:UNDECLARED ANY 1798761600 no attested location
 *    ENDPOINT RECIPIENT:CLIENT:claude.ai US 1798761600 ...  an OAuth client
 *                                      host (the host of its client_id URL)
 *    MAC <128 hex: HMAC-SHA-512 under zone.key of every line above, LF-joined>
 *
 *  An endpoint's last number is its expiry in UTC Unix seconds; the words
 *  after it are its evidence. ANY is every country (an endpoint footprint
 *  cannot be GLOBAL): such a recipient may receive only GLOBAL data. The file is Tom's: Cornerman verifies it and
 *  never writes it. Company RECIPIENT endpoints and company data policies
 *  are added from the company policy files (also Tom's), with the expiry of
 *  this node's own endpoint. "The estate security authority alone may
 *  populate the book": here that authority is Tom, through these two
 *  provisioned files.
 */

::requires "crypto.cls"
::requires "StorageZoning.cls"

::class CmZoneFile public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
::attribute ok get
::attribute problem get
::attribute book get
::attribute zones get          /* table: zone name -> countries or GLOBAL */
::attribute roles get          /* table: role id -> countries or GLOBAL */
::attribute this get           /* directory: NODE PROVIDER WORKSPACE ROUTE ZONE */
::attribute domains get        /* dev9: table: scope id -> countries or GLOBAL */
::attribute models get         /* dev9: table: provider id -> NODE PROVIDER WORKSPACE ROUTE */
::attribute digest get         /* SHA-256 of the verified text */

::method init
  expose ok problem book zones roles this digest domains models
  use strict arg file, keyFile
  numeric digits 20   /* an expiry in Unix seconds has ten digits */
  ok = .false
  problem = ""
  book = .nil
  zones = .table~new
  roles = .table~new
  domains = .table~new
  models = .table~new
  this = .nil
  digest = ""
  signal on syntax name refused
  if \.File~new(keyFile)~exists then return self~fail("no zone.key")
  if \.File~new(file)~exists then return self~fail("no zone.book")
  key = linein(keyFile)~strip
  call stream keyFile, "c", "close"
  if key = "" then return self~fail("zone.key is empty")
  lines = .stream~new(file)~arrayIn
  do while lines~items > 0
    if lines[lines~items]~strip <> "" then leave
    lines~delete(lines~items)
  end
  if lines~items < 2 then return self~fail("zone.book is empty")
  last = lines[lines~items]
  if last~word(1) <> "MAC" then return self~fail("zone.book has no MAC line")
  body = lines~section(1, lines~items - 1)~makeString("L", "0a"x)
  if \.HMACSHA512~verify(key, body, last~word(2)~lower) then return self~fail("zone.book MAC does not verify")
  digest = .SHA256~new(body)~digest~lower
  if lines[1]~space <> "CORNERMAN-ZONE-BOOK 1" then return self~fail("zone.book header")
  b = .StorageZoneBook~new
  do i = 2 to lines~items - 1
    l = lines[i]~strip
    if l = "" | l~left(1) = "#" then iterate
    parse var l kind rest
    select
      when kind = "ZONE" then zones[rest~word(1)~upper] = .CmZoneFile~countries(rest~subword(2))
      when kind = "ROLE" then roles[rest~word(1)~upper] = .CmZoneFile~countries(rest~subword(2))
      when kind = "DOMAIN" then domains[rest~word(1)~upper] = .CmZoneFile~countries(rest~subword(2))
      when kind = "MODEL" then do
        m = .directory~new
        m~NODE = rest~word(2); m~PROVIDER = rest~word(3); m~WORKSPACE = rest~word(4); m~ROUTE = rest~word(5)
        if rest~word(1) = "" | m~NODE~left(5) <> "NODE:" | m~PROVIDER~left(9) <> "PROVIDER:" | m~WORKSPACE~left(10) <> "WORKSPACE:" | m~ROUTE~left(6) <> "ROUTE:" then return self~fail("line" i || ": MODEL needs a provider id, NODE: PROVIDER: WORKSPACE: and ROUTE:")
        models[rest~word(1)~upper] = m
      end
      when kind = "THIS" then do
        this = .directory~new
        this~NODE = rest~word(1); this~PROVIDER = rest~word(2); this~WORKSPACE = rest~word(3)
        this~ROUTE = rest~word(4); this~ZONE = rest~word(5)~upper
        if this~NODE~left(5) <> "NODE:" | this~PROVIDER~left(9) <> "PROVIDER:" | this~WORKSPACE~left(10) <> "WORKSPACE:" | this~ROUTE~left(6) <> "ROUTE:" then return self~fail("line" i || ": THIS needs NODE: PROVIDER: WORKSPACE: ROUTE: and a zone")
      end
      when kind = "ENDPOINT" then do
        parse var rest id countriesAndMore
        /* countries run until the first whole number: the expiry */
        cs = ""
        exp = ""
        ev = ""
        do w over countriesAndMore~space~makeArray(" ")
          if exp = "" & \datatype(w, "W") then cs = cs w
          else if exp = "" then exp = w
          else ev = ev w
        end
        if exp = "" | exp <= 0 then return self~fail("line" i || ": an endpoint needs a UTC expiry")
        if ev~strip = "" then return self~fail("line" i || ": an endpoint needs its evidence")
        x = b~putEndpoint(.StorageZoneEndpoint~new(id, .CmZoneFile~countries(cs~strip, .false), ev~strip, exp))
      end
      otherwise return self~fail("line" i || ": unknown entry" kind)
    end
  end
  if this == .nil then return self~fail("zone.book names no THIS node")
  if \zones~hasIndex(this~ZONE) then return self~fail("this node's zone" this~ZONE "is not defined")
  do id over .array~of(this~NODE, this~PROVIDER, this~WORKSPACE, this~ROUTE)
    if b~endpoint(id) == .nil then return self~fail("this node's endpoint" id "is not in the book")
  end
  do pid over models~allIndexes
    m = models[pid]
    do id over .array~of(m~NODE, m~PROVIDER, m~WORKSPACE, m~ROUTE)
      if b~endpoint(id) == .nil then return self~fail("provider" pid~lower || "'s endpoint" id "is not in the book")
    end
  end
  book = b
  ok = .true
  return
refused:
  return self~fail(condition("O")["ADDITIONAL"]~makeString("L", " "))

::method fail private
  expose problem ok book
  use strict arg why
  ok = .false
  book = .nil
  problem = why
  return .false

::method countries class
  /* EU, EUUK, GLOBAL, ANY or two-letter codes, canonical (unknown codes
     raise). dev9: ANY is every known country, for a footprint that cannot
     be bounded (RECIPIENT:UNDECLARED); unlike GLOBAL it is a footprint.   */
  use strict arg text, globalAllowed = .true
  out = ""
  do w over text~upper~space~makeArray(" ")
    select
      when w = "ANY" then out = out .StorageZoneCountries~known
      when w = "GLOBAL" then do
        if \globalAllowed then raise syntax 88.900 array("GLOBAL is not an endpoint footprint")
        return "GLOBAL"
      end
      when w = "EU" then out = out .StorageZoneCountries~eu
      when w = "EUUK" then out = out .StorageZoneCountries~euUk
      otherwise out = out w
    end
  end
  return .StorageZoneCountries~canonical(out~space)

::method nodeExpiry
  expose book this
  return book~endpoint(this~NODE)~expiresAt

::method nodeZoneCountries
  expose zones this
  return zones[this~ZONE]

::method sign class
  /* for the operator's tool and the tests: the MAC line for a body */
  use strict arg keyHex, bodyLines
  return "MAC" .HMACSHA512~digest(keyHex, bodyLines~makeString("L", "0a"x))

/* ------------------------------------------------------------------ */
::class CmZoneRef public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId, digest

/* ------------------------------------------------------------------ */
::class CmZoneAuthority public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
/* The trusted deployment adapter of secured dispatch dev6: zoneBook and
   contextFor. It reads server state only; nothing in a request is taken as
   a country, route, principal or data claim.                             */
::attribute zoneFile get

::method init
  expose zoneFile companies resolver
  use strict arg zoneFile, resolver
  /* resolver~companyOf(principal) answers the admin's company policy (the
     service decides it from the account's address), or .nil              */
  companies = .table~new

::method zoneBook
  expose zoneFile
  return zoneFile~book

::method refreshCompanies
  /* recipient endpoints and company data policies from the company policy
     files (ZN04, ZN05); called at assembly and after a policy reload      */
  expose zoneFile companies
  use strict arg policies
  book = zoneFile~book
  do id over companies~allIndexes
    x = book~removeEndpoint("RECIPIENT:COMPANY:" || id~upper)
  end
  companies~empty
  exp = zoneFile~nodeExpiry
  do p over policies
    data = self~dataCountries(p)
    if data = "" then iterate
    book~putPolicy(.StorageZonePolicy~new(.CmZoneAuthority~companyObject(p~id), p~digest, data, "policy:" || p~id || ":" || p~version))
    /* dev9: the company's statement, published to its members (DZ10) */
    book~putPolicy(.StorageZonePolicy~new(.CmZoneAuthority~statementObject(p~id), p~digest, "GLOBAL", "statement:" || p~id || ":" || p~version))
    if p~recipients <> "" then book~putEndpoint(.StorageZoneEndpoint~new("RECIPIENT:COMPANY:" || p~id~upper, p~recipients, "policy:" || p~id || ":" || p~version || ":RECIPIENTS", exp))
    companies[p~id] = p
  end

::method dataCountries private
  /* a company's personal-data zone, else this node's zone */
  expose zoneFile
  use strict arg p
  z = p~residencyZone
  if z = "" then z = zoneFile~this~ZONE
  c = zoneFile~zones[z]
  if c == .nil then return ""
  return c

::method companyObject class
  use strict arg id
  return "CORNERMAN:COMPANY:" || id~upper

::method statementObject class
  use strict arg id
  return "CORNERMAN:STATEMENT:" || id~upper

::method contextFor
  /* ZN04-ZN07: the exact verified context of one admin call, or .nil */
  expose zoneFile resolver
  use strict arg credential, principal, domain, door, action, target, methodName, args
  p = resolver~companyOf(principal)
  if p == .nil then return .nil
  if p~recipients = "" then return .nil
  t = zoneFile~this
  now = .DateTime~new
  e = .directory~new
  e["VERIFIED"] = .true
  e["FROM"] = now - .TimeSpan~new(0, 0, 0, 5)
  e["UNTIL"] = now + .TimeSpan~new(0, 0, 0, 5)
  e["PRINCIPAL"] = principal
  e["DOMAIN"] = domain
  e["FRONT_DOOR"] = door
  e["ACTION"] = action
  e["OBJECT_ID"] = target~alchemyObjectId
  e["METHOD"] = methodName
  e["REVISION"] = zoneFile~digest~left(16) || ":" || p~digest~left(16)
  e["WORKGROUP"] = "WORKGROUP:CORNERMAN:" || p~id~upper
  e["PROFILE"] = "PROFILE:CORNERMAN.ADMIN"
  client = "RECIPIENT:COMPANY:" || p~id~upper
  e["INGRESS_ENDPOINT"] = client
  e["INGRESS_FOOTPRINT"] = .array~of(client)
  e["EXECUTION_ENDPOINT"] = t~NODE
  e["EXECUTION_FOOTPRINT"] = .array~of(t~NODE, t~PROVIDER, t~WORKSPACE)
  e["FORWARD_ROUTE"] = .array~of(client, t~ROUTE, t~NODE)
  e["REVERSE_ROUTE"] = .array~of(t~NODE, t~ROUTE, client)
  d = .directory~new
  d["REF"] = .CmZoneRef~new(.CmZoneAuthority~companyObject(p~id), p~digest)
  d["SOURCE_ENDPOINT"] = t~NODE
  d["SOURCE_FOOTPRINT"] = .array~of(t~NODE, t~PROVIDER, t~WORKSPACE)
  d["FORWARD_ROUTE"] = .array~of(t~NODE)
  d["REVERSE_ROUTE"] = .array~of(t~NODE)
  e["DATA"] = .array~of(d)
  return e

/* ------------------------------------------------------------------ */
::class CmDoorZoneAuthority public subclass CmZoneAuthority
::constant module_version "0.1-dev36"
::constant module_lastChanged "2026-12-24"
/* dev9 (DZ01-DZ13): the trusted zone adapter for the two front doors,
   CORNERMAN.MCP and CORNERMAN.WEB, on the same live book as the admin
   scope. It reads server state only: the account behind the principal,
   its company policy, the OAuth client the credential was issued to, the
   quote's provider and the Fronted job's file. A mapped scalar field is
   used only to find a server record (quoteId, jobId), never as a country,
   route, recipient or data claim. host: the service (zoneAccount,
   policyFor, oauthClientHost, zoneQuoteProvider, zoneFrontedRelease,
   doorFields).                                                          */
::method init
  expose host
  use strict arg zoneFile, host
  self~init:super(zoneFile, host)

::method tenantObject class
  use strict arg tenant
  return "CORNERMAN:TENANT:" || tenant~upper

::method frontedObject class
  use strict arg jobId
  return "CORNERMAN:FRONTED:" || jobId~upper

::method mayAsk
  /* dev36 (QA12): may this account's data go from this node to the provider, as Tom's zone book places it?  The same
     record, book and check as for the leg of a second opinion; asked while the plugin runs, as the provider is known then */
  expose host
  use strict arg acc, provider
  signal on any name no
  zf = self~zoneFile
  m = zf~models[provider~upper]
  if m == .nil then return .false
  ref = self~tenantRef(acc, host~policyFor(acc~EMAIL))
  if ref == .nil then return .false
  t = zf~this
  do route over .array~of(.array~of(t~NODE, t~PROVIDER, t~WORKSPACE), .array~of(t~NODE, m~ROUTE, m~NODE), .array~of(m~NODE, m~PROVIDER, m~WORKSPACE), .array~of(m~NODE, m~ROUTE, t~NODE))
    if zf~book~check(ref, route)~allowed \== .true then return .false
  end
  return .true
no:
  return .false

::method tenantRef
  /* the account's tenant record, put in the book when it is new or its
     policy has changed; .nil when the policy names a zone the zone file
     does not define (no evidence, no admission)                        */
  expose host
  use strict arg acc, p
  zf = self~zoneFile
  countries = "GLOBAL"
  basis = "no-policy"
  pd = "none"
  if p \== .nil then do
    basis = p~id || ":" || p~version
    pd = p~digest
    z = p~residencyZone
    if z <> "" then do
      countries = zf~zones[z~upper]
      if countries == .nil then return .nil
    end
  end
  oid = .CmDoorZoneAuthority~tenantObject(acc~TENANT)
  digest = .SHA256~new("tenant|" || acc~TENANT || "|" || pd || "|" || countries)~digest~lower
  book = zf~book
  have = book~classification(oid)
  if have == .nil then book~putPolicy(.StorageZonePolicy~new(oid, digest, countries, "tenant:" || acc~TENANT || ":" || basis))
  else if have~digest \== digest then book~putPolicy(.StorageZonePolicy~new(oid, digest, countries, "tenant:" || acc~TENANT || ":" || basis))
  return .CmZoneRef~new(oid, digest)

::method frontedRef
  /* the job's fronted file, released by Sovereign Fronted (dev4): GLOBAL */
  expose host
  use strict arg acc, jobId
  if jobId = "" then return .nil
  digest = host~zoneFrontedRelease(acc, jobId)
  if digest = "" then return .nil
  oid = .CmDoorZoneAuthority~frontedObject(jobId)
  book = self~zoneFile~book
  have = book~classification(oid)
  if have == .nil then book~putPolicy(.StorageZonePolicy~new(oid, digest, "GLOBAL", "fronted:" || jobId))
  else if have~digest \== digest then book~putPolicy(.StorageZonePolicy~new(oid, digest, "GLOBAL", "fronted:" || jobId))
  return .CmZoneRef~new(oid, digest)

::method fieldValue private
  /* a mapped scalar by field name, to find a server record */
  expose host
  use strict arg domain, action, args, name
  fields = host~doorFields(domain, action)
  if fields == .nil then return ""
  do i = 1 to fields~items
    if fields[i] == name then do
      if i > args~items then return ""
      return args[i]~string
    end
  end
  return ""

::method recipient
  expose host
  use strict arg credential, domain, p
  book = self~zoneFile~book
  if domain = "CORNERMAN.MCP" then do
    h = host~oauthClientHost(credential)
    if h <> "" then do
      id = "RECIPIENT:CLIENT:" || h
      if book~endpoint(id) \== .nil then return id
    end
    return "RECIPIENT:UNDECLARED"
  end
  if p \== .nil then if p~recipients <> "" then return "RECIPIENT:COMPANY:" || p~id~upper
  return "RECIPIENT:UNDECLARED"

::method record private
  use strict arg ref, source, footprint, forward, reverse
  d = .directory~new
  d["REF"] = ref
  d["SOURCE_ENDPOINT"] = source
  d["SOURCE_FOOTPRINT"] = footprint
  d["FORWARD_ROUTE"] = forward
  d["REVERSE_ROUTE"] = reverse
  return d

::method contextFor
  /* DZ03-DZ12: the exact verified context of one door call, or .nil */
  expose host
  use strict arg credential, principal, domain, door, action, target, methodName, args
  acc = host~zoneAccount(principal)
  if acc == .nil then return .nil
  p = host~policyFor(acc~EMAIL)
  zf = self~zoneFile
  t = zf~this
  a = action~upper
  here = .array~of(t~NODE, t~PROVIDER, t~WORKSPACE)
  local = .array~of(t~NODE)
  data = .array~new
  revision = "none"
  select
    when a = "SLEEPERHOLD.POLICY.STATEMENT" | a = "POLICY.ACKNOWLEDGE" then do
      /* data-free; the company's statement when there is one */
      if p \== .nil then do
        ref = .CmZoneRef~new(.CmZoneAuthority~statementObject(p~id), p~digest)
        data~append(self~record(ref, t~NODE, here, local, local))
        revision = p~digest
      end
    end
    when a~left(20) = "SLEEPERHOLD.FRONTED." then do
      /* data-free; the fronted file when the job has one (Tom, 23:4x) */
      ref = self~frontedRef(acc, self~fieldValue(domain, action, args, "jobId"))
      if ref \== .nil then do
        data~append(self~record(ref, t~NODE, here, local, local))
        revision = ref~digest
      end
    end
    otherwise do
      ref = self~tenantRef(acc, p)
      if ref == .nil then return .nil
      data~append(self~record(ref, t~NODE, here, local, local))
      revision = ref~digest
      if a = "SLEEPERHOLD.SERVICE.RUN" then do
        /* dev10 (SV11): the leg to the quoted deployment, as Tom's service
           book places it in the zone book                                */
        dep = host~zoneServiceDeployment(acc, self~fieldValue(domain, action, args, "jobId"))
        if dep \== .nil then data~append(self~record(ref, dep["node"], .array~of(dep["node"], dep["endpoint"], dep["workspace"]), .array~of(dep["node"], dep["route"], t~NODE), .array~of(t~NODE, dep["route"], dep["node"])))
      end
      if a = "SLEEPERHOLD.OPINION.SEND" then do
        /* the leg to the quote's provider, as the zone file places it (DZ09) */
        provider = host~zoneQuoteProvider(acc, self~fieldValue(domain, action, args, "quoteId"))
        if provider <> "" then do
          m = zf~models[provider~upper]
          if m == .nil then return .nil
          data~append(self~record(ref, m~NODE, .array~of(m~NODE, m~PROVIDER, m~WORKSPACE), .array~of(m~NODE, m~ROUTE, t~NODE), .array~of(t~NODE, m~ROUTE, m~NODE)))
        end
      end
    end
  end
  client = self~recipient(credential, domain, p)
  now = .DateTime~new
  e = .directory~new
  e["VERIFIED"] = .true
  e["FROM"] = now - .TimeSpan~new(0, 0, 0, 5)
  e["UNTIL"] = now + .TimeSpan~new(0, 0, 0, 5)
  e["PRINCIPAL"] = principal
  e["DOMAIN"] = domain
  e["FRONT_DOOR"] = door
  e["ACTION"] = action
  e["OBJECT_ID"] = target~alchemyObjectId
  e["METHOD"] = methodName
  e["REVISION"] = zf~digest~left(16) || ":" || revision~left(16)
  e["WORKGROUP"] = "WORKGROUP:CORNERMAN:TENANT:" || acc~TENANT~upper
  e["PROFILE"] = "PROFILE:" || domain
  e["INGRESS_ENDPOINT"] = client
  e["INGRESS_FOOTPRINT"] = .array~of(client)
  e["EXECUTION_ENDPOINT"] = t~NODE
  e["EXECUTION_FOOTPRINT"] = here
  e["FORWARD_ROUTE"] = .array~of(client, t~ROUTE, t~NODE)
  e["REVERSE_ROUTE"] = .array~of(t~NODE, t~ROUTE, client)
  e["DATA"] = data
  return e
