/* The injected estate resolver owns resolution and byte verification. A
 * definition cannot supply local paths, URLs, inline copy or representation.
 * Only an exact matching verified publication may leave the resolver. */
::class WireResourcePublicationPort public
::method init
  expose resolver
  use strict arg resolver
  if resolver == .nil then raise syntax 88.900 array("WIRE_RESOURCE_RESOLVER_REQUIRED")
::method require
  expose resolver
  use strict arg binding
  if \binding~hasIndex("resourceRef") | \binding~hasIndex("role") then return .nil
  do key over binding~allIndexes
    if wordpos(key, "role required resourceRef") == 0 then return .nil
  end
  ref = binding["resourceRef"]
  if \ref~isA(.MapCollection) then return .nil
  do key over ref~allIndexes
    if wordpos(key, "resourceId version contentAddress locale") == 0 then return .nil
  end
  do key over .array~of("resourceId", "version", "contentAddress")
    if \ref~hasIndex(key) then return .nil
    if ref[key] == .nil | ref[key] == "" then return .nil
  end
  address = ref["contentAddress"]
  parse var address algo ":" digest
  if algo == "sha256" then expected = 64
  else if algo == "sha512" then expected = 128
  else return .nil
  if length(digest) \= expected | verify(digest, "0123456789abcdef") \= 0 then return .nil
  publication = resolver~resolve(.WireValueSnapshot~copyValue(ref), binding["role"])
  if publication == .nil then return .nil
  if publication["published"] \== .true | publication["verified"] \== .true then return .nil
  if \.WireValueSnapshot~same(publication["resourceRef"], ref) then return .nil
  return publication
::requires "WireValueSnapshot.cls"
