/* AdDotNet.cls - .NET programs that ask the directory. A program that the C#
   compiler wrote runs on the Windows machines of the cage, and its calls to
   System.DirectoryServices and System.DirectoryServices.AccountManagement go
   over the virtual network to a controller, with the ticket of whoever is
   signed on.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. Used
   unchanged: the .NET processor (oorexx_asm_machine_dotnet) and the program
   door of the Windows machines (Claude (Fable 5.2)), and the core of
   oorexx_asm_machine (Claude (Opus 5.6)).
     uses  AdDotNet.cls
     adpc  HQPC ... shop.example Folder C:\tools from ./programs.
     HQPC: C:\tools\whois.exe ann Finance
   What these libraries are not asked for here is refused by its name. The
   words of the exceptions are from general knowledge of Windows.
   Library objects are not on the tape of the chip: such a program runs forward
   only, which is how the door runs it. */
.WinProgramDoor~standard = .AdNetDoor
::requires "VirtualAd.cls"
::requires "SteelCageDotNet.cls"
::options digits 45

/* A program was typed. The processor's own door knows nothing of a domain, so
   this one runs the program itself */
::class AdNetDoor public subclass WinDotNetDoor
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::method binary
  use strict arg shell, path, node, words, info
  if \info["dotnet"] | info["library"] then return self~binary:super(shell, path, node, words, info)
  signal on syntax name unread
  program = .CilImage~new(node["data"], path)~read; .AdNetClasses~teach(program)
  signal off syntax
  cpu = .AdNetCpu~new(.DotNetMachines~publishedSet)
  given = ""; if shell~hasMethod("stdin") then if shell~stdin \== .nil then do l over shell~stdin; given = given || l || "0a"x; end
  library = .AdNetLibrary~new(shell, given, words)
  m = .AsmMachine~new(cpu, .PagedMemory~new, library, 1)~load(program); ignore = .DotNetMachines~asRuntime(m)
  status = m~sprint(self~limit); f = m~fault; do x over library~left; x~close; end
  lines = library~output~makeArray
  select
    when status = "EXITED" then shell~exitOf(library~exitCode)
    when status = "RETURNED" then do; n = cpu~resultValue; if n == "" then n = 0; shell~exitOf(n); end
    when status = "STEP_LIMIT" then shell~nm("running" path "to its end: it was stopped after" self~limit "instructions of CIL, which")
    when f~code = "UNHANDLED_EXCEPTION" then do
      parse value f~message with . "throws " what ": " why
      if library~fatal <> "" then why = library~fatal; else why = what":" why
      shell~fail("Unhandled exception." why); shell~exitOf(-532462766)
    end
    otherwise shell~nm("running" path "on the CIL chip:" f~string". This")
  end
  return lines
unread:
  c = condition("O"); why = ""; if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then why = " ("c["ADDITIONAL"][1]~string")"
  shell~nm("running" path": it cannot be read as a .NET assembly"why". This")

/* The chip makes objects of the program's own classes; those of a library are
   made by the library */
::class AdNetCpu public subclass CilCpu
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute bound
::method bind
  use strict arg program
  self~bound = program; self~bind:super(program)
::method op_newobj
  use strict arg i
  o = self~bound~outsideMethods[i~operand]
  if o \== .nil then if self~environment~libraryMakes(o) then do
    args = .array~new(o~paramTypes~items)
    do k = o~paramTypes~items to 1 by -1; args[k] = self~pop; end
    self~push(self~environment~make(o, args)); return
  end
  self~op_newobj:super(i)
/* DBNull.Value, a field of the library that keeps one object */
::method op_ldsfld
  use strict arg i
  f = self~bound~fields[i~operand]
  if f \== .nil then if f~string~pos("System.DBNull::Value") > 0 then do; self~push(self~environment~toChip(self~environment~nothing, "object")); return; end
  self~op_ldsfld:super(i)
/* nobody caught it: the runtime writes the number of the error too */
::method unhandled
  use strict arg e, why = ""
  self~environment~fatal = self~environment~exceptionText(e~v)
  self~unhandled:super(e, why)

/* The classes of the libraries, and what each comes from: so that the chip's
   own casts, "is", "as" and catch know them. */
::class AdNetClasses public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::constant EXCEPTIONS "System.Runtime.InteropServices.ExternalException System.SystemException System.Runtime.InteropServices.COMException System.Runtime.InteropServices.ExternalException System.DirectoryServices.DirectoryServicesCOMException System.Runtime.InteropServices.COMException System.UnauthorizedAccessException System.SystemException System.Reflection.TargetInvocationException System.ApplicationException"
::constant PRINCIPALS "PrincipalServerDownException PasswordException MultipleMatchesException NoMatchingPrincipalException PrincipalExistsException PrincipalOperationException"
::method teach class
  use strict arg program
  t = self~EXCEPTIONS
  do i = 1 to t~words by 2; self~add(program, t~word(i), t~word(i + 1), .false); end
  am = .AdNetLibrary~AM; self~add(program, am"PrincipalException", "System.SystemException", .false)
  do n over self~PRINCIPALS~makeArray(" "); self~add(program, am || n, am"PrincipalException", .false); end
  do x over .AdNetLibrary~extras; e = x~exceptions; do i = 1 to e~words by 2; self~add(program, e~word(i), e~word(i + 1), .false); end; end
  rows = .AdNetThing~chains~makeArray(";"); do x over .AdNetLibrary~extras; rows~appendAll(x~chains~makeArray(";")); end
  do row over rows
    if row = "" then iterate
    w = row~words
    do i = 1 to w; above = "System.Object"; if i < w then above = row~word(i + 1); self~add(program, row~word(i), above, .true); end
  end
  /* the enums of a library: names and numbers; a place of such a type holds an int32 */
  do x over .AdNetLibrary~extras; do row over x~enums~makeArray(";")
    parse var row name rest; if name = "" then iterate
    self~add(program, name, "System.Enum", .false); c = program~classes[name]; c~isValueType = .true; c~enumType = "int32"; c~enumNames = .array~new
    do i = 1 to rest~words by 2; c~enumNames~append(.array~of(rest~word(i), rest~word(i + 1))); end
    /* a reference to a type does not say that it is a value */
    do k over program~types~allIndexes; if wordpos("class", program~types[k]) = 1, program~types[k]~subWord(2) == name then program~types[k] = "valuetype" name; end
    do m over program~methodList; l = m~localTypes; do i = 1 to l~items; if l[i] == "valuetype" name then l[i] = "int32"; end; end
  end; end
::method add class private
  use strict arg program, name, above, disposable
  if program~classes[name] \== .nil then return
  c = .CilClass~new(name); c~parent = above; if disposable then c~interfaces~append("System.IDisposable")
  program~classes[name] = c

/* a number or a truth value as an object */
::class AdNetBox public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute value get
::attribute type get
::method init; expose value type; use strict arg value, type

/* What surrounds the program: Fable's part of the base class library, and in
   front of it the names of the machine and the libraries of the directory */
::class AdNetLibrary public subclass CilConsole
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::constant AM "System.DirectoryServices.AccountManagement."
::constant DS "System.DirectoryServices."
/* more libraries, from another file: see AdNetSql */
::method extras class; expose extras; if \var("extras") then extras = .array~new; return extras
::method teach class; use strict arg x; self~extras~append(x)
::attribute shell get
::attribute client get
::attribute left get                         /* what a program has open: it is closed when the program ends */
::attribute facts get                        /* what an exception of a library knows, by its number */
::attribute nothing get                      /* the one DBNull of this program */
::attribute fatal                            /* an exception that nobody caught, as the runtime writes it */
::method init
  expose shell client facts nothing left
  use strict arg shell, input, words
  self~init:super(input, words); self~fatal = ""; facts = .directory~new; left = .array~new; nothing = .AdNetValue~new("System.DBNull", "")
  client = .nil; m = shell~moduleFor("get-aduser"); if m \== .nil then client = m~client
::method cpuHeap; return self~cpu~heap
::method modelled
  return self~modelled:super || "; System.String::IsNullOrEmpty; the names of System.Environment; of the directory: see the README, 'A .NET program asks the directory'"
/* ---- values: from the chip, and back ---- */
::method fromChip
  use strict arg v
  if v~kind == "R8" | v~kind == "R4" then return cilFloatText(v~v, v~kind~right(1))
  if v~kind \== "O" then return v~v
  if v~v = 0 then return .nil
  ob = self~cpuHeap~object(v~v)
  if ob~type == "string" | ob~text~isA(.AdNetThing) then return ob~text
  if ob~type~left(4) = "box " then do; w = self~cpuHeap~boxed(v~v); if w~kind \== "O" then return .AdNetBox~new(self~fromChip(w), ob~type~substr(5)); end
  if ob~type~right(2) = "[]" then do
    a = .array~new
    do k = 0 to ob~length - 1; a~append(self~fromChip(self~cpuHeap~element(v~v, k))); end
    return a
  end
  return ob~text
::method toChip
  use strict arg x, type
  h = self~cpuHeap
  select
    when type = "void" then return .nil
    when x == .nil then return .CilValue~new("O", 0)
    when x~isA(.AdNetThing) then do
      if x~netType = "System.DBNull" then x = self~nothing
      if x~number = 0 then x~number = h~allocate(.CilObject~new("class" x~netType, 0, x))
      return .CilValue~new("O", x~number)
    end
    when x~isA(.AdNetBox), wordpos(type, "int32 int64 int16 uint8 bool float64") > 0 then return self~raw(x~value, type)
    when x~isA(.AdNetBox) then do
      return .CilValue~new("O", h~newBox(x~type, self~raw(x~value, x~type)))
    end
    when x~isA(.array) then do
      n = h~newArray("object", x~items)
      do k = 1 to x~items; h~setElement(n, k - 1, self~toChip(x[k], "object")); end
      return .CilValue~new("O", n)
    end
    when type = "string" | type = "object" then return .CilValue~new("O", h~newString(x~string))
    otherwise return self~raw(x, type)
  end
::method raw private
  use strict arg x, type
  if type = "int64" then return .CilValue~new("I8", x)
  if type = "float64" then return .CilValue~new("R8", cilFloatParse(x, 8))
  return .CilValue~new("I4", x)
/* an exception of a library: "NAME (0x8007203A)" has a number too */
::method throw
  expose facts
  use strict arg name, why, known = .nil
  parse var name name "(0x" code ")"; name = name~strip; h = self~cpuHeap
  if name = "System.ArgumentNullException" then why = "Value cannot be null. (Parameter '" || why || "')"
  if name = "System.ArgumentOutOfRangeException" then why = "Index was out of range. Must be non-negative and less than the size of the collection. (Parameter '" || why || "')"
  n = h~newObject(name); h~setField(n, "System.Exception::_message", .CilValue~new("O", h~newString(why)))
  if name = "System.UnauthorizedAccessException" then h~setField(n, "System.Exception::_hresult", .CilValue~new("I4", x2d("80070005", 8)))
  if code <> "" then h~setField(n, "System.Exception::_hresult", .CilValue~new("I4", x2d(code, 8)))
  if known \== .nil then facts[n] = known
  self~cpu~raise(.CilValue~new("O", n), why)
::method codeOf
  use strict arg n
  v = self~cpuHeap~field(n, "System.Exception::_hresult", "int32"); return v~v
/* what ToString gives; a COM exception shows its number */
::method exceptionText
  use strict arg n
  t = self~cpuHeap~object(n)~type~substr(7); code = ""
  if self~cpu~bound~isA(t, "System.Runtime.InteropServices.ExternalException") then code = " (0x" || d2x(self~codeOf(n), 8) || ")"
  return t || code":" self~cpu~exceptionMessage(n)
::method shownObject
  use strict arg o, value
  if value~kind == "O", value~v \= 0 then do
    ob = self~cpuHeap~object(value~v)
    if ob~text~isA(.AdNetThing) then return ob~text~n_toString(self, .array~new, o)
    if ob~type~left(6) = "class " then if self~cpu~bound~isA(ob~type~substr(7), "System.Exception") then return self~exceptionText(value~v)
  end
  return self~shownObject:super(o, value)
/* ---- calls ---- */
::method known private
  use strict arg o
  parse value o~name with type "::" member
  if type~abbrev("System.DirectoryServices.") | type~abbrev("System.Security.Principal.") then return .true
  if type = "System.Environment" then return member~left(4) = "get_"
  do x over .AdNetLibrary~extras; if x~owns(type) then return .true; end
  return o~name = "System.String::IsNullOrEmpty"
::method serve
  use strict arg o, args
  if o~instance, args[1]~kind == "O" then if args[1]~v \= 0 then do
    ob = self~cpuHeap~object(args[1]~v)
    if ob~text~isA(.AdNetThing) then return self~toChip(self~ask(ob~text, o, args, 1), o~returnType)
    if o~name = "System.Exception::get_HResult" | o~name = "System.Runtime.InteropServices.ExternalException::get_ErrorCode" then return .CilValue~new("I4", self~codeOf(args[1]~v))
    if self~facts~hasIndex(args[1]~v) then do
      parse value o~name with "::" member
      do e over .AdNetLibrary~extras; x = e~ofException(self, args[1]~v, member); if x \== .nil then do; if x~isA(.AdNetBox), o~returnType <> "object" then x = x~value; return self~toChip(x, o~returnType); end; end
    end
  end
  if self~known(o) then do
    if o~instance then self~refuse(o)
    parse value o~name with type "::" member
    return self~toChip(self~static(type, member, o, args), o~returnType)
  end
  return self~serve:super(o, args)
/* a member of an object: N_ and its name */
::method ask private
  use strict arg thing, o, args, skip
  parse value o~name with "::" member
  name = "N_"member; if member = ".ctor" then name = "N_NEW"
  if \thing~hasMethod(name) then self~refuse(o)
  v = .array~new; do k = 1 + skip to args~items; v~append(self~fromChip(args[k])); end
  return thing~send(name, self, v, o)
/* newobj */
::method libraryMakes
  use strict arg o
  parse value o~name with type "::" .
  do e over .AdNetLibrary~extras; if e~made(type) \== .nil then return .true; end
  return type = self~AM"PrincipalContext" | type = self~DS"DirectoryEntry" | type = self~DS"DirectorySearcher" | type = "System.Security.Principal.WindowsPrincipal"
::method make
  use strict arg o, args
  parse value o~name with type "::"; x = .nil
  do e over .AdNetLibrary~extras while x == .nil; x = e~made(type); end
  select
    when x \== .nil then nop
    when type = self~AM"PrincipalContext" then x = .AdNetContext~new
    when type = self~DS"DirectoryEntry" then x = .AdNetEntry~new
    when type = self~DS"DirectorySearcher" then x = .AdNetSearcher~new
    when type = "System.Security.Principal.WindowsPrincipal" then x = .AdNetRoles~new
    otherwise self~refuse(o)
  end
  ignore = self~ask(x, o, args, 0)
  return self~toChip(x, "object")
::method static private
  use strict arg type, member, o, args
  v = .array~new; do k = 1 to args~items; v~append(self~fromChip(args[k])); end
  env = self~shell~pc~env; s = .nil; if self~client \== .nil then s = self~client~session
  select
    when o~name = "System.String::IsNullOrEmpty" then do; if v[1] == .nil then return 1; return v[1] == ""; end
    when type = "System.Environment" then select
      when member = "get_NewLine" then return "0a"x
      when member = "get_MachineName" then do; if self~client \== .nil then return self~client~computer~upper; return env["COMPUTERNAME"]; end
      when member = "get_UserName" then do; if s \== .nil then return self~flat(s~user)~word(2); return env["USERNAME"]; end
      when member = "get_UserDomainName" then do; if s \== .nil then return self~flat(s~user)~word(1); return self~static(type, "get_MachineName", o, args); end
      otherwise self~refuse(o)
    end
    when type = "System.Security.Principal.WindowsIdentity", member = "GetCurrent", v~items = 0 then return .AdNetIdentity~new
    when type = self~DS"DirectoryEntry", member = "Exists" then return .AdNetEntry~new~there(self, v[1])
    when type~abbrev(self~AM), wordpos(type~substr(self~AM~length + 1), "UserPrincipal GroupPrincipal ComputerPrincipal Principal") > 0 then do
      what = type~substr(self~AM~length + 1)
      if member = "FindByIdentity" then return .AdNetPrincipal~find(self, what, v)
      if o~name = self~AM"UserPrincipal::get_Current" then return .AdNetPrincipal~current(self)
      self~refuse(o)
    end
    otherwise self~refuse(o)
  end
/* who is signed on: DOMAIN name */
::method flat
  use strict arg user
  if user~pos("\") > 0 then do; parse var user d "\" u; return d~upper u; end
  if user~pos("@") > 0 then do; parse var user u "@" d "."; return d~upper u; end
  parse value self~client~dnsName with d "."; return d~upper user
/* ---- the directory ----
   A conversation at port 389: with the ticket of who is signed on, or with a
   name and a password. It gives the link, or throws as Windows does */
::method link
  use strict arg host, user, password, manage = .false, port = 389
  c = self~client; r = "NO-DC"
  if c == .nil then r = "NOT-LOGGED-ON"
  else if user == .nil then r = c~directory(port, host)
  else do
    s = c~reach(port, host)
    if s \== .nil then do
      r = .AdLdapClient~new(s, port)
      if \r~connect~ok then r = "NO-DC"
      else do
        b = r~bind(user, password)
        if \b~ok then do; s~close; if b~code = "LDAP_RESULT_49" then r = "LOGON"; else r = "NO-DC"; end
      end
    end
  end
  if \r~isA(.String) then return r
  if manage, r <> "LOGON" then self~throw(self~AM"PrincipalServerDownException", "The server could not be contacted.")
  select
    when r = "NO-DC" then self~throw("System.Runtime.InteropServices.COMException (0x8007203A)", "The server is not operational.")
    when r = "NOT-LOGGED-ON" | r = "NO-TICKET" then self~throw("System.Runtime.InteropServices.COMException (0x8007054B)", "The specified domain either does not exist or could not be contacted.")
    otherwise self~throw(self~DS"DirectoryServicesCOMException (0x8007052E)", "The user name or password is incorrect.")
  end
/* A controller takes no password on a line that is not sealed, and port 389 is
   not. Windows then goes another way (LDAP over TLS, Kerberos); here that is
   the sealed port that the controllers have */
::method reset
  use strict arg where, dn, secret
  l = self~link(where~host, where~user, where~password, , 9389); r = l~modify(dn, .array~of(.LdapModification~new("REPLACE", "unicodePwd", .array~of(secret)))); l~unbind
  return r
/* one search, and the end of the conversation */
::method search
  use strict arg where, base, scope, filter, manage = .false
  l = self~link(where~host, where~user, where~password, manage)
  if base == .nil then base = "DC=" || self~client~dnsName~changestr(".", ",DC=")
  r = l~search(base, scope, filter); l~unbind
  if r~ok then return r~value
  if r~code = "LDAP_RESULT_87" then self~throw("System.ArgumentException", "The" filter "search filter is invalid.")
  self~failed(r)
::method change
  use strict arg where, dn, mods
  if mods~items = 0 then return
  l = self~link(where~host, where~user, where~password); r = l~modify(dn, mods); l~unbind
  if \r~ok then self~failed(r)
::method failed
  use strict arg r
  d = r~detail; com = self~DS"DirectoryServicesCOMException"
  select
    when r~code = "LDAP_RESULT_50" | d~abbrev("AD_ACCESS_DENIED") then self~throw("System.UnauthorizedAccessException", "Access is denied.")
    when d~abbrev("AD_READ_ONLY") then self~throw(com "(0x8007202B)", "A referral was returned from the server.")
    when r~code = "LDAP_RESULT_32" then self~throw(com "(0x80072030)", "There is no such object on the server.")
    when d~abbrev("AD_PASSWORD_RESTRICTION") | r~code = "LDAP_RESULT_19" then self~throw(com "(0x8007202F)", "A constraint violation occurred.")
    when r~code = "LDAP_RESULT_68" | d~abbrev("AD_ACCOUNT_EXISTS") then self~throw(com "(0x80071392)", "The object already exists.")
    when r~code = "LDAP_RESULT_16" then self~throw(com "(0x8007200A)", "The specified directory service attribute or value does not exist.")
    when r~code~abbrev("LDAP_RESULT") = 0 then self~throw("System.Runtime.InteropServices.COMException (0x8007203A)", "The server is not operational.")
    otherwise self~throw(com "(0x80072035)", "The server is unwilling to process the request.")
  end
/* the value of an attribute as the libraries give it */
::method valueOf
  use strict arg name, text
  low = name~lower
  if wordpos(low, "useraccountcontrol primarygroupid grouptype badpwdcount admincount samaccounttype instancetype logoncount systemflags msds-supportedencryptiontypes minpwdlength pwdhistorylength lockoutthreshold pwdproperties gpoptions flags versionnumber cost replinterval options") > 0, text~datatype("W") then do
    n = text; if n > 2147483647 then n = n - 4294967296
    return .AdNetBox~new(n, "int32")
  end
  if wordpos(text, "TRUE FALSE") > 0 then return .AdNetBox~new(text = "TRUE", "bool")
  if wordpos(low, "pwdlastset lockouttime accountexpires lastlogon lastlogontimestamp badpasswordtime usnchanged usncreated maxpwdage minpwdage lockoutduration lockoutobservationwindow") > 0, text~datatype("W") then return .AdNetBox~new(text, "int64")
  if wordpos(low, "objectsid objectguid whencreated whenchanged ntsecuritydescriptor") > 0 then call fault "NOT_MODELLED", "the value of" name "as an object of .NET (bytes or a DateTime)", "Texts, numbers and truth values are modelled."
  return text
/* a value that a program stores -> text */
::method textFor
  use strict arg x
  if x~isA(.AdNetBox) then do; if x~type = "bool" then return word("FALSE TRUE", x~value + 1); return x~value; end
  if x~isA(.String) then return x
  call fault "NOT_MODELLED", "storing such an object in an attribute", "Texts, numbers and truth values are modelled."

/* ==================================================== objects of a library */
::class AdNetThing public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
/* each class with those that it comes from */
::method chains class
  am = .AdNetLibrary~AM; ds = .AdNetLibrary~DS; c = " System.ComponentModel.Component"
  return am"UserPrincipal" am"AuthenticablePrincipal" am"Principal;" || am"ComputerPrincipal" am"AuthenticablePrincipal" am"Principal;" || am"GroupPrincipal" am"Principal;" || -
    am"PrincipalContext;" || am"PrincipalCollection;" || am"PrincipalSearchResult`1;" || ds"DirectoryEntry" || c";" || ds"DirectorySearcher" || c";" || ds"SearchResultCollection;" || ds"SearchResult;" || -
    ds"PropertyCollection;" || ds"PropertyValueCollection System.Collections.CollectionBase;" || ds"ResultPropertyCollection;" || ds"ResultPropertyValueCollection System.Collections.ReadOnlyCollectionBase;" || -
    "System.Collections.Specialized.StringCollection;System.Collections.IEnumerator;System.Security.Principal.WindowsIdentity;System.Security.Principal.WindowsPrincipal;System.Security.Principal.SecurityIdentifier System.Security.Principal.IdentityReference"
::attribute number                           /* its place in the heap of the program */
::attribute types                            /* its own type first, then those that it also is */
::method init
  use strict arg types
  self~number = 0; self~types = types
::method netType; return self~types~word(1)
::method isNet; use strict arg name; return self~types~wordpos(name) > 0
::method n_toString; use strict arg lib, v, o; return self~netType
::method n_dispose; use strict arg lib, v, o; return .nil
::method n_close; use strict arg lib, v, o; return .nil
/* a type that is a number in C#: refuse what is not one of these */
::method oneOf
  use strict arg value, allowed, what
  if wordpos(value, allowed) = 0 then call fault "NOT_MODELLED", what "with the value" value, "Modelled:" allowed
  return value

/* a value of a type that the processor does not have yet: it can be carried
   and shown. NULL is one of these too */
::class AdNetValue public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute text get
::method init; expose text; use strict arg type, text; self~init:super(type)
::method n_toString; expose text; use strict arg lib, v, o; return text
::method n_equals; expose text; use strict arg lib, v, o; x = v[1]; if \x~isA(.AdNetValue) then return 0; return x~netType == self~netType & x~text == text

/* foreach: the list as it was when the loop began */
::class AdNetWalk public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute list
::attribute at
::method init; use strict arg list; self~init:super("System.Collections.IEnumerator"); self~list = list; self~at = 0
::method n_moveNext; use strict arg lib, v, o; self~at = min(self~at, self~list~items) + 1; return self~at <= self~list~items
::method n_reset; use strict arg lib, v, o; self~at = 0; return .nil
::method n_get_Current
  use strict arg lib, v, o
  if self~at < 1 | self~at > self~list~items then lib~throw("System.InvalidOperationException", "Enumeration has either not started or has already finished.")
  return self~list[self~at]

/* a place to ask: a server or none, and who asks */
::class AdNetPlace public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute host
::attribute user
::attribute password
::method init
  use strict arg types
  self~init:super(types); self~host = ""; self~user = .nil; self~password = ""

/* PrincipalContext(ContextType [, name [, container]] [, user, password]) */
::class AdNetContext public subclass AdNetPlace
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute container
::method init; self~init:super("System.DirectoryServices.AccountManagement.PrincipalContext"); self~container = .nil
::method n_new
  use strict arg lib, v, o
  if v[1] <> 1 then call fault "NOT_MODELLED", "a PrincipalContext that is not ContextType.Domain", "The accounts of a machine are not modelled."
  t = o~paramTypes~toString("L", ",")
  if t~right(14) = ",string,string", v~items > 3 then do; self~user = v[v~items - 1]; self~password = v[v~items]; v = v~section(1, v~items - 2); end
  if v~items > 3 then lib~refuse(o)
  if v~items > 1 then if v[2] \== .nil then self~host = self~hostOf(lib, v[2])
  if v~items > 2 then self~container = v[3]
  /* it reads the head of the directory when it is made */
  l = lib~link(self~host, self~user, self~password, .true); l~unbind; return .nil
::method hostOf private
  use strict arg lib, name
  if lib~client \== .nil then do
    parse value lib~client~dnsName with flat "."
    if name~caselessEquals(lib~client~dnsName) | name~caselessEquals(flat) then return ""
  end
  return name
::method n_validateCredentials
  use strict arg lib, v, o
  c = lib~client; s = c~reach(389, self~host)
  if s == .nil then lib~throw(lib~AM"PrincipalServerDownException", "The server could not be contacted.")
  l = .AdLdapClient~new(s, 389)
  if \l~connect~ok then lib~throw(lib~AM"PrincipalServerDownException", "The server could not be contacted.")
  ok = l~bind(v[1]~string, v[2]~string)~ok; if ok then l~unbind; else s~close
  return ok
::method n_get_ConnectedServer
  use strict arg lib, v, o
  l = lib~link(self~host, self~user, self~password, .true); r = l~search("", "BASE"); l~unbind
  return r~value[1]~attributes~first("dnsHostName")

/* UserPrincipal, GroupPrincipal, ComputerPrincipal */
::class AdNetPrincipal public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute context
::attribute dn
::attribute facts
::attribute news
::attribute crew                             /* of a group: who shall come in and go out, "ADD DN" and "DELETE DN" */
::method find class
  use strict arg lib, what, v
  ctx = v[1]; if ctx == .nil then lib~throw("System.ArgumentNullException", "context")
  who = v[v~items]; how = -1; if v~items = 3 then how = v[2]
  if who == .nil then lib~throw("System.ArgumentNullException", "identityValue")
  esc = .LdapFilter~escapeAssertionValue(who)
  f = .array~of("(sAMAccountName=" || esc || ")", "(name=" || esc || ")", "(userPrincipalName=" || esc || ")", "(distinguishedName=" || esc || ")", "(objectSid=" || esc || ")", "(objectGUID=" || esc || ")")
  if what = "ComputerPrincipal", who~right(1) <> "$" then f[1] = "(|"f[1]"(sAMAccountName=" || esc || "$))"
  if how >= 0 then f = f[how + 1]
  else do
    if who~pos("\") > 0 then f[1] = "(sAMAccountName=" || .LdapFilter~escapeAssertionValue(who~substr(who~lastPos("\") + 1)) || ")"
    f = "(|" || f~makeString("L", "") || ")"
  end
  kind = "(objectClass=group)"
  select
    when what = "UserPrincipal" then kind = "(&(objectClass=user)(!(objectClass=computer)))"
    when what = "ComputerPrincipal" then kind = "(objectClass=computer)"
    when what = "Principal" then kind = "(|(objectClass=user)(objectClass=group))"
    otherwise nop
  end
  r = lib~search(ctx, ctx~container, "SUB", "(&" || kind || f || ")", .true)
  if r~items = 0 then return .nil
  if r~items > 1 then lib~throw(lib~AM"MultipleMatchesException", "Multiple principals contain a matching Identity.")
  return self~new(lib, ctx, r[1])
::method current class
  use strict arg lib
  ctx = .AdNetContext~new
  if lib~client == .nil then lib~throw(lib~AM"PrincipalServerDownException", "The server could not be contacted.")
  if lib~client~session == .nil then call fault "NOT_MODELLED", "UserPrincipal.Current when nobody of a domain is signed on", "The accounts of a machine are not modelled."
  p = self~find(lib, "UserPrincipal", .array~of(ctx, 0, lib~flat(lib~client~session~user)~word(2)))
  if p == .nil then lib~throw(lib~AM"NoMatchingPrincipalException", "No principal matching the specified parameters was found.")
  return p
::method init
  use strict arg lib, ctx, e
  am = lib~AM; c = e~attributes~get("objectClass"); t = am"UserPrincipal" am"AuthenticablePrincipal"
  if c~hasItem("group") then t = am"GroupPrincipal"
  if c~hasItem("computer") then t = am"ComputerPrincipal" am"AuthenticablePrincipal"
  self~init:super(t am"Principal")
  self~context = ctx; self~dn = e~dn; self~facts = e~attributes; self~news = .directory~new; self~crew = .array~new
::method again private
  use strict arg lib
  r = lib~search(self~context, self~dn, "BASE", "(objectClass=*)")
  if r~items > 0 then self~facts = r[1]~attributes
/* the plain texts: the property, and the attribute behind it */
::method unknown
  use strict arg name, args
  a = self~class~attributeOf(name~substr(7))
  if a = "" then raise syntax 97.1 array(self, name)
  v = args[2]
  if name~abbrev("N_GET_") then do
    if self~news~hasIndex(a) then return self~news[a]
    t = self~facts~first(a); if t == "" then return .nil
    return t
  end
  self~news[a] = v[1]; return .nil
::method attributeOf class
  use strict arg p
  at = wordpos(p~upper, "SAMACCOUNTNAME DISPLAYNAME DESCRIPTION USERPRINCIPALNAME EMAILADDRESS GIVENNAME SURNAME VOICETELEPHONENUMBER EMPLOYEEID HOMEDIRECTORY SCRIPTPATH")
  if at = 0 then return ""
  return word("sAMAccountName displayName description userPrincipalName mail givenName sn telephoneNumber employeeID homeDirectory scriptPath", at)
::method hasMethod
  use strict arg name
  if self~hasMethod:super(name) then return .true
  if \name~upper~abbrev("N_GET_"), \name~upper~abbrev("N_SET_") then return .false
  return self~class~attributeOf(name~substr(7)) <> ""
::method n_get_Name; use strict arg lib, v, o; return self~facts~first("name")
::method n_get_DistinguishedName; use strict arg lib, v, o; return self~dn
::method n_get_StructuralObjectClass; use strict arg lib, v, o; c = self~facts~get("objectClass"); return c[c~items]
::method n_get_Context; use strict arg lib, v, o; return self~context
::method n_get_Sid; use strict arg lib, v, o; return .AdNetSid~new(self~facts~first("objectSid"))
::method n_toString; use strict arg lib, v, o; return self~facts~first("name")
/* direct members only, and the primary group: so says the library too */
::method n_isMemberOf
  use strict arg lib, v, o
  g = v[1]; if v~items > 1 then g = self~class~find(lib, "GroupPrincipal", v)
  if g == .nil then lib~throw(lib~AM"NoMatchingPrincipalException", "No principal matching the specified parameters was found.")
  return self~isIn(lib, g)
::method isIn
  use strict arg lib, g
  self~again(lib); if g~dn == "" then return 0
  s = g~facts~first("objectSid"); if self~facts~first("primaryGroupID") = s~substr(s~lastPos("-") + 1) then return 1
  r = lib~search(g~context, g~dn, "BASE", "(member=" || .LdapFilter~escapeAssertionValue(self~dn) || ")")
  return r~items > 0
::method n_isAccountLockedOut
  use strict arg lib, v, o
  self~again(lib); t = self~facts~first("lockoutTime"); return t <> "" & t <> 0
::method n_save
  use strict arg lib, v, o
  mods = .array~new
  do a over self~news~allIndexes~sort
    x = self~news[a]; list = .array~new; if x \== .nil then if x \== "" then list~append(x)
    mods~append(.LdapModification~new("REPLACE", .AdSchema~spelled(a), list))
  end
  do m over self~crew; parse var m op member; mods~append(.LdapModification~new(op, "member", .array~of(member))); end
  lib~change(self~context, self~dn, mods); self~news = .directory~new; self~crew = .array~new; self~again(lib); return .nil
::method n_unlockAccount
  use strict arg lib, v, o
  lib~change(self~context, self~dn, .array~of(.LdapModification~new("REPLACE", "lockoutTime", .array~of(0)))); return .nil
::method n_expirePasswordNow
  use strict arg lib, v, o
  lib~change(self~context, self~dn, .array~of(.LdapModification~new("REPLACE", "pwdLastSet", .array~of(0)))); return .nil
::method n_setPassword
  use strict arg lib, v, o
  r = lib~reset(self~context, self~dn, v[1])
  if r~ok then return .nil
  if r~detail~abbrev("AD_PASSWORD_RESTRICTION") then self~weak(lib)
  lib~failed(r)
::method n_changePassword
  use strict arg lib, v, o
  code = lib~client~changePassword(self~facts~first("sAMAccountName"), v[1], v[2])
  if code = "OK" then return .nil
  if wordpos(code, "AGE WEAK HISTORY") > 0 then self~weak(lib)
  if code = "NO-DC" then lib~throw(lib~AM"PrincipalServerDownException", "The server could not be contacted.")
  if code = "775" then lib~throw(lib~AM"PasswordException", "The referenced account is currently locked out and may not be logged on to.")
  lib~throw(lib~AM"PasswordException", "The specified network password is not correct.")
::method weak private
  use strict arg lib
  lib~throw(lib~AM"PasswordException", "The password does not meet the password policy requirements. Check the minimum password length, password complexity and password history requirements.")
/* the groups of somebody: the direct ones and the primary one, or, for
   GetAuthorizationGroups, all that his ticket would carry */
::method n_getGroups; use strict arg lib, v, o; if v~items > 0 then lib~refuse(o); return self~groups(lib, .false)
::method n_getAuthorizationGroups; use strict arg lib, v, o; return self~groups(lib, .true)
::method groups private
  use strict arg lib, deep
  self~again(lib); me = .LdapFilter~escapeAssertionValue(self~dn); f = "(member=" || me || ")"; if deep then f = "(member:" || .AdSchema~IN_CHAIN || ":=" || me || ")"
  s = self~facts~first("objectSid"); p = self~facts~first("primaryGroupID")
  if p <> "" then f = "(|" || f || "(objectSid=" || s~left(s~lastPos("-")) || p || "))"
  return self~walkable(lib, lib~search(self~context, .nil, "SUB", "(&(objectClass=group)" || f || ")"))
::method walkable private
  use strict arg lib, entries
  byName = .directory~new; do e over entries; byName[e~dn] = e; end
  out = .array~new; do k over byName~allIndexes~sort; out~append(self~class~new(lib, self~context, byName[k])); end
  return .AdNetPrincipals~new(lib, out)
/* GroupPrincipal.GetMembers(recursive) */
::method n_getMembers
  use strict arg lib, v, o
  if \self~isNet(lib~AM"GroupPrincipal") then lib~refuse(o)
  deep = .false; if v~items > 0 then deep = v[1] = 1
  me = .LdapFilter~escapeAssertionValue(self~dn); f = "(memberOf=" || me || ")"; if deep then f = "(&(memberOf:" || .AdSchema~IN_CHAIN || ":=" || me || ")(!(objectClass=group)))"
  s = self~facts~first("objectSid"); f = "(|" || f || "(primaryGroupID=" || s~substr(s~lastPos("-") + 1) || "))"
  return self~walkable(lib, lib~search(self~context, .nil, "SUB", f))
/* of a group: its members */
::method n_get_Members
  use strict arg lib, v, o
  if \self~isNet(lib~AM"GroupPrincipal") then lib~refuse(o)
  return .AdNetMembers~new(lib, self)

/* PrincipalSearchResult<Principal> */
::class AdNetPrincipals public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute list
::method init; use strict arg lib, list; self~init:super(lib~AM"PrincipalSearchResult`1"); self~list = list
::method n_getEnumerator; use strict arg lib, v, o; return .AdNetWalk~new(self~list)

/* GroupPrincipal.Members: what is added or taken away waits for Save */
::class AdNetMembers public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute group
::method init
  use strict arg lib, group
  self~init:super(lib~AM"PrincipalCollection"); self~group = group
::method n_get_Count; use strict arg lib, v, o; n = self~group~facts~get("member")~items; do m over self~group~crew; if m~word(1) = "ADD" then n = n + 1; else n = n - 1; end; return n
::method n_getEnumerator; use strict arg lib, v, o; return self~group~n_getMembers(lib, .array~new, o)~n_getEnumerator(lib, v, o)
::method n_contains; use strict arg lib, v, o; if v~items > 1 then lib~refuse(o); return self~inside(lib, v[1])
::method n_add; use strict arg lib, v, o; return self~work(lib, v, o, "ADD")
::method n_remove; use strict arg lib, v, o; return self~work(lib, v, o, "DELETE")
::method inside private
  use strict arg lib, who
  if self~group~crew~hasItem("ADD" who~dn) then return 1
  if self~group~crew~hasItem("DELETE" who~dn) then return 0
  return who~isIn(lib, self~group)
::method work private
  use strict arg lib, v, o, op
  if v~items > 1 then lib~refuse(o)
  in = self~inside(lib, v[1]); crew = self~group~crew; other = "DELETE"; if op = "DELETE" then other = "ADD"
  if op = "ADD", in then lib~throw(lib~AM"PrincipalExistsException", "The principal already exists in the store.")
  if op = "DELETE", \in then return 0
  if crew~hasItem(other v[1]~dn) then crew~removeItem(other v[1]~dn); else crew~append(op v[1]~dn)
  return 1

::class AdNetSid public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute sid
::method init; use strict arg sid; self~init:super("System.Security.Principal.SecurityIdentifier System.Security.Principal.IdentityReference"); self~sid = sid
::method n_get_Value; use strict arg lib, v, o; return self~sid
::method n_toString; use strict arg lib, v, o; return self~sid

/* WindowsIdentity.GetCurrent() */
::class AdNetIdentity public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::method init; self~init:super("System.Security.Principal.WindowsIdentity")
::method n_get_Name
  use strict arg lib, v, o
  c = lib~client; if c \== .nil then if c~session \== .nil then return lib~flat(c~session~user)~changestr(" ", "\")
  return lib~shell~pc~env["COMPUTERNAME"] || "\" || lib~shell~pc~env["USERNAME"]
::method n_get_IsAuthenticated; use strict arg lib, v, o; return 1

/* new WindowsPrincipal(identity).IsInRole("SHOP\Finance"): from the ticket for
   this machine, so a group that was given after the logon does not count yet */
::class AdNetRoles public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute identity
::method init; self~init:super("System.Security.Principal.WindowsPrincipal")
::method n_new; use strict arg lib, v, o; self~identity = v[1]; return .nil
::method n_get_Identity; use strict arg lib, v, o; return self~identity
::method n_isInRole
  use strict arg lib, v, o
  c = lib~client; if c == .nil then lib~refuse(o)
  if c~session == .nil then return 0
  if c~local == .nil then call fault "NOT_MODELLED", "IsInRole at a domain controller", "It is modelled on the machines of the domain."
  if c~session~network then ids = c~session~ids
  else do; t = c~serviceFor(c~computer, c~dnsName); if t~isA(.array) then c~session~token = t[1]; ids = c~session~token; end
  if ids = "" then call fault "NOT_MODELLED", "the groups of" c~session~user "while no domain controller answers", "They are known once a program has asked for them."
  role = v[1]
  if o~paramTypes[1] <> "string" then do
    p = wordpos(role, "544 545")
    if p = 0 then call fault "NOT_MODELLED", "IsInRole of the built-in role" role, "Administrator and User are modelled."
    role = "BUILTIN\" || word("Administrators Users", p)
  end
  parse value lib~flat("x") with home .
  select
    when role~caselessAbbrev("BUILTIN\") | role~caselessAbbrev(c~computer"\") then do
      n = c~local~nameOf(role~substr(role~pos("\") + 1)); if n = "" then return 0
      return c~local~has(n, ids)
    end
    otherwise id = c~local~idOf(role)
  end
  if id = "" then return 0
  return ids~wordpos(id) > 0

/* DirectoryEntry([path [, user, password [, AuthenticationTypes]]]) */
::class AdNetEntry public subclass AdNetPlace
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute path
::attribute dn
::attribute facts
::attribute news
::method init
  self~init:super("System.DirectoryServices.DirectoryEntry System.ComponentModel.Component"); self~path = ""; self~dn = .nil; self~facts = .nil; self~news = .directory~new
::method n_new
  use strict arg lib, v, o
  if v~items > 0 then if v[1] \== .nil then self~aim(lib, v[1])
  if v~items > 2 then do; if v[2] \== .nil then do; self~user = v[2]; self~password = v[3]~string; end; end
  return .nil
/* LDAP://DC1.shop.example/OU=Finance,DC=shop,DC=example */
::method aim
  use strict arg lib, path
  self~path = path; self~facts = .nil; self~host = ""; self~dn = .nil
  if path = "" then return
  parse var path provider "://" rest
  if provider <> "LDAP" then do
    if provider = "GC" | provider = "WinNT" then call fault "NOT_MODELLED", "the path" path, "LDAP:// is modelled."
    lib~throw("System.Runtime.InteropServices.COMException (0x80005000)", "Unknown error (0x80005000)")
  end
  if rest~pos("=") = 0 | rest~pos("/") > 0, \rest~caselessEquals("RootDSE") then do
    if rest~pos("/") > 0, rest~pos("/") < rest~pos("=") | rest~pos("=") = 0 then parse var rest host "/" rest
    else do; host = rest; rest = ""; end
    parse var host host ":" port; if port <> "" & port <> 389 then call fault "NOT_MODELLED", "the port" port "in" path, "Port 389 is modelled."
    if lib~client \== .nil then if host~caselessEquals(lib~client~dnsName) then host = ""
    self~host = host
  end
  if rest <> "" then self~dn = rest
/* it is read when it is first looked at */
::method read
  use strict arg lib
  if self~facts \== .nil then return
  if self~dn \== .nil then if self~dn~caselessEquals("RootDSE") then do
    l = lib~link(self~host, self~user, self~password); r = l~search("", "BASE"); l~unbind
    if \r~ok then lib~failed(r); self~facts = r~value[1]~attributes; return
  end
  r = lib~search(self, self~dn, "BASE", "(objectClass=*)")
  if r~items = 0 then lib~throw(lib~DS"DirectoryServicesCOMException (0x80072030)", "There is no such object on the server.")
  self~facts = r[1]~attributes; if self~dn == .nil then self~dn = r[1]~dn
::method there
  use strict arg lib, path
  self~aim(lib, path); r = lib~link("", .nil, ""); x = self~dn; if x == .nil then x = "DC=" || lib~client~dnsName~changestr(".", ",DC=")
  a = r~search(x, "BASE", "(objectClass=*)"); r~unbind
  if \a~ok then do; if a~code = "LDAP_RESULT_32" then return 0; lib~failed(a); end
  return a~value~items > 0
::method n_get_Path; use strict arg lib, v, o; return self~path
::method n_set_Path; use strict arg lib, v, o; self~aim(lib, v[1]); return .nil
::method n_get_Name; use strict arg lib, v, o; self~read(lib); parse value self~dn with n ","; return n
::method n_get_SchemaClassName; use strict arg lib, v, o; self~read(lib); c = self~facts~get("objectClass"); return c[c~items]
::method n_get_NativeObject; use strict arg lib, v, o; self~read(lib); return self
::method n_get_Properties; use strict arg lib, v, o; self~read(lib); return .AdNetProperties~new(self)
::method n_get_Parent
  use strict arg lib, v, o
  self~read(lib); p = .AdNetEntry~new; p~user = self~user; p~password = self~password
  parse value self~dn with "," up; h = ""; if self~host <> "" then h = self~host"/"
  p~aim(lib, "LDAP://" || h || up); return p
::method n_refreshCache; use strict arg lib, v, o; if v~items > 0 then lib~refuse(o); self~facts = .nil; self~news = .directory~new; self~read(lib); return .nil
/* what was changed goes to the controller; the rest stays as it is */
::method n_commitChanges
  use strict arg lib, v, o
  if self~news~items = 0 then return .nil
  mods = .array~new
  do k over self~news~allIndexes~sort
    parse value self~news[k][1] with name; now = self~news[k][2]
    if k = "member" then do
      was = self~facts~get("member"); add = .array~new; drop = .array~new
      do x over now; if \was~hasItem(x) then add~append(x); end
      do x over was; if \now~hasItem(x) then drop~append(x); end
      if add~items > 0 then mods~append(.LdapModification~new("ADD", "member", add))
      if drop~items > 0 then mods~append(.LdapModification~new("DELETE", "member", drop))
    end
    else mods~append(.LdapModification~new("REPLACE", name, now))
  end
  lib~change(self, self~dn, mods); self~news = .directory~new; self~facts = .nil; self~read(lib); return .nil
/* Invoke("SetPassword", "secret") */
::method n_invoke
  use strict arg lib, v, o
  self~read(lib); a = v[2]; if a == .nil then a = .array~new
  if v[1]~caselessEquals("SetPassword"), a~items = 1 then do
    if lib~reset(self, self~dn, a[1])~ok then return .nil
  end
  else if v[1]~caselessEquals("ChangePassword"), a~items = 2 then do
    if lib~client~changePassword(self~facts~first("sAMAccountName"), a[1], a[2]) = "OK" then return .nil
  end
  else call fault "NOT_MODELLED", "DirectoryEntry.Invoke of" v[1], "SetPassword and ChangePassword are modelled."
  lib~throw("System.Reflection.TargetInvocationException", "Exception has been thrown by the target of an invocation.")
/* the values of an attribute, with what the program has changed */
::method values
  use strict arg name
  if self~news~hasIndex(name~lower) then return self~news[name~lower][2]
  a = .array~new; a~appendAll(self~facts~get(name)); return a
::method store
  use strict arg name, values
  self~news[name~lower] = .array~of(.AdSchema~spelled(name), values)

::class AdNetProperties public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute entry
::method init; use strict arg entry; self~init:super("System.DirectoryServices.PropertyCollection"); self~entry = entry
::method n_get_Item; use strict arg lib, v, o; return .AdNetValues~new(self~entry, v[1])
::method n_contains; use strict arg lib, v, o; return self~entry~values(v[1])~items > 0

::class AdNetValues public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute entry
::attribute name
::method init
  use strict arg entry, name
  self~init:super("System.DirectoryServices.PropertyValueCollection System.Collections.CollectionBase"); self~entry = entry; self~name = name
::method n_get_PropertyName; use strict arg lib, v, o; return self~name
::method n_get_Count; use strict arg lib, v, o; return self~entry~values(self~name)~items
::method n_getEnumerator; use strict arg lib, v, o; w = .array~new; do x over self~entry~values(self~name); w~append(lib~valueOf(self~name, x)); end; return .AdNetWalk~new(w)
::method n_get_Value
  use strict arg lib, v, o
  a = self~entry~values(self~name)
  if a~items = 0 then return .nil
  if a~items = 1 then return lib~valueOf(self~name, a[1])
  out = .array~new; do x over a; out~append(lib~valueOf(self~name, x)); end; return out
::method n_get_Item
  use strict arg lib, v, o
  a = self~entry~values(self~name)
  if v[1] < 0 | v[1] >= a~items then lib~throw("System.ArgumentOutOfRangeException", "index")
  return lib~valueOf(self~name, a[v[1] + 1])
::method n_set_Value
  use strict arg lib, v, o
  a = .array~new
  if v[1] \== .nil then do; if v[1]~isA(.array) then do x over v[1]; a~append(lib~textFor(x)); end; else a~append(lib~textFor(v[1])); end
  self~entry~store(self~name, a); return .nil
::method n_set_Item
  use strict arg lib, v, o
  a = self~entry~values(self~name)
  if v[1] < 0 | v[1] >= a~items then lib~throw("System.ArgumentOutOfRangeException", "index")
  a[v[1] + 1] = lib~textFor(v[2]); self~entry~store(self~name, a); return .nil
::method n_add; use strict arg lib, v, o; a = self~entry~values(self~name); a~append(lib~textFor(v[1])); self~entry~store(self~name, a); return a~items - 1
::method n_clear; use strict arg lib, v, o; self~entry~store(self~name, .array~new); return .nil
::method n_contains; use strict arg lib, v, o; return self~at(lib, v[1]) > 0
::method n_remove
  use strict arg lib, v, o
  n = self~at(lib, v[1]); if n = 0 then lib~throw("System.ArgumentException", "The value is not in the collection.")
  a = self~entry~values(self~name); a~delete(n); self~entry~store(self~name, a); return .nil
::method at private
  use strict arg lib, x
  t = lib~textFor(x); a = self~entry~values(self~name)
  do i = 1 to a~items; if a[i]~caselessEquals(t) then return i; end
  return 0

/* DirectorySearcher([DirectoryEntry] [, filter]) */
::class AdNetSearcher public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute root
::attribute filter
::attribute scope
::attribute most
::attribute wanted
::method init
  self~init:super("System.DirectoryServices.DirectorySearcher System.ComponentModel.Component")
  self~root = .nil; self~filter = "(objectClass=*)"; self~scope = 2; self~most = 0; self~wanted = .AdNetNames~new
::method n_new
  use strict arg lib, v, o
  do k = 1 to v~items
    select
      when o~paramTypes[k] = "string" then self~n_set_Filter(lib, .array~of(v[k]), o)
      when o~paramTypes[k] = "string[]" then self~wanted~n_addRange(lib, .array~of(v[k]), o)
      when v[k] == .nil then nop
      when v[k]~isA(.AdNetEntry) then self~root = v[k]
      otherwise lib~refuse(o)
    end
  end
  return .nil
::method n_get_Filter; use strict arg lib, v, o; return self~filter
::method n_set_Filter; use strict arg lib, v, o; self~filter = v[1]; if v[1] == .nil then self~filter = "(objectClass=*)"; else if v[1] = "" then self~filter = "(objectClass=*)"; return .nil
::method n_get_SearchRoot; use strict arg lib, v, o; return self~root
::method n_set_SearchRoot; use strict arg lib, v, o; self~root = v[1]; return .nil
::method n_set_SearchScope; use strict arg lib, v, o; self~scope = self~oneOf(v[1], "0 1 2", "SearchScope"); return .nil
::method n_set_SizeLimit; use strict arg lib, v, o; self~most = v[1]; return .nil
::method n_set_PageSize; use strict arg lib, v, o; return .nil
::method n_get_PropertiesToLoad; use strict arg lib, v, o; return self~wanted
::method n_findOne; use strict arg lib, v, o; r = self~run(lib); if r~items = 0 then return .nil; return r[1]
::method n_findAll; use strict arg lib, v, o; return .AdNetResults~new(self~run(lib))
::method run private
  use strict arg lib
  at = self~root; if at == .nil then at = .AdNetEntry~new
  f = self~filter~strip; if f~left(1) <> "(" then f = "("f")"
  r = lib~search(at, at~dn, word("BASE ONE SUB", self~scope + 1), f); out = .array~new
  do e over r
    if self~most > 0, out~items >= self~most then leave
    out~append(.AdNetResult~new(at, e, self~wanted~names))
  end
  return out

/* StringCollection */
::class AdNetNames public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute names
::method init; self~init:super("System.Collections.Specialized.StringCollection"); self~names = .array~new
::method n_add; use strict arg lib, v, o; self~names~append(v[1]); return self~names~items - 1
::method n_addRange; use strict arg lib, v, o; self~names~appendAll(v[1]); return .nil
::method n_clear; use strict arg lib, v, o; self~names~empty; return .nil
::method n_get_Count; use strict arg lib, v, o; return self~names~items

::class AdNetResults public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute list
::method init; use strict arg list; self~init:super("System.DirectoryServices.SearchResultCollection"); self~list = list
::method n_get_Count; use strict arg lib, v, o; return self~list~items
::method n_getEnumerator; use strict arg lib, v, o; return .AdNetWalk~new(self~list)
::method n_get_Item
  use strict arg lib, v, o
  if v[1] < 0 | v[1] >= self~list~items then lib~throw("System.ArgumentOutOfRangeException", "index")
  return self~list[v[1] + 1]

/* One result has only what was asked for: a property that is not in
   PropertiesToLoad is not there */
::class AdNetResult public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute from
::attribute entry
::attribute wanted
::method init
  use strict arg from, entry, wanted
  self~init:super("System.DirectoryServices.SearchResult"); self~from = from; self~entry = entry; self~wanted = wanted
::method n_get_Path; use strict arg lib, v, o; h = ""; if self~from~host <> "" then h = self~from~host"/"; return "LDAP://" || h || self~entry~dn
::method n_getDirectoryEntry
  use strict arg lib, v, o
  e = .AdNetEntry~new; e~user = self~from~user; e~password = self~from~password; e~aim(lib, self~n_get_Path(lib, v, o)); return e
::method n_get_Properties; use strict arg lib, v, o; return .AdNetFound~new(self)
::method values
  use strict arg lib, name
  if name~caselessEquals("adspath") then return .array~of(self~n_get_Path(lib, .array~new, .nil))
  if self~wanted~items > 0 then do; ok = .false; do w over self~wanted; if w~caselessEquals(name) | w = "*" then ok = .true; end; if \ok then return .array~new; end
  return self~entry~attributes~get(name)

::class AdNetFound public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute one
::method init; use strict arg one; self~init:super("System.DirectoryServices.ResultPropertyCollection"); self~one = one
::method n_get_Item; use strict arg lib, v, o; return .AdNetFoundValues~new(v[1], self~one~values(lib, v[1]))
::method n_contains; use strict arg lib, v, o; return self~one~values(lib, v[1])~items > 0

::class AdNetFoundValues public subclass AdNetThing
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute name
::attribute list
::method init
  use strict arg name, list
  self~init:super("System.DirectoryServices.ResultPropertyValueCollection System.Collections.ReadOnlyCollectionBase"); self~name = name; self~list = list
::method n_get_Count; use strict arg lib, v, o; return self~list~items
::method n_get_Item
  use strict arg lib, v, o
  if v[1] < 0 | v[1] >= self~list~items then lib~throw("System.ArgumentOutOfRangeException", "index")
  return lib~valueOf(self~name, self~list[v[1] + 1])
::method n_getEnumerator; use strict arg lib, v, o; w = .array~new; do x over self~list; w~append(lib~valueOf(self~name, x)); end; return .AdNetWalk~new(w)
::method n_contains
  use strict arg lib, v, o
  t = lib~textFor(v[1]); do x over self~list; if x~caselessEquals(t) then return 1; end; return 0
