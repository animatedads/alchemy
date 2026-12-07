/* Conservative qualification assistant, NOT an interpreter sandbox.
 * Source owners prepare an exhaustive, trusted dependency manifest and
 * assign source zones. This verifies the nominated files byte-for-byte
 * and flags dangerous constructs conservatively. It does not pretend to
 * discover every dynamic dependency, resolve every Rexx alias, or prove
 * absence of all information flows. Deployment must seal the real closure.
 */
::requires "AccessRoles.cls"
::requires "WireUIProtocol.cls"

::class SourceAdmission public
::method inspectSource class
  use strict arg text,zone,surfaceNames=(.array~new)
  zone = zone~upper
  if wordpos(zone,"GATEWAY SURFACE DISPATCH TRUSTED") == 0 then raise syntax 88.900 array("Unknown source zone")
  hits = .array~new
  if zone == "TRUSTED" then return hits
  /* Preserve comments/literals deliberately: conservative review flags are
   * acceptable; do not waive a flag by deleting a comment from the scan. */
  compact = text~upper~space(0)
  compact = compact~changeStr('09'x,"")~changeStr('0a'x,"")~changeStr('0d'x,"")
  if zone == "GATEWAY" | zone == "SURFACE" then do
    do forbidden over .array~of("~SEND","~RUN","INTERPRET","VALUE(","~SETMETHOD","~UNSETMETHOD","~SETSECURITYMANAGER","~INHERIT","~UNINHERIT",".METHOD~NEW",".ROUTINE~NEW",".PACKAGE~NEW")
      if compact~pos(forbidden) > 0 then hits~append("DYNAMIC_OR_MUTABLE_DISPATCH:"forbidden)
    end
    /* New integrations receive a sealed session, never authority builders.
     * Flags require review in legacy applications; only the trusted zone
     * constructs permission/role machinery. */
    do forbidden over .array~of(".AUTHORIZATIONCONFIGURATION",".AUTHORIZATIONZONEGATE~NEW",".AUTHORIZATIONZONEADMISSION~NEW",".STORAGEZONEBOOK~NEW",".STORAGEZONEPOLICY~NEW",".APPLICATIONAUTHORIZATION~NEW",".ROLEAUTHORITY~NEW",".ROLEBINDINGSTORE~NEW",".ROLECATALOGUE~NEW",".ACCESSCONTROLPOLICY~NEW",".PERMISSIONPOLICY~NEW",".PERMISSIONAUTHORITY~NEW",".ACTIONMAP~NEW",".SESSIONDISPATCHER~NEW",".SECUREDINGRESS~NEW",".RFROLEPOLICY~NEW","~BINDROLE(","~REVOKEROLE(","~ENTRYRULE(")
      if compact~pos(forbidden) > 0 then hits~append("AUTHORITY_CONFIGURATION:"forbidden)
    end
  end
  if zone == "GATEWAY" then do cls over surfaceNames
    if compact~pos(cls~upper) > 0 then hits~append("SURFACE_REFERENCE:"cls)
  end
  if zone == "SURFACE" then do forbidden over .array~of("ISLOGGEDIN","ACCOUNTSUSPENDED","~CURRENTUSER","~SESSION","~ROLES","~ROLEBIND","~AUTHENTICAT","~ACLDECISION")
    if compact~pos(forbidden) > 0 then hits~append("AUTHORITY_READ:"forbidden)
  end
  return hits
::method verifyManifest class
  use strict arg root,manifest,zones,surfaceNames=(.array~new)
  signal on any name failed
  if manifest~items == 0 then return .WireUIResult~failure("EMPTY_CLOSURE")
  root = .File~new(root)~absolutePath~strip("T","/")
  do rel over manifest~allIndexes
    if rel~class \== .String | rel == "" then return .WireUIResult~failure("INVALID_PATH")
    if rel~left(1) == "/" | rel~pos('5c'x) > 0 then return .WireUIResult~failure("INVALID_PATH")
    path = root
    do part over rel~makeArray("/")
      if part == "" | part == "." | part == ".." then return .WireUIResult~failure("INVALID_PATH")
      path ||= "/"part
      if SysIsFileLink(path) then return .WireUIResult~failure("SYMLINK_REFUSED")
    end
    f = .File~new(path)
    if \f~isFile then return .WireUIResult~failure("SOURCE_MISSING")
    size = chars(path)
    if size > 16777216 then return .WireUIResult~failure("SOURCE_TOO_LARGE")
    content = ""
    if size > 0 then do
      s = .Stream~new(path)
      content = s~charIn(,size)
      s~close
      if content~length \== size then return .WireUIResult~failure("SOURCE_SHORT_READ")
    end
    if .RoleCanonical~hash(content)~upper \== manifest[rel]~upper then return .WireUIResult~failure("SOURCE_HASH_MISMATCH",rel)
    if \zones~hasIndex(rel) then return .WireUIResult~failure("SOURCE_ZONE_MISSING",rel)
    hits = self~inspectSource(content,zones[rel],surfaceNames)
    if hits~items > 0 then return .WireUIResult~failure("SOURCE_INSPECTION_REQUIRED",rel,hits)
  end
  return .WireUIResult~success(manifest~items,"NOMINATED_CLOSURE_VERIFIED")
failed:
  return .WireUIResult~failure("SOURCE_ADMISSION_ERROR")
