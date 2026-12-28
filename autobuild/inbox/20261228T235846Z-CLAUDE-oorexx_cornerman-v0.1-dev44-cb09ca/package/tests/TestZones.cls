/* TestZones.cls -- dev9 test fixture: the zone file a test node's operator
 * would sign, made in scratch with a scratch zone.key.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-07.
 * Expectations: tests/doors/expected.txt (REQ-00008609), the fixture change
 * stated in its readings: every test node gets a zone file; the batteries'
 * OAuth client hosts are placed in GB.
 * Tests only: on the estate, zone.key and each node's zone.book are Tom's.
 *
 * .CmTestZones~write(secretsDir, nodeName, zoneName [, extraLines [, expiry
 *   [, keyHex]]]) writes <secrets>/zone.key (unless keyHex is given and the
 *   key is already there) and <secrets>/zone.book, and answers the key.
 * .CmTestZones~lines(nodeName, zoneName, expiry) answers the standard body. */

::requires "CornermanZones.cls"
::requires "SleeperHoldVault.cls"

::class CmTestZones public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-24"

::method lines class
  use strict arg node, zoneName, expiry
  c = "US"
  if zoneName~upper = "UKEU" then c = "GB"
  body = .array~new
  body~append("CORNERMAN-ZONE-BOOK 1")
  body~append("ZONE UKEU EUUK")
  body~append("ZONE US GLOBAL")
  body~append("ROLE CORNERMAN.COMPANY.ADMIN EUUK")
  body~append("ROLE CORNERMAN.USER GLOBAL")
  body~append("ROLE CORNERMAN.USER.READONLY GLOBAL")
  body~append("DOMAIN CORNERMAN.MCP GLOBAL")
  body~append("DOMAIN CORNERMAN.WEB GLOBAL")
  body~append("THIS NODE:" || node "PROVIDER:" || node || "-host WORKSPACE:" || node || "-state ROUTE:https-" || node zoneName~upper)
  body~append("ENDPOINT NODE:" || node c expiry "test hosting contract")
  body~append("ENDPOINT PROVIDER:" || node || "-host" c expiry "test provider contract")
  body~append("ENDPOINT WORKSPACE:" || node || "-state" c expiry "test volume on the node")
  body~append("ENDPOINT ROUTE:https-" || node c expiry "test TLS to the node")
  body~append("ENDPOINT RECIPIENT:UNDECLARED ANY" expiry "no attested location")
  body~append("ENDPOINT RECIPIENT:CLIENT:client.example.com GB" expiry "test OAuth client")
  body~append("ENDPOINT RECIPIENT:CLIENT:other.example.com GB" expiry "test OAuth client")
  return body

::method placed class
  /* dev38: the lines that place LLM providers in the US, as a node's own facts do; since SO03 a quote needs them */
  use strict arg ids
  numeric digits 20
  till = .DateTime~new~ticks + 30 * 86400
  out = .array~new
  do p over ids~makeArray(" ")
    out~append("MODEL" p "NODE:model-" || p "PROVIDER:" || p "WORKSPACE:" || p || "-api ROUTE:https-" || p)
    do e over .array~of("NODE:model-" || p, "PROVIDER:" || p, "WORKSPACE:" || p || "-api", "ROUTE:https-" || p)
      out~append("ENDPOINT" e "US" till "test provider terms")
    end
  end
  return out

::method write class
  use strict arg dir, node, zoneName, extra = .nil, expiry = "", keyHex = ""
  numeric digits 20
  sep = .File~separator
  if expiry = "" then expiry = .DateTime~new~ticks + 30 * 86400
  keyFile = dir || sep || "zone.key"
  if keyHex = "" then do
    x = .ShKeyVault~writeMasterFile(keyFile)
    keyHex = linein(keyFile)~strip
    call stream keyFile, "c", "close"
  end
  body = self~lines(node, zoneName, expiry)
  if extra \== .nil then do l over extra
    body~append(l)
  end
  body~append(.CmZoneFile~sign(keyHex, body))
  f = dir || sep || "zone.book"
  call SysFileDelete f
  do l over body
    call lineout f, l
  end
  call lineout f
  return keyHex
