/* Rexxmas - JavaScript objects as ooRexx objects.
   Idea originated by Gemini; architecture/invitation Tom Dyer;
   code Muse (Meta Muse).

   Method dispatch architecture (Tom's design):
   A single registered dispatch class, JSMethodDispatch, owns the
   registry. Every JS function assigned as a property is registered
   under a generated, very long id (jsmethod followed by an 18-digit
   counter) mapping to {exact JS name, JSFunction, owning object}.
   Every JS object likewise has a unique id (jsobj<18 digits>).
   Method invocation - from the evaluator and from ooRexx alike -
   sends the generated-id message to the object:
       obj~jsmethod000000000000000042(args)
   JSObject's ::method unknown intercepts all such messages, looks
   the id up in the registry by exact string match, and invokes the
   registered JS function with this = receiver.

   No human-named ooRexx methods are installed for JS properties.
   That eliminates, by construction, the two collisions that killed
   the setMethod approach: case variants (JS foo and Foo get
   different generated ids; ooRexx method names are case-insensitive
   and could never have told them apart) and built-in clobbering
   (a generated id never matches STRING, CLASS, COPY, ...).

   Rexx-side convenience: obj~mymethod arrives uppercased in unknown
   and works when it matches exactly one JS property
   case-insensitively. If foo and Foo both exist, that send is
   ambiguous and raises, naming the variants and pointing at
   generated-id dispatch. JS-side access is exact-case always.

   Reassignment registers a fresh generated id and removes the old
   one, so stale-id dispatch fails cleanly. Deletion removes the
   registry entry.

   ooRexx arguments are converted to JS values and results back:
   undefined -> .nil, null -> the JSNull singleton, boolean ->
   .true/.false, number/string -> native, object -> itself. The
   evaluator wraps JS arguments in JSCallArgs so internal dispatch
   preserves JS values exactly. */

::class JSObject public subclass JSValue
/* A table takes about 1 KB, empty or not (25 Dec 2026). Most objects have no
   descriptors and no functions: they share this empty one, which nobody may
   write into. A data property's descriptor holds three flags and nothing of the
   property: there are eight of those, for all objects. */
::method noTable class unguarded
  expose empty
  if \var("empty") then empty = .table~new
  return empty
::method plainDesc class unguarded
  expose plain
  use strict arg writable, enumerable, configurable
  if \var("plain") then plain = .stringTable~new
  k = writable || enumerable || configurable
  if plain~hasIndex(k) then return plain[k]
  d = .directory~new
  d["kind"] = "data"
  d["writable"] = writable
  d["enumerable"] = enumerable
  d["configurable"] = configurable
  d["get"] = .nil
  d["set"] = .nil
  d["value"] = .nil
  plain[k] = d
  return d
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose props keyOrder proto jsClass descriptors dispatchIds objId extensible indexHook
  use arg protoArg = .nil, classArg = "Object"
  props = .table~new
  keyOrder = .array~new
  /* Property descriptors: a side table keyed by storage key
     (exact string, or encoded symbol key) holding a directory
     {kind: data|accessor, writable, enumerable, configurable,
     get, set}. Absence means the ordinary default: data,
     writable, enumerable, configurable. Data values live in
     props; accessor properties keep an undefined placeholder in
     props so existence checks stay simple. */
  descriptors = .JSObject~noTable        /* shared and empty; made when something is put in */
  dispatchIds = .JSObject~noTable
  extensible = 1
  indexHook = .nil
  jsClass = classArg
  objId = .JSMethodDispatch~nextObjectId
  if protoArg~identityHash == .nil~identityHash then proto = .JSNull~instance
  else proto = protoArg

::method isObject unguarded
  return 1

::method jsType unguarded
  return "object"

::method jsClassName unguarded
  expose jsClass
  return jsClass

::method setJsClass unguarded
  expose jsClass
  use strict arg name
  jsClass = name
  return self

::method jsObjId unguarded
  expose objId
  return objId

::method getProto unguarded
  expose proto
  return proto

::method setProto unguarded
  expose proto extensible
  use strict arg newProto
  if \extensible then return 0
  proto = newProto
  return 1

::method string unguarded
  return .JSConvert~inspect(self)

/* Raw storage accessors for subclasses: ooRexx object variables
   are class-scoped, so JSArray cannot expose JSObject's props. */
::method rawProps unguarded
  expose props
  return props
::method rawKeyOrder unguarded
  expose keyOrder
  return keyOrder
::method setKeyOrder unguarded
  expose keyOrder
  use strict arg newOrder
  keyOrder = newOrder
  return self
::method rawDescriptors unguarded
  expose descriptors
  return descriptors

::method clearOwnProperties unguarded
  expose props keyOrder descriptors dispatchIds
  props = .table~new
  keyOrder = .array~new
  descriptors = .JSObject~noTable
  dispatchIds = .JSObject~noTable
  return self

/* Exotic integer-index hook (typed arrays): a Rexx object with
   indexGet(obj,key), indexSet(obj,key,value), indexHas(obj,key),
   indexDescriptor(obj,key), indexKeys(obj), defineIndex(obj,key,
   partial). Lets large typed arrays avoid one accessor property
   per index. Hook results of .nil mean "not an index here". */
::method setIndexHook unguarded
  expose indexHook
  use strict arg hook
  indexHook = hook
  return self

::method indexHookValue unguarded
  expose indexHook
  return indexHook

/* ---- descriptors ---- */

::method makeDesc unguarded
  use strict arg kind, writable, enumerable, configurable
  d = .directory~new
  d["kind"] = kind
  d["writable"] = writable
  d["enumerable"] = enumerable
  d["configurable"] = configurable
  d["get"] = .nil
  d["set"] = .nil
  d["value"] = .nil
  return d

::method descEntry unguarded
  expose descriptors
  use strict arg skey
  if descriptors~hasIndex(skey) then return descriptors[skey]
  return .nil

::method keepDesc unguarded
  /* the only way into the table: plain data descriptors are shared ones */
  expose descriptors
  use strict arg skey, d
  if d["kind"] == "data" then d = .JSObject~plainDesc(d["writable"], d["enumerable"], d["configurable"])
  if descriptors~identityHash == .JSObject~noTable~identityHash then descriptors = .table~new
  descriptors[skey] = d
  return self
::method changeDesc unguarded
  /* one flag of a property that is there or will be */
  use strict arg skey, flag, value
  d = self~descEntry(skey)
  if d~identityHash == .nil~identityHash then d = self~makeDesc("data", 1, 1, 1)
  else d = d~copy
  d[flag] = value
  return self~keepDesc(skey, d)

::method markNonEnum unguarded
  use strict arg key
  return self~changeDesc(.JSConvert~storageKey(key), "enumerable", 0)

::method markNonConfigurable unguarded
  use strict arg key
  return self~changeDesc(.JSConvert~storageKey(key), "configurable", 0)

::method isConfigurable unguarded
  use strict arg key
  d = self~ownDescriptor(key)
  if d~identityHash == .nil~identityHash then return 1
  return d["configurable"]

::method isEnumerable unguarded
  use strict arg key
  d = self~ownDescriptor(key)
  if d~identityHash == .nil~identityHash then return 0
  return d["enumerable"]

::method isExtensible unguarded
  expose extensible
  return extensible

::method preventExtensions unguarded
  expose extensible
  extensible = 0
  return self

/* Own property descriptor as a directory copy (with value for
   data, get/set for accessor), or .nil when absent. */
::method ownDescriptor unguarded
  expose props indexHook
  use strict arg key
  skey = .JSConvert~storageKey(key)
  if \props~hasIndex(skey) then do
    if indexHook~identityHash \== .nil~identityHash then do
      if .JSConvert~isIntegerKey(key) then do
        return indexHook~indexDescriptor(self, key)
      end
    end
    return .nil
  end
  entry = self~descEntry(skey)
  if entry~identityHash == .nil~identityHash then do
    d = self~makeDesc("data", 1, 1, 1)
  end
  else do
    d = self~makeDesc(entry["kind"], entry["writable"], entry["enumerable"], entry["configurable"])
    d["get"] = entry["get"]
    d["set"] = entry["set"]
  end
  if d["kind"] = "data" then d["value"] = props[skey]
  return d

/* Nearest descriptor for key on self or the prototype chain.
   Returns a directory {owner, desc} or .nil. */
::method findDescriptor unguarded
  use strict arg key
  cur = self
  do while cur~isObject
    d = cur~ownDescriptor(key)
    if d~identityHash \== .nil~identityHash then do
      out = .directory~new
      out["owner"] = cur
      out["desc"] = d
      return out
    end
    cur = cur~getProto
  end
  return .nil

::method invokeAccessor unguarded
  use strict arg fn, receiver, callArgs
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then do
      return interp~callFunction(fn, receiver, callArgs)
    end
  end
  return .JSUndefined~instance

/* defineOwnProperty. partial is a directory whose fields are
   .nil when absent; get/set/value hold JS values. Returns 1 on
   success, 0 when an invariant refuses (defineProperty in
   builtins turns that into a TypeError). */
::method jsDefineOwn unguarded
  expose props keyOrder extensible indexHook
  use strict arg key, partial
  if indexHook~identityHash \== .nil~identityHash then do
    if .JSConvert~isIntegerKey(key) then do
      if \props~hasIndex(.JSConvert~storageKey(key)) then do
        return indexHook~defineIndex(self, key, partial)
      end
    end
  end
  skey = .JSConvert~storageKey(key)
  current = self~ownDescriptor(key)
  if current~identityHash == .nil~identityHash then do
    if \extensible then return 0
    d = self~makeDesc("data", 0, 0, 0)
    if partial["kind"]~identityHash \== .nil~identityHash then d["kind"] = partial["kind"]
    if d["kind"] = "accessor" then do
      d["get"] = .JSUndefined~instance
      d["set"] = .JSUndefined~instance
      if partial["get"]~identityHash \== .nil~identityHash then d["get"] = partial["get"]
      if partial["set"]~identityHash \== .nil~identityHash then d["set"] = partial["set"]
      props[skey] = .JSUndefined~instance
    end
    else do
      if partial["writable"]~identityHash \== .nil~identityHash then d["writable"] = partial["writable"]
      if partial["value"]~identityHash \== .nil~identityHash then props[skey] = partial["value"]
      else props[skey] = .JSUndefined~instance
    end
    if partial["enumerable"]~identityHash \== .nil~identityHash then d["enumerable"] = partial["enumerable"]
    if partial["configurable"]~identityHash \== .nil~identityHash then d["configurable"] = partial["configurable"]
    self~keepDesc(skey, d)
    keyOrder~append(skey)
    if d["kind"] = "data" then self~syncDispatch(key, props[skey])
    else self~removeDispatch(key)
    return 1
  end
  /* existing property: validate against invariants */
  if \current["configurable"] then do
    if partial["configurable"]~identityHash \== .nil~identityHash then do
      if partial["configurable"] then return 0
    end
    if partial["enumerable"]~identityHash \== .nil~identityHash then do
      if partial["enumerable"] \= current["enumerable"] then return 0
    end
    if partial["kind"]~identityHash \== .nil~identityHash then do
      if partial["kind"] \= current["kind"] then return 0
    end
    if current["kind"] = "data" then do
      if \current["writable"] then do
        if partial["writable"]~identityHash \== .nil~identityHash then do
          if partial["writable"] then return 0
        end
        if partial["value"]~identityHash \== .nil~identityHash then do
          if \.JSConvert~sameValue(partial["value"], current["value"]) then return 0
        end
      end
    end
    else do
      if partial["get"]~identityHash \== .nil~identityHash then do
        if \.JSConvert~sameValue(partial["get"], current["get"]) then return 0
      end
      if partial["set"]~identityHash \== .nil~identityHash then do
        if \.JSConvert~sameValue(partial["set"], current["set"]) then return 0
      end
    end
  end
  d = self~makeDesc(current["kind"], current["writable"], current["enumerable"], current["configurable"])
  d["get"] = current["get"]
  d["set"] = current["set"]
  newValue = current["value"]
  if partial["kind"]~identityHash \== .nil~identityHash then do
    if partial["kind"] \= current["kind"] then do
      d["kind"] = partial["kind"]
      if d["kind"] = "accessor" then do
        d["get"] = .JSUndefined~instance
        d["set"] = .JSUndefined~instance
        d["writable"] = 0
      end
      else do
        newValue = .JSUndefined~instance
        d["writable"] = 0
        d["get"] = .nil
        d["set"] = .nil
      end
    end
  end
  if d["kind"] = "accessor" then do
    if partial["get"]~identityHash \== .nil~identityHash then d["get"] = partial["get"]
    if partial["set"]~identityHash \== .nil~identityHash then d["set"] = partial["set"]
    props[skey] = .JSUndefined~instance
  end
  else do
    if partial["writable"]~identityHash \== .nil~identityHash then d["writable"] = partial["writable"]
    if partial["value"]~identityHash \== .nil~identityHash then newValue = partial["value"]
    props[skey] = newValue
  end
  if partial["enumerable"]~identityHash \== .nil~identityHash then d["enumerable"] = partial["enumerable"]
  if partial["configurable"]~identityHash \== .nil~identityHash then d["configurable"] = partial["configurable"]
  self~keepDesc(skey, d)
  if d["kind"] = "data" then self~syncDispatch(key, props[skey])
  else self~removeDispatch(key)
  return 1

/* Internal full-descriptor definition (object/class literals,
   builtins). Bypasses nothing: jsDefineOwn invariants apply,
   which is correct for configurable literal properties. */
::method defineData unguarded
  use strict arg key, value, writable, enumerable, configurable
  if self~definesPlainly then do
    /* a new property, as most are: no descriptors to compare */
    skey = .JSConvert~storageKey(key)
    if self~defineNew(skey, value, writable, enumerable, configurable) then do
      self~syncDispatch(key, value)
      return 1
    end
  end
  partial = .directory~new
  partial["kind"] = "data"
  partial["value"] = value
  partial["writable"] = writable
  partial["enumerable"] = enumerable
  partial["configurable"] = configurable
  partial["get"] = .nil
  partial["set"] = .nil
  return self~jsDefineOwn(key, partial)

::method definesPlainly unguarded
  /* 1: jsDefineOwn is this class's own. A class with another one answers 0 */
  return 1
::method defineNew private unguarded
  expose props keyOrder extensible indexHook
  use strict arg skey, value, writable, enumerable, configurable
  if \extensible | value~identityHash == .nil~identityHash then return 0
  if props~hasIndex(skey) then return 0
  if indexHook~identityHash \== .nil~identityHash then return 0
  props[skey] = value
  if writable == 1 & enumerable == 1 & configurable == 1 then nop    /* the ordinary case has none */
  else self~keepDesc(skey, .JSObject~plainDesc(writable, enumerable, configurable))
  keyOrder~append(skey)
  return 1

::method defineAccessor unguarded
  use strict arg key, getter, setter, enumerable, configurable
  /* merge with an existing accessor so get and set defined
     separately (literal {get x(){}, set x(v){}}) combine */
  partial = .directory~new
  partial["kind"] = "accessor"
  partial["value"] = .nil
  partial["writable"] = .nil
  partial["enumerable"] = enumerable
  partial["configurable"] = configurable
  partial["get"] = getter
  partial["set"] = setter
  return self~jsDefineOwn(key, partial)

::method defineHidden unguarded
  use strict arg key, value
  return self~defineData(key, value, 1, 0, 1)

/* ---- property access (exact case / symbol identity) ---- */

::method jsGetOwn unguarded
  expose props indexHook
  use strict arg key
  skey = .JSConvert~storageKey(key)
  if props~hasIndex(skey) then do
    d = self~descEntry(skey)
    if d~identityHash \== .nil~identityHash then do
      if d["kind"] = "accessor" then return .nil
    end
    return props[skey]
  end
  if indexHook~identityHash \== .nil~identityHash then do
    if .JSConvert~isIntegerKey(key) then do
      return indexHook~indexGet(self, key)
    end
  end
  return .nil

::method jsHasOwn unguarded
  expose props indexHook
  use strict arg key
  if props~hasIndex(.JSConvert~storageKey(key)) then return 1
  if indexHook~identityHash \== .nil~identityHash then do
    if .JSConvert~isIntegerKey(key) then do
      return indexHook~indexHas(self, key)
    end
  end
  return 0

::method jsGet unguarded
  use arg key, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  skey = .JSConvert~storageKey(key)
  cur = self
  do while cur~isObject
    if cur~isA(.JSArray) | cur~isA(.JSHostObject) | cur~isA(.JSProxy) then do
      d = cur~ownDescriptor(key)
      if d~identityHash \== .nil~identityHash then do
        if d["kind"] = "accessor" then do
          getter = d["get"]
          if getter~isA(.JSFunction) then do
            return self~invokeAccessor(getter, receiver, .array~new)
          end
          return .JSUndefined~instance
        end
        return d["value"]
      end
    end
    else do
      cprops = cur~rawProps
      if cprops~hasIndex(skey) then do
        entry = cur~descEntry(skey)
        if entry~identityHash \== .nil~identityHash then do
          if entry["kind"] = "accessor" then do
            getter = entry["get"]
            if getter~isA(.JSFunction) then do
              return self~invokeAccessor(getter, receiver, .array~new)
            end
            return .JSUndefined~instance
          end
        end
        return cprops[skey]
      end
      hook = cur~indexHookValue
      if hook~identityHash \== .nil~identityHash then do
        if .JSConvert~isIntegerKey(key) then do
          v = hook~indexGet(cur, key)
          if v~identityHash \== .nil~identityHash then return v
        end
      end
    end
    cur = cur~getProto
  end
  return .JSUndefined~instance

::method jsHas unguarded
  use strict arg key
  skey = .JSConvert~storageKey(key)
  cur = self
  do while cur~isObject
    if cur~isA(.JSArray) | cur~isA(.JSHostObject) | cur~isA(.JSProxy) then do
      if cur~jsHasOwn(key) then return 1
    end
    else do
      if cur~rawProps~hasIndex(skey) then return 1
      hook = cur~indexHookValue
      if hook~identityHash \== .nil~identityHash then do
        if .JSConvert~isIntegerKey(key) then do
          if hook~indexHas(cur, key) then return 1
        end
      end
    end
    cur = cur~getProto
  end
  return 0

::method createDataProperty unguarded
  expose props keyOrder descriptors extensible
  use strict arg key, value
  skey = .JSConvert~storageKey(key)
  if props~hasIndex(skey) then do
    d = self~ownDescriptor(key)
    if d["kind"] = "accessor" then return 0
    if \d["writable"] then return 0
    props[skey] = value
    self~syncDispatch(key, value)
    return 1
  end
  if \extensible then return 0
  props[skey] = value
  keyOrder~append(skey)
  descriptors~remove(skey)
  self~syncDispatch(key, value)
  return 1

/* [[Set]] assignment semantics. Returns the assigned value;
   refused assignments (non-writable, getter-only, frozen) are
   silently ignored in sloppy mode, as in JS. */
::method jsSet unguarded
  expose props indexHook
  use arg key, value, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  /* exotic index on self (typed array element) */
  if receiver~identityHash == self~identityHash then do
    if indexHook~identityHash \== .nil~identityHash then do
      if .JSConvert~isIntegerKey(key) then do
        if \props~hasIndex(.JSConvert~storageKey(key)) then do
          if indexHook~indexSet(self, key, value) then return value
          /* out-of-range index: fall through to ordinary set,
             matching prior accessor behaviour of creating a
             property only when the hook declines */
        end
      end
    end
  end
  skey = .JSConvert~storageKey(key)
  cur = self
  do while cur~isObject
    if cur~isA(.JSArray) | cur~isA(.JSHostObject) | cur~isA(.JSProxy) then do
      d = cur~ownDescriptor(key)
      if d~identityHash \== .nil~identityHash then do
        if d["kind"] = "accessor" then do
          setter = d["set"]
          if setter~isA(.JSFunction) then do
            dummy = self~invokeAccessor(setter, receiver, .array~of(value))
          end
          return value
        end
        if \d["writable"] then return value
        if cur~identityHash \== receiver~identityHash then do
          if receiver~isObject then dummy = receiver~createDataProperty(key, value)
          return value
        end
        leave
      end
    end
    else do
      cprops = cur~rawProps
      if cprops~hasIndex(skey) then do
        entry = cur~descEntry(skey)
        if entry~identityHash \== .nil~identityHash then do
          if entry["kind"] = "accessor" then do
            setter = entry["set"]
            if setter~isA(.JSFunction) then do
              dummy = self~invokeAccessor(setter, receiver, .array~of(value))
            end
            return value
          end
          if \entry["writable"] then return value
        end
        if cur~identityHash \== receiver~identityHash then do
          if receiver~isObject then dummy = receiver~createDataProperty(key, value)
          return value
        end
        old = cprops[skey]
        cprops[skey] = value
        if value~isA(.JSFunction) | old~isA(.JSFunction) then do
          self~syncDispatch(key, value)
        end
        return value
      end
      hook = cur~indexHookValue
      if hook~identityHash \== .nil~identityHash then do
        if .JSConvert~isIntegerKey(key) then do
          if hook~indexHas(cur, key) then do
            if cur~identityHash == receiver~identityHash then do
              dummy = hook~indexSet(cur, key, value)
              return value
            end
            if receiver~isObject then dummy = receiver~createDataProperty(key, value)
            return value
          end
        end
      end
    end
    cur = cur~getProto
  end
  if receiver~isObject then dummy = receiver~createDataProperty(key, value)
  return value

::method removePropsEntry unguarded
  expose props keyOrder
  use strict arg key
  skey = .JSConvert~storageKey(key)
  props~remove(skey)
  newOrder = .array~new
  do k over keyOrder
    if k \== skey then newOrder~append(k)
  end
  keyOrder = newOrder
  return self

::method jsDelete unguarded
  expose props keyOrder descriptors indexHook
  use strict arg key
  skey = .JSConvert~storageKey(key)
  if \props~hasIndex(skey) then do
    if indexHook~identityHash \== .nil~identityHash then do
      if .JSConvert~isIntegerKey(key) then do
        if indexHook~indexHas(self, key) then return 0
      end
    end
    return 1
  end
  d = self~ownDescriptor(key)
  if \d["configurable"] then return 0
  props~remove(skey)
  descriptors~remove(skey)
  newOrder = .array~new
  do k over keyOrder
    if k \== skey then newOrder~append(k)
  end
  keyOrder = newOrder
  self~removeDispatch(key)
  return 1

/* Enumerable own string keys, integer keys first ascending,
   then insertion order. Symbol keys never appear here. */
::method jsKeys unguarded
  expose keyOrder indexHook
  intKeys = .array~new
  otherKeys = .array~new
  do skey over keyOrder
    if .JSConvert~isSymbolStorageKey(skey) then iterate
    key = .JSConvert~decodeKey(skey)
    if \self~isEnumerable(key) then iterate
    if .JSConvert~isIntegerKey(key) then intKeys~append(key)
    else otherKeys~append(key)
  end
  if indexHook~identityHash \== .nil~identityHash then do
    do k over indexHook~indexKeys(self)
      intKeys~append(k)
    end
  end
  if intKeys~items > 1 then do
    sorted = .array~new
    do k over intKeys
      sorted~append(right("0000000000"k, 10)":"k)
    end
    sorted~sort
    intKeys = .array~new
    do entry over sorted
      parse var entry . ":" k
      intKeys~append(k)
    end
  end
  out = .array~new
  do k over intKeys
    out~append(k)
  end
  do k over otherKeys
    out~append(k)
  end
  return out

/* All own string keys (enumerable or not), spec order. */
::method jsOwnKeysAll unguarded
  expose keyOrder indexHook
  intKeys = .array~new
  otherKeys = .array~new
  do skey over keyOrder
    if .JSConvert~isSymbolStorageKey(skey) then iterate
    key = .JSConvert~decodeKey(skey)
    if key~left(2) == "[[" then if \self~ownDescriptor(key)["enumerable"] then iterate    /* ours, not the page's */
    if .JSConvert~isIntegerKey(key) then intKeys~append(key)
    else otherKeys~append(key)
  end
  if indexHook~identityHash \== .nil~identityHash then do
    do k over indexHook~indexKeys(self)
      intKeys~append(k)
    end
  end
  if intKeys~items > 1 then do
    sorted = .array~new
    do k over intKeys
      sorted~append(right("0000000000"k, 10)":"k)
    end
    sorted~sort
    intKeys = .array~new
    do entry over sorted
      parse var entry . ":" k
      intKeys~append(k)
    end
  end
  out = .array~new
  do k over intKeys
    out~append(k)
  end
  do k over otherKeys
    out~append(k)
  end
  return out

::method jsSymbolKeys unguarded
  expose keyOrder
  use arg enumerableOnly = 0
  out = .array~new
  do skey over keyOrder
    if \.JSConvert~isSymbolStorageKey(skey) then iterate
    sym = .JSConvert~decodeKey(skey)
    if enumerableOnly then do
      if \self~isEnumerable(sym) then iterate
    end
    out~append(sym)
  end
  return out

/* Reflect.ownKeys order: integer, string, symbol. */
::method jsOwnKeysReflect unguarded
  out = .array~new
  do k over self~jsOwnKeysAll
    out~append(k)
  end
  do s over self~jsSymbolKeys
    out~append(s)
  end
  return out

/* ---- freeze / seal ---- */

::method sealObject unguarded
  dummy = self~preventExtensions
  do key over self~jsOwnKeysReflect
    partial = .directory~new
    partial["kind"] = .nil
    partial["value"] = .nil
    partial["writable"] = .nil
    partial["enumerable"] = .nil
    partial["configurable"] = 0
    partial["get"] = .nil
    partial["set"] = .nil
    dummy = self~jsDefineOwn(key, partial)
  end
  return self

::method freezeObject unguarded
  dummy = self~preventExtensions
  do key over self~jsOwnKeysReflect
    d = self~ownDescriptor(key)
    partial = .directory~new
    partial["kind"] = .nil
    partial["value"] = .nil
    partial["enumerable"] = .nil
    partial["configurable"] = 0
    partial["get"] = .nil
    partial["set"] = .nil
    if d["kind"] = "data" then partial["writable"] = 0
    else partial["writable"] = .nil
    dummy = self~jsDefineOwn(key, partial)
  end
  return self

::method isSealedObject unguarded
  if self~isExtensible then return 0
  do key over self~jsOwnKeysReflect
    d = self~ownDescriptor(key)
    if d~identityHash \== .nil~identityHash then do
      if d["configurable"] then return 0
    end
  end
  return 1

::method isFrozenObject unguarded
  if self~isExtensible then return 0
  do key over self~jsOwnKeysReflect
    d = self~ownDescriptor(key)
    if d~identityHash \== .nil~identityHash then do
      if d["configurable"] then return 0
      if d["kind"] = "data" then do
        if d["writable"] then return 0
      end
    end
  end
  return 1


/* ---- generated-id dispatch registration ---- */

::method syncDispatch unguarded
  use strict arg key, value
  if value~isA(.JSFunction) then self~registerDispatch(key, value)
  else self~removeDispatch(key)
  return self

::method registerDispatch unguarded
  expose dispatchIds
  use strict arg key, func
  self~removeDispatch(key)
  id = .JSMethodDispatch~register(self, key, func)
  if dispatchIds~identityHash == .JSObject~noTable~identityHash then dispatchIds = .table~new
  dispatchIds[.JSConvert~storageKey(key)] = id
  return id

::method removeDispatch unguarded
  expose dispatchIds
  use strict arg key
  skey = .JSConvert~storageKey(key)
  if dispatchIds~hasIndex(skey) then do
    .JSMethodDispatch~unregister(dispatchIds[skey])
    dispatchIds~remove(skey)
  end
  return self

::method dispatchIdFor unguarded
  expose dispatchIds
  use strict arg key
  skey = .JSConvert~storageKey(key)
  if dispatchIds~hasIndex(skey) then return dispatchIds[skey]
  return .nil

/* Generated id for an exact JS name, searching the prototype chain. */
::method jsDispatchId unguarded
  expose proto
  use strict arg key
  id = self~dispatchIdFor(key)
  if id~identityHash \== .nil~identityHash then return id
  if proto~isObject then return proto~jsDispatchId(key)
  return .nil

/* Exact name -> generated id, own properties, for inspection/tests. */
::method methodDispatchTable unguarded
  expose dispatchIds
  out = .array~new
  sup = dispatchIds~supplier
  do while sup~available
    out~append(.JSConvert~decodeKey(sup~index)~string" -> "sup~item)
    sup~next
  end
  out~sort
  return out

/* Call a JS method by exact JS name from ooRexx, dispatching by
   generated id where one is registered. Arguments are ooRexx
   values, converted; result converted back. */
::method jsCall unguarded
  use strict arg key, rexxArgs = .nil
  if rexxArgs~identityHash == .nil~identityHash then rexxArgs = .array~new
  id = self~jsDispatchId(key)
  if id~identityHash \== .nil~identityHash then do
    return self~sendWith(upper(id), rexxArgs)
  end
  value = self~jsGet(key)
  if \value~isA(.JSFunction) then do
    raised = .array~of("TypeError: "key" is not a function")
    raise syntax 93.900 additional (raised)
  end
  return .JSMethodDispatch~callFunctionValue(self, value, rexxArgs)

/* Case-insensitive lookup for Rexx-side convenience dispatch.
   Nearest level in the prototype chain wins; more than one variant
   at that level is ambiguous. Returns a directory with status
   found/ambiguous/missing. */
::method jsLookupCI unguarded
  expose proto keyOrder
  use strict arg upperName
  variants = .array~new
  do skey over keyOrder
    if .JSConvert~isSymbolStorageKey(skey) then iterate
    k = .JSConvert~decodeKey(skey)
    if upper(k) = upperName then variants~append(k)
  end
  if variants~items > 1 then do
    d = .directory~new
    d["status"] = "ambiguous"
    d["variants"] = variants
    return d
  end
  if variants~items = 1 then do
    d = .directory~new
    d["status"] = "found"
    d["key"] = variants[1]
    d["value"] = self~jsGet(variants[1])
    d["owner"] = self
    return d
  end
  if proto~isObject then return proto~jsLookupCI(upperName)
  d = .directory~new
  d["status"] = "missing"
  return d

/* ---- UNKNOWN: all JS method dispatch lands here ---- */

::method unknown unguarded
  use strict arg msg, args
  /* generated-id dispatch */
  if left(msg, 8) = "JSMETHOD" then do
    return .JSMethodDispatch~dispatchById(self, lower(msg), args)
  end
  /* Rexx-side convenience: unique case-insensitive match */
  found = self~jsLookupCI(msg)
  if found["status"] = "ambiguous" then do
    raised = .array~of("TypeError: ooRexx message "msg" is ambiguous between JS properties "found["variants"]~toString("L", ", ")" - dispatch by generated id (see methodDispatchTable) or jsCall with the exact name")
    raise syntax 93.900 additional (raised)
  end
  if found["status"] = "missing" then do
    if msg = "LENGTH" then do
      if self~isA(.JSArray) then return self~jsLength
    end
    if args~items = 0 then return .nil
    raised = .array~of("TypeError: "lower(msg)" is not a function")
    raise syntax 93.900 additional (raised)
  end
  value = found["value"]
  if value~isA(.JSFunction) then do
    id = self~jsDispatchId(found["key"])
    if id~identityHash \== .nil~identityHash then do
      return self~sendWith(upper(id), args)
    end
    return .JSMethodDispatch~callFunctionValue(self, value, args)
  end
  if args~items > 0 then do
    raised = .array~of("TypeError: "found["key"]" is not a function")
    raise syntax 93.900 additional (raised)
  end
  return .JSConvert~toRexx(value)

/* ---- arrays ----
   Elements live in elems with JSHole for absence. Descriptors
   for indices/length are synthesised; a descriptor entry in the
   side table records defineProperty flags or an accessor index
   (whose value then lives in props, elems holding a hole). */

::class JSArray public subclass JSObject
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method definesPlainly unguarded
  return 0
::method init unguarded
  expose elems
  use arg protoArg = .nil
  self~init:super(protoArg, "Array")
  elems = .array~new

::method getElems unguarded
  expose elems
  return elems

::method setElems unguarded
  expose elems
  use strict arg newElems
  elems = newElems
  return self

::method jsLength unguarded
  expose elems
  return elems~items

::method jsPushRaw unguarded
  expose elems
  use strict arg value
  elems~append(value)
  return elems~items

::method lengthWritable unguarded
  d = self~descEntry("length")
  if d~identityHash == .nil~identityHash then return 1
  return d["writable"]

::method ownDescriptor unguarded
  expose elems
  use strict arg key
  if key~isA(.JSSymbol) then return self~ownDescriptor:super(key)
  if key == "length" then do
    d = self~makeDesc("data", self~lengthWritable, 0, 0)
    d["value"] = .JSNumber~new(elems~items)
    return d
  end
  if .JSConvert~isIntegerKey(key) then do
    skey = .JSConvert~storageKey(key)
    entry = self~descEntry(skey)
    if entry~identityHash \== .nil~identityHash then do
      d = self~makeDesc(entry["kind"], entry["writable"], entry["enumerable"], entry["configurable"])
      d["get"] = entry["get"]
      d["set"] = entry["set"]
      if d["kind"] = "data" then do
        if self~rawProps~hasIndex(skey) then d["value"] = self~rawProps[skey]
        else do
          idx = key + 1
          if idx <= elems~items then d["value"] = elems[idx]
          else d["value"] = .JSUndefined~instance
        end
      end
      return d
    end
    idx = key + 1
    if idx > elems~items then return .nil
    if elems[idx]~isA(.JSHole) then return .nil
    d = self~makeDesc("data", 1, 1, 1)
    d["value"] = elems[idx]
    return d
  end
  return self~ownDescriptor:super(key)

::method jsHasOwn unguarded
  use strict arg key
  return self~ownDescriptor(key)~identityHash \== .nil~identityHash

::method jsGet unguarded
  expose elems
  use arg key, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  if key~isA(.JSSymbol) then return self~jsGet:super(key, receiver)
  if key == "length" then return .JSNumber~new(elems~items)
  if .JSConvert~isIntegerKey(key) then do
    d = self~ownDescriptor(key)
    if d~identityHash \== .nil~identityHash then do
      if d["kind"] = "accessor" then do
        getter = d["get"]
        if getter~isA(.JSFunction) then return self~invokeAccessor(getter, receiver, .array~new)
        return .JSUndefined~instance
      end
      return d["value"]
    end
    /* a hole is an absent property: the prototype may supply it */
    protoObj = self~getProto
    if protoObj~isObject then return protoObj~jsGet(key, receiver)
    return .JSUndefined~instance
  end
  return self~jsGet:super(key, receiver)

/* An array holds a place for each index, so one that says it has 4 billion
   would fill the memory. More than ten million is refused, as an error that
   the script can catch. */
::method checkLength class unguarded
  use strict arg n
  if n > 10000000 then do; raised = .array~of("Array length" n "is over 10000000, the most this engine holds"); raise syntax 93.900 additional (raised); end
  return n

::method setLength unguarded
  expose elems
  use strict arg value
  if \self~lengthWritable then return value
  n = .JSConvert~toNumber(value)
  if n = "NaN" then n = 0
  if n = "Infinity" then n = elems~items
  if n = "-Infinity" then n = 0
  n = trunc(n)
  if n < 0 then n = 0
  dummy = .JSArray~checkLength(n)
  /* truncation cannot remove non-configurable elements */
  do while elems~items > n
    idxKey = elems~items - 1
    d = self~ownDescriptor(idxKey)
    if d~identityHash \== .nil~identityHash then do
      if \d["configurable"] then return value
    end
    elems~delete(elems~items)
    dummy = self~jsDelete:super(idxKey)
  end
  do while elems~items < n
    elems~append(.JSHole~instance)
  end
  return value

::method createDataProperty unguarded
  expose elems
  use strict arg key, value
  if key~isA(.JSSymbol) then return self~createDataProperty:super(key, value)
  if key == "length" then do
    if \self~lengthWritable then return 0
    dummy = self~setLength(value)
    return 1
  end
  if \.JSConvert~isIntegerKey(key) then return self~createDataProperty:super(key, value)
  d = self~ownDescriptor(key)
  if d~identityHash == .nil~identityHash then do
    if \self~isExtensible then return 0
  end
  else do
    if d["kind"] = "accessor" then return 0
    if \d["writable"] then return 0
  end
  idx = .JSArray~checkLength(key + 1)
  do while elems~items < idx
    elems~append(.JSHole~instance)
  end
  elems[idx] = value
  dummy = self~removePropsEntry(key)
  return 1

::method jsSet unguarded
  expose elems
  use arg key, value, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  if key~isA(.JSSymbol) then return self~jsSet:super(key, value, receiver)
  if key == "length" then return self~setLength(value)
  if .JSConvert~isIntegerKey(key) then do
    if receiver~identityHash \== self~identityHash then do
      return self~jsSet:super(key, value, receiver)
    end
    d = self~ownDescriptor(key)
    if d~identityHash \== .nil~identityHash then do
      if d["kind"] = "accessor" then do
        setter = d["set"]
        if setter~isA(.JSFunction) then dummy = self~invokeAccessor(setter, receiver, .array~of(value))
        return value
      end
      if \d["writable"] then return value
    end
    else do
      /* prototype accessor / non-writable data governs */
      protoObj = self~getProto
      if protoObj~isObject then do
        found = protoObj~findDescriptor(key)
        if found~identityHash \== .nil~identityHash then do
          pd = found["desc"]
          if pd["kind"] = "accessor" then do
            setter = pd["set"]
            if setter~isA(.JSFunction) then dummy = self~invokeAccessor(setter, receiver, .array~of(value))
            return value
          end
          if \pd["writable"] then return value
        end
      end
      if \self~isExtensible then return value
    end
    idx = .JSArray~checkLength(key + 1)
    do while elems~items < idx
      elems~append(.JSHole~instance)
    end
    elems[idx] = value
    /* a data descriptor entry in props is superseded by elems;
       descriptor flags stay */
    dummy = self~removePropsEntry(key)
    return value
  end
  return self~jsSet:super(key, value, receiver)

::method jsDefineOwn unguarded
  expose elems
  use strict arg key, partial
  if key~isA(.JSSymbol) then return self~jsDefineOwn:super(key, partial)
  if key == "length" then do
    if partial["kind"]~identityHash \== .nil~identityHash then do
      if partial["kind"] = "accessor" then return 0
    end
    if partial["configurable"]~identityHash \== .nil~identityHash then do
      if partial["configurable"] then return 0
    end
    if partial["enumerable"]~identityHash \== .nil~identityHash then do
      if partial["enumerable"] then return 0
    end
    if partial["value"]~identityHash \== .nil~identityHash then do
      if \self~lengthWritable then do
        if .JSConvert~toNumber(partial["value"]) \= elems~items then return 0
      end
      else dummy = self~setLength(partial["value"])
    end
    if partial["writable"]~identityHash \== .nil~identityHash then do
      if \partial["writable"] then do
        self~keepDesc("length", self~makeDesc("data", 0, 0, 0))
      end
      else if \self~lengthWritable then return 0
    end
    return 1
  end
  if .JSConvert~isIntegerKey(key) then do
    current = self~ownDescriptor(key)
    if current~identityHash == .nil~identityHash then do
      if \self~isExtensible then return 0
      idx = key + 1
      do while elems~items < idx
        elems~append(.JSHole~instance)
      end
    end
    /* validate + record flags through the generic path, then
       move a data value into elems where array methods see it */
    ok = self~jsDefineOwn:super(key, partial)
    if \ok then return 0
    d = self~ownDescriptor(key)
    if d["kind"] = "data" then do
      idx = key + 1
      do while elems~items < idx
        elems~append(.JSHole~instance)
      end
      elems[idx] = d["value"]
      skey = .JSConvert~storageKey(key)
      self~rawProps~remove(skey)
      newOrder = .array~new
      do k over self~rawKeyOrder
        if k \== skey then newOrder~append(k)
      end
      dummy = self~setKeyOrder(newOrder)
    end
    else do
      idx = key + 1
      do while elems~items < idx
        elems~append(.JSHole~instance)
      end
      elems[idx] = .JSHole~instance
    end
    return 1
  end
  return self~jsDefineOwn:super(key, partial)

::method jsDelete unguarded
  expose elems
  use strict arg key
  if key~isA(.JSSymbol) then return self~jsDelete:super(key)
  if key == "length" then return 0
  if .JSConvert~isIntegerKey(key) then do
    d = self~ownDescriptor(key)
    if d~identityHash == .nil~identityHash then return 1
    if \d["configurable"] then return 0
    idx = key + 1
    if idx <= elems~items then elems[idx] = .JSHole~instance
    dummy = self~jsDelete:super(key)
    return 1
  end
  return self~jsDelete:super(key)

::method jsKeys unguarded
  expose elems
  out = .array~new
  do i = 1 to elems~items
    key = i - 1
    d = self~ownDescriptor(key)
    if d~identityHash \== .nil~identityHash then do
      if d["enumerable"] then out~append(key)
    end
  end
  do k over self~jsKeys:super
    if .JSConvert~isIntegerKey(k) then iterate
    if k == "length" then iterate
    out~append(k)
  end
  return out

::method jsOwnKeysAll unguarded
  expose elems
  out = .array~new
  do i = 1 to elems~items
    key = i - 1
    if self~ownDescriptor(key)~identityHash \== .nil~identityHash then out~append(key)
  end
  out~append("length")
  do k over self~jsOwnKeysAll:super
    if .JSConvert~isIntegerKey(k) then iterate
    if k == "length" then iterate
    out~append(k)
  end
  return out


/* ---- functions ---- */

::class JSFunction public subclass JSObject
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose fname params defaults restName body env isArrow nativeName constructable exprBody sourceText isAsync isGenerator isStrict homeObject inClass selfBound pending arity objectProto poison
  use strict arg cfg
  pending = 0
  if cfg~isA(.Array) then do
    /* from the text of a script: node, scope, name, home object, the two prototypes, poison */
    node = cfg[1]
    self~init:super(cfg[5], "Function")
    fname = cfg[3]
    params = node["params"]
    defaults = node["defaults"]
    restName = node["rest"]
    body = node["body"]
    env = cfg[2]
    isArrow = node["arrow"]
    nativeName = .nil
    if isArrow~identityHash == .nil~identityHash then isArrow = 0
    constructable = \(isArrow | node["member"] == 1)
    exprBody = node["exprBody"]
    sourceText = .nil
    isAsync = node["async"]
    isGenerator = node["generator"]
    isStrict = node["strict"]
    homeObject = cfg[4]
    inClass = 0
    selfBound = node["self"] == 1
    objectProto = cfg[6]
    poison = cfg[7]
  end
  else do
    self~init:super(cfg["proto"], "Function")
    fname = cfg["name"]
    params = cfg["params"]
    defaults = cfg["defaults"]
    restName = cfg["rest"]
    body = cfg["body"]
    env = cfg["env"]
    isArrow = cfg["arrow"]
    if isArrow~identityHash == .nil~identityHash then isArrow = 0
    nativeName = cfg["native"]
    constructable = cfg["constructable"]
    if constructable~identityHash == .nil~identityHash then constructable = 0
    exprBody = cfg["exprBody"]
    sourceText = cfg["source"]
    isAsync = cfg["async"]
    isGenerator = cfg["generator"]
    isStrict = cfg["strict"]
    homeObject = cfg["homeObject"]
    inClass = cfg["inClass"] == 1
    selfBound = cfg["self"] == 1
    objectProto = cfg["objectProto"]
    poison = cfg["poison"]
  end
  if fname~identityHash == .nil~identityHash then fname = ""
  if params~identityHash == .nil~identityHash then params = .array~new
  if exprBody~identityHash == .nil~identityHash then exprBody = 0
  if isAsync~identityHash == .nil~identityHash then isAsync = 0
  if isGenerator~identityHash == .nil~identityHash then isGenerator = 0
  if isStrict~identityHash == .nil~identityHash then isStrict = 0
  if isAsync then constructable = 0
  if isGenerator then constructable = 0
  arity = params~items
  if defaults~identityHash \== .nil~identityHash then do
    do i = 1 to defaults~items
      if defaults[i]~identityHash \== .nil~identityHash then do
        arity = i - 1
        leave
      end
    end
  end
  pending = 1

/* A function as text. Its own text is not kept, but its parameters are there: some scripts read their names
   (AngularJS gives a function what its parameters are called). */
::method asText unguarded
  expose fname params defaults restName isArrow isAsync isGenerator inClass
  if inClass == 1 then return strip("class" fname) "{ [Rexxmas code] }"
  list = ""
  do i = 1 to params~items
    one = "{}"
    if params[i]~hasIndex("name") then one = params[i]["name"]
    if defaults~isA(.array) then if defaults~hasIndex(i) then if defaults[i]~identityHash \== .nil~identityHash then one = one "= 0"
    list = list || ", " || one
  end
  if restName~identityHash \== .nil~identityHash then do
    one = "{}"
    if restName~isA(.String) then one = restName
    else if restName~hasIndex("name") then one = restName["name"]
    list = list || ", ..." || one
  end
  list = "("substr(list, 3)")"
  start = copies("async ", isAsync)
  if isArrow then return start || list "=> { [Rexxmas code] }"
  return start"function"copies("*", isGenerator) fname || list "{ [Rexxmas code] }"

/* length, name, prototype (and arguments and caller of a strict function) are a
   function's own properties. Most functions are made, called and dropped and
   nobody looks at those: they are made when somebody does. Every method that
   reads or writes the properties of this object comes through here first. */
::method ownPropertiesNow unguarded
  expose pending fname arity constructable objectProto poison
  if \pending then return self
  pending = 0
  dummy = self~defineData("length", .JSNumber~new(arity), 0, 0, 1)
  dummy = self~defineData("name", .JSString~new(fname), 0, 0, 1)
  if constructable then do
    protoObj = .JSObject~new(objectProto, "Object")
    protoObj~defineHidden("constructor", self)
    dummy = self~defineData("prototype", protoObj, 1, 0, 0)
  end
  if poison~identityHash \== .nil~identityHash then do
    dummy = self~defineAccessor("arguments", poison, poison, 0, 1)
    dummy = self~defineAccessor("caller", poison, poison, 0, 1)
  end
  return self

/* f.call, f.apply, f.bind and what else is not the function's own: from the prototype */
::method jsGet unguarded
  expose pending
  use arg key, receiver = .nil
  if pending then do
    if key~isA(.String) then if wordpos(key, "length name prototype arguments caller") = 0 then do
      if receiver~identityHash == .nil~identityHash then receiver = self
      above = self~getProto
      if above~isObject then return above~jsGet(key, receiver)
      return .JSUndefined~instance
    end
    self~ownPropertiesNow
  end
  forward class (super)

::method rawProps unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method rawKeyOrder unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method setKeyOrder unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method rawDescriptors unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method clearOwnProperties unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method descEntry unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method keepDesc unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method ownDescriptor unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsDefineOwn unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method defineData unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method defineAccessor unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsGetOwn unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsHasOwn unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method createDataProperty unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsSet unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method removePropsEntry unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsDelete unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsKeys unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsOwnKeysAll unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsSymbolKeys unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method registerDispatch unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method removeDispatch unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method dispatchIdFor unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method methodDispatchTable unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)
::method jsLookupCI unguarded
  expose pending
  if pending then self~ownPropertiesNow
  forward class (super)

::method fname unguarded
  expose fname
  return fname

::method params unguarded
  expose params
  return params

::method defaults unguarded
  expose defaults
  return defaults

::method restName unguarded
  expose restName
  return restName

::method body unguarded
  expose body
  return body

::method closureEnv unguarded
  expose env
  return env

::method isArrow unguarded
  expose isArrow
  return isArrow

::method nativeName unguarded
  expose nativeName
  return nativeName

::method constructable unguarded
  expose constructable
  return constructable

::method exprBody unguarded
  expose exprBody
  return exprBody

::method sourceText unguarded
  expose sourceText
  return sourceText

::method isAsync unguarded
  expose isAsync
  return isAsync

::method isGenerator unguarded
  expose isGenerator
  return isGenerator

::method isStrict unguarded
  expose isStrict
  return isStrict

::method homeObject unguarded
  expose homeObject
  return homeObject

::method setHomeObject unguarded
  expose homeObject plan
  use strict arg obj
  homeObject = obj
  drop plan
  return self

/* What a call needs to know of this function, in one array and asked for once:
   1 kind (0 an ordinary function with a body; 1 anything else: native, generator,
     async, the constructor of a class, a proxy)
   2 scope it was made in   3 arrow   4 strict   5 its own name if only it knows it, else .nil
   6 home object   7 parameters   8 defaults   9 rest   10 body   11 the body is an expression
   12 the parameters are plain names with no defaults: their kinds as JSEnv keeps them, else .nil */
::method plan unguarded
  expose plan fname params defaults restName body env isArrow nativeName exprBody isAsync isGenerator isStrict homeObject inClass selfBound
  if var("plan") then return plan
  p = .array~new(12)
  p[1] = \(nativeName~identityHash == .nil~identityHash & \isGenerator & \isAsync & \inClass & \self~isA(.JSProxy))
  p[2] = env
  p[3] = isArrow
  p[4] = isStrict
  p[5] = .nil
  if selfBound then p[5] = fname
  p[6] = homeObject
  p[7] = params
  p[8] = defaults
  p[9] = restName
  p[10] = body
  p[11] = exprBody
  p[12] = .nil
  if restName~identityHash == .nil~identityHash then do
    text = ""
    seen = " "
    if selfBound then seen = " " || fname || " "
    plain = 1
    do i = 1 to params~items while plain
      name = params[i]
      if \name~isA(.String) then plain = 0
      else if seen~pos(" " || name || " ") > 0 then plain = 0
      else if defaults~identityHash \== .nil~identityHash then if defaults[i]~identityHash \== .nil~identityHash then plain = 0
      if plain then do
        seen = seen || name || " "
        text = text || name || "=param "
      end
    end
    if plain then p[12] = text
  end
  plan = p
  return p

/* made by class { }: only new may call it */
::method inClass unguarded
  expose inClass
  return inClass
::method setInClass unguarded
  expose inClass plan
  inClass = 1
  drop plan
  return self

/* function f() { ... f() ... } as an expression: only it knows its name */
::method selfBound unguarded
  expose selfBound
  return selfBound

/* ---- lexical environments ---- */

/* The global object. A name of the program and the property of that name are
   one thing: var x = 1; this.x = 2; x is 2. */
::class JSGlobalObject public subclass JSObject
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method setNames unguarded
  expose names
  use strict arg names
::method jsSet unguarded
  expose names
  use arg key, value, receiver = .nil
  out = self~jsSet:super(key, value, receiver)
  if \var("names") then return out
  if key~isA(.JSSymbol) then return out
  if names~hasOwn(key) then if wordpos(names~kindOf(key), "let const class import") = 0 then ,
    if names~getOwn(key)~identityHash \== value~identityHash then names~declare(key, value)
  return out
::method jsDelete unguarded
  expose names
  use strict arg key
  out = self~jsDelete:super(key)
  if \out | \var("names") then return out
  if \key~isA(.JSSymbol) then if names~hasOwn(key) then if wordpos(names~kindOf(key), "let const class import") = 0 then names~removeBinding(key)
  return out

::class JSTdz public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"

/* The entries of a Map or a Set (and of the weak ones): an array of directories
   key, value, deleted, in the order they were put in, as before. New: a table
   from each key to its place, so that get, has, set and delete do not read the
   whole list (Vue keeps every reactive object in one WeakMap; with 10,000
   entries each look took 10,000 comparisons). Entries that somebody appends to
   the array itself are taken into the table at the next look. */
::class JSEntryList public subclass Array
::method init unguarded
  expose places done
  places = .stringTable~new
  done = 0
  forward class (super)
/* one text for each value that Map and Set take for the same key */
::method keyOf class unguarded
  use strict arg v
  if v~isObject then return "o" || v~identityHash
  if v~isA(.JSString) then return "s" || v~value
  if v~isA(.JSNumber) then do
    x = v~value
    if \datatype(x, "N") then return "n" || x        /* NaN, Infinity */
    numeric digits 17
    return "n" || x / 1
  end
  if v~isA(.JSBoolean) then return "b" || v~value
  if v~isA(.JSUndefined) then return "u"
  if v~isA(.JSNull) then return "l"
  if v~isA(.JSBigInt) then return "i" || v~value
  return "x" || v~identityHash                       /* a symbol */
::method catchUp private unguarded
  expose places done
  n = self~items
  do i = done + 1 to n
    e = self[i]
    if \e["deleted"] then places[.JSEntryList~keyOf(e["key"])] = i
  end
  done = n
/* the place of the live entry with this key, 0 if there is none; .nil if the
   table cannot say and the list has to be read */
::method placeOf unguarded
  expose places done
  use strict arg key
  if done \== self~items then self~catchUp
  text = .JSEntryList~keyOf(key)
  i = places[text]
  if i~identityHash == .nil~identityHash then return 0
  e = self[i]
  if e["deleted"] then do
    places~remove(text)
    return 0
  end
  return i
::method liveItems unguarded
  expose places done
  if done \== self~items then self~catchUp
  return places~items
/* the entry at this place has been marked as deleted */
::method gone unguarded
  expose places done
  use strict arg key
  if done \== self~items then self~catchUp
  places~remove(.JSEntryList~keyOf(key))
::method allGone unguarded
  expose places done
  places~empty
  done = self~items

::class JSEnv public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
/* Binding kinds (var/function/let/const/class/param/catch/
   globalObject/bare) are tracked beside values so `delete name`
   can tell a non-configurable var/function global binding from a
   configurable bare-assignment global and from declarative
   let/const bindings, which delete must refuse. */
::method init unguarded
  expose vars kinds parent funcEnv thisVal hasThis strictFlag
  use arg parentArg = .nil, funcEnvArg = .nil
  strictFlag = 0
  if parentArg~identityHash \== .nil~identityHash then strictFlag = parentArg~isStrict
  vars = .table~new
  kinds = " "                            /* " name=kind name=kind ", a table when it is long */
  parent = parentArg
  if funcEnvArg~identityHash == .nil~identityHash then funcEnv = self
  else funcEnv = funcEnvArg
  thisVal = .nil
  hasThis = 0

::method parentEnv unguarded
  expose parent
  return parent

::method functionEnv unguarded
  expose funcEnv
  return funcEnv

/* the scope that "this" comes from: that of the nearest function which is
   not an arrow, or of a field of a class */
::method thisEnv unguarded
  expose hasThis parent
  if hasThis then return self
  if parent~identityHash \== .nil~identityHash then return parent~thisEnv
  return self

::method declare unguarded
  expose vars kinds
  use arg name, value, kind = ""
  vars[name] = value
  if kind \== "" then self~setKind(name, kind)
  return value
::method setKind private unguarded
  expose kinds
  use strict arg name, kind
  if kinds~isA(.Table) then do
    kinds[name] = kind
    return
  end
  p = kinds~pos(" " || name || "=")
  if p > 0 then do
    q = kinds~pos(" ", p + 1)
    kinds = kinds~left(p - 1) || " " || name || "=" || kind || kinds~substr(q)
    return
  end
  kinds = kinds || name || "=" || kind || " "
  if kinds~length < 600 then return
  t = .table~new
  do w over kinds~makeArray(" ")
    if w == "" then iterate
    q = w~lastPos("=")
    t[w~left(q - 1)] = w~substr(q + 1)
  end
  kinds = t

::method ownNames unguarded
  expose vars
  return vars~allIndexes

/* the arguments of a call, for parameters that are plain names; kindsText as
   " a=param b=param " without the first blank */
::method bindParams unguarded
  expose vars kinds
  use strict arg names, args, kindsText
  given = args~items
  do i = 1 to names~items
    if i <= given then vars[names[i]] = args[i]
    else vars[names[i]] = .JSUndefined~instance
  end
  if kinds~isA(.String) then kinds = kinds || kindsText
  else do name over names
    kinds[name] = "param"
  end
::method declareVar unguarded
  expose funcEnv
  use strict arg name
  if \funcEnv~hasOwn(name) then funcEnv~declare(name, .JSUndefined~instance, "var")
  return self

::method kindOf unguarded
  expose kinds
  use strict arg name
  if kinds~isA(.Table) then do
    if kinds~hasIndex(name) then return kinds[name]
    return ""
  end
  p = kinds~pos(" " || name || "=")
  if p = 0 then return ""
  p = p + name~length + 2
  return kinds~substr(p, kinds~pos(" ", p) - p)

::method removeBinding unguarded
  expose vars kinds
  use strict arg name
  vars~remove(name)
  if kinds~isA(.Table) then kinds~remove(name)
  else if self~kindOf(name) \== "" then do
    p = kinds~pos(" " || name || "=")
    kinds = kinds~left(p - 1) || kinds~substr(kinds~pos(" ", p + 1))
  end
  return self

::method hasOwn unguarded
  expose vars
  use strict arg name
  return vars~hasIndex(name)

::method getOwn unguarded
  expose vars
  use strict arg name
  if vars~hasIndex(name) then return vars[name]
  return .nil

::method lookupEnv unguarded
  use strict arg name
  cur = self
  do while cur~identityHash \== .nil~identityHash
    if cur~hasOwn(name) then return cur
    cur = cur~parentEnv
  end
  return .nil

::method get unguarded
  expose vars parent
  use strict arg name
  v = vars[name]
  if v~identityHash \== .nil~identityHash then return v
  if parent~identityHash == .nil~identityHash then return .nil
  return parent~get(name)

/* Gives a name its new value where nothing else has to be thought of; 0: not
   done (a constant, a name that has no value yet, a global one, none at all). */
::method assignPlainly unguarded
  expose vars kinds parent
  use strict arg name, value
  if parent~identityHash == .nil~identityHash then return 0
  if \vars~hasIndex(name) then return parent~assignPlainly(name, value)
  if kinds~isA(.String) then if kinds~pos("=const ") = 0 then if kinds~pos("=import ") = 0 then do
    if vars[name]~isA(.JSTdz) then return 0
    vars[name] = value
    return 1
  end
  if wordpos(self~kindOf(name), "const import") > 0 then return 0
  if vars[name]~isA(.JSTdz) then return 0
  vars[name] = value
  return 1

::method set unguarded
  use strict arg name, value
  cur = self
  do while cur~identityHash \== .nil~identityHash
    if cur~hasOwn(name) then do
      cur~declare(name, value)
      return 1
    end
    cur = cur~parentEnv
  end
  return 0

::method ownerOf unguarded
  use strict arg name
  return self~lookupEnv(name)

::method setThis unguarded
  expose thisVal hasThis
  use strict arg value
  thisVal = value
  hasThis = 1
  return self

::method isStrict unguarded
  expose strictFlag
  return strictFlag

::method setStrict unguarded
  expose strictFlag
  use strict arg v
  strictFlag = v
  return self

::method getThis unguarded
  expose thisVal hasThis parent
  if hasThis then return thisVal
  if parent~identityHash \== .nil~identityHash then return parent~getThis
  return .JSUndefined~instance

/* with (object) { }: the object's properties are names there. */
::class JSWithEnv public subclass JSEnv
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose object
  use strict arg parent, object
  self~init:super(parent, parent~functionEnv)
::method hasOwn unguarded
  expose object
  use strict arg name
  if left(name, 2) == "[[" then return 0
  return object~jsHas(name)
::method withValue unguarded
  expose object
  return object
::method getOwn unguarded
  expose object
  use strict arg name
  if left(name, 2) == "[[" then return .nil
  if \object~jsHas(name) then return .nil
  return object~jsGet(name)
::method get unguarded
  use strict arg name
  v = self~getOwn(name)
  if v~identityHash \== .nil~identityHash then return v
  return self~parentEnv~get(name)
::method assignPlainly unguarded
  use strict arg name, value
  if self~hasOwn(name) then return 0
  return self~parentEnv~assignPlainly(name, value)
::method declare unguarded
  expose object
  use arg name, value, kind = ""
  object~jsSet(name, value)
  return value

/* ---- internal call argument wrapper ----
   The evaluator sends generated-id messages with JS arguments
   wrapped in JSCallArgs, so unknown can tell internal dispatch
   (preserve JS values exactly) from Rexx-side dispatch (convert). */

::class JSCallArgs public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose items
  use strict arg items
::method items unguarded
  expose items
  return items

/* ---- the single registered method dispatch class ---- */

::class JSMethodDispatch public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"

::method nextObjectId class unguarded
  expose objectCounter
  if \var("objectCounter") then objectCounter = 0
  objectCounter = objectCounter + 1
  return "jsobj"right(objectCounter, 18, "0")

::method nextMethodId class unguarded
  expose methodCounter
  if \var("methodCounter") then methodCounter = 0
  methodCounter = methodCounter + 1
  return "jsmethod"right(methodCounter, 18, "0")

::method setInterpreter class unguarded
  expose interp
  use strict arg newInterp
  interp = newInterp
  /* package classes are not in .environment, so publish the active
     interpreter there for JSConvert/JSValue to find */
  .environment["REXXMAS.INTERPRETER"] = newInterp
  .environment["REXXMAS.DISPATCH"] = .JSMethodDispatch
  return self

::method interpreter class unguarded
  expose interp
  if \var("interp") then return .nil
  return interp

::method register class unguarded
  expose table byFunction interp byEngine
  use strict arg owner, exactName, func
  if \var("table") then table = .table~new
  if \var("byFunction") then byFunction = .identityTable~new
  id = .JSMethodDispatch~nextMethodId
  d = .directory~new
  d["id"] = id
  d["name"] = exactName
  d["function"] = func
  d["owner"] = owner
  d["ownerId"] = owner~jsObjId
  table[id] = d
  if var("interp") then do
    if \var("byEngine") then byEngine = .identityTable~new
    if \byEngine~hasIndex(interp) then byEngine[interp] = .array~new
    byEngine[interp]~append(id)
  end
  if byFunction~hasIndex(func) then byFunction[func]~append(d)
  else byFunction[func] = .array~of(d)
  return id

/* an engine is done with: what it registered would hold it, and all it made */
::method forgetEngine class unguarded
  expose table byFunction byEngine interp
  use strict arg engine
  if \var("byEngine") then return self
  if \byEngine~hasIndex(engine) then return self
  do id over byEngine[engine]
    if \table~hasIndex(id) then iterate
    func = table[id]["function"]
    table~remove(id)
    if byFunction~hasIndex(func) then byFunction~remove(func)
  end
  byEngine~remove(engine)
  if interp~identityHash == engine~identityHash then do
    drop interp
    if .environment["REXXMAS.INTERPRETER"]~identityHash == engine~identityHash then .environment~remove("REXXMAS.INTERPRETER")
  end
  return self
::method registeredCount class unguarded     /* for tests: how much is held */
  expose table
  if \var("table") then return 0
  return table~items
::method unregister class unguarded
  expose table byFunction
  use strict arg id
  if \var("table") then return self
  if table~hasIndex(id) then do
    record = table[id]
    func = record["function"]
    if \var("byFunction") then byFunction = .identityTable~new
    if byFunction~hasIndex(func) then do
      kept = .array~new
      do entry over byFunction[func]
        if entry["id"] \== id then kept~append(entry)
      end
      if kept~items = 0 then byFunction~remove(func)
      else byFunction[func] = kept
    end
  end
  table~remove(id)
  return self

/* Every live registry record naming this exact function object.
   This is what lets a security manager examine a captured
   reference (var f = miner.mine; f()) against the registry:
   the call carries no property name, but the function identity
   still resolves to the records that named it. */
::method recordsForFunction class unguarded
  expose byFunction
  use strict arg func
  if \var("byFunction") then return .array~new
  if byFunction~hasIndex(func) then return byFunction[func]~copy
  return .array~new

::method lookup class unguarded
  expose table
  use strict arg id
  if \var("table") then return .nil
  if table~hasIndex(id) then return table[id]
  return .nil

::method entries class unguarded
  expose table
  out = .array~new
  if \var("table") then return out
  sup = table~supplier
  do while sup~available
    out~append(sup~item)
    sup~next
  end
  return out

::method describe class unguarded
  lines = .array~new
  do entry over .JSMethodDispatch~entries
    lines~append(entry["id"]" -> "entry["ownerId"]"."entry["name"])
  end
  lines~sort
  return lines~toString("L", "0a"x)

/* Dispatch by generated id. The id is matched exactly (the ooRexx
   message name arrives uppercased, so the canonical lowercase id
   is recovered by lowercasing the prefix; the digits are exact).
   The registered owner must be the receiver or on its prototype
   chain; a stale or foreign id fails cleanly. */
::method dispatchById class unguarded
  use strict arg receiver, id, args
  record = .JSMethodDispatch~lookup(id)
  if record~identityHash == .nil~identityHash then do
    raised = .array~of("TypeError: unknown or stale dispatch id "id)
    raise syntax 93.900 additional (raised)
  end
  if \.JSMethodDispatch~ownerApplies(record["owner"], receiver) then do
    raised = .array~of("TypeError: dispatch id "id" ("record["name"]") does not apply to this receiver")
    raise syntax 93.900 additional (raised)
  end
  func = record["function"]
  interp = .JSMethodDispatch~interpreter
  internal = 0
  if args~items = 1 then do
    if args[1]~isA(.JSCallArgs) then internal = 1
  end
  if interp~identityHash \== .nil~identityHash then do
    manager = interp~securityManager
    if manager~identityHash \== .nil~identityHash then do
      decision = manager~examine(func, receiver, "unknown", record)
      if decision["action"] = "deny" then do
        raised = .array~of("TypeError: SecurityManager denied "decision["name"]": "decision["reason"])
        raise syntax 93.900 additional (raised)
      end
      if decision["action"] = "stub" then do
        if internal then return manager~stubValueOrUndefined
        return .JSConvert~toRexx(manager~stubValueOrUndefined)
      end
    end
  end
  if internal then return interp~callFunction(func, receiver, args[1]~items, 1)
  return .JSMethodDispatch~callFunctionValue(receiver, func, args, 1)

::method ownerApplies class unguarded
  use strict arg owner, receiver
  if receiver~isObject then do
    cur = receiver
    do while cur~isObject
      if cur~identityHash == owner~identityHash then return 1
      cur = cur~getProto
    end
    return 0
  end
  /* primitive receiver: owner must be on its prototype chain,
     which the evaluator has already established; accept */
  return 1

::method callFunctionValue class unguarded
  use arg receiver, func, rexxArgs, securityChecked = 0
  interp = .JSMethodDispatch~interpreter
  if interp~identityHash == .nil~identityHash then do
    raised = .array~of("Rexxmas: no interpreter registered for ooRexx-side dispatch")
    raise syntax 93.900 additional (raised)
  end
  jsArgs = .array~new
  do a over rexxArgs
    jsArgs~append(.JSConvert~fromRexx(a))
  end
  out = interp~callFunction(func, receiver, jsArgs, securityChecked)
  return .JSConvert~toRexx(out)


/* ---- security manager: policy on the dispatch flow ----
   Design: Tom Dyer (22 Dec 2026). A security-manager policy sits
   on both entry points through which JS invocation flows: the
   UNKNOWN method (Rexx-side dispatch by generated id, and host
   unknown) and the evaluator's callMethod/callFunction (JS-side
   calls, including captured references, which carry no property
   name). Each invocation is examined against the dispatch
   registry -- the records naming that exact function object --
   and the manager adjusts its own policy from what it observes:
   a watched function that crosses its call limit is throttled by
   identity, so renaming the property, capturing the reference
   beforehand, or reaching it from ooRexx does not evade the
   decision. Adjustments and denials are recorded in a ledger.

   No manager installed = no examination and no overhead; the
   engine's ordinary semantics are unchanged. Installing one is
   the MCP/sandbox mode switch. Actions: "deny" raises a JS
   TypeError naming the manager; "stub" returns a configured JS
   value (undefined by default) without running the function.

   Limits: watch(name, n) allows n calls to functions the
   registry (or the function itself) names `name`, then throttles
   that function identity. setPerFunctionLimit(n) applies the
   same to every function, natives included -- aggressive, and
   internal helpers count, so prefer watch() for named suspects.
   setTotalCallLimit(n) budgets all examined calls.
   setLoopLimit(n) budgets loop iterations in the evaluator, for
   loops that never dispatch at all. deny(name) refuses from the
   first call. pardon/reset methods relax policy explicitly;
   nothing relaxes itself silently. */

::class JSSecurityManager public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose deniedNames watchedNames profiles ledgerEntries totalCalls loopCount loopLimit totalLimit perFunctionLimit hotAction stubValue deniedFunctions throttledFunctions sequence totalTripped loopTripped timeLimit windowStart timeTripped depthLimit allowed
  use arg options = .nil
  allowed = self~decision("allow", "", "", 0, "", .array~new, .array~new)    /* the usual answer */
  deniedNames = .table~new
  watchedNames = .table~new
  profiles = .identityTable~new
  ledgerEntries = .array~new
  deniedFunctions = .identityTable~new
  throttledFunctions = .identityTable~new
  totalCalls = 0
  loopCount = 0
  loopLimit = 0
  totalLimit = 0
  perFunctionLimit = 0
  hotAction = "deny"
  stubValue = .nil
  sequence = 0
  totalTripped = 0
  loopTripped = 0
  timeLimit = 0
  depthLimit = 0
  windowStart = 0
  timeTripped = 0
  if options~identityHash \== .nil~identityHash then do
    if options~hasIndex("totalCallLimit") then totalLimit = options["totalCallLimit"]
    if options~hasIndex("loopLimit") then loopLimit = options["loopLimit"]
    if options~hasIndex("perFunctionLimit") then perFunctionLimit = options["perFunctionLimit"]
    if options~hasIndex("timeLimit") then timeLimit = options["timeLimit"]
    if options~hasIndex("depthLimit") then depthLimit = options["depthLimit"]
    if options~hasIndex("action") then self~setAction(options["action"])
    if options~hasIndex("stubValue") then stubValue = options["stubValue"]
  end
  return self

::method deny unguarded
  expose deniedNames
  use strict arg name
  deniedNames[name] = 1
  return self

::method watch unguarded
  expose watchedNames
  use strict arg name, limit
  watchedNames[name] = limit
  return self

::method setTotalCallLimit unguarded
  expose totalLimit
  use strict arg limit
  totalLimit = limit
  return self

::method setLoopLimit unguarded
  expose loopLimit
  use strict arg limit
  loopLimit = limit
  return self

/* Wall-clock budget for one window, in seconds (fractions
   allowed); 0 = no time budget. The window arms on the first
   examined call or loop iteration after construction or
   resetCounts, so a resident host resets per query and each
   query gets its own allowance. Checked every 128 loop
   iterations and every 128 examined calls: a runaway loop or
   dispatch storm is stopped near the limit, but a long stretch
   of plain statements with neither loops nor calls (a 20,000-way
   if-chain) is only caught at its next loop or call. */
::method setTimeLimit unguarded
  expose timeLimit
  use strict arg limit
  timeLimit = limit
  return self

/* How deep JS functions may call each other; 0 = no limit. A time budget
   alone stops deep recursion late: unwinding a thousand frames took 30
   seconds (TIME-BUDGET.md). JS sees the RangeError it would expect. */
::method setDepthLimit unguarded
  expose depthLimit
  use strict arg limit
  depthLimit = limit
  return self
::method depthLimit unguarded
  expose depthLimit
  return depthLimit

::method setPerFunctionLimit unguarded
  expose perFunctionLimit
  use strict arg limit
  perFunctionLimit = limit
  return self

::method setAction unguarded
  expose hotAction
  use strict arg action
  if action \= "deny", action \= "stub" then do
    raised = .array~of("SecurityManager action must be deny or stub")
    raise syntax 93.900 additional (raised)
  end
  hotAction = action
  return self

::method setStubValue unguarded
  expose stubValue
  use strict arg value
  stubValue = value
  return self

::method stubValueOrUndefined unguarded
  expose stubValue
  if stubValue~identityHash == .nil~identityHash then return .JSUndefined~instance
  return stubValue

::method denyFunction unguarded
  expose deniedFunctions
  use arg func, reason = "denied by identity"
  deniedFunctions[func] = reason
  return self

::method pardonFunction unguarded
  expose deniedFunctions throttledFunctions
  use strict arg func
  deniedFunctions~remove(func)
  throttledFunctions~remove(func)
  return self

::method pardonName unguarded
  expose deniedNames watchedNames
  use strict arg name
  deniedNames~remove(name)
  watchedNames~remove(name)
  return self

/* Clear observation counts; policy and self-adjustments stand. */
::method resetCounts unguarded
  expose profiles totalCalls loopCount totalTripped loopTripped windowStart timeTripped givenBack
  profiles = .identityTable~new
  totalCalls = 0
  loopCount = 0
  totalTripped = 0
  loopTripped = 0
  windowStart = 0
  givenBack = 0
  timeTripped = 0
  return self

/* Seconds since the epoch with microsecond resolution.
   .DateTime ticks are whole seconds; microseconds carries the
   fraction. Not time("E"): that timer belongs to the host
   program, and reading or resetting it would disturb it. */
::method nowSeconds unguarded
  numeric digits 17
  now = .DateTime~new
  return now~ticks + now~microseconds / 1000000

/* seconds since the first call of this window, 0 before it */
::method windowSeconds unguarded
  expose windowStart
  numeric digits 17
  if windowStart = 0 then return 0
  return self~nowSeconds - windowStart

/* Time that was not spent on running scripts. */
::method giveBack unguarded
  expose timeLimit windowStart givenBack
  use strict arg seconds
  numeric digits 17
  if \var("givenBack") then givenBack = 0
  if timeLimit <= 0 then return
  if windowStart = 0 then return                 /* nothing has run yet */
  more = max(0, min(seconds, 3 * timeLimit - givenBack))
  givenBack = givenBack + more
  windowStart = windowStart + more

/* .nil while inside the time budget (arming the window on
   first sight); a deny decision once it is exhausted. */
::method timeDecision unguarded
  expose timeLimit windowStart timeTripped
  use strict arg name, via, count
  if timeLimit <= 0 then return .nil
  numeric digits 17
  now = self~nowSeconds
  if windowStart = 0 then do
    windowStart = now
    return .nil
  end
  elapsed = now - windowStart
  if elapsed <= timeLimit then return .nil
  reason = "time budget of "timeLimit" seconds exhausted ("format(elapsed, , 3)" seconds elapsed)"
  if \timeTripped then do
    timeTripped = 1
    self~recordLedger("policy-adjustment", name, via, count, "deny", reason)
  end
  return self~decision("deny", name, via, count, reason, .array~new, .array~new)

/* The time budget is used up: until resetCounts nothing more runs, and a
   script cannot catch it. A loop that caught the error went on for ever. */
::method stopped unguarded
  expose timeTripped
  return timeTripped

/* Undo self-adjustments (throttles and identity denials learned
   from observation). Explicit deny(name)/watch() policy stands. */
::method resetPolicyAdjustments unguarded
  expose deniedFunctions throttledFunctions
  deniedFunctions = .identityTable~new
  throttledFunctions = .identityTable~new
  return self

::method ledger unguarded
  expose ledgerEntries
  return ledgerEntries~copy

::method report unguarded
  expose totalCalls loopCount ledgerEntries throttledFunctions deniedFunctions profiles timeLimit windowStart
  out = .directory~new
  out["totalCalls"] = totalCalls
  out["loopIterations"] = loopCount
  out["profiledFunctions"] = profiles~items
  out["throttledFunctions"] = throttledFunctions~items
  out["deniedFunctions"] = deniedFunctions~items
  out["ledgerEntries"] = ledgerEntries~items
  out["timeLimitSeconds"] = timeLimit
  if windowStart = 0 then out["windowElapsedSeconds"] = 0
  else do
    numeric digits 17
    out["windowElapsedSeconds"] = self~nowSeconds - windowStart
  end
  return out

::method recordLedger unguarded
  expose ledgerEntries sequence
  use strict arg event, name, via, count, action, reason
  sequence = sequence + 1
  entry = .directory~new
  entry["seq"] = sequence
  entry["event"] = event
  entry["name"] = name
  entry["via"] = via
  entry["count"] = count
  entry["action"] = action
  entry["reason"] = reason
  ledgerEntries~append(entry)
  if ledgerEntries~items > 1000 then ledgerEntries~delete(1)
  return entry

::method decision unguarded
  use strict arg action, name, via, count, reason, names, registryIds
  out = .directory~new
  out["action"] = action
  out["name"] = name
  out["via"] = via
  out["count"] = count
  out["reason"] = reason
  out["names"] = names
  out["registryIds"] = registryIds
  return out

/* Examine one invocation. record is the dispatch registry record
   when the call arrived by generated id / method lookup, else
   .nil; either way the registry is consulted by function
   identity, so captured references are examined on the same
   terms as method calls. */
::method hasRules unguarded
  /* is there a rule for which a function has to be known? */
  expose deniedNames watchedNames totalLimit perFunctionLimit deniedFunctions throttledFunctions
  return deniedNames~items + watchedNames~items + perFunctionLimit + totalLimit + deniedFunctions~items + throttledFunctions~items > 0
::method examine unguarded
  expose deniedNames watchedNames profiles totalCalls totalLimit perFunctionLimit hotAction deniedFunctions throttledFunctions totalTripped timeTripped allowed
  use arg func, receiver, via, record = .nil
  totalCalls = totalCalls + 1
  if timeTripped | totalCalls = 1 | totalCalls // 128 = 0 then do
    timed = self~timeDecision("call", via, totalCalls)
    if timed~identityHash \== .nil~identityHash then return timed
  end
  /* with no rule about any function there is nothing to look up */
  if deniedNames~items + watchedNames~items + perFunctionLimit + totalLimit + deniedFunctions~items + throttledFunctions~items = 0 then return allowed
  names = .array~new
  registryIds = .array~new
  do entry over .JSMethodDispatch~recordsForFunction(func)
    registryIds~append(entry["id"])
    /* Every function is registered as "constructor" on its own
       prototype; that record names the machinery, not the
       function, and must not make deny("constructor") universal
       or mask the real name. An explicit constructor call still
       arrives with its record and is examined under that name. */
    entryName = self~plainName(entry["name"])
    if entryName \== "constructor" then do
      if \names~hasItem(entryName) then names~append(entryName)
    end
  end
  if record~identityHash \== .nil~identityHash then do
    if \registryIds~hasItem(record["id"]) then registryIds~append(record["id"])
    recordName = self~plainName(record["name"])
    if \names~hasItem(recordName) then names~append(recordName)
  end
  if func~fname \== "" then do
    if \names~hasItem(func~fname) then names~append(func~fname)
  end
  if func~nativeName~identityHash \== .nil~identityHash then do
    if \names~hasItem(func~nativeName) then names~append(func~nativeName)
  end
  displayName = "anonymous"
  if names~items > 0 then displayName = names[1]
  if profiles~hasIndex(func) then profile = profiles[func]
  else do
    profile = .directory~new
    profile["count"] = 0
    profiles[func] = profile
  end
  profile["count"] = profile["count"] + 1
  profile["names"] = names
  count = profile["count"]
  if deniedFunctions~hasIndex(func) then do
    reason = deniedFunctions[func]
    self~recordLedger("denied", displayName, via, count, "deny", reason)
    return self~decision("deny", displayName, via, count, reason, names, registryIds)
  end
  if throttledFunctions~hasIndex(func) then do
    reason = throttledFunctions[func]
    self~recordLedger("throttled", displayName, via, count, hotAction, reason)
    return self~decision(hotAction, displayName, via, count, reason, names, registryIds)
  end
  do name over names
    if deniedNames~hasIndex(name) then do
      reason = "name '"name"' is denied by policy"
      deniedFunctions[func] = reason
      self~recordLedger("policy-adjustment", name, via, count, "deny", reason)
      return self~decision("deny", name, via, count, reason, names, registryIds)
    end
  end
  limit = perFunctionLimit
  limitName = displayName
  do name over names
    if watchedNames~hasIndex(name) then do
      watched = watchedNames[name]
      if limit = 0 then do
        limit = watched
        limitName = name
      end
      else if watched < limit then do
        limit = watched
        limitName = name
      end
    end
  end
  if limit > 0 then do
    if count > limit then do
      reason = "'"limitName"' crossed its call limit of "limit" and was throttled by identity"
      throttledFunctions[func] = reason
      self~recordLedger("policy-adjustment", limitName, via, count, hotAction, reason)
      return self~decision(hotAction, limitName, via, count, reason, names, registryIds)
    end
  end
  if totalLimit > 0 then do
    if totalCalls > totalLimit then do
      reason = "total call budget of "totalLimit" exhausted"
      if \totalTripped then do
        totalTripped = 1
        self~recordLedger("policy-adjustment", displayName, via, count, hotAction, reason)
      end
      return self~decision(hotAction, displayName, via, count, reason, names, registryIds)
    end
  end
  return self~decision("allow", displayName, via, count, "", names, registryIds)

/* A method may be named by a symbol; comparing a symbol answers a JSBoolean,
   which IF refuses, so its text is used here. */
::method plainName unguarded
  use strict arg name
  if name~isA(.JSValue) then return .JSConvert~inspect(name)
  return name

/* Host-object unknown dispatch carries a Rexx method name, not a
   JS function. Exact name and its lowercase form are checked, so
   deny("ping") covers the uppercased ooRexx message PING. */
::method examineName unguarded
  expose deniedNames totalCalls
  use strict arg name, via
  totalCalls = totalCalls + 1
  if deniedNames~hasIndex(name) then do
    reason = "host method '"name"' is denied by policy"
    self~recordLedger("denied", name, via, totalCalls, "deny", reason)
    return self~decision("deny", name, via, totalCalls, reason, .array~of(name), .array~new)
  end
  if deniedNames~hasIndex(lower(name)) then do
    reason = "host method '"lower(name)"' is denied by policy"
    self~recordLedger("denied", name, via, totalCalls, "deny", reason)
    return self~decision("deny", name, via, totalCalls, reason, .array~of(name), .array~new)
  end
  return self~decision("allow", name, via, totalCalls, "", .array~of(name), .array~new)

/* One loop iteration in the evaluator. Returns a decision; the
   interpreter raises on deny. Loops that never dispatch still
   flow past the manager here. */
::method loopTick unguarded
  expose loopCount loopLimit hotAction loopTripped timeTripped allowed
  use strict arg kind
  loopCount = loopCount + 1
  if timeTripped | loopCount = 1 | loopCount // 128 = 0 then do
    timed = self~timeDecision(kind, "loop", loopCount)
    if timed~identityHash \== .nil~identityHash then return timed
  end
  if loopLimit > 0 then do
    if loopCount > loopLimit then do
      reason = "loop iteration budget of "loopLimit" exhausted ("kind")"
      if \loopTripped then do
        loopTripped = 1
        self~recordLedger("policy-adjustment", kind, "loop", loopCount, "deny", reason)
      end
      return self~decision("deny", kind, "loop", loopCount, reason, .array~new, .array~new)
    end
  end
  return allowed


/* ---- host objects: the seam for the DOM ----
   A plain ooRexx host object is wrapped in JSHostObject and takes
   part in the same machinery. The precise contract is documented
   in README "Host seam (DOM/CSS contract)". In short:
   - JS property read: own JS property/descriptor first, then
     host~jsHostGet(key) if implemented (return .nil for absent;
     called on every read, so it behaves as a getter), then a
     host ooRexx method of that name surfaced as a native JS
     function, then the prototype chain.
   - JS property write: own accessor/data first, then
     host~jsHostSet(key, rexValue) if implemented and it returns
     true (setter behaviour), else an own JS property.
   - Values crossing host->JS convert with identity caching for
     ooRexx objects; JS->host unwraps host wrappers and passes
     JS functions/objects through as ooRexx objects.
   - Optional host hooks: jsHostHas(key), jsHostDelete(key),
     jsHostKeys() returning a Rexx array of string keys. */

::class JSHostObject public subclass JSObject
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method definesPlainly unguarded
  return 0
::method init unguarded
  expose host
  use strict arg hostArg, protoArg = .nil
  self~init:super(protoArg, "HostObject")
  host = hostArg

/* The names that a class of the page defines for this object (an element of the
   page's own): for those the object is an ordinary one, and the host is not asked. */
::method setClassNames unguarded
  expose classNames
  use strict arg names
  classNames = .stringTable~new
  do w over names~makeArray(" ")
    if w \== "" then classNames[w] = 1
  end
  return self

::method hostObject unguarded
  expose host
  return host

/* A host that stands for the whole program (a browser's window) has the
   global object as its twin: what the host does not know lives there. */
::method setTwin unguarded
  expose twin
  use strict arg twin
  return self
::method twinObject unguarded
  expose twin
  if var("twin") then return twin
  return .nil

/* What JS may call on a host object is what its class allows, never what
   ooRexx happens to have (Claude (Opus 5.6), 23 Dec 2026). This was a list
   of names to hide; INSTANCEMETHOD was not in it, and from there a page
   could reach .Package, .Stream and .Routine: files and a shell.
     1. A host with a jsHostMethods method answers a blank-separated list:
        those names are callable and no others.
     2. A host without one: methods written in an ooRexx source file only.
        Nothing from ooRexx's own classes, and nothing set on the one object.
   An instance of an ooRexx class (Method, Package, Stream, a class) has
   no callable name at all. */
::method hostMethodVisible unguarded
  expose host
  use strict arg key
  if key~isA(.JSSymbol) then return 0
  upperKey = upper(key)
  if upperKey == "JSHOSTMETHODS" then return 0
  if host~isA(.Class) then return 0
  if host~hasMethod("JSHOSTMETHODS") then do
    if wordpos(upperKey, upper(host~jsHostMethods)) = 0 then return 0
    return host~hasMethod(upperKey)
  end
  if wordpos(upperKey, "INIT UNINIT UNKNOWN JSHOSTGET JSHOSTSET JSHOSTHAS JSHOSTDELETE JSHOSTKEYS JSWRAPPER") > 0 then return 0
  return .JSHostObject~writtenHere(host, upperKey)

::method writtenHere class unguarded
  use strict arg host, upperKey
  if \host~hasMethod(upperKey) then return 0
  signal on syntax name notHere
  m = host~instanceMethod(upperKey)
  if m~identityHash == .nil~identityHash then return 0
  if m~isPrivate then return 0
  scope = m~scope
  if scope~identityHash == .nil~identityHash then return 0
  pkg = scope~package
  if pkg~identityHash == .nil~identityHash then return 0
  return pkg~name \== "REXX"
  notHere:
  return 0

::method hostGetValue unguarded
  expose host
  use strict arg key
  if host~hasMethod("JSHOSTGET") then do
    v = host~jsHostGet(key)
    if v~identityHash \== .nil~identityHash then return self~hostValue(key, v)
  end
  return .nil

/* ooRexx cannot tell the text "007" from the number 7. A host whose values
   are mostly text (a document) answers jsHostNumbers, the names that do hold
   numbers; every other String it gives is then text for JavaScript. */
::method hostValue unguarded
  expose host
  use strict arg key, v
  if v~class == .String then if host~hasMethod("JSHOSTNUMBERS") then ,
    if v~identityHash \== .true~identityHash & v~identityHash \== .false~identityHash then ,
      if wordpos(key, host~jsHostNumbers) = 0 then return .JSString~new(v)
  return .JSConvert~ensureValue(v)

::method ownDescriptor unguarded
  expose classNames
  use strict arg key
  d = self~ownDescriptor:super(key)
  if d~identityHash \== .nil~identityHash then return d
  if key~isA(.JSSymbol) then return .nil
  if var("classNames") then if classNames~hasIndex(key) then return .nil
  v = self~hostGetValue(key)
  if v~identityHash \== .nil~identityHash then do
    d = self~makeDesc("data", 1, 1, 1)
    d["value"] = v
    return d
  end
  if self~hostMethodVisible(key) then do
    d = self~makeDesc("data", 1, 0, 1)
    d["value"] = self~jsGet(key)
    return d
  end
  return .nil

::method jsGet unguarded
  expose classNames
  use arg key, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  if var("classNames") then if \key~isA(.JSSymbol) then if classNames~hasIndex(key) then return self~jsGet:super(key, receiver)
  if self~ownDescriptor:super(key)~identityHash \== .nil~identityHash then do
    return self~jsGet:super(key, receiver)
  end
  if \key~isA(.JSSymbol) then if key == "__proto__" then return self~getProto
  if \key~isA(.JSSymbol) then do
    v = self~hostGetValue(key)
    if v~identityHash \== .nil~identityHash then return v
    if self~hostMethodVisible(key) then do
      cached = self~jsGetOwn("[[hostfn:"key"]]")
      if cached~identityHash \== .nil~identityHash then return cached
      interp = .JSMethodDispatch~interpreter
      if interp~identityHash \== .nil~identityHash then fn = interp~makeNative(key, "host.call")
      else do
        cfg = .directory~new
        cfg["name"] = key
        cfg["native"] = "host.call"
        cfg["constructable"] = 0
        fn = .JSFunction~new(cfg)
      end
      fn~defineHidden("[[host]]", self)
      fn~defineHidden("[[hostKey]]", .JSString~new(key))
      self~defineHidden("[[hostfn:"key"]]", fn)
      self~registerDispatch(key, fn)
      return fn
    end
    other = self~twinObject
    if other~identityHash \== .nil~identityHash then return other~jsGet(key)
  end
  return self~jsGet:super(key, receiver)

::method jsHasOwn unguarded
  expose host classNames
  use strict arg key
  if self~jsHasOwn:super(key) then return 1
  if key~isA(.JSSymbol) then return 0
  if var("classNames") then if classNames~hasIndex(key) then return 0
  if host~hasMethod("JSHOSTHAS") then return host~jsHostHas(key)
  if self~hostGetValue(key)~identityHash \== .nil~identityHash then return 1
  if self~hostMethodVisible(key) then return 1
  other = self~twinObject
  if other~identityHash \== .nil~identityHash then return other~jsHasOwn(key)
  return 0

::method jsHas unguarded
  use strict arg key
  if self~jsHasOwn(key) then return 1
  protoObj = self~getProto
  if protoObj~isObject then return protoObj~jsHas(key)
  return 0

::method jsSet unguarded
  expose host classNames
  use arg key, value, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  if var("classNames") then if \key~isA(.JSSymbol) then if classNames~hasIndex(key) then return self~jsSet:super(key, value, receiver)
  if receiver~identityHash == self~identityHash then do
    if self~ownDescriptor:super(key)~identityHash == .nil~identityHash then do
      if \key~isA(.JSSymbol) then do
        if host~hasMethod("JSHOSTSET") then do
          if host~jsHostSet(key, .JSConvert~toRexx(value)) then return value
        end
        other = self~twinObject
        if other~identityHash \== .nil~identityHash then return other~jsSet(key, value)
      end
    end
  end
  return self~jsSet:super(key, value, receiver)

::method jsDelete unguarded
  expose host classNames
  use strict arg key
  if self~jsHasOwn:super(key) then return self~jsDelete:super(key)
  if var("classNames") then if \key~isA(.JSSymbol) then if classNames~hasIndex(key) then return 1
  if \key~isA(.JSSymbol) then do
    if host~hasMethod("JSHOSTDELETE") then return host~jsHostDelete(key)
    if self~hostGetValue(key)~identityHash \== .nil~identityHash then return 0
    interp = .JSMethodDispatch~interpreter
    if self~twinObject~identityHash \== .nil~identityHash then return interp~deleteBinding(interp~globalEnv, key)
  end
  return 1

::method jsKeys unguarded
  expose host
  out = self~jsKeys:super
  if host~hasMethod("JSHOSTKEYS") then do
    do k over host~jsHostKeys
      found = 0
      do existing over out
        if existing == k then found = 1
      end
      if \found then out~append(k)
    end
  end
  return out

::method jsOwnKeysAll unguarded
  expose host
  out = self~jsOwnKeysAll:super
  if host~hasMethod("JSHOSTKEYS") then do
    do k over host~jsHostKeys
      found = 0
      do existing over out
        if existing == k then found = 1
      end
      if \found then out~append(k)
    end
  end
  return out

::method unknown unguarded
  expose host
  use strict arg msg, args
  if left(msg, 8) = "JSMETHOD" then do
    return .JSMethodDispatch~dispatchById(self, lower(msg), args)
  end
  found = self~jsLookupCI(msg)
  if found["status"] = "missing" then do
    if self~hostMethodVisible(msg) then do
      interp = .JSMethodDispatch~interpreter
      if interp~identityHash \== .nil~identityHash then do
        manager = interp~securityManager
        if manager~identityHash \== .nil~identityHash then do
          decision = manager~examineName(msg, "hostUnknown")
          if decision["action"] \= "allow" then do
            if decision["action"] = "stub" then return .JSConvert~toRexx(manager~stubValueOrUndefined)
            raised = .array~of("TypeError: SecurityManager denied "decision["name"]": "decision["reason"])
            raise syntax 93.900 additional (raised)
          end
        end
      end
      return host~sendWith(msg, args)
    end
    v = self~hostGetValue(lower(msg))
    if v~identityHash \== .nil~identityHash then do
      if args~items = 0 then return .JSConvert~toRexx(v)
    end
  end
  return self~unknown:super(msg, args)


/* ---- Proxy ----
   A proxy is a JSFunction subclass so a proxy of a function is
   callable/constructable through the evaluator, which checks
   for JSProxy before native dispatch. Traps implemented: get,
   set, has, deleteProperty, ownKeys, getOwnPropertyDescriptor,
   defineProperty, getPrototypeOf, setPrototypeOf, isExtensible,
   preventExtensions, apply, construct. Proxy invariants are
   enforced only lightly (revoked proxies throw; ownKeys results
   are taken as given) - see README deviations. */

::class JSProxy public subclass JSFunction
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method definesPlainly unguarded
  return 0
::method init unguarded
  expose target handler revoked initializing
  use strict arg targetArg, handlerArg
  target = targetArg
  handler = handlerArg
  revoked = 0
  initializing = 1
  cfg = .directory~new
  cfg["name"] = ""
  cfg["native"] = "proxy.call"
  if targetArg~isA(.JSFunction) then cfg["constructable"] = targetArg~constructable
  else cfg["constructable"] = 0
  self~init:super(cfg)
  self~clearOwnProperties
  self~setJsClass("Object")
  initializing = 0

::method proxyTarget unguarded
  expose target
  return target

::method proxyHandler unguarded
  expose handler
  return handler

::method revoke unguarded
  expose revoked target handler
  revoked = 1
  target = .nil
  handler = .nil
  return self

::method checkLive unguarded
  expose revoked
  use strict arg trapName
  if revoked then do
    .JSConvert~throwType("Cannot perform '"trapName"' on a proxy that has been revoked")
  end
  return self

::method trapFn unguarded
  expose handler initializing
  use strict arg trapName
  if initializing then return .nil
  dummy = self~checkLive(trapName)
  fn = handler~jsGet(trapName)
  if fn~isA(.JSFunction) then return fn
  if fn~isA(.JSUndefined) then return .nil
  if fn~isA(.JSNull) then return .nil
  .JSConvert~throwType(trapName" trap is not a function")

::method keyValue unguarded
  use strict arg key
  if key~isA(.JSSymbol) then return key
  return .JSString~new(key)

::method getProto unguarded
  expose target handler
  fn = self~trapFn("getPrototypeOf")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target))
    if out~isObject then return out
    if out~isA(.JSNull) then return out
    .JSConvert~throwType("getPrototypeOf trap returned a non-object")
  end
  return target~getProto

::method setProto unguarded
  expose target handler
  use strict arg newProto
  fn = self~trapFn("setPrototypeOf")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target, newProto))
    return .JSConvert~truthy(out)
  end
  return target~setProto(newProto)

::method jsGet unguarded
  expose target handler
  use arg key, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  fn = self~trapFn("get")
  if fn~identityHash \== .nil~identityHash then do
    return self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key), receiver))
  end
  return target~jsGet(key, receiver)

::method jsSet unguarded
  expose target handler
  use arg key, value, receiver = .nil
  if receiver~identityHash == .nil~identityHash then receiver = self
  fn = self~trapFn("set")
  if fn~identityHash \== .nil~identityHash then do
    dummy = self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key), value, receiver))
    return value
  end
  return target~jsSet(key, value, receiver)

::method jsHas unguarded
  expose target handler
  use strict arg key
  fn = self~trapFn("has")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key)))
    return .JSConvert~truthy(out)
  end
  return target~jsHas(key)

::method jsHasOwn unguarded
  use strict arg key
  return self~ownDescriptor(key)~identityHash \== .nil~identityHash

::method jsDelete unguarded
  expose target handler
  use strict arg key
  fn = self~trapFn("deleteProperty")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key)))
    return .JSConvert~truthy(out)
  end
  return target~jsDelete(key)

::method ownKeysList unguarded
  expose target handler
  fn = self~trapFn("ownKeys")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target))
    keys = .array~new
    if out~isA(.JSArray) then do
      do e over out~getElems
        if e~isA(.JSHole) then iterate
        if e~isA(.JSSymbol) then keys~append(e)
        else keys~append(.JSConvert~toStringJS(e))
      end
      return keys
    end
    .JSConvert~throwType("ownKeys trap did not return an array")
  end
  return target~jsOwnKeysReflect

::method jsOwnKeysReflect unguarded
  return self~ownKeysList

::method jsOwnKeysAll unguarded
  out = .array~new
  do k over self~ownKeysList
    if \k~isA(.JSSymbol) then out~append(k)
  end
  return out

::method jsSymbolKeys unguarded
  use arg enumerableOnly = 0
  out = .array~new
  do k over self~ownKeysList
    if k~isA(.JSSymbol) then do
      if enumerableOnly then do
        if \self~isEnumerable(k) then iterate
      end
      out~append(k)
    end
  end
  return out

::method jsKeys unguarded
  out = .array~new
  do k over self~ownKeysList
    if k~isA(.JSSymbol) then iterate
    if self~isEnumerable(k) then out~append(k)
  end
  return out

::method ownDescriptor unguarded
  expose target handler
  use strict arg key
  fn = self~trapFn("getOwnPropertyDescriptor")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key)))
    if out~isA(.JSUndefined) then return .nil
    if \out~isObject then .JSConvert~throwType("getOwnPropertyDescriptor trap returned a non-object")
    return .JSDescriptorConvert~fromObject(out)
  end
  return target~ownDescriptor(key)

::method jsDefineOwn unguarded
  expose target handler initializing
  use strict arg key, partial
  if initializing then return self~jsDefineOwn:super(key, partial)
  fn = self~trapFn("defineProperty")
  if fn~identityHash \== .nil~identityHash then do
    descObj = .JSDescriptorConvert~toObject(partial)
    out = self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key), descObj))
    return .JSConvert~truthy(out)
  end
  return target~jsDefineOwn(key, partial)

::method isExtensible unguarded
  expose target handler
  fn = self~trapFn("isExtensible")
  if fn~identityHash \== .nil~identityHash then do
    out = self~invokeAccessor(fn, handler, .array~of(target))
    return .JSConvert~truthy(out)
  end
  return target~isExtensible

::method preventExtensions unguarded
  expose target handler
  fn = self~trapFn("preventExtensions")
  if fn~identityHash \== .nil~identityHash then do
    dummy = self~invokeAccessor(fn, handler, .array~of(target))
    return self
  end
  dummy = target~preventExtensions
  return self

::method jsDispatchId unguarded
  use strict arg key
  return .nil

/* Assignment with the proxy as receiver defines the property
   through the defineProperty trap (or on the target), never in
   proxy-local storage. */
::method createDataProperty unguarded
  expose target handler
  use strict arg key, value
  fn = self~trapFn("defineProperty")
  if fn~identityHash \== .nil~identityHash then do
    partial = .directory~new
    partial["kind"] = "data"
    partial["value"] = value
    partial["writable"] = 1
    partial["enumerable"] = 1
    partial["configurable"] = 1
    partial["get"] = .nil
    partial["set"] = .nil
    descObj = .JSDescriptorConvert~toObject(partial)
    out = self~invokeAccessor(fn, handler, .array~of(target, self~keyValue(key), descObj))
    return .JSConvert~truthy(out)
  end
  return target~createDataProperty(key, value)

::method proxyApply unguarded
  expose target handler
  use strict arg interp, thisVal, args
  fn = self~trapFn("apply")
  if fn~identityHash \== .nil~identityHash then do
    return interp~callFunction(fn, handler, .array~of(target, thisVal, interp~makeArray(args)))
  end
  return interp~callFunction(target, thisVal, args)

::method proxyConstruct unguarded
  expose target handler
  use strict arg interp, args, newTarget
  fn = self~trapFn("construct")
  if fn~identityHash \== .nil~identityHash then do
    out = interp~callFunction(fn, handler, .array~of(target, interp~makeArray(args), newTarget))
    if \out~isObject then .JSConvert~throwType("construct trap returned a non-object")
    return out
  end
  return interp~construct(target, args, newTarget)


/* Descriptor object <-> internal partial directory conversion,
   shared by Proxy traps and Object.defineProperty builtins. */
::class JSDescriptorConvert public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method fromObject class unguarded
  use strict arg descObj
  partial = .directory~new
  partial["kind"] = .nil
  partial["value"] = .nil
  partial["writable"] = .nil
  partial["enumerable"] = .nil
  partial["configurable"] = .nil
  partial["get"] = .nil
  partial["set"] = .nil
  if descObj~jsHas("enumerable") then partial["enumerable"] = .JSConvert~truthy(descObj~jsGet("enumerable"))
  if descObj~jsHas("configurable") then partial["configurable"] = .JSConvert~truthy(descObj~jsGet("configurable"))
  hasValue = descObj~jsHas("value")
  hasWritable = descObj~jsHas("writable")
  hasGet = descObj~jsHas("get")
  hasSet = descObj~jsHas("set")
  if hasGet then do
    if hasValue then .JSConvert~throwType("Invalid property descriptor. Cannot both specify accessors and a value or writable attribute")
    if hasWritable then .JSConvert~throwType("Invalid property descriptor. Cannot both specify accessors and a value or writable attribute")
  end
  if hasSet then do
    if hasValue then .JSConvert~throwType("Invalid property descriptor. Cannot both specify accessors and a value or writable attribute")
    if hasWritable then .JSConvert~throwType("Invalid property descriptor. Cannot both specify accessors and a value or writable attribute")
  end
  if hasGet then do
    partial["kind"] = "accessor"
    g = descObj~jsGet("get")
    if \g~isA(.JSFunction) then do
      if \g~isA(.JSUndefined) then .JSConvert~throwType("Getter must be a function")
    end
    partial["get"] = g
  end
  if hasSet then do
    partial["kind"] = "accessor"
    s = descObj~jsGet("set")
    if \s~isA(.JSFunction) then do
      if \s~isA(.JSUndefined) then .JSConvert~throwType("Setter must be a function")
    end
    partial["set"] = s
  end
  if hasValue then do
    partial["kind"] = "data"
    partial["value"] = descObj~jsGet("value")
  end
  if hasWritable then do
    partial["kind"] = "data"
    partial["writable"] = .JSConvert~truthy(descObj~jsGet("writable"))
  end
  return partial

::method toObject class unguarded
  use strict arg partial
  protoObj = .JSNull~instance
  if .environment~hasIndex("REXXMAS.INTERPRETER") then do
    interp = .environment["REXXMAS.INTERPRETER"]
    if interp~identityHash \== .nil~identityHash then protoObj = interp~proto("Object")
  end
  obj = .JSObject~new(protoObj, "Object")
  if partial["kind"]~identityHash \== .nil~identityHash then do
    if partial["kind"] = "accessor" then do
      if partial["get"]~identityHash \== .nil~identityHash then obj~jsSet("get", partial["get"])
      if partial["set"]~identityHash \== .nil~identityHash then obj~jsSet("set", partial["set"])
    end
    else do
      if partial["value"]~identityHash \== .nil~identityHash then obj~jsSet("value", partial["value"])
      if partial["writable"]~identityHash \== .nil~identityHash then obj~jsSet("writable", .JSConvert~bool(partial["writable"]))
    end
  end
  if partial["enumerable"]~identityHash \== .nil~identityHash then obj~jsSet("enumerable", .JSConvert~bool(partial["enumerable"]))
  if partial["configurable"]~identityHash \== .nil~identityHash then obj~jsSet("configurable", .JSConvert~bool(partial["configurable"]))
  return obj

/* Full descriptor directory -> JS descriptor object. */
::method fullToObject class unguarded
  use strict arg d
  partial = .directory~new
  partial["kind"] = d["kind"]
  partial["value"] = d["value"]
  partial["writable"] = d["writable"]
  partial["enumerable"] = d["enumerable"]
  partial["configurable"] = d["configurable"]
  partial["get"] = d["get"]
  partial["set"] = d["set"]
  if d["kind"] = "accessor" then do
    if partial["get"]~identityHash == .nil~identityHash then partial["get"] = .JSUndefined~instance
    if partial["set"]~identityHash == .nil~identityHash then partial["set"] = .JSUndefined~instance
  end
  return .JSDescriptorConvert~toObject(partial)


::requires "JSValues.cls"

/* Internal control signals carried through JS try/finally.
   Abort: engine dispose unwinding a suspended generator/async
   thread. GenReturn: generator.return() unwinding (finally
   blocks run, catch blocks must not catch it). */
::class JSAbortSignal public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method jsType unguarded
  return "object"
::method string unguarded
  return "[Rexxmas abort]"

::class JSGenReturnSignal public subclass JSValue
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose signalValue
  use strict arg signalValue
::method signalValue unguarded
  expose signalValue
  return signalValue
::method jsType unguarded
  return "object"
::method string unguarded
  return "[Rexxmas generator return]"
