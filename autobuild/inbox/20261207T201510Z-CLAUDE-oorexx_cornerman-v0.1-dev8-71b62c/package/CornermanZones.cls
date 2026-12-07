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
 *  Expectations: tests/zones/expected.txt ZN02-ZN08 (REQ-00008427)
 *
 *  The zone file, <secrets>/zone.book, one per node:
 *
 *    CORNERMAN-ZONE-BOOK 1
 *    ZONE UKEU EUUK                    a zone and its countries (EU, EUUK,
 *    ZONE US GLOBAL                    GLOBAL or two-letter codes)
 *    ROLE CORNERMAN.COMPANY.ADMIN EUUK the admin role's countries
 *    THIS NODE:london1 PROVIDER:clouvider-lon WORKSPACE:london1-state ROUTE:https-london1 UKEU
 *    ENDPOINT NODE:london1 GB 1798761600 clouvider contract 2026-114
 *    ENDPOINT PROVIDER:clouvider-lon GB 1798761600 ...
 *    ENDPOINT WORKSPACE:london1-state GB 1798761600 ...
 *    ENDPOINT ROUTE:https-london1 GB 1798761600 ...
 *    MAC <128 hex: HMAC-SHA-512 under zone.key of every line above, LF-joined>
 *
 *  An endpoint's last number is its expiry in UTC Unix seconds; the words
 *  after it are its evidence. The file is Tom's: Cornerman verifies it and
 *  never writes it. Company RECIPIENT endpoints and company data policies
 *  are added from the company policy files (also Tom's), with the expiry of
 *  this node's own endpoint. "The estate security authority alone may
 *  populate the book": here that authority is Tom, through these two
 *  provisioned files.
 */

::requires "crypto.cls"
::requires "StorageZoning.cls"

::class CmZoneFile public
::attribute ok get
::attribute problem get
::attribute book get
::attribute zones get          /* table: zone name -> countries or GLOBAL */
::attribute roles get          /* table: role id -> countries or GLOBAL */
::attribute this get           /* directory: NODE PROVIDER WORKSPACE ROUTE ZONE */
::attribute digest get         /* SHA-256 of the verified text */

::method init
  expose ok problem book zones roles this digest
  use strict arg file, keyFile
  numeric digits 20   /* an expiry in Unix seconds has ten digits */
  ok = .false
  problem = ""
  book = .nil
  zones = .table~new
  roles = .table~new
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
  /* EU, EUUK, GLOBAL or two-letter codes, canonical (unknown codes raise) */
  use strict arg text, globalAllowed = .true
  out = ""
  do w over text~upper~space~makeArray(" ")
    select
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
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId, digest

/* ------------------------------------------------------------------ */
::class CmZoneAuthority public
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
