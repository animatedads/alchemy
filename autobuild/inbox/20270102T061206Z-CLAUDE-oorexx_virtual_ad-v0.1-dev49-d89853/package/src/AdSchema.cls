/* AdSchema.cls - names, flags, time and matching rules of the virtual
   Active Directory. Vocabulary only: the identities stay in the real
   IdentityDirectory (oorexx_ldap_identity).
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

/* A clock for the whole lab, in seconds since 1970, that moves only when it
   is told to. A machine adds its own error to it. */
::class AdClock public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-29"
::attribute now
::method init
  expose now
  use strict arg start = 1798448400          /* 2026-12-28 09:00:00 UTC */
  now = start
::method advance
  expose now
  use strict arg seconds
  now = now + seconds
  return now
/* yyyymmddhhmmss.0Z, as whenCreated is written */
::method generalized class
  use strict arg seconds
  days = seconds % 86400; rest = seconds // 86400
  d = date("S", 719162 + days, "B")
  return d || right(rest % 3600, 2, "0") || right(rest // 3600 % 60, 2, "0") || right(rest // 60, 2, "0") || ".0Z"
/* 100 ns since 1601, as pwdLastSet is written */
::method fileTime class
  use strict arg seconds
  return (seconds + 11644473600) * 10000000
::method fromFileTime class
  use strict arg ticks
  return ticks % 10000000 - 11644473600
/* yyyy-mm-dd hh:mm:ss, as repadmin writes */
::method iso class
  use strict arg seconds
  parse value self~generalized(seconds) with y 5 m 7 d 9 hh 11 mm 13 ss 15 .
  return y"-"m"-"d hh":"mm":"ss
::method shown class
  use strict arg seconds
  g = self~generalized(seconds)
  parse var g y 5 m 7 d 9 hh 11 mm 13 ss 15 .
  return d"/"m"/"y hh":"mm":"ss

::class AdSchema public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2027-01-02"
::constant ACCOUNTDISABLE 2
::constant LOCKOUT 16
::constant NORMAL_ACCOUNT 512
::constant WORKSTATION_TRUST 4096
::constant SERVER_TRUST 532480
::constant PARTIAL_SECRETS 83890176          /* a read-only controller: 4096, trusted to delegate, and 67108864 */
::constant SECRETS "key keyhistory krbtgtkey trustkey"     /* what a read-only controller is not told */
::constant LAPS "mslaps-password mslaps-encryptedpassword mslaps-encryptedpasswordhistory"       /* and these never, of nobody */
::constant DONT_EXPIRE_PASSWORD 65536
::constant NEVER 9223372036854775807
::constant BIT_AND "1.2.840.113556.1.4.803"
::constant BIT_OR "1.2.840.113556.1.4.804"
::constant IN_CHAIN "1.2.840.113556.1.4.1941"
::constant SHOW_DELETED "1.2.840.113556.1.4.417"   /* here it travels in the list of wanted attributes */

/* attributes a client may write, spelled as AD shows them */
/* may this attribute, in lower case, be written? */
::method writes class
  expose may
  use strict arg key
  if \var("may") then do; may = .set~new; do w over self~writable~lower~makeArray(" "); may~put(w); end; end
  return may~hasIndex(key)
::method writable class
  return "description displayName givenName sn mail department title company employeeID physicalDeliveryOfficeName" -
    "telephoneNumber userPrincipalName sAMAccountName accountExpires manager managedBy info homeDirectory scriptPath" -
    "servicePrincipalName msDS-AllowedToDelegateTo msDS-AllowedToActOnBehalfOfOtherIdentity dNSHostName operatingSystem member userAccountControl lockoutTime pwdLastSet unicodePwd" -
    "groupType location streetAddress l postalCode co wWWHomePage ipAddress" -
    "msLAPS-PasswordExpirationTime msDS-LogonTimeSyncInterval msDS-GroupMSAMembership msDS-ManagedPasswordInterval gPLink gPOptions flags versionNumber lockoutThreshold lockoutDuration maxPwdAge minPwdLength minPwdAge pwdHistoryLength pwdProperties lockOutObservationWindow" -
    self~ofPso "msDS-PSOAppliesTo adminCount siteObject siteList cost replInterval options msDS-RevealOnDemandGroup msDS-NeverRevealGroup"
/* what a password settings object must have, in the order of AdDomain~rule */
::method ofPso class
  return "msDS-PasswordSettingsPrecedence msDS-MinimumPasswordLength msDS-PasswordHistoryLength msDS-MinimumPasswordAge" -
    "msDS-MaximumPasswordAge msDS-PasswordComplexityEnabled msDS-LockoutThreshold msDS-LockoutDuration msDS-LockoutObservationWindow"
::method spelled class
  use strict arg name
  do w over (self~writable "objectClass objectCategory objectGUID objectSid distinguishedName memberOf cn name whenCreated whenChanged" -
      "msLAPS-Password msLAPS-EncryptedPassword msLAPS-EncryptedPasswordHistory uSNChanged uSNCreated primaryGroupID badPwdCount isDeleted lastKnownParent lastLogonTimestamp lastLogon logonCount instanceType ou dc" -
      "isCriticalSystemObject protectedFromAccidentalDeletion msDS-LastKnownRDN msDS-EnabledFeature msDS-ResultantPSO nTSecurityDescriptor trustPartner flatName trustDirection securityIdentifier trustAttributes msDS-PrincipalName msDS-SiteName msDS-isGC msDS-isRODC msDS-KrbTgtLink msDS-RevealedList msDS-AuthenticatedToAccountList")~makeArray(" ")
    if w~caselessEquals(name) then return w
  end
  return name
/* the LDAP name for a fact of AdDomain; "" when AD has no such attribute */
::method outside class
  use strict arg key
  parse var key head ":" .
  select
    when wordpos(head, "ace gpacl") > 0 | wordpos(key, "protected noinherit") > 0 then return "nTSecurityDescriptor"
    when wordpos(head, "gp") > 0 | wordpos(key, "sid label badcount badat krbtgtkey ridavailable isdc readonly site binned recyclebin managed epoch kdsid") > 0 | head = "kds" then return ""
    when wordpos(key, "enabled neverexpires trustedfordelegation trustedtoauth notdelegated") > 0 then return "userAccountControl"
    when head = "at" then return "siteList"
    when head = "allow" then return "msDS-RevealOnDemandGroup"
    when head = "deny" then return "msDS-NeverRevealGroup"
    when head = "reveal" then return "msDS-RevealedUsers"
    when head = "auth" then return "msDS-AuthenticatedToAccountList"
    when key = "krbtgtlink" then return "msDS-KrbTgtLink"
    otherwise nop
  end
  names = "trustkey trustAuthOutgoing key unicodePwd keyhistory ntPwdHistory lockedat lockoutTime rid objectSid kind objectClass place name tombstone isDeleted maxpwddays maxPwdAge lockoutminutes lockoutDuration fsmopdc fSMORoleOwner fsmorid fSMORoleOwner insite siteObject"
  p = wordpos(key, names); if p // 2 = 1 then return names~word(p + 1)
  return self~spelled(key)
/* objectCategory: the class that the schema names for looking up. A person who
   writes a filter gives the short name, and the server knows what is meant */
::method categoryOf class
  use strict arg kind
  at = wordpos(kind~upper, "USER COMPUTER GROUP OU DOMAIN PERSON ORGANIZATIONALUNIT DOMAINDNS")
  if at = 0 then return ""
  return word("Person Computer Group Organizational-Unit Domain-DNS Person Organizational-Unit Domain-DNS", at)
::method classesOf class
  use strict arg kind
  select
    when kind = "USER" then return "top person organizationalPerson user"
    when kind = "COMPUTER" then return "top person organizationalPerson user computer"
    when kind = "GROUP" then return "top group"
    when kind = "OU" then return "top organizationalUnit"
    when kind = "DOMAIN" then return "top domain domainDNS"
    when kind = "GPO" then return "top container groupPolicyContainer"
    when kind = "PSO" then return "top msDS-PasswordSettings"
    when kind = "TRUST" then return "top leaf trustedDomain"
    when kind = "SITE" then return "top site"
    when kind = "SUBNET" then return "top subnet"
    when kind = "SITELINK" then return "top siteLink"
    when kind = "FSP" then return "top foreignSecurityPrincipal"
    otherwise return "top container"
  end

/* the LDAP server asks this which comparison an attribute has */
::class AdMatchingRules subclass LdapMatchingRuleRegistry public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2027-01-01"
::method init
  expose domain chainAttribute
  use strict arg domain
  chainAttribute = ""
::method numbers class
  return .AdSchema~ofPso~lower
::method attributeProfile
  use strict arg attributeName
  p = self~attributeProfile:super(attributeName)
  if p["known"] then return p
  low = attributeName~lower
  text = 0; number = 0; dn = 0
  if wordpos(low, "useraccountcontrol pwdlastset lockouttime accountexpires badpwdcount primarygroupid usnchanged usncreated grouptype lastlogontimestamp lastlogon logoncount msds-logontimesyncinterval instancetype gpoptions flags versionnumber lockoutthreshold lockoutduration maxpwdage minpwdlength minpwdage pwdhistorylength pwdproperties lockoutobservationwindow admincount" -
    self~class~numbers) > 0 then number = 1
  else if wordpos(low, "memberof manager managedby distinguishedname lastknownparent msds-psoappliesto msds-resultantpso") > 0 then dn = 1
  else if .AdSchema~spelled(low) \== low | low = "name" | low = "title" | low = "mail" | low = "sn" | low = "info" | low = "co" | low = "l" then text = 1
  if number then return self~attributeProfile:super("oorexxRevision")
  if dn then return self~attributeProfile:super("member")
  if text then return self~attributeProfile:super("cn")
  return p
::method ruleName
  use strict arg rule
  r = rule~strip
  if r = .AdSchema~BIT_AND | r = .AdSchema~BIT_OR | r = .AdSchema~IN_CHAIN then return r
  return self~ruleName:super(rule)
::method ruleKind
  use strict arg rule
  if rule~left(16) = "1.2.840.113556.1" then return "EQUALITY"
  return self~ruleKind:super(rule)
::method ruleSyntax
  use strict arg rule
  if rule = .AdSchema~BIT_AND | rule = .AdSchema~BIT_OR then return "1.3.6.1.4.1.1466.115.121.1.27"
  if rule = .AdSchema~IN_CHAIN then return "1.3.6.1.4.1.1466.115.121.1.12"
  return self~ruleSyntax:super(rule)
/* the filter asks this just before it compares, so it tells us which way
   to walk the chain: up from memberOf, or down from member */
::method ruleAppliesToAttribute
  expose chainAttribute
  use strict arg rule, attributeName
  chainAttribute = attributeName~lower
  return self~ruleAppliesToAttribute:super(rule, attributeName)
::method equality
  expose domain chainAttribute
  use strict arg rule, candidate, assertion
  select
    when rule = .AdSchema~BIT_AND | rule = .AdSchema~BIT_OR then do
      if \candidate~datatype("W") | \assertion~datatype("W") then return .false
      if candidate < 0 | assertion < 0 then return .false
      both = c2d(bitand(d2c(candidate, 8), d2c(assertion, 8)))
      if rule = .AdSchema~BIT_AND then return both = assertion
      return both > 0
    end
    when rule = .AdSchema~IN_CHAIN then do
      if self~distinguishedNameEquivalent(candidate, assertion) then return .true
      if chainAttribute = "memberof" then do; low = candidate; high = assertion; end
      else do; low = assertion; high = candidate; end
      lowId = domain~idByDn(low); highId = domain~idByDn(high)
      if lowId = "" | highId = "" then return .false
      return domain~ancestors(lowId)~hasIndex(highId)
    end
    otherwise return self~equality:super(rule, candidate, assertion)
  end
/* file times have 18 digits; the parent compares with 9 */
::method orderingCompare
  use strict arg rule, candidate, assertion
  if candidate~datatype("W"), assertion~datatype("W"), self~ruleName(rule) = "integerOrderingMatch" then return (candidate - assertion)~sign
  return self~orderingCompare:super(rule, candidate, assertion)

::requires "src/LdapMatchingRules.cls"
