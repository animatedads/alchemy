/* AdCmdlets.cls - the ActiveDirectory module for a virtual PowerShell.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026.

   The shell belongs to the lane steel-cage-machines. This is a module for it:
     module~cmdlets            name -> parameter list, as PsShell~cmdlets has it
     module~refuses(name)      a real AD cmdlet that is not modelled
     module~unmodelled(name)   the parameters that the real cmdlet has and this one does not
     module~run(shell, name, b)      answers an array of values
     module~display(shell, obj)      the default display, or .nil
     module~text(shell, obj)         the object as a string, or .nil
   Every cmdlet goes to a controller over the virtual network, port 9389, with
   the ticket of the person who is logged on. What is not modelled says so and
   does nothing. Messages are from general knowledge, not from a Windows run. */
::options digits 20

::class AdCmdlets public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2027-01-02"
::attribute client get
::method init
  expose client table props gaps
  use strict arg client
  t = .directory~new
  find = "identity filter ldapfilter searchbase searchscope properties server resultsetsize"
  t["get-aduser"] = find; t["get-adgroup"] = find; t["get-adcomputer"] = find
  t["get-adorganizationalunit"] = find; t["get-adobject"] = find "includedeletedobjects!"
  t["restore-adobject"] = "identity newname targetpath server"
  t["get-adoptionalfeature"] = "identity filter server"; t["enable-adoptionalfeature"] = "identity scope target server"
  person = "samaccountname userprincipalname givenname surname displayname description department title company office emailaddress employeeid manager"
  t["new-aduser"] = "name accountexpirationdate" person "path accountpassword enabled passwordneverexpires changepasswordatlogon server"
  t["set-aduser"] = "identity accountexpirationdate" person "serviceprincipalnames trustedfordelegation accountnotdelegated principalsallowedtodelegatetoaccount enabled passwordneverexpires changepasswordatlogon add remove replace clear server"
  t["set-adcomputer"] = "identity description displayname serviceprincipalnames enabled trustedfordelegation accountnotdelegated principalsallowedtodelegatetoaccount passwordneverexpires add remove replace clear server"
  t["set-adaccountcontrol"] = "identity trustedfordelegation trustedtoauthfordelegation accountnotdelegated passwordneverexpires enabled server"
  t["new-adgroup"] = "name groupscope samaccountname groupcategory path description displayname server"
  t["new-adcomputer"] = "name samaccountname path description enabled server"
  t["new-adorganizationalunit"] = "name path description protectedfromaccidentaldeletion server"
  t["new-adserviceaccount"] = "name dnshostname principalsallowedtoretrievemanagedpassword serviceprincipalnames managedpasswordintervalindays samaccountname description displayname enabled path passthru! server"
  t["set-adserviceaccount"] = "identity principalsallowedtoretrievemanagedpassword serviceprincipalnames description displayname enabled passthru! server"; t["get-adserviceaccount"] = "identity filter ldapfilter properties searchbase searchscope server"
  do n over .array~of("remove", "install", "uninstall", "test"); t[n"-adserviceaccount"] = "identity"; end; t["remove-adserviceaccount"] = "identity server"
  t["add-kdsrootkey"] = "effectivetime effectiveimmediately!"; t["get-kdsrootkey"] = ""
  t["set-adgroup"] = "identity groupscope groupcategory samaccountname description displayname managedby replace clear passthru! server"
  t["set-adorganizationalunit"] = "identity description protectedfromaccidentaldeletion server"
  t["set-adobject"] = "identity description protectedfromaccidentaldeletion replace clear server"
  do n over .array~of("remove-aduser", "remove-adgroup", "remove-adcomputer", "enable-adaccount", "disable-adaccount", "unlock-adaccount")
    t[n] = "identity server"
  end
  t["remove-adobject"] = "identity recursive! server"; t["remove-adorganizationalunit"] = "identity recursive! server"
  t["set-adaccountpassword"] = "identity newpassword oldpassword reset! server"
  t["add-adgroupmember"] = "identity members server"; t["remove-adgroupmember"] = "identity members server"
  t["get-adgroupmember"] = "identity recursive! server"
  t["get-adprincipalgroupmembership"] = "identity server"
  t["move-adobject"] = "identity targetpath server"; t["rename-adobject"] = "identity newname server"
  t["set-adaccountexpiration"] = "identity datetime timespan server"; t["clear-adaccountexpiration"] = "identity server"
  t["search-adaccount"] = "accountinactive! accountexpired! accountexpiring! passwordexpired! datetime timespan accountdisabled! lockedout! passwordneverexpires! usersonly! computersonly! searchbase server"
  t["add-adprincipalgroupmembership"] = "identity memberof server"; t["remove-adprincipalgroupmembership"] = "identity memberof server"; t["get-adaccountauthorizationgroup"] = "identity server"; t["get-adrootdse"] = "server"
  t["get-addomain"] = "identity server"; t["set-addomain"] = "identity lastlogonreplicationinterval replace clear server"; t["get-addomaincontroller"] = "identity filter discover! server"
  t["get-addefaultdomainpasswordpolicy"] = "identity current server"
  t["set-addefaultdomainpasswordpolicy"] = "identity" self~class~RULES "server"
  t["new-adfinegrainedpasswordpolicy"] = "name precedence" self~class~RULES "description displayname protectedfromaccidentaldeletion server"
  t["set-adfinegrainedpasswordpolicy"] = "identity precedence" self~class~RULES "description displayname protectedfromaccidentaldeletion server"
  t["get-adfinegrainedpasswordpolicy"] = "identity filter server"; t["remove-adfinegrainedpasswordpolicy"] = "identity server"
  t["add-adfinegrainedpasswordpolicysubject"] = "identity subjects server"; t["remove-adfinegrainedpasswordpolicysubject"] = "identity subjects server"
  t["get-adfinegrainedpasswordpolicysubject"] = "identity server"; t["get-aduserresultantpasswordpolicy"] = "identity server"
  t["move-addirectoryserveroperationmasterrole"] = "identity operationmasterrole force! server"
  t["get-adreplicationsite"] = "identity filter server"; t["new-adreplicationsite"] = "name description server"; t["set-adreplicationsite"] = "identity description server"
  t["get-adreplicationsubnet"] = "identity filter server"; t["new-adreplicationsubnet"] = "name site location description server"; t["set-adreplicationsubnet"] = "identity site location description server"
  t["get-adreplicationsitelink"] = "identity filter server"; t["new-adreplicationsitelink"] = "name sitesincluded cost replicationfrequencyinminutes description server"
  t["set-adreplicationsitelink"] = "identity sitesincluded cost replicationfrequencyinminutes replace clear description server"
  do n over .array~of("site", "subnet", "sitelink"); t["remove-adreplication"n] = "identity server"; end
  t["move-addirectoryserver"] = "identity site server"
  t["get-addomaincontrollerpasswordreplicationpolicy"] = "identity allowed! denied! server"; t["get-addomaincontrollerpasswordreplicationpolicyusage"] = "identity revealedaccounts! authenticatedaccounts! server"
  do n over .array~of("add", "remove"); t[n"-addomaincontrollerpasswordreplicationpolicy"] = "identity allowedlist deniedlist server"; end
  t["get-adaccountresultantpasswordreplicationpolicy"] = "identity domaincontroller server"
  t["convertto-securestring"] = "string asplaintext! force!"
  t["test-computersecurechannel"] = "repair! server"
  t["import-module"] = "name force!"
  table = t; gaps = self~gapList
  /* PowerShell's name -> LDAP's name */
  props = .directory~new
  do pair over ("Name name DistinguishedName distinguishedName ObjectGUID objectGUID SID objectSid SamAccountName sAMAccountName" -
      "UserPrincipalName userPrincipalName GivenName givenName Surname sn DisplayName displayName Description description" -
      "Department department Title title Company company Office physicalDeliveryOfficeName EmailAddress mail mail mail" -
      "EmployeeID employeeID Manager manager MemberOf memberOf Members member member member ManagedBy managedBy" -
      "DNSHostName dNSHostName OperatingSystem operatingSystem IPv4Address ipAddress City l PostalCode postalCode" -
      "StreetAddress streetAddress BadLogonCount badPwdCount badPwdCount badPwdCount userAccountControl userAccountControl pwdLastSet pwdLastSet" -
      "objectSid objectSid lastLogonTimestamp lastLogonTimestamp lastLogon lastLogon logonCount logonCount msDS-LogonTimeSyncInterval msDS-LogonTimeSyncInterval msDS-UserPasswordExpiryTimeComputed msDS-UserPasswordExpiryTimeComputed lockoutTime lockoutTime accountExpires accountExpires whenCreated whenCreated whenChanged whenChanged uSNChanged uSNChanged" -
      "msLAPS-Password msLAPS-Password msLAPS-EncryptedPassword msLAPS-EncryptedPassword msLAPS-EncryptedPasswordHistory msLAPS-EncryptedPasswordHistory msLAPS-PasswordExpirationTime msLAPS-PasswordExpirationTime adminCount adminCount nTSecurityDescriptor nTSecurityDescriptor primaryGroupID primaryGroupID groupType groupType objectClass objectClass sn sn cn cn info info" -
      "PrincipalsAllowedToRetrieveManagedPassword msDS-GroupMSAMembership msDS-GroupMSAMembership msDS-GroupMSAMembership ManagedPasswordIntervalInDays msDS-ManagedPasswordInterval msDS-ManagedPasswordInterval msDS-ManagedPasswordInterval" -
      "msDS-AllowedToDelegateTo msDS-AllowedToDelegateTo PrincipalsAllowedToDelegateToAccount msDS-AllowedToActOnBehalfOfOtherIdentity msDS-AllowedToActOnBehalfOfOtherIdentity msDS-AllowedToActOnBehalfOfOtherIdentity" -
      "isDeleted isDeleted LastKnownParent lastKnownParent msDS-LastKnownRDN msDS-LastKnownRDN" -
      "gPLink gPLink gPOptions gPOptions LinkedGroupPolicyObjects gPLink servicePrincipalName servicePrincipalName ServicePrincipalNames servicePrincipalName isCriticalSystemObject isCriticalSystemObject")~makeArray(" ")~makeString("L", " ")~makeArray("0a"x)
    w = pair~makeArray(" ")
    do i = 1 to w~items by 2; props[w[i]~lower] = .array~of(w[i], w[i + 1]); end
  end
  /* worked out from other attributes */
  do pair over .array~of("Enabled userAccountControl", "PasswordNeverExpires userAccountControl", "TrustedForDelegation userAccountControl", "TrustedToAuthForDelegation userAccountControl", "AccountNotDelegated userAccountControl", "LockedOut lockoutTime", "PasswordLastSet pwdLastSet", "LastLogonDate lastLogonTimestamp", "AccountExpirationDate accountExpires", "PasswordExpired msDS-UserPasswordExpiryTimeComputed", -
      "Created whenCreated", "Modified whenChanged", "GroupScope groupType", "GroupCategory groupType", "ProtectedFromAccidentalDeletion protectedFromAccidentalDeletion")
    parse var pair p l
    props[p~lower] = .array~of(p, l)
  end
::constant RULES "complexityenabled lockoutduration lockoutobservationwindow lockoutthreshold maxpasswordage minpasswordage minpasswordlength passwordhistorycount reversibleencryptionenabled"
/* What the real cmdlet has and this one does not. The shell then says "not
   modelled"; without this list it says that there is no such parameter */
::method gapList private
  who = "authtype credential"; where = who "partition"; g = .directory~new
  find = where "resultpagesize"
  do n over .array~of("get-aduser", "get-adcomputer", "get-adorganizationalunit"); g[n] = find; end
  g["get-adgroup"] = find "showmembertimetolive!"; g["get-adobject"] = find; g["restore-adobject"] = where; g["enable-adoptionalfeature"] = who "passthru!"
  g["get-adoptionalfeature"] = who "ldapfilter properties resultpagesize resultsetsize searchbase searchscope"
  account = "accountnotdelegated allowreversiblepasswordencryption authenticationpolicy authenticationpolicysilo" -
    "cannotchangepassword certificates compoundidentitysupported homepage kerberosencryptiontype passwordnotrequired" -
    "principalsallowedtodelegatetoaccount serviceprincipalnames trustedfordelegation instance"
  person = account "city country division employeenumber fax homedirectory homedrive homephone initials logonworkstations mobilephone" -
    "officephone organization othername pobox postalcode profilepath scriptpath smartcardlogonrequired state streetaddress"
  g["new-aduser"] = who person "otherattributes type"; own = person~changestr("serviceprincipalnames ", "")~changestr("accountnotdelegated ", "")~changestr("principalsallowedtodelegatetoaccount ", "")~changestr("trustedfordelegation ", "")
  g["set-aduser"] = where own; g["set-adcomputer"] = where "accountexpirationdate allowreversiblepasswordencryption authenticationpolicy authenticationpolicysilo cannotchangepassword certificates changepasswordatlogon compoundidentitysupported dnshostname homepage instance kerberosencryptiontype location managedby operatingsystem operatingsystemhotfix operatingsystemservicepack operatingsystemversion samaccountname userprincipalname"
  g["set-adaccountcontrol"] = where "allowreversiblepasswordencryption cannotchangepassword doesnotrequirepreauth homedirrequired mnslogonaccount passwordnotrequired usedeskeyonly"
  g["new-adserviceaccount"] = who "accountexpirationdate accountnotdelegated accountpassword authenticationpolicy authenticationpolicysilo certificates compoundidentitysupported createdelegatedserviceaccount! credential homepage instance kerberosencryptiontype otherattributes principalsallowedtodelegatetoaccount restricttooutboundauthenticationonly! restricttosinglecomputer! trustedfordelegation"
  g["set-adserviceaccount"] = where "accountexpirationdate accountnotdelegated add certificates clear dnshostname homepage instance kerberosencryptiontype principalsallowedtodelegatetoaccount remove replace samaccountname trustedfordelegation"
  g["remove-adserviceaccount"] = where; g["get-kdsrootkey"] = "-"      /* it has no parameters at all */
  g["get-adserviceaccount"] = find; g["install-adserviceaccount"] = "accountpassword authtype force! promptforpassword!"; g["uninstall-adserviceaccount"] = "authtype forceremovelocal!"; g["test-adserviceaccount"] = "authtype"; g["add-kdsrootkey"] = "localtestonly!"
  g["set-adgroup"] = where "add homepage instance remove"; g["new-adgroup"] = who "homepage instance managedby otherattributes"
  g["new-adcomputer"] = who account "accountpassword changepasswordatlogon displayname dnshostname location managedby operatingsystem" -
    "operatingsystemhotfix operatingsystemservicepack operatingsystemversion otherattributes passwordneverexpires userprincipalname"
  place = "city country displayname instance managedby postalcode state streetaddress"
  g["new-adorganizationalunit"] = who place "otherattributes"; g["set-adorganizationalunit"] = where place "add clear remove replace"
  g["set-adobject"] = where "add displayname instance remove"
  do n over .array~of("remove-aduser", "remove-adgroup", "remove-adcomputer", "remove-adorganizationalunit", "enable-adaccount", "disable-adaccount", -
      "unlock-adaccount", "set-adaccountpassword", "get-adgroupmember", "rename-adobject")
    g[n] = where
  end
  g["remove-adobject"] = where "includedeletedobjects!"; g["move-adobject"] = where "targetserver"
  g["add-adgroupmember"] = where "disablepermissivemodify! membertimetolive"; g["remove-adgroupmember"] = where "disablepermissivemodify!"
  g["get-adprincipalgroupmembership"] = where "resourcecontextpartition resourcecontextserver"
  g["search-adaccount"] = who "resultpagesize resultsetsize searchscope"
  g["set-adaccountexpiration"] = where "passthru!"; g["clear-adaccountexpiration"] = where "passthru!"
  g["add-adprincipalgroupmembership"] = where "passthru! membertimetolive"; g["remove-adprincipalgroupmembership"] = where "passthru!"; g["get-adaccountauthorizationgroup"] = where; g["get-adrootdse"] = who "properties"
  g["get-addomain"] = who "current"; g["set-addomain"] = who "add alloweddnssuffixes instance managedby passthru! publickeyrequiredpasswordrolling remove"
  g["get-addomaincontroller"] = who "avoidself! domainname forcediscover! minimumdirectoryserviceversion nextclosestsite! service sitename writable!"
  g["get-addefaultdomainpasswordpolicy"] = who
  g["set-addefaultdomainpasswordpolicy"] = who
  g["new-adfinegrainedpasswordpolicy"] = who "instance otherattributes"; g["set-adfinegrainedpasswordpolicy"] = who "add clear instance remove replace"
  g["get-adfinegrainedpasswordpolicy"] = who "ldapfilter properties resultpagesize resultsetsize searchbase searchscope"
  do n over .array~of("get-addomaincontrollerpasswordreplicationpolicy", "get-addomaincontrollerpasswordreplicationpolicyusage", "add-addomaincontrollerpasswordreplicationpolicy", "remove-addomaincontrollerpasswordreplicationpolicy", "get-adaccountresultantpasswordreplicationpolicy", "remove-adfinegrainedpasswordpolicy", "add-adfinegrainedpasswordpolicysubject", "remove-adfinegrainedpasswordpolicysubject", "get-adfinegrainedpasswordpolicysubject", "get-aduserresultantpasswordpolicy"); g[n] = where; end
  do n over .array~of("site", "subnet", "sitelink")
    g["get-adreplication"n] = who "properties resultpagesize resultsetsize"; g["remove-adreplication"n] = who
    g["new-adreplication"n] = who "instance otherattributes passthru! protectedfromaccidentaldeletion"; g["set-adreplication"n] = who "add clear instance passthru! remove replace protectedfromaccidentaldeletion"
  end
  g["new-adreplicationsite"] = g["new-adreplicationsite"] "automaticintersitetopologygenerationenabled! replicationschedule managedby"; g["set-adreplicationsite"] = g["set-adreplicationsite"] "automaticintersitetopologygenerationenabled! replicationschedule managedby"
  g["set-adreplicationsitelink"] = who "add instance passthru! remove protectedfromaccidentaldeletion"
  do n over .array~of("new", "set"); g[n"-adreplicationsitelink"] = g[n"-adreplicationsitelink"] "intersitetransportprotocol replicationschedule"; end
  g["move-addirectoryserver"] = who
  g["move-addirectoryserveroperationmasterrole"] = who "passthru!"
  g["convertto-securestring"] = "key securekey"; g["test-computersecurechannel"] = "credential"
  g["import-module"] = "alias argumentlist ascustomobject! assembly cmdlet disablenamechecking! function global! maximumversion minimumversion" -
    "moduleinfo noclobber! prefix requiredversion scope variable"
  return g
::method unmodelled
  expose gaps
  use strict arg name
  if gaps~hasIndex(name~lower) then return gaps[name~lower]
  return ""
::method cmdlets
  expose table
  return table
/* how many arguments go by their place; the shell refuses one too many */
::method positionals
  expose places
  if \var("places") then do
    places = .directory~new; do n over self~cmdlets~allIndexes; places[n~lower] = 1; end
    do n over ("new-adgroup new-adfinegrainedpasswordpolicy add-adfinegrainedpasswordpolicysubject remove-adfinegrainedpasswordpolicysubject get-adaccountresultantpasswordreplicationpolicy" -
        "new-adreplicationsubnet new-adreplicationsitelink move-addirectoryserver add-adgroupmember remove-adgroupmember add-adprincipalgroupmembership remove-adprincipalgroupmembership move-adobject rename-adobject set-adaccountexpiration" -
        "move-addirectoryserveroperationmasterrole add-dnsserverconditionalforwarderzone rename-gpo")~makeArray(" ")
      if places~hasIndex(n) then places[n] = 2
    end
    if places~hasIndex("enable-adoptionalfeature") then places["enable-adoptionalfeature"] = 3
    do n over .array~of("add-kdsrootkey", "get-kdsrootkey", "search-adaccount", "get-adrootdse"); if places~hasIndex(n) then places[n] = 0; end
  end
  return places
/* The door takes programs by name. By this way a cmdlet of the real module
   that is not here is called "not modelled", and not "not recognized" */
::method natives
  return "whoami nltest klist gpupdate gpresult repadmin dcdiag dsacls net setspn redircmp redirusr" -
    "get-adforest set-adforest set-addomainmode set-adforestmode" -
    "get-adtrust get-adreplicationfailure get-adreplicationpartnermetadata get-adreplicationsitelinkbridge new-adreplicationsitelinkbridge get-adreplicationuptodatenessvectortable" -
    "get-adreplicationconnection get-adreplicationqueueoperation get-adreplicationattributemetadata sync-adobject disable-adoptionalfeature" -
    "new-adobject " -
    "get-adaccountresultantpasswordreplicationpolicy" -
    "add-computer remove-computer reset-computermachinepassword get-gpo new-gpo get-gpinheritance invoke-gpupdate"
::method runNative
  expose client
  use strict arg shell, exe, words
  if exe = "whoami", words~items = 0, client~session \== .nil then do
    shell~exitOf(0); if client~session~code = "LOCAL" then return .array~of(client~session~user~lower)
    u = client~session~user; if client~session~guest then return .array~of(u~lower)
    if u~pos("\") > 0 then parse var u . "\" u
    parse value client~dnsName with dom "."
    return .array~of(dom~lower || "\" || u~lower)
  end
  if exe = "dsacls" then return self~dsacls(shell, words)
  if exe = "setspn" then return self~setspn(shell, words)
  if exe~pos("-") > 0 then shell~nm("the cmdlet" exe)
  shell~nm("the program" exe)
/* setspn -L ACCOUNT | -Q SPN | -X | -S SPN ACCOUNT | -A SPN ACCOUNT |
   -D SPN ACCOUNT. What it prints is after the real program, from general
   knowledge. The names HOST/... that each computer has are not kept here */
::method setspn private
  expose client
  use strict arg shell, words
  tab = "09"x; nl = "0a"x; base = "DC=" || client~dnsName~changestr(".", ",DC="); out = .array~new
  if words~items = 0 then shell~nm("setspn without a parameter")
  op = words[1]~upper; if op~left(1) <> "-" then do; op = "-L"; words = .array~of("-L", words[1]); end
  if wordpos(op, "-L -Q -X -S -A -D") = 0 then shell~nm("setspn" words[1])
  if words~items <> word("2 2 1 3 3 3", wordpos(op, "-L -Q -X -S -A -D")) then shell~nm("setspn" op "with" words~items - 1 "arguments")
  link = client~directory(9389); if link~isA(.String) then do; shell~exitOf(1); return .array~of("Ldap Error(0x51 -- Server Down): ldap_connect", "Failed to retrieve DN for domain"); end
  shell~exitOf(0)
  if op = "-X" then do
    all = .directory~new; r = link~search(base, "SUB", "(servicePrincipalName=*)"); link~unbind; out~append("Checking domain" base); out~append("Processing entry 0")
    if r~ok then do e over r~value; do s over e~attributes~get("servicePrincipalName"); k = s~lower; if \all~hasIndex(k) then all[k] = .array~of(s); all[k]~append(e~dn); end; end
    n = 0; do k over all~allIndexes~sort; if all[k]~items < 3 then iterate; n = n + 1; out~append(all[k][1] "is registered on these accounts:"); do i = 2 to all[k]~items; out~append(tab || all[k][i]); end; out~append(""); end
    out~append("found" n "groups of duplicate SPNs."); return out
  end
  if op = "-Q" then do
    r = link~search(base, "SUB", "(servicePrincipalName=" || self~esc(words[2])~changestr("\2a", "*") || ")"); link~unbind; out~append("Checking domain" base); n = 0
    if r~ok then do e over r~value; n = n + 1; out~append(e~dn); do s over e~attributes~get("servicePrincipalName"); out~append(tab || s); end; end
    out~append(""); if n > 0 then out~append("Existing SPN found!"); else do; out~append("No such SPN found."); shell~exitOf(1); end
    return out
  end
  who = words[words~items]; me = .nil; if who~pos("\") > 0 then parse var who "\" who
  do n over .array~of(who, who"$"); if me == .nil then do; r = link~search(base, "SUB", "(sAMAccountName=" || self~esc(n) || ")"); if r~ok then if r~value~items = 1 then me = r~value[1]; end; end
  if me == .nil then do; link~unbind; shell~exitOf(1); return .array~of("FindDomainForAccount: Call to DsGetDcNameWithAccountW failed with return value 0x00000525", "Could not find account" who); end
  if op = "-L" then do; link~unbind; out~append("Registered ServicePrincipalNames for" me~dn":"); do s over me~attributes~get("servicePrincipalName"); out~append(tab || s); end; return out; end
  spn = words[2]
  if op = "-S" then do
    out~append("Checking domain" base); r = link~search(base, "SUB", "(servicePrincipalName=" || self~esc(spn) || ")")
    if r~ok then if r~value~items > 0 then do; do e over r~value; out~append(e~dn); do s over e~attributes~get("servicePrincipalName"); out~append(tab || s); end; end
      link~unbind; out~append(""); out~append("Duplicate SPN found, aborting operation!"); shell~exitOf(1); return out; end
    out~append("")
  end
  way = "ADD"; t = "Registering"; if op = "-D" then do; way = "DELETE"; t = "Unregistering"; end
  out~append(t "ServicePrincipalNames for" me~dn); out~append(tab || spn)
  r = link~modify(me~dn, .array~of(self~mod(way, "servicePrincipalName", spn))); link~unbind
  if r~ok then do; out~append("Updated object"); return out; end
  shell~exitOf(1); d = r~detail; text = "error 0x2098/8344 -> Insufficient access rights to perform the operation."
  if d~abbrev("AD_SPN_NOT_UNIQUE") then text = "error 0x21c7/8647 -> The operation failed because SPN value provided for addition/modification is not unique forest-wide."
  if d~abbrev("LDAP_NO_SUCH_ATTRIBUTE") then text = "error 0x200a/8202 -> The specified directory service attribute or value does not exist."
  if d~abbrev("LDAP_ATTRIBUTE_OR_VALUE_EXISTS") then text = "error 0x2083/8323 -> The specified directory service attribute or value already exists."
  if d~abbrev("LDAP_CONSTRAINT_VIOLATION") then text = "error 0x2081/8321 -> The name reference is invalid."
  out~append("Failed to" word("assign remove", 1 + (op = "-D")) "SPN on account '" || me~dn || "'," text); return out
/* dsacls DN shows who may do what; /G and /D grant and deny, /R takes out all
   of somebody, /I:T this object and all below, /I:S only below, /P:Y cuts off
   what comes from above, /resetDefaultDACL. What it prints is after the real
   program, from general knowledge */
::method dsacls private
  expose client
  use strict arg shell, words
  if words~items = 0 then shell~nm("dsacls without an object")
  link = client~directory(389)
  if link~isA(.String) then do; shell~exitOf(1); return .array~of("The specified domain either does not exist or could not be contacted.", "The command failed to complete successfully."); end
  out = self~dsaclsWork(link, words); link~unbind
  if out~isA(.String) then do
    if out~left(3) = "NM " then shell~nm(out~substr(4))
    shell~exitOf(1); return .array~of(out, "The command failed to complete successfully.")
  end
  shell~exitOf(0); out~append("The command completed successfully"); return out
::constant QUOTES "(PowerShell takes a DN apart at its commas: put it in quotation marks.)"
::method dsaclsWork private
  use strict arg link, words
  if words[1]~pos(",") = 0, words[1]~countStr("=") > 1 then return "The object" words[1] "could not be found." self~QUOTES
  dn = words[1]; mods = .array~new; mode = ""; below = "T"; pending = .array~new
  r = link~search(dn, "BASE"); if \r~ok then return "The object" dn "could not be found."
  if r~value~items <> 1 then return "The object" dn "could not be found."
  me = r~value[1]
  do i = 2 to words~items
    w = words[i]; up = w~upper
    select
      when up = "/G" | up = "/D" | up = "/R" then mode = up~right(1)
      when up = "/I:T" | up = "/I:S" then below = up~right(1)
      when up = "/I:P" then return "NM dsacls /I:P"
      when up = "/P:Y" then mods~append("NOINHERIT")
      when up = "/P:N" then mods~append("INHERIT")
      when up = "/RESETDEFAULTDACL" then mods~append("RESET")
      when w~left(1) = "/" then return "NM dsacls" w
      when mode = "R" then do
        who = self~sidName(link, w); if who = "" then return "No Sid Found for" w
        mods~append("-" who)
      end
      when mode = "G" | mode = "D" then pending~append(.array~of(mode, w))
      otherwise return "NM dsacls with" w
    end
  end
  flag = "none"; do i = 2 to words~items; if words[i]~upper~left(3) = "/I:" then flag = below; end
  do x over pending
    k = x[2]~pos(":"); if k = 0 then return "Invalid permission statement:" x[2]
    sign = "A"; if x[1] = "D" then sign = "D"
    who = self~sidName(link, x[2]~left(k - 1)); if who = "" then return "No Sid Found for" x[2]~left(k - 1)
    parse value x[2]~substr(k + 1) with perms ";" object ";" kind
    list = self~permsOf(perms, object); if list~isA(.String) then return list
    if kind <> "" then if wordpos(kind~lower, "user group computer organizationalunit") = 0 then return "NM dsacls for the class" kind
    kind = kind~lower; if kind = "organizationalunit" then kind = "ou"; if kind = "" then kind = "*"
    do right over list
      if flag <> "S" then if kind = "*" then mods~append(sign who "T" right)
      if flag <> "none" then mods~append(sign who "S."kind right)
    end
    if flag = "none", kind <> "*" then return "NM dsacls with a class and without /I:S"
  end
  if mods~items > 0 then do
    r = link~modify(dn, .array~of(.LdapModification~new("ADD", "nTSecurityDescriptor", mods)))
    if \r~ok then do; if r~code = "LDAP_RESULT_50" then return "Insufficient access rights to perform the operation."; return r~code r~detail; end
    me = link~search(dn, "BASE")~value[1]
  end
  return self~aclText(link, me)
/* "RPWP;lockoutTime" -> wp:lockouttime. An array, or a text that says why not */
::method permsOf private
  use strict arg perms, object
  out = .array~new; p = perms~upper; low = object~lower
  if p = "" | p~length // 2 = 1 then return "Invalid permissions:" perms
  do while p <> ""
    parse var p one 3 p
    select
      when wordpos(one, "RP GR LC LO RC GE WS") > 0 then nop                  /* everybody may read here; WS adds nothing */
      when one = "GA" then out~append("ga")
      when one = "SD" then out~append("sd")
      when one = "WD" then out~append("wd")
      when one = "GW" then out~append("wp:*")
      when one = "CA" then do
        if low = "allowed to authenticate" then do; out~append("auth"); iterate; end
        if low <> "reset password" & low <> "" then return "NM the extended right" object
        out~append("reset")
      end
      when one = "CC" | one = "DC" then do
        k = low; if k = "organizationalunit" then k = "ou"; if k = "" then k = "*"
        if wordpos(k, "* user group computer ou container") = 0 then return "No GUID Found for" object
        out~append(one~lower":"k)
      end
      when one = "WP" then do
        k = low; if k = "" then k = "*"
        if k <> "*", .AdSchema~writable~lower~wordpos(k) = 0, wordpos(k, "name cn") = 0 then return "No GUID Found for" object
        if k = "cn" then k = "name"
        out~append("wp:"k)
      end
      when one = "DT" | one = "WO" then return "NM the permission" one
      otherwise return "Invalid permissions:" perms
    end
  end
  return out
/* SHOP\ann, ann@shop.example or ann -> the id of the account */
::method sidName private
  use strict arg link, text
  if text~pos("\") > 0 then parse var text "\" text
  if text~pos("@") > 0 then parse var text text "@"
  r = link~search(self~base, "SUB", "(sAMAccountName=" || self~esc(text) || ")")
  if \r~ok then return ""
  if r~value~items <> 1 then return ""
  return r~value[1]~attributes~first("objectGUID")
::method aclText private
  expose client
  use strict arg link, e
  parse value client~dnsName~upper with dom "."; out = .array~of("Owner:" dom"\Domain Admins", "Group:" dom"\Domain Admins", "", "Access list:")
  rows = e~attributes~get("nTSecurityDescriptor"); here = .array~new; below = .array~new; names = .directory~new
  do v over rows
    if v = "NOINHERIT" then do; out~append("{This object is protected from inheriting permissions from the parent}"); iterate; end
    if v~word(1) = "BELOW" then parse var v . sign who scope right
    else parse var v sign who right from
    if who = "self" then names[who] = "NT AUTHORITY\SELF"
    if \names~hasIndex(who) then do
      r = link~search(self~base, "SUB", "(objectGUID=" || who || ")"); names[who] = "(account that is gone)"
      if r~ok then if r~value~items = 1 then names[who] = dom"\" || r~value[1]~attributes~first("sAMAccountName")
    end
    t = word("Allow Deny", 1 + (sign = "D")) names[who]~left(max(24, names[who]~length)) self~rightText(right)
    if v~word(1) = "BELOW" then do; k = scope~substr(3); if k = "*" then k = "all subobjects"; below~append("Inherited to" k || "0a"x || "  " t); end
    else do; if \from~caselessEquals(e~dn) then t = t "   <Inherited from" from">"; here~append(t); end
  end
  here~append("Allow" (dom"\Domain Admins")~left(24) "FULL CONTROL")
  out~appendAll(here); if below~items > 0 then do; out~append(""); out~append("Permissions inherited to subobjects are:"); do b over below; out~appendAll(b~makeArray("0a"x)); end; end
  out~append(""); return out
::method rightText private
  use strict arg right
  parse var right verb ":" what
  select
    when right = "ga" then return "FULL CONTROL"
    when right = "reset" then return "Reset Password"
    when right = "auth" then return "Allowed to Authenticate"
    when right = "sd" then return "SPECIAL ACCESS: DELETE"
    when verb = "rp" then return "SPECIAL ACCESS for" .AdSchema~spelled(what) || ": READ PROPERTY, CONTROL ACCESS"
    when right = "wd" then return "SPECIAL ACCESS: WRITE PERMISSIONS"
    when verb = "wp" & what = "*" then return "SPECIAL ACCESS: WRITE PROPERTY"
    when verb = "wp" then return "SPECIAL ACCESS for" .AdSchema~spelled(what) || ": WRITE PROPERTY"
    when verb = "cc" then return "SPECIAL ACCESS for" what || ": CREATE CHILD"
    otherwise return "SPECIAL ACCESS for" what || ": DELETE CHILD"
  end
/* a real cmdlet that is not here; an invented one is not ours to name */
::method refuses
  use strict arg name
  return name~pos("-") > 0 & wordpos(name~lower, self~natives) > 0

/* ------------------------------------------------------------ the frame */
::method run
  expose client table
  use strict arg shell, name, b
  select
    when name = "import-module" then do
      what = shell~str(shell~p(b, "name", 1))
      if what~caselessEquals("ActiveDirectory") then return .array~new
      if what~caselessEquals("GroupPolicy"), shell~moduleFor("get-gpo") \== .nil then return .array~new
      shell~nm("the module" what)
    end
    when name = "convertto-securestring" then do
      if \shell~has(b, "asplaintext") then shell~nm("ConvertTo-SecureString without -AsPlainText")
      o = .PsObj~new("securestring"); o~set("Hidden", shell~str(shell~p(b, "string", 1)))
      return .array~of(o)
    end
    when name = "test-computersecurechannel" then do
      if shell~has(b, "repair") then shell~nm("Test-ComputerSecureChannel -Repair")
      return .array~of(psB(client~trusted = "OK"))
    end
    otherwise nop
  end
  server = ""; if b["named"]~hasIndex("server") then server = shell~str(b["named"]["server"])
  return self~onLine(shell, name, b, server)
/* open a conversation with a controller, do the work, close it */
::method onLine
  expose client
  use strict arg shell, name, b, server = ""
  link = client~directory(9389, server)
  if link~isA(.String) then select
    when link = "NOT-LOGGED-ON" | link = "TICKET-EXPIRED" then shell~perr("The server has rejected the client credentials.")
    otherwise shell~perr("Unable to contact the server. This may be because this server does not exist, it is currently down, or it does not have the Active Directory Web Services running.")
  end
  if server <> "" then client~visiting = client~elsewhere(server)
  answer = self~guarded(shell, link, name, b)
  link~unbind; client~visiting = ""
  if answer~isA(.array) then return answer
  /* the connection is closed; now the error may go its way */
  raise syntax 93.900 array(answer~string)
/* the cmdlet's array, or the text of the condition that it raised */
::method guarded private
  use strict arg shell, link, name, b
  signal on syntax name stopped
  return self~send("DO_" || name~changestr("-", "_")~upper, shell, link, b)
stopped:
  c = condition("O")
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items = 1 then do
    text = c["ADDITIONAL"][1]~string
    if wordpos(text~word(1)~left(6), "PSERR: virtua PSTHRO PSPARS") > 0 then return text
  end
  raise propagate
::method base
  expose client
  if client~visiting <> "" then return "DC=" || client~visiting~changestr(".", ",DC=")
  return "DC=" || client~dnsName~changestr(".", ",DC=")

/* ------------------------------------------------------------ from LDAP */
::method sayError
  use strict arg shell, b, r, what = ""
  d = r~detail; c = r~code
  select
    when d~abbrev("AD_ACCOUNT_EXISTS") then m = "The specified account already exists"
    when d~abbrev("AD_SPN_NOT_UNIQUE") then m = "The operation failed because SPN value provided for addition/modification is not unique forest-wide"
    when d~abbrev("AD_UPN_NOT_UNIQUE") then m = "The operation failed because UPN value provided for addition/modification is not unique forest-wide"
    when d~abbrev("AD_PASSWORD_RESTRICTION") then m = "The password does not meet the length, complexity, or history requirement of the domain."
    when d~abbrev("AD_MEMBER_IN_GROUP") then m = "The specified account name is already a member of the group"
    when d~abbrev("AD_MEMBER_NOT_IN_GROUP") then m = "The specified account name is not a member of the group"
    when d~abbrev("AD_NO_KDS_KEY") then m = "Key does not exist"
    when d~abbrev("AD_GROUP_NESTING") then m = "A group of this scope cannot have that group as a member"
    when d~abbrev("AD_ACCESS_DENIED") then m = "Access is denied"
    when d~abbrev("AD_READ_ONLY") then m = "A referral was returned from the server"
    when d~abbrev("AD_NOT_ALLOWED_ON_NON_LEAF") then m = "The directory service can perform the requested operation only on a leaf object"
    when d~abbrev("AD_PARENT_DELETED") then m = "The operation could not be performed because the object's parent is either uninstantiated or deleted"
    when d~abbrev("AD_FEATURE_ENABLED") then m = "The optional feature is already enabled: 'Recycle Bin Feature'"
    when d~abbrev("AD_BAD_NAME") then m = "The object name has bad syntax"
    when d~abbrev("AD_PSO_SUBJECT") then m = "Cannot apply a password policy to '" || what || "': only a user or a group can be its subject"
    when d~abbrev("LDAP_CONSTRAINT_VIOLATION") then m = "A value for the attribute was not in the acceptable range of values"
    when d~abbrev("AD_CRITICAL_OBJECT") then m = "Cannot perform this operation on built-in accounts"
    when d~abbrev("AD_RID_POOL_EXHAUSTED") then m = "The directory service was unable to allocate a relative identifier."
    when d~abbrev("LDAP_NO_SUCH_MEMBER") then m = "Cannot find an object with identity: '" || what || "'"
    when c = "LDAP_RESULT_50" then m = "Insufficient access rights to perform the operation"
    when c = "LDAP_RESULT_68" then m = "An attempt was made to add an object to the directory with a name that is already in use"
    when c = "LDAP_RESULT_32" then m = "Directory object not found"
    when c~pos("CLOSED") > 0 | c~pos("SEND") > 0 | c~pos("NOT_CONNECTED") > 0 then m = "Unable to contact the server. The connection was lost while the command ran; it may or may not have been carried out."
    otherwise m = "The server is unwilling to process the request (" || c d || ")"
  end
  shell~cmdErr(b, m)
/* one entry as a PowerShell object */
::method shape private
  expose props
  use strict arg shell, e, type, more
  a = e~attributes
  select
    when type = "aduser" then names = "DistinguishedName Enabled GivenName Name ObjectClass ObjectGUID SamAccountName SID Surname UserPrincipalName"
    when type = "adcomputer" then names = "DistinguishedName DNSHostName Enabled Name ObjectClass ObjectGUID SamAccountName SID UserPrincipalName"
    when type = "adserviceaccount" then names = "DistinguishedName Enabled Name ObjectClass ObjectGUID SamAccountName SID UserPrincipalName"
    when type = "adgroup" then names = "DistinguishedName GroupCategory GroupScope Name ObjectClass ObjectGUID SamAccountName SID"
    when type = "adou" then names = "City DistinguishedName LinkedGroupPolicyObjects ManagedBy Name ObjectClass ObjectGUID PostalCode StreetAddress"
    when type = "adprincipal" then names = "DistinguishedName Name ObjectClass ObjectGUID SamAccountName SID"
    when a~has("isDeleted") then names = "Deleted DistinguishedName Name ObjectClass ObjectGUID"
    otherwise names = "DistinguishedName Name ObjectClass ObjectGUID"
  end
  list = names~makeArray(" ")
  if more~hasItem("*") then do
    if type = "aduser" | type = "adcomputer" then list~appendAll(.array~of("LockedOut", "PasswordNeverExpires", "PasswordLastSet"))
    list~append("ProtectedFromAccidentalDeletion")
    do k over a~names
      hit = .nil
      do p over props~allIndexes~sort
        if props[p][2]~caselessEquals(k), hit == .nil then if wordpos(props[p][1], "Enabled LockedOut PasswordNeverExpires PasswordLastSet LastLogonDate AccountExpirationDate PasswordExpired Created Modified GroupScope GroupCategory") = 0 then hit = props[p][1]
      end
      if hit == .nil then hit = .AdSchema~spelled(k)
      list~append(hit)
    end
  end
  else list~appendAll(more)
  o = .PsObj~new(type)
  /* sorted, as Get-AD... shows them */
  done = .directory~new
  do n over list; done[n~lower] = n; end
  do low over done~allIndexes~sort; o~set(done[low], self~value(a, done[low])); end
  return o
::method value private
  expose props
  use strict arg a, name
  low = name~lower
  ldap = name; if props~hasIndex(low) then ldap = props[low][2]
  got = a~get(ldap)
  uac = a~first("userAccountControl")
  select
    when low = "objectclass" then return got[got~items]
    when low = "deleted" | low = "isdeleted" then do; if a~first("isDeleted") = "TRUE" then return .PsTrue; return .PsNull; end
    when low = "enabled" then do; if uac = "" then return .PsNull; return psB(uac % 2 // 2 = 0); end
    when low = "passwordneverexpires" then do; if uac = "" then return .PsNull; return psB(uac % 65536 // 2 = 1); end
    when wordpos(low, "trustedfordelegation trustedtoauthfordelegation accountnotdelegated") > 0 then do; if uac = "" then return .PsNull; return psB(uac % word("524288 16777216 1048576", wordpos(low, "trustedfordelegation trustedtoauthfordelegation accountnotdelegated")) // 2 = 1); end
    when low = "lockedout" then return psB(a~first("lockoutTime") <> "")
    when low = "protectedfromaccidentaldeletion" then return psB(got~items > 0)
    when low = "linkedgrouppolicyobjects" then do
      dns = .array~new; do l over .AdPolicy~parseLinks(a~first("gPLink")); dns~append(l["dn"]); end
      return dns
    end
    when wordpos(low, "lastlogondate accountexpirationdate") > 0 then do
      if got~items = 0 then return .PsNull
      if got[1] = 0 | got[1] = .AdSchema~NEVER then return .PsNull
      return .PsDate~new(.AdClock~fromFileTime(got[1]))
    end
    when low = "passwordexpired" then do; if got~items = 0 then return psB(.false); return psB(got[1] <= .AdClock~fileTime(self~client~time)); end
    when low = "passwordlastset" then do
      if got~items = 0 then return .PsNull
      if got[1] = 0 then return .PsNull
      return .PsDate~new(.AdClock~fromFileTime(got[1]))
    end
    when wordpos(low, "created modified whencreated whenchanged") > 0 then do
      parse value got[1] with y 5 m 7 d 9 hh 11 mm 13 ss 15 .
      return .PsDate~of(y, m, d, hh, mm, ss)
    end
    when low = "groupscope" | low = "groupcategory" then do
      if got~items = 0 then return .PsNull
      g = got[1]; if g < 0 then g = g + 4294967296
      if low = "groupcategory" then do; if g >= 2147483648 then return "Security"; return "Distribution"; end
      if g % 8 // 2 = 1 then return "Universal"
      if g % 4 // 2 = 1 then return "DomainLocal"
      return "Global"
    end
    when wordpos(low, "memberof members member serviceprincipalnames msds-allowedtodelegateto principalsallowedtodelegatetoaccount msds-allowedtoactonbehalfofotheridentity msds-groupmsamembership principalsallowedtoretrievemanagedpassword ntsecuritydescriptor") > 0 then return got
    when got~items = 0 then return .PsNull
    when wordpos(low, "badlogoncount badpwdcount useraccountcontrol primarygroupid usnchanged grouptype pwdlastset lastlogontimestamp lastlogon logoncount msds-logontimesyncinterval msds-userpasswordexpirytimecomputed lockouttime accountexpires admincount") > 0 then return .PsN~new(got[1])
    otherwise return got[1]
  end

/* ------------------------------------------------------------ finding */
::method esc
  use strict arg text
  return .LdapFilter~escapeAssertionValue(text)
::method classFilter
  use strict arg type
  select
    when type = "aduser" then return "(objectClass=user)(!(objectClass=computer))"
    when type = "adcomputer" then return "(objectClass=computer)"
    when type = "adserviceaccount" then return "(objectClass=msDS-GroupManagedServiceAccount)"
    when type = "adgroup" then return "(objectClass=group)"
    when type = "adou" then return "(objectClass=organizationalUnit)"
    otherwise return "(objectClass=*)"
  end
/* the entry of one identity: DN, GUID, SID, account name, or an object */
::method entryOf
  expose client
  use strict arg shell, link, who, type = "any", buried = .nil
  if psKind(who) == "null" then shell~perr("Cannot validate argument on parameter 'Identity'. The argument is null. Provide a valid value for the argument, and then try running the command again.")
  if psKind(who) == "obj" then do
    if \who~has("DistinguishedName") then shell~perr("Cannot bind parameter 'Identity'. Cannot convert a" who~type "object to an AD object.")
    if buried \== .nil, who~has("ObjectGUID") then who = who~get("ObjectGUID")
    else who = who~get("DistinguishedName")
  end
  text = shell~str(who); v = self~esc(text)
  f = "(distinguishedName=" || v || ")(objectGUID=" || v || ")(objectSid=" || v || ")"
  if type <> "adou" then f = f || "(sAMAccountName=" || v || ")"
  if type = "adcomputer" | type = "adserviceaccount" | type = "any" then f = f || "(sAMAccountName=" || v || "$)"
  r = link~search(self~base, "SUB", "(&" || self~classFilter(type) || "(|" || f || "))", buried)
  if r~ok then if r~value~items = 1 then return r~value[1]
  if \r~ok then if r~code~abbrev("LDAP_RESULT") = 0 then shell~perr("Unable to contact the server. The connection was lost.")
  shell~perr("Cannot find an object with identity: '" || text || "' under: '" || self~base || "'.")
::method wants private
  expose props
  use strict arg shell, b
  out = .array~new
  if \b["named"]~hasIndex("properties") then return out
  do p over shell~enum(b["named"]["properties"])
    n = shell~str(p)
    if n <> "*" then do
      if props~hasIndex(n~lower) then n = props[n~lower][1]
      else if .AdSchema~writable~lower~wordpos(n~lower) = 0 then shell~perr("One or more properties are invalid." || "0a"x || "Parameter name:" n)
    end
    out~append(n)
  end
  return out
::method find private
  use strict arg shell, link, b, type
  more = self~wants(shell, b); out = .array~new; buried = .nil
  if shell~has(b, "includedeletedobjects") then buried = .array~of(.AdSchema~SHOW_DELETED)
  who = b["named"]~at("identity"); how = .nil
  if who == .nil, b["pos"]~items > 0 then who = b["pos"][1]
  if b["named"]~hasIndex("filter") then how = self~filterText(shell, b["named"]["filter"])
  if b["named"]~hasIndex("ldapfilter") then how = shell~str(b["named"]["ldapfilter"])
  if how == .nil then do
    list = .array~new
    if who \== .nil then list~append(who)
    else if b["input"] \== .nil then list = b["input"]
    if list~items = 0, who == .nil, b["input"] == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Filter.")
    do x over list; out~append(self~shape(shell, self~entryOf(shell, link, x, type, buried), type, more)); end
    return out
  end
  base = self~base; scope = "SUB"
  if b["named"]~hasIndex("searchbase") then do
    base = shell~str(b["named"]["searchbase"]); at = ""; if b["named"]~hasIndex("server") then at = shell~str(b["named"]["server"])
    if base = "", at~right(5) <> ":3268" then shell~perr("An empty SearchBase is only supported while connected to a GlobalCatalog.")
  end
  if b["named"]~hasIndex("searchscope") then do
    s = shell~str(b["named"]["searchscope"])~lower
    select
      when s = "subtree" | s = "2" then nop
      when s = "onelevel" | s = "1" then scope = "ONE"
      when s = "base" | s = "0" then scope = "BASE"
      otherwise shell~perr("Cannot bind parameter 'SearchScope'.")
    end
  end
  r = link~search(base, scope, "(&" || self~classFilter(type) || how || ")", buried)
  if \r~ok then do
    if r~code = "LDAP_RESULT_87" then shell~perr("The search filter cannot be recognized")
    self~sayError(shell, b, r); return out
  end
  most = -1
  if b["named"]~hasIndex("resultsetsize") then if psKind(b["named"]["resultsetsize"]) == "num" then most = b["named"]["resultsetsize"]~v
  do e over r~value
    if most >= 0, out~items >= most then leave
    out~append(self~shape(shell, e, type, more))
  end
  return out
::method DO_GET_ADUSER; use strict arg s, l, b; return self~find(s, l, b, "aduser")
::method DO_GET_ADGROUP; use strict arg s, l, b; return self~find(s, l, b, "adgroup")
::method DO_GET_ADCOMPUTER; use strict arg s, l, b; return self~find(s, l, b, "adcomputer")
::method DO_GET_ADORGANIZATIONALUNIT; use strict arg s, l, b; return self~find(s, l, b, "adou")
::method DO_GET_ADOBJECT; use strict arg s, l, b; return self~find(s, l, b, "adobject")

/* ------------------------------------------------------------ -Filter */
/* a string or a script block to an LDAP filter, by way of one token list:
   id name | op name | val value | ( | ) */
::method filterText private
  use strict arg shell, f
  if psKind(f) == "block" then do
    toks = .array~new
    self~blockTokens(shell, f~stmts, toks)
  end
  else do
    if shell~str(f)~strip == "*" then return "(objectClass=*)"
    toks = self~stringTokens(shell, shell~str(f))
  end
  st = .directory~new; st["t"] = toks; st["i"] = 1
  out = self~orLevel(shell, st)
  if st["i"] <= toks~items then self~badFilter(shell)
  return out
::method badFilter private
  use strict arg shell
  shell~perr("Error parsing query: the filter has a syntax error.")
::method blockTokens private
  use strict arg shell, stmts, toks
  if stmts~items <> 1 then self~badFilter(shell)
  if stmts[1][1] \== "pipe" then self~badFilter(shell)
  e = stmts[1][2][1]
  if e[1] == "expr" then do; self~nodeTokens(shell, e[2], toks); return; end
  if e[2] == "*" then do; toks~append(.array~of("all")); return; end
  toks~append(.array~of("id", e[2]))
  expect = "op"
  do a over e[3]
    if a[1] == "par" then do
      o = a[2]~lower; toks~append(.array~of("op", o))
      if wordpos(o, "and or not") > 0 then expect = "id"
      else expect = "val"
      iterate
    end
    n = a[2]
    if expect == "id" then do
      if n[1] == "paren" then self~nodeTokens(shell, n, toks)
      else toks~append(.array~of("id", n[2]))
      expect = "op"
    end
    else do; toks~append(.array~of("val", shell~eval(n))); expect = "op"; end
  end
::method nodeTokens private
  use strict arg shell, n, toks
  select
    when n[1] == "paren" then do
      toks~append(.array~of("(")); self~blockTokens(shell, n[2], toks); toks~append(.array~of(")"))
    end
    when n[1] == "bin", n[2] == "and" | n[2] == "or" then do
      self~nodeTokens(shell, n[3], toks); toks~append(.array~of("op", n[2])); self~nodeTokens(shell, n[4], toks)
    end
    when n[1] == "bin" then do
      if n[3][1] \== "str" & n[3][1] \== "estr" then self~badFilter(shell)
      toks~append(.array~of("id", shell~eval(n[3]))); toks~append(.array~of("op", n[2])); toks~append(.array~of("val", shell~eval(n[4])))
    end
    when n[1] == "un", n[2] == "not" then do; toks~append(.array~of("op", "not")); self~nodeTokens(shell, n[3], toks); end
    otherwise self~badFilter(shell)
  end
::method stringTokens private
  use strict arg shell, s
  toks = .array~new; i = 1
  do while i <= s~length
    c = s~subChar(i)
    select
      when c == " " | c == "09"x | c == "0a"x | c == "0d"x then i = i + 1
      when c == "(" | c == ")" then do; toks~append(.array~of(c)); i = i + 1; end
      when c == "'" | c == '"' then do
        k = s~pos(c, i + 1)
        do while k > 0
          if s~subChar(k + 1) \== c then leave
          k = s~pos(c, k + 2)
        end
        if k = 0 then self~badFilter(shell)
        toks~append(.array~of("val", s~substr(i + 1, k - i - 1)~changestr(c || c, c))); i = k + 1
      end
      otherwise do
        k = s~verify(" ()'" || '"' || "090a0d"x, "M", i); if k = 0 then k = s~length + 1
        w = s~substr(i, k - i); i = k
        select
          when w~left(1) == "-", .PsParser~isLetter(w~subChar(2)) then toks~append(.array~of("op", w~substr(2)~lower))
          when w~left(1) == "$" then do
            parse var w "$" v "." rest
            x = shell~getVar(v)
            do while rest <> ""; parse var rest m "." rest; x = shell~getMember(x, m); end
            toks~append(.array~of("val", x))
          end
          /* a time in the directory has 18 digits. The parser of machines dev56 keeps nine (REQ-00018689) */
          when w~verify("0123456789") = 0 then toks~append(.array~of("val", .PsN~new(w)))
          when .PsParser~number(w) \== .nil then toks~append(.array~of("val", .PsParser~number(w)))
          otherwise toks~append(.array~of("id", w))
        end
      end
    end
  end
  return toks
/* -and and -or side by side need brackets here: how AD ranks them was not
   checked, so it is refused rather than guessed */
::method orLevel private
  use strict arg shell, st
  parts = .array~of(self~unit(shell, st)); joined = ""
  do forever
    tk = st["t"]~at(st["i"])
    if tk == .nil then leave
    if tk[1] \== "op" then leave
    if tk[2] \== "and" & tk[2] \== "or" then self~badFilter(shell)
    if joined <> "", joined <> tk[2] then shell~nm("a -Filter with -and and -or together and no brackets")
    joined = tk[2]; st["i"] = st["i"] + 1
    parts~append(self~unit(shell, st))
  end
  if joined = "" then return parts[1]
  sign = "&"; if joined = "or" then sign = "|"
  return "(" || sign || parts~makeString("L", "") || ")"
::method unit private
  use strict arg shell, st
  toks = st["t"]; i = st["i"]
  if i > toks~items then self~badFilter(shell)
  tk = toks[i]
  if tk[1] == "all" then do; st["i"] = i + 1; return "(objectClass=*)"; end
  if tk[1] == "op" then if tk[2] == "not" then do; st["i"] = i + 1; return "(!" || self~unit(shell, st) || ")"; end
  if tk[1] == "(" then do
    st["i"] = i + 1; out = self~orLevel(shell, st)
    if st["i"] > toks~items then self~badFilter(shell)
    if toks[st["i"]][1] \== ")" then self~badFilter(shell)
    st["i"] = st["i"] + 1
    return out
  end
  if tk[1] \== "id" | i + 2 > toks~items then self~badFilter(shell)
  if toks[i + 1][1] \== "op" then self~badFilter(shell)
  if toks[i + 2][1] \== "val" then shell~perr("Error parsing query: a value in a filter needs quotes.")
  st["i"] = i + 3
  return self~compareText(shell, tk[2], toks[i + 1][2], toks[i + 2][2])
::method compareText private
  expose props
  use strict arg shell, prop, op, value
  low = prop~lower; ldap = prop
  if props~hasIndex(low) then ldap = props[low][2]
  else if .AdSchema~writable~lower~wordpos(low) = 0 then shell~perr("Searching for the attribute '" || prop || "' is not possible: the attribute is not known.")
  if op~left(1) == "i", wordpos(op~substr(2), "eq ne like notlike") > 0 then op = op~substr(2)
  if wordpos(low, "enabled passwordneverexpires trustedfordelegation trustedtoauthfordelegation accountnotdelegated") > 0 then do
    if op \== "eq" & op \== "ne" then self~badFilter(shell)
    yes = psTruthy(value)
    if psKind(value) == "str" then yes = value~caselessEquals("true")
    if op == "ne" then yes = \yes
    bit = word("2 65536 524288 16777216 1048576", wordpos(low, "enabled passwordneverexpires trustedfordelegation trustedtoauthfordelegation accountnotdelegated"))
    f = "(userAccountControl:" || .AdSchema~BIT_AND || ":=" || bit || ")"
    if (low = "enabled") = yes then return "(!" || f || ")"
    return f
  end
  if wordpos(low, "passwordlastset lastlogondate accountexpirationdate created modified whencreated whenchanged pwdlastset lastlogontimestamp lastlogon accountexpires") > 0 then do
    if op = "like" | op = "notlike" then shell~nm("a -Filter with -"op "on the date" prop)
    number = value; if psKind(value) == "num" then number = value~v
    if wordpos(low, "pwdlastset lastlogontimestamp lastlogon accountexpires") > 0, \value~isA(.PsDate), number~string~datatype("W") then value = number~string      /* the number as it is in the directory */
    else do
      t = self~moment(shell, value, "Filter")
      value = .AdClock~fileTime(t); if wordpos(low, "created modified whencreated whenchanged") > 0 then value = .AdClock~generalized(t)
    end
    /* whoever never expires has the largest number there is, or 0: he is not among those who do */
    if low = "accountexpirationdate" then return "(&" || self~compareText(shell, "accountExpires", op, value) || "(!(accountExpires=0))(!(accountExpires=" || .AdSchema~NEVER || ")))"
  end
  if wordpos(low, "lockedout groupscope groupcategory protectedfromaccidentaldeletion passwordexpired msds-userpasswordexpirytimecomputed") > 0 then shell~nm("a -Filter on" prop)
  if psKind(value) == "obj" then value = self~text(shell, value)
  if value == .nil then shell~nm("this object in a -Filter")
  text = shell~str(value); v = self~esc(text)
  select
    when op == "eq" then return "(" || ldap || "=" || v || ")"
    when op == "ne" then return "(!(" || ldap || "=" || v || "))"
    when op == "like" then return "(" || ldap || "=" || self~esc(text)~changestr("\2a", "*") || ")"
    when op == "notlike" then return "(!(" || ldap || "=" || self~esc(text)~changestr("\2a", "*") || "))"
    when op == "ge" then return "(" || ldap || ">=" || v || ")"
    when op == "le" then return "(" || ldap || "<=" || v || ")"
    when op == "gt" then return "(&(" || ldap || ">=" || v || ")(!(" || ldap || "=" || v || ")))"
    when op == "lt" then return "(&(" || ldap || "<=" || v || ")(!(" || ldap || "=" || v || ")))"
    when op == "recursivematch" then return "(" || ldap || ":" || .AdSchema~IN_CHAIN || ":=" || v || ")"
    otherwise shell~nm("the -Filter operator -" || op)
  end

/* ------------------------------------------------------------ changing */
/* -WhatIf: say it and do nothing. Remove-... asks first; a script cannot
   answer, so it needs -Confirm:$false, as on a real machine */
::method may private
  use strict arg shell, b, verb, dn
  if shell~has(b, "whatif") then do
    shell~print('What if: Performing the operation "' || verb || '" on target "' || dn || '".')
    return .false
  end
  if verb == "Remove" | shell~has(b, "confirm") then do
    c = b["named"]~at("confirm")
    ask = .true; if c \== .nil then ask = psTruthy(c)
    if ask then shell~perr("Windows PowerShell is in NonInteractive mode. Read and Prompt functionality is not available. (This command asks for confirmation; -Confirm:$false answers it.)")
  end
  return .true
::method targets private
  use strict arg shell, link, b, type
  who = shell~p(b, "identity", 1)
  if who == .nil then do
    if b["input"] == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
    list = b["input"]
  end
  else list = .array~of(who)
  out = .array~new
  do x over list; out~append(self~entryOf(shell, link, x, type)); end
  return out
::method mod private
  use strict arg op, name, values
  if \values~isA(.array) then values = .array~of(values)
  return .LdapModification~new(op, name, values)
::method apply private
  use strict arg shell, link, b, dn, mods, what = ""
  if mods~items = 0 then return .true
  r = link~modify(dn, mods)
  if \r~ok then self~sayError(shell, b, r, what)
  return r~ok
::method again private
  use strict arg shell, link, b, dn, type
  if \shell~has(b, "passthru") then return .array~new
  return .array~of(self~shape(shell, self~entryOf(shell, link, dn, type), type, .array~new))
/* the plain attributes among the arguments, as changes */
::method plain private
  expose props
  use strict arg shell, link, b
  mods = .array~new
  do n over b["named"]~allIndexes~sort
    if wordpos(n, "samaccountname userprincipalname givenname surname displayname description department title company office emailaddress employeeid manager") = 0 then iterate
    v = b["named"][n]
    if n = "manager", psKind(v) \== "null" then v = self~entryOf(shell, link, v)~dn
    if psKind(v) == "null" | v == "" then mods~append(.LdapModification~new("REPLACE", props[n][2], .array~new))
    else mods~append(self~mod("REPLACE", props[n][2], shell~str(v)))
  end
  if b["named"]~hasIndex("accountexpirationdate") then do
    v = b["named"]["accountexpirationdate"]; ends = 0; if psKind(v) \== "null" then ends = .AdClock~fileTime(self~moment(shell, v, "AccountExpirationDate"))
    mods~append(self~mod("REPLACE", "accountExpires", ends))
  end
  if b["named"]~hasIndex("serviceprincipalnames") then do
    h = b["named"]["serviceprincipalnames"]; name = "servicePrincipalName"
    if psKind(h) = "null" then mods~append(.LdapModification~new("REPLACE", name, .array~new))
    else if psKind(h) <> "obj" then shell~perr("Cannot bind parameter 'ServicePrincipalNames'. Write @{Add='SERVICE/HOST'}, or Remove, or Replace.")
    else do k over h~keys
      op = wordpos(k~lower, "add remove replace"); if op = 0 then shell~perr("Cannot bind parameter 'ServicePrincipalNames': Add, Remove or Replace, not" k || ".")
      v = .array~new; do x over shell~enum(h~get(k)); v~append(shell~str(x)); end
      mods~append(.LdapModification~new(word("ADD DELETE REPLACE", op), name, v))
    end
  end
  if b["named"]~hasIndex("principalsallowedtodelegatetoaccount") then do
    h = b["named"]["principalsallowedtodelegatetoaccount"]; v = .array~new
    if psKind(h) \== "null" then do x over shell~enum(h); v~append(self~entryOf(shell, link, x)~dn); end
    mods~append(.LdapModification~new("REPLACE", "msDS-AllowedToActOnBehalfOfOtherIdentity", v))
  end
  do n over .array~of("add", "remove", "replace")
    if \b["named"]~hasIndex(n) then iterate; h = b["named"][n]; if psKind(h) <> "obj" then shell~perr("Cannot bind parameter '"n"'. Write @{ATTRIBUTE='VALUE'}.")
    do k over h~keys
      many = wordpos(k~lower, "serviceprincipalname msds-allowedtodelegateto") > 0; if \many then do; if n = "replace" then iterate; shell~nm("-"n "for the attribute" k); end
      v = .array~new; do x over shell~enum(h~get(k)); v~append(shell~str(x)); end
      mods~append(.LdapModification~new(word("ADD DELETE REPLACE", wordpos(n, "add remove replace")), .AdSchema~spelled(k), v))
    end
  end
  if b["named"]~hasIndex("replace") then do
    h = b["named"]["replace"]
    do k over h~keys
      if wordpos(k~lower, "serviceprincipalname msds-allowedtodelegateto") > 0 then iterate
      if .AdSchema~writable~lower~wordpos(k~lower) = 0 | wordpos(k~lower, "member unicodepwd") > 0 then shell~perr("The specified directory service attribute or value does not exist" || "0a"x || "Parameter name:" k)
      mods~append(self~mod("REPLACE", .AdSchema~spelled(k), shell~str(h~get(k))))
    end
  end
  if b["named"]~hasIndex("clear") then do k over shell~enum(b["named"]["clear"])
    mods~append(.LdapModification~new("REPLACE", .AdSchema~spelled(shell~str(k)), .array~new))
  end
  return mods
/* the switches that live in userAccountControl and pwdLastSet */
::method flags private
  use strict arg shell, b, uac
  mods = .array~new; new = uac
  do pair over .array~of("enabled 2 0", "passwordneverexpires 65536 1", "trustedfordelegation 524288 1", "trustedtoauthfordelegation 16777216 1", "accountnotdelegated 1048576 1")
    parse var pair n bit sets
    if \b["named"]~hasIndex(n) then iterate
    want = psTruthy(b["named"][n]) = sets
    has = new % bit // 2 = 1
    if want, \has then new = new + bit
    if \want, has then new = new - bit
  end
  if new <> uac then mods~append(self~mod("REPLACE", "userAccountControl", new))
  if b["named"]~hasIndex("changepasswordatlogon") then do
    v = -1; if psTruthy(b["named"]["changepasswordatlogon"]) then v = 0
    mods~append(self~mod("REPLACE", "pwdLastSet", v))
  end
  return mods
::method secret private
  use strict arg shell, v
  if psKind(v) \== "obj" then shell~perr("Cannot bind parameter 'AccountPassword'. Cannot convert the value of type ""System.String"" to type ""System.Security.SecureString"".")
  if v~type \== "securestring" then shell~perr("Cannot bind parameter 'AccountPassword'. Cannot convert the value to type ""System.Security.SecureString"".")
  return v~get("Hidden")
::method make private
  use strict arg shell, link, b, class, prefix, defaultPath, attrs
  name = shell~p(b, "name", 1)
  if name == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name.")
  name = shell~str(name); path = defaultPath
  if b["named"]~hasIndex("path") then path = shell~str(b["named"]["path"])
  dn = prefix || .LdapDn~escapeValue(name) || "," || path
  if \self~may(shell, b, "New", dn) then return ""
  a = .LdapAttributeSet~new; a~add("objectClass", class)
  do m over self~plain(shell, link, b)
    if m~values~items > 0 then a~put(m~attributeName, m~values[1])
  end
  do k over attrs~allIndexes; a~put(k, attrs[k]); end
  r = link~add(.LdapEntry~new(dn, a))
  if \r~ok then do; self~sayError(shell, b, r); return ""; end
  return dn
::method DO_NEW_ADUSER
  use strict arg shell, link, b
  secret = .nil
  if b["named"]~hasIndex("accountpassword") then secret = self~secret(shell, b["named"]["accountpassword"])
  dn = self~make(shell, link, b, "user", "CN=", "CN=Users," || self~base, .directory~new)
  if dn == "" then return .array~new
  /* The real cmdlet makes the account, then sets the password, then enables
     it. If the password is refused, a disabled account is left behind. */
  if secret \== .nil then if \self~apply(shell, link, b, dn, .array~of(self~mod("REPLACE", "unicodePwd", secret))) then return .array~new
  if \self~apply(shell, link, b, dn, self~flags(shell, b, 514)) then return .array~new
  return self~again(shell, link, b, dn, "aduser")
/* groupType out of -GroupScope and -GroupCategory; what is not given stays */
::method groupBits private
  use strict arg shell, b, scope, old
  if old < 0 then old = old + 4294967296
  secure = old >= 2147483648; n = old // 16
  if scope \== .nil then do
    scope = shell~str(scope)~lower; at = wordpos(scope, "global 1 domainlocal 0 universal 2"); if at = 0 then shell~perr("Cannot bind parameter 'GroupScope'.")
    n = word("2 4 8", (at + 1) % 2)
  end
  if b["named"]~hasIndex("groupcategory") then do
    at = wordpos(shell~str(b["named"]["groupcategory"])~lower, "security 1 distribution 0"); if at = 0 then shell~perr("Cannot bind parameter 'GroupCategory'.")
    secure = at < 3
  end
  if secure then n = n - 2147483648
  return n
::method DO_NEW_ADGROUP
  use strict arg shell, link, b
  scope = shell~p(b, "groupscope", 2)
  if scope == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: GroupScope.")
  n = self~groupBits(shell, b, scope, -2147483646)
  x = .directory~new; x["groupType"] = n
  dn = self~make(shell, link, b, "group", "CN=", "CN=Users," || self~base, x)
  if dn == "" then return .array~new
  return self~again(shell, link, b, dn, "adgroup")
::method DO_NEW_ADCOMPUTER
  use strict arg shell, link, b
  dn = self~make(shell, link, b, "computer", "CN=", "CN=Computers," || self~base, .directory~new)
  if dn == "" then return .array~new
  if b["named"]~hasIndex("enabled") then self~apply(shell, link, b, dn, self~flags(shell, b, 4096))
  return self~again(shell, link, b, dn, "adcomputer")
/* managed service accounts: the directory makes the password, see AdDomain */
::method fetchers private
  use strict arg shell, link, b
  out = .array~new; h = b["named"]["principalsallowedtoretrievemanagedpassword"]
  if psKind(h) \== "null" then do x over shell~enum(h); out~append(self~entryOf(shell, link, x)~dn); end
  return out
::method DO_NEW_ADSERVICEACCOUNT
  use strict arg shell, link, b
  if \b["named"]~hasIndex("dnshostname") then shell~perr("Cannot process command because of one or more missing mandatory parameters: DNSHostName.")
  x = .directory~new; x["dNSHostName"] = shell~str(b["named"]["dnshostname"]); spns = .nil
  if b["named"]~hasIndex("managedpasswordintervalindays") then x["msDS-ManagedPasswordInterval"] = shell~str(b["named"]["managedpasswordintervalindays"])
  /* a new account takes a plain list of names, not @{Add=...} */
  if b["named"]~hasIndex("serviceprincipalnames") then do; spns = .array~new; do s over shell~enum(b["named"]["serviceprincipalnames"]); spns~append(shell~str(s)); end; b["named"]~remove("serviceprincipalnames"); end
  who = .array~new; if b["named"]~hasIndex("principalsallowedtoretrievemanagedpassword") then who = self~fetchers(shell, link, b)
  dn = self~make(shell, link, b, "computer msDS-GroupManagedServiceAccount", "CN=", "CN=Managed Service Accounts," || self~base, x)
  if dn == "" then return .array~new
  mods = .array~new; if who~items > 0 then mods~append(.LdapModification~new("REPLACE", "msDS-GroupMSAMembership", who))
  if spns \== .nil then mods~append(.LdapModification~new("REPLACE", "servicePrincipalName", spns))
  if b["named"]~hasIndex("enabled") then mods~appendAll(self~flags(shell, b, 4096))
  if mods~items > 0 then ignore = self~apply(shell, link, b, dn, mods)
  return self~again(shell, link, b, dn, "adserviceaccount")
::method DO_GET_ADSERVICEACCOUNT; use strict arg s, l, b; return self~find(s, l, b, "adserviceaccount")
::method DO_SET_ADSERVICEACCOUNT; use strict arg s, l, b; return self~change(s, l, b, "adserviceaccount")
::method DO_REMOVE_ADSERVICEACCOUNT; use strict arg s, l, b; return self~drop(s, l, b, "adserviceaccount")
/* the three that work at the machine on which they are typed */
::method fetched private
  expose client
  use strict arg shell, link, b
  if client~post \== .nil then shell~nm("a managed service account on a domain controller")
  return client~managedKey(self~targets(shell, link, b, "adserviceaccount")[1]~attributes~first("sAMAccountName"), .true)~word(1) = "OK"
::method DO_TEST_ADSERVICEACCOUNT
  use strict arg shell, link, b
  if self~fetched(shell, link, b) then return .array~of(psB(.true))
  return .array~of(psB(.false), "WARNING: Test failed for Managed Service Account" shell~str(shell~p(b, "identity", 1)) || ". If standalone Managed Service Account, the account is linked to another computer object in the Active Directory. If group Managed Service Account, either this computer does not have permission to use the group MSA or this computer does not support all the Kerberos encryption types required for the gMSA. See the MSA operational log for more information.")
::method DO_INSTALL_ADSERVICEACCOUNT
  expose client
  use strict arg shell, link, b
  if client~local \== .nil then if client~local~elevated <> "" then shell~perr("Access is denied. To run this cmdlet, start Windows PowerShell with the ""Run as administrator"" option.")
  if \self~fetched(shell, link, b) then shell~perr("Cannot install service account. Error Message: 'An unspecified error has occurred'.")
  return .array~new
::method DO_UNINSTALL_ADSERVICEACCOUNT
  use strict arg shell, link, b
  ignore = self~targets(shell, link, b, "adserviceaccount"); return .array~new        /* nothing is kept on the machine: nothing to take away */
::method DO_ADD_KDSROOTKEY
  expose client
  use strict arg shell, link, b
  if shell~has(b, "effectiveimmediately") = b["named"]~hasIndex("effectivetime") then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  from = client~time + 36000          /* "immediately" still gives the other controllers ten hours to hear of it */
  if b["named"]~hasIndex("effectivetime") then from = self~moment(shell, b["named"]["effectivetime"])
  a = client~askRpc("KDSADD" c2x(client~session~ticket) from); if a == .nil then shell~perr("The RPC server is unavailable")
  parse value a[a~items] with . yes guid; if yes <> "OK" then shell~perr("Access is denied.")
  return .array~of(guid)
/* a date, or a text as PowerShell reads it: month first, or 2026-12-31 23:00 */
::method moment private
  use strict arg shell, v, name = "EffectiveTime"
  if v~isA(.PsDate) then return v~seconds
  t = shell~str(v)~strip; d = .PsDate~parse(t); if d \== .nil then return d~seconds
  shell~perr("Cannot bind parameter '"name"'. Cannot convert value """t""" to type ""System.DateTime"". Error: ""String '"t"' was not recognized as a valid DateTime.""")
::method DO_GET_KDSROOTKEY
  expose client
  use strict arg shell, link, b
  a = client~askRpc("KDSLIST"); if a == .nil then shell~perr("The RPC server is unavailable")
  out = .array~new
  do i = 1 to a~items - 1
    parse value a[i] with guid from made; o = .PsObj~new("custom"); o~set("KeyId", guid); o~set("EffectiveTime", .PsDate~new(from)); o~set("CreationTime", .PsDate~new(made)); o~set("IsFormatValid", psB(.true)); out~append(o)
  end
  return out
::method DO_NEW_ADORGANIZATIONALUNIT
  use strict arg shell, link, b
  x = .directory~new; on = .true
  if b["named"]~hasIndex("protectedfromaccidentaldeletion") then on = psTruthy(b["named"]["protectedfromaccidentaldeletion"])
  if on then x["protectedFromAccidentalDeletion"] = "TRUE"
  dn = self~make(shell, link, b, "organizationalUnit", "OU=", self~base, x)
  if dn == "" then return .array~new
  return self~again(shell, link, b, dn, "adou")
::method change private
  use strict arg shell, link, b, type
  out = .array~new
  do e over self~targets(shell, link, b, type)
    if \self~may(shell, b, "Set", e~dn) then iterate
    mods = self~plain(shell, link, b)
    if e~attributes~has("userAccountControl") then mods~appendAll(self~flags(shell, b, e~attributes~first("userAccountControl")))
    if b["named"]~hasIndex("protectedfromaccidentaldeletion") then do
      if psTruthy(b["named"]["protectedfromaccidentaldeletion"]) then mods~append(self~mod("REPLACE", "protectedFromAccidentalDeletion", "TRUE"))
      else mods~append(.LdapModification~new("REPLACE", "protectedFromAccidentalDeletion", .array~new))
    end
    if type = "adserviceaccount", b["named"]~hasIndex("principalsallowedtoretrievemanagedpassword") then mods~append(.LdapModification~new("REPLACE", "msDS-GroupMSAMembership", self~fetchers(shell, link, b)))
    if type = "adgroup" then do
      old = e~attributes~first("groupType"); scope = .nil; if b["named"]~hasIndex("groupscope") then scope = b["named"]["groupscope"]
      new = self~groupBits(shell, b, scope, old); if new <> old then mods~append(self~mod("REPLACE", "groupType", new))
      if b["named"]~hasIndex("managedby") then do
        who = b["named"]["managedby"]
        if psKind(who) == "null" then mods~append(.LdapModification~new("REPLACE", "managedBy", .array~new))
        else mods~append(self~mod("REPLACE", "managedBy", self~entryOf(shell, link, who)~dn))
      end
    end
    if self~apply(shell, link, b, e~dn, mods) then out~appendAll(self~again(shell, link, b, e~dn, type))
  end
  return out
::method DO_SET_ADUSER; use strict arg s, l, b; return self~change(s, l, b, "aduser")
::method DO_SET_ADCOMPUTER; use strict arg s, l, b; return self~change(s, l, b, "adcomputer")
::method DO_SET_ADACCOUNTCONTROL; use strict arg s, l, b; return self~change(s, l, b, "any")
::method DO_SET_ADGROUP; use strict arg s, l, b; return self~change(s, l, b, "adgroup")
::method DO_SET_ADORGANIZATIONALUNIT; use strict arg s, l, b; return self~change(s, l, b, "adou")
::method DO_SET_ADOBJECT; use strict arg s, l, b; return self~change(s, l, b, "adobject")
::method switch private
  use strict arg shell, link, b, on
  do e over self~targets(shell, link, b, "any")
    if \self~may(shell, b, "Set", e~dn) then iterate
    uac = e~attributes~first("userAccountControl")
    if uac = "" then shell~perr("Cannot find an object with identity: '" || e~dn || "' under: '" || self~base || "'.")
    if (uac % 2 // 2 = 0) = on then iterate
    if on then new = uac - 2
    else new = uac + 2
    self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "userAccountControl", new)))
  end
  return .array~new
::method DO_ENABLE_ADACCOUNT; use strict arg s, l, b; return self~switch(s, l, b, .true)
::method DO_DISABLE_ADACCOUNT; use strict arg s, l, b; return self~switch(s, l, b, .false)
::method DO_UNLOCK_ADACCOUNT
  use strict arg shell, link, b
  do e over self~targets(shell, link, b, "any")
    if self~may(shell, b, "Set", e~dn) then self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "lockoutTime", 0)))
  end
  return .array~new
::method DO_SET_ADACCOUNTPASSWORD
  use strict arg shell, link, b
  if \shell~has(b, "reset") then return self~ownPassword(shell, link, b)
  if \b["named"]~hasIndex("newpassword") then shell~perr("Cannot process command because of one or more missing mandatory parameters: NewPassword.")
  secret = self~secret(shell, b["named"]["newpassword"])
  do e over self~targets(shell, link, b, "any")
    if self~may(shell, b, "Set-ADAccountPassword", e~dn) then self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "unicodePwd", secret)))
  end
  return .array~new
/* with the old password: a change, as the person makes it. It needs no
   rights, and here the history and the least age count */
::method ownPassword private
  expose client
  use strict arg shell, link, b
  if \b["named"]~hasIndex("oldpassword") | \b["named"]~hasIndex("newpassword") then shell~perr("Windows PowerShell is in NonInteractive mode. Read and Prompt functionality is not available. (This command asks for the passwords; give -OldPassword and -NewPassword, or -Reset.)")
  old = self~secret(shell, b["named"]["oldpassword"]); new = self~secret(shell, b["named"]["newpassword"])
  server = ""; if b["named"]~hasIndex("server") then server = shell~str(b["named"]["server"])
  do e over self~targets(shell, link, b, "any")
    if \self~may(shell, b, "Set-ADAccountPassword", e~dn) then iterate
    code = client~changePassword(e~attributes~first("sAMAccountName"), old, new, server)
    select
      when code = "OK" then iterate
      when wordpos(code, "AGE WEAK HISTORY") > 0 then shell~cmdErr(b, "The password does not meet the length, complexity, or history requirement of the domain.")
      when code = "52e" then shell~cmdErr(b, "The specified network password is not correct")
      otherwise shell~cmdErr(b, .AdClient~changeText(code))
    end
  end
  return .array~new

/* ------------------------------------------------------------ password rules */
/* the arguments as LDAP values; for = "PSO" or "DOMAIN" */
::method ruleMods private
  use strict arg shell, b, for
  n = b["named"]; mods = .array~new
  if n~hasIndex("reversibleencryptionenabled") then if psTruthy(n["reversibleencryptionenabled"]) then shell~nm("-ReversibleEncryptionEnabled $true")
  do row over .array~of("precedence msDS-PasswordSettingsPrecedence -", "minpasswordlength msDS-MinimumPasswordLength minPwdLength", "passwordhistorycount msDS-PasswordHistoryLength pwdHistoryLength", "lockoutthreshold msDS-LockoutThreshold lockoutThreshold")
    parse var row p pso top; if \n~hasIndex(p) then iterate
    name = pso; if for = "DOMAIN" then name = top
    v = shell~str(n[p]); if \v~datatype("W") then shell~perr("Cannot bind parameter '"p"'. Cannot convert value """v""" to type ""System.Int32"".")
    mods~append(self~mod("REPLACE", name, v + 0))
  end
  if n~hasIndex("complexityenabled") then do
    on = psTruthy(n["complexityenabled"])
    if for = "DOMAIN" then mods~append(self~mod("REPLACE", "pwdProperties", (on = 1)~string))
    else mods~append(self~mod("REPLACE", "msDS-PasswordComplexityEnabled", word("FALSE TRUE", 1 + (on = 1))))
  end
  do row over .array~of("minpasswordage msDS-MinimumPasswordAge minPwdAge", "maxpasswordage msDS-MaximumPasswordAge maxPwdAge", "lockoutduration msDS-LockoutDuration lockoutDuration", "lockoutobservationwindow msDS-LockoutObservationWindow lockOutObservationWindow")
    parse var row p pso top; if \n~hasIndex(p) then iterate
    name = pso; if for = "DOMAIN" then name = top
    s = self~seconds(shell, p, n[p])
    if for = "DOMAIN" then do
      if p = "maxpasswordage", s // 86400 > 0 then shell~nm("a MaxPasswordAge that is not in whole days")
      if p = "lockoutduration", s // 60 > 0 then shell~nm("a LockoutDuration that is not in whole minutes")
    end
    v = 0 - s * 10000000
    /* no end: AD writes the smallest number there is */
    if for = "PSO", s = 0, p = "maxpasswordage" | p = "lockoutduration" then v = .AdDomain~FOREVER
    mods~append(self~mod("REPLACE", name, v))
  end
  return mods
::method spanOf private
  use strict arg ticks
  if ticks = .AdDomain~FOREVER | ticks = "" then ticks = 0
  return self~class~span(0 - ticks % 10000000)
::method psoBase private
  return "CN=Password Settings Container,CN=System," || self~base
/* the policies that are meant: by name, DN, GUID or object */
::method psosOf private
  use strict arg shell, link, b
  who = shell~p(b, "identity", 1); list = .array~of(who); out = .array~new
  if who == .nil then do
    if b["input"] == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
    list = b["input"]
  end
  do x over list
    if psKind(x) == "obj" then x = x~get("DistinguishedName")
    text = shell~str(x); v = self~esc(text)
    r = link~search(self~psoBase, "ONE", "(&(objectClass=msDS-PasswordSettings)(|(cn=" || v || ")(distinguishedName=" || v || ")(objectGUID=" || v || ")))")
    n = 0; if r~ok then n = r~value~items
    if n = 0 then shell~perr("Cannot find an object with identity: '" || text || "' under: '" || self~base || "'.")
    out~append(r~value[1])
  end
  return out
::method psoShape private
  use strict arg shell, e
  a = e~attributes; o = .PsObj~new("adpso")
  o~set("AppliesTo", a~get("msDS-PSOAppliesTo")); o~set("ComplexityEnabled", psB(a~first("msDS-PasswordComplexityEnabled") = "TRUE")); o~set("DistinguishedName", e~dn)
  o~set("LockoutDuration", self~spanOf(a~first("msDS-LockoutDuration"))); o~set("LockoutObservationWindow", self~spanOf(a~first("msDS-LockoutObservationWindow")))
  o~set("LockoutThreshold", .PsN~new(a~first("msDS-LockoutThreshold"))); o~set("MaxPasswordAge", self~spanOf(a~first("msDS-MaximumPasswordAge"))); o~set("MinPasswordAge", self~spanOf(a~first("msDS-MinimumPasswordAge")))
  o~set("MinPasswordLength", .PsN~new(a~first("msDS-MinimumPasswordLength"))); o~set("Name", a~first("name")); o~set("ObjectClass", "msDS-PasswordSettings"); o~set("ObjectGUID", a~first("objectGUID"))
  o~set("PasswordHistoryCount", .PsN~new(a~first("msDS-PasswordHistoryLength"))); o~set("Precedence", .PsN~new(a~first("msDS-PasswordSettingsPrecedence"))); o~set("ReversibleEncryptionEnabled", .PsFalse)
  return o
::method DO_NEW_ADFINEGRAINEDPASSWORDPOLICY
  use strict arg shell, link, b
  name = shell~p(b, "name", 1); rank = shell~p(b, "precedence", 2)
  if name == .nil | rank == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name Precedence.")
  b["named"]["precedence"] = rank
  dn = "CN=" || .LdapDn~escapeValue(shell~str(name)) || "," || self~psoBase
  a = .LdapAttributeSet~new; a~add("objectClass", "msDS-PasswordSettings")
  given = "10 7 24 -864000000000 -36288000000000 TRUE 0 -18000000000 -18000000000"
  do k over .AdSchema~ofPso~makeArray(" "); parse var given v given; a~put(k, v); end
  do m over self~ruleMods(shell, b, "PSO"); a~put(m~attributeName, m~values[1]); end
  do m over self~plain(shell, link, b); if m~values~items > 0 then a~put(m~attributeName, m~values[1]); end
  if b["named"]~hasIndex("protectedfromaccidentaldeletion") then if psTruthy(b["named"]["protectedfromaccidentaldeletion"]) then a~put("protectedFromAccidentalDeletion", "TRUE")
  if \self~may(shell, b, "New", dn) then return .array~new
  r = link~add(.LdapEntry~new(dn, a))
  if \r~ok then do; self~sayError(shell, b, r); return .array~new; end
  if \shell~has(b, "passthru") then return .array~new
  return .array~of(self~psoShape(shell, link~search(dn, "BASE")~value[1]))
::method DO_SET_ADFINEGRAINEDPASSWORDPOLICY
  use strict arg shell, link, b
  mods = self~ruleMods(shell, b, "PSO"); mods~appendAll(self~plain(shell, link, b))
  if b["named"]~hasIndex("protectedfromaccidentaldeletion") then do
    v = .array~new; if psTruthy(b["named"]["protectedfromaccidentaldeletion"]) then v = .array~of("TRUE")
    mods~append(.LdapModification~new("REPLACE", "protectedFromAccidentalDeletion", v))
  end
  do e over self~psosOf(shell, link, b)
    if self~may(shell, b, "Set", e~dn) then self~apply(shell, link, b, e~dn, mods)
  end
  return .array~new
::method DO_GET_ADFINEGRAINEDPASSWORDPOLICY
  use strict arg shell, link, b
  out = .array~new
  if b["named"]~hasIndex("filter") then do
    how = self~filterText(shell, b["named"]["filter"])
    r = link~search(self~base, "SUB", "(&(objectClass=msDS-PasswordSettings)" || how || ")")
    if \r~ok then do; self~sayError(shell, b, r); return out; end
    list = r~value
  end
  else list = self~psosOf(shell, link, b)
  do e over list; out~append(self~psoShape(shell, e)); end
  return out
::method DO_REMOVE_ADFINEGRAINEDPASSWORDPOLICY
  use strict arg shell, link, b
  do e over self~psosOf(shell, link, b)
    if \self~may(shell, b, "Remove", e~dn) then iterate
    r = link~delete(e~dn); if \r~ok then self~sayError(shell, b, r)
  end
  return .array~new
::method subjectWork private
  use strict arg shell, link, b, op, verb
  who = shell~p(b, "subjects", 2)
  if who == .nil, b["input"] \== .nil, shell~p(b, "identity", 1) \== .nil then who = b["input"]
  if who == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Subjects.")
  dns = .array~new; do x over shell~enum(who); dns~append(self~entryOf(shell, link, x)~dn); end
  do e over self~psosOf(shell, link, b)
    if self~may(shell, b, verb, e~dn) then self~apply(shell, link, b, e~dn, .array~of(.LdapModification~new(op, "msDS-PSOAppliesTo", dns)), dns[1])
  end
  return .array~new
::method DO_ADD_ADFINEGRAINEDPASSWORDPOLICYSUBJECT; use strict arg s, l, b; return self~subjectWork(s, l, b, "ADD", "Set")
::method DO_REMOVE_ADFINEGRAINEDPASSWORDPOLICYSUBJECT; use strict arg s, l, b; return self~subjectWork(s, l, b, "DELETE", "Remove")
::method DO_GET_ADFINEGRAINEDPASSWORDPOLICYSUBJECT
  use strict arg shell, link, b
  out = .array~new
  do e over self~psosOf(shell, link, b); do dn over e~attributes~get("msDS-PSOAppliesTo")
    out~append(self~shape(shell, self~entryOf(shell, link, dn), "adprincipal", .array~new))
  end; end
  return out
::method DO_GET_ADUSERRESULTANTPASSWORDPOLICY
  use strict arg shell, link, b
  out = .array~new
  do e over self~targets(shell, link, b, "aduser")
    dn = e~attributes~first("msDS-ResultantPSO")
    if dn <> "" then out~append(self~psoShape(shell, link~search(dn, "BASE")~value[1]))
  end
  return out

/* ------------------------------------------------------------ read-only controllers */
/* the entries of the ones that are meant; a writable one is refused */
::method readOnes private
  use strict arg shell, link, b, param = "identity", at = 1
  who = shell~p(b, param, at); if who == .nil then who = b["input"]
  if who == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
  out = .array~new
  do x over shell~enum(who)
    if psKind(x) == "obj" then x = x~get("Name")
    parse value shell~str(x) with name "."; v = self~esc(name)
    r = link~search(self~base, "SUB", "(&(dNSHostName=*)(|(cn="v")(sAMAccountName="v")(distinguishedName="self~esc(shell~str(x))")))"); n = 0; if r~ok then n = r~value~items
    if n = 0 then shell~perr("Cannot find directory server with identity: '" || shell~str(x) || "'.")
    if r~value[1]~attributes~first("msDS-isRODC") <> "TRUE" then shell~perr("The specified domain controller '" || name || "' is not a read-only domain controller.")
    out~append(r~value[1])
  end
  return out
::method namesIn private
  use strict arg shell, link, e, attr
  out = .array~new
  do dn over e~attributes~get(attr); out~append(self~shape(shell, self~entryOf(shell, link, dn), "adprincipal", .array~new)); end
  return out
::method DO_GET_ADDOMAINCONTROLLERPASSWORDREPLICATIONPOLICY
  use strict arg shell, link, b
  if shell~has(b, "allowed") & shell~has(b, "denied") then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  attr = "msDS-RevealOnDemandGroup"; if shell~has(b, "denied") then attr = "msDS-NeverRevealGroup"
  out = .array~new; do e over self~readOnes(shell, link, b); out~appendAll(self~namesIn(shell, link, e, attr)); end
  return out
::method DO_GET_ADDOMAINCONTROLLERPASSWORDREPLICATIONPOLICYUSAGE
  use strict arg shell, link, b
  if shell~has(b, "revealedaccounts") & shell~has(b, "authenticatedaccounts") then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  attr = "msDS-AuthenticatedToAccountList"; if shell~has(b, "revealedaccounts") then attr = "msDS-RevealedList"
  out = .array~new; do e over self~readOnes(shell, link, b); out~appendAll(self~namesIn(shell, link, e, attr)); end
  return out
::method DO_ADD_ADDOMAINCONTROLLERPASSWORDREPLICATIONPOLICY; use strict arg s, l, b; return self~policyWork(s, l, b, "ADD", "Set")
::method DO_REMOVE_ADDOMAINCONTROLLERPASSWORDREPLICATIONPOLICY; use strict arg s, l, b; return self~policyWork(s, l, b, "DELETE", "Remove")
::method policyWork private
  use strict arg shell, link, b, op, verb
  mods = .array~new
  do pair over .array~of("allowedlist msDS-RevealOnDemandGroup", "deniedlist msDS-NeverRevealGroup")
    who = shell~p(b, pair~word(1)); if who == .nil then iterate
    dns = .array~new; do x over shell~enum(who); dns~append(self~entryOf(shell, link, x)~dn); end
    mods~append(.LdapModification~new(op, pair~word(2), dns))
  end
  if mods~items = 0 then shell~perr("Cannot process command because of one or more missing mandatory parameters: AllowedList.")
  if mods~items = 2 then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  do e over self~readOnes(shell, link, b)
    if self~may(shell, b, verb, e~dn) then self~apply(shell, link, b, e~dn, mods, mods[1]~values[1])
  end
  return .array~new
/* Allow, DenyExplicit or DenyImplicit: worked out from the lists and the groups */
::method DO_GET_ADACCOUNTRESULTANTPASSWORDREPLICATIONPOLICY
  use strict arg shell, link, b
  out = .array~new; people = self~targets(shell, link, b, "any")
  if shell~p(b, "domaincontroller", 2) == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: DomainController.")
  rodc = self~readOnes(shell, link, b, "domaincontroller", 2)[1]
  do e over people
    a = self~client~askRpc("KEEPS" c2x(rodc~dn) c2x(e~dn)); if a == .nil then shell~perr("Unable to contact the server.")
    out~append(a[1]~word(3))
  end
  return out

/* ------------------------------------------------------------ sites */
::method siteBase private
  use strict arg kind
  return .AdSites~homeOf(kind, self~configBase)
/* the DN of the domain at the root of the forest, which has the configuration */
::method configBase
  expose client
  at = client~visiting; rows = client~askRpc("DOMAINS"); if rows == .nil then return self~base
  root = ""; mine = at = ""
  do row over rows; if row~word(1) = "END" then iterate; if row~word(4) = "-" then root = row~word(1); if row~word(1) = at then mine = .true; end
  if \mine | root = "" then return self~base
  return "DC=" || root~changestr(".", ",DC=")
/* the entries that are meant: by name, DN, GUID or object */
::method placesOf private
  use strict arg shell, link, b, kind, given = .nil
  class = word("site subnet siteLink", wordpos(kind, "SITE SUBNET SITELINK")); out = .array~new
  if given == .nil, b["named"]~hasIndex("filter") then do
    r = link~search(self~siteBase(kind), "ONE", "(&(objectClass="class")" || self~filterText(shell, b["named"]["filter"]) || ")")
    if \r~ok then do; self~sayError(shell, b, r); return out; end
    return r~value
  end
  who = given; if who == .nil then who = shell~p(b, "identity", 1)
  if who == .nil then do
    if b["input"] == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
    list = b["input"]
  end
  else list = shell~enum(who)
  do x over list
    if psKind(x) == "obj" then x = x~get("DistinguishedName")
    text = shell~str(x); v = self~esc(text)
    r = link~search(self~siteBase(kind), "ONE", "(&(objectClass="class")(|(cn=" || v || ")(distinguishedName=" || v || ")(objectGUID=" || v || ")))")
    n = 0; if r~ok then n = r~value~items
    if n = 0 then shell~perr("Cannot find an object with identity: '" || text || "' under: 'CN=Configuration," || self~configBase || "'.")
    out~append(r~value[1])
  end
  return out
::method placeShape private
  use strict arg e, kind
  a = e~attributes; o = .PsObj~new("adrepl"kind~lower)
  text = a~first("description"); if text = "" then text = .PsNull
  if kind = "SITELINK" then o~set("Cost", .PsN~new(a~first("cost")))
  o~set("Description", text); o~set("DistinguishedName", e~dn)
  if kind = "SUBNET" then do; t = a~first("location"); if t = "" then t = .PsNull; o~set("Location", t); end
  o~set("Name", a~first("name")); o~set("ObjectClass", a~get("objectClass")~lastItem); o~set("ObjectGUID", a~first("objectGUID"))
  if kind = "SUBNET" then do; t = a~first("siteObject"); if t = "" then t = .PsNull; o~set("Site", t); end
  if kind = "SITELINK" then do
    if a~first("options") <> "" then o~set("options", .PsN~new(a~first("options")))
    o~set("ReplicationFrequencyInMinutes", .PsN~new(a~first("replInterval"))); o~set("SitesIncluded", a~get("siteList"))
  end
  return o
/* the attributes that the parameters stand for */
::method placeMods private
  use strict arg shell, link, b, kind, new
  n = b["named"]; mods = .array~new
  do row over .array~of("description description", "location location", "cost cost", "replicationfrequencyinminutes replInterval")
    parse var row p ldap; if \n~hasIndex(p) then iterate
    if psKind(n[p]) == "null" then do; mods~append(.LdapModification~new("REPLACE", ldap, .array~new)); iterate; end
    v = shell~str(n[p])
    if wordpos(p, "cost replicationfrequencyinminutes") > 0, \v~datatype("W") then shell~perr("Cannot bind parameter '"p"'. Cannot convert value """v""" to type ""System.Int32"".")
    if v == "" then mods~append(.LdapModification~new("REPLACE", ldap, .array~new)); else mods~append(self~mod("REPLACE", ldap, v))
  end
  site = .nil; if kind = "SUBNET" then if new then site = shell~p(b, "site", 2); else if n~hasIndex("site") then site = n["site"]
  if site \== .nil then do
    if psKind(site) == "null" then mods~append(.LdapModification~new("REPLACE", "siteObject", .array~new))
    else mods~append(self~mod("REPLACE", "siteObject", self~placesOf(shell, link, b, "SITE", site)[1]~dn))
  end
  sites = .nil; if kind = "SITELINK" then if new then sites = shell~p(b, "sitesincluded", 2); else if n~hasIndex("sitesincluded") then sites = n["sitesincluded"]
  if sites == .nil then return mods
  todo = .array~of(.array~of("REPLACE", sites))
  /* @{Add="X"} and @{Remove="Y"} */
  if psKind(sites) == "obj" then if sites~type = "hashtable" then do
    todo = .array~new
    do k over sites~keys
      if wordpos(k~lower, "add remove replace") = 0 then shell~perr("Cannot bind parameter 'SitesIncluded'. The key '"k"' is not one of Add, Remove, Replace.")
      op = k~upper; if op = "REMOVE" then op = "DELETE"; todo~append(.array~of(op, sites~get(k)))
    end
  end
  do t over todo
    dns = .array~new; do e over self~placesOf(shell, link, b, "SITE", t[2]); dns~append(e~dn); end
    mods~append(.LdapModification~new(t[1], "siteList", dns))
  end
  return mods
::method placeNew private
  use strict arg shell, link, b, kind
  name = shell~p(b, "name", 1)
  if name == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name.")
  name = shell~str(name); if kind = "SUBNET", name~pos(":") > 0 then shell~nm("a subnet of IPv6")
  dn = "CN=" || .LdapDn~escapeValue(name) || "," || self~siteBase(kind)
  a = .LdapAttributeSet~new; a~add("objectClass", word("site subnet siteLink", wordpos(kind, "SITE SUBNET SITELINK")))
  do m over self~placeMods(shell, link, b, kind, .true); do v over m~values; a~add(m~attributeName, v); end; end
  if kind = "SITELINK", \a~has("siteList") then shell~perr("Cannot process command because of one or more missing mandatory parameters: SitesIncluded.")
  if \self~may(shell, b, "New", dn) then return .array~new
  r = link~add(.LdapEntry~new(dn, a)); if \r~ok then self~sayError(shell, b, r)
  return .array~new
::method placeSet private
  use strict arg shell, link, b, kind
  mods = self~placeMods(shell, link, b, kind, .false)
  if kind = "SITELINK" then do
    if b["named"]~hasIndex("replace") then do
      h = b["named"]["replace"]
      do k over h~keys
        if wordpos(k~lower, "options cost replinterval description") = 0 then shell~perr("The specified directory service attribute or value does not exist" || "0a"x || "Parameter name:" k)
        mods~append(self~mod("REPLACE", .AdSchema~spelled(k), shell~str(h~get(k))))
      end
    end
    if b["named"]~hasIndex("clear") then do k over shell~enum(b["named"]["clear"])
      k = shell~str(k); if wordpos(k~lower, "options description") = 0 then shell~perr("The specified directory service attribute or value does not exist" || "0a"x || "Parameter name:" k)
      mods~append(.LdapModification~new("REPLACE", .AdSchema~spelled(k), .array~new))
    end
  end
  do e over self~placesOf(shell, link, b, kind)
    if self~may(shell, b, "Set", e~dn) then self~apply(shell, link, b, e~dn, mods)
  end
  return .array~new
::method placeGet private
  use strict arg shell, link, b, kind
  out = .array~new; do e over self~placesOf(shell, link, b, kind); out~append(self~placeShape(e, kind)); end
  return out
::method placeDrop private
  use strict arg shell, link, b, kind
  do e over self~placesOf(shell, link, b, kind)
    if \self~may(shell, b, "Remove", e~dn) then iterate
    r = link~delete(e~dn); if \r~ok then self~sayError(shell, b, r)
  end
  return .array~new
/* without a name: the site where we are */
::method DO_GET_ADREPLICATIONSITE
  expose client
  use strict arg s, l, b
  if s~p(b, "identity", 1) == .nil, \b["named"]~hasIndex("filter"), b["input"] == .nil then do
    if client~site = "" then s~perr("The specified domain controller could not tell the site of this computer: its address is on no subnet.")
    b["named"]["identity"] = client~site
  end
  return self~placeGet(s, l, b, "SITE")
::method DO_GET_ADREPLICATIONSUBNET; use strict arg s, l, b; return self~placeGet(s, l, b, "SUBNET")
::method DO_GET_ADREPLICATIONSITELINK; use strict arg s, l, b; return self~placeGet(s, l, b, "SITELINK")
::method DO_NEW_ADREPLICATIONSITE; use strict arg s, l, b; return self~placeNew(s, l, b, "SITE")
::method DO_NEW_ADREPLICATIONSUBNET; use strict arg s, l, b; return self~placeNew(s, l, b, "SUBNET")
::method DO_NEW_ADREPLICATIONSITELINK; use strict arg s, l, b; return self~placeNew(s, l, b, "SITELINK")
::method DO_SET_ADREPLICATIONSITE; use strict arg s, l, b; return self~placeSet(s, l, b, "SITE")
::method DO_SET_ADREPLICATIONSUBNET; use strict arg s, l, b; return self~placeSet(s, l, b, "SUBNET")
::method DO_SET_ADREPLICATIONSITELINK; use strict arg s, l, b; return self~placeSet(s, l, b, "SITELINK")
::method DO_REMOVE_ADREPLICATIONSITE; use strict arg s, l, b; return self~placeDrop(s, l, b, "SITE")
::method DO_REMOVE_ADREPLICATIONSUBNET; use strict arg s, l, b; return self~placeDrop(s, l, b, "SUBNET")
::method DO_REMOVE_ADREPLICATIONSITELINK; use strict arg s, l, b; return self~placeDrop(s, l, b, "SITELINK")
/* The real one moves the server object below the other site. The controller
   itself stays where it is, and so does its cable */
::method DO_MOVE_ADDIRECTORYSERVER
  use strict arg shell, link, b
  to = shell~p(b, "site", 2); who = shell~p(b, "identity", 1)
  if to == .nil | (who == .nil & b["input"] == .nil) then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity Site.")
  site = self~placesOf(shell, link, b, "SITE", to)[1]~dn
  list = b["input"]; if who \== .nil then list = shell~enum(who)
  do x over list
    if psKind(x) == "obj" then x = x~get("Name")
    name = shell~str(x); parse var name name "."; top = "CN=Configuration," || self~configBase
    if \self~may(shell, b, "Move", name) then iterate
    r = link~modify(top, .array~of(self~mod("REPLACE", "serverSite", name~translate("_", " ") site)))
    if r~ok then iterate
    if (r~code r~detail)~pos("AD_NO_SERVER") > 0 then shell~perr("Cannot find directory server with identity: '" || name || "'.")
    self~sayError(shell, b, r)
  end
  return .array~new

/* ------------------------------------------------------------ groups */
::method crew private
  use strict arg shell, link, b, op, verb
  g = shell~p(b, "identity", 1); m = shell~p(b, "members", 2)
  if m == .nil, b["input"] \== .nil then m = b["input"]
  if g == .nil | m == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Members.")
  e = self~entryOf(shell, link, g, "adgroup")
  dns = .array~new
  do x over shell~enum(m); dns~append(self~memberName(shell, link, x)); end
  if self~may(shell, b, verb, e~dn) then self~apply(shell, link, b, e~dn, .array~of(.LdapModification~new(op, "member", dns)))
  return .array~new
/* a DN of ours, or <SID=...> for an object that came from another domain */
::method isHere private                       /* does this DN stand in our domain, and not in one below it? */
  use strict arg dn
  low = ","dn~lower; at = low~pos(",dc="); if at = 0 then return .true
  return low~substr(at + 1) = self~base~lower
::method memberName private
  use strict arg shell, link, x
  if psKind(x) == "obj" then if x~has("SID"), x~has("DistinguishedName") then if \x~get("DistinguishedName")~lower~endsWith(","self~base~lower) | self~client~visiting = "" & \self~isHere(x~get("DistinguishedName")) then do
    sam = x~get("SamAccountName"); parse upper value x~get("DistinguishedName") with "DC=" flat ","
    scope = "-"; class = "user"; if x~has("ObjectClass") then class = shell~str(x~get("ObjectClass")); if x~has("GroupScope") then scope = shell~str(x~get("GroupScope"))
    return "<SID=" || x~get("SID") || ";" || flat || "\" || sam || ";" || scope || ";" || class || ";" || c2x(x~get("DistinguishedName")) || ">"
  end
  return self~entryOf(shell, link, x)~dn
::method DO_ADD_ADGROUPMEMBER; use strict arg s, l, b; return self~crew(s, l, b, "ADD", "Set")
::method DO_REMOVE_ADGROUPMEMBER
  use strict arg s, l, b
  if s~has(b, "whatif") then return self~crew(s, l, b, "DELETE", "Set")
  return self~crew(s, l, b, "DELETE", "Remove")
::method DO_GET_ADGROUPMEMBER
  use strict arg shell, link, b
  out = .array~new
  do e over self~targets(shell, link, b, "adgroup")
    dn = self~esc(e~dn); rid = e~attributes~first("objectSid"); rid = rid~substr(rid~lastPos("-") + 1)
    f = "(memberOf=" || dn || ")"
    if shell~has(b, "recursive") then f = "(&(memberOf:" || .AdSchema~IN_CHAIN || ":=" || dn || ")(!(objectClass=group)))"
    r = link~search(self~base, "SUB", "(|" || f || "(primaryGroupID=" || rid || "))")
    if \r~ok then do; self~sayError(shell, b, r); iterate; end
    do m over r~value; out~append(self~shape(shell, m, "adprincipal", .array~new)); end
    /* those of other domains of the forest */
    do dn over e~attributes~get("member")
      if self~isHere(dn) then iterate
      w = self~client~askRpc("WHOIS" c2x(dn)); if w == .nil then iterate; if w[1]~word(2) <> "OK" then iterate
      parse value w[1] with . . sid class hexDn label
      o = .PsObj~new("adprincipal"); o~set("DistinguishedName", x2c(hexDn)); o~set("Name", .AdDomain~parsed(dn)~value~rdns[1]~avas[1]~value); o~set("ObjectClass", class)
      o~set("ObjectGUID", .PsNull); o~set("SamAccountName", label~substr(label~pos("\") + 1)); o~set("SID", sid); out~append(o)
    end
  end
  return out
::method DO_GET_ADPRINCIPALGROUPMEMBERSHIP
  use strict arg shell, link, b
  out = .array~new
  do e over self~targets(shell, link, b, "any")
    f = "(member=" || self~esc(e~dn) || ")"
    if e~attributes~has("primaryGroupID") then do
      s = e~attributes~first("objectSid")
      f = "(|" || f || "(objectSid=" || s~left(s~lastPos("-")) || e~attributes~first("primaryGroupID") || "))"
    end
    r = link~search(self~base, "SUB", "(&(objectClass=group)" || f || ")")
    if \r~ok then do; self~sayError(shell, b, r); iterate; end
    do m over r~value; out~append(self~shape(shell, m, "adgroup", .array~new)); end
  end
  return out

/* one person into several groups, or out of them */
::method joins private
  use strict arg shell, link, b, op, verb
  g = shell~p(b, "memberof", 2); if g == .nil, b["input"] \== .nil then g = shell~p(b, "memberof", 1)
  if g == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: MemberOf.")
  who = shell~p(b, "identity", 1); list = b["input"]; if \b["named"]~hasIndex("identity"), list \== .nil then who = .nil
  if who \== .nil then list = .array~of(who); if list == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
  do x over list
    e = self~entryOf(shell, link, x)
    do y over shell~enum(g)
      to = self~entryOf(shell, link, y, "adgroup")
      if self~may(shell, b, verb, e~dn) then ignore = self~apply(shell, link, b, to~dn, .array~of(.LdapModification~new(op, "member", .array~of(e~dn))))
    end
  end
  return .array~new
::method DO_ADD_ADPRINCIPALGROUPMEMBERSHIP; use strict arg s, l, b; return self~joins(s, l, b, "ADD", "Set")
::method DO_REMOVE_ADPRINCIPALGROUPMEMBERSHIP
  use strict arg s, l, b
  if s~has(b, "whatif") then return self~joins(s, l, b, "DELETE", "Set")
  return self~joins(s, l, b, "DELETE", "Remove")
/* every group that gives him rights, by whatever way: the primary one too. No
   distribution group; and what has a distribution group in between gives none,
   so the way is walked step by step */
::method DO_GET_ADACCOUNTAUTHORIZATIONGROUP
  use strict arg shell, link, b
  out = .array~new
  do e over self~targets(shell, link, b, "any")
    if \e~attributes~has("primaryGroupID") then shell~perr("Cannot find an object with identity: '" || e~dn || "' under: '" || self~base || "'.")
    sid = e~attributes~first("objectSid"); first = "(objectSid=" || sid~left(sid~lastPos("-")) || e~attributes~first("primaryGroupID") || ")"
    todo = .array~of(e~dn); known = .set~new
    do while todo~items > 0
      dn = todo[1]; todo~delete(1)
      r = link~search(self~base, "SUB", "(&(objectClass=group)(|(member=" || self~esc(dn) || ")" || first || "))"); first = ""
      if \r~ok then do; self~sayError(shell, b, r); leave; end
      do g over r~value
        if known~hasIndex(g~dn) then iterate; t = g~attributes~first("groupType"); if t < 0 then t = t + 4294967296; if t < 2147483648 then iterate
        known~put(g~dn); todo~append(g~dn); out~append(self~shape(shell, g, "adgroup", .array~new))
      end
    end
  end
  return out
/* the root of the directory: what a controller says about itself */
::method DO_GET_ADROOTDSE
  use strict arg shell, link, b
  r = link~search("", "BASE"); if \r~ok then do; self~sayError(shell, b, r); return .array~new; end
  a = r~value[1]~attributes; o = .PsObj~new("adrootdse")
  do n over .array~of("configurationNamingContext", "currentTime", "defaultNamingContext", "dnsHostName", "highestCommittedUSN", "namingContexts", "rootDomainNamingContext", "supportedLDAPVersion", "supportedSASLMechanisms")
    if \a~has(n) then iterate; v = a~get(n)
    if n = "currentTime" then do; parse value v[1] with y 5 m 7 d 9 hh 11 mm 13 ss 15 .; v = .PsDate~of(y, m, d, hh, mm, ss); end
    else if n = "highestCommittedUSN" then v = .PsN~new(v[1])
    else if wordpos(n, "namingContexts supportedLDAPVersion supportedSASLMechanisms") = 0 then v = v[1]
    o~set(n, v)
  end
  return .array~of(o)

/* ------------------------------------------------------------ removing */
::method drop private
  use strict arg shell, link, b, type
  do e over self~targets(shell, link, b, type)
    if \self~may(shell, b, "Remove", e~dn) then iterate
    if shell~has(b, "recursive") then do
      r = link~search(e~dn, "SUB")
      if \r~ok then do; self~sayError(shell, b, r); iterate; end
      /* the deepest first; one that is protected stops it there */
      rows = .array~new
      do x over r~value
        if x~dn \== e~dn then rows~append(right(9999 - .LdapDn~parse(x~dn)~value~depth, 4, "0") x~dn)
      end
      halted = .false
      do row over rows~sort while \halted
        r = link~delete(row~substr(6))
        if \r~ok then do; self~sayError(shell, b, r); halted = .true; end
      end
      if halted then iterate
    end
    r = link~delete(e~dn)
    if \r~ok then self~sayError(shell, b, r)
  end
  return .array~new
::method DO_REMOVE_ADUSER; use strict arg s, l, b; return self~drop(s, l, b, "aduser")
::method DO_REMOVE_ADGROUP; use strict arg s, l, b; return self~drop(s, l, b, "adgroup")
::method DO_REMOVE_ADCOMPUTER; use strict arg s, l, b; return self~drop(s, l, b, "adcomputer")
::method DO_REMOVE_ADOBJECT; use strict arg s, l, b; return self~drop(s, l, b, "any")
::method DO_REMOVE_ADORGANIZATIONALUNIT; use strict arg s, l, b; return self~drop(s, l, b, "adou")
::method DO_MOVE_ADOBJECT
  use strict arg shell, link, b
  to = shell~p(b, "targetpath", 2)
  if to == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: TargetPath.")
  if psKind(to) == "obj" then to = to~get("DistinguishedName")
  do e over self~targets(shell, link, b, "any")
    if \self~may(shell, b, "Move", e~dn) then iterate
    r = link~modifyDn(e~dn, .AdDomain~rdnOf(e~dn), shell~str(to))
    if \r~ok then self~sayError(shell, b, r)
  end
  return .array~new
::method DO_RENAME_ADOBJECT
  use strict arg shell, link, b
  new = shell~p(b, "newname", 2)
  if new == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: NewName.")
  do e over self~targets(shell, link, b, "any")
    if \self~may(shell, b, "Rename", e~dn) then iterate
    r = link~modifyDn(e~dn, .AdDomain~rdnOf(e~dn)~left(3) || .LdapDn~escapeValue(shell~str(new)), .LdapDn~parse(e~dn)~value~parentText)
    if \r~ok then self~sayError(shell, b, r)
  end
  return .array~new

/* ------------------------------------------------------------ bringing back */
::method DO_RESTORE_ADOBJECT
  use strict arg shell, link, b
  who = shell~p(b, "identity", 1); list = .array~of(who); out = .array~new
  if who == .nil then do
    if b["input"] == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
    list = b["input"]
  end
  do x over list
    e = self~entryOf(shell, link, x, "any", .array~of(.AdSchema~SHOW_DELETED)); a = e~attributes
    if a~first("isDeleted") <> "TRUE" then do; shell~cmdErr(b, "The object is not deleted: '" || e~dn || "'"); iterate; end
    if a~get("objectClass")~hasItem("groupPolicyContainer") then shell~nm("Restore-ADObject for a policy: its settings in SYSVOL are gone with it; that needs Backup-GPO and Restore-GPO, which")
    to = a~first("lastKnownParent"); if b["named"]~hasIndex("targetpath") then to = shell~str(b["named"]["targetpath"])
    name = a~first("msDS-LastKnownRDN"); if b["named"]~hasIndex("newname") then name = shell~str(b["named"]["newname"])
    if \self~may(shell, b, "Restore", e~dn) then iterate
    dn = .AdDomain~rdnOf(e~dn)~left(3) || .LdapDn~escapeValue(name) || "," || to
    r = link~modify(e~dn, .array~of(.LdapModification~new("DELETE", "isDeleted", .array~new), self~mod("REPLACE", "distinguishedName", dn)))
    if \r~ok then do; self~sayError(shell, b, r); iterate; end
    out~appendAll(self~again(shell, link, b, a~first("objectGUID"), "adobject"))
  end
  return out
::method DO_GET_ADOPTIONALFEATURE
  use strict arg shell, link, b
  who = shell~p(b, "identity", 1)
  if who \== .nil then self~feature(shell, who)
  else do
    if \b["named"]~hasIndex("filter") then shell~perr("Cannot process command because of one or more missing mandatory parameters: Filter.")
    text = shell~str(b["named"]["filter"])~space
    if text \== "*", \text~caselessEquals("name -like ""Recycle Bin Feature"""), \text~caselessEquals("name -eq ""Recycle Bin Feature"""), -
      \text~caselessEquals("name -like 'Recycle Bin Feature'"), \text~caselessEquals("name -eq 'Recycle Bin Feature'") then shell~nm("Get-ADOptionalFeature with this -Filter")
  end
  e = link~search(self~base, "BASE")~value[1]~attributes; on = .array~new; config = self~configOf(link)
  if e~has("msDS-EnabledFeature") then on~append("CN=Partitions," || config)
  o = .PsObj~new("adfeature")
  o~set("DistinguishedName", "CN=Recycle Bin Feature,CN=Optional Features,CN=Directory Service,CN=Windows NT,CN=Services," || config)
  o~set("EnabledScopes", on); o~set("FeatureScope", .array~of("ForestOrConfigurationSet")); o~set("IsDisableable", .PsFalse); o~set("Name", "Recycle Bin Feature")
  return .array~of(o)
/* the configuration hangs below the root of the forest, seen from any domain */
::method configOf private; use strict arg link; return link~search("", "BASE")~value[1]~attributes~first("configurationNamingContext")
::method feature private
  expose client
  use strict arg shell, who
  if psKind(who) == "obj" then who = who~get("Name")
  text = shell~str(who)
  if text~caselessEquals("Recycle Bin Feature") | text~caselessPos("CN=Recycle Bin Feature,") = 1 | text~caselessEquals("766ddcd8-acd0-445e-f3b9-a7f9b6744f2a") then return
  if text~caselessPos("Privileged Access Management") > 0 | text~caselessPos("Database 32k") > 0 then shell~nm("the feature '"text"'")
  shell~perr("Cannot find an object with identity: '"text"' under: 'CN=Optional Features,CN=Directory Service,CN=Windows NT,CN=Services,CN=Configuration," || self~base"'.")
::method DO_ENABLE_ADOPTIONALFEATURE
  expose client
  use strict arg shell, link, b
  who = shell~p(b, "identity", 1); scope = shell~p(b, "scope", 2); target = shell~p(b, "target", 3)
  if who == .nil | scope == .nil | target == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity Scope Target.")
  self~feature(shell, who)
  if \shell~str(scope)~caselessEquals("ForestOrConfigurationSet") then shell~perr("The Recycle Bin Feature has the scope ForestOrConfigurationSet.")
  parse value self~configOf(link) with "," root; root = root~changestr(",DC=", ".")~substr(4)
  if \shell~str(target)~caselessEquals(root) then shell~perr("Cannot find the forest '"shell~str(target)"'.")
  /* it asks, because there is no way back */
  if \shell~has(b, "whatif"), \b["named"]~hasIndex("confirm") then
    shell~perr("Enabling 'Recycle Bin Feature' on '" || root || "' is an irreversible action, and Windows PowerShell is in NonInteractive mode. (This command asks for confirmation; -Confirm:$false answers it.)")
  if \self~may(shell, b, "Enable", "Recycle Bin Feature") then return .array~new
  self~apply(shell, link, b, self~base, .array~of(self~mod("REPLACE", "enableOptionalFeature", "Recycle Bin Feature")))
  return .array~new

/* ------------------------------------------------------------ the rest */
/* the day after which somebody may not sign on any more */
::method DO_SET_ADACCOUNTEXPIRATION
  use strict arg shell, link, b
  at = b["named"]~at("datetime"); span = b["named"]~at("timespan"); if at == .nil, b["pos"]~items > 1 then at = b["pos"][2]
  if (at == .nil) = (span == .nil) then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  if span == .nil then t = self~moment(shell, at, "DateTime"); else t = self~client~time + self~seconds(shell, "TimeSpan", span)
  do e over self~targets(shell, link, b, "any")
    if self~may(shell, b, "Set", e~dn) then ignore = self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "accountExpires", .AdClock~fileTime(t))))
  end
  return .array~new
::method DO_CLEAR_ADACCOUNTEXPIRATION
  use strict arg shell, link, b
  do e over self~targets(shell, link, b, "any")
    if self~may(shell, b, "Set", e~dn) then ignore = self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "accountExpires", 0)))
  end
  return .array~new
/* Inactive is who has not been seen for so long by lastLogonTimestamp, which may
   itself be 14 days too old; and whoever was never seen. Without a time: 15 days.
   Expiring without a time: within 10 days */
::method DO_SEARCH_ADACCOUNT
  use strict arg shell, link, b
  f = ""; now = self~client~time; at = b["named"]~at("datetime"); span = b["named"]~at("timespan"); old = .false; which = 0
  do n over .array~of("accountinactive", "accountexpired", "accountexpiring", "passwordexpired", "accountdisabled", "lockedout", "passwordneverexpires"); which = which + shell~has(b, n); end
  if which <> 1 | (at \== .nil & span \== .nil) then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  timed = shell~has(b, "accountinactive") | shell~has(b, "accountexpiring"); if \timed, at \== .nil | span \== .nil then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  if at \== .nil then at = self~moment(shell, at, "DateTime"); if span \== .nil then span = self~seconds(shell, "TimeSpan", span)
  live = "(!(accountExpires=0))"
  if shell~has(b, "accountinactive") then do
    if at == .nil then do; if span == .nil then span = 1296000; at = now - span; end
    f = "(|(lastLogonTimestamp<=" || .AdClock~fileTime(at) || ")(!(lastLogonTimestamp=*)))"
  end
  if shell~has(b, "accountexpired") then f = "(&(accountExpires<=" || .AdClock~fileTime(now) || ")" || live || ")"
  if shell~has(b, "accountexpiring") then do
    if at == .nil then do; if span == .nil then span = 864000; at = now + span; end
    f = "(&(accountExpires>=" || .AdClock~fileTime(now) || ")(accountExpires<=" || .AdClock~fileTime(at) || ")" || live || ")"
  end
  if shell~has(b, "passwordexpired") then do; f = "(objectClass=*)"; old = .true; end       /* the directory works that out for each one; a filter cannot ask for it */
  if shell~has(b, "accountdisabled") then f = "(userAccountControl:" || .AdSchema~BIT_AND || ":=2)"
  if shell~has(b, "lockedout") then f = "(lockoutTime>=1)"
  if shell~has(b, "passwordneverexpires") then f = "(userAccountControl:" || .AdSchema~BIT_AND || ":=65536)"
  if f = "" then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  c = "(objectClass=user)"
  if shell~has(b, "usersonly") then c = self~classFilter("aduser")
  if shell~has(b, "computersonly") then c = self~classFilter("adcomputer")
  base = self~base; if b["named"]~hasIndex("searchbase") then base = shell~str(b["named"]["searchbase"])
  r = link~search(base, "SUB", "(&" || c || f || ")"); out = .array~new
  if \r~ok then do; self~sayError(shell, b, r); return out; end
  do e over r~value
    if old then do; if \e~attributes~has("msDS-UserPasswordExpiryTimeComputed") then iterate; if e~attributes~first("msDS-UserPasswordExpiryTimeComputed") > .AdClock~fileTime(now) then iterate; end
    out~append(self~shape(shell, e, "aduser", .array~of("LockedOut", "PasswordNeverExpires", "PasswordExpired", "LastLogonDate", "AccountExpirationDate")))
  end
  return out
/* who is the PDC emulator, and who the RID master? */
::method roles private
  expose client
  a = client~askRpc("ROLES")
  if a == .nil then return ""
  return a[1]~subWord(3)
::method DO_MOVE_ADDIRECTORYSERVEROPERATIONMASTERROLE
  expose client
  use strict arg shell, link, b
  to = shell~p(b, "identity", 1); roles = shell~p(b, "operationmasterrole", 2)
  if to == .nil | roles == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity OperationMasterRole.")
  to = shell~str(to); if psKind(roles) \== "arr" then roles = .array~of(roles)
  todo = .array~new
  do r over roles
    r = shell~str(r); at = wordpos(r~lower, "pdcemulator ridmaster infrastructuremaster schemamaster domainnamingmaster 0 1 2 3 4") - 1
    if at < 0 then shell~perr("Cannot bind parameter 'OperationMasterRole'. Cannot convert value """r""" to type ""Microsoft.ActiveDirectory.Management.ADOperationMasterRole"".")
    if at // 5 > 1 then shell~nm("the role" word("PDCEmulator RIDMaster InfrastructureMaster SchemaMaster DomainNamingMaster", at // 5 + 1))
    todo~append(word("fsmoPdc fsmoRid", at // 5 + 1))
  end
  do key over todo
    name = "PDCEmulator"; if key = "fsmoRid" then name = "RIDMaster"
    if \self~may(shell, b, "Move", name "->" to) then iterate
    a = client~askRpc("TAKE" c2x(client~session~ticket) key shell~has(b, "force"), to)
    if a == .nil then shell~perr("Cannot contact the directory server '"to"'.")
    parse value a[1] with . yes why
    if yes = "OK" then iterate
    if why = "ACCESS" then shell~perr("Access is denied")
    if why = "HOLDER" then shell~perr("The current holder of the role" name "cannot be contacted. Only -Force takes a role from a controller that is lost.")
    if why = "READONLY" then shell~perr("The role" name "cannot be moved to '"to"': it is a read-only domain controller.")
    shell~perr("The role" name "was not moved (" || why || ").")
  end
  return .array~new
::method DO_GET_ADDOMAIN
  expose client
  use strict arg shell, link, b
  name = client~dnsName; if client~visiting <> "" then name = client~visiting
  if shell~p(b, "identity", 1) \== .nil then if \shell~str(shell~p(b, "identity", 1))~caselessEquals(name) then shell~nm("Get-ADDomain -Identity of another domain; use -Server")
  children = .array~new; above = .PsNull; root = name; rows = client~askRpc("DOMAINS")
  if rows \== .nil then do row over rows
    if row~word(4) = "-" then if rows~items > 2 then root = row~word(1)
    if row~word(1) = name, row~word(4) <> "-" then above = row~word(4)
    if row~word(4) = name then children~append(row~word(1))
  end
  e = link~search(self~base, "BASE")~value[1]~attributes
  o = .PsObj~new("addomain")
  o~set("ChildDomains", children~sort); o~set("ComputersContainer", "CN=Computers," || self~base)
  o~set("DistinguishedName", self~base); o~set("DNSRoot", name); o~set("DomainSID", e~first("objectSid"))
  every = .PsNull; if e~has("msDS-LogonTimeSyncInterval") then every = self~class~span(e~first("msDS-LogonTimeSyncInterval") * 86400); o~set("LastLogonReplicationInterval", every)
  o~set("Forest", root); o~set("ParentDomain", above); o~set("Name", e~first("name")); o~set("NetBIOSName", e~first("name")~upper)
  parse value self~roles with pdc rid
  if pdc <> "" then do; o~set("PDCEmulator", pdc~lower"."name); o~set("RIDMaster", rid~lower"."name); end
  o~set("UsersContainer", "CN=Users," || self~base)
  return .array~of(o)
/* the domain itself: its DNS name, its short name, its DN or its SID, or what
   Get-ADDomain gives */
::method DO_SET_ADDOMAIN
  expose client
  use strict arg shell, link, b
  who = shell~p(b, "identity", 1); if who == .nil, b["input"] \== .nil then if b["input"]~items > 0 then who = b["input"][1]
  if who == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
  if psKind(who) == "obj" then if who~has("DistinguishedName") then who = who~get("DistinguishedName")
  who = shell~str(who); e = link~search(self~base, "BASE")~value[1]~attributes; name = client~dnsName; if client~visiting <> "" then name = client~visiting
  fits = .false; do x over .array~of(name, e~first("name"), self~base, e~first("objectSid")); if x~caselessEquals(who) then fits = .true; end
  if \fits then shell~perr("Cannot find an object with identity: '" || who || "' under: '" || self~base || "'.")
  mods = self~plain(shell, link, b)
  if b["named"]~hasIndex("lastlogonreplicationinterval") then do
    v = b["named"]["lastlogonreplicationinterval"]; attr = "msDS-LogonTimeSyncInterval"
    if psKind(v) == "null" then mods~append(.LdapModification~new("REPLACE", attr, .array~new))
    else do
      s = self~seconds(shell, "LastLogonReplicationInterval", v)
      if s < 86400 then shell~perr("Cannot validate argument on parameter 'LastLogonReplicationInterval'. It has to be one day or more.")
      if s // 86400 > 0 then shell~nm("a LastLogonReplicationInterval that is not in whole days")
      mods~append(self~mod("REPLACE", attr, s % 86400))
    end
  end
  if self~may(shell, b, "Set", self~base) then ignore = self~apply(shell, link, b, self~base, mods)
  return .array~new
/* spans as .NET writes them: 42.00:00:00, 00:30:00 */
::method span class
  use strict arg s
  d = s % 86400; s = s // 86400
  t = right(s % 3600, 2, 0)":"right(s // 3600 % 60, 2, 0)":"right(s // 60, 2, 0)
  if d > 0 then return d"."t
  return t
::method seconds private
  use strict arg shell, name, v
  v = shell~str(v); t = v; d = 0
  if t~pos(".") > 0 then parse var t d "." t
  else if t~datatype("W") then do; d = t; t = "0:0:0"; end
  parse var t h ":" m ":" s; if s = "" then s = 0
  do x over .array~of(d, h, m, s)
    if x~verify("0123456789") > 0 | x = "" then shell~perr("Cannot bind parameter '"name"'. Cannot convert value """v""" to type ""System.TimeSpan"".")
  end
  return d * 86400 + h * 3600 + m * 60 + s
::method DO_GET_ADDEFAULTDOMAINPASSWORDPOLICY
  use strict arg shell, link, b
  e = link~search(self~base, "BASE")~value[1]~attributes
  o = .PsObj~new("addefaultpolicy")
  o~set("ComplexityEnabled", psB(e~first("pwdProperties") // 2 = 1)); o~set("DistinguishedName", self~base)
  o~set("LockoutDuration", self~class~span(0 - e~first("lockoutDuration") % 10000000)); o~set("LockoutObservationWindow", self~spanOf(e~first("lockOutObservationWindow"))); o~set("LockoutThreshold", .PsN~new(e~first("lockoutThreshold")))
  o~set("MaxPasswordAge", self~class~span(0 - e~first("maxPwdAge") % 10000000)); o~set("MinPasswordAge", self~spanOf(e~first("minPwdAge"))); o~set("MinPasswordLength", .PsN~new(e~first("minPwdLength")))
  o~set("PasswordHistoryCount", .PsN~new(e~first("pwdHistoryLength"))); o~set("ReversibleEncryptionEnabled", .PsFalse)
  return .array~of(o)
::method DO_SET_ADDEFAULTDOMAINPASSWORDPOLICY
  use strict arg shell, link, b
  if shell~p(b, "identity", 1) == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Identity.")
  mods = self~ruleMods(shell, b, "DOMAIN")
  if \self~may(shell, b, "Set", self~base) then return .array~new
  self~apply(shell, link, b, self~base, mods)
  return .array~new
::method DO_GET_ADDOMAINCONTROLLER
  expose client
  use strict arg shell, link, b
  only = ""
  r = link~search(self~base, "SUB", "(|(userAccountControl:" || .AdSchema~BIT_AND || ":=8192)(userAccountControl:" || .AdSchema~BIT_AND || ":=67108864))"); out = .array~new
  if \r~ok then do; self~sayError(shell, b, r); return out; end
  all = .true; if b["named"]~hasIndex("filter") then if psKind(b["named"]["filter"]) == "block" then all = .false; else all = shell~str(b["named"]["filter"]) == "*"
  if b["named"]~hasIndex("filter"), \all then do
    f = b["named"]["filter"]; toks = .array~new
    if psKind(f) == "block" then self~blockTokens(shell, f~stmts, toks); else toks = self~stringTokens(shell, shell~str(f))
    fits = toks~items = 3
    if fits then fits = toks[1][2]~string~caselessEquals("IsReadOnly") & toks[2][2]~string = "eq"
    if fits then only = shell~str(toks[3][2])~lower = "true"
    else if toks~items <> 1 | toks[1][1] \== "all" then shell~nm("Get-ADDomainController -Filter with another condition than IsReadOnly -eq")
  end
  want = shell~p(b, "identity", 1)
  if want == .nil then want = client~controller~word(1)
  want = shell~str(want); held = self~roles
  do e over r~value
    a = e~attributes
    if \b["named"]~hasIndex("filter") then if \a~first("name")~caselessEquals(want) then iterate
    o = .PsObj~new("addc")
    o~set("ComputerObjectDN", e~dn); o~set("Domain", client~dnsName); o~set("Enabled", self~value(a, "Enabled"))
    o~set("HostName", a~first("dNSHostName")); o~set("IsGlobalCatalog", psB(a~first("msDS-isGC") = "TRUE")); o~set("IPv4Address", a~first("ipAddress")); o~set("Name", a~first("name")); o~set("IsReadOnly", psB(a~first("msDS-isRODC") = "TRUE"))
    if only \== "" then if only <> (a~first("msDS-isRODC") = "TRUE") then iterate
    has = .array~new
    if a~first("name")~caselessEquals(held~word(1)) then has~append("PDCEmulator")
    if a~first("name")~caselessEquals(held~word(2)) then has~append("RIDMaster")
    o~set("OperationMasterRoles", has); o~set("Site", a~first("msDS-SiteName"))
    out~append(o)
  end
  byName = .directory~new; do o over out; byName[o~get("Name")] = o; end
  out = .array~new; do n over byName~allIndexes~sort; out~append(byName[n]); end
  if out~items = 0 then shell~perr("Cannot find directory server with identity: '" || want || "'.")
  return out

/* ------------------------------------------------------------ to the eye */
::method text
  use strict arg shell, o
  if o~type = "securestring" then return "System.Security.SecureString"
  if o~type = "addc" then return o~get("Name")
  if o~type~left(2) = "ad", o~has("DistinguishedName") then return o~get("DistinguishedName")
  return .nil
/* the first letters of the types of its objects */
::method family; return "ad"
::method display
  use strict arg shell, o
  if o~type = "securestring" then return "System.Security.SecureString" || "0a"x
  if o~type~left(2) <> self~family then return .nil
  wide = 0
  do k over o~keys; wide = max(wide, k~length); end
  out = "0a"x
  do k over o~keys
    v = o~get(k)
    if psKind(v) == "arr" then do
      t = .array~new; do x over v; t~append(shell~str(x)); end
      v = "{" || t~makeString("L", ", ") || "}"
    end
    else v = shell~str(v)
    out = out || (k~left(wide) ":" v)~strip("T") || "0a"x
  end
  return out || "0a"x

::requires "AdClient.cls"
::requires "AdDomain.cls"
::requires "AdPolicy.cls"
::requires "PsShell.cls"
