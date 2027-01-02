/* Rexxmas Browser - DOM, written in ooRexx.
   Architecture/invitation Tom Dyer; code Muse (Meta Muse), 22 Dec 2026.
   A small, honest DOM: nodes are ooRexx objects, JS reaches them through
   Rexxmas's host seam (JSHostObject wrappers, cached per node so identity
   holds: document.getElementById('x') === document.querySelector('#x')). */

/* What elements, the document and the window have in common: who listens, and how
   an event goes from one to the next (DOM standard: down from the window, at the
   target, and up again). */
::class DOMListeners public mixinclass Object
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
/* what this one listens to, for a program outside the page */
::method listenerTypes unguarded
  expose heard
  out = .array~new
  if var("heard") then do t over heard~allIndexes
    do e over heard[t]
      if e["fn"]~identityHash \== .nil~identityHash then out~append(t)
    end
  end
  return out
::method addEventListener unguarded
  expose heard
  use strict arg type, fn = .nil, how = .nil, ...
  if \fn~isA(.JSValue) then if \fn~isA(.Routine) & \fn~isA(.Method) & \fn~hasMethod("CALL") then return .nil
  if fn~isA(.JSNull) | fn~isA(.JSUndefined) then return .nil
  type = .DOMUtil~text(type, "undefined", "null")
  e = self~entry(fn, how)
  if var("heard") then if heard~hasIndex(type) then do old over heard[type]      /* the same one once */
    if old["fn"]~identityHash == fn~identityHash & old["capture"] = e["capture"] then return .nil
  end
  if \var("heard") then heard = .directory~new
  if \heard~hasIndex(type) then heard[type] = .array~new
  heard[type]~append(e)
  return .nil
::method entry private unguarded
  use strict arg fn, how
  e = .directory~new
  e["fn"] = fn
  e["live"] = 1
  e["capture"] = 0
  e["once"] = 0
  e["passive"] = 0
  e["signal"] = .nil
  if how~isA(.JSObject) then do
    do k over .array~of("capture", "once", "passive")
      e[k] = .JSConvert~truthy(how~jsGet(k))
    end
    if how~jsGet("signal")~isA(.JSObject) then e["signal"] = how~jsGet("signal")
  end
  else if how~identityHash \== .nil~identityHash then e["capture"] = .DOMUtil~yes(how)
  return e
::method removeEventListener unguarded
  expose heard
  use strict arg type, fn = .nil, how = .nil, ...
  type = .DOMUtil~text(type, "undefined", "null")
  if \var("heard") then return .nil
  if \heard~hasIndex(type) then return .nil
  capture = self~entry(fn, how)["capture"]
  do i = 1 to heard[type]~items
    e = heard[type][i]
    if e["fn"]~identityHash == fn~identityHash & e["capture"] = capture then do
      e["live"] = 0                            /* also for an event that is on its way */
      heard[type]~delete(i)
      leave
    end
  end
  return .nil
/* does anything here listen to that type? */
::method hasHeard unguarded
  expose heard
  use strict arg type
  if var("heard") then if heard~hasIndex(type) then if heard[type]~items > 0 then return 1
  return self~handlerFor(type)~identityHash \== .nil~identityHash
/* node.onclick = f: its turn is where it was first set. fn .nil marks it */
::method noteHandler unguarded
  expose heard
  use strict arg type
  if \var("heard") then heard = .directory~new
  if \heard~hasIndex(type) then heard[type] = .array~new
  do e over heard[type]
    if e["fn"]~identityHash == .nil~identityHash then return
  end
  heard[type]~append(self~entry(.nil, .nil))
/* what onclick and the like hold now: .nil or a function */
::method handlerFor unguarded
  use strict arg type
  w = self~madeWrapper                         /* with none, nothing was assigned */
  if w~identityHash == .nil~identityHash then return .nil
  f = w~jsGetOwn("on" || type)
  if f~isA(.JSObject) then return f
  return .nil
/* its listeners' turn. down: those for the way down (capture), else the others */
::method hear unguarded
  expose heard
  use strict arg event, down
  if down then if \var("heard") then return
  type = event~eventType
  handler = .nil
  if \down then handler = self~handlerFor(type)
  entries = .array~new
  if var("heard") then if heard~hasIndex(type) then entries = heard[type]~copy
  if entries~items = 0 & handler~identityHash == .nil~identityHash then return
  if handler~identityHash \== .nil~identityHash then do
    placed = 0
    do e over entries
      if e["fn"]~identityHash == .nil~identityHash then placed = 1
    end
    if \placed then entries~insert(self~entry(.nil, .nil), .nil)       /* onclick="..." of the page itself */
  end
  me = .nil
  do e over entries
    if \e["live"] | e["capture"] \= down then iterate
    fn = e["fn"]
    if fn~identityHash == .nil~identityHash then do
      if down | handler~identityHash == .nil~identityHash then iterate
      /* a handler set by attribute or property that returns false
         cancels the event: the usual guard "return confirm(...)" */
      said = self~callHandlerSafe(handler, self~jsWrapper, event)
      if said~isA(.JSBoolean) then if \said~value then event~preventDefault
    end
    else do
      if e["signal"]~identityHash \== .nil~identityHash then if .JSConvert~truthy(e["signal"]~jsGet("aborted")) then do
        self~removeEventListener(type, fn, down)
        iterate
      end
      if e["once"] then self~removeEventListener(type, fn, down)
      event~setPassive(e["passive"])
      if fn~isA(.JSValue) then dummy = self~callHandlerSafe(fn, self~jsWrapper, event)
      else fn~call(event)
      event~setPassive(0)
    end
    if event~isImmediateStopped then leave
  end
::method dispatchEvent unguarded
  use strict arg event, ...
  if event~isA(.DOMEvent) then if event~underWay then .DOMUtil~fail("InvalidStateError", "This event is being sent already")
  return self~dispatchEventObject(event)
::method dispatchEventObject unguarded
  use strict arg event
  /* event is a DOMEvent host object. Who stands above, and whom each of them takes for
     the target: outside a shadow tree that is its host */
  path = .array~of(self)
  targets = .array~of(self)
  if self~isA(.DOMNode) then do
    node = self
    target = self
    do forever
      up = node~outerParent
      if up~identityHash == .nil~identityHash then leave
      if node~nodeType = 11 then do
        if event~staysInShadow then leave
        target = up
      end
      path~append(up)
      targets~append(target)
      node = up
    end
    if node~nodeType = 9 & event~eventType \== "load" then if node~window~identityHash \== .nil~identityHash then do
      path~append(node~window)
      targets~append(target)
    end
  end
  event~setPath(path)
  do i = path~items to 1 by -1 until event~isStopped
    event~setTarget(targets[i])~setCurrentTarget(path[i])~setPhase(1 + (i = 1))
    path[i]~hear(event, 1)
  end
  do i = 1 to path~items while \event~isStopped
    event~setTarget(targets[i])~setCurrentTarget(path[i])~setPhase(3 - (i = 1))
    path[i]~hear(event, 0)
    if \event~bubbles then leave
  end
  event~setTarget(targets[targets~items])~setCurrentTarget(.nil)~setPhase(0)~sent
  return \event~defaultPrevented
::method callHandlerSafe unguarded
  /* Browser semantics: an uncaught JS exception in an event handler
     is reported, dispatch continues, default action still proceeds.
     It must never propagate as an ooRexx syntax error and kill the
     panel (Google "I'm Feeling Lucky" click, 22 Dec 2026). */
  use strict arg handler, thisVal, event
  signal on syntax name handlerError
  interp = .JSMethodDispatch~interpreter
  if \handler~isA(.JSFunction) then do       /* an object with handleEvent */
    thisVal = handler
    handler = handler~jsGet("handleEvent")
    if \handler~isA(.JSFunction) then return 1
  end
  if interp~identityHash \== .nil~identityHash then ,
    return interp~callFunction(handler, thisVal, .array~of(event~jsWrapper))
  return 1
  handlerError:
  co = condition("O")
  msg = "uncaught in " || event~eventType || " handler"
  if co~hasIndex("ADDITIONAL") then do
    add = co["ADDITIONAL"]
    if add~isA(.array), add~items > 0 then msg = msg || ": " || add[1]~string
    else msg = msg || ": " || add~string
  end
  event~addHandlerError(msg)
  return 0

::class DOMNode public inherit DOMListeners
::method jsHostNumbers unguarded      /* all else here is text */
  return "nodeType length cellIndex rowIndex sectionRowIndex selectionStart selectionEnd maxLength minLength size colSpan rowSpan cols childElementCount selectedIndex tabIndex offsetWidth offsetHeight offsetTop offsetLeft clientWidth clientHeight clientTop clientLeft scrollWidth scrollHeight scrollTop scrollLeft index naturalWidth naturalHeight"
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method changes class unguarded
  /* counts every change to any page: styles are out of date when it moved */
  expose count
  if \var("count") then count = 0
  return count
/* Scripts and style sheets that a page's script has made and not yet put into a page. A
   script that came as text, by innerHTML, never runs (HTML standard). */
::method anyMade class unguarded
  expose made
  if \var("made") then return 0
  return made > 0
::method countMade class unguarded
  expose made
  use strict arg step
  if \var("made") then made = 0
  made = max(0, made + step)
::method anyCustom class unguarded             /* has any page defined elements of its own */
  expose anyCustom
  return var("anyCustom")
::method setAnyCustom class unguarded
  expose anyCustom
  anyCustom = 1
/* has any page an observer: until then nothing is looked up for them */
::method anyWatch class unguarded
  expose anyWatch
  return var("anyWatch")
::method setAnyWatch class unguarded
  expose anyWatch
  anyWatch = 1
/* the same, for nodes put in and taken out only */
::method moves class unguarded
  expose moves
  if \var("moves") then moves = 0
  return moves
::method moved class unguarded
  expose moves count
  if \var("moves") then moves = 0
  if \var("count") then count = 0
  moves = moves + 1
  count = count + 1
::method changed class unguarded
  expose count
  if \var("count") then count = 0
  count = count + 1
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "appendChild insertBefore removeChild remove contains addEventListener removeEventListener dispatchEvent click replaceChild cloneNode hasChildNodes normalize isSameNode isEqualNode compareDocumentPosition getRootNode before after replaceWith ownPart"
::method init unguarded
  expose nodeType nodeName parentNode childNodes ownerDocument jsWrapper
  use strict arg nodeType, nodeName, ownerDocument = .nil
  parentNode = .nil
  /* most nodes never hold or hear anything: what they would need is made when it
     is used. A text has one list, empty, for all */
  if nodeType = 3 | nodeType = 8 then childNodes = .DOMNode~nothing
  else childNodes = .array~new
  jsWrapper = .nil
/* a helper node of a drawing, which is no part of a page: not counted as a change */
::method holdOnly unguarded
  expose childNodes
  use strict arg child
  childNodes = .array~of(child)
::method nothing class unguarded
  expose nothing
  if \var("nothing") then nothing = .array~new(1)
  return nothing
/* a wrapper that exists already, or .nil: nobody has set anything on this node */
::method madeWrapper unguarded
  expose jsWrapper
  return jsWrapper

::method nodeType unguarded
  expose nodeType
  return nodeType
::method nodeName unguarded
  expose nodeName
  return nodeName
::method parentNode unguarded
  expose parentNode
  return parentNode
::method childNodesList unguarded
  expose childNodes
  return childNodes
::method ownerDocument unguarded
  expose ownerDocument
  return ownerDocument
::method setOwnerDocument unguarded
  expose ownerDocument childNodes
  use strict arg doc
  ownerDocument = doc
  do c over childNodes
    c~setOwnerDocument(doc)
  end
  return self

::method jsWrapper unguarded
  expose jsWrapper
  if jsWrapper~identityHash == .nil~identityHash then jsWrapper = .JSHostObject~new(self, .DOMUtil~protoOf(self~interfaceName))
  /* one that was made while the page was read, before there was an engine */
  else if \jsWrapper~getProto~isA(.JSObject) then jsWrapper~setProto(.DOMUtil~protoOf(self~interfaceName))
  return jsWrapper
::method interfaceName unguarded      /* its class, as JavaScript names it */
  return "Node"

::method appendChild unguarded
  use strict arg child, ...
  self~mayTake(child)
  self~appendChildNode(child)
  return child~jsWrapper
/* a node cannot be put into itself, nor into a text */
::method mayTake private unguarded
  use strict arg child
  if \child~isA(.DOMNode) then .JSMethodDispatch~interpreter~throwTypeError("This is not a node")
  if wordpos(self~nodeType, "1 9 11") = 0 | child~nodeType = 9 then .DOMUtil~fail("HierarchyRequestError", "A" child~nodeName "cannot be put into a" self~nodeName)
  if child~childNodesList~items = 0 & child~identityHash \== self~identityHash then return
  node = self
  do while node~identityHash \== .nil~identityHash
    if node~identityHash == child~identityHash then .DOMUtil~fail("HierarchyRequestError", "The node would be within itself")
    node = node~parentNode
  end
::method customMoved private unguarded
  use strict arg child, came
  if child~nodeType \= 1 then return
  doc = self~documentHere
  if doc~identityHash == .nil~identityHash then return
  if \doc~usesCustom then return
  if \self~isInPage then return
  if came then doc~tellCustom(doc~customCame, child)
  else doc~tellCustom(doc~customWent, child)
::method arrived private unguarded
  use strict arg child
  if child~nodeType \= 1 then return
  if \child~isInPage then return
  do el over .array~of(child)~~appendAll(child~descendants)
    if \el~isMade then iterate
    el~setMade(0)
    browser = el~browserHere
    if browser~identityHash \== .nil~identityHash then browser~takeMade(el)
  end
/* MutationObserver: the document keeps who watches what */
::method watched unguarded
  if \.DOMNode~anyWatch then return 0
  doc = self~documentHere
  if doc~identityHash == .nil~identityHash then return 0
  return doc~watches
::method tellWatchers unguarded
  use strict arg type, name, old, added, removed, before, after
  if \.DOMNode~anyWatch then return
  doc = self~documentHere
  if doc~identityHash == .nil~identityHash then return
  if doc~watches then doc~tellOf(self, type, name, old, added, removed, before, after)
::method adopts private unguarded
  use strict arg child
  here = self~documentHere
  if here~identityHash == .nil~identityHash then return
  if child~documentHere~identityHash \== here~identityHash then child~setOwnerDocument(here)
::method appendChildNode unguarded
  expose childNodes
  use strict arg child
  if child~nodeType = 11 then do              /* a fragment gives what it holds */
    all = child~childNodesList~copy
    if all~items = 0 then return child
    doc = self~documentHere
    told = self~watched
    last = self~lastChildNode
    if told then doc~quiet = doc~quiet + 1
    do c over all
      self~appendChildNode(c)
    end
    if told then do
      doc~quiet = doc~quiet - 1
      self~tellWatchers("childList", .nil, .nil, all, .nil, last, .nil)
    end
    return child
  end
  .DOMNode~changed
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~takeOut(child)
  child~setParent(self)
  if childNodes~identityHash == .DOMNode~nothing~identityHash then childNodes = .array~new
  childNodes~append(child)
  self~adopts(child)
  if .DOMNode~anyMade then self~arrived(child)
  if .DOMNode~anyCustom then self~customMoved(child, 1)
  if self~watched then do
    last = .nil
    if childNodes~items > 1 then last = childNodes[childNodes~items - 1]
    self~tellWatchers("childList", .nil, .nil, .array~of(child), .nil, last, .nil)
  end
  return child
::method insertBefore unguarded
  expose childNodes
  use strict arg child, ref = .nil, ...
  self~mayTake(child)
  if ref~isA(.JSValue) then ref = .nil
  if ref~identityHash \== .nil~identityHash then if \ref~isA(.DOMNode) then ref = .nil
  if ref~identityHash \== .nil~identityHash then if .DOMUtil~indexOf(childNodes, ref) = 0 then ,
    .DOMUtil~fail("NotFoundError", "The node before which it should stand is not a child of this node")
  if child~nodeType = 11 then do              /* a fragment gives what it holds */
    all = child~childNodesList~copy
    if all~items = 0 then return child~jsWrapper
    if ref~identityHash == .nil~identityHash then last = self~lastChildNode
    else last = ref~previousSiblingNode
    doc = self~documentHere
    told = self~watched
    if told then doc~quiet = doc~quiet + 1
    do c over all
      self~insertBefore(c, ref)
    end
    if told then do
      doc~quiet = doc~quiet - 1
      self~tellWatchers("childList", .nil, .nil, all, .nil, last, ref)
    end
    return child~jsWrapper
  end
  if ref~identityHash == child~identityHash then return child~jsWrapper
  .DOMNode~changed
  if ref~identityHash == .nil~identityHash then return self~appendChild(child)
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~takeOut(child)
  idx = .DOMUtil~indexOf(childNodes, ref)
  if idx == 0 then return self~appendChild(child)
  child~setParent(self)
  if idx = 1 then do
    rebuilt = .array~new
    rebuilt~append(child)
    do existing over childNodes
      rebuilt~append(existing)
    end
    childNodes = rebuilt
  end
  else childNodes~insert(child, idx - 1)          /* idx > 0: the list is its own */
  if .DOMNode~anyMade then self~arrived(child)
  if .DOMNode~anyCustom then self~customMoved(child, 1)
  if self~watched then self~tellWatchers("childList", .nil, .nil, .array~of(child), .nil, child~previousSiblingNode, ref)
  return child~jsWrapper
::method replaceChild unguarded
  use strict arg new, old, ...
  if .DOMUtil~indexOf(self~childNodesList, old) = 0 then .DOMUtil~fail("NotFoundError", "The node to be replaced is not a child of this node")
  if new~identityHash == old~identityHash then return old~jsWrapper
  self~mayTake(new)
  doc = self~documentHere
  told = self~watched
  added = .array~of(new)
  if new~nodeType = 11 then added = new~childNodesList~copy
  if told then doc~quiet = doc~quiet + 1
  self~insertBefore(new, old)
  before = old~previousSiblingNode
  after = old~nextSiblingNode
  self~takeOut(old)
  if told then do
    doc~quiet = doc~quiet - 1
    self~tellWatchers("childList", .nil, .nil, added, .array~of(old), before, after)
  end
  return old~jsWrapper
/* nodes and texts, as append, before and the like take them */
::method nodesOf private unguarded
  use strict arg values
  out = .array~new
  do v over values
    if v~isA(.DOMNode) then out~append(v)
    else out~append(.DOMText~new(.DOMUtil~text(v, "undefined", "null"), self~documentHere))
  end
  return out
/* a part of a node as the browser has it, whatever a script put before it */
::method ownPart unguarded
  use strict arg key, ...
  key = .DOMUtil~text(key, "undefined")
  if arg() > 1 then do
    self~jsHostSet(key, arg(2))
    return .JSUndefined~instance
  end
  v = self~jsWrapper~hostGetValue(key)
  if v~identityHash == .nil~identityHash then return .JSUndefined~instance
  return v
::method documentHere unguarded
  if self~nodeType = 9 then return self
  return self~ownerDocument
::method putBefore private unguarded
  use strict arg parent, ref, values
  if parent~identityHash == .nil~identityHash then return .nil
  do n over self~nodesOf(values)
    parent~insertBefore(n, ref)
  end
  return .nil
::method append unguarded
  return self~putBefore(self, .nil, arg(1, "A"))
::method prepend unguarded
  return self~putBefore(self, self~firstChildNode, arg(1, "A"))
::method replaceChildren unguarded
  self~clearChildren
  return self~putBefore(self, .nil, arg(1, "A"))
::method before unguarded
  return self~putBefore(self~parentNode, self, arg(1, "A"))
::method after unguarded
  return self~putBefore(self~parentNode, self~nextSiblingNode, arg(1, "A"))
::method replaceWith unguarded
  parent = self~parentNode
  self~putBefore(parent, self, arg(1, "A"))
  if parent~identityHash \== .nil~identityHash then parent~takeOut(self)
  return .nil
::method hasChildNodes unguarded
  if self~childNodesList~items > 0 then return .true
  return .false
::method isSameNode unguarded
  use strict arg other = .nil, ...
  if self~identityHash == other~identityHash then return .true
  return .false
::method isEqualNode unguarded
  use strict arg other = .nil, ...
  if \other~isA(.DOMNode) then return .false
  if self~sameAs(other) then return .true
  return .false
::method sameAs unguarded
  use strict arg other
  if self~nodeType \= other~nodeType | self~nodeName \== other~nodeName then return 0
  if self~nodeType = 3 | self~nodeType = 8 then return self~dataValue == other~dataValue
  if self~nodeType = 1 then do
    mine = self~attributesMap
    theirs = other~attributesMap
    if mine~items \= theirs~items then return 0
    do a over mine~allIndexes
      if \theirs~hasIndex(a) then return 0
      if theirs[a] \== mine[a] then return 0
    end
  end
  a = self~childNodesList
  b = other~childNodesList
  if a~items \= b~items then return 0
  do i = 1 to a~items
    if \a[i]~sameAs(b[i]) then return 0
  end
  return 1
/* the node above; above a shadow tree is the element that has it */
::method outerParent unguarded
  expose parentNode
  if parentNode~identityHash \== .nil~identityHash then return parentNode
  if self~nodeType = 11 then return self~shadowHost
  return .nil
::method isInPage unguarded
  node = self
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 9 then return 1
    node = node~outerParent
  end
  return 0
::method rootNode unguarded
  node = self
  do while node~parentNode~identityHash \== .nil~identityHash
    node = node~parentNode
  end
  return node
::method getRootNode unguarded
  return self~rootNode~jsWrapper
::method compareDocumentPosition unguarded
  use strict arg other, ...
  if other~identityHash == self~identityHash then return .JSNumber~new(0)
  if self~contains(other) then return .JSNumber~new(20)
  if other~contains(self) then return .JSNumber~new(10)
  if self~rootNode~identityHash \== other~rootNode~identityHash then return .JSNumber~new(33)
  mine = self~pathDown
  theirs = other~pathDown
  do i = 1 to min(mine~items, theirs~items)
    if mine[i]~identityHash \== theirs[i]~identityHash then do
      if .DOMUtil~indexOf(mine[i]~parentNode~childNodesList, mine[i]) < .DOMUtil~indexOf(theirs[i]~parentNode~childNodesList, theirs[i]) then return .JSNumber~new(4)
      return .JSNumber~new(2)
    end
  end
  return .JSNumber~new(1)
::method pathDown unguarded
  out = .array~new
  node = self
  do while node~identityHash \== .nil~identityHash
    out~append(node)
    node = node~parentNode
  end
  down = .array~new
  do i = out~items to 1 by -1
    down~append(out[i])
  end
  return down
::method normalize unguarded
  /* neighbouring texts become one, empty ones go */
  before = .nil
  do c over self~childNodesList~copy
    if c~nodeType = 3 then do
      if c~dataValue == "" then self~takeOut(c)
      else if before~identityHash \== .nil~identityHash then do
        before~setDataValue(before~dataValue || c~dataValue)
        self~takeOut(c)
      end
      else before = c
    end
    else do
      before = .nil
      c~normalize
    end
  end
  return .nil
::method cloneNode unguarded
  use strict arg deep = .false, ...
  copy = self~cloneSelf
  if deep~isA(.String) then deep = deep = 1
  if deep then do c over self~childNodesList
    copy~appendChildNode(c~cloneNode(.true)~hostObject)
  end
  return copy~jsWrapper
::method cloneSelf unguarded
  return .DOMNode~new(self~nodeType, self~nodeName, self~ownerDocument)
::method removeChild unguarded
  use strict arg child, ...
  self~takeOut(child)
  return child~jsWrapper
/* The same for this program's own use. It makes no JavaScript object: while a page is read there
   is no engine for it yet, and the object would get its class from the page before */
::method takeOut unguarded
  expose childNodes
  use strict arg child, ...
  .DOMNode~changed
  idx = .DOMUtil~indexOf(childNodes, child)
  if idx = 0 then .DOMUtil~fail("NotFoundError", "The node to be removed is not a child of this node")
  told = self~watched
  if told then do
    before = child~previousSiblingNode
    after = child~nextSiblingNode
  end
  childNodes~delete(idx)
  child~setParent(.nil)
  if told then self~tellWatchers("childList", .nil, .nil, .nil, .array~of(child), before, after)
  if .DOMNode~anyCustom then self~customMoved(child, 0)
  return child
::method remove unguarded
  expose parentNode
  if parentNode~identityHash \== .nil~identityHash then parentNode~takeOut(self)
  return .nil
::method setParent unguarded
  expose parentNode
  use strict arg p
  .DOMNode~moved
  parentNode = p
  return self
::method contains unguarded
  expose childNodes
  use strict arg other, ...
  if other~identityHash == self~identityHash then return .true
  do c over childNodes
    if c~contains(other) then return .true
  end
  return .false

/* childNodes, children and getElementsBy...: one list each, that is always as the page is now */
::method liveList unguarded
  expose liveLists
  use strict arg kind, name
  if \var("liveLists") then liveLists = .stringTable~new
  key = kind name
  if \liveLists~hasIndex(key) then liveLists[key] = .PageList~new(self, kind, name)
  else if \liveLists[key]~isOfNow then liveLists[key] = .PageList~new(self, kind, name)     /* another page's engine */
  return liveLists[key]
::method listed unguarded
  use strict arg kind, name
  out = .array~new
  select
    when kind == "nodes" then do c over self~childNodesList
      out~append(c~jsWrapper)
    end
    when kind == "children" then do c over self~childNodesList
      if c~nodeType = 1 then out~append(c~jsWrapper)
    end
    when kind == "tag" then do el over self~descendants
      if name == "*" | el~tagNameValue == name then out~append(el~jsWrapper)
    end
    when kind == "rows" then return .DOMUtil~wrapped(self~rowList)
    when kind == "cells" then return .DOMUtil~wrapped(self~cellList)
    when kind == "bodies" then return .DOMUtil~wrapped(self~partsOf("tbody"))
    when kind == "options" then return .DOMUtil~wrapped(self~optionsList)
    when kind == "class" then if name \== "" then do el over self~descendants
      if el~classText == "" then iterate
      all = 1
      do w over name~makeArray(" ") while all
        all = wordpos(w, el~classText) > 0
      end
      if all then out~append(el~jsWrapper)
    end
    otherwise nop
  end
  return out
::method firstChildNode unguarded
  expose childNodes
  if childNodes~items = 0 then return .nil
  return childNodes[1]
::method lastChildNode unguarded
  expose childNodes
  if childNodes~items = 0 then return .nil
  return childNodes[childNodes~items]
::method nextSiblingNode unguarded
  expose parentNode
  if parentNode~identityHash == .nil~identityHash then return .nil
  sibs = parentNode~childNodesList
  idx = .DOMUtil~indexOf(sibs, self)
  if idx = 0 | idx >= sibs~items then return .nil
  return sibs[idx + 1]
::method previousSiblingNode unguarded
  expose parentNode
  if parentNode~identityHash == .nil~identityHash then return .nil
  sibs = parentNode~childNodesList
  idx = .DOMUtil~indexOf(sibs, self)
  if idx <= 1 then return .nil
  return sibs[idx - 1]

::method textContentValue unguarded
  expose childNodes nodeType
  if nodeType = 3 then return self~dataValue
  out = ""
  do c over childNodes
    if c~nodeType \= 8 then out = out || c~textContentValue
  end
  return out
::method clearChildren unguarded
  expose childNodes
  .DOMNode~changed
  if childNodes~items = 0 then return self
  all = childNodes
  childNodes = .array~new
  do c over all
    c~setParent(.nil)
  end
  self~tellWatchers("childList", .nil, .nil, .nil, all, .nil, .nil)
  if .DOMNode~anyCustom then do c over all
    self~customMoved(c, 0)
  end
  return self
/* all children at once, as innerHTML and textContent do: one notice for both halves */
::method newChildren unguarded
  expose childNodes
  use strict arg new
  old = childNodes~copy
  told = self~watched
  doc = self~documentHere
  if told then doc~quiet = doc~quiet + 1
  self~clearChildren
  do c over new
    self~appendChildNode(c)
  end
  if told then do
    doc~quiet = doc~quiet - 1
    if old~items + new~items > 0 then self~tellWatchers("childList", .nil, .nil, new, old, .nil, .nil)
  end
  return self
::method setTextContentValue unguarded
  expose ownerDocument nodeType
  use strict arg text
  if nodeType = 3 then do
    self~setDataValue(text)
    return self
  end
  new = .array~new
  if text \== "" then new~append(.DOMText~new(text, self~documentHere))
  return self~newChildren(new)

::method jsHostGet unguarded
  expose nodeType nodeName parentNode childNodes ownerDocument
  use strict arg key
  select
    when key = "nodeType" then return nodeType
    when key = "nodeName" then return nodeName
    when key = "parentNode" then do
      if parentNode~identityHash == .nil~identityHash then return .JSNull~instance
      return parentNode~jsWrapper
    end
    when key = "parentElement" then do
      if parentNode~identityHash == .nil~identityHash then return .JSNull~instance
      if parentNode~nodeType \= 1 then return .JSNull~instance
      return parentNode~jsWrapper
    end
    when key = "childNodes" then return self~liveList("nodes", "")
    when key = "children" then return self~liveList("children", "")
    when key = "firstChild" then do
      n = self~firstChildNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key = "lastChild" then do
      n = self~lastChildNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key = "nextSibling" then do
      n = self~nextSiblingNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key = "previousSibling" then do
      n = self~previousSiblingNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key == "nextElementSibling" | key == "previousElementSibling" then do      /* of a text or a comment too */
      n = self
      do until n~identityHash == .nil~identityHash
        if key == "nextElementSibling" then n = n~nextSiblingNode
        else n = n~previousSiblingNode
        if n~identityHash \== .nil~identityHash then if n~nodeType = 1 then return n~jsWrapper
      end
      return .JSNull~instance
    end
    when key = "textContent" then return self~textContentValue
    when key = "nodeValue" then return .JSNull~instance
    when key = "isConnected" then if self~isInPage then return .true; else return .false
    when key = "ELEMENT_NODE" then return .JSNumber~new(1)
    when key = "TEXT_NODE" then return .JSNumber~new(3)
    when key = "COMMENT_NODE" then return .JSNumber~new(8)
    when key = "DOCUMENT_NODE" then return .JSNumber~new(9)
    when key = "DOCUMENT_FRAGMENT_NODE" then return .JSNumber~new(11)
    when key = "ownerDocument" then do
      if ownerDocument~identityHash == .nil~identityHash then return .JSNull~instance
      return ownerDocument~jsWrapper
    end
    when key~left(2) == "on" then do
      if wordpos(key~substr(3), .DOMUtil~HEARD) > 0 then return .JSNull~instance
      return .nil
    end
    otherwise return .nil
  end
::method jsHostSet unguarded
  use strict arg key, value
  if key~left(2) == "on" & key~length > 2 then do            /* kept as a property; here only its turn */
    self~noteHandler(key~substr(3))
    return 0
  end
  if key = "textContent" then do
    self~setTextContentValue(.DOMUtil~text(value, ""))
    return 1
  end
  return 0

/* what texts and comments can do with what they hold */
::class DOMCharacters public mixinclass Object
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::constant TEXTMETHODS "appendData insertData deleteData replaceData substringData"
::method place private unguarded
  use strict arg at
  if at~isA(.JSValue) then at = .JSConvert~toRexx(at)
  if \at~datatype("N") then at = 0
  at = at~trunc
  if at < 0 | at > .JSText~units(self~dataValue) then .DOMUtil~fail("IndexSizeError", "The place" at "is not in the text")
  return at
::method appendData unguarded
  use strict arg text, ...
  self~setDataValue(self~dataValue || .DOMUtil~text(text, "undefined", "null"))
  return .nil
::method insertData unguarded
  use strict arg at, text, ...
  return self~replaceData(at, 0, text)
::method deleteData unguarded
  use strict arg at, many, ...
  return self~replaceData(at, many, "")
::method replaceData unguarded
  use strict arg at, many, text, ...
  at = self~place(at)
  many = self~many(many)
  was = self~dataValue
  whole = .JSText~units(was)
  self~setDataValue(.JSText~join(.JSText~join(.JSText~part(was, 0, at), .DOMUtil~text(text, "undefined", "null")), .JSText~part(was, at + many, whole)))
  return .nil
::method many private unguarded
  use strict arg n
  if \n~datatype("N") then return 0
  if n < 0 then return .JSText~units(self~dataValue)
  return n~trunc
::method substringData unguarded
  use strict arg at, many, ...
  at = self~place(at)
  return .JSString~new(.JSText~part(self~dataValue, at, at + self~many(many)))
::method splitText unguarded
  use strict arg at, ...
  if self~nodeType \= 3 then return .nil
  at = self~place(at)
  whole = self~dataValue
  rest = .DOMText~new(.JSText~part(whole, at, .JSText~units(whole)), self~ownerDocument)
  if self~parentNode~identityHash \== .nil~identityHash then self~parentNode~insertBefore(rest, self~nextSiblingNode)
  self~setDataValue(.JSText~part(whole, 0, at))
  return rest~jsWrapper

/* A list that is read again when the page has changed since (childNodes and the like):
   while (list.length) list[0].remove() comes to an end. */
::class PageList public subclass JSArray
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose node kind name seen proto
  use strict arg node, kind, name
  seen = -1
  proto = .DOMUtil~protoOf(word("HTMLCollection NodeList", 1 + (kind == "nodes")))
  if proto~isA(.JSNull) then proto = .DOMUtil~protoOf("Array")
  if proto~isA(.JSNull) then self~init:super
  else self~init:super(proto)
::method isOfNow unguarded
  expose kind proto
  now = .DOMUtil~protoOf(word("HTMLCollection NodeList", 1 + (kind == "nodes")))
  return now~identityHash == proto~identityHash
::method fresh private unguarded
  expose node kind name seen
  if kind == "class" then now = .DOMNode~changes
  else now = .DOMNode~moves
  if seen = now then return
  self~setElems(node~listed(kind, name))
  seen = now
::method getElems unguarded
  self~fresh
  return self~getElems:super
::method jsLength unguarded
  self~fresh
  return self~jsLength:super
::method ownDescriptor unguarded
  self~fresh
  forward class (super)
::method jsHasOwn unguarded
  self~fresh
  forward class (super)
/* and children.name: by id, then by name */
::method jsGet unguarded
  expose node kind name
  use arg key
  self~fresh
  forward class (super) continue
  found = result
  if kind == "nodes" | \key~isA(.String) then return found
  if \found~isA(.JSUndefined) then return found
  if key == "" | key~datatype("N") then return found
  do one over node~listed(kind, name)
    el = one~hostObject
    if el~nodeType = 1 then if el~getAttributeValue("id") == key | el~getAttributeValue("name") == key then return one
  end
  return found
/* select.options: length = 0 takes all out, options[n] = new Option() puts one in */
::method jsSet unguarded
  expose node kind
  use arg key, value
  if kind == "options" & \key~isA(.JSSymbol) then do
    options = node~optionsList
    if key == "length" then do
      n = .JSConvert~toRexx(value)
      if n~datatype("W") then do i = options~items to n + 1 by -1
        options[i]~parentNode~takeOut(options[i])
      end
      return value
    end
    if key~datatype("W") then do
      new = .JSConvert~toRexx(value)
      if new~isA(.JSHostObject) then new = new~hostObject
      if key < options~items then do
        if new~isA(.DOMNode) then options[key + 1]~parentNode~replaceChild(new, options[key + 1])
        else options[key + 1]~parentNode~takeOut(options[key + 1])
      end
      else if new~isA(.DOMNode) then node~appendChildNode(new)
      return value
    end
  end
  forward class (super)
::method jsKeys unguarded
  self~fresh
  forward class (super)
::method jsOwnKeysAll unguarded
  self~fresh
  forward class (super)

::class DOMText public subclass DOMNode inherit DOMCharacters
::method jsHostMethods unguarded
  return self~jsHostMethods:super self~TEXTMETHODS "splitText"
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose data
  use strict arg data, owner = .nil
  self~init:super(3, "#text", owner)
::method dataValue unguarded
  expose data
  return data
::method interfaceName unguarded
  return "Text"
::method cloneSelf unguarded
  expose data
  return .DOMText~new(data, self~ownerDocument)
::method setDataValue unguarded
  expose data
  use strict arg new
  old = ""
  if var("data") then old = data
  data = new
  .DOMNode~changed
  self~tellWatchers("characterData", .nil, old, .nil, .nil, .nil, .nil)
  return self
::method jsHostGet unguarded
  expose data
  use strict arg key
  if key = "data" | key = "nodeValue" then return data
  if key = "length" then return .JSText~units(data)
  return self~jsHostGet:super(key)
::method jsHostSet unguarded
  expose data
  use strict arg key, value
  if wordpos(key, "data nodeValue textContent") > 0 then do
    self~setDataValue(.DOMUtil~text(value, "undefined"))
    return 1
  end
  return self~jsHostSet:super(key, value)

::class DOMKindOfPage public subclass DOMNode
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  use strict arg name, owner
  self~init:super(10, name, owner)
::method interfaceName unguarded
  return "DocumentType"
::method jsHostGet unguarded
  use strict arg key
  if key == "name" then return self~nodeName
  if key == "publicId" | key == "systemId" then return ""
  return self~jsHostGet:super(key)

::class DOMComment public subclass DOMNode inherit DOMCharacters
::method jsHostMethods unguarded
  return self~jsHostMethods:super self~TEXTMETHODS
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose data
  use strict arg data, owner = .nil
  self~init:super(8, "#comment", owner)
::method interfaceName unguarded
  return "Comment"
::method dataValue unguarded
  expose data
  return data
::method textContentValue unguarded
  expose data
  return data
::method cloneSelf unguarded
  expose data
  return .DOMComment~new(data, self~ownerDocument)
::method jsHostGet unguarded
  expose data
  use strict arg key
  if key = "data" | key = "nodeValue" then return data
  if key = "length" then return .JSText~units(data)
  return self~jsHostGet:super(key)
::method jsHostSet unguarded
  expose data
  use strict arg key, value
  if wordpos(key, "data nodeValue textContent") = 0 then return self~jsHostSet:super(key, value)
  self~setDataValue(.DOMUtil~text(value, "undefined"))
  return 1
::method setDataValue unguarded
  expose data
  use strict arg new
  old = data
  data = new
  .DOMNode~changed
  self~tellWatchers("characterData", .nil, old, .nil, .nil, .nil, .nil)
  return self

::class DOMEvent public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method setPhase unguarded
  expose phase
  use strict arg phase
  return self
::method setPassive unguarded
  expose passive
  use strict arg passive
::method setPath unguarded
  expose path stopped immediateStopped
  use strict arg path
  stopped = 0
  immediateStopped = 0
/* one that a script made without composed: true is not heard outside its shadow tree */
::method staysInShadow unguarded
  expose jsWrapper fromScript
  if \var("fromScript") then return 0
  return \.DOMUtil~yes(jsWrapper~jsGet("composed"))
::method markFromScript unguarded
  expose fromScript
  fromScript = 1
  return .nil
::method jsHostSet unguarded
  use strict arg key, value
  if key == "returnValue" then do              /* the old way to say no */
    if \.DOMUtil~yes(value) then self~preventDefault
    return 1
  end
  if key == "cancelBubble" then do
    if .DOMUtil~yes(value) then self~stopPropagation
    return 1
  end
  return 0
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "markFromScript preventDefault stopPropagation stopImmediatePropagation initEvent initCustomEvent composedPath"
::method init unguarded
  expose type bubbles cancelable target currentTarget defaultPrevented stopped immediateStopped jsWrapper handlerErrors
  use strict arg type, bubbles = 0, cancelable = 0
  target = .nil
  currentTarget = .nil
  defaultPrevented = 0
  stopped = 0
  immediateStopped = 0
  jsWrapper = .nil
  handlerErrors = .array~new
::method eventType unguarded
  expose type
  return type
::method initEvent unguarded
  expose type bubbles cancelable
  use strict arg type, bubbles = 0, cancelable = 0, ...
  bubbles = bubbles == .true | bubbles = 1
  cancelable = cancelable == .true | cancelable = 1
  return .nil
::method initCustomEvent unguarded
  use strict arg type, bubbles = 0, cancelable = 0, detail = .nil, ...
  self~initEvent(type, bubbles, cancelable)
  if detail~identityHash == .nil~identityHash then detail = .JSNull~instance
  self~jsWrapper~jsSet("detail", .JSConvert~ensureValue(detail))
  return .nil
::method composedPath unguarded
  expose path currentTarget
  out = .array~new
  if var("path") then if currentTarget~identityHash \== .nil~identityHash then do node over path
    out~append(node~jsWrapper)
  end
  return .DOMUtil~jsList(out)
/* between the first listener and the last: it cannot be sent once more */
::method underWay unguarded
  expose currentTarget
  return currentTarget~identityHash \== .nil~identityHash
::method sent unguarded                         /* it may be sent again, and is heard again */
  expose stopped immediateStopped
  stopped = 0
  immediateStopped = 0
  return self
::method addHandlerError unguarded
  expose handlerErrors
  use strict arg msg
  handlerErrors~append(msg)
  return self
::method handlerErrors unguarded
  expose handlerErrors
  return handlerErrors
::method bubbles unguarded
  expose bubbles
  return bubbles
::method defaultPrevented unguarded
  expose defaultPrevented
  return defaultPrevented
::method isStopped unguarded
  expose stopped
  return stopped
::method isImmediateStopped unguarded
  expose immediateStopped
  return immediateStopped
::method setTarget unguarded
  expose target
  use strict arg target
  return self
::method setCurrentTarget unguarded
  expose currentTarget
  use strict arg currentTarget
  return self
::method preventDefault unguarded
  expose defaultPrevented cancelable passive
  if var("passive") then if passive then return .nil
  if cancelable then defaultPrevented = 1
  return .nil
::method stopPropagation unguarded
  expose stopped
  stopped = 1
  return .nil
::method stopImmediatePropagation unguarded
  expose stopped immediateStopped
  stopped = 1
  immediateStopped = 1
  return .nil
::method jsWrapper unguarded
  expose jsWrapper type
  if jsWrapper~identityHash == .nil~identityHash then jsWrapper = .JSHostObject~new(self, .DOMUtil~protoOf(self~interfaceName))
  return jsWrapper
::constant OFMOUSE "click mousedown mouseup pointerdown pointerup"
::method setMore unguarded                     /* name, value, name, value ...: key and data of typing */
  expose more
  more = .stringTable~new
  do i = 1 to arg() - 1 by 2
    more[arg(i)] = arg(i + 1)
  end
  return self
::method interfaceName unguarded
  expose type
  select
    when type~left(7) == "pointer" then return "PointerEvent"
    when wordpos(type, self~OFMOUSE) > 0 then return "MouseEvent"
    when wordpos(type, "focus blur focusin focusout") > 0 then return "FocusEvent"
    when type~left(3) == "key" then return "KeyboardEvent"
    when type == "input" | type == "beforeinput" then return "InputEvent"
    otherwise return "Event"
  end
/* the left button, once, with no other key held: what a page asks of a click before it does its own */
::method mouseValue private unguarded
  expose type
  use strict arg key
  if type~left(7) == "pointer" then do
    if key == "pointerType" then return "mouse"
    if key == "pointerId" then return .JSNumber~new(1)
    if key == "isPrimary" then return .true
  end
  select
    when wordpos(key, "button clientX clientY pageX pageY screenX screenY offsetX offsetY x y") > 0 then return .JSNumber~new(0)
    when key == "buttons" then return .JSNumber~new(type~right(4) == "down")
    when key == "detail" | key == "which" then return .JSNumber~new(1)
    when wordpos(key, "ctrlKey shiftKey altKey metaKey") > 0 then return .false
    when key == "relatedTarget" then return .JSNull~instance
    otherwise return .nil
  end
::method jsHostGet unguarded
  expose type bubbles cancelable target currentTarget defaultPrevented phase fromScript more
  use strict arg key
  select
    when key = "type" then return type
    when key = "bubbles" then return bubbles = 1
    when key = "cancelable" then return cancelable = 1
    when key = "defaultPrevented" then return defaultPrevented = 1
    when key = "target" then do
      if target~identityHash == .nil~identityHash then return .JSNull~instance
      return target~jsWrapper
    end
    when key = "srcElement" then return self~jsHostGet("target")
    when key = "eventPhase" then do
      if var("phase") then return .JSNumber~new(phase)
      return .JSNumber~new(0)
    end
    when key = "isTrusted" then return .false
    when key = "timeStamp" then return .JSNumber~new(0)
    when key = "cancelBubble" then return self~isStopped = 1
    when key = "returnValue" then return \defaultPrevented
    when key = "currentTarget" then do
      if currentTarget~identityHash == .nil~identityHash then return .JSNull~instance
      return currentTarget~jsWrapper
    end
    otherwise do
      if var("fromScript") then return .nil
      if var("more") then if more~hasIndex(key) then return more[key]
      if type~left(3) == "key" & wordpos(key, "ctrlKey shiftKey altKey metaKey repeat isComposing") > 0 then return .false
      if wordpos(type, self~OFMOUSE) = 0 then return .nil
      return self~mouseValue(key)
    end
  end

/* a table that gives its names back in the order in which they came */
::class NamesInOrder public subclass stringTable
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method "[]=" unguarded
  expose order
  use strict arg value, name
  if \var("order") then order = .array~new
  if \self~hasIndex(name) then order~append(name)
  forward class (super)
::method put unguarded
  use strict arg value, name
  self[name] = value
::method remove unguarded
  expose order
  use strict arg name
  if self~hasIndex(name) then order~removeItem(name)
  forward class (super)
::method allIndexes unguarded
  expose order
  if \var("order") then return .array~new
  return order~copy
::method empty unguarded
  expose order
  order = .array~new
  forward class (super)

/* element.style: what is written here stands in the attribute too, and the other way round */
/* What a property of a style may be. ~read(name, value) gives the value as a page's script sees it again, or .nil
   if it is none: a browser leaves such a value out, and the one before it stays. Only the properties that are named
   here are judged; any other value is taken as it is. */
::class CSSValues public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method activate class
  expose known colours words kinds
  known = .set~new
  do line over .resources["CSSNAMES"]
    do name over line~makeArray(" "); known~put(name); end
  end
  colours = .set~new
  do line over .resources["CSSCOLOURS"]
    do name over line~makeArray(" "); colours~put(name); end
  end
  kinds = .stringTable~new
  words = .stringTable~new
  do line over .resources["CSSKINDS"]
    parse var line of ":" kind allowed
    do name over of~strip~makeArray(" ")
      kinds[name] = kind
      words[name] = .set~new~union(allowed~strip~makeArray(" "))
    end
  end
::method isProperty class unguarded
  expose known
  use strict arg name
  if name~left(1) == "-" then return name~left(2) == "--" | name~left(8) == "-webkit-"
  return known~hasIndex(name)
/* -webkit-transform is another name for transform, and so on */
::method sameAs class unguarded
  use strict arg name
  if name~left(8) \== "-webkit-" then return name
  plain = name~substr(9)
  if wordpos(plain, "transform transform-origin transform-style transition transition-property transition-duration transition-delay transition-timing-function animation animation-name animation-duration animation-delay animation-direction animation-fill-mode animation-iteration-count animation-play-state animation-timing-function backface-visibility background-clip background-origin background-size border-radius border-top-left-radius border-top-right-radius border-bottom-left-radius border-bottom-right-radius box-shadow box-sizing flex flex-basis flex-direction flex-flow flex-grow flex-shrink flex-wrap align-content align-items align-self justify-content order filter perspective perspective-origin opacity user-select clip-path mask mask-image mask-size mask-position mask-repeat column-count column-gap column-width columns") > 0 then return plain
  return name
::method read class unguarded
  expose kinds words
  use strict arg name, value
  if name~left(2) == "--" then return value
  if \self~isWhole(value) then return .nil
  if \kinds~hasIndex(name) then do
    if value~lower~left(4) \== "url(" | value~right(1) \== ")" then return value
    inner = value~substr(5, value~length - 5)~strip                     /* an address gets its quotes */
    if inner~verify("""'() ", "M") > 0 | inner == "" then return value
    return 'url("'inner'")'
  end
  small = value~lower
  if small~verify("()", "M") > 0 then do
    do f over .array~of("var(", "env(", "attr(")
      if small~pos(f) > 0 then return value
    end
  end
  if wordpos(small, "inherit initial unset revert revert-layer") > 0 then return small
  kind = kinds[name]
  allowed = words[name]
  select case kind
    when "word" then if allowed~hasIndex(small) then return small
    when "words" then do
      do w over small~space~makeArray(" ")
        if \allowed~hasIndex(w) then return .nil
      end
      return small~space
    end
    when "colour" then return self~colour(value)
    when "length", "size" then return self~length(small, allowed, kind == "size")
    when "sides", "sizes" then do
      parts = .CSSParser~splitTop(small~space, " ")
      if parts~items > 4 then return .nil
      out = ""
      do w over parts
        w = self~length(w, allowed, kind == "sizes")
        if w~isNil then return .nil
        out = out w
      end
      return out~strip
    end
    when "whole" then do
      if allowed~hasIndex(small) then return small
      if small~datatype("W") then if small~verify("+-0123456789") = 0 then return small + 0
      if small~pos("(") > 0 then return value
    end
    when "number" then do
      if allowed~hasIndex(small) then return small
      n = self~number(small)
      if \n~isNil then do
        if n < 0 & name \== "opacity" then return .nil
        return n
      end
      if name == "opacity" & small~right(1) == "%" then do
        n = self~number(small~left(small~length - 1))
        if \n~isNil then return self~number(n / 100)
      end
      if small~pos("(") > 0 then return value
      if name == "line-height" then return self~length(small, allowed, 1)
    end
    when "edge" then do                                   /* width, kind and colour in any order, each once */
      have = .set~new
      out = .stringTable~new
      do w over .CSSParser~splitTop(value~space, " ")
        l = w~lower
        if wordpos(l, "none hidden dotted dashed solid double groove ridge inset outset auto") > 0 then what = "kind"
        else do
          c = self~length(l, .set~of("thin", "medium", "thick"), 1)
          what = "width"
          if c~isNil then do
            c = self~colour(w)
            what = "colour"
          end
          if c~isNil then return .nil
          l = c
        end
        if have~hasIndex(what) then return .nil
        have~put(what)
        out[what] = l
      end
      return self~inOrder(out)
    end
    otherwise return value
  end
  return .nil
::method inOrder class private unguarded
  use strict arg parts
  out = ""
  do what over .array~of("width", "kind", "colour")
    if parts~hasIndex(what) then out = out parts[what]
  end
  return out~strip
/* quotes and brackets closed, and no ; or ! outside them */
::method isWhole class private unguarded
  use strict arg value
  if value~verify(";!()[]{}""'\", "M") = 0 then return 1
  open = ""
  quote = ""
  skip = 0
  do i = 1 to value~length
    c = value~subchar(i)
    if skip then do
      skip = 0
      iterate
    end
    if c == "\" then skip = 1
    else if quote \== "" then do
      if c == quote then quote = ""
    end
    else if c == '"' | c == "'" then do
      if open~right(1) \== "u" then quote = c
    end
    else if c == "(" then do
      if value~lower~substr(max(1, i - 4), min(4, i - 1)) == " url" | value~lower~left(i - 1) == "url" then do
        if verify(value~substr(i + 1)~strip("L")~left(1), """'") > 0 then open = open"u"
        else open = open")"
      end
      else open = open")"
    end
    else if c == "[" then open = open"]"
    else if c == ")" | c == "]" then do
      last = open~right(1)
      if last \== c then if \(last == "u" & c == ")") then return 0
      open = open~left(open~length - 1)
    end
    else if wordpos(c, "; ! { }") > 0 then if open~right(1) \== "u" then return 0
  end
  return quote == ""                       /* what is open at the end is closed there */
::method number class private unguarded
  use strict arg text
  if text == "" then return .nil
  if text~verify("+-.0123456789e") > 0 | text~right(1) == "." then return .nil
  if \text~datatype("N") then return .nil
  numeric digits 12
  n = text + 0
  if n~pos("E") > 0 then n = n~format(, 6, 0)~strip
  if n~pos(".") > 0 then n = n~strip("T", "0")~strip("T", ".")
  return n
::method length class private unguarded
  use strict arg text, allowed, noLess = 0
  if allowed~hasIndex(text) then return text
  if text~right(1) == ")" then return text
  at = text~verify("+-.0123456789")
  if at = 0 then do
    n = self~number(text)
    if n~isNil then return .nil
    if n = 0 then return "0px"
    return .nil
  end
  if text~subchar(at) == "e" then if text~substr(at + 1, 1)~verify("+-0123456789") = 0 then at = at + text~substr(at + 1)~verify("+-0123456789")
  if at < 2 then return .nil
  n = self~number(text~left(at - 1))
  if n~isNil then return .nil
  unit = text~substr(at)
  if unit~left(1) == " " then return .nil
  if wordpos(unit, "px em rem % vh vw vmin vmax ex ch cm mm in pt pc q fr lh rlh ic cap rex rch ric rcap svh svw lvh lvw dvh dvw svmin svmax lvmin lvmax dvmin dvmax vi vb svi svb lvi lvb dvi dvb cqw cqh cqi cqb cqmin cqmax") = 0 then return .nil
  if unit == "fr" then return .nil
  if noLess then if n < 0 then return .nil
  return n || unit
::method colour class private unguarded
  expose colours
  use strict arg text
  small = text~lower
  if colours~hasIndex(small) then return small
  if small~left(1) == "#" then do
    hex = small~substr(2)
    if wordpos(hex~length, "3 4 6 8") = 0 then return .nil
    if hex~verify("0123456789abcdef") > 0 then return .nil
    if hex~length < 5 then do
      each = ""
      do i = 1 to hex~length; each = each || hex~subchar(i)~copies(2); end
      hex = each
    end
    out = hex~substr(1, 2)~x2d"," hex~substr(3, 2)~x2d"," hex~substr(5, 2)~x2d
    if hex~length = 6 then return "rgb("out")"
    a = hex~substr(7, 2)~x2d
    if a = 255 then return "rgb("out")"
    short = (a / 255)~format(, 2)
    if (short * 255)~format(, 0) \= a then short = (a / 255)~format(, 3)
    short = self~number(short)
    return "rgba("out"," short")"
  end
  parse var small call "(" inner ")" rest
  if rest \== "" | small~right(1) \== ")" then return .nil
  if call == "rgb" | call == "rgba" then do
    if inner~strip == "" then return .nil
    if inner~pos("(") > 0 then return text
    parts = inner~translate("  ", ",/")~space~makeArray(" ")
    if parts~items < 3 | parts~items > 4 then return .nil
    out = ""
    do i = 1 to 3
      n = parts[i]
      if \n~datatype("N") then return text
      out = out || max(0, min(255, n~format(, 0)))", "
    end
    out = out~left(out~length - 2)
    if parts~items = 3 then return "rgb("out")"
    a = parts[4]
    if a~right(1) == "%" then a = a~left(a~length - 1) / 100
    if \a~datatype("N") then return text
    a = self~number(max(0, min(1, a)))
    if a = 1 then return "rgb("out")"
    return "rgba("out"," a")"
  end
  if call == "hsl" | call == "hsla" then do
    parts = inner~translate("  ", ",/")~space~makeArray(" ")
    if parts~items < 3 | parts~items > 4 then return .nil
    h = parts[1]
    if h~right(3) == "deg" then h = h~left(h~length - 3)
    sat = parts[2]~strip("T", "%")
    light = parts[3]~strip("T", "%")
    if \h~datatype("N") | \sat~datatype("N") | \light~datatype("N") then return text
    sat = max(0, min(100, sat)) / 100
    light = max(0, min(100, light)) / 100
    h = h // 360
    if h < 0 then h = h + 360
    out = ""
    do n over .array~of(0, 8, 4)
      k = (n + h / 30) // 12
      out = out || ((light - sat * min(light, 1 - light) * max(-1, min(k - 3, 9 - k, 1))) * 255)~format(, 0)~strip || ", "
    end
    if parts~items = 4 then return self~colour("rgba("out || parts[4]")")
    return "rgb("out~left(out~length - 2)")"
  end
  if wordpos(call, "hwb lab lch oklab oklch color color-mix light-dark device-cmyk") > 0 then return text
  return .nil
::resource CSSNAMES
accent-color align-content align-items align-self alignment-baseline all anchor-name anchor-scope animation animation-composition animation-delay
animation-delay-end animation-delay-start animation-direction animation-duration animation-fill-mode animation-iteration-count animation-name
animation-play-state animation-range animation-range-end animation-range-start animation-timeline animation-timing-function animation-trigger
appearance aspect-ratio backdrop-filter backface-visibility background background-attachment background-blend-mode background-clip background-color
background-image background-origin background-position background-position-block background-position-inline background-position-x
background-position-y background-repeat background-repeat-block background-repeat-inline background-repeat-x background-repeat-y background-size
baseline-shift baseline-source block-ellipsis block-size block-step-align block-step-insert block-step-round block-step-size bookmark-level
bookmark-state border border-block border-block-clip border-block-color border-block-end border-block-end-clip border-block-end-color
border-block-end-radius border-block-end-style border-block-end-width border-block-start border-block-start-clip border-block-start-color
border-block-start-radius border-block-start-style border-block-start-width border-block-style border-block-width border-bottom border-bottom-clip
border-bottom-color border-bottom-left-radius border-bottom-radius border-bottom-right-radius border-bottom-style border-bottom-width border-boundary
border-clip border-collapse border-color border-end-end-radius border-end-start-radius border-image border-image-outset border-image-repeat
border-image-slice border-image-source border-image-width border-inline border-inline-clip border-inline-color border-inline-end
border-inline-end-clip border-inline-end-color border-inline-end-radius border-inline-end-style border-inline-end-width border-inline-start
border-inline-start-clip border-inline-start-color border-inline-start-radius border-inline-start-style border-inline-start-width border-inline-style
border-inline-width border-left border-left-clip border-left-color border-left-radius border-left-style border-left-width border-limit border-radius
border-right border-right-clip border-right-color border-right-radius border-right-style border-right-width border-shape border-spacing
border-start-end-radius border-start-start-radius border-style border-top border-top-clip border-top-color border-top-left-radius border-top-radius
border-top-right-radius border-top-style border-top-width border-width bottom box-decoration-break box-shadow box-shadow-blur box-shadow-color
box-shadow-offset box-shadow-position box-shadow-spread box-sizing box-snap break-after break-before break-inside caption-side caret caret-animation
caret-color caret-shape clear clip clip-path clip-rule color color-adjust color-interpolation color-interpolation-filters color-scheme column-count
column-fill column-gap column-height column-rule column-rule-break column-rule-color column-rule-inset column-rule-inset-cap column-rule-inset-cap-end
column-rule-inset-cap-start column-rule-inset-end column-rule-inset-junction column-rule-inset-junction-end column-rule-inset-junction-start
column-rule-inset-start column-rule-style column-rule-visibility-items column-rule-width column-span column-width column-wrap columns contain
contain-intrinsic-block-size contain-intrinsic-height contain-intrinsic-inline-size contain-intrinsic-size contain-intrinsic-width container
container-name container-type content content-visibility continue corner corner-block-end corner-block-end-shape corner-block-start
corner-block-start-shape corner-bottom corner-bottom-left corner-bottom-left-shape corner-bottom-right corner-bottom-right-shape corner-bottom-shape
corner-end-end corner-end-end-shape corner-end-start corner-end-start-shape corner-inline-end corner-inline-end-shape corner-inline-start
corner-inline-start-shape corner-left corner-left-shape corner-right corner-right-shape corner-shape corner-start-end corner-start-end-shape
corner-start-start corner-start-start-shape corner-top corner-top-left corner-top-left-shape corner-top-right corner-top-right-shape corner-top-shape
counter-increment counter-reset counter-set cursor cx cy d direction display display-visibility dominant-baseline dynamic-range-limit empty-cells
environment-intensity environment-map environment-rotate field-sizing fill fill-opacity fill-rule filter flex flex-basis flex-direction flex-flow
flex-grow flex-line-count flex-shrink flex-wrap float float-defer float-offset float-reference flood-color flood-opacity flow-from font font-family
font-feature-settings font-kerning font-language-override font-optical-sizing font-palette font-size font-size-adjust font-stretch font-style
font-synthesis font-synthesis-position font-synthesis-small-caps font-synthesis-style font-synthesis-weight font-variant font-variant-alternates
font-variant-caps font-variant-east-asian font-variant-emoji font-variant-ligatures font-variant-numeric font-variant-position font-variation-settings
font-weight font-width footnote-display footnote-policy forced-color-adjust frame-sizing gap glyph-orientation-vertical grid grid-area
grid-auto-columns grid-auto-flow grid-auto-rows grid-column grid-column-end grid-column-gap grid-column-start grid-gap grid-row grid-row-end
grid-row-gap grid-row-start grid-template grid-template-areas grid-template-columns grid-template-rows hanging-punctuation height hyphenate-character
hyphenate-limit-chars hyphenate-limit-last hyphenate-limit-lines hyphenate-limit-zone hyphens image-animation image-orientation image-rendering
image-resolution initial-letter initial-letter-align initial-letter-wrap inline-size inline-sizing input-security inset inset-back inset-block
inset-block-end inset-block-start inset-front inset-inline inset-inline-end inset-inline-start interactivity interest-delay interest-delay-end
interest-delay-start interpolate-size isolation justify-content justify-items justify-self left letter-spacing lighting-color line-break line-clamp
line-fit-edge line-grid line-height line-height-step line-padding line-snap link-parameters list-style list-style-image list-style-position
list-style-type margin margin-block margin-block-end margin-block-start margin-bottom margin-break margin-inline margin-inline-end margin-inline-start
margin-left margin-right margin-top margin-trim marker marker-end marker-mid marker-side marker-start mask mask-border mask-border-mode
mask-border-outset mask-border-repeat mask-border-slice mask-border-source mask-border-width mask-clip mask-composite mask-image mask-mode mask-origin
mask-position mask-repeat mask-size mask-type math-depth math-shift math-style max-block-size max-height max-inline-size max-lines max-size max-width
min-block-size min-height min-inline-size min-intrinsic-sizing min-size min-width mix-blend-mode object-fit object-position object-view-box offset
offset-anchor offset-distance offset-path offset-position offset-rotate opacity order orphans outline outline-color outline-offset outline-style
outline-width overflow overflow-anchor overflow-block overflow-clip-margin overflow-clip-margin-block overflow-clip-margin-block-end
overflow-clip-margin-block-start overflow-clip-margin-bottom overflow-clip-margin-inline overflow-clip-margin-inline-end
overflow-clip-margin-inline-start overflow-clip-margin-left overflow-clip-margin-right overflow-clip-margin-top overflow-inline overflow-wrap
overflow-x overflow-y overlay overscroll-behavior overscroll-behavior-block overscroll-behavior-inline overscroll-behavior-x overscroll-behavior-y
overscroll-container-type padding padding-block padding-block-end padding-block-start padding-bottom padding-inline padding-inline-end
padding-inline-start padding-left padding-right padding-top page page-break-after page-break-before page-break-inside paint-order pause-after
pause-before perspective perspective-origin place-content place-items place-self pointer-events portal-action portal-stage portal-transform position
position-anchor position-area position-context position-try position-try-fallbacks position-try-order position-visibility print-color-adjust quotes r
reading-flow reading-order region-fragment resize rest-after rest-before right rotate row-gap row-rule row-rule-break row-rule-color row-rule-inset
row-rule-inset-cap row-rule-inset-cap-end row-rule-inset-cap-start row-rule-inset-end row-rule-inset-junction row-rule-inset-junction-end
row-rule-inset-junction-start row-rule-inset-start row-rule-style row-rule-visibility-items row-rule-width ruby-align ruby-merge ruby-overhang
ruby-position rule rule-break rule-color rule-inset rule-inset-cap rule-inset-end rule-inset-junction rule-inset-start rule-overlap rule-style
rule-visibility-items rule-width rx ry scale scroll-axis-lock scroll-behavior scroll-initial-target scroll-margin scroll-margin-block
scroll-margin-block-end scroll-margin-block-start scroll-margin-bottom scroll-margin-inline scroll-margin-inline-end scroll-margin-inline-start
scroll-margin-left scroll-margin-right scroll-margin-top scroll-marker-group scroll-padding scroll-padding-block scroll-padding-block-end
scroll-padding-block-start scroll-padding-bottom scroll-padding-inline scroll-padding-inline-end scroll-padding-inline-start scroll-padding-left
scroll-padding-right scroll-padding-top scroll-snap-align scroll-snap-stop scroll-snap-type scroll-target-group scroll-timeline scroll-timeline-axis
scroll-timeline-name scrollbar-color scrollbar-gutter scrollbar-width shape-image-threshold shape-margin shape-outside shape-padding shape-rendering
size slider-orientation spatial spatial-navigation-action spatial-navigation-contain spatial-navigation-function speak speak-as stop-color
stop-opacity stroke stroke-dasharray stroke-dashoffset stroke-linecap stroke-linejoin stroke-miterlimit stroke-opacity stroke-width tab-size
table-layout text-align text-align-all text-align-last text-anchor text-autospace text-autospace-size text-box text-box-edge text-box-trim
text-combine-upright text-decoration text-decoration-color text-decoration-inset text-decoration-line text-decoration-skip text-decoration-skip-box
text-decoration-skip-ink text-decoration-skip-self text-decoration-skip-spaces text-decoration-style text-decoration-thickness text-emphasis
text-emphasis-color text-emphasis-position text-emphasis-skip text-emphasis-style text-fit text-group-align text-indent text-justify text-orientation
text-overflow text-rendering text-shadow text-size-adjust text-spacing text-spacing-trim text-transform text-underline-offset text-underline-position
text-wrap text-wrap-mode text-wrap-style timeline-scope timeline-trigger timeline-trigger-activation-range timeline-trigger-activation-range-end
timeline-trigger-activation-range-start timeline-trigger-active-range timeline-trigger-active-range-end timeline-trigger-active-range-start
timeline-trigger-name timeline-trigger-source top touch-action transform transform-box transform-origin transform-style transition transition-behavior
transition-delay transition-duration transition-property transition-timing-function translate trigger-scope unicode-bidi user-select vector-effect
vertical-align view-timeline view-timeline-axis view-timeline-inset view-timeline-name view-transition-class view-transition-group
view-transition-name view-transition-scope visibility voice-balance voice-duration voice-stress white-space white-space-collapse white-space-trim
widows width will-change window-drag word-break word-space-transform word-spacing word-wrap wrap-after wrap-before wrap-flow wrap-inside wrap-through
writing-mode x y z-align-items z-align-self z-index zoom
::END
::resource CSSCOLOURS
aliceblue antiquewhite aqua aquamarine azure beige bisque black blanchedalmond blue blueviolet brown burlywood cadetblue chartreuse chocolate coral
cornflowerblue cornsilk crimson cyan darkblue darkcyan darkgoldenrod darkgray darkgreen darkgrey darkkhaki darkmagenta darkolivegreen darkorange
darkorchid darkred darksalmon darkseagreen darkslateblue darkslategray darkslategrey darkturquoise darkviolet deeppink deepskyblue dimgray dimgrey
dodgerblue firebrick floralwhite forestgreen fuchsia gainsboro ghostwhite gold goldenrod gray green greenyellow grey honeydew hotpink indianred indigo
ivory khaki lavender lavenderblush lawngreen lemonchiffon lightblue lightcoral lightcyan lightgoldenrodyellow lightgray lightgreen lightgrey lightpink
lightsalmon lightseagreen lightskyblue lightslategray lightslategrey lightsteelblue lightyellow lime limegreen linen magenta maroon mediumaquamarine
mediumblue mediumorchid mediumpurple mediumseagreen mediumslateblue mediumspringgreen mediumturquoise mediumvioletred midnightblue mintcream mistyrose
moccasin navajowhite navy oldlace olive olivedrab orange orangered orchid palegoldenrod palegreen paleturquoise palevioletred papayawhip peachpuff
peru pink plum powderblue purple rebeccapurple red rosybrown royalblue saddlebrown salmon sandybrown seagreen seashell sienna silver skyblue slateblue
slategray slategrey snow springgreen steelblue tan teal thistle tomato turquoise violet wheat white whitesmoke yellow yellowgreen transparent
currentcolor canvas canvastext linktext visitedtext activetext buttonface buttontext buttonborder field fieldtext highlight highlighttext selecteditem
selecteditemtext mark marktext graytext accentcolor accentcolortext
::END
::resource CSSKINDS
color background-color border-top-color border-right-color border-bottom-color border-left-color outline-color text-decoration-color caret-color column-rule-color:colour
width height min-width min-height:size auto none min-content max-content fit-content stretch -webkit-fill-available -webkit-fit-content -moz-fit-content -webkit-min-content -webkit-max-content intrinsic
max-width max-height:size none min-content max-content fit-content stretch -webkit-fill-available -webkit-fit-content -moz-fit-content -webkit-min-content -webkit-max-content
left right top bottom margin-top margin-right margin-bottom margin-left margin-block-start margin-block-end margin-inline-start margin-inline-end:length auto
margin inset:sides auto
padding-top padding-right padding-bottom padding-left padding-block-start padding-block-end padding-inline-start padding-inline-end:size
padding:sizes
font-size:size xx-small x-small small medium large x-large xx-large xxx-large smaller larger math
letter-spacing word-spacing:length normal
text-indent:sides hanging each-line
border-top-width border-right-width border-bottom-width border-left-width outline-width column-rule-width:size thin medium thick
border-width:sizes thin medium thick
border-top-style border-right-style border-bottom-style border-left-style:word none hidden dotted dashed solid double groove ridge inset outset
border-style:words none hidden dotted dashed solid double groove ridge inset outset
outline-style:word auto none dotted dashed solid double groove ridge inset outset
border border-top border-right border-bottom border-left outline:edge
display:words none contents block inline inline-block flow flow-root flex inline-flex grid inline-grid ruby ruby-base ruby-text ruby-base-container ruby-text-container math table inline-table table-row table-cell table-row-group table-header-group table-footer-group table-column table-column-group table-caption list-item run-in -webkit-box -webkit-inline-box -webkit-flex -webkit-inline-flex grid-lanes inline-grid-lanes
position:word static relative absolute fixed sticky -webkit-sticky
visibility:word visible hidden collapse
float:word none left right inline-start inline-end
clear:word none left right both inline-start inline-end
overflow:words visible hidden clip scroll auto overlay
overflow-x overflow-y:word visible hidden clip scroll auto overlay
opacity:number
z-index:whole auto
order:whole
flex-grow flex-shrink:number
line-height:number normal
box-sizing:word content-box border-box
flex-direction:word row row-reverse column column-reverse
flex-wrap:word nowrap wrap wrap-reverse
text-align:word left right center justify start end match-parent justify-all -webkit-center -webkit-left -webkit-right -webkit-auto
text-transform:words none capitalize uppercase lowercase full-width full-size-kana math-auto
font-weight:number normal bold bolder lighter
border-collapse:word collapse separate
table-layout:word auto fixed
direction:word ltr rtl
white-space:words normal nowrap pre pre-wrap pre-line break-spaces collapse preserve preserve-breaks wrap balance stable
font-style:words normal italic oblique
pointer-events:word auto none visiblepainted visiblefill visiblestroke visible painted fill stroke all bounding-box
user-select:word auto text none contain all
object-fit:word fill contain cover none scale-down
resize:word none both horizontal vertical block inline
::END

::class CSSStyleDeclaration public
::method jsHostNumbers unguarded      /* all else here is text */
  return "length"
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "setProperty getPropertyValue getPropertyPriority removeProperty item"
::method init unguarded
  expose props important ownerElement
  use strict arg ownerElement = .nil
  props = .NamesInOrder~new
  important = .stringTable~new
::method setProperty unguarded
  expose props important
  use strict arg name, value, priority = "", ...
  name = .DOMUtil~text(name, "undefined", "null")
  if name~left(2) \== "--" then name = .CSSValues~sameAs(name~lower)
  value = .DOMUtil~text(value, "undefined", "")~strip
  if value == "" then return self~dropped(name)
  if value~lower~right(10) == "!important" then return .nil       /* that is said by the third word only */
  priority = .DOMUtil~text(priority, "", "")~lower
  if priority \== "" & priority \== "important" then return .nil
  if \.CSSValues~isProperty(name) then return .nil
  value = .CSSValues~read(name, value)
  if value~isNil then return .nil
  props[name] = value
  if priority == "" then important~remove(name)
  else important[name] = 1
  self~written
  return .nil
::method dropped private unguarded
  expose props important
  use strict arg name
  if props~hasIndex(name) then do
    props~remove(name)
    important~remove(name)
    self~written
  end
  return .nil
::method written private unguarded
  expose ownerElement
  .DOMNode~changed
  if ownerElement~identityHash \== .nil~identityHash then ownerElement~styleWritten(self~cssTextValue)
::method getPropertyValue unguarded
  expose props
  use strict arg name, ...
  if name~left(2) \== "--" then name = .CSSValues~sameAs(lower(name))
  if props~hasIndex(name) then return props[name]
  parse var name whole "-" side
  if side \== "" then if whole == "margin" | whole == "padding" then if props~hasIndex(whole) then do
    at = wordpos(side, "top right bottom left")
    values = props[whole]
    if at > 0 & values~pos("(") = 0 then return word(values, word(word("1,1,1,1 1,2,1,2 1,2,3,2 1,2,3,4", max(1, min(4, words(values))))~translate(" ", ","), at))
  end
  return ""
::method getPropertyPriority unguarded
  expose important
  use strict arg name, ...
  if important~hasIndex(lower(name)) then return "important"
  return ""
::method removeProperty unguarded
  use strict arg name, ...
  name = .DOMUtil~text(name, "undefined", "null")
  if name~left(2) \== "--" then name = name~lower
  old = self~getPropertyValue(name)
  self~dropped(name)
  return old
::method item unguarded
  expose props
  use strict arg n = 0, ...
  if \n~datatype("W") then n = 0
  if n < 0 | n >= props~items then return ""
  return props~allIndexes[n + 1]
::method properties unguarded
  expose props
  return props
::method importantOnes unguarded
  expose important
  return important
::method cssTextValue unguarded
  expose props important
  out = ""
  do k over props~allIndexes
    out = out k || ":" props[k] || word("; !important;", 1 + important~hasIndex(k))~changeStr("!", " !")
  end
  return strip(out)
::method setCssText unguarded
  use strict arg text
  self~readText(text)
  self~written
  return self
::method readText unguarded           /* the attribute has been written */
  expose props important
  use strict arg text
  .DOMNode~changed
  read = .CSSParser~parseDeclarationsWithImportant(text, 1)
  props = read["props"]
  important = read["important"]
::method jsHostGet unguarded
  expose props
  use strict arg key
  if key = "cssText" then return self~cssTextValue
  if key == "length" then return props~items
  if key == "parentRule" then return .JSNull~instance
  if key~datatype("W") then do
    if key < 0 | key >= props~items then return .nil
    return props~allIndexes[key + 1]
  end
  if wordpos(key, self~jsHostMethods) > 0 then return .nil      /* a method, not a property */
  name = self~nameOf(key)
  if \.CSSValues~isProperty(name) | name~left(2) == "--" then return .nil
  return self~getPropertyValue(name)
::method nameOf private unguarded
  use strict arg key
  if key == "cssFloat" then return "float"
  name = .CSSParser~camelToKebab(key)
  if name~left(7) == "webkit-" then return .CSSValues~sameAs("-"name)
  return name
::method jsHostSet unguarded
  use strict arg key, value
  if key = "cssText" then do
    self~setCssText(.DOMUtil~text(value, "undefined", ""))
    return 1
  end
  if key~datatype("W") | key == "length" then return 1
  name = self~nameOf(key)
  if \.CSSValues~isProperty(name) | name~left(2) == "--" then return 0          /* a thing of the script's own */
  self~setProperty(name, value)
  return 1

::class DOMClassList public
::method jsHostNumbers unguarded      /* all else here is text */
  return "length"
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "add remove toggle contains item replace supports"
/* the words of an attribute as a list: class (classList) or rel (relList) */
::method init unguarded
  expose element name
  use strict arg element, name = "class"
::method tokens unguarded
  expose element name
  if name == "class" then text = element~classText
  else text = element~getAttributeValue(name)
  out = .array~new                             /* each word once */
  do w over .DOMUtil~splitWords(text)
    if .DOMUtil~indexOf(out, w) = 0 then out~append(w)
  end
  return out
::method wholeText private unguarded
  expose element name
  return element~getAttributeValue(name)
::method jsHostSet unguarded
  expose element name
  use strict arg key, value
  if key \== "value" then return 0
  element~setAttributeValue(name, .DOMUtil~text(value, "undefined", "null"))
  return 1
::method save unguarded
  expose element name
  use strict arg toks
  element~setAttributeValue(name, toks~toString("L", " "))
  return self
::method supports unguarded            /* link.relList.supports('prefetch'): nothing is fetched ahead for a page */
  return .false
::method good private unguarded
  use strict arg words
  out = .array~new
  do w over words
    w = .DOMUtil~text(w, "undefined", "null")
    if w == "" then .DOMUtil~fail("SyntaxError", "A class name is missing")
    if w~verify(" " || "090a0c0d"x, "M") > 0 then .DOMUtil~fail("InvalidCharacterError", "'" || w || "' has a blank in it")
    out~append(w)
  end
  return out
::method add unguarded
  toks = self~tokens
  do name over self~good(arg(1, "A"))
    if .DOMUtil~indexOf(toks, name) = 0 then toks~append(name)
  end
  return self~save(toks)
::method remove unguarded
  toks = self~tokens
  do name over self~good(arg(1, "A"))
    idx = .DOMUtil~indexOf(toks, name)
    if idx > 0 then toks~delete(idx)
  end
  if toks~items = 0 & \self~isSet then return self          /* no class="" where none was */
  return self~save(toks)
::method isSet private unguarded
  expose element name
  return element~hasAttributeValue(name)
::method toggle unguarded
  use strict arg name, force = .nil, ...
  name = self~good(.array~of(name))[1]
  want = \self~contains(name)
  if force~identityHash \== .nil~identityHash then want = force == .true | force = 1
  if want then self~add(name)
  else self~remove(name)
  if want then return .true
  return .false
::method replace unguarded
  use strict arg old, new, ...
  if \self~contains(old) then return .false
  toks = self~tokens
  at = .DOMUtil~indexOf(toks, old~string)
  other = .DOMUtil~indexOf(toks, new~string)
  toks[min(at, max(other, 0) + at * (other = 0))] = new~string
  if other > 0 & other \= at then toks~delete(max(at, other))
  self~save(toks)
  return .true
::method item unguarded
  use strict arg n = 0, ...
  toks = self~tokens
  if \n~datatype("W") then n = 0
  if n < 0 | n >= toks~items then return .JSNull~instance
  return toks[n + 1]
::method contains unguarded
  expose element name
  use strict arg word, ...
  if name == "class" then return wordpos(word, element~classText) > 0
  return .DOMUtil~indexOf(self~tokens, word~string) > 0
::method jsHostGet unguarded
  use strict arg key
  if key = "length" then return self~tokens~items
  if key = "value" then return self~wholeText
  if key~datatype("W") then if key >= 0 & key < self~tokens~items then return self~tokens[key + 1]
  return .nil

::class DOMElement public subclass DOMNode
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::attribute markNumber unguarded      /* set while a screen is made */
::attribute masked unguarded          /* the host program does not want its value drawn */
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  expose tagName
  names = self~jsHostMethods:super "getAttribute setAttribute hasAttribute removeAttribute querySelector querySelectorAll matches closest getElementsByTagName getElementsByClassName append prepend replaceChildren hasAttributes getAttributeNames getAttributeNode removeAttributeNode setAttributeNode getAttributeNS setAttributeNS removeAttributeNS hasAttributeNS toggleAttribute attachShadow classOwns insertAdjacentHTML insertAdjacentElement insertAdjacentText webkitMatchesSelector getElementsByTagNameNS focus blur select getBoundingClientRect getClientRects scrollIntoView scrollTo scrollBy setCustomValidity checkValidity reportValidity"
  select
    when tagName == "form" then names = names "submit requestSubmit reset"
    when tagName == "input" | tagName == "textarea" then names = names "setSelectionRange setRangeText stepUp stepDown"
    when tagName == "select" then names = names "add item namedItem"
    when tagName == "table" then names = names "insertRow deleteRow createTHead createTFoot createTBody createCaption deleteTHead deleteTFoot deleteCaption"
    when wordpos(tagName, "thead tbody tfoot") > 0 then names = names "insertRow deleteRow"
    when tagName == "tr" then names = names "insertCell deleteCell"
    otherwise nop
  end
  return names
/* TABLES, as a script builds and reads them */
::method partsOf private unguarded             /* its children with one of these tags */
  use strict arg tags
  out = .array~new
  do c over self~childNodesList
    if c~nodeType = 1 then if wordpos(c~tagNameValue, tags) > 0 then out~append(c)
  end
  return out
::method rowList unguarded
  if self~tagNameValue \== "table" then return self~partsOf("tr")
  out = .array~new                             /* those of the head first, those of the foot last */
  do p over self~partsOf("thead"); out~appendAll(p~rowList); end
  do p over self~partsOf("tr tbody")
    if p~tagNameValue == "tr" then out~append(p)
    else out~appendAll(p~rowList)
  end
  do p over self~partsOf("tfoot"); out~appendAll(p~rowList); end
  return out
::method cellList unguarded
  return self~partsOf("td th")
::method firstPart private unguarded
  use strict arg tag
  all = self~partsOf(tag)
  if all~items = 0 then return .JSNull~instance
  return all[1]~jsWrapper
::method within private unguarded              /* the nearest above it with one of these tags, or .nil */
  use strict arg tags
  up = self~parentNode
  do while up~identityHash \== .nil~identityHash
    if up~nodeType = 1 then if wordpos(up~tagNameValue, tags) > 0 then return up
    up = up~parentNode
  end
  return .nil
::method newIn private unguarded
  use strict arg tag
  return .DOMElement~new(tag, self~ownerDocument)
::method placeNumber private unguarded
  use strict arg n, most
  if \n~datatype("W") then n = 0
  if n < -1 | n > most then .DOMUtil~fail("IndexSizeError", "There is no place" n "here")
  if n = -1 then return most
  return n
::method insertRow unguarded
  use strict arg n = (-1), ...
  rows = self~rowList
  n = self~placeNumber(n, rows~items)
  row = self~newIn("tr")
  if n < rows~items then rows[n + 1]~parentNode~insertBefore(row, rows[n + 1])
  else if self~tagNameValue \== "table" then self~appendChildNode(row)
  else if rows~items > 0 then rows[rows~items]~parentNode~appendChildNode(row)
  else do
    bodies = self~partsOf("tbody")
    if bodies~items = 0 then bodies~append(self~appendChildNode(self~newIn("tbody")))
    bodies[bodies~items]~appendChildNode(row)
  end
  return row~jsWrapper
::method insertCell unguarded
  use strict arg n = (-1), ...
  cells = self~cellList
  n = self~placeNumber(n, cells~items)
  cell = self~newIn("td")
  if n < cells~items then self~insertBefore(cell, cells[n + 1])
  else self~appendChildNode(cell)
  return cell~jsWrapper
::method deleteRow unguarded
  use strict arg n, ...
  return self~deleted(self~rowList, n)
::method deleteCell unguarded
  use strict arg n, ...
  return self~deleted(self~cellList, n)
::method deleted private unguarded
  use strict arg all, n
  if \n~datatype("W") then n = 0
  if n = -1 then n = all~items - 1
  if n = -1 then return .nil
  if n < 0 | n >= all~items then .DOMUtil~fail("IndexSizeError", "There is no place" n "here")
  all[n + 1]~parentNode~takeOut(all[n + 1])
  return .nil
::method createTHead unguarded
  return self~created("thead")
::method createTFoot unguarded
  return self~created("tfoot")
::method createCaption unguarded
  return self~created("caption")
::method createTBody unguarded
  bodies = self~partsOf("tbody")
  new = self~newIn("tbody")
  if bodies~items = 0 then self~appendChildNode(new)
  else self~insertBefore(new, bodies[bodies~items]~nextSiblingNode)
  return new~jsWrapper
::method created private unguarded
  use strict arg tag
  is = self~partsOf(tag)
  if is~items > 0 then return is[1]~jsWrapper
  new = self~newIn(tag)
  if tag == "tfoot" then self~appendChildNode(new)
  else do
    ref = self~firstChildNode
    if tag == "thead" then do while ref~identityHash \== .nil~identityHash
      if ref~nodeType = 1 then if wordpos(ref~tagNameValue, "caption colgroup") = 0 then leave
      ref = ref~nextSiblingNode
    end
    self~insertBefore(new, ref)
  end
  return new~jsWrapper
::method deleteTHead unguarded
  return self~gone("thead")
::method deleteTFoot unguarded
  return self~gone("tfoot")
::method deleteCaption unguarded
  return self~gone("caption")
::method gone private unguarded
  use strict arg tag
  is = self~partsOf(tag)
  if is~items > 0 then self~takeOut(is[1])
  return .nil
::method tableValue private unguarded          /* rows, cells, rowIndex ...; .nil for any other name */
  expose tagName
  use strict arg key
  isTable = tagName == "table"
  select
    when key == "rows" then if isTable | wordpos(tagName, "thead tbody tfoot") > 0 then return self~liveList("rows", "")
    when key == "tBodies" then if isTable then return self~liveList("bodies", "")
    when key == "tHead" then if isTable then return self~firstPart("thead")
    when key == "tFoot" then if isTable then return self~firstPart("tfoot")
    when key == "caption" then if isTable then return self~firstPart("caption")
    when key == "cells" then if tagName == "tr" then return self~liveList("cells", "")
    when key == "cellIndex" then if tagName == "td" | tagName == "th" then do
      row = self~parentNode
      if row~identityHash == .nil~identityHash then return -1
      if row~nodeType \= 1 then return -1
      return .DOMUtil~indexOf(row~cellList, self) - 1
    end
    when key == "rowIndex" | key == "sectionRowIndex" then if tagName == "tr" then do
      if key == "rowIndex" then whole = self~within("table")
      else whole = self~within("thead tbody tfoot table")
      if whole~identityHash == .nil~identityHash then return -1
      return .DOMUtil~indexOf(whole~rowList, self) - 1
    end
    otherwise nop
  end
  return .nil
/* FORMS */
::method controlList unguarded                 /* of a form: also those that name it from elsewhere */
  browser = self~browserHere
  out = .array~new
  if browser~identityHash == .nil~identityHash then all = self~descendants
  else all = browser~formControls(self)
  do e over all
    if wordpos(e~tagNameValue, "button fieldset input object output select textarea") = 0 then iterate
    if e~tagNameValue == "input" then if lower(e~getAttributeValue("type")) == "image" then iterate
    out~append(e)
  end
  return out
::method within1 unguarded
  use strict arg tags
  return self~within(tags)
::method namedControl private unguarded
  use strict arg name
  if name == "" then return .nil
  found = .array~new
  do e over self~controlList
    if e~getAttributeValue("id") == name | e~getAttributeValue("name") == name then found~append(e)
  end
  if found~items = 0 then return .nil
  if found~items = 1 then return found[1]~jsWrapper
  return .DOMUtil~jsList(.DOMUtil~wrapped(found), "RadioNodeList")
::method formHereOrNull unguarded
  form = self~formHere
  if form~identityHash == .nil~identityHash then return .JSNull~instance
  return form~jsWrapper
::method labelList unguarded
  out = .array~new
  id = self~getAttributeValue("id")
  do l over self~rootNode~descendants
    if l~tagNameValue \== "label" then iterate
    if l~hasAttributeValue("for") then do
      if id \== "" then if l~getAttributeValue("for") == id then out~append(l)
    end
    else do
      browser = self~browserHere
      if browser~identityHash \== .nil~identityHash then if browser~labelledBy(l)~identityHash == self~identityHash then out~append(l)
    end
  end
  return out
::method add unguarded                         /* select.add(option, before) */
  use strict arg option, before = .nil, ...
  if before~isA(.JSValue) then before = .JSConvert~toRexx(before)
  if before~isA(.DOMNode) then return before~parentNode~insertBefore(option, before)
  options = self~optionsList
  if before~identityHash \== .nil~identityHash then if before~datatype("W") then if before >= 0 & before < options~items then do
    before = options[before + 1]
    dummy = before~parentNode~insertBefore(option, before)
    return .nil
  end
  self~appendChildNode(option)
  return .nil
::method item unguarded
  use strict arg n, ...
  options = self~optionsList
  if \n~datatype("W") then n = 0
  if n < 0 | n >= options~items then return .JSNull~instance
  return options[n + 1]~jsWrapper
::method namedItem unguarded
  use strict arg name, ...
  do o over self~optionsList
    if o~getAttributeValue("id") == name | o~getAttributeValue("name") == name then return o~jsWrapper
  end
  return .JSNull~instance
/* select.remove(2) takes a choice out; remove() the element itself */
::method remove unguarded
  expose tagName
  if tagName == "select" & arg() > 0 then do
    options = self~optionsList
    n = arg(1)
    if n~datatype("W") then if n >= 0 & n < options~items then options[n + 1]~parentNode~takeOut(options[n + 1])
    return .nil
  end
  return self~remove:super
/* the marked part of a field */
::method isTextField private unguarded
  expose tagName
  if tagName == "textarea" then return 1
  return tagName == "input" & wordpos(self~typeValue, "text search url tel password") > 0
::method typeValue unguarded
  t = lower(self~getAttributeValue("type"))
  if wordpos(t, "hidden text search tel url email password date month week time datetime-local number range color checkbox radio file submit image reset button") = 0 then return "text"
  return t
::method marked private unguarded
  expose markFrom markTo markWay
  n = .JSText~units(self~controlValue)
  if \var("markFrom") then return .array~of(n, n, "none")
  return .array~of(min(markFrom, n), min(markTo, n), markWay)
::method setSelectionRange unguarded
  expose markFrom markTo markWay
  use strict arg from, to, way = "none", ...
  if \self~isTextField then .DOMUtil~fail("InvalidStateError", "This field has no selection")
  if \from~datatype("W") then from = 0
  if \to~datatype("W") then to = 0
  n = .JSText~units(self~controlValue)
  markTo = min(max(0, to), n)
  markFrom = min(max(0, from), markTo)
  markWay = .DOMUtil~text(way, "none", "none")
  return .nil
::method setRangeText unguarded
  use strict arg text, from = .nil, to = .nil, ...
  now = self~marked
  if \from~isA(.String) then from = now[1]
  if \to~isA(.String) then to = now[2]
  if \from~datatype("W") then from = 0
  if \to~datatype("W") then to = 0
  text = .DOMUtil~text(text, "undefined", "null")
  was = self~controlValue
  self~setControlText(.JSText~part(was, 0, from) || text || .JSText~part(was, to, .JSText~units(was)))
  return self~setSelectionRange(from, from + .JSText~units(text))
::method select unguarded
  if self~isTextField then self~setSelectionRange(0, .JSText~units(self~controlValue))
  return .nil
::method stepUp unguarded
  use strict arg n = 1, ...
  return self~stepped(n)
::method stepDown unguarded
  use strict arg n = 1, ...
  return self~stepped(-n)
::method stepped private unguarded
  use strict arg n
  if wordpos(self~typeValue, "number range") = 0 then .DOMUtil~fail("InvalidStateError", "This field has no steps")
  step = self~getAttributeValue("step")
  if \step~datatype("N") then step = 1
  if step <= 0 then step = 1
  now = self~controlValue
  if \now~datatype("N") then now = 0
  now = now + n * step
  low = self~getAttributeValue("min")
  high = self~getAttributeValue("max")
  base = low                                     /* only values that the steps reach */
  if \base~datatype("N") then base = self~getAttributeValue("value")
  if \base~datatype("N") then base = 0
  if low~datatype("N") then now = max(now, low)
  if high~datatype("N") then if now > high then do
    now = high - (high - base) // step
    if high < base then now = high
  end
  self~setControlText(now + 0)
  return .nil
::method init unguarded
  expose tagName attributes styleDecl computedStyle classListObj styleWrapper classListWrapper classText
  use strict arg tag, owner = .nil
  tagName = lower(tag)
  self~masked = 0
  self~markNumber = 0
  classText = ""
  self~init:super(1, upper(tagName), owner)
  attributes = .NamesInOrder~new
  styleDecl = .nil
  computedStyle = .DOMElement~noStyle
  classListObj = .nil
  styleWrapper = .nil
  classListWrapper = .nil
::method noStyle class unguarded         /* until it is styled; never written to */
  expose none
  if \var("none") then none = .directory~new
  return none
::method tagNameValue unguarded
  expose tagName
  return tagName
::method attributesMap unguarded
  expose attributes
  return attributes
::method styleDeclaration unguarded
  expose styleDecl
  if styleDecl~identityHash == .nil~identityHash then styleDecl = .CSSStyleDeclaration~new(self)
  return styleDecl
/* what a script or a style attribute has set, or .nil */
::method ownStyle unguarded          /* .nil: none was ever given */
  expose styleDecl
  return styleDecl
/* a script wrote to element.style */
::method styleWritten unguarded
  expose attributes
  use strict arg text
  old = .nil
  if attributes~hasIndex("style") then old = attributes["style"]
  self~tellWatchers("attributes", "style", old, .nil, .nil, .nil, .nil)
  attributes["style"] = text
::method computed unguarded
  expose computedStyle
  return computedStyle
::method setComputed unguarded
  expose computedStyle
  use strict arg computedStyle
  return self
::method getAttributeValue unguarded
  expose attributes
  use strict arg name
  if attributes~hasIndex(lower(name)) then return attributes[lower(name)]
  return ""
::method hasAttributeValue unguarded
  expose attributes
  use strict arg name
  return attributes~hasIndex(lower(name))
::method classText unguarded
  expose classText
  return classText
/* onclick="...": read when it is first needed, and again when its text has changed */
::method handlerFor unguarded
  expose attributes handlerTexts
  use strict arg type
  name = "on" || type
  text = .nil
  if attributes~hasIndex(name) then text = attributes[name]
  was = .nil
  if var("handlerTexts") then if handlerTexts~hasIndex(name) then was = handlerTexts[name]
  if text~identityHash \== .nil~identityHash then do
    if was~identityHash == .nil~identityHash then was = ""
    if text \== was then do
      self~takeHandlerText(name, text)
      browser = self~browserHere
      if browser~identityHash \== .nil~identityHash then browser~attachHandler(self, name, text)
    end
  end
  else if was~identityHash \== .nil~identityHash then do         /* the attribute is gone */
    handlerTexts~remove(name)
    self~jsWrapper~jsDelete(name)
  end
  return self~handlerFor:super(type)
::method takeHandlerText private unguarded
  expose handlerTexts
  use strict arg name, text
  if \var("handlerTexts") then handlerTexts = .stringTable~new
  handlerTexts[name] = text
::method noteHandler unguarded
  expose attributes
  use strict arg type
  /* a script's own function stands in for the page's text */
  if attributes~hasIndex("on" || type) then self~takeHandlerText("on" || type, attributes["on" || type])
  self~noteHandler:super(type)
::method setAttributeValue unguarded
  expose attributes styleDecl classText
  use strict arg name, value
  .DOMNode~changed
  quiet = abbrev(name, "data-rexxmas-")        /* the browser's own notes are nobody's business */
  if \quiet then if self~watched then do
    old = .nil
    if attributes~hasIndex(lower(name)) then old = attributes[lower(name)]
    self~tellWatchers("attributes", lower(name), old, .nil, .nil, .nil, .nil)
  end
  attributes[lower(name)] = value~string
  if lower(name) == "class" then classText = value~string~translate("   ", "090a0d"x)~space
  if lower(name) == "style" then self~styleDeclaration~readText(value~string)
  return self
::method getAttribute unguarded
  use strict arg name, ...
  if self~hasAttributeValue(name) then return self~getAttributeValue(name)
  return .JSNull~instance
::method setAttribute unguarded
  use strict arg name, value, ...
  name = .DOMUtil~text(name, "undefined", "null")
  if self~isXml then self~keepName(name)
  if name == "" | name~verify(" />=" || "090a0c0d00"x, "M") > 0 then .DOMUtil~fail("InvalidCharacterError", "'" || name || "' is not a name for an attribute")
  self~setAttributeValue(name, .DOMUtil~text(value, "undefined", "null"))
  return .nil
::method hasAttribute unguarded
  use strict arg name, ...
  return self~hasAttributeValue(name)
::method removeAttribute unguarded
  expose attributes classText
  use strict arg name, ...
  if \attributes~hasIndex(lower(name)) then return .nil
  .DOMNode~changed
  self~tellWatchers("attributes", lower(name), attributes[lower(name)], .nil, .nil, .nil, .nil)
  if lower(name) == "class" then classText = ""
  if lower(name) == "style" then self~styleDeclaration~readText("")
  attributes~remove(lower(name))
  return .nil
::method interfaceName unguarded
  expose tagName
  known = .DOMUtil~interfaces
  if known~hasIndex(tagName) then return known[tagName]
  if tagName~pos("-") > 0 then return "HTMLElement"
  return "HTMLUnknownElement"
::method cloneSelf unguarded
  expose tagName attributes
  copy = .DOMElement~new(tagName, self~ownerDocument)
  if self~isXml then do
    copy~setXml(self~properTag, self~spaceOf)
    do lowName over self~xmlNames~allIndexes
      copy~keepName(self~xmlNames[lowName])
    end
  end
  do a over attributes~allIndexes
    copy~setAttributeValue(a, attributes[a])
  end
  self~copyState(copy)
  if tagName == "template" then do c over self~contentNode~childNodesList
    copy~contentNode~appendChildNode(c~cloneNode(.true)~hostObject)
  end
  return copy
/* of an element with a shadow tree: the index of the rules in there, for :host and ::slotted */
::method shadowRules unguarded
  expose shadowRules
  if \var("shadowRules") then return .nil
  return shadowRules
::method setShadowRules unguarded
  expose shadowRules
  use strict arg shadowRules
::method shadow unguarded
  expose shadow
  if \var("shadow") then return .nil
  return shadow
::method "shadow=" unguarded
  expose shadow
  use strict arg shadow
::method shadowHost unguarded          /* of the fragment that is a shadow */
  expose shadowHost
  if \var("shadowHost") then return .nil
  return shadowHost
::method "shadowHost=" unguarded
  expose shadowHost
  use strict arg shadowHost
/* an element of the page's own: what its class defines is the class's, also where
   an element has a property of that name (label, value, title) */
::method isMade unguarded         /* a script made it, and it has not been in the page yet */
  expose made
  if \var("made") then return 0
  return made
::method setMade unguarded
  expose made
  use strict arg made
  .DOMNode~countMade(2 * made - 1)
  return self
::method isDefined unguarded      /* a script's class has taken this element */
  expose owned
  return var("owned")
::method classOwns unguarded
  expose owned
  use strict arg names
  owned = 1
  self~jsWrapper~setClassNames(names~string)
  return .nil
/* element.attachShadow({ mode: 'open' }) */
::method attachShadow unguarded
  expose shadow
  use strict arg how = .nil, ...
  if var("shadow") then .DOMUtil~fail("NotSupportedError", "This element has a shadow tree already")
  shadow = .DOMFragment~new(self~ownerDocument)
  shadow~shadowHost = self
  if how~isA(.JSObject) then if .DOMUtil~text(how~jsGet("mode"), "") == "closed" then shadow~closed = 1
  doc = self~ownerDocument
  if doc~identityHash \== .nil~identityHash then doc~hasShadows = 1
  .DOMNode~changed
  return shadow~jsWrapper
/* the elements below this node and in the shadow trees there, each element before what is in it */
::method everyElement unguarded
  out = .array~new
  self~gatherEvery(out, "")
  return out
::method everyNamed unguarded
  use strict arg tag
  out = .array~new
  self~gatherEvery(out, tag)
  return out
::method gatherEvery unguarded
  expose shadow
  use strict arg out, tag
  if var("shadow") then shadow~gatherEvery(out, tag)
  do c over self~childNodesList
    if c~nodeType \= 1 then iterate
    name = c~tagNameValue
    if tag == "" | name == tag then out~append(c)
    else if tag == "-" then if name~pos("-") > 0 then out~append(c)
    if name \== "template" then c~gatherEvery(out, tag)
  end
/* The children as they are drawn: those of the shadow, if there is one, and in
   a slot of a shadow the children of its host that belong there. */
::method shownChildren unguarded
  expose shadow tagName
  if var("shadow") then return shadow~childNodesList
  if tagName == "details", \self~hasAttributeValue("open") then do c over self~childNodesList
    /* closed: the summary only. With no summary all of it is shown, or it could not be opened */
    if c~nodeType = 1 then if c~tagNameValue == "summary" then return .array~of(c)
  end
  if tagName \== "slot" then return self~childNodesList
  top = self
  do while top~parentNode~identityHash \== .nil~identityHash
    top = top~parentNode
  end
  if \top~isA(.DOMFragment) then return self~childNodesList
  host = top~shadowHost
  if host~identityHash == .nil~identityHash then return self~childNodesList
  name = self~getAttributeValue("name")
  out = .array~new
  words = 0
  do c over host~childNodesList
    slot = ""
    if c~nodeType = 1 then slot = c~getAttributeValue("slot")
    else if c~nodeType \= 3 then iterate
    if slot \== name then iterate
    out~append(c)
    if c~nodeType = 1 then words = 1
    else if c~dataValue~strip("B", "20090a0d"x) \== "" then words = 1
  end
  if words then return out
  return self~childNodesList
::method contentNode unguarded        /* what a template holds is apart from the page */
  expose content
  if \var("content") then do
    content = .DOMFragment~new(self~ownerDocument)
    do c over self~childNodesList~copy
      content~appendChildNode(c)
    end
  end
  return content
::method hasContent unguarded
  expose content
  return var("content")
::method hasAttributes unguarded
  expose attributes
  if attributes~items > 0 then return .true
  return .false
::method getAttributeNames unguarded
  expose attributes
  return .DOMUtil~jsList(attributes~allIndexes)
::method setAttributeNode unguarded
  use strict arg attr, ...
  node = attr
  if node~isA(.JSHostObject) then node = node~hostObject
  if \node~isA(.DOMAttribute) then do; raised = .array~of("setAttributeNode wants an attribute"); raise syntax 93.900 additional (raised); end
  self~setAttributeValue(node~jsHostGet("name"), node~jsHostGet("value"))
  return .JSNull~instance
/* the same object for the same attribute each time, and the same list while the names are the same */
::method attributeNode unguarded
  expose attributeNodes
  use strict arg name
  if \var("attributeNodes") then attributeNodes = .stringTable~new
  if \attributeNodes~hasIndex(name) then attributeNodes[name] = .JSHostObject~new(.DOMAttribute~new(self, name))
  return attributeNodes[name]
::method keptList unguarded
  expose attributeList
  if var("attributeList") then return attributeList
  return .nil
::method keepList unguarded
  expose attributeList
  use strict arg attributeList
::method removeAttributeNode unguarded
  use strict arg attr, ...
  node = attr
  if node~isA(.JSHostObject) then node = node~hostObject
  if \node~isA(.DOMAttribute) then .DOMUtil~fail("NotFoundError", "The element has no such attribute")
  if \self~hasAttributeValue(node~jsHostGet("name")) then .DOMUtil~fail("NotFoundError", "The element has no such attribute")
  self~removeAttribute(node~jsHostGet("name"))
  return attr
::method getAttributeNode unguarded
  use strict arg name, ...
  if \self~hasAttributeValue(name) then return .JSNull~instance
  return self~attributeNode(lower(name))
::method getAttributeNS unguarded
  use strict arg space, name, ...
  if self~hasAttributeValue(name) then return self~getAttribute(name)
  if .DOMUtil~text(space, "", "") \== "" then do a over self~attributesMap~allIndexes
    if a~pos(":") > 0 then if a~substr(a~pos(":") + 1) == .DOMUtil~text(name, "undefined", "null")~lower then return self~getAttribute(a)
  end
  return self~getAttribute(name)
::method setAttributeNS unguarded
  use strict arg space, name, value, ...
  return self~setAttribute(name, value)
::method removeAttributeNS unguarded
  use strict arg space, name, ...
  return self~removeAttribute(name)
::method hasAttributeNS unguarded
  use strict arg space, name, ...
  return self~hasAttribute(name)
::method toggleAttribute unguarded
  use strict arg name, force = .nil, ...
  name = .DOMUtil~text(name, "undefined", "null")
  if self~isXml then self~keepName(name)
  if name == "" | name~verify(" />=" || "090a0c0d00"x, "M") > 0 then .DOMUtil~fail("InvalidCharacterError", "'" || name || "' is not a name for an attribute")
  want = \self~hasAttributeValue(name)
  if force~identityHash \== .nil~identityHash then want = force == .true | force = 1
  if want then self~setAttributeValue(name, "")
  else self~removeAttribute(name)
  if want then return .true
  return .false
::method placeAdjacent private unguarded
  use strict arg where, nodes
  where = lower(where)
  parent = self
  ref = .nil
  if where == "afterbegin" then ref = self~firstChildNode
  if where == "beforebegin" | where == "afterend" then do
    parent = self~parentNode
    ref = self
    if where == "afterend" then ref = self~nextSiblingNode
  end
  if parent~identityHash == .nil~identityHash then return .nil
  do n over nodes~copy
    parent~insertBefore(n, ref)
  end
  return .nil
::method insertAdjacentHTML unguarded
  use strict arg where, html, ...
  if wordpos(lower(.DOMUtil~text(where, "undefined")), "beforebegin afterbegin beforeend afterend") = 0 then .DOMUtil~fail("SyntaxError", "There is no place of that name")
  into = self
  if wordpos(lower(.DOMUtil~text(where, "undefined")), "beforebegin afterend") > 0 then into = self~parentNode
  context = ""
  if into~identityHash \== .nil~identityHash then if into~nodeType = 1 then context = into~tagNameValue
  return self~placeAdjacent(where, .HTMLParser~parseFragment(.DOMUtil~text(html, "undefined", "null"), self~ownerDocument, context))
::method insertAdjacentElement unguarded
  use strict arg where, element, ...
  self~placeAdjacent(where, .array~of(element))
  return element~jsWrapper
::method insertAdjacentText unguarded
  use strict arg where, text, ...
  return self~placeAdjacent(where, .array~of(.DOMText~new(.DOMUtil~text(text, "undefined", "null"), self~ownerDocument)))
::method webkitMatchesSelector unguarded
  use strict arg selector, ...
  return self~matches(selector)
::method getElementsByTagNameNS unguarded
  use strict arg space, tag, ...
  tag = .DOMUtil~text(tag, "undefined", "null")
  doc = self~documentHere
  if doc~identityHash == .nil~identityHash then return self~getElementsByTagName(tag)
  if \doc~isXmlDocument | tag == "*" then return self~getElementsByTagName(tag)
  space = .DOMUtil~text(space, "", "")
  out = .array~new
  do el over self~descendants
    if space \== "*" then if el~spaceOf \== space then iterate
    name = el~properTag
    if name~substr(name~pos(":") + 1) == tag then out~append(el)
  end
  return .DOMUtil~wrapAll(out)
/* a form's own three; the document notes what was asked for and the browser does it */
::method click unguarded              /* by a script; what follows is the same as for a person */
  use strict arg ...
  browser = self~browserHere
  if browser~identityHash == .nil~identityHash then dummy = self~dispatchEventObject(.DOMEvent~new("click", 1, 1))
  else browser~scriptClick(self)
  return .nil
::method submit unguarded
  use strict arg ...
  return self~wantSubmit(.nil, "script")
::method requestSubmit unguarded
  use strict arg submitter = .nil, ...
  if submitter~isA(.JSUndefined) | submitter~isA(.JSNull) then submitter = .nil
  else if submitter~isA(.JSHostObject) then submitter = submitter~target
  return self~wantSubmit(submitter, "request")
::method reset unguarded
  use strict arg ...
  browser = self~browserHere                   /* at once: nothing is sent by it */
  if browser~identityHash \== .nil~identityHash then dummy = browser~resetForm(self)
  return .nil
::method wantSubmit private unguarded
  use strict arg submitter, how
  doc = self~documentHere
  if doc~identityHash == .nil~identityHash then return .nil
  a = .directory~new
  a["form"] = self
  a["submitter"] = submitter
  a["how"] = how
  doc~wantSubmit(a)
  return .nil
/* there is no focus, no selection and no scrolling: asking does no harm */
/* the focus, as the page sees it: who has it, and the events for it */
::method focus unguarded
  use strict arg ...
  doc = self~ownerDocument
  if doc~identityHash == .nil~identityHash then return .nil
  if \self~canFocus | \self~isInPage then return .nil
  now = doc~focused
  if now~identityHash == self~identityHash then return .nil
  if now~identityHash \== .nil~identityHash then now~blur
  doc~setFocused(self)
  self~dispatchEventObject(.DOMEvent~new("focus", 0, 0))
  self~dispatchEventObject(.DOMEvent~new("focusin", 1, 0))
  return .nil
::method blur unguarded
  use strict arg ...
  doc = self~ownerDocument
  if doc~identityHash == .nil~identityHash then return .nil
  now = doc~focused
  if now~identityHash \== self~identityHash then return .nil
  doc~setFocused(.nil)
  self~dispatchEventObject(.DOMEvent~new("blur", 0, 0))
  self~dispatchEventObject(.DOMEvent~new("focusout", 1, 0))
  return .nil
::method canFocus unguarded
  if self~hasAttributeValue("disabled") then return 0
  if self~hasAttributeValue("tabindex") | self~hasAttributeValue("contenteditable") then return 1
  t = self~tagNameValue
  if t == "a" | t == "area" then return self~hasAttributeValue("href")
  if t == "input" then return lower(self~getAttributeValue("type")) \== "hidden"
  return wordpos(t, "button select textarea summary iframe") > 0
::method scrollIntoView unguarded
  return .nil
::method scrollTo unguarded
  return .nil
::method scrollBy unguarded
  return .nil
::method setCustomValidity unguarded        /* a script's own reason for not sending; "" takes it back */
  expose customFault
  use strict arg text = "", ...
  customFault = .DOMUtil~text(text, "undefined")
  return .nil
::method customFault unguarded
  expose customFault
  if \var("customFault") then return ""
  return customFault
/* what the browser would say before it sent this control, or this form */
::method checkValidity unguarded
  expose tagName
  browser = self~browserHere
  if browser~identityHash == .nil~identityHash then return .true
  if tagName == "form" then list = browser~formControls(self)
  else list = .array~of(self)
  fine = .true
  do el over list
    if browser~faultOf(el)~identityHash == .nil~identityHash then iterate
    fine = .false
    el~dispatchEventObject(.DOMEvent~new("invalid", 0, 1))
  end
  return fine
::method reportValidity unguarded
  return self~checkValidity
::method browserHere unguarded
  owner = self~documentHere
  if owner~identityHash == .nil~identityHash then return .nil
  if owner~window~identityHash == .nil~identityHash then return .nil
  return owner~window~browserHere
/* width and height: an estimate from the text, 0 for what is not shown */
::method size unguarded
  owner = self~documentHere
  if owner~identityHash == .nil~identityHash then return .array~of(0, 0)
  if owner~window~identityHash == .nil~identityHash then return .array~of(0, 0)
  return owner~window~sizeOf(self)
::method getBoundingClientRect unguarded
  return .JSHostObject~new(.DOMRectangle~new(self~size))
::method getClientRects unguarded
  if self~size[1] = 0 then return .DOMUtil~jsList(.array~new)
  return .DOMUtil~jsList(.array~of(self~getBoundingClientRect))
::method optionsList unguarded
  out = .array~new
  do o over self~descendants
    if o~tagNameValue == "option" then out~append(o)
  end
  return out
::method cannotChoose unguarded                /* an option, by itself or by its group */
  if self~hasAttributeValue("disabled") then return 1
  up = self~parentNode
  if up~identityHash == .nil~identityHash then return 0
  if up~nodeType \= 1 then return 0
  return up~tagNameValue == "optgroup" & up~hasAttributeValue("disabled")
::method notAskedToWait unguarded
  expose asyncNow
  return var("asyncNow")
::method setAsync unguarded
  expose asyncNow
  use strict arg on
  if on then asyncNow = 1
  else drop asyncNow
::method half unguarded                        /* indeterminate: neither on nor off, to look at */
  expose nowHalf
  return var("nowHalf")
::method setHalf unguarded
  expose nowHalf
  use strict arg on
  if on then nowHalf = 1
  else drop nowHalf
  .DOMNode~changed
::method chosenOption unguarded
  options = self~optionsList
  many = self~hasAttributeValue("multiple")
  found = .nil
  said = 0
  do o over options
    if o~isOn then do
      if many then return o
      found = o                                /* of several the last one counts */
    end
    if o~wasSet then said = 1
  end
  if found~identityHash \== .nil~identityHash | many | said then return found      /* a script may choose none */
  lines = self~getAttributeValue("size")
  if datatype(lines, "W") then if lines > 1 then return .nil
  do o over options
    if \o~cannotChoose then return o
  end
  return .nil
/* What a control holds now, apart from its attributes: those say only how it
   began, and that is what reset goes back to. Until somebody types, ticks or a
   script sets it, the two are the same. */
::method controlValue unguarded
  expose tagName
  raw = self~rawValue
  if tagName == "textarea" then return raw~changeStr("0d0a"x, "0a"x)~translate("0a"x, "0d"x)
  if tagName \== "input" then return raw
  return .DOMFieldValue~cleaned(self, self~typeValue, raw)
/* what was typed or set, also when a field of this type cannot hold it: then its value is "" */
::method shownValue unguarded
  value = self~controlValue
  if value == "" then return self~rawValue
  return value
::method rawValue unguarded
  expose tagName nowValue
  if var("nowValue") then return nowValue
  if tagName == "textarea" then return self~textContentValue
  return self~getAttributeValue("value")
::method setControlText unguarded
  expose tagName nowValue byPerson
  use strict arg text, person = 0
  if tagName == "textarea" | (tagName == "input" & wordpos(lower(self~getAttributeValue("type")), "hidden submit image reset button checkbox radio") = 0) then do
    nowValue = text
    byPerson = person
    .DOMNode~changed
  end
  else self~setAttributeValue("value", text)
::method wasPerson unguarded                   /* typed by a person, not set by a script */
  expose byPerson
  if \var("byPerson") then return 0
  return byPerson
/* ticked, or for an option: chosen */
::method isOn unguarded
  expose tagName nowOn
  if var("nowOn") then return nowOn
  return self~hasAttributeValue(word("checked selected", 1 + (tagName == "option")))
::method wasSet unguarded
  expose nowOn
  return var("nowOn")
::method setOn unguarded
  expose nowOn
  use strict arg nowOn
  .DOMNode~changed
/* an output: what it said before a script set its value */
::method beganWith unguarded
  expose began
  if var("began") then return began
  return .nil
::method keepBegin unguarded
  expose began
  if \var("began") then began = self~textContentValue
::method forgetState unguarded
  expose nowValue nowOn byPerson
  drop nowValue nowOn byPerson
  .DOMNode~changed
::method copyState unguarded
  expose nowValue nowOn byPerson
  use strict arg to
  if var("nowValue") then to~setControlText(nowValue, self~wasPerson)
  if var("nowOn") then to~setOn(nowOn)
/* the radio buttons that go out when this one goes on, itself not among them */
::method radioBrothers unguarded
  out = .array~new
  name = self~getAttributeValue("name")
  if name == "" then return out
  form = self~formHere
  do el over self~rootNode~descendants
    if el~tagNameValue \== "input" | el~identityHash == self~identityHash then iterate
    if lower(el~getAttributeValue("type")) \== "radio" | el~getAttributeValue("name") \== name then iterate
    if el~formHere~identityHash == form~identityHash then out~append(el)
  end
  return out
/* the form="id" it names, else the form it stands in */
::method formHere unguarded
  id = self~getAttributeValue("form")
  if id \== "" then do el over self~rootNode~descendants
    if el~tagNameValue == "form" then if el~getAttributeValue("id") == id then return el
  end
  node = self~parentNode
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if node~tagNameValue == "form" then return node
    node = node~parentNode
  end
  return .nil
::method tick unguarded
  expose tagName
  use strict arg on
  self~setOn(on)
  if \on then return
  if tagName == "input" then if lower(self~getAttributeValue("type")) == "radio" then do el over self~radioBrothers
    el~setOn(0)
  end
  if tagName == "option" then do
    list = self~parentNode
    do while list~identityHash \== .nil~identityHash
      if list~nodeType = 1 then if list~tagNameValue == "select" then leave
      list = list~parentNode
    end
    if list~identityHash \== .nil~identityHash then if \list~hasAttributeValue("multiple") then do o over list~optionsList
      if o~identityHash \== self~identityHash then o~setOn(0)
    end
  end
::method valueNow unguarded
  expose tagName
  select
    when tagName == "textarea" then return self~controlValue
    when tagName == "option" then do
      if self~hasAttributeValue("value") then return self~getAttributeValue("value")
      return self~textContentValue~space
    end
    when tagName == "select" then do
      o = self~chosenOption
      if o~identityHash == .nil~identityHash then return ""
      return o~valueNow
    end
    when wordpos(lower(self~getAttributeValue("type")), "checkbox radio") > 0 & \self~hasAttributeValue("value") then return "on"
    otherwise return self~controlValue
  end
::method setValueNow unguarded
  expose tagName
  use strict arg text
  if tagName == "select" then do
    given = 0
    do o over self~optionsList
      on = \given & o~valueNow == text
      o~setOn(on)
      if on then given = 1
    end
  end
  else self~setControlText(text)
/* what belongs to one kind of element (a field, a link): an element of the page's own
   (x-menu) has none of it, and such a name is an ordinary property there */
::constant OFKIND "value defaultValue defaultChecked defaultSelected href src action protocol host hostname port pathname search hash origin text htmlFor selectedIndex content type options checked disabled readonly readOnly multiple selected required async defer autofocus noValidate open controls loop muted name alt rel target placeholder method media charset width height rows cols maxLength min max step pattern accept enctype colSpan rowSpan cellPadding cellSpacing crossOrigin integrity label"
::constant YESNO "checked disabled readonly readOnly multiple selected required hidden async defer autofocus noValidate open controls loop muted"
::constant MIRRORED "name alt download rel target placeholder method media charset width height rows cols maxLength min max step pattern accept enctype colSpan rowSpan cellPadding cellSpacing crossOrigin integrity nonce role label"
::constant CAMELTAGS "animateMotion animateTransform clipPath feBlend feColorMatrix feComponentTransfer feComposite feConvolveMatrix feDiffuseLighting feDisplacementMap feDistantLight feDropShadow feFlood feFuncA feFuncB feFuncG feFuncR feGaussianBlur feImage feMerge feMergeNode feMorphology feOffset fePointLight feSpecularLighting feSpotLight feTile feTurbulence foreignObject linearGradient radialGradient textPath"
::constant CAMELNAMES "attributeName attributeType baseFrequency calcMode clipPathUnits diffuseConstant edgeMode filterUnits gradientTransform gradientUnits kernelMatrix kernelUnitLength keyPoints keySplines keyTimes lengthAdjust limitingConeAngle markerHeight markerUnits markerWidth maskContentUnits maskUnits numOctaves pathLength patternContentUnits patternTransform patternUnits pointsAtX pointsAtY pointsAtZ preserveAlpha preserveAspectRatio primitiveUnits refX refY repeatCount repeatDur requiredExtensions requiredFeatures specularConstant specularExponent spreadMethod startOffset stdDeviation stitchTiles surfaceScale systemLanguage tableValues targetX targetY textLength viewBox xChannelSelector yChannelSelector zoomAndPan"
::constant MATHTAGS "math mi mn mo ms mtext mspace mrow mfrac msqrt mroot mstyle merror mpadded mphantom msub msup msubsup munder mover munderover mmultiscripts mprescripts mtable mtr mtd maction menclose mfenced mglyph maligngroup malignmark mlabeledtr mlongdiv mscarries mscarry msgroup msline msrow mstack semantics annotation annotation-xml none"
/* in a drawing the names have capitals, and a tag's name is not put in capitals */
/* an element of an XML document: its names keep their case */
::method setXml unguarded
  expose xmlName xmlNames space
  use strict arg xmlName, space = ""
  xmlNames = .stringTable~new
  return self
::method isXml unguarded
  expose xmlName
  return var("xmlName")
::method keepName unguarded                    /* an attribute's */
  expose xmlNames
  use strict arg name
  if name \== name~lower then xmlNames[name~lower] = name
::method xmlNames unguarded
  expose xmlNames
  return xmlNames
::method isDrawing unguarded
  expose tagName xmlName
  if var("xmlName") then return 1
  at = self~spaceOf
  if at == "http://www.w3.org/2000/svg" then return 1
  return at == "http://www.w3.org/1998/Math/MathML"
::method properTag unguarded
  expose tagName xmlName
  if var("xmlName") then return xmlName
  at = wordpos(tagName, lower(self~CAMELTAGS))
  if at > 0 then return word(self~CAMELTAGS, at)
  return tagName
::method properName unguarded
  expose xmlNames
  use strict arg name
  if self~isXml then do
    if xmlNames~hasIndex(name) then return xmlNames[name]
    return name
  end
  at = wordpos(name, lower(self~CAMELNAMES))
  if at > 0 then return word(self~CAMELNAMES, at)
  return name
::method spaceIs unguarded            /* made by createElementNS for a drawing or a formula */
  expose space
  use strict arg space
  return self
::method spaceOf unguarded
  expose space tagName
  if var("space") then return space
  if .DOMUtil~interfaces~hasIndex(tagName) then if .DOMUtil~interfaces[tagName] == "SVGElement" then return "http://www.w3.org/2000/svg"
  if wordpos(tagName, self~MATHTAGS) > 0 then return "http://www.w3.org/1998/Math/MathML"
  return "http://www.w3.org/1999/xhtml"
::method addressOf unguarded          /* an address of the page as a whole one */
  use strict arg name
  if \self~hasAttributeValue(name) then do
    if wordpos(self~tagNameValue, "a area link img script iframe source base form") > 0 then return ""
    return .nil
  end
  value = self~getAttributeValue(name)
  owner = self~documentHere
  if owner~identityHash == .nil~identityHash then return value
  if owner~window~identityHash == .nil~identityHash then return value
  return owner~window~wholeAddress(value)
::method elementNear unguarded
  use strict arg key
  kids = .array~new
  list = self~childNodesList
  if wordpos(key, "nextElementSibling previousElementSibling") > 0 then do
    if self~parentNode~identityHash == .nil~identityHash then return .JSNull~instance
    list = self~parentNode~childNodesList
  end
  do c over list
    if c~nodeType = 1 then kids~append(c)
  end
  select
    when key = "childElementCount" then return kids~items
    when key = "firstElementChild" then i = 1
    when key = "lastElementChild" then i = kids~items
    when key = "nextElementSibling" then i = .DOMUtil~indexOf(kids, self) + 1
    otherwise i = .DOMUtil~indexOf(kids, self) - 1
  end
  if i < 1 | i > kids~items then return .JSNull~instance
  return kids[i]~jsWrapper
::method classListObject unguarded
  expose classListObj
  if classListObj~identityHash == .nil~identityHash then classListObj = .DOMClassList~new(self)
  return classListObj

::method descendants unguarded
  /* the elements below this node, in the page's order; into one list */
  out = .array~new
  self~gather(out)
  return out
::method gather unguarded
  use strict arg out
  do c over self~childNodesList
    if c~nodeType = 1 then do
      out~append(c)
      c~gather(out)
    end
  end
::method findId unguarded
  /* the first element below this node with that id */
  use strict arg id
  do c over self~childNodesList
    if c~nodeType = 1 then do
      if c~getAttributeValue("id") == id then return c
      found = c~findId(id)
      if found~identityHash \== .nil~identityHash then return found
    end
  end
  return .nil
::method querySelectorAllNodes unguarded
  use strict arg selector
  out = .array~new
  choices = .CSSSelector~parsed(selector)
  do el over self~descendants
    do parts over choices
      if .CSSSelector~matchPart(el, parts, parts~items) then do
        out~append(el)
        leave
      end
    end
  end
  return out
::method querySelector unguarded
  use strict arg selector, ...
  selector = self~readable(selector)
  before = .CSSSelector~withScope(self~scopeHere)
  signal on any name failed
  found = .JSNull~instance
  do el over self~descendants                  /* the first one is enough */
    if .CSSSelector~matches(el, selector) then do
      found = el~jsWrapper
      leave
    end
  end
  dummy = .CSSSelector~withScope(before)
  return found
  failed:
  dummy = .CSSSelector~withScope(before)
  raise propagate
::method scopeHere private unguarded
  if self~nodeType = 1 then return self
  return .nil
/* a selector of a script; one that is wrong is an error that the script can catch */
::method readable private unguarded
  use strict arg selector
  selector = .DOMUtil~text(selector, "undefined", "null")
  wrong = .CSSSelector~wrongIn(selector)
  if wrong \== "" then .DOMUtil~fail("SyntaxError", "'" || selector || "' is not a valid selector:" wrong)
  return selector
::method querySelectorAll unguarded
  use strict arg selector, ...
  selector = self~readable(selector)
  out = .array~new
  before = .CSSSelector~withScope(self~scopeHere)
  signal on any name failed
  do el over self~querySelectorAllNodes(selector)
    out~append(el~jsWrapper)
  end
  dummy = .CSSSelector~withScope(before)
  return .DOMUtil~jsList(out, "NodeList")
  failed:
  dummy = .CSSSelector~withScope(before)
  raise propagate
::method matches unguarded
  use strict arg selector, ...
  if self~fitsSelector(self~readable(selector), self) then return .true
  return .false
::method fitsSelector private unguarded
  use strict arg selector, scope
  before = .CSSSelector~withScope(scope)
  signal on any name failed
  fits = .CSSSelector~matches(self, selector)
  dummy = .CSSSelector~withScope(before)
  return fits
  failed:
  dummy = .CSSSelector~withScope(before)
  raise propagate
::method closest unguarded
  use strict arg selector, ...
  selector = self~readable(selector)
  node = self
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if node~fitsSelector(selector, self) then return node~jsWrapper
    node = node~parentNode
  end
  return .JSNull~instance
::method getElementsByTagName unguarded
  use strict arg tag, ...
  return self~liveList("tag", lower(.DOMUtil~text(tag, "undefined", "null")))
::method getElementsByClassName unguarded
  use strict arg name, ...
  return self~liveList("class", .DOMUtil~text(name, "undefined", "null")~translate("    ", "090a0d0c"x)~space)

::method innerHTMLValue unguarded
  if self~hasContent then return self~contentNode~innerHTMLValue
  out = ""
  do c over self~childNodesList
    out = out || .HTMLSerializer~serialize(c)
  end
  return out
::method setInnerHTMLValue unguarded
  use strict arg html, context = ""
  if self~hasContent then return self~contentNode~setInnerHTMLValue(html, "template")
  if self~nodeType = 1 then context = self~tagNameValue
  return self~newChildren(.HTMLParser~parseFragment(html, self~ownerDocument, context))
::method outerHTMLValue unguarded
  return .HTMLSerializer~serialize(self)

::method jsHostGet unguarded
  expose tagName styleDecl classListObj styleWrapper classListWrapper
  use strict arg key
  if tagName~pos("-") > 0 then if wordpos(key, .DOMElement~OFKIND) > 0 then return .nil
  select
    when key = "tagName" | key = "nodeName" then if self~isDrawing then return self~properTag; else return upper(tagName)
    when self~isXml & wordpos(key, "localName prefix namespaceURI") > 0 then do
      if key == "namespaceURI" then do
        if self~spaceOf == "" then return .JSNull~instance
        return self~spaceOf
      end
      tag = self~properTag
      if key == "localName" then return tag~substr(tag~pos(":") + 1)
      if tag~pos(":") = 0 then return .JSNull~instance
      return tag~left(tag~pos(":") - 1)
    end
    when key = "localName" then if self~isDrawing then return self~properTag; else return tagName
    when key = "id" then return self~getAttributeValue("id")
    when key = "className" then return self~getAttributeValue("class")
    when key = "slot" then return self~getAttributeValue("slot")
    when wordpos(key, "validity validationMessage willValidate") > 0 then do
      if wordpos(tagName, "input select textarea button") = 0 then return .nil
      browser = self~browserHere
      if key = "validity" then return .JSHostObject~new(.DOMValidity~new(self, browser))
      known = browser~identityHash \== .nil~identityHash
      if key = "willValidate" then do
        if known then if browser~isChecked(self) then return .true
        return .false
      end
      if \known then return ""
      fault = browser~faultOf(self)
      if fault~identityHash == .nil~identityHash then return ""
      if fault["flag"] == "customError" then return self~customFault
      return "This" fault["words"]
    end
    when key = "classList" then do
      if classListWrapper~identityHash == .nil~identityHash then ,
        classListWrapper = .JSHostObject~new(self~classListObject, .DOMUtil~protoOf("DOMTokenList"))
      return classListWrapper
    end
    when key = "relList" then return .JSHostObject~new(.DOMClassList~new(self, "rel"), .DOMUtil~protoOf("DOMTokenList"))
    when key = "style" then do
      if styleWrapper~identityHash == .nil~identityHash then ,
        styleWrapper = .JSHostObject~new(self~styleDeclaration)
      return styleWrapper
    end
    when key = "innerHTML" then return self~innerHTMLValue
    when key = "outerHTML" then return self~outerHTMLValue
    when (tagName == "progress" | tagName == "meter") & wordpos(key, "value min max low high optimum") > 0 then return .DOMFieldValue~measure(self, key)
    when tagName == "output" & (key == "value" | key == "defaultValue") then do
      if key == "defaultValue" then if self~beganWith~identityHash \== .nil~identityHash then return self~beganWith
      return self~textContentValue
    end
    when tagName == "form" & wordpos(key, "method enctype encoding action") > 0 then do
      if key == "action" then do
        if self~getAttributeValue("action") \== "" then return self~addressOf("action")
        return self~documentHere~jsHostGet("URL")
      end
      if key == "encoding" then key = "enctype"
      known = lower(self~getAttributeValue(key))
      if key == "method" then if wordpos(known, "get post dialog") > 0 then return known; else return "get"
      if wordpos(known, "multipart/form-data text/plain") > 0 then return known
      return "application/x-www-form-urlencoded"
    end
    when key = "indeterminate" & tagName == "input" then if self~half then return .true; else return .false
    when key = "files" & tagName == "input" then do
      if self~typeValue == "file" then return .DOMUtil~jsList(.array~new, "FileList")
      return .JSNull~instance
    end
    when key = "draggable" then do
      known = lower(self~getAttributeValue("draggable"))
      if known == "true" then return .true
      if known == "false" then return .false
      if tagName == "img" then return .true
      if tagName == "a" then if self~hasAttributeValue("href") then return .true
      return .false
    end
    when key = "httpEquiv" & tagName == "meta" then return self~getAttributeValue("http-equiv")
    when key = "textLength" & tagName == "textarea" then return .JSNumber~new(.JSText~units(self~controlValue))
    when key = "value" then do
      if wordpos(tagName, "input textarea select option button li param progress meter data output") = 0 then return .nil
      return self~valueNow
    end
    when key = "defaultValue" then do
      if tagName == "textarea" then return self~textContentValue
      return self~getAttributeValue("value")
    end
    when key = "defaultChecked" | key = "defaultSelected" then do
      if self~hasAttributeValue(key~substr(8)~lower) then return .true
      return .false
    end
    when key = "checked" & tagName == "input" then do
      if self~isOn then return .true
      return .false
    end
    when key = "title" | key = "lang" then return self~getAttributeValue(key)
    when key = "dir" then do
      known = lower(self~getAttributeValue("dir"))
      if wordpos(known, "ltr rtl auto") > 0 then return known
      return ""
    end
    when wordpos(key, "href src action") > 0 then return self~addressOf(key)
    when wordpos(key, "protocol host hostname port pathname search hash origin") > 0 then do
      if tagName \== "a" & tagName \== "area" then return .nil
      return self~documentHere~window~partOf(self~addressOf("href"), key)
    end
    when key == "username" | key == "password" then do
      if tagName \== "a" & tagName \== "area" then return .nil
      parse value self~getAttributeValue("href") with "//" who "/"
      if who~pos("@") = 0 then return ""
      parse value who~left(who~lastPos("@") - 1) with user ":" secret
      if key == "username" then return user
      return secret
    end
    when key == "async" & tagName == "script" then do       /* one that a script made is async until it says no */
      if self~hasAttributeValue("async") | self~notAskedToWait then return .true
      return .false
    end
    when key == "complete" & tagName == "img" then do       /* pictures are not fetched */
      if self~getAttributeValue("src") == "" & \self~hasAttributeValue("srcset") then return .true
      return .false
    end
    when wordpos(key, .DOMElement~YESNO) > 0 then do
      if key = "selected" then if tagName == "option" then do
        node = self~parentNode
        do while node~identityHash \== .nil~identityHash
          if node~nodeType = 1 then if node~tagNameValue == "select" then do
            if node~hasAttributeValue("multiple") then on = self~isOn
            else on = node~chosenOption~identityHash == self~identityHash
            if on then return .true
            return .false
          end
          node = node~parentNode
        end
        if self~isOn then return .true
        return .false
      end
      return self~hasAttributeValue(key) = 1
    end
    when key = "type" then do
      t = lower(self~getAttributeValue("type"))
      if tagName == "input" then return self~typeValue
      if tagName == "button" then if wordpos(t, "button reset") > 0 then return t; else return "submit"
      if wordpos(tagName, "textarea fieldset output") > 0 then return tagName
      if tagName == "select" then if self~hasAttributeValue("multiple") then return "select-multiple"; else return "select-one"
      if t \== "" | wordpos(tagName, "script style link a ol") > 0 then return self~getAttributeValue("type")
      return .nil
    end
    when key = "label" & wordpos(tagName, "option optgroup") > 0 then do
      if tagName == "optgroup" | self~hasAttributeValue("label") then return self~getAttributeValue("label")
      return self~textContentValue~translate("    ", "090a0d0c"x)~space
    end
    when key = "htmlFor" then return self~getAttributeValue("for")
    when wordpos(key, "maxLength minLength size colSpan rowSpan") > 0 then do
      known = self~getAttributeValue(key)
      good = known~datatype("W")
      if good then good = known >= 0
      select
        when wordpos(key, "maxLength minLength") > 0 & wordpos(tagName, "input textarea") > 0 then if good then return known; else return -1
        when key = "size" & tagName == "input" then if good & known \= 0 then return known; else return 20
        when key = "size" & tagName == "select" then if good then return known; else return 0
        when wordpos(key, "colSpan rowSpan") > 0 & wordpos(tagName, "td th") > 0 then if good then return known; else return 1
        when self~hasAttributeValue(key) then return .JSString~new(known)
        otherwise return .nil
      end
    end
    when (key == "width" | key == "height") & wordpos(tagName, "canvas video iframe") > 0 then do
      given = self~getAttributeValue(key)
      if tagName == "iframe" then return given
      if given~datatype("W") then return .JSNumber~new(given + 0)
      if tagName == "video" then return .JSNumber~new(0)
      if key == "width" then return .JSNumber~new(300)
      return .JSNumber~new(150)
    end
    when (key == "width" | key == "height") & tagName == "img" then do
      if self~getAttributeValue(key)~datatype("W") then return .JSNumber~new(self~getAttributeValue(key) + 0)
      return .JSNumber~new(0)
    end
    when wordpos(key, .DOMElement~MIRRORED) > 0 & (key \== "rows" | tagName == "textarea") then do
      if self~hasAttributeValue(key) then return self~getAttributeValue(key)
      if wordpos(tagName, "a area link img input button select textarea form script iframe meta") > 0 then return ""
      return .nil
    end
    when key = "text" then do
      if tagName == "option" then return self~textContentValue~translate("    ", "090a0d0c"x)~space
      if wordpos(tagName, "script a title") > 0 then return self~textContentValue
      return .nil
    end
    when key = "innerText" | key = "outerText" then return self~textContentValue
    when key = "namespaceURI" then return self~spaceOf
    when key = "prefix" then return .JSNull~instance
    when key = "baseURI" then return self~documentHere~baseAddress
    when key = "attributes" then do
      names = self~attributesMap~allIndexes~toString("L", "00"x)
      if self~keptList~identityHash \== .nil~identityHash then if self~keptList[1] == names then return self~keptList[2]
      out = .array~new
      do a over self~attributesMap~allIndexes
        out~append(self~attributeNode(a))
      end
      list = .DOMUtil~jsList(out, "NamedNodeMap")
      self~keepList(.array~of(names, list))
      list~defineHidden("__rexxmasOf", self~jsWrapper)
      do a over self~attributesMap~allIndexes                 /* also by name */
        if \list~jsHas(a) then list~defineHidden(a, self~attributeNode(a))
      end
      return list
    end
    when key = "dataset" then return .JSHostObject~new(.DOMDataset~new(self))
    when key = "content" then do
      if tagName == "template" then return self~contentNode~jsWrapper
      if tagName == "meta" then return self~getAttributeValue("content")
      return .nil
    end
    when key = "options" & tagName == "select" then return self~liveList("options", "")
    when key = "options" & tagName == "datalist" then return .DOMUtil~jsList(.DOMUtil~wrapped(self~optionsList), "HTMLCollection")
    when key = "selectedOptions" & tagName == "select" then do
      out = .array~new
      if self~hasAttributeValue("multiple") then do o over self~optionsList
        if o~isOn then out~append(o)
      end
      else if self~chosenOption~identityHash \== .nil~identityHash then out~append(self~chosenOption)
      return .DOMUtil~wrapAll(out)
    end
    when key = "index" & tagName == "option" then do
      list = self~within("select")
      if list~identityHash == .nil~identityHash then return 0
      return .DOMUtil~indexOf(list~optionsList, self) - 1
    end
    when key = "length" & tagName == "form" then return self~controlList~items
    when key = "labels" & wordpos(tagName, "button input meter output progress select textarea") > 0 then return .DOMUtil~wrapAll(self~labelList)
    when key = "control" & tagName == "label" then do
      browser = self~browserHere
      to = .nil
      if browser~identityHash \== .nil~identityHash then to = browser~labelledBy(self)
      if to~identityHash == .nil~identityHash then return .JSNull~instance
      return to~jsWrapper
    end
    when wordpos(key, "selectionStart selectionEnd selectionDirection") > 0 then do
      if \self~isTextField then do
        if wordpos(tagName, "input textarea") > 0 then return .JSNull~instance
        return .nil
      end
      return self~marked[wordpos(key, "selectionStart selectionEnd selectionDirection")]
    end
    when key = "selectedIndex" & tagName == "select" then return .DOMUtil~indexOf(self~optionsList, self~chosenOption) - 1
    when key = "length" & tagName == "select" then return self~optionsList~items
    when key = "form" then do
      if wordpos(tagName, "input button select textarea option label fieldset output object legend") > 0 then return self~formHereOrNull
      return .nil
    end
    when key = "elements" & (tagName == "form" | tagName == "fieldset") then do
      if tagName == "form" then all = self~controlList
      else do
        all = .array~new
        do e over self~descendants
          if wordpos(e~tagNameValue, "button fieldset input object output select textarea") > 0 then all~append(e)
        end
      end
      list = .DOMUtil~jsList(.DOMUtil~wrapped(all), "HTMLCollection")
      do e over all                            /* also by name */
        do name over .array~of(e~getAttributeValue("id"), e~getAttributeValue("name"))
          if name \== "" then if \list~jsHas(name) then list~defineHidden(name, self~namedControl(name))
        end
      end
      return list
    end
    when wordpos(key, "firstElementChild lastElementChild childElementCount nextElementSibling previousElementSibling") > 0 then return self~elementNear(key)
    when wordpos(key, "offsetWidth clientWidth scrollWidth") > 0 then return self~size[1]
    when wordpos(key, "offsetHeight clientHeight scrollHeight") > 0 then return self~size[2]
    when wordpos(key, "offsetTop offsetLeft clientTop clientLeft scrollTop scrollLeft naturalWidth naturalHeight") > 0 then return 0
    when key = "offsetParent" then do
      if wordpos(tagName, "body html") > 0 then return .JSNull~instance      /* scripts climb by this until there is none */
      if self~size[1] = 0 | self~parentNode~identityHash == .nil~identityHash then return .JSNull~instance
      return self~documentHere~bodyNode~jsWrapper
    end
    when key = "tabIndex" then do
      if self~getAttributeValue("tabindex")~datatype("W") then return self~getAttributeValue("tabindex")
      if wordpos(tagName, "a input button select textarea") > 0 then return 0
      return -1
    end
    when key = "shadowRoot" then do
      if self~shadow~identityHash == .nil~identityHash then return .JSNull~instance
      if self~shadow~closed then return .JSNull~instance
      return self~shadow~jsWrapper
    end
    otherwise do
      v = self~tableValue(key)
      if v~identityHash \== .nil~identityHash then return v
      v = self~jsHostGet:super(key)
      if v~identityHash \== .nil~identityHash then return v
      if tagName == "form" then do                                        /* form.q, form[0] */
        if \key~datatype("W") then return self~namedControl(key)
        all = self~controlList
        if key >= 0 & key < all~items then return all[key + 1]~jsWrapper
      end
      if tagName == "select" & key~datatype("W") then do
        all = self~optionsList
        if key >= 0 & key < all~items then return all[key + 1]~jsWrapper
      end
      return .nil
    end
  end
::method jsHostSet unguarded
  expose tagName
  use strict arg key, value
  if tagName~pos("-") > 0 then if wordpos(key, .DOMElement~OFKIND) > 0 then return 0
  select
    when key = "id" then do
      self~setAttributeValue("id", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "className" then do
      self~setAttributeValue("class", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "classList" then do
      self~setAttributeValue("class", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "selectionStart" | key = "selectionEnd" then do
      if wordpos(tagName, "input textarea") = 0 then return 0
      now = self~marked
      if key = "selectionStart" then self~setSelectionRange(value, max(now[2], .DOMUtil~text(value, 0)))
      else self~setSelectionRange(now[1], value)
      return 1
    end
    when key = "text" & wordpos(tagName, "option script title") > 0 then do
      self~setTextContentValue(.DOMUtil~text(value, "undefined", "null"))
      return 1
    end
    when key = "length" & tagName == "select" then do
      self~liveList("options", "")~jsSet("length", .JSConvert~ensureValue(value))
      return 1
    end
    when key = "tabIndex" | key = "hidden" then do
      if key = "tabIndex" then self~setAttributeValue("tabindex", .DOMUtil~text(value, "0"))
      else if .DOMUtil~yes(value) then self~setAttributeValue("hidden", "")
      else self~removeAttribute("hidden")
      return 1
    end
    when key = "slot" then do
      self~setAttributeValue("slot", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "innerHTML" then do
      self~setInnerHTMLValue(.DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "value" then do
      if tagName == "input" then if self~typeValue == "file" then do
        if .DOMUtil~text(value, "undefined") \== "" then .DOMUtil~fail("InvalidStateError", "A script cannot choose a file")
        return 1
      end
      if tagName == "output" then do
        self~keepBegin
        self~setTextContentValue(.DOMUtil~text(value, "undefined"))
        return 1
      end
      if tagName == "progress" | tagName == "meter" then do
        self~setAttributeValue("value", .DOMUtil~text(value, "0"))
        return 1
      end
      self~setValueNow(.DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "indeterminate" & tagName == "input" then do
      self~setHalf(.DOMUtil~yes(value))
      return 1
    end
    when key = "httpEquiv" & tagName == "meta" then do
      self~setAttributeValue("http-equiv", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "draggable" then do
      self~setAttributeValue("draggable", word("false true", 1 + (.DOMUtil~yes(value) = 1)))
      return 1
    end
    when key = "encoding" & tagName == "form" then do
      self~setAttributeValue("enctype", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when wordpos(key, "size minLength") > 0 & wordpos(tagName, "input select textarea") > 0 then do
      self~setAttributeValue(key~lower, .DOMUtil~text(value, "0"))
      return 1
    end
    when wordpos(key, "protocol host hostname port pathname search hash username password") > 0 & (tagName == "a" | tagName == "area") then do
      if \self~hasAttributeValue("href") then return 1
      interp = .JSMethodDispatch~interpreter
      told = interp~callFunction(interp~evalExpression("__rexxmasPart"), .JSUndefined~instance, .array~of(.JSString~new(self~addressOf("href")), .JSString~new(key), .JSString~new(.DOMUtil~text(value, "undefined", "null"))))
      self~setAttributeValue("href", .DOMUtil~text(told, ""))
      return 1
    end
    when (key = "checked" & self~tagNameValue == "input") | (key = "selected" & self~tagNameValue == "option") then do
      if .DOMUtil~yes(value) then self~tick(1)
      else self~tick(0)
      return 1
    end
    when key = "defaultChecked" | key = "defaultSelected" then do
      if .DOMUtil~yes(value) then self~setAttributeValue(key~substr(8)~lower, "")
      else self~removeAttribute(key~substr(8)~lower)
      return 1
    end
    when wordpos(key, .DOMElement~YESNO) > 0 then do
      if key == "async" then self~setAsync(0)
      if .DOMUtil~yes(value) then self~setAttributeValue(key, "")
      else self~removeAttribute(key)
      return 1
    end
    when key = "innerText" then do                         /* a line end becomes a <br> */
      value = .DOMUtil~text(value, "undefined", "")~changeStr("0d0a"x, "0a"x)~translate("0a"x, "0d"x)
      if value~pos("0a"x) = 0 then self~setTextContentValue(value)
      else self~setInnerHTMLValue(.HTMLSerializer~escape(value)~changeStr("0a"x, "<br>"))
      return 1
    end
    when key = "text" & wordpos(self~tagNameValue, "option script a title") > 0 then do
      self~setTextContentValue(.DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "outerHTML" then do
      self~insertAdjacentHTML("beforebegin", value)
      self~remove
      return 1
    end
    when key = "style" then do
      self~setAttributeValue("style", .DOMUtil~text(value, ""))
      return 1
    end
    when key = "htmlFor" then do
      self~setAttributeValue("for", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "defaultValue" then do
      if self~tagNameValue == "textarea" then self~setTextContentValue(.DOMUtil~text(value, "undefined"))
      else self~setAttributeValue("value", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "selectedIndex" & self~tagNameValue == "select" then do
      n = 0
      do o over self~optionsList
        o~setOn(n = value)
        n = n + 1
      end
      return 1
    end
    when key = "content" & self~tagNameValue \== "meta" then return 0
    when wordpos(key, .DOMElement~MIRRORED "href src action type title lang dir content") > 0 then do
      self~setAttributeValue(key, .DOMUtil~text(value, "undefined", "null"))
      return 1
    end
    otherwise return self~jsHostSet:super(key, value)
  end

::class DOMDocument public subclass DOMElement
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::attribute noBorders unguarded
::method kindOfPage unguarded         /* <!DOCTYPE html>, or .nil */
  expose kindOfPage
  if \var("kindOfPage") then return .nil
  return kindOfPage
::method setKindOfPage unguarded
  expose kindOfPage
  use strict arg name
  kindOfPage = .DOMKindOfPage~new(name, self)
/* history.pushState and location.hash: the page's address changes, the page does not */
::method showAddress unguarded
  use strict arg address, ...
  if self~window~browserHere~showAddress(address) then return .true
  return .false
/* the element that has the focus, or .nil */
::method focused unguarded
  expose focusedNode
  if \var("focusedNode") then return .nil
  if focusedNode~identityHash \== .nil~identityHash then if \focusedNode~isInPage then focusedNode = .nil
  return focusedNode
::method setFocused unguarded
  expose focusedNode
  use strict arg focusedNode
::attribute quiet unguarded      /* above 0: a change in parts is going on, told as one afterwards */
::method watches unguarded
  expose watchers quiet
  if \var("watchers") then return 0
  return quiet = 0 & watchers~items > 0
/* MutationObserver.observe: one observer and one node */
::method watchNode unguarded
  expose watchers quiet
  use strict arg id, node, how, names, wake
  .DOMNode~setAnyWatch
  if \var("watchers") then do
    watchers = .array~new
    quiet = 0
  end
  w = .directory~new
  w["id"] = id
  w["node"] = node
  w["how"] = how
  w["names"] = names
  w["wake"] = wake
  do i = 1 to watchers~items
    if watchers[i]["id"] = id & watchers[i]["node"]~identityHash == node~identityHash then do
      watchers[i] = w
      return .nil
    end
  end
  watchers~append(w)
  return .nil
::method unwatchAll unguarded
  expose watchers
  use strict arg id, ...
  if var("watchers") then do i = watchers~items to 1 by -1
    if watchers[i]["id"] = id then watchers~delete(i)
  end
  return .nil
::method tellOf unguarded
  expose watchers
  use strict arg node, type, name, old, added, removed, before, after
  manager = .JSMethodDispatch~interpreter~securityManager
  if manager~identityHash \== .nil~identityHash then if manager~hasMethod("stopped") then if manager~stopped then return   /* its scripts were stopped: nobody listens */
  lineage = .nil
  told = .stringTable~new                      /* observer: wants the old value */
  wakes = .stringTable~new
  do w over watchers
    how = w["how"]
    if wordpos(type, how) = 0 then iterate
    if w["node"]~identityHash \== node~identityHash then do
      if wordpos("subtree", how) = 0 then iterate
      if lineage~identityHash == .nil~identityHash then do
        lineage = .identityTable~new
        up = node~parentNode
        do while up~identityHash \== .nil~identityHash
          lineage[up] = 1
          up = up~parentNode
        end
      end
      if \lineage~hasIndex(w["node"]) then iterate
    end
    if type == "attributes" & w["names"] \== "*" then if wordpos(name, w["names"]) = 0 then iterate
    want = wordpos(type || "Old", how) > 0
    if told~hasIndex(w["id"]) then want = want | told[w["id"]]
    told[w["id"]] = want
    wakes[w["id"]] = w["wake"]
  end
  if told~items = 0 then return
  do id over told~allIndexes
    value = .JSNull~instance
    if told[id] & old~identityHash \== .nil~identityHash then value = .JSString~new(old)
    what = .JSNull~instance
    if name~identityHash \== .nil~identityHash then what = .JSString~new(name)
    args = .array~of(.JSString~new(type), node~jsWrapper, what, value)
    do list over .array~of(added, removed)
      if list~identityHash == .nil~identityHash then list = .array~new
      args~append(.DOMUtil~wrapAll(list))
    end
    do one over .array~of(before, after)
      if one~identityHash == .nil~identityHash then args~append(.JSNull~instance)
      else args~append(one~jsWrapper)
    end
    /* the observer keeps it, and is called when the script that did it has ended */
    wake = wakes[id]
    .JSMethodDispatch~interpreter~callFunction(wake, .JSUndefined~instance, args)
  end
::attribute scripting unguarded  /* the page's scripts run */
::attribute hasShadows unguarded  /* an element of the page has a shadow tree */
::attribute usesCustom unguarded  /* a script has defined an element of its own */
::attribute usesSheets unguarded  /* a script has made or changed a style sheet */
::method noteSheets unguarded
  self~usesSheets = 1
  .DOMNode~changed
  return .nil
/* what new FormData(form, button) holds: pairs of name and value */
::method formEntries unguarded
  use strict arg form, button = .nil, ...
  out = .array~new
  if form~isA(.JSHostObject) then form = form~hostObject
  if button~isA(.JSHostObject) then button = button~hostObject
  if \button~isA(.DOMElement) then button = .nil
  do pair over self~window~browserHere~formEntries(form, button)
    out~append(.DOMUtil~jsList(pair))
  end
  return .DOMUtil~jsList(out)
::method sheetOfLink unguarded
  use strict arg link, ...
  if link~isA(.JSHostObject) then link = link~hostObject
  text = self~window~browserHere~sheetOf(link)
  if text~identityHash == .nil~identityHash then return .JSNull~instance
  return .JSString~new(text)
::method cssRulesOf unguarded
  use strict arg text
  return .DOMUtil~jsList(.CSSParser~ruleTexts(.DOMUtil~text(text, "")))
::method noteCustomElements unguarded
  use strict arg came = .nil, went = .nil, ...
  self~usesCustom = 1
  .DOMNode~setAnyCustom
  self~customCame = came
  self~customWent = went
  return .nil
::attribute customCame unguarded
::attribute customWent unguarded
/* some nodes have come into the page (or left it): those of them with a class of the page are told */
::method tellCustom unguarded
  use strict arg teller, node
  if \teller~isA(.JSFunction) then return
  out = .array~new
  if node~nodeType \= 1 then return
  if node~tagNameValue~pos("-") > 0 | node~hasAttributeValue("is") then out~append(node)
  out~appendAll(node~everyNamed("-"))
  if out~items = 0 then return
  .JSMethodDispatch~interpreter~callFunction(teller, .JSUndefined~instance, .array~of(.DOMUtil~wrapAll(out)))
/* the elements in the page whose names have a hyphen: a script may have a class for them */
::method customCandidates unguarded
  out = self~everyNamed("-")
  if self~hasCustomisedBuiltIn then do
    out = .array~new
    do el over self~everyElement
      if el~tagNameValue~pos("-") > 0 | el~hasAttributeValue("is") then out~append(el)
    end
  end
  return .DOMUtil~wrapAll(out)
::method hasCustomisedBuiltIn private unguarded
  do el over self~everyElement
    if el~hasAttributeValue("is") then return 1
  end
  return 0
::method shadowHostList unguarded
  out = .array~new
  do el over self~everyElement
    if el~shadow~identityHash \== .nil~identityHash then out~append(el)
  end
  return out
::attribute window unguarded  /* the DOMWindow, once there is one */
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return self~jsHostMethods:super "showAddress watchNode unwatchAll noteSheets sheetOfLink cssRulesOf formEntries createElement createTextNode getElementById createElementNS createDocumentFragment createComment createEvent createAttribute importNode adoptNode getElementsByName write writeln open close hasFocus execCommand attachDeclaredShadows customCandidates noteCustomElements"
::method attachDeclaredShadows unguarded    /* for DOMParser, when it is asked to */
  if .HTMLParser~attachShadows(self)~items > 0 then self~hasShadows = 1
  return self~jsWrapper
::method init unguarded
  expose titleText
  self~init:super("#document", .nil)
  titleText = ""
  self~window = .nil
  self~noBorders = 0
  self~scripting = 1
  self~hasShadows = 0
  self~usesCustom = 0
  self~customCame = .nil
  self~customWent = .nil
  self~usesSheets = 0
::method nodeType unguarded
  return 9
/* made by DOMParser or createDocument: "text/xml" and the like, or "" */
::method isXmlDocument unguarded
  expose xmlType
  return var("xmlType")
::method setXmlType unguarded
  expose xmlType
  use strict arg xmlType
  return self
::method xmlType unguarded
  expose xmlType
  return xmlType
::method documentElementNode unguarded
  do c over self~childNodesList
    if c~nodeType = 1 then return c
  end
  return .nil
::method bodyNode unguarded
  root = self~documentElementNode
  if root~identityHash == .nil~identityHash then return .nil
  do c over root~childNodesList
    if c~nodeType = 1, c~tagNameValue = "body" then return c
  end
  return root
::method headNode unguarded
  root = self~documentElementNode
  if root~identityHash == .nil~identityHash then return .nil
  do c over root~childNodesList
    if c~nodeType = 1, c~tagNameValue = "head" then return c
  end
  return .nil
::method titleValue unguarded
  head = self~headNode
  if head~identityHash \== .nil~identityHash then do
    do el over head~descendants
      if el~tagNameValue = "title" then return el~textContentValue~translate("    ", "090a0d0c"x)~space
    end
  end
  return ""
::method createElement unguarded
  use strict arg tag, ...
  tag = .DOMUtil~text(tag, "undefined", "null")
  if \tag~left(1)~datatype("M") & tag~left(1)~verify("_:" || xrange("80"x, "ff"x)) = 1 | tag~verify(" />" || "090a0c0d00"x, "M") > 0 then ,
    .DOMUtil~fail("InvalidCharacterError", "'" || tag || "' is not a name for an element")
  el = .DOMElement~new(tag, self)
  if self~isXmlDocument then el~setXml(tag)
  return self~making(el)~jsWrapper
::method making private unguarded
  use strict arg el
  if wordpos(el~tagNameValue, "script link") > 0 then el~setMade(1)~~setAsync(1)
  return el
::method createElementNS unguarded
  use strict arg space, tag, ...
  el = self~making(.DOMElement~new(tag, self))
  space = .DOMUtil~text(space, "", "")
  if self~isXmlDocument then el~setXml(tag, space)
  if space \== "" then el~spaceIs(space)
  return el~jsWrapper
::method createDocumentFragment unguarded
  return .DOMFragment~new(self)~jsWrapper
::method createComment unguarded
  use strict arg text = "", ...
  return .DOMComment~new(.DOMUtil~text(text, "undefined", "null"), self)~jsWrapper
::method createEvent unguarded
  return .DOMEvent~new("")~jsWrapper
::attribute currentScript unguarded
::method createAttribute unguarded
  /* it hangs on an element of its own until setAttributeNode takes it over */
  use strict arg name, ...
  holder = .DOMElement~new("attribute", self)
  holder~setAttributeValue(name~string~lower, "")
  return .JSHostObject~new(.DOMAttribute~new(holder, name~string~lower))
::method importNode unguarded
  use strict arg node, deep = .false, ...
  copy = node~cloneNode(deep)
  copy~hostObject~setOwnerDocument(self)
  return copy
::method adoptNode unguarded
  use strict arg node, ...
  node~remove
  node~setOwnerDocument(self)
  return node~jsWrapper
::method getElementsByName unguarded
  use strict arg name, ...
  out = .array~new
  do el over self~descendants
    if el~getAttributeValue("name") == name~string then out~append(el)
  end
  return .DOMUtil~wrapAll(out)
/* the page is read as a whole before its scripts run, so there is no place
   to write to any more */
::method write unguarded
  if self~window~identityHash \== .nil~identityHash then self~window~tell("a script used document.write; what it wrote is not shown")
  return .nil
::method writeln unguarded
  return self~write
::method open unguarded
  return self~jsWrapper
::method close unguarded
  return .nil
::method hasFocus unguarded
  return .true
::method execCommand unguarded
  return .false
::method interfaceName unguarded
  return "HTMLDocument"
::method cloneSelf unguarded
  return .DOMDocument~new
::method baseAddress unguarded
  if self~window~identityHash == .nil~identityHash then return "about:blank"
  return self~window~wholeAddress("")
::method createElementNode unguarded
  use strict arg tag
  return .DOMElement~new(tag, self)
::method createTextNode unguarded
  use strict arg text, ...
  return .DOMText~new(.DOMUtil~text(text, "undefined", "null"), self)~jsWrapper
::method getElementById unguarded
  use strict arg id, ...
  el = self~findId(id)
  if el~identityHash \== .nil~identityHash then return el~jsWrapper
  return .JSNull~instance
::method getElementsNamed unguarded
  use strict arg tag
  out = .array~new
  do el over self~descendants
    if el~tagNameValue == tag then out~append(el)
  end
  return out
::method wantSubmit unguarded       /* the last one asked is the one that happens */
  expose pendingSubmit
  use strict arg asked
  pendingSubmit = asked
  return .nil
::method takeSubmit unguarded
  expose pendingSubmit
  if \var("pendingSubmit") then return .nil
  asked = pendingSubmit
  drop pendingSubmit
  return asked
::method getElementByIdNode unguarded
  use strict arg id
  return self~findId(id)
::method jsHostGet unguarded
  use strict arg key
  select
    when key = "open" then return .nil                 /* the method; an element has a property open */
    when key = "documentElement" then do
      n = self~documentElementNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key = "body" & self~isXmlDocument then return .JSNull~instance
    when key = "body" then do
      n = self~bodyNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key = "head" then do
      n = self~headNode
      if n~identityHash == .nil~identityHash then return .JSNull~instance
      return n~jsWrapper
    end
    when key = "title" then return self~titleValue
    when key = "nodeType" then return 9
    when key = "nodeName" then return "#document"
    when key = "readyState" then return "complete"
    when key = "referrer" | key = "designMode" then return ""
    when key = "compatMode" then return "CSS1Compat"
    when key = "characterSet" | key = "charset" | key = "inputEncoding" then return "UTF-8"
    when key = "contentType" then if self~isXmlDocument then return self~xmlType; else return "text/html"
    when self~isXmlDocument & wordpos(key, "body head") > 0 then return .JSNull~instance
    when self~isXmlDocument & key == "title" then return ""
    when key = "visibilityState" then return "visible"
    when key = "hidden" then return .false
    when key = "activeElement" & self~focused~identityHash \== .nil~identityHash then return self~focused~jsWrapper
    when key = "activeElement" | key = "scrollingElement" then return self~jsHostGet(word("body documentElement", 1 + (key == "scrollingElement")))
    when key = "currentScript" then do              /* the classic script that runs now */
      if self~currentScript~isA(.DOMElement) then return self~currentScript~jsWrapper
      return .JSNull~instance
    end
    when wordpos(key, "fullscreenElement parentWindow textContent") > 0 then return .JSNull~instance
    when key = "doctype" then do
      if self~kindOfPage~identityHash == .nil~identityHash then return .JSNull~instance
      return self~kindOfPage~jsWrapper
    end
    when key = "documentURI" then return self~jsHostGet("URL")
    when key = "forms" then do
      all = self~getElementsNamed("form")
      list = .DOMUtil~jsList(.DOMUtil~wrapped(all), "HTMLCollection")
      do f over all                              /* also by name */
        do name over .array~of(f~getAttributeValue("id"), f~getAttributeValue("name"))
          if name \== "" then if \list~jsHas(name) then list~defineHidden(name, f~jsWrapper)
        end
      end
      return list
    end
    when key = "images" then return .DOMUtil~wrapAll(self~getElementsNamed("img"))
    when key = "scripts" then return .DOMUtil~wrapAll(self~getElementsNamed("script"))
    when key = "links" then do
      out = .array~new
      do a over self~getElementsNamed("a")
        if a~hasAttributeValue("href") then out~append(a)
      end
      return .DOMUtil~wrapAll(out)
    end
    when key = "implementation" then return .JSHostObject~new(.DOMImplementation~new)
    when wordpos(key, "cookie URL location defaultView") > 0 then do
      if self~window~identityHash == .nil~identityHash then return .nil
      return self~window~documentValue(key)
    end
    otherwise return self~jsHostGet:super(key)
  end
::method jsHostSet unguarded
  use strict arg key, value
  if key = "cookie" then do
    if self~window~identityHash \== .nil~identityHash then self~window~setCookie(.DOMUtil~text(value, ""))
    return .true
  end
  if key = "title" then do
    value = .DOMUtil~text(value, "undefined", "null")
    head0 = self~headNode
    found = .nil
    if head0~identityHash \== .nil~identityHash then do
      do el over head0~descendants
        if el~tagNameValue = "title" then found = el
      end
    end
    if found~identityHash \== .nil~identityHash then found~setTextContentValue(value)
    else do
      head = self~headNode
      if head~identityHash \== .nil~identityHash then do
        t = .DOMElement~new("title", self)
        t~appendChildNode(.DOMText~new(value, self))
        head~appendChildNode(t)
      end
    end
    return .true
  end
  return .false

/* A piece of a page that is not in it (yet). */
::class DOMFragment public subclass DOMElement
::method closed unguarded              /* element.shadowRoot does not give it */
  expose closed
  return var("closed")
::method "closed=" unguarded
  expose closed
  use strict arg closed
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded
  return self~jsHostMethods:super "getElementById"
::method init unguarded
  use strict arg owner = .nil
  self~init:super("#document-fragment", owner)
::method nodeType unguarded
  return 11
::method interfaceName unguarded
  if self~shadowHost~identityHash \== .nil~identityHash then return "ShadowRoot"
  return "DocumentFragment"
::method cloneSelf unguarded
  return .DOMFragment~new(self~ownerDocument)
::method getElementById unguarded
  use strict arg id, ...
  do el over self~descendants
    if el~getAttributeValue("id") == id then return el~jsWrapper
  end
  return .JSNull~instance
::method jsHostGet unguarded
  use strict arg key
  if key = "nodeType" then return 11
  if key = "nodeName" then return "#document-fragment"
  if self~shadowHost~identityHash \== .nil~identityHash then do       /* this one is a shadow */
    if key == "host" then return self~shadowHost~jsWrapper
    if key == "mode" then return word("open closed", 1 + self~closed)
    if key == "innerHTML" then return self~innerHTMLValue
  end
  if wordpos(key, "tagName id className style value innerHTML outerHTML attributes parentNode") > 0 then return .nil
  return self~jsHostGet:super(key)

/* element.validity: asked anew at each reading */
::class DOMValidity public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::constant FLAGS "valueMissing typeMismatch patternMismatch tooLong tooShort rangeUnderflow rangeOverflow stepMismatch badInput customError"
::method jsHostNumbers unguarded
  return ""
::method jsHostMethods unguarded
  return ""
::method init unguarded
  expose element browser
  use strict arg element, browser
::method jsHostGet unguarded
  expose element browser
  use strict arg key
  if key \== "valid" then if wordpos(key, .DOMValidity~FLAGS) = 0 then return .nil
  fault = .nil
  if browser~identityHash \== .nil~identityHash then fault = browser~faultOf(element)
  if fault~identityHash == .nil~identityHash then return key == "valid"
  return fault["flag"] == key

::class DOMAttribute public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostNumbers unguarded
  return "nodeType"
::method jsHostMethods unguarded
  return ""
::method init unguarded
  expose element name
  use strict arg element, name
::method jsHostGet unguarded
  expose element name
  use strict arg key
  if wordpos(key, "name localName nodeName") > 0 then do
    if element~isXml then return element~properName(name)
    return name
  end
  if wordpos(key, "value nodeValue textContent") > 0 then return element~getAttributeValue(name)
  if key = "specified" then return .true
  if key = "nodeType" then return 2
  if key = "ownerElement" then return element~jsWrapper
  if key = "namespaceURI" | key = "prefix" then return .JSNull~instance
  return .nil
::method jsHostSet unguarded
  expose element name
  use strict arg key, value
  if wordpos(key, "value nodeValue textContent") = 0 then return 0
  element~setAttributeValue(name, .DOMUtil~text(value, "undefined"))
  return 1

/* element.dataset.fooBar is the attribute data-foo-bar */
::class DOMDataset public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostNumbers unguarded
  return ""
::method jsHostMethods unguarded
  return ""
::method init unguarded
  expose element
  use strict arg element
::method attributeFor private unguarded
  use strict arg key
  return "data-" || .CSSParser~camelToKebab(key)
::method jsHostGet unguarded
  expose element
  use strict arg key
  name = self~attributeFor(key)
  if \element~hasAttributeValue(name) then return .nil
  return element~getAttributeValue(name)
::method jsHostHas unguarded
  expose element
  use strict arg key
  return element~hasAttributeValue(self~attributeFor(key))
::method jsHostSet unguarded
  expose element
  use strict arg key, value
  element~setAttributeValue(self~attributeFor(key), .DOMUtil~text(value, "undefined", "null"))
  return 1
::method jsHostDelete unguarded
  expose element
  use strict arg key
  element~removeAttribute(self~attributeFor(key))
  return 1
::method jsHostKeys unguarded
  expose element
  out = .array~new
  do a over element~attributesMap~allIndexes
    if left(a, 5) \== "data-" then iterate
    parts = a~substr(6)~makeArray("-")
    name = ""
    do w over parts
      if name == "" then name = w
      else name = name || w~left(1)~upper || w~substr(2)
    end
    out~append(name)
  end
  return out

::class DOMRectangle public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostNumbers unguarded
  return "x y top left right bottom width height"
::method jsHostMethods unguarded
  return ""
::method init unguarded
  expose size
  use strict arg size
::method jsHostGet unguarded
  expose size
  use strict arg key
  if key = "width" | key = "right" then return size[1]
  if key = "height" | key = "bottom" then return size[2]
  if wordpos(key, "x y top left") > 0 then return 0
  return .nil

::class DOMImplementation public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method jsHostNumbers unguarded
  return ""
::method jsHostMethods unguarded
  return "createHTMLDocument createDocument hasFeature documentOf xmlDocumentOf"
::method xmlDocumentOf unguarded               /* for DOMParser */
  use strict arg text, type = "text/xml", ...
  return .XMLReader~parse(.DOMUtil~text(text, "undefined", "null"), .DOMUtil~text(type, "text/xml"))~jsWrapper
::method createDocument unguarded
  use strict arg space = "", name = "", ...
  doc = .DOMDocument~new~~setXmlType("application/xml")
  name = .DOMUtil~text(name, "", "")
  if name \== "" then doc~appendChildNode(.DOMElement~new(name, doc)~setXml(name, .DOMUtil~text(space, "", "")))
  return doc~jsWrapper
::method documentOf unguarded                  /* for DOMParser */
  use strict arg html, ...
  return .HTMLParser~parse(.DOMUtil~text(html, "undefined", "null"))~jsWrapper
::method createHTMLDocument unguarded
  use strict arg title = "", ...
  return .HTMLParser~parse("<html><head><title>" || .HTMLSerializer~escape(.DOMUtil~text(title, "")) || "</title></head><body></body></html>")~jsWrapper
::method hasFeature unguarded
  return .true

/* What a field can hold: the standard's "value sanitization". A script, a page or a person can put
   any text in, but a field for a date has a date as its value, or nothing. */
::class DOMFieldValue public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method cleaned class unguarded
  use strict arg el, type, raw
  select case type
    when "text", "search", "tel", "password" then return raw~changeStr("0a"x, "")~changeStr("0d"x, "")
    when "url" then return .DOMFieldValue~trimmed(raw)
    when "email" then do
      if raw~pos(",") = 0 | \el~hasAttributeValue("multiple") then return .DOMFieldValue~trimmed(raw)
      out = ""
      do part over raw~makeArray(",")
        out = out || "," || .DOMFieldValue~trimmed(part)
      end
      return out~substr(2)
    end
    when "number" then if .DOMFieldValue~isNumber(raw) then return raw; else return ""
    when "range" then return .DOMFieldValue~inRange(el, raw)
    when "color" then do
      if raw~length = 7 then if raw~left(1) == "#" then if raw~substr(2)~datatype("X") then return raw~lower
      return "#000000"
    end
    when "date", "month", "week", "time", "datetime-local" then if .DOMFieldValue~isTime(type, raw) then return raw~translate("T", " "); else return ""
    otherwise return raw
  end
::method trimmed class private unguarded
  use strict arg text
  return text~changeStr("0a"x, "")~changeStr("0d"x, "")~strip("B", "20090c"x)
::method isNumber class unguarded              /* -1.5e3, but not +1, " 1" or 1. */
  use strict arg text
  if text~verify("0123456789.+-eE") > 0 | \text~datatype("N") then return 0
  if text~left(1) == "+" then return 0
  parse upper var text whole "E"
  return whole~right(1) \== "."
::method inRange class private unguarded
  use strict arg el, raw
  numeric digits 15
  low = el~getAttributeValue("min")
  high = el~getAttributeValue("max")
  if \.DOMFieldValue~isNumber(low) then low = 0
  if \.DOMFieldValue~isNumber(high) then high = 100
  if .DOMFieldValue~isNumber(raw) then now = raw
  else if high < low then now = low
  else now = low + (high - low) / 2
  if now > high then now = high
  if now < low then now = low
  step = lower(el~getAttributeValue("step"))
  if step \== "any" then do
    if \.DOMFieldValue~isNumber(step) then step = 1
    if step <= 0 then step = 1
    off = (now - low) // step
    if off \= 0 then do
      now = now - off
      if off * 2 >= step then if now + step <= high then now = now + step
    end
  end
  return now / 1
::method isTime class unguarded
  use strict arg type, text
  select case type
    when "date" then return .DOMFieldValue~isDay(text)
    when "month" then return .DOMFieldValue~isDay(text"-01")
    when "week" then do
      parse var text year "-W" week
      if week~length \= 2 | \week~datatype("W") then return 0
      return .DOMFieldValue~isDay(year"-01-01") & week >= 1 & week <= 53
    end
    when "time" then return .DOMFieldValue~isClock(text)
    otherwise do
      text = text~translate("T", " ")
      parse var text day "T" clock
      return .DOMFieldValue~isDay(day) & .DOMFieldValue~isClock(clock)
    end
  end
::method isDay class private unguarded
  use strict arg text
  parse var text year "-" month "-" day
  if year~length < 4 | month~length \= 2 | day~length \= 2 then return 0
  if (year || month || day)~verify("0123456789") > 0 then return 0
  if year = 0 | month < 1 | month > 12 | day < 1 then return 0
  most = word("31 28 31 30 31 30 31 31 30 31 30 31", month + 0)
  if month = 2 then if (year // 4 = 0 & year // 100 \= 0) | year // 400 = 0 then most = 29
  return day <= most
::method isClock class private unguarded
  use strict arg text
  parse var text hour ":" minute ":" second "." part
  if hour~length \= 2 | minute~length \= 2 then return 0
  if (hour || minute || second || part)~verify("0123456789") > 0 then return 0
  if text~length > 5 then if second~length \= 2 then return 0
  if text~pos(".") > 0 then if part == "" | part~length > 3 then return 0
  if hour > 23 | minute > 59 then return 0
  if second \== "" then if second > 59 then return 0
  return 1
::method measure class unguarded               /* progress and meter: numbers, within their ends */
  use strict arg el, key
  numeric digits 15
  low = 0
  high = 1
  meter = el~tagNameValue == "meter"
  if meter then if .DOMFieldValue~isNumber(el~getAttributeValue("min")) then low = el~getAttributeValue("min") + 0
  if .DOMFieldValue~isNumber(el~getAttributeValue("max")) then high = el~getAttributeValue("max") + 0
  if \meter & high <= 0 then high = 1
  if high < low then high = low
  own = el~getAttributeValue(key)
  given = .DOMFieldValue~isNumber(own)
  select case key
    when "min" then if meter then now = low; else return .nil
    when "max" then now = high
    when "value" then if given then now = own + 0; else now = 0
    otherwise do
      if \meter then return .nil
      if given then now = own + 0
      else if key == "low" then now = low
      else if key == "high" then now = high
      else now = low + (high - low) / 2
    end
  end
  return .JSNumber~new(max(low, min(high, now)))
::method isDisabled class unguarded
  use strict arg el
  browser = el~browserHere
  if browser~identityHash == .nil~identityHash then return el~hasAttributeValue("disabled")
  return browser~isDisabled(el) = .true
::method fits class unguarded                  /* :valid and the like */
  use strict arg el, name
  tag = el~tagNameValue
  select case name
    when "placeholder-shown" then do
      if tag \== "input" & tag \== "textarea" then return 0
      if \el~hasAttributeValue("placeholder") then return 0
      return el~shownValue == ""
    end
    when "indeterminate" then do
      if tag == "progress" then return \el~hasAttributeValue("value")
      if tag \== "input" then return 0
      if el~typeValue == "checkbox" then return el~half
      if el~typeValue \== "radio" then return 0
      if el~isOn then return 0
      do other over el~radioBrothers
        if other~isOn then return 0
      end
      return 1
    end
    when "default" then do
      if tag == "option" then return el~hasAttributeValue("selected")
      if tag == "input" then if wordpos(el~typeValue, "checkbox radio") > 0 then return el~hasAttributeValue("checked")
      browser = el~browserHere
      if browser~identityHash == .nil~identityHash then return 0
      if \browser~isSubmitControl(el) then return 0
      form = browser~formOwner(el)
      if form~identityHash == .nil~identityHash then return 0
      return browser~defaultButton(form)~identityHash == el~identityHash
    end
    otherwise do
      browser = el~browserHere
      if browser~identityHash == .nil~identityHash then return 0
      if tag == "form" | tag == "fieldset" then do
        bad = 0
        if tag == "form" then all = browser~formControls(el)
        else all = el~descendants
        do one over all until bad
          bad = browser~faultOf(one)~identityHash \== .nil~identityHash
        end
      end
      else do
        if \browser~isChecked(el) then return 0
        bad = browser~faultOf(el)~identityHash \== .nil~identityHash
      end
      return bad = (name == "invalid")
    end
  end
::class DOMUtil public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method cut class unguarded
  use strict arg text, most
  text = text~string
  if text~length <= most then return text
  return text~left(most - 3) || "..."
::method text class unguarded
  /* a JavaScript value as DOM text: undefined arrives as .nil */
  use strict arg value, undefinedText, nullText = ""
  if value~identityHash == .nil~identityHash then return undefinedText
  if value~isA(.JSNull) then return nullText
  if value~isA(.JSValue) then return .JSConvert~toStringJS(value)
  if value == .true, value~class \== .String then return "true"
  return value~string
::method yes class unguarded           /* does JavaScript take it for true? */
  use strict arg value
  if value~identityHash == .nil~identityHash then return 0
  if value~isA(.JSValue) then return .JSConvert~truthy(value)
  if value~isA(.String) then return value \== "" & value \== "0"
  return 1
::method wrapped class unguarded
  use strict arg nodes
  out = .array~new
  do n over nodes
    out~append(n~jsWrapper)
  end
  return out
::method wrapAll class unguarded
  use strict arg nodes
  out = .array~new
  do n over nodes
    out~append(n~jsWrapper)
  end
  return .DOMUtil~jsList(out, "NodeList")
/* an error of the kinds that the DOM has: a script can catch it and ask for its name */
::constant HEARD "abort animationend animationstart auxclick beforeinput blur cancel canplay change click close contextmenu dblclick drag dragend dragenter dragleave dragover dragstart drop ended error focus formdata input invalid keydown keypress keyup load loadeddata loadedmetadata loadstart mousedown mouseenter mouseleave mousemove mouseout mouseover mouseup pause play playing pointerdown pointerenter pointerleave pointermove pointerout pointerover pointerup progress reset resize scroll select submit toggle transitionend transitionstart wheel"
::constant WINDOWHEARD "beforeunload hashchange languagechange message messageerror offline online pagehide pageshow popstate rejectionhandled storage unhandledrejection unload"
::method fail class unguarded
  use strict arg name, message
  interp = .JSMethodDispatch~interpreter
  if interp~identityHash == .nil~identityHash then do; raised = .array~of(name || ":" message); raise syntax 93.900 additional (raised); end
  .JSPlatform~throwNamed(interp, name, message)
::method utf8 class unguarded
  use strict arg code
  select
    when code = 0 | code > 1114111 then return "efbfbd"x
    when code < 128 then return code~d2c
    when code < 2048 then return (192 + code % 64)~d2c || (128 + code // 64)~d2c
    when code < 65536 then return (224 + code % 4096)~d2c || (128 + code % 64 // 64)~d2c || (128 + code // 64)~d2c
    otherwise return (240 + code % 262144)~d2c || (128 + code % 4096 // 64)~d2c || (128 + code % 64 // 64)~d2c || (128 + code // 64)~d2c
  end
/* whose prototype an element has, by its tag; Browser.cls defines them all */
::method interfaces class unguarded
  expose interfaces
  if var("interfaces") then return interfaces
  t = .stringTable~new
  do pair over .array~of("Anchor a", "Form form", "Input input", "Button button", "Script script", "Select select", "Option option", -
    "TextArea textarea", "Template template", "Image img", "IFrame iframe", "Div div", "Span span", "Paragraph p", "Heading h1 h2 h3 h4 h5 h6", -
    "UList ul", "OList ol", "LI li", "DList dl", "Table table", "TableRow tr", "TableSection thead tbody tfoot", "TableCell td th", "TableCaption caption", -
    "TableCol col colgroup", "Label label", "FieldSet fieldset", "Legend legend", "Link link", "Meta meta", "Style style", "Title title", "Head head", -
    "Body body", "Html html", "Base base", "Video video", "Audio audio", "Source source", "Track track", "Canvas canvas", "Details details", -
    "Dialog dialog", "Pre pre listing xmp", "BR br", "HR hr", "Slot slot", "Picture picture", "Progress progress", "Meter meter", "Output output", -
    "OptGroup optgroup", "DataList datalist", "Area area", "Map map", "Object object", "Param param", "Embed embed", "Quote q blockquote", "Mod ins del", "Time time", "Data data", "Menu menu")
    parse var pair name tags
    do tag over tags~makeArray(" ")
      t[tag] = "HTML" || name || "Element"
    end
  end
  do tag over "abbr acronym address article aside b basefont bdi bdo big center cite code dd dfn dt em figcaption figure footer header hgroup i kbd main mark nav nobr noembed noframes noscript plaintext rb rp rt rtc ruby s samp search section small strike strong sub summary sup tt u var wbr font marquee"~makeArray(" ")
    t[tag] = "HTMLElement"
  end
  do tag over "svg path g circle rect line polyline polygon ellipse text tspan use defs symbol lineargradient radialgradient stop clippath mask pattern image foreignobject filter desc animate animatetransform animatemotion marker textpath set view feblend fecolormatrix fecomponenttransfer fecomposite feconvolvematrix fediffuselighting fedisplacementmap fedistantlight fedropshadow feflood fefunca fefuncb fefuncg fefuncr fegaussianblur feimage femerge femergenode femorphology feoffset fepointlight fespecularlighting fespotlight fetile feturbulence"~makeArray(" ")
    if \t~hasIndex(tag) then t[tag] = "SVGElement"
  end
  interfaces = t
  return t
/* the prototype that an interface of the page has in the engine now running */
::method protoOf class unguarded
  use strict arg name
  interp = .JSMethodDispatch~interpreter
  if interp~identityHash == .nil~identityHash then return .JSNull~instance
  p = .nil
  f = interp~globalObject~jsGet(name)
  if f~isA(.JSFunction) then p = f~jsGet("prototype")
  if \p~isA(.JSObject) then return .JSNull~instance          /* not there yet */
  return p
::method jsList class unguarded
  /* kind: whose prototype the list has. Without one it has no method at all, and
     document.querySelectorAll("p").forEach(...) fails */
  use strict arg items, kind = "Array"
  proto = .DOMUtil~protoOf(kind)
  if proto~isA(.JSNull) & kind \== "Array" then proto = .DOMUtil~protoOf("Array")
  if proto~isA(.JSNull) then arr = .JSArray~new
  else arr = .JSArray~new(proto)
  do item over items
    arr~jsPushRaw(.JSConvert~ensureValue(item))
  end
  return arr
::method indexOf class unguarded
  use strict arg array, item
  /* nodes and functions are compared as such: the values of a script have an
     "=" of their own, which does not answer 0 or 1 */
  if item~isA(.String) then do
    idx = array~index(item)
    if idx~identityHash == .nil~identityHash then return 0
    return idx
  end
  wanted = item~identityHash
  do i = 1 to array~items
    if array[i]~identityHash == wanted then return i
  end
  return 0
::method splitWords class unguarded
  use strict arg text
  out = .array~new
  text = text~translate("   ", "090a0d"x)~space
  if text == "" then return .array~new
  return text~makeArray(" ")
::method collapseSpace class unguarded
  use strict arg text
  return text~translate("   ", "090a0d"x)~space
::class CSSParser public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method parseDeclarationsWithImportant class unguarded
  use strict arg text, judge = 0                /* judge: leave out what a browser would */
  props = .NamesInOrder~new
  important = .directory~new
  do part over .CSSParser~splitTop(text, ";")
    part = strip(part)
    if part == "" then iterate
    colon = pos(":", part)
    if colon = 0 then iterate
    name = strip(left(part, colon - 1))
    if left(name, 2) \== "--" then name = lower(name)
    if judge then name = .CSSValues~sameAs(name)
    value = strip(substr(part, colon + 1))
    weighs = right(lower(value), 10) == "!important"
    if weighs then value = strip(left(value, length(value) - 10))
    if judge then do
      if \.CSSValues~isProperty(name) | value == "" then iterate
      value = .CSSValues~read(name, value)
      if value~isNil then iterate
      if \weighs then if important~hasIndex(name) then iterate
    end
    if weighs then important[name] = 1
    props[name] = value
  end
  out = .directory~new
  out["props"] = props
  out["important"] = important
  return out
::method splitTop class unguarded
  /* cut at sep, but not inside quotes, () or [] */
  use strict arg text, sep
  out = .array~new
  if text~pos(sep) = 0 then do
    out~append(text)
    return out
  end
  if text~verify("""'([", "M") = 0 then return text~makeArray(sep)
  depth = 0
  start = 1
  marks = """'()[]" || sep
  i = text~verify(marks, "M")
  do while i > 0
    ch = text~subchar(i)
    select
      when ch == '"' | ch == "'" then do
        i = text~pos(ch, i + 1)
        if i = 0 then leave
      end
      when ch == "(" | ch == "[" then depth = depth + 1
      when ch == ")" | ch == "]" then depth = max(0, depth - 1)
      otherwise if depth = 0 then do
        out~append(text~substr(start, i - start))
        start = i + 1
      end
    end
    i = text~verify(marks, "M", i + 1)
  end
  out~append(text~substr(start))
  return out
::method camelToKebab class unguarded
  use strict arg name
  out = ""
  do i = 1 to length(name)
    ch = substr(name, i, 1)
    if ch >= "A", ch <= "Z" then out = out || "-" || lower(ch)
    else out = out || ch
  end
  if left(out, 1) = "-" then out = substr(out, 2)
  return out
::method stripComments class unguarded
  use strict arg text
  if text~pos("/*") = 0 then return text
  out = .MutableBuffer~new(, text~length)
  from = 1
  do forever
    i = text~pos("/*", from)
    if i = 0 then leave
    out~append(text~substr(from, i - from))
    j = text~pos("*/", i + 2)
    if j = 0 then return out~string
    from = j + 2
  end
  out~append(text~substr(from))
  return out~string
/* the rules of a sheet, each as its text; a rule within @media stays in it */
::method ruleTexts class unguarded
  use strict arg text
  text = .CSSParser~stripComments(text)
  out = .array~new
  i = 1
  do forever
    i = text~verify(xrange("00"x, "20"x), "N", i)
    if i = 0 then return out
    brace = text~pos("{", i)
    semi = text~pos(";", i)
    if text~subchar(i) == "@" & semi > 0 & (brace = 0 | semi < brace) then do
      out~append(text~substr(i, semi - i + 1))
      i = semi + 1
      iterate
    end
    if brace = 0 then return out
    depth = 1
    j = brace + 1
    do while depth > 0
      k = text~verify("{}", "M", j)
      if k = 0 then do                    /* never closed: to the end */
        out~append(text~substr(i)~strip || copies("}", depth))
        return out
      end
      if text~subchar(k) == "{" then depth = depth + 1
      else depth = depth - 1
      j = k + 1
    end
    out~append(text~substr(i, j - i))
    i = j
  end
::method parseStylesheet class unguarded
  use strict arg text, viewportPx = 640, orderStart = 0
  text = .CSSParser~stripComments(text)
  rules = .array~new
  order = orderStart
  i = 1
  n = length(text)
  do while i <= n
    i = text~verify(xrange("00"x, "20"x), "N", i)
    if i = 0 then leave
    brace = pos("{", text, i)
    semi = pos(";", text, i)
    if semi > 0, (brace = 0 | semi < brace), substr(text, i, 1) = "@" then do
      i = semi + 1
      iterate
    end
    if brace = 0 then leave
    prelude = strip(substr(text, i, brace - i))
    depth = 1
    j = brace + 1
    do while depth > 0
      k = text~verify("{}", "M", j)
      if k = 0 then do
        j = n + 2                     /* never closed: to the end */
        leave
      end
      if text~subchar(k) == "{" then depth = depth + 1
      else depth = depth - 1
      j = k + 1
    end
    body = substr(text, brace + 1, j - brace - 2)
    i = j
    if left(lower(prelude), 6) = "@media" then do
      if .CSSParser~mediaMatches(prelude, viewportPx) then do
        inner = .CSSParser~parseStylesheet(body, viewportPx, order)
        do r over inner
          rules~append(r)
          order = r["order"] + 1
        end
      end
      iterate
    end
    if left(prelude, 1) = "@" then iterate
    parsed = .CSSParser~parseDeclarationsWithImportant(body)
    do sel over .CSSParser~splitTop(prelude, ",")
      sel = strip(sel)
      if sel == "" then iterate
      rule = .directory~new
      rule["selector"] = sel
      rule["props"] = parsed["props"]
      rule["important"] = parsed["important"]
      rule["order"] = order
      rule["specificity"] = .CSSSelector~specificity(sel)
      rules~append(rule)
      order = order + 1
    end
  end
  return rules
::method mediaMatches class unguarded
  use strict arg prelude, viewportPx
  low = lower(prelude)
  if pos("print", low) > 0, pos("screen", low) = 0 then return 0
  p = pos("min-width", low)
  if p > 0 then do
    num = .CSSParser~numberAfter(low, p)
    if viewportPx < num then return 0
  end
  p = pos("max-width", low)
  if p > 0 then do
    num = .CSSParser~numberAfter(low, p)
    if viewportPx > num then return 0
  end
  return 1
::method numberAfter class unguarded
  use strict arg text, start
  out = ""
  started = 0
  do i = start to length(text)
    ch = substr(text, i, 1)
    if datatype(ch, "N") | ch = "." then do
      out = out || ch
      started = 1
    end
    else if started then leave
  end
  if out == "" then return 0
  if \out~datatype("N") then return 0
  return out / 1

::class CSSSelector public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
/* Split a complex selector into compounds and combinators.
   Returns array of directories: compound, combinator-to-left. */
::method parseComplex class unguarded
  use strict arg selector
  parts = .array~new
  combinator = ""
  start = 1
  i = 1
  n = length(selector)
  do while i <= n
    ch = substr(selector, i, 1)
    select
      when ch == "\" then i = i + 2
      when ch == "[" | ch == "(" then i = .CSSSelector~closing(selector, i) + 1
      when pos(ch, " >+~") > 0 then do
        if i > start then do
          parts~append(.CSSSelector~partOf(selector~substr(start, i - start), combinator))
          combinator = " "
        end
        do while i <= n, pos(substr(selector, i, 1), " >+~") > 0
          if substr(selector, i, 1) \== " " then combinator = substr(selector, i, 1)
          i = i + 1
        end
        start = i
      end
      otherwise i = i + 1
    end
  end
  if start <= n then parts~append(.CSSSelector~partOf(selector~substr(start), combinator))
  return parts
::method partOf class private unguarded
  use strict arg compound, combinator
  item = .directory~new
  item["compound"] = compound
  item["combinator"] = combinator
  return item
/* where the bracket that opens at i is closed; just past the end when it never is: CSS closes it there */
::method closing class unguarded
  use strict arg text, i
  depth = 0
  n = text~length
  do while i <= n
    ch = text~subchar(i)
    select
      when ch == "\" then i = i + 1
      when ch == '"' | ch == "'" then do
        do i = i + 1 while i <= n
          if text~subchar(i) == "\" then i = i + 1
          else if text~subchar(i) == ch then leave
        end
      end
      when ch == "[" | ch == "(" then depth = depth + 1
      when ch == "]" | ch == ")" then do
        depth = depth - 1
        if depth = 0 then return i
      end
      otherwise nop
    end
    i = i + 1
  end
  return n + 1
/* an escaped name as it is meant: sm\:hidden is sm:hidden, \31 a is 1a */
::method plain class unguarded
  use strict arg text
  if text~pos("\") = 0 then return text
  out = ""
  i = 1
  do while i <= text~length
    ch = text~subchar(i)
    i = i + 1
    if ch \== "\" then do
      out = out || ch
      iterate
    end
    hex = ""
    do while i <= text~length, hex~length < 6, text~subchar(i)~datatype("X"), text~subchar(i) \== " "
      hex = hex || text~subchar(i)
      i = i + 1
    end
    if hex \== "" then do
      out = out || .DOMUtil~utf8(hex~x2d)
      if i <= text~length then if text~subchar(i) == " " then i = i + 1
    end
    else if i <= text~length then do
      out = out || text~subchar(i)
      i = i + 1
    end
  end
  return out
/* What is wrong with a selector, or "". A page is told of it by an error: jQuery
   learns in that way which of its own it must do itself. */
::method wrongIn class unguarded
  expose wrongs
  use strict arg selector
  if \var("wrongs") then wrongs = .stringTable~new
  if wrongs~hasIndex(selector) then return wrongs[selector]
  wrong = ""
  do one over .CSSParser~splitTop(selector, ",") until wrong \== ""
    wrong = .CSSSelector~wrongInOne(one~translate("     ", "090a0d0c"x)~strip, 0)
  end
  if wrongs~items > 5000 then wrongs~empty
  wrongs[selector] = wrong
  return wrong
::method wrongInOne class private unguarded
  use strict arg one, relative
  if one == "" then return "a selector is missing"
  parts = .CSSSelector~parseComplex(one)
  if parts~items = 0 then return "there is no selector beside" one
  if parts[1]["combinator"] \== "" & \relative then return "nothing stands before" parts[1]["combinator"]
  if pos(one~right(1), ">+~") > 0 then if one~right(2)~left(1) \== "\" then return "nothing stands after" one~right(1)
  do part over parts
    c = part["compound"]
    i = 1
    n = c~length
    do while i <= n
      ch = c~subchar(i)
      select
        when ch == "*" | ch == "|" then i = i + 1
        when ch == "[" then do
          j = .CSSSelector~closing(c, i)
          if c~substr(i + 1, j - i - 1)~strip == "" | pos(c~substr(i + 1, j - i - 1)~strip~left(1), "=""'") > 0 then return "the name is missing in" c
          i = j + 1
        end
        when ch == "#" | ch == "." | ch == ":" then do
          i = i + 1
          twice = 0
          if ch == ":" & i <= n then if c~subchar(i) == ":" then do
            i = i + 1
            twice = 1
          end
          name = .CSSSelector~readName(c, i)
          if name == "" then return "a name is missing after" ch
          if ch == "." & c~subchar(i)~datatype("W") then return "a class name cannot begin with a digit here:" name
          if ch == "#" & c~subchar(i)~datatype("W") then return "a name cannot begin with a digit here:" name
          i = i + name~length
          arg = .nil
          if i <= n then if c~subchar(i) == "(" then do
            j = .CSSSelector~closing(c, i)
            arg = c~substr(i + 1, j - i - 1)~strip
            i = j + 1
          end
          if ch == ":" & \twice then do
            name = name~lower
            if name~left(1) \== "-" & wordpos(name, .CSSSelector~ALLPSEUDO) = 0 then return ":" || name "is not known"
            if wordpos(name, "not is where has matches") > 0 then do
              if arg~identityHash == .nil~identityHash then return ":" || name "needs a selector"
              if name == "not" | name == "has" then do a over .CSSParser~splitTop(arg, ",")
                inner = .CSSSelector~wrongInOne(a~strip, name == "has")
                if inner \== "" then return inner
              end
            end
          end
        end
        otherwise do
          name = .CSSSelector~readName(c, i)
          if name == "" then return "this cannot be read:" c~substr(i)
          if i > 1 then if c~subchar(i - 1) \== "|" then return "this cannot be read:" c~substr(i)
          if name~left(1)~datatype("W") then return "a name cannot begin with a digit:" name
          i = i + name~length
        end
      end
    end
  end
  return ""
::method specificity class unguarded
  use strict arg selector
  a = 0
  b = 0
  c = 0
  i = 1
  n = length(selector)
  do while i <= n
    ch = substr(selector, i, 1)
    if ch = "#" then do
      a = a + 1
      i = .CSSSelector~skipName(selector, i + 1)
    end
    else if ch = "." then do
      b = b + 1
      i = .CSSSelector~skipName(selector, i + 1)
    end
    else if ch = "[" then do
      b = b + 1
      i = .CSSSelector~closing(selector, i) + 1
    end
    else if ch = ":" then do
      if substr(selector, i + 1, 1) = ":" then do
        c = c + 1
        i = .CSSSelector~skipName(selector, i + 2)
      end
      else do
        name = lower(.CSSSelector~readName(selector, i + 1))
        i = .CSSSelector~skipName(selector, i + 1)
        list = wordpos(name, "not is where has matches") > 0         /* they count as what is in them */
        if \list then b = b + 1
        if i <= n, substr(selector, i, 1) = "(" then do
          j = .CSSSelector~closing(selector, i)
          if list & name \== "where" then do
            most = 0
            do one over .CSSParser~splitTop(selector~substr(i + 1, max(0, j - i - 1)), ",")
              most = max(most, .CSSSelector~specificity(one))
            end
            a = a + most % 1000000
            b = b + most // 1000000 % 1000
            c = c + most // 1000
          end
          i = j + 1
        end
      end
    end
    else if ch = "*" then i = i + 1
    else if .CSSSelector~skipName(selector, i) > i then do
      c = c + 1
      i = .CSSSelector~skipName(selector, i)
    end
    else i = i + 1
  end
  return a * 1000000 + b * 1000 + c
::constant NAMESIGNS (xrange("a", "z") || xrange("A", "Z") || "0123456789-_" || xrange("80"x, "ff"x))
::method skipName class unguarded
  use strict arg text, i
  do while i <= text~length
    i = text~verify(.CSSSelector~NAMESIGNS, "N", i)
    if i = 0 then return text~length + 1
    if text~subchar(i) \== "\" | i = text~length then return i
    /* an escape: one sign, or up to six digits and a blank */
    j = text~verify("0123456789abcdefABCDEF", "N", i + 1)
    if j = 0 then j = text~length + 1
    j = min(j, i + 7)
    if j = i + 1 then i = i + 2
    else if j <= text~length then i = j + (text~subchar(j) == " ")
    else i = j
  end
  return i
::method readName class unguarded
  use strict arg text, i
  start = i
  i = .CSSSelector~skipName(text, i)
  return substr(text, start, i - start)

::method matches class unguarded
  use strict arg element, selector
  do parts over .CSSSelector~parsed(selector)
    if .CSSSelector~matchPart(element, parts, parts~items) then return 1
  end
  return 0
::method parsed class unguarded
  /* the selector's alternatives, each read once */
  expose known
  use strict arg selector
  if \var("known") then known = .stringTable~new
  if known~hasIndex(selector) then return known[selector]
  out = .array~new
  do sel over .CSSParser~splitTop(selector, ",")
    sel = strip(sel~translate("    ", "090a0d0c"x))
    if sel == "" then iterate
    parts = .CSSSelector~parseComplex(sel)
    if parts~items = 0 then iterate
    needs = .array~new                 /* what must be on the page at all */
    do part over parts
      tests = .CSSSelector~compile(part["compound"])
      part["tests"] = tests
      if tests == .nil then needs = .nil
      else if needs \== .nil then do t over tests
        if t[1] == "." | t[1] == "#" then needs~append(t[1] || t[2])
        else if t[1] == "T" then needs~append(t[2])
      end
    end
    parts[1]["needs"] = needs
    out~append(parts)
  end
  if known~items > 20000 then known~empty
  known[selector] = out
  return out
::method keyOf class unguarded
  /* what an element must have for this compound to fit: #id, .class, a tag
     name or * ; "" when it can never fit */
  use strict arg tests
  if tests == .nil then return ""
  key = "*"
  do t over tests
    select
      when t[1] == "#" then return "#" || t[2]
      when t[1] == "." then if key~left(1) \== "." then key = "." || t[2]
      when t[1] == "T" then if key == "*" then key = t[2]
      otherwise nop
    end
  end
  return key
::method matchPart class unguarded
  use strict arg element, parts, idx
  if element~identityHash == .nil~identityHash then return 0
  if element~nodeType \= 1 then return 0
  if \.CSSSelector~fits(element, parts[idx]["tests"]) then return 0
  if idx = 1 then return 1
  combinator = parts[idx]["combinator"]
  if combinator = ">" then do
    parent = .CSSSelector~above1(element)
    if parent~identityHash == .nil~identityHash then return 0
    return .CSSSelector~matchPart(parent, parts, idx - 1)
  end
  if combinator = "+" then do
    sib = .CSSSelector~previousElementSibling(element)
    if sib~identityHash == .nil~identityHash then return 0
    return .CSSSelector~matchPart(sib, parts, idx - 1)
  end
  if combinator = "~" then do
    sib = .CSSSelector~previousElementSibling(element)
    do while sib~identityHash \== .nil~identityHash
      if .CSSSelector~matchPart(sib, parts, idx - 1) then return 1
      sib = .CSSSelector~previousElementSibling(sib)
    end
    return 0
  end
  /* descendant */
  parent = .CSSSelector~above1(element)
  do while parent~identityHash \== .nil~identityHash
    if parent~nodeType = 1, .CSSSelector~matchPart(parent, parts, idx - 1) then return 1
    parent = .CSSSelector~above1(parent)
  end
  return 0
/* The rules of a shadow tree see its host, as :host and as nothing else, and
   nothing above it. host: the element whose shadow's rules are compared now, or .nil */
::method within class unguarded
  expose host
  use strict arg new
  old = .nil
  if var("host") then old = host
  host = new
  return old
::method above1 class private unguarded
  expose host
  use strict arg element
  if \var("host") then return element~parentNode
  if host~identityHash == .nil~identityHash then return element~parentNode
  if element~identityHash == host~identityHash then return .nil
  parent = element~parentNode
  if parent~identityHash \== .nil~identityHash then if parent~nodeType = 11 then return parent~shadowHost
  return parent
::method isHost class private unguarded
  expose host
  use strict arg element
  if \var("host") then return 0
  return host~identityHash \== .nil~identityHash & host~identityHash == element~identityHash
::method previousElementSibling class unguarded
  use strict arg element
  if .CSSSelector~stylingNow then do
    sibs = .CSSSelector~elementSiblings(element)
    i = .CSSSelector~placeOf(element, sibs)
    if i <= 1 then return .nil
    return sibs[i - 1]
  end
  sib = element~previousSiblingNode
  do while sib~identityHash \== .nil~identityHash, sib~nodeType \= 1
    sib = sib~previousSiblingNode
  end
  return sib
/* while a page is styled it does not change, so brothers are counted once */
::method styling class unguarded
  expose brothers places
  use strict arg on
  if on then do
    brothers = .identityTable~new
    places = .identityTable~new
  end
  else drop brothers places
::method stylingNow class unguarded
  expose places
  return var("places")
::method placeOf class unguarded
  expose places
  use strict arg element, sibs
  if \var("places") then return .DOMUtil~indexOf(sibs, element)
  if \places~hasIndex(element) then do i = 1 to sibs~items
    places[sibs[i]] = i
  end
  return places[element]
::method elementSiblings class unguarded
  expose brothers
  use strict arg element
  parent = element~parentNode
  known = var("brothers") & parent~identityHash \== .nil~identityHash
  if known then if brothers~hasIndex(parent) then return brothers[parent]
  out = .CSSSelector~findSiblings(element)
  if known then brothers[parent] = out
  return out
::method findSiblings class private unguarded
  use strict arg element
  out = .array~new
  parent = element~parentNode
  if parent~identityHash == .nil~identityHash then do
    out~append(element)
    return out
  end
  do c over parent~childNodesList
    if c~nodeType = 1 then out~append(c)
  end
  return out
::method compile class unguarded
  /* a compound as tests: kind, name, argument; .nil when it can never fit */
  use strict arg compound
  tests = .array~new
  i = 1
  n = length(compound)
  do while i <= n
    ch = compound~subchar(i)
    select
      when ch == "*" then i = i + 1
      when ch == "#" | ch == "." then do
        name = .CSSSelector~readName(compound, i + 1)
        if name == "" then return .nil
        tests~append(.array~of(ch, .CSSSelector~plain(name), ""))
        i = i + 1 + length(name)
      end
      when ch == "[" then do
        j = .CSSSelector~closing(compound, i)
        tests~append(.CSSSelector~attributeTest(strip(substr(compound, i + 1, j - i - 1))))
        i = j + 1
      end
      when ch == ":" then do
        if compound~substr(i + 1, 1) == ":" then return .nil
        name = lower(.CSSSelector~readName(compound, i + 1))
        i = i + 1 + length(name)
        arg = ""
        if i <= n then if compound~subchar(i) == "(" then do
          j = .CSSSelector~closing(compound, i)
          arg = strip(substr(compound, i + 1, j - i - 1))
          i = j + 1
        end
        if wordpos(name, .CSSSelector~KNOWNPSEUDO) = 0 then return .nil     /* :hover, :before: never here */
        tests~append(.array~of(":", name, arg))
      end
      otherwise do
        name = .CSSSelector~readName(compound, i)
        if name == "" then i = i + 1
        else do
          tests~append(.array~of("T", lower(.CSSSelector~plain(name)), ""))
          i = i + length(name)
        end
      end
    end
  end
  return tests
::method matchCompound class unguarded
  expose compounds
  use strict arg element, compound
  if \var("compounds") then compounds = .stringTable~new
  if \compounds~hasIndex(compound) then do
    if compounds~items > 2000 then compounds~empty
    compounds[compound] = .array~of(.CSSSelector~compile(compound))
  end
  return .CSSSelector~fits(element, compounds[compound][1])
/* What must stand above an element for this selector to fit: tags, .classes and
   #ids of the parts that are joined to it by a blank or > only. */
::method above class unguarded
  use strict arg parts
  out = .array~new
  do i = parts~items to 2 by -1
    if parts[i]["combinator"] == "+" | parts[i]["combinator"] == "~" then leave
    tests = parts[i - 1]["tests"]
    if tests == .nil then leave
    do t over tests
      if t[1] == "T" then out~append(t[2])
      else if t[1] == "." | t[1] == "#" then out~append(t[1] || t[2])
    end
  end
  return out
::method fits class unguarded
  use strict arg element, tests
  if tests == .nil then return 0
  if .CSSSelector~isHost(element) then do      /* only a compound with :host in it can mean the host */
    named = 0
    do t over tests
      if t[1] == ":" then if t[2]~left(4) == "host" then named = 1
    end
    if \named then return 0
  end
  do t over tests
    select
      when t[1] == "." then if wordpos(t[2], element~classText) = 0 then return 0
      when t[1] == "T" then if element~tagNameValue \== t[2] then return 0
      when t[1] == "#" then if element~getAttributeValue("id") \== t[2] then return 0
      when t[1] == "[" then if \.CSSSelector~matchAttribute(element, t[2], t[3]) then return 0
      otherwise if \.CSSSelector~matchPseudo(element, t[2], t[3]) then return 0
    end
  end
  return 1
::method attributeTest class private unguarded
  /* name="value" i : kind, name, .nil or sign, value and whether case counts */
  use strict arg inner
  p = pos("=", inner)
  if p = 0 then do
    name = inner
    how = .nil
  end
  else do
    sign = "="
    name = left(inner, p - 1)
    if p > 1 then if pos(substr(inner, p - 1, 1), "~|^$*") > 0 then do
      sign = substr(inner, p - 1, 1)
      name = left(inner, p - 2)
    end
    value = strip(substr(inner, p + 1))
    q = value~left(1)
    if q == '"' | q == "'" then do
      do j = 2 while j <= value~length
        if value~subchar(j) == "\" then j = j + 1
        else if value~subchar(j) == q then leave
      end
      flag = value~substr(j + 1)~strip~lower
      value = value~substr(2, max(0, j - 2))
    end
    else parse var value value flag
    how = .array~of(sign, .CSSSelector~plain(value), flag~strip~lower == "i")
  end
  name = name~strip
  if name~pos("|") > 0 then name = name~substr(name~lastPos("|") + 1)
  name = lower(.CSSSelector~plain(name))
  if how~identityHash \== .nil~identityHash then do
    if name == "type" then how[3] = 1                 /* HTML says so */
    if how[3] then how[2] = lower(how[2])
  end
  return .array~of("[", name, how)
::method matchAttribute class unguarded
  use strict arg element, name, how
  if \element~hasAttributeValue(name) then return 0
  if how~identityHash == .nil~identityHash then return 1
  actual = element~getAttributeValue(name)
  value = how[2]
  if how[3] then actual = lower(actual)
  op = how[1]
  select
    when op == "=" then return actual == value
    when op == "|" then return actual == value | left(actual, length(value) + 1) == value || "-"
    when value == "" then return 0
    when op == "~" then return .DOMUtil~indexOf(.DOMUtil~splitWords(actual), value) > 0
    when op == "^" then return left(actual, length(value)) == value
    when op == "$" then return right(actual, length(value)) == value
    otherwise return pos(value, actual) > 0
  end
::constant KNOWNPSEUDO "indeterminate default placeholder-shown valid invalid host host-context first-child last-child only-child nth-child nth-last-child first-of-type last-of-type only-of-type nth-of-type nth-last-of-type empty root scope not is where matches has checked disabled enabled required optional read-only read-write any-link link focus focus-within defined"
/* the others that a page may name: nothing here is ever in that state */
::constant OTHERPSEUDO "hover active visited target target-within focus-visible autofill user-valid user-invalid in-range out-of-range lang dir fullscreen modal popover-open open playing paused muted seeking buffering stalled picture-in-picture state current past future blank local-link before after first-line first-letter active-view-transition host-context has-slotted xr-overlay"
::constant ALLPSEUDO (.CSSSelector~KNOWNPSEUDO .CSSSelector~OTHERPSEUDO)
::method matchPseudo class unguarded
  use strict arg element, name, arg
  if wordpos(name, "first-of-type last-of-type only-of-type nth-of-type nth-last-of-type") > 0 then do
    idx = 0
    all = 0
    do s over .CSSSelector~elementSiblings(element)
      if s~tagNameValue \== element~tagNameValue then iterate
      all = all + 1
      if s~identityHash == element~identityHash then idx = all
    end
    select
      when name == "first-of-type" then return idx = 1
      when name == "last-of-type" then return idx = all
      when name == "only-of-type" then return all = 1
      when name == "nth-of-type" then return .CSSSelector~nthMatches(arg, idx)
      otherwise return .CSSSelector~nthMatches(arg, all - idx + 1)
    end
  end
  if name == "nth-child" | name == "nth-last-child" then if arg~wordpos("of") > 0 then do     /* 2n+1 of .shown */
    parse var arg arg " of " fit
    if \.CSSSelector~matches(element, fit~strip) then return 0
    idx = 0
    all = 0
    do s over .CSSSelector~elementSiblings(element)
      if \.CSSSelector~matches(s, fit~strip) then iterate
      all = all + 1
      if s~identityHash == element~identityHash then idx = all
    end
    if name == "nth-last-child" then idx = all - idx + 1
    return .CSSSelector~nthMatches(arg, idx)
  end
  if wordpos(name, "first-child last-child only-child nth-child nth-last-child") > 0 then do
    sibs = .CSSSelector~elementSiblings(element)
    idx = .CSSSelector~placeOf(element, sibs)
  end
  select
    when name = "host" | name = "host-context" then return .CSSSelector~matchHost(element, name, arg)
    when name = "first-child" then return idx = 1
    when name = "last-child" then return idx = sibs~items
    when name = "only-child" then return sibs~items = 1
    when name = "nth-child" then return .CSSSelector~nthMatches(arg, idx)
    when name = "nth-last-child" then return .CSSSelector~nthMatches(arg, sibs~items - idx + 1)
    when name = "empty" then do
      do n over element~childNodesList
        if n~nodeType = 1 then return 0
        if n~nodeType = 3 then if n~dataValue \== "" then return 0
      end
      return 1
    end
    when name = "root" then return element~tagNameValue = "html"
    when name = "scope" then return .CSSSelector~isScope(element)
    when name = "not" then return \.CSSSelector~matches(element, arg)
    when name = "is" | name = "where" | name = "matches" then return .CSSSelector~matches(element, arg)
    when name = "has" then return .CSSSelector~holds(element, arg)
    when name = "checked" then return wordpos(element~tagNameValue, "input option") > 0 & element~isOn
    when name = "disabled" | name = "enabled" then do
      if wordpos(element~tagNameValue, "button input select textarea option optgroup fieldset") = 0 then return 0
      return .DOMFieldValue~isDisabled(element) = (name = "disabled")
    end
    when name = "required" | name = "optional" then do
      if wordpos(element~tagNameValue, "input select textarea") = 0 then return 0
      return element~hasAttributeValue("required") = (name = "required")
    end
    when name = "read-only" | name = "read-write" then do
      writes = element~tagNameValue == "textarea"
      if element~tagNameValue == "input" then ,
        writes = wordpos(lower(element~getAttributeValue("type")), "hidden submit image reset button checkbox radio range color file") = 0
      if writes then writes = \element~hasAttributeValue("readonly") & \.DOMFieldValue~isDisabled(element)
      else if element~hasAttributeValue("contenteditable") then writes = lower(element~getAttributeValue("contenteditable")) \== "false"
      return writes = (name = "read-write")
    end
    when wordpos(name, "valid invalid placeholder-shown indeterminate default") > 0 then return .DOMFieldValue~fits(element, name)
    when name = "focus" | name = "focus-within" then do
      doc = element~ownerDocument
      if doc~identityHash == .nil~identityHash then return 0
      now = doc~focused
      if now~identityHash == .nil~identityHash then return 0
      if name = "focus" then return now~identityHash == element~identityHash
      return element~contains(now)
    end
    when name = "defined" then return element~tagNameValue~pos("-") = 0 | element~isDefined
    when name = "link" | name = "any-link" then return wordpos(element~tagNameValue, "a area") > 0 & element~hasAttributeValue("href")
    otherwise return 0
  end
/* :scope is the element that was asked (querySelectorAll, :has); in a style sheet the root */
::method withScope class unguarded
  expose scope
  use strict arg new
  old = .nil
  if var("scope") then old = scope
  scope = new
  return old
::method isScope class private unguarded
  expose scope
  use strict arg element
  if var("scope") then if scope~identityHash \== .nil~identityHash then return scope~identityHash == element~identityHash
  return element~tagNameValue == "html"
/* :has(> img, .x) : is there one below it, or behind it, that fits */
::method holds class private unguarded
  use strict arg element, arg
  before = .CSSSelector~withScope(element)
  signal on any name failed
  found = 0
  do one over .CSSParser~splitTop(arg, ",") until found
    one = one~strip
    if one == "" then iterate
    places = element~descendants
    if one~left(1) == "+" | one~left(1) == "~" then do
      places = .array~new
      next = element~nextSiblingNode
      do while next~identityHash \== .nil~identityHash
        if next~nodeType = 1 then do
          places~append(next)
          places~appendAll(next~descendants)
        end
        next = next~nextSiblingNode
      end
    end
    do p over places
      if .CSSSelector~matches(p, ":scope" one) then do
        found = 1
        leave
      end
    end
  end
  dummy = .CSSSelector~withScope(before)
  return found
  failed:
  dummy = .CSSSelector~withScope(before)
  raise propagate
/* what stands in the brackets is compared with the host as the page sees it */
::method matchHost class private unguarded
  use strict arg element, name, arg
  if \.CSSSelector~isHost(element) then return 0
  if name == "host" & arg == "" then return 1
  me = .CSSSelector~within(.nil)
  signal on any name failed
  found = 0
  node = element
  do until found | name == "host" | node~identityHash == .nil~identityHash
    if node~nodeType = 1 then do one over .CSSParser~splitTop(arg, ",")
      if .CSSSelector~matchCompound(node, one~strip) then found = 1
    end
    node = node~outerParent
  end
  dummy = .CSSSelector~within(me)
  return found
  failed:
  dummy = .CSSSelector~within(me)
  raise propagate
::method nthMatches class unguarded
  use strict arg arg, idx
  a = lower(strip(arg))
  if a = "odd" then return idx // 2 = 1
  if a = "even" then return idx // 2 = 0
  if datatype(a, "W") then return idx = a
  p = pos("n", a)
  if p = 0 then return 0
  coeff = strip(left(a, p - 1))
  rest = strip(substr(a, p + 1))
  if coeff = "" | coeff = "+" then coeff = 1
  else if coeff = "-" then coeff = -1
  else if \coeff~datatype("W") then return 0
  offset = 0
  if rest \== "" then offset = rest~space(0)
  if \offset~datatype("W") then return 0
  if coeff = 0 then return idx = offset
  diff = idx - offset
  if coeff > 0, diff < 0 then return 0
  if coeff < 0, diff > 0 then return 0
  return diff // coeff = 0

::class CSSRuleIndex public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
/* The rules of a page, found by what the last part of a selector asks for:
   an element is compared with the rules it could meet, not with all. */
::method init unguarded
  expose buckets ofHost ofSlotted
  use strict arg rules
  buckets = .stringTable~new
  ofHost = .array~new
  ofSlotted = .array~new
  do rule over rules
    p = rule["selector"]~pos("::slotted(")
    if p > 0 then do
      /* slot[name=x]::slotted(.y): which slot, and what stands in it */
      slot = rule["selector"]~left(p - 1)
      if slot == "" then slot = "slot"
      else if slot~right(1)~verify(" >", "M") > 0 then slot = slot || "slot"
      parse value rule["selector"]~substr(p + 10) with what
      if what~right(1) == ")" then ofSlotted~append(.array~of(.CSSSelector~parsed(slot), rule, what~left(what~length - 1)~strip))
      iterate
    end
    do parts over .CSSSelector~parsed(rule["selector"])
      if parts[parts~items]["compound"]~pos(":host") > 0 then do
        ofHost~append(.array~of(parts, rule))
        iterate
      end
      key = .CSSSelector~keyOf(parts[parts~items]["tests"])
      if key == "" then iterate
      if parts[1]["needs"] == .nil then iterate              /* can never fit */
      if \buckets~hasIndex(key) then buckets[key] = .array~new
      buckets[key]~append(.array~of(parts, rule, .CSSSelector~above(parts)))
    end
  end
/* the rules of a shadow tree that say how its host looks, or what stands in its slots: an array of rules */
::method forHost unguarded
  expose ofHost
  use strict arg host
  out = .array~new
  if ofHost~items = 0 then return out
  before = .CSSSelector~within(host)
  signal on any name failed
  do entry over ofHost
    if .CSSSelector~matchPart(host, entry[1], entry[1]~items) then out~append(entry[2])
  end
  dummy = .CSSSelector~within(before)
  return out
  failed:
  dummy = .CSSSelector~within(before)
  raise propagate
::method forSlotted unguarded
  expose ofSlotted
  use strict arg element, host
  out = .array~new
  if ofSlotted~items = 0 then return out
  slot = .nil
  do el over host~shadow~descendants
    if el~tagNameValue == "slot" then if el~getAttributeValue("name") == element~getAttributeValue("slot") then do
      slot = el
      leave
    end
  end
  if slot~identityHash == .nil~identityHash then return out
  before = .CSSSelector~within(.nil)
  signal on any name failed
  do entry over ofSlotted
    dummy = .CSSSelector~within(.nil)
    fits = 0
    do one over .CSSParser~splitTop(entry[3], ",")
      if .CSSSelector~matchCompound(element, one~strip) then fits = 1
    end
    if \fits then iterate
    dummy = .CSSSelector~within(host)
    do parts over entry[1]
      if .CSSSelector~matchPart(slot, parts, parts~items) then do
        out~append(entry[2])
        leave
      end
    end
  end
  dummy = .CSSSelector~within(before)
  return out
  failed:
  dummy = .CSSSelector~within(before)
  raise propagate
/* the index of what a screen of text depends on: made once, and kept with this one */
::method forDrawing unguarded
  expose drawn
  use strict arg rules
  if \var("drawn") then drawn = .CSSRuleIndex~new(.CSSCascade~forDrawing(rules))
  return drawn
/* The index with only the rules that this page can meet: a site's style
   sheets are mostly about things that are on its other pages. */
::method forPage unguarded
  expose buckets
  use strict arg root
  there = .stringTable~new
  .CSSRuleIndex~note(root, there)
  small = .stringTable~new
  do key over buckets~allIndexes
    if key \== "*" then if \there~hasIndex(key) then iterate
    kept = .array~new
    do entry over buckets[key]
      do need over entry[1][1]["needs"]
        if \there~hasIndex(need) then iterate entry
      end
      kept~append(entry)
    end
    if kept~items > 0 then small[key] = kept
  end
  return .CSSRuleIndex~new(.array~new)~~setBuckets(small)
::method setBuckets unguarded
  expose buckets
  use strict arg buckets
::method note class unguarded
  use strict arg element, there
  there[element~tagNameValue] = 1
  id = element~getAttributeValue("id")
  if id \== "" then there["#" || id] = 1
  do c over element~classListObject~tokens
    there["." || c] = 1
  end
  do c over element~childNodesList
    if c~nodeType = 1 then .CSSRuleIndex~note(c, there)
  end
::method candidates unguarded
  expose buckets
  use strict arg element
  out = .array~new
  keys = .array~of("*", element~tagNameValue)
  id = element~getAttributeValue("id")
  if id \== "" then keys~append("#" || id)
  do c over element~classListObject~tokens
    keys~append("." || c)
  end
  do k over keys
    if buckets~hasIndex(k) then out~appendAll(buckets[k])
  end
  return out

::class StyleSets public
/* The rules and the index of the last pages' style sheets. The pages of one site
   mostly have the same sheets and the same blocks in the page (Tom Dyer, 24 Dec
   2026). They are found by their whole text, never by their address. Nothing
   writes into rules or an index once they are here. */
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::constant MOST 6
::constant LARGEST 4000000            /* characters of one page's sheets */
::method find class
  expose sets
  use strict arg sources, width, prepared
  if \var("sets") then return .nil
  do n = 1 to sets~items
    s = sets[n]
    if s["width"] \= width | s["prepared"] \= prepared then iterate
    if s["sources"]~items \= sources~items then iterate
    do i = 1 to sources~items
      if s["sources"][i] \== sources[i] then iterate n
    end
    sets~delete(n)
    sets~append(s)
    return .array~of(s["rules"], s["index"])
  end
  return .nil
::method keep class
  expose sets
  use strict arg sources, width, prepared, rules, index
  if \var("sets") then sets = .array~new
  size = 0
  do t over sources; size = size + t~length; end
  if size > self~LARGEST then return
  s = .directory~new
  s["sources"] = sources
  s["width"] = width
  s["prepared"] = prepared
  s["rules"] = rules
  s["index"] = index
  sets~append(s)
  if sets~items > self~MOST then sets~delete(1)

::class CSSCascade public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method uaDefaults class unguarded
  use strict arg tag
  d = .directory~new
  blockTags = "html body div p h1 h2 h3 h4 h5 h6 ul ol li table thead tbody tr " || ,
    "section article header footer nav main aside figure figcaption blockquote " || ,
    "pre form fieldset address hr dl dt dd"
  if wordpos(tag, blockTags) > 0 then d["display"] = "block"
  else d["display"] = "inline"
  if wordpos(tag, "head title meta link style script base noscript template") > 0 then ,
    d["display"] = "none"
  if tag = "li" then d["display"] = "list-item"
  if tag = "td" | tag = "th" then d["display"] = "table-cell"
  if tag = "h1" | tag = "h2" | tag = "h3" then d["font-weight"] = "bold"
  if tag = "b" | tag = "strong" then d["font-weight"] = "bold"
  if tag = "i" | tag = "em" then d["font-style"] = "italic"
  if tag = "a" then do
    d["color"] = "blue"
    d["text-decoration"] = "underline"
  end
  if tag = "body" then d["margin"] = "8px"
  if wordpos(tag, "p h1 h2 h3 h4 h5 h6 ul ol blockquote pre") > 0 then d["margin"] = "1em 0"
  if tag = "ul" | tag = "ol" then d["padding-left"] = "2em"
  return d
/* only the rules, and of them only the properties, that a screen of text depends on */
::constant DRAWN "display visibility position width height overflow margin padding border background flex gap white text color font"
::method forDrawing class unguarded
  use strict arg rules
  out = .array~new
  cut = .identityTable~new                 /* one set of properties serves many selectors */
  do rule over rules
    props = rule["props"]
    if \cut~hasIndex(props) then do
      few = .directory~new
      do k over props~allIndexes
        if k~left(2) == "--" then few[k] = props[k]
        else if wordpos(k~translate(" ", "-")~word(1), .CSSCascade~DRAWN) > 0 then if wordpos(k, "font-family font-size text-shadow") = 0 then few[k] = props[k]
      end
      cut[props] = few
    end
    if cut[props]~items = 0 then iterate
    rule = rule~copy                       /* the full one stays as it is */
    rule["props"] = cut[props]
    out~append(rule)
  end
  return out
::method inheritedProperties class unguarded
  return .array~of("color", "font-family", "font-size", "font-style", ,
    "font-weight", "line-height", "text-align", "visibility", ,
    "list-style-type", "white-space")
::method compute class unguarded
  use strict arg element, rules, parentComputed = .nil, standing = .nil
  numeric digits 20                    /* scores have more than nine digits */
  if rules~isA(.Array) then rules = .CSSRuleIndex~new(rules)
  /* score per property: tier, specificity, order packed for comparison */
  best = .directory~new
  bestScore = .directory~new
  ua = .CSSCascade~uaDefaults(element~tagNameValue)
  if element~tagNameValue == "noscript" then do
    doc = element~ownerDocument
    if doc~identityHash \== .nil~identityHash then if \doc~scripting then ua["display"] = "block"
  end
  do k over ua~allIndexes
    best[k] = ua[k]
    bestScore[k] = 0
  end
  /* what its own shadow tree says of it (:host), and the one it stands in the slots of (::slotted):
     weaker than every rule from outside, but with !important stronger */
  own = .nil
  if element~shadow~identityHash \== .nil~identityHash then if element~shadowRules~identityHash \== .nil~identityHash then ,
    own = element~shadowRules~forHost(element)
  around = element~parentNode
  if around~identityHash \== .nil~identityHash then if around~nodeType = 1 then if around~shadow~identityHash \== .nil~identityHash then ,
    if around~shadowRules~identityHash \== .nil~identityHash then do
      slotted = around~shadowRules~forSlotted(element, around)
      if own~identityHash == .nil~identityHash then own = slotted
      else own = own~union(slotted)
    end
  if own~identityHash \== .nil~identityHash then do rule over own
    do k over rule["props"]~allIndexes
      score = 1 + rule["specificity"] * 10000 + rule["order"]
      if rule["important"]~hasIndex(k) then score = score + 5 * 1000000000000
      if \bestScore~hasIndex(k) | score >= bestScore[k] then do
        best[k] = rule["props"][k]
        bestScore[k] = score
      end
    end
  end
  do candidate over rules~candidates(element)
    rule = candidate[2]
    if standing~identityHash \== .nil~identityHash then do need over candidate[3]
      if \standing~hasIndex(need) then iterate candidate
    end
    if .CSSSelector~matchPart(element, candidate[1], candidate[1]~items) then do
      props = rule["props"]
      do k over props~allIndexes
        tier = 1
        if rule["important"]~hasIndex(k) then tier = 3
        score = tier * 1000000000000 + rule["specificity"] * 10000 + rule["order"]
        if \bestScore~hasIndex(k) | score >= bestScore[k] then do
          best[k] = props[k]
          bestScore[k] = score
        end
      end
    end
  end
  /* its own style, from the page or from a script: an !important of a sheet is stronger, its own !important still more */
  decl = element~ownStyle
  if decl~identityHash \== .nil~identityHash then do
    props = decl~properties
    do k over props~allIndexes
      tier = 2
      if decl~importantOnes~hasIndex(k) then tier = 4
      score = tier * 1000000000000
      if \bestScore~hasIndex(k) | score >= bestScore[k] then do
        best[k] = props[k]
        bestScore[k] = score
      end
    end
  end
  if parentComputed~identityHash \== .nil~identityHash then do
    do k over .CSSCascade~inheritedProperties
      if \best~hasIndex(k), parentComputed~hasIndex(k) then best[k] = parentComputed[k]
    end
  end
  do k over best~allIndexes
    if lower(best[k]) = "inherit", parentComputed~identityHash \== .nil~identityHash, ,
       parentComputed~hasIndex(k) then best[k] = parentComputed[k]
  end
  do k over best~allIndexes
    if best[k]~pos("var(") > 0 then best[k] = .CSSCascade~withVariables(best[k], element, best)
  end
  element~setComputed(best)
  return best
::method withVariables class unguarded
  /* var(--name, fallback): the value on this element or the nearest above */
  use strict arg value, element, best
  do 20
    p = value~pos("var(")
    if p = 0 then return value
    depth = 0
    do q = p + 3 to value~length
      c = value~subchar(q)
      if c == "(" then depth = depth + 1
      if c == ")" then depth = depth - 1
      if depth = 0 then leave
    end
    parse value value~substr(p + 4, max(0, q - p - 4)) with name "," fallback
    name = name~strip
    found = fallback~strip
    if best~hasIndex(name) then found = best[name]
    else do
      up = element~parentNode
      do while up~identityHash \== .nil~identityHash
        if up~nodeType \= 1 then leave
        c = up~computed
        if c~identityHash \== .nil~identityHash then if c~hasIndex(name) then do
          found = c[name]
          leave
        end
        up = up~parentNode
      end
    end
    value = value~left(p - 1) || found || value~substr(q + 1)
  end
  return value
::method computeTree class unguarded
  use strict arg element, rules, parentComputed = .nil
  if rules~isA(.Array) then rules = .CSSRuleIndex~new(rules)
  signal on any name done
  .CSSSelector~styling(1)
  standing = .stringTable~new
  up = element~parentNode
  do while up~identityHash \== .nil~identityHash
    if up~nodeType = 1 then .CSSCascade~note(standing, .CSSCascade~keysOf(up), 1)
    up = up~parentNode
  end
  out = .CSSCascade~styleTree(element, rules~forPage(element), parentComputed, standing)
  .CSSSelector~styling(0)
  return out
  done:
  .CSSSelector~styling(0)
  raise propagate
/* the tag, id and classes of an element, as CSSSelector~above names them */
::method keysOf class unguarded
  use strict arg element
  keys = .array~of(element~tagNameValue)
  id = element~getAttributeValue("id")
  if id \== "" then keys~append("#" || id)
  if element~classText \== "" then do c over element~classText~makeArray(" ")
    keys~append("." || c)
  end
  return keys
::method note class unguarded
  use strict arg standing, keys, step
  do k over keys
    n = step
    if standing~hasIndex(k) then n = n + standing[k]
    if n > 0 then standing[k] = n
    else standing~remove(k)
  end
::method styleTree class unguarded
  use strict arg element, rules, parentComputed, standing
  computed = .CSSCascade~compute(element, rules, parentComputed, standing)
  keys = .nil
  do c over element~childNodesList
    if c~nodeType = 1 then do
      if keys~identityHash == .nil~identityHash then do
        keys = .CSSCascade~keysOf(element)
        .CSSCascade~note(standing, keys, 1)
      end
      .CSSCascade~styleTree(c, rules, computed, standing)
    end
  end
  if keys~identityHash \== .nil~identityHash then .CSSCascade~note(standing, keys, -1)
  return computed


/* Rexxmas Browser - HTML parser and serializer, in ooRexx.
   Architecture/invitation Tom Dyer; code Muse (Meta Muse), 22 Dec 2026.
   A forgiving little parser: void elements, raw-text style/script,
   implied html/head/body, auto-closing p/li/td/tr/option, entities.
   It is not the HTML5 tree-construction algorithm and does not claim
   to be: no foster parenting, no adoption agency, no active
   formatting reconstruction. Well-formed-ish pages parse correctly. */

::class HTMLParser public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
/* <x-menu><template shadowrootmode="open">...: what the template holds is what
   is drawn of x-menu. Answers the hosts, the outer ones first. */
::method attachShadows class unguarded
  use strict arg top
  hosts = .array~new
  do el over top~descendants~copy
    if el~tagNameValue \== "template" then iterate
    host = el~parentNode
    if host~identityHash == .nil~identityHash then iterate                 /* done, inside another */
    inside = el~contentNode
    if el~hasAttributeValue("shadowrootmode") then if host~nodeType = 1 then if host~shadow~identityHash == .nil~identityHash then do
      host~shadow = inside                   /* the first one counts */
      inside~shadowHost = host
      host~takeOut(el)
      hosts~append(host)
      hosts~appendAll(.HTMLParser~attachShadows(inside))
    end
  end
  return hosts
::method voidTags class unguarded
  return "area base br col embed hr img input link meta param source track wbr"
::method rawTags class unguarded
  return "script style textarea title iframe noembed noframes xmp"
::method parse class unguarded
  use strict arg html
  doc = .DOMDocument~new
  nodes = .HTMLParser~parseFragment(html, doc)
  root = .nil
  after = .array~new                       /* what stands after </html> belongs to the body */
  do n over nodes
    if root~identityHash \== .nil~identityHash then after~append(n)
    else if n~nodeType = 1, n~tagNameValue = "html" then root = n
  end
  if root~identityHash == .nil~identityHash then do
    root = .DOMElement~new("html", doc)
    head = .DOMElement~new("head", doc)
    body = .DOMElement~new("body", doc)
    root~appendChildNode(head)
    root~appendChildNode(body)
    do n over nodes
      if n~nodeType = 1, wordpos(n~tagNameValue, "title meta link base style") > 0 then ,
        head~appendChildNode(n)
      else if n~nodeType = 1, n~tagNameValue = "head" then do
        do c over n~childNodesList~copy
          head~appendChildNode(c)
        end
      end
      else if n~nodeType = 1, n~tagNameValue = "body" then do
        do c over n~childNodesList~copy
          body~appendChildNode(c)
        end
        do a over n~attributesMap~allIndexes
          body~setAttributeValue(a, n~getAttributeValue(a))
        end
      end
      else body~appendChildNode(n)
    end
  end
  else do
    head = .nil
    body = .nil
    do c over root~childNodesList~copy
      if c~nodeType \= 1 then iterate
      if c~tagNameValue = "head" & head~identityHash == .nil~identityHash then head = c
      if c~tagNameValue = "body" then do
        if body~identityHash == .nil~identityHash then body = c
        else do                                          /* a second body adds to the first */
          do a over c~attributesMap~allIndexes
            if \body~hasAttributeValue(a) then body~setAttributeValue(a, c~getAttributeValue(a))
          end
          do x over c~childNodesList~copy; body~appendChildNode(x); end
          root~takeOut(c)
        end
      end
    end
    if head~identityHash == .nil~identityHash then do
      head = .DOMElement~new("head", doc)
      root~insertBefore(head, root~firstChildNode)
    end
    if body~identityHash == .nil~identityHash then do
      body = .DOMElement~new("body", doc)
      strays = .array~new
      do c over root~childNodesList
        if c~identityHash \== head~identityHash then strays~append(c)
      end
      do c over strays
        body~appendChildNode(c)
      end
      root~appendChildNode(body)
    end
    do c over after
      if c~nodeType = 1 | c~nodeType = 3 then body~appendChildNode(c)
    end
  end
  doc~appendChildNode(root)
  root~setOwnerDocument(doc)
  return doc
::method parseFragment class unguarded
  use strict arg html, owner = .nil, context = ""
  stack = .array~new
  roots = .array~new
  if html~pos("00"x) > 0 then html = html~changeStr("00"x, "")
  templates = .array~new
  again = .array~new         /* <b>1<i>2</b>3</i>: the i goes on after the b, in a second element */
  i = 1
  n = length(html)
  do label mark while i <= n
    lt = pos("<", html, i)
    if again~items > 0 then if lt \= i then .HTMLParser~openAgain(again, stack, roots, owner)
    if lt = 0 then do
      .HTMLParser~addText(substr(html, i), stack, roots, owner)
      leave
    end
    if lt > i then .HTMLParser~addText(substr(html, i, lt - i), stack, roots, owner)
    if substr(html, lt, 4) = "<!--" then do
      if substr(html, lt + 4, 1) == ">" | substr(html, lt + 4, 2) == "->" then do       /* <!--> is a whole one */
        .HTMLParser~addComment("", stack, roots, owner)
        i = pos(">", html, lt) + 1
        iterate
      end
      j = pos("-->", html, lt + 4)
      if j = 0 then leave
      .HTMLParser~addComment(substr(html, lt + 4, max(0, j - lt - 4)), stack, roots, owner)
      i = j + 3
      iterate
    end
    if substr(html, lt, 2) = "<!" | substr(html, lt, 2) = "<?" then do
      j = pos(">", html, lt)
      if j = 0 then leave
      /* <?mark> is a comment in HTML, and Lit finds its places in a template by it */
      if substr(html, lt + 1, 1) == "?" then .HTMLParser~addComment(substr(html, lt + 1, j - lt - 1), stack, roots, owner)
      else if \html~caselessMatch(lt + 2, "doctype") then .HTMLParser~addComment(substr(html, lt + 2, j - lt - 2), stack, roots, owner)
      i = j + 1
      iterate
    end
    c = substr(html, lt + 1, 1)
    if \datatype(c, "M"), c \== "/" then do             /* "1 < 2": no tag */
      .HTMLParser~addText("<", stack, roots, owner)
      i = lt + 1
      iterate
    end
    if c == "/" then do
      after = substr(html, lt + 2, 1)
      if after == ">" then do                              /* </> is nothing, </ x> a comment */
        i = lt + 3
        iterate
      end
      if \datatype(after, "M") & after \== "" then do
        j = pos(">", html, lt)
        if j = 0 then leave
        .HTMLParser~addComment(substr(html, lt + 2, j - lt - 2), stack, roots, owner)
        i = j + 1
        iterate
      end
    end
    gt = .HTMLParser~findTagEnd(html, lt)
    if gt = 0 then do
      .HTMLParser~addText(substr(html, lt), stack, roots, owner)
      leave
    end
    inside = strip(substr(html, lt + 1, gt - lt - 1))
    i = gt + 1
    if left(inside, 1) = "/" then do
      name = .HTMLParser~nameOf(substr(inside, 2))
      if name == "br" then do                              /* </br> is a <br> */
        .HTMLParser~placed(.DOMElement~new("br", owner), stack, roots)
        iterate
      end
      if .HTMLParser~isHeading(name) then do                /* </h1> ends an h2 too */
        do k = stack~items to 1 by -1
          if .HTMLParser~isHeading(stack[k]~tagNameValue) then do
            name = stack[k]~tagNameValue
            leave
          end
          if wordpos(stack[k]~tagNameValue, .HTMLParser~WALLS) > 0 then leave
        end
      end
      /* pop to matching open element, if any */
      closed = 0
      if again~items > 0 then do k = again~items to 1 by -1
        if again[k]~tagNameValue = name then do
          again~delete(k)
          iterate mark
        end
      end
      do k = stack~items to 1 by -1
        if stack[k]~tagNameValue = name then do
          if k < stack~items then if wordpos(name, .HTMLParser~FORMATTING) = 0 then do      /* <p><b>a</p>b */
            if wordpos(name, "td th tr tbody thead tfoot table caption button object template body html head svg math") = 0 then do j = k + 1 to stack~items
              if wordpos(stack[j]~tagNameValue, .HTMLParser~FORMATTING) > 0 then again~append(stack[j])
            end
          end
          else do
            cut = .array~new
            do j = k + 1 to stack~items while wordpos(stack[j]~tagNameValue, .HTMLParser~FORMATTING) > 0
              cut~append(stack[j])
            end
            if k + cut~items = stack~items then again = cut
          end
          do while stack~items >= k
            stack~delete(stack~items)
          end
          closed = 1
          leave
        end
      end
      if \closed & name = "p" then do           /* </p> alone is an empty paragraph */
        .HTMLParser~opened("p", stack, roots, owner)
        stack~delete(stack~items)
      end
      iterate
    end
    name = .HTMLParser~nameOf(inside)
    if name == "" then iterate
    if name == "form" then if .HTMLParser~findOpen("form", stack, "template") > 0 then iterate       /* no form in a form */
    if name == "a" then do                                 /* and no link in a link */
      k = .HTMLParser~findOpen("a", stack, .HTMLParser~WALLS)
      if k > 0 then do
        plain = 1
        do j = k + 1 to stack~items while plain
          plain = wordpos(stack[j]~tagNameValue, .HTMLParser~FORMATTING) > 0
        end
        if plain then do
          do j = k + 1 to stack~items
            again~append(stack[j])
          end
          do while stack~items >= k
            stack~delete(stack~items)
          end
        end
      end
    end
    if name == "button" then do
      k = .HTMLParser~findOpen("button", stack, .HTMLParser~WALLS)
      if k > 0 then do while stack~items >= k
        stack~delete(stack~items)
      end
    end
    if wordpos(name, "td th tr tbody thead tfoot caption colgroup col") > 0 then ,
      if wordpos(context, "table tbody thead tfoot tr colgroup template") = 0 then ,
        if .HTMLParser~findOpen("table", stack, "") + .HTMLParser~findOpen("template", stack, "") = 0 then iterate    /* no part of any table */
    attrs = .HTMLParser~parseAttributes(substr(inside, length(name) + 1))
    if again~items > 0 then do
      if name = "a" then do k = again~items to 1 by -1          /* a new link ends one that was left open */
        if again[k]~tagNameValue = "a" then again~delete(k)
      end
      if wordpos(name, "td th tr tbody thead tfoot table") > 0 then again = .array~new
      else .HTMLParser~openAgain(again, stack, roots, owner)
    end
    /* only in a drawing or a formula does a tag close itself: <div/> is an open div */
    selfClosing = 0
    if right(inside, 1) = "/" then do
      if name = "svg" | name = "math" then selfClosing = 1
      else do k = stack~items to 1 by -1 until selfClosing
        if wordpos(stack[k]~tagNameValue, "svg math") > 0 then selfClosing = 1
      end
    end
    /* auto-close rules */
    if wordpos(name, "td th tr tbody thead tfoot caption colgroup") > 0 then .HTMLParser~inTable(name, stack, context, roots, owner)
    else if stack~items > 0 then do
      top = stack[stack~items]~tagNameValue
      blockStarts = "p div ul ol dl table h1 h2 h3 h4 h5 h6 section article aside main header footer nav blockquote pre form hr fieldset figure figcaption address details summary menu center dialog hgroup search li dd dt"
      if top = "p", wordpos(name, blockStarts) > 0 then do
        stack~delete(stack~items)
        top = ""
        if stack~items > 0 then top = stack[stack~items]~tagNameValue
      end
      if .HTMLParser~isHeading(name) then if .HTMLParser~isHeading(top) then stack~delete(stack~items)
      if name == "col" then do
        k = .HTMLParser~findOpen("table", stack, "template")
        if k > 0 then if top \== "colgroup" then do
          do while stack~items > k
            stack~delete(stack~items)
          end
          .HTMLParser~opened("colgroup", stack, roots, owner)
        end
      end
      if name = "li" then .HTMLParser~closeBefore("li", "ul ol menu", stack)
      else if name = "dd" | name = "dt" then .HTMLParser~closeBefore("dd dt", "dl", stack)
      else if top = "option", name = "option" | name = "optgroup" then do
        stack~delete(stack~items)
        if name = "optgroup" & stack~items > 0 then if stack[stack~items]~tagNameValue = "optgroup" then stack~delete(stack~items)
      end
      else if top = "head", name = "body" then stack~delete(stack~items)
    end
    el = .DOMElement~new(name, owner)
    do a over attrs~allIndexes
      el~setAttributeValue(a, attrs[a])
    end
    if name == "template" then templates~append(el)
    if stack~items = 0 then roots~append(el)
    else if wordpos(name, "caption colgroup col tbody thead tfoot tr td th style script template form") > 0 then stack~lastItem~appendChildNode(el)
    else if name == "input" & lower(attrs["type"]) == "hidden" then stack~lastItem~appendChildNode(el)
    else .HTMLParser~placed(el, stack, roots)
    if wordpos(name, .HTMLParser~rawTags) > 0, \selfClosing then do
      closeTag = "</" || name
      j = html~caselessPos(closeTag, i)
      if j = 0 then do
        raw = substr(html, i)
        i = n + 1
      end
      else do
        raw = substr(html, i, j - i)
        gt2 = pos(">", html, j)
        if gt2 = 0 then i = n + 1
        else i = gt2 + 1
      end
      if name = "textarea" then raw = .HTMLParser~withoutFirstLineEnd(raw)
      if name = "textarea" | name = "title" then raw = .HTMLParser~decodeEntities(raw)
      if raw \== "" then el~appendChildNode(.DOMText~new(raw, owner))
      iterate
    end
    if \selfClosing, wordpos(name, .HTMLParser~voidTags) = 0 then stack~append(el)
    if name == "pre" | name == "listing" then do
      if substr(html, i, 2) == "0d0a"x then i = i + 2
      else if substr(html, i, 1) == "0a"x then i = i + 1
    end
  end
  /* what stands in a template is no part of the page: nothing finds it there. The inner ones first */
  do k = templates~items to 1 by -1
    templates[k]~contentNode
  end
  return roots
::method isHeading class private unguarded
  use strict arg name
  return name~length = 2 & name~left(1) == "h" & name~verify("h123456") = 0 & name \== "hh"
::method findOpen class private unguarded      /* where such an element is open, unless a wall stands before it */
  use strict arg name, stack, walls
  do k = stack~items to 1 by -1
    tag = stack[k]~tagNameValue
    if tag == name then return k
    if wordpos(tag, walls) > 0 then return 0
  end
  return 0
::constant WALLS "table td th caption button object template html applet marquee"
/* What may not stand in a table stands before it: browsers show it there */
::method placed class private unguarded
  use strict arg node, stack, roots
  if stack~items = 0 then do
    roots~append(node)
    return
  end
  top = stack~lastItem
  if wordpos(top~tagNameValue, "table tbody thead tfoot tr") = 0 then do
    top~appendChildNode(node)
    return
  end
  do k = stack~items to 1 by -1 until stack[k]~tagNameValue == "table"
    if stack[k]~tagNameValue == "template" then k = 1
  end
  if k < 1 then do                               /* rows in a template */
    top~appendChildNode(node)
    return
  end
  table = stack[k]
  parent = table~parentNode
  if parent~identityHash \== .nil~identityHash then parent~insertBefore(node, table)
  else if roots~index(table) = 1 then roots~insert(node, .nil)
  else if k = 1 then roots~insert(node, roots~index(table) - 1)
  else top~appendChildNode(node)
::constant FORMATTING "a b big code em font i nobr s small strike strong tt u"
::method withoutFirstLineEnd class private unguarded
  use strict arg text
  if text~left(2) == "0d0a"x then return text~substr(3)
  if text~left(1) == "0a"x then return text~substr(2)
  return text
::method openAgain class private unguarded
  use strict arg again, stack, roots, owner
  do old over again
    el = old~cloneSelf
    if stack~items > 0 then stack~lastItem~appendChildNode(el)
    else roots~append(el)
    stack~append(el)
  end
  again~empty
/* an open li ends where the next one of its own list begins */
::method closeBefore class private unguarded
  use strict arg ends, lists, stack
  do k = stack~items to 1 by -1
    tag = stack[k]~tagNameValue
    if wordpos(tag, ends) > 0 then do
      do while stack~items >= k
        stack~delete(stack~items)
      end
      return
    end
    if wordpos(tag, lists) > 0 | wordpos(tag, "table td th template button form section article") > 0 then return
  end
/* A part of a table: what is open and may not hold it is closed, and a tbody or tr that
   was left out is put in, as the HTML standard says */
::method inTable class private unguarded
  use strict arg name, stack, context, roots, owner
  select
    when wordpos(name, "td th") > 0 then in = "tr"
    when name = "tr" then in = "tbody thead tfoot"
    otherwise in = ""
  end
  table = 0
  do k = stack~items to 1 by -1 until table > 0
    if wordpos(stack[k]~tagNameValue, "table template") > 0 then table = k
  end
  if table = 0 & wordpos(context, "table tbody thead tfoot tr") = 0 then do       /* loose ones: a piece of HTML */
    found = 0
    do k = stack~items to 1 by -1 until found
      if wordpos(stack[k]~tagNameValue, "tr tbody thead tfoot td th") > 0 then found = k
    end
    if \found then return
  end
  do while stack~items > table
    if wordpos(stack[stack~items]~tagNameValue, in "table template") > 0 then leave
    if in == "tr" then if wordpos(stack[stack~items]~tagNameValue, "tbody thead tfoot") > 0 then leave
    stack~delete(stack~items)
  end
  top = context
  if stack~items > 0 then top = stack[stack~items]~tagNameValue
  if top == "table" & in \== "" then do
    .HTMLParser~opened("tbody", stack, roots, owner)
    top = "tbody"
  end
  if in == "tr" & wordpos(top, "tbody thead tfoot") > 0 then .HTMLParser~opened("tr", stack, roots, owner)
::method opened class private unguarded
  use strict arg name, stack, roots, owner
  el = .DOMElement~new(name, owner)
  last = .nil
  if stack~items = 0 & roots~items > 0 then last = roots~lastItem
  if last~isA(.DOMElement) then if last~tagNameValue == name & name \== "p" then el = last    /* it is open still */
  if stack~items > 0 then stack[stack~items]~appendChildNode(el)
  else if el~identityHash \== last~identityHash then roots~append(el)
  stack~append(el)
::method addComment class unguarded
  use strict arg text, stack, roots, owner
  c = .DOMComment~new(text, owner)
  if stack~items > 0 then stack~lastItem~appendChildNode(c)
  else roots~append(c)
::method addText class unguarded
  use strict arg text, stack, roots, owner
  if text == "" then return .nil
  node = .DOMText~new(.HTMLParser~decodeEntities(text), owner)
  if stack~items > 0 then if wordpos(stack~lastItem~tagNameValue, "table tbody thead tfoot tr") > 0 then if text~verify("20090a0c0d"x) > 0 then do
    .HTMLParser~placed(node, stack, roots)
    return node
  end
  if stack~items > 0 then stack[stack~items]~appendChildNode(node)
  else roots~append(node)
  return node
::method findTagEnd class unguarded
  /* the > that ends the tag. A quote opens a value only straight after =, as
     in HTML's own rules: class="thread ""> ends there. */
  use strict arg html, lt
  i = html~verify("""'>", "M", lt + 1)
  do while i > 0
    ch = html~subchar(i)
    if ch == ">" then return i
    k = i - 1
    do while k > lt
      if html~subchar(k) >> " " then leave
      k = k - 1
    end
    if html~subchar(k) == "=" then do
      i = html~pos(ch, i + 1)
      if i = 0 then return 0
    end
    i = html~verify("""'>", "M", i + 1)
  end
  return 0
/* a tag's name, up to white space or a slash */
::method nameOf class unguarded
  use strict arg text
  e = text~verify("20090a0c0d"x || "/", "M")
  if e > 0 then text = text~left(e - 1)
  return text~lower
::method parseAttributes class unguarded
  use strict arg text
  white = "20090a0c0d"x
  attrs = .NamesInOrder~new
  n = text~length
  i = text~verify(white || "/")
  do while i > 0
    e = text~verify(white || "/=", "M", i + 1)          /* a name may begin with = */
    if e = 0 then e = n + 1
    name = text~substr(i, e - i)~lower
    i = text~verify(white, , e)
    value = ""
    if i > 0 then if text~subchar(i) == "=" then do
      i = text~verify(white, , i + 1)
      if i > 0 then do
        quote = text~subchar(i)
        if quote == '"' | quote == "'" then do
          e = text~pos(quote, i + 1)
          if e = 0 then e = n + 1
          value = text~substr(i + 1, e - i - 1)
          e = e + 1
        end
        else do
          e = text~verify(white, "M", i)
          if e = 0 then e = n + 1
          value = text~substr(i, e - i)
        end
        i = e
      end
    end
    if \attrs~hasIndex(name) then attrs[name] = .HTMLParser~decodeEntities(value, 1)   /* the first one counts */
    if i = 0 | i > n then leave
    i = text~verify(white || "/", , i)
  end
  return attrs
::method decodeEntities class unguarded
  /* in an attribute &copy=1 and &copyright are left alone: addresses hold such */
  use strict arg text, inAttribute = 0
  amp = text~pos("&")
  if amp = 0 then return text
  out = .MutableBuffer~new
  i = 1
  do while amp > 0
    out~append(text~substr(i, amp - i))
    i = amp + 1
    next = text~substr(i, 1)
    got = ""
    if next == "#" then do
      hex = text~substr(i + 1, 1)~upper == "X"
      from = i + 1 + hex
      if hex then e = text~verify("0123456789abcdefABCDEF", , from)
      else e = text~verify("0123456789", , from)
      if e = 0 then e = max(from, text~length + 1)
      if e > from then do
        digits = text~substr(from, e - from)~strip("L", "0")
        select
          when digits~length > 7 then n = 1114112
          when digits == "" then n = 0
          when hex then n = digits~x2d
          otherwise n = digits
        end
        got = .HtmlEntities~byNumber(n)
        i = e
        if text~substr(i, 1) == ";" then i = i + 1
      end
    end
    else if next~datatype("A") then do
      e = text~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789", , i)
      if e = 0 then e = text~length + 1
      name = text~substr(i, e - i)
      if e - i <= 32 & text~substr(e, 1) == ";" then got = .HtmlEntities~of(name)
      if got \== "" then i = e + 1
      else do
        old = .HtmlEntities~shortAt(name)
        if old \== "" & inAttribute then if name \== old | text~substr(e, 1) == "=" then old = ""
        if old \== "" then do
          got = .HtmlEntities~of(old)
          i = i + old~length
        end
      end
      if got == "c2a0"x & \inAttribute then got = " "    /* in a text the lines break at it; a field's value keeps it */
    end
    if got == "" then out~append("&")
    else out~append(got)
    amp = text~pos("&", i)
  end
  out~append(text~substr(i))
  return out~string

/* XML, for DOMParser: names keep their case, <a/> is an empty element, what is not closed is a fault. A fault
   gives a document with a <parsererror> in it, as browsers do. */
::class XMLReader public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method parse class unguarded
  use strict arg text, type
  doc = .DOMDocument~new~~setXmlType(type)
  fault = .XMLReader~read(text, doc)
  if fault == "" then return doc
  doc = .DOMDocument~new~~setXmlType(type)
  root = .DOMElement~new("parsererror", doc)~setXml("parsererror", "http://www.mozilla.org/newlayout/xml/parsererror.xml")
  root~appendChildNode(.DOMText~new(fault, doc))
  doc~appendChildNode(root)
  return doc
::method read class private unguarded
  use strict arg text, doc
  if text~left(3) == "efbbbf"x then text = text~substr(4)
  text = text~changeStr("0d0a"x, "0a"x)~translate("0a"x, "0d"x)
  white = "20090a"x
  open = .array~of(doc)
  spaces = .array~of(.stringTable~new)
  roots = 0
  i = 1
  do while i <= text~length
    lt = text~pos("<", i)
    if lt = 0 then lt = text~length + 1
    if lt > i then do
      part = text~substr(i, lt - i)
      if open~items > 1 then open~lastItem~appendChildNode(.DOMText~new(.HTMLParser~decodeEntities(part, 1), doc))
      else if part~verify(white) > 0 then return "text stands outside the document's element"
    end
    if lt > text~length then leave
    select
      when text~match(lt, "<!--") then do
        j = text~pos("-->", lt + 4)
        if j = 0 then return "a comment does not end"
        open~lastItem~appendChildNode(.DOMComment~new(text~substr(lt + 4, j - lt - 4), doc))
        i = j + 3
      end
      when text~match(lt, "<![CDATA[") then do
        j = text~pos("]]>", lt + 9)
        if j = 0 | open~items = 1 then return "a CDATA part does not end"
        open~lastItem~appendChildNode(.DOMText~new(text~substr(lt + 9, j - lt - 9), doc))
        i = j + 3
      end
      when text~match(lt, "<?") then do
        j = text~pos("?>", lt + 2)
        if j = 0 then return "an instruction does not end"
        i = j + 2
      end
      when text~match(lt, "<!") then do                    /* the DOCTYPE; what it defines is not used */
        j = text~pos(">", lt)
        k = text~pos("[", lt)
        if k > 0 & k < j then do
          j = text~pos("]", k)
          if j > 0 then j = text~pos(">", j)
        end
        if j = 0 then return "a declaration does not end"
        i = j + 1
      end
      when text~match(lt, "</") then do
        j = text~pos(">", lt)
        if j = 0 then return "a tag does not end"
        name = text~substr(lt + 2, j - lt - 2)~strip("T", white)
        if open~items = 1 then return "</" || name || "> closes nothing"
        if open~lastItem~properTag \== name then return "</" || name || "> stands where </" || open~lastItem~properTag || "> should"
        open~delete(open~items)
        spaces~delete(spaces~items)
        i = j + 1
      end
      otherwise do
        gt = .HTMLParser~findTagEnd(text, lt)
        if gt = 0 then return "a tag does not end"
        inside = text~substr(lt + 1, gt - lt - 1)
        empty = inside~right(1) == "/"
        if empty then inside = inside~left(inside~length - 1)
        e = inside~verify(white, "M")
        if e = 0 then e = inside~length + 1
        name = inside~left(e - 1)
        if name == "" | name~verify("<>&/=" || '"' || "'", "M") > 0 | name~left(1)~datatype("W") then return "a name is missing in <" || inside~left(40) || ">"
        if open~items = 1 then roots = roots + 1
        if roots > 1 then return "there is a second element beside the document's"
        el = .DOMElement~new(name, doc)
        known = spaces~lastItem
        attrs = .XMLReader~attributesOf(inside~substr(e))
        if attrs~isA(.String) then return attrs
        do pair over attrs
          parse value pair[1] with word1 ":" word2
          if word1 == "xmlns" then do
            if known~identityHash == spaces~lastItem~identityHash then known = known~copy
            known[word2] = pair[2]
          end
        end
        prefix = ""
        if name~pos(":") > 0 then prefix = name~left(name~pos(":") - 1)
        space = ""
        if known~hasIndex(prefix) then space = known[prefix]
        else if prefix \== "" & prefix \== "xml" then return "the prefix" prefix "is not known"
        el~setXml(name, space)
        do pair over attrs
          if el~hasAttributeValue(pair[1]) then return "an attribute stands twice:" pair[1]
          el~keepName(pair[1])
          el~setAttributeValue(pair[1], pair[2])
        end
        open~lastItem~appendChildNode(el)
        if \empty then do
          open~append(el)
          spaces~append(known)
        end
        i = gt + 1
      end
    end
  end
  if open~items > 1 then return "<" || open~lastItem~properTag || "> is not closed"
  if roots = 0 then return "there is no element"
  return ""
/* an array of name and value, or what is wrong */
::method attributesOf class private unguarded
  use strict arg text
  white = "20090a"x
  out = .array~new
  i = text~verify(white)
  do while i > 0
    e = text~pos("=", i)
    if e = 0 then return "an attribute has no value"
    name = text~substr(i, e - i)~strip("B", white)
    if name == "" | name~verify(white || '<>&"' || "'", "M") > 0 then return "an attribute has no value"
    q = text~verify(white, , e + 1)
    if q = 0 then return "an attribute has no value"
    quote = text~subchar(q)
    if quote \== '"' & quote \== "'" then return "a value has no quotes"
    e = text~pos(quote, q + 1)
    if e = 0 then return "a value does not end"
    value = text~substr(q + 1, e - q - 1)
    if value~pos("<") > 0 then return "a < stands in a value"
    out~append(.array~of(name, .HTMLParser~decodeEntities(value~translate(" ", white), 1)))
    if e = text~length then leave
    i = text~verify(white, , e + 1)
  end
  return out
::class HTMLSerializer public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2027-01-02"
::method serialize class unguarded
  use strict arg node
  if node~nodeType = 3 then return .HTMLSerializer~escape(node~dataValue)
  if node~nodeType = 8 then return "<!--" || node~dataValue || "-->"
  if node~nodeType = 9 | node~nodeType = 11 then do
    out = ""
    do c over node~childNodesList
      out = out || .HTMLSerializer~serialize(c)
    end
    return out
  end
  tag = node~tagNameValue
  drawing = node~isDrawing
  if drawing then tag = node~properTag
  out = "<" || tag
  attrs = node~attributesMap
  do a over attrs~allIndexes
    if drawing then do
      out = out || " " || node~properName(a) || '="' || .HTMLSerializer~escapeAttr(attrs[a]) || '"'
      iterate
    end
    out = out || " " || a || '="' || .HTMLSerializer~escapeAttr(attrs[a]) || '"'
  end
  doc = node~documentHere
  xml = 0
  if doc~identityHash \== .nil~identityHash then xml = doc~isXmlDocument
  if xml then if node~childNodesList~items = 0 then return out || "/>"
  out = out || ">"
  if \xml then if wordpos(tag, .HTMLParser~voidTags) > 0 then return out
  if node~hasContent then node = node~contentNode
  do c over node~childNodesList
    if wordpos(tag, "script style iframe noembed noframes xmp") > 0, c~nodeType = 3 then out = out || c~dataValue
    else out = out || .HTMLSerializer~serialize(c)
  end
  return out || "</" || tag || ">"
::method escape class unguarded
  use strict arg text
  text = changestr("&", text, "&amp;")
  text = changestr("<", text, "&lt;")
  text = changestr(">", text, "&gt;")
  return changestr("c2a0"x, text, "&nbsp;")
::method escapeAttr class unguarded
  use strict arg text
  text = .HTMLSerializer~escape(text)
  return changestr('"', text, "&quot;")


::requires "Rexxmas.cls"
::requires "HtmlEntities.cls"
