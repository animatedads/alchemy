/* Rexxmas Browser - DOM, written in ooRexx.
   Architecture/invitation Tom Dyer; code Muse (Meta Muse), 22 Dec 2026.
   A small, honest DOM: nodes are ooRexx objects, JS reaches them through
   Rexxmas's host seam (JSHostObject wrappers, cached per node so identity
   holds: document.getElementById('x') === document.querySelector('#x')). */

::class DOMNode public
::method jsHostNumbers unguarded      /* all else here is text */
  return "nodeType length childElementCount selectedIndex tabIndex offsetWidth offsetHeight offsetTop offsetLeft clientWidth clientHeight clientTop clientLeft scrollWidth scrollHeight scrollTop scrollLeft index naturalWidth naturalHeight"
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::method changes class unguarded
  /* counts every change to any page: styles are out of date when it moved */
  expose count
  if \var("count") then count = 0
  return count
::method changed class unguarded
  expose count
  if \var("count") then count = 0
  count = count + 1
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "appendChild insertBefore removeChild remove contains addEventListener removeEventListener dispatchEvent click replaceChild cloneNode hasChildNodes normalize isSameNode isEqualNode compareDocumentPosition getRootNode before after replaceWith"
::method init unguarded
  expose nodeType nodeName parentNode childNodes ownerDocument listeners jsWrapper
  use strict arg nodeType, nodeName, ownerDocument = .nil
  parentNode = .nil
  /* most nodes never hold or hear anything: what they would need is made when it
     is used. A text has one list, empty, for all */
  if nodeType = 3 | nodeType = 8 then childNodes = .DOMNode~nothing
  else childNodes = .array~new
  listeners = .nil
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
  expose childNodes
  use strict arg child, ...
  if child~nodeType = 11 then do              /* a fragment gives what it holds */
    do c over child~childNodesList~copy
      self~appendChildNode(c)
    end
    return child~jsWrapper
  end
  .DOMNode~changed
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~removeChild(child)
  child~setParent(self)
  if childNodes~identityHash == .DOMNode~nothing~identityHash then childNodes = .array~new
  childNodes~append(child)
  return child~jsWrapper
::method appendChildNode unguarded
  expose childNodes
  use strict arg child
  if child~nodeType = 11 then do              /* a fragment gives what it holds */
    do c over child~childNodesList~copy
      self~appendChildNode(c)
    end
    return child
  end
  .DOMNode~changed
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~removeChild(child)
  child~setParent(self)
  if childNodes~identityHash == .DOMNode~nothing~identityHash then childNodes = .array~new
  childNodes~append(child)
  return child
::method insertBefore unguarded
  expose childNodes
  use strict arg child, ref = .nil, ...
  if child~nodeType = 11 then do              /* a fragment gives what it holds */
    do c over child~childNodesList~copy
      self~insertBefore(c, ref)
    end
    return child~jsWrapper
  end
  if ref~identityHash == child~identityHash then return child~jsWrapper
  .DOMNode~changed
  if ref~identityHash == .nil~identityHash then return self~appendChild(child)
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~removeChild(child)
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
  return child~jsWrapper
::method replaceChild unguarded
  use strict arg new, old, ...
  if .DOMUtil~indexOf(self~childNodesList, old) = 0 then raise syntax 93.900 additional ("NotFoundError: the node to be replaced is not a child of this node")
  self~insertBefore(new, old)
  return self~removeChild(old)
/* nodes and texts, as append, before and the like take them */
::method nodesOf private unguarded
  use strict arg values
  out = .array~new
  do v over values
    if v~isA(.DOMNode) then out~append(v)
    else out~append(.DOMText~new(.DOMUtil~text(v, "undefined", "null"), self~documentHere))
  end
  return out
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
  if parent~identityHash \== .nil~identityHash then parent~removeChild(self)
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
  if .HTMLSerializer~serialize(self) == .HTMLSerializer~serialize(other) then return .true
  return .false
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
      if c~dataValue == "" then self~removeChild(c)
      else if before~identityHash \== .nil~identityHash then do
        before~setDataValue(before~dataValue || c~dataValue)
        self~removeChild(c)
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
  expose childNodes
  use strict arg child, ...
  .DOMNode~changed
  idx = .DOMUtil~indexOf(childNodes, child)
  if idx > 0 then do
    childNodes~delete(idx)
    child~setParent(.nil)
  end
  return child~jsWrapper
::method remove unguarded
  expose parentNode
  if parentNode~identityHash \== .nil~identityHash then parentNode~removeChild(self)
  return .nil
::method setParent unguarded
  expose parentNode
  use strict arg p
  .DOMNode~changed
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
  do c over childNodes~copy
    self~removeChild(c)
  end
  return self
::method setTextContentValue unguarded
  expose childNodes ownerDocument nodeType
  use strict arg text
  if nodeType = 3 then do
    self~setDataValue(text)
    return self
  end
  childNodes = .array~new
  if text \== "" then self~appendChildNode(.DOMText~new(text, ownerDocument))
  return self

/* what this node listens to, for a program outside the page */
::method listenerTypes unguarded
  expose listeners
  out = .array~new
  if listeners~isA(.Directory) then do t over listeners~allIndexes
    do listeners[t]~items
      out~append(t)
    end
  end
  return out
::method addEventListener unguarded
  expose listeners onceOnly
  use strict arg type, fn = .nil, how = .nil, ...
  if \fn~isA(.JSValue) then if \fn~isA(.Routine) & \fn~isA(.Method) & \fn~hasMethod("CALL") then return .nil
  if \listeners~isA(.Directory) then listeners = .directory~new
  if \listeners~hasIndex(type) then listeners[type] = .array~new
  if .DOMUtil~indexOf(listeners[type], fn) > 0 then return .nil       /* the same one once */
  listeners[type]~append(fn)
  if how~isA(.JSObject) then if .JSConvert~truthy(how~jsGet("once")) then do
    if \var("onceOnly") then onceOnly = .identityTable~new
    onceOnly[fn] = 1
  end
  return .nil
::method usedUp unguarded             /* a listener that wanted one event only */
  expose onceOnly
  use strict arg type, fn
  if \var("onceOnly") then return
  if onceOnly~hasIndex(fn) then self~removeEventListener(type, fn)
::method removeEventListener unguarded
  expose listeners
  use strict arg type, fn = .nil, ...
  if listeners~isA(.Directory) then if listeners~hasIndex(type) then do
    idx = .DOMUtil~indexOf(listeners[type], fn)
    if idx > 0 then listeners[type]~delete(idx)
  end
  return .nil
::method dispatchEvent unguarded
  use strict arg event, ...
  return self~dispatchEventObject(event)
::method dispatchEventObject unguarded
  expose listeners parentNode jsWrapper
  use strict arg event
  /* event is a DOMEvent host object */
  event~setTarget(self)
  node = self
  do while node~identityHash \== .nil~identityHash
    event~setCurrentTarget(node)
    type = event~eventType
    fns = node~listenersFor(type)
    do fn over fns
      node~usedUp(type, fn)
      if fn~isA(.JSValue) then dummy = self~callHandlerSafe(fn, node~jsWrapper, event)
      else fn~call(event)
      if event~isImmediateStopped then leave
    end
    /* onclick-style property assigned from JS, and inline handler */
    if \event~isStopped then do
      w = node~madeWrapper                /* with none, nothing was assigned */
      handler = .nil
      if w~identityHash \== .nil~identityHash then handler = w~jsGetOwn("on" || event~eventType)
      if handler~identityHash \== .nil~identityHash, handler~isObject then do
        /* a handler set by attribute or property that returns false
           cancels the event: the usual guard "return confirm(...)" */
        said = self~callHandlerSafe(handler, w, event)
        if said~isA(.JSBoolean) then if \said~value then event~preventDefault
      end
    end
    if event~isStopped | \event~bubbles then leave
    node = node~outerParent
  end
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
::method listenersFor unguarded
  expose listeners
  use strict arg type
  if listeners~isA(.Directory) then if listeners~hasIndex(type) then return listeners[type]~copy
  return .array~new
::method click unguarded
  ev = .DOMEvent~new("click", 1, 1)
  return self~dispatchEventObject(ev)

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
    when key = "childNodes" then do
      out = .array~new
      do c over childNodes
        out~append(c~jsWrapper)
      end
      return .DOMUtil~jsList(out, "NodeList")
    end
    when key = "children" then do
      out = .array~new
      do c over childNodes
        if c~nodeType = 1 then out~append(c~jsWrapper)
      end
      return .DOMUtil~jsList(out, "HTMLCollection")
    end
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
    otherwise return .nil
  end
::method jsHostSet unguarded
  use strict arg key, value
  if key = "textContent" then do
    self~setTextContentValue(.DOMUtil~text(value, ""))
    return 1
  end
  return 0

::class DOMText public subclass DOMNode
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
  use strict arg data
  .DOMNode~changed
  return self
::method jsHostGet unguarded
  expose data
  use strict arg key
  if key = "data" | key = "nodeValue" then return data
  if key = "length" then return length(data)
  return self~jsHostGet:super(key)
::method jsHostSet unguarded
  expose data
  use strict arg key, value
  if wordpos(key, "data nodeValue textContent") > 0 then do
    self~setDataValue(.DOMUtil~text(value, "undefined"))
    return 1
  end
  return self~jsHostSet:super(key, value)

::class DOMComment public subclass DOMNode
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
  if key = "length" then return length(data)
  return self~jsHostGet:super(key)
::method jsHostSet unguarded
  expose data
  use strict arg key, value
  if wordpos(key, "data nodeValue textContent") = 0 then return 0
  data = .DOMUtil~text(value, "undefined")
  .DOMNode~changed
  return 1

::class DOMEvent public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "preventDefault stopPropagation stopImmediatePropagation initEvent initCustomEvent composedPath"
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
  expose target
  out = .array~new
  node = target
  do while node~identityHash \== .nil~identityHash
    out~append(node~jsWrapper)
    node = node~parentNode
  end
  return .DOMUtil~jsList(out)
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
  expose defaultPrevented cancelable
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
  expose jsWrapper
  if jsWrapper~identityHash == .nil~identityHash then jsWrapper = .JSHostObject~new(self, .DOMUtil~protoOf("Event"))
  return jsWrapper
::method jsHostGet unguarded
  expose type bubbles cancelable target currentTarget defaultPrevented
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
    when key = "eventPhase" then return .JSNumber~new(2)
    when key = "isTrusted" then return .false
    when key = "timeStamp" then return .JSNumber~new(0)
    when key = "cancelBubble" then return self~isStopped = 1
    when key = "returnValue" then return \defaultPrevented
    when key = "currentTarget" then do
      if currentTarget~identityHash == .nil~identityHash then return .JSNull~instance
      return currentTarget~jsWrapper
    end
    otherwise return .nil
  end

::class CSSStyleDeclaration public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "setProperty getPropertyValue removeProperty"
::method init unguarded
  expose props ownerElement
  use strict arg ownerElement = .nil
  props = .directory~new
::method setProperty unguarded
  expose props
  use strict arg name, value, priority = "", ...
  .DOMNode~changed
  props[lower(name)] = value~string
  return .nil
::method getPropertyValue unguarded
  expose props
  use strict arg name, ...
  if props~hasIndex(lower(name)) then return props[lower(name)]
  return ""
::method removeProperty unguarded
  expose props
  use strict arg name, ...
  .DOMNode~changed
  old = self~getPropertyValue(name)
  props~remove(lower(name))
  return old
::method properties unguarded
  expose props
  return props
::method cssTextValue unguarded
  expose props
  out = ""
  do k over props~allIndexes
    out = out || k || ": " || props[k] || "; "
  end
  return strip(out)
::method setCssText unguarded
  expose props
  use strict arg text
  .DOMNode~changed
  props = .CSSParser~parseDeclarations(text)
  return self
::method jsHostGet unguarded
  use strict arg key
  if key = "cssText" then return self~cssTextValue
  if wordpos(key, self~jsHostMethods) > 0 then return .nil      /* a method, not a property */
  return self~getPropertyValue(.CSSParser~camelToKebab(key))
::method jsHostSet unguarded
  use strict arg key, value
  if key = "cssText" then do
    self~setCssText(value~string)
    return 1
  end
  self~setProperty(.CSSParser~camelToKebab(key), value~string)
  return 1

::class DOMClassList public
::method jsHostNumbers unguarded      /* all else here is text */
  return "length"
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "add remove toggle contains item replace supports"
/* the words of an attribute as a list: class (classList) or rel (relList) */
::method init unguarded
  expose element name
  use strict arg element, name = "class"
::method tokens unguarded
  expose element name
  if name == "class" then return .DOMUtil~splitWords(element~classText)
  return .DOMUtil~splitWords(element~getAttributeValue(name))
::method save unguarded
  expose element name
  use strict arg toks
  element~setAttributeValue(name, toks~toString("L", " "))
  return self
::method supports unguarded            /* link.relList.supports('prefetch'): nothing is fetched ahead for a page */
  return .false
::method add unguarded
  toks = self~tokens
  do name over arg(1, "A")
    if .DOMUtil~indexOf(toks, name~string) = 0 then toks~append(name~string)
  end
  return self~save(toks)
::method remove unguarded
  toks = self~tokens
  do name over arg(1, "A")
    idx = .DOMUtil~indexOf(toks, name~string)
    if idx > 0 then toks~delete(idx)
  end
  return self~save(toks)
::method toggle unguarded
  use strict arg name, force = .nil, ...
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
  toks[.DOMUtil~indexOf(toks, old~string)] = new~string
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
  if key = "value" then return self~tokens~toString("L", " ")
  if key~datatype("W") then if key >= 0 & key < self~tokens~items then return self~tokens[key + 1]
  return .nil

::class DOMElement public subclass DOMNode
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::attribute markNumber unguarded      /* set while a screen is made */
::attribute masked unguarded          /* the host program does not want its value drawn */
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  expose tagName
  names = self~jsHostMethods:super "getAttribute setAttribute hasAttribute removeAttribute querySelector querySelectorAll matches closest getElementsByTagName getElementsByClassName append prepend replaceChildren hasAttributes getAttributeNames getAttributeNode setAttributeNode getAttributeNS setAttributeNS removeAttributeNS hasAttributeNS toggleAttribute attachShadow classOwns insertAdjacentHTML insertAdjacentElement insertAdjacentText webkitMatchesSelector getElementsByTagNameNS focus blur select getBoundingClientRect getClientRects scrollIntoView scrollTo scrollBy setCustomValidity checkValidity reportValidity"
  if tagName == "form" then names = names "submit requestSubmit reset"
  return names
::method init unguarded
  expose tagName attributes styleDecl computedStyle classListObj styleWrapper classListWrapper classText
  use strict arg tag, owner = .nil
  tagName = lower(tag)
  self~masked = 0
  self~markNumber = 0
  classText = ""
  self~init:super(1, upper(tagName), owner)
  attributes = .directory~new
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
::method ownStyle unguarded
  expose styleDecl
  if styleDecl~identityHash == .nil~identityHash then return .nil
  return styleDecl~properties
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
::method setAttributeValue unguarded
  expose attributes styleDecl classText
  use strict arg name, value
  .DOMNode~changed
  attributes[lower(name)] = value~string
  if lower(name) == "class" then classText = value~string~translate("   ", "090a0d"x)~space
  if lower(name) = "style" then self~styleDeclaration~setCssText(value~string)
  return self
::method getAttribute unguarded
  use strict arg name, ...
  if self~hasAttributeValue(name) then return self~getAttributeValue(name)
  return .JSNull~instance
::method setAttribute unguarded
  use strict arg name, value, ...
  self~setAttributeValue(name, .DOMUtil~text(value, "undefined", "null"))
  return .nil
::method hasAttribute unguarded
  use strict arg name, ...
  return self~hasAttributeValue(name)
::method removeAttribute unguarded
  expose attributes classText
  use strict arg name, ...
  .DOMNode~changed
  if lower(name) == "class" then classText = ""
  attributes~remove(lower(name))
  return .nil
::method interfaceName unguarded
  expose tagName
  t = tagName
  select
    when t == "a" then return "HTMLAnchorElement"
    when t == "form" then return "HTMLFormElement"
    when t == "input" then return "HTMLInputElement"
    when t == "button" then return "HTMLButtonElement"
    when t == "script" then return "HTMLScriptElement"
    when t == "select" then return "HTMLSelectElement"
    when t == "option" then return "HTMLOptionElement"
    when t == "textarea" then return "HTMLTextAreaElement"
    when t == "template" then return "HTMLTemplateElement"
    when t == "img" then return "HTMLImageElement"
    when t == "svg" then return "SVGElement"
    otherwise return "HTMLElement"
  end
::method cloneSelf unguarded
  expose tagName attributes
  copy = .DOMElement~new(tagName, self~ownerDocument)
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
::method classOwns unguarded
  use strict arg names
  self~jsWrapper~setClassNames(names~string)
  return .nil
/* element.attachShadow({ mode: 'open' }) */
::method attachShadow unguarded
  expose shadow
  if var("shadow") then raise syntax 93.900 additional ("NotSupportedError: this element has a shadow tree already")
  shadow = .DOMFragment~new(self~ownerDocument)
  shadow~shadowHost = self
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
  if \node~isA(.DOMAttribute) then raise syntax 93.900 additional ("setAttributeNode wants an attribute")
  self~setAttributeValue(node~jsHostGet("name"), node~jsHostGet("value"))
  return .JSNull~instance
::method getAttributeNode unguarded
  use strict arg name, ...
  if \self~hasAttributeValue(name) then return .JSNull~instance
  return .JSHostObject~new(.DOMAttribute~new(self, lower(name)))
::method getAttributeNS unguarded
  use strict arg space, name, ...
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
  return self~placeAdjacent(where, .HTMLParser~parseFragment(.DOMUtil~text(html, "undefined", "null"), self~ownerDocument))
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
  return self~getElementsByTagName(tag)
/* a form's own three; the document notes what was asked for and the browser does it */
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
::method focus unguarded
  return .nil
::method blur unguarded
  return .nil
::method select unguarded
  return .nil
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
::method browserHere private unguarded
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
  do o over options
    if \o~hasAttributeValue("disabled") then return o
  end
  return .nil
/* What a control holds now, apart from its attributes: those say only how it
   began, and that is what reset goes back to. Until somebody types, ticks or a
   script sets it, the two are the same. */
::method controlValue unguarded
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
::constant YESNO "checked disabled readonly readOnly multiple selected required hidden async defer autofocus noValidate open controls loop muted draggable"
::constant MIRRORED "name alt rel target placeholder method media charset width height rows cols maxLength min max step pattern accept enctype colSpan rowSpan cellPadding cellSpacing crossOrigin integrity nonce role label"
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
  /* the first one is enough */
  do el over self~descendants
    if .CSSSelector~matches(el, selector) then return el~jsWrapper
  end
  return .JSNull~instance
::method querySelectorAll unguarded
  use strict arg selector, ...
  out = .array~new
  do el over self~querySelectorAllNodes(selector)
    out~append(el~jsWrapper)
  end
  return .DOMUtil~jsList(out, "NodeList")
::method matches unguarded
  use strict arg selector, ...
  return .CSSSelector~matches(self, selector)
::method closest unguarded
  use strict arg selector, ...
  node = self
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1, .CSSSelector~matches(node, selector) then return node~jsWrapper
    node = node~parentNode
  end
  return .JSNull~instance
::method getElementsByTagName unguarded
  use strict arg tag, ...
  out = .array~new
  do el over self~descendants
    if tag = "*" | el~tagNameValue = lower(tag) then out~append(el~jsWrapper)
  end
  return .DOMUtil~jsList(out, "HTMLCollection")
::method getElementsByClassName unguarded
  use strict arg name, ...
  out = .array~new
  do el over self~descendants
    if el~classListObject~contains(name) then out~append(el~jsWrapper)
  end
  return .DOMUtil~jsList(out, "HTMLCollection")

::method innerHTMLValue unguarded
  if self~hasContent then return self~contentNode~innerHTMLValue
  out = ""
  do c over self~childNodesList
    out = out || .HTMLSerializer~serialize(c)
  end
  return out
::method setInnerHTMLValue unguarded
  use strict arg html
  if self~hasContent then return self~contentNode~setInnerHTMLValue(html)
  self~clearChildren
  frag = .HTMLParser~parseFragment(html, self~ownerDocument)
  do c over frag
    self~appendChildNode(c)
  end
  return self
::method outerHTMLValue unguarded
  return .HTMLSerializer~serialize(self)

::method jsHostGet unguarded
  expose tagName styleDecl classListObj styleWrapper classListWrapper
  use strict arg key
  if tagName~pos("-") > 0 then if wordpos(key, .DOMElement~OFKIND) > 0 then return .nil
  select
    when key = "tagName" then return upper(tagName)
    when key = "localName" then return tagName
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
    when key = "title" | key = "lang" | key = "dir" then return self~getAttributeValue(key)
    when wordpos(key, "href src action") > 0 then return self~addressOf(key)
    when wordpos(key, "protocol host hostname port pathname search hash origin") > 0 then do
      if tagName \== "a" & tagName \== "area" then return .nil
      return self~documentHere~window~partOf(self~addressOf("href"), key)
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
      if tagName == "input" & t == "" then return "text"
      if tagName == "button" & t == "" then return "submit"
      if tagName == "textarea" then return "textarea"
      if tagName == "select" then if self~hasAttributeValue("multiple") then return "select-multiple"; else return "select-one"
      if t \== "" | wordpos(tagName, "script style link a ol") > 0 then return self~getAttributeValue("type")
      return .nil
    end
    when key = "htmlFor" then return self~getAttributeValue("for")
    when wordpos(key, .DOMElement~MIRRORED) > 0 then do
      if self~hasAttributeValue(key) then return self~getAttributeValue(key)
      if wordpos(tagName, "a area link img input button select textarea form script iframe meta") > 0 then return ""
      return .nil
    end
    when key = "text" then do
      if wordpos(tagName, "option script a title") > 0 then return self~textContentValue
      return .nil
    end
    when key = "innerText" | key = "outerText" then return self~textContentValue
    when key = "namespaceURI" then if tagName == "svg" then return "http://www.w3.org/2000/svg"; else return "http://www.w3.org/1999/xhtml"
    when key = "prefix" then return .JSNull~instance
    when key = "baseURI" then return self~documentHere~baseAddress
    when key = "attributes" then do
      out = .array~new
      do a over self~attributesMap~allIndexes
        out~append(.JSHostObject~new(.DOMAttribute~new(self, a)))
      end
      list = .DOMUtil~jsList(out)
      do a over self~attributesMap~allIndexes                 /* also by name */
        if \list~jsHas(a) then list~defineHidden(a, .JSHostObject~new(.DOMAttribute~new(self, a)))
      end
      return list
    end
    when key = "dataset" then return .JSHostObject~new(.DOMDataset~new(self))
    when key = "content" then do
      if tagName == "template" then return self~contentNode~jsWrapper
      if tagName == "meta" then return self~getAttributeValue("content")
      return .nil
    end
    when key = "options" & tagName == "select" then return .DOMUtil~wrapAll(self~optionsList)
    when key = "selectedOptions" & tagName == "select" then do
      o = self~chosenOption
      if o~identityHash == .nil~identityHash then return .DOMUtil~jsList(.array~new)
      return .DOMUtil~jsList(.array~of(o~jsWrapper))
    end
    when key = "selectedIndex" & tagName == "select" then return .DOMUtil~indexOf(self~optionsList, self~chosenOption) - 1
    when key = "length" & tagName == "select" then return self~optionsList~items
    when key = "form" then do
      node = self~parentNode
      do while node~identityHash \== .nil~identityHash
        if node~nodeType = 1 then if node~tagNameValue == "form" then return node~jsWrapper
        node = node~parentNode
      end
      if wordpos(tagName, "input button select textarea option label") > 0 then return .JSNull~instance
      return .nil
    end
    when key = "elements" & tagName == "form" then do
      out = .array~new
      do e over self~descendants
        if wordpos(e~tagNameValue, "input button select textarea") > 0 then out~append(e)
      end
      return .DOMUtil~wrapAll(out)
    end
    when wordpos(key, "firstElementChild lastElementChild childElementCount nextElementSibling previousElementSibling") > 0 then return self~elementNear(key)
    when wordpos(key, "offsetWidth clientWidth scrollWidth") > 0 then return self~size[1]
    when wordpos(key, "offsetHeight clientHeight scrollHeight") > 0 then return self~size[2]
    when wordpos(key, "offsetTop offsetLeft clientTop clientLeft scrollTop scrollLeft naturalWidth naturalHeight") > 0 then return 0
    when key = "offsetParent" then do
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
      return self~shadow~jsWrapper
    end
    otherwise return self~jsHostGet:super(key)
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
    when key = "slot" then do
      self~setAttributeValue("slot", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "innerHTML" then do
      self~setInnerHTMLValue(.DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "value" then do
      self~setValueNow(.DOMUtil~text(value, "undefined"))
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
      if .DOMUtil~yes(value) then self~setAttributeValue(key, "")
      else self~removeAttribute(key)
      return 1
    end
    when key = "innerText" then do
      self~setTextContentValue(.DOMUtil~text(value, "undefined"))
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::attribute noBorders unguarded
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
::method cssRulesOf unguarded
  use strict arg text
  return .DOMUtil~jsList(.CSSParser~ruleTexts(.DOMUtil~text(text, "")))
::method noteCustomElements unguarded
  self~usesCustom = 1
  return .nil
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
  return self~jsHostMethods:super "noteSheets cssRulesOf formEntries createElement createTextNode getElementById createElementNS createDocumentFragment createComment createEvent createAttribute importNode adoptNode getElementsByName write writeln open close hasFocus execCommand attachDeclaredShadows customCandidates noteCustomElements"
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
  self~usesSheets = 0
::method nodeType unguarded
  return 9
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
      if el~tagNameValue = "title" then return strip(el~textContentValue)
    end
  end
  return ""
::method createElement unguarded
  use strict arg tag, ...
  return .DOMElement~new(tag, self)~jsWrapper
::method createElementNS unguarded
  use strict arg space, tag, ...
  return .DOMElement~new(tag, self)~jsWrapper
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
    when key = "contentType" then return "text/html"
    when key = "visibilityState" then return "visible"
    when key = "hidden" then return .false
    when key = "activeElement" | key = "scrollingElement" then return self~jsHostGet(word("body documentElement", 1 + (key == "scrollingElement")))
    when key = "currentScript" then do              /* the classic script that runs now */
      if self~currentScript~isA(.DOMElement) then return self~currentScript~jsWrapper
      return .JSNull~instance
    end
    when wordpos(key, "doctype fullscreenElement parentWindow textContent") > 0 then return .JSNull~instance
    when key = "documentURI" then return self~jsHostGet("URL")
    when key = "forms" then return .DOMUtil~wrapAll(self~getElementsNamed("form"))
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
    if key == "mode" then return "open"
    if key == "innerHTML" then return self~innerHTMLValue
  end
  if wordpos(key, "tagName id className style value innerHTML outerHTML attributes parentNode") > 0 then return .nil
  return self~jsHostGet:super(key)

/* element.validity: asked anew at each reading */
::class DOMValidity public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
  if wordpos(key, "name localName nodeName") > 0 then return name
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::method jsHostNumbers unguarded
  return ""
::method jsHostMethods unguarded
  return "createHTMLDocument hasFeature"
::method createHTMLDocument unguarded
  use strict arg title = "", ...
  return .HTMLParser~parse("<html><head><title>" || .HTMLSerializer~escape(.DOMUtil~text(title, "")) || "</title></head><body></body></html>")~jsWrapper
::method hasFeature unguarded
  return .true

::class DOMUtil public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
::method wrapAll class unguarded
  use strict arg nodes
  out = .array~new
  do n over nodes
    out~append(n~jsWrapper)
  end
  return .DOMUtil~jsList(out, "NodeList")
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
::method parseDeclarations class unguarded
  use strict arg text
  props = .directory~new
  do part over .CSSParser~splitTop(text, ";")
    part = strip(part)
    if part == "" then iterate
    colon = pos(":", part)
    if colon = 0 then iterate
    name = lower(strip(left(part, colon - 1)))
    value = strip(substr(part, colon + 1))
    if right(lower(value), 10) = "!important" then value = strip(left(value, length(value) - 10))
    props[name] = value
  end
  return props
::method parseDeclarationsWithImportant class unguarded
  use strict arg text
  props = .directory~new
  important = .directory~new
  do part over .CSSParser~splitTop(text, ";")
    part = strip(part)
    if part == "" then iterate
    colon = pos(":", part)
    if colon = 0 then iterate
    name = lower(strip(left(part, colon - 1)))
    value = strip(substr(part, colon + 1))
    if right(lower(value), 10) = "!important" then do
      value = strip(left(value, length(value) - 10))
      important[name] = 1
    end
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
/* Split a complex selector into compounds and combinators.
   Returns array of directories: compound, combinator-to-left. */
::method parseComplex class unguarded
  use strict arg selector
  parts = .array~new
  buf = ""
  combinator = ""
  depth = 0
  i = 1
  n = length(selector)
  do while i <= n
    ch = substr(selector, i, 1)
    if ch = "[" | ch = "(" then depth = depth + 1
    if ch = "]" | ch = ")" then depth = depth - 1
    if depth = 0, (ch = ">" | ch = "+" | ch = "~") then do
      if strip(buf) \== "" then do
        item = .directory~new
        item["compound"] = strip(buf)
        item["combinator"] = combinator
        parts~append(item)
        buf = ""
      end
      combinator = ch
      i = i + 1
      do while i <= n, substr(selector, i, 1) = " "
        i = i + 1
      end
      iterate
    end
    if depth = 0, ch = " " then do
      j = i
      do while j <= n, substr(selector, j, 1) = " "
        j = j + 1
      end
      if j <= n, pos(substr(selector, j, 1), ">+~") > 0 then do
        i = j
        iterate
      end
      if strip(buf) \== "" then do
        item = .directory~new
        item["compound"] = strip(buf)
        item["combinator"] = combinator
        parts~append(item)
        buf = ""
        combinator = " "
      end
      i = j
      iterate
    end
    buf = buf || ch
    i = i + 1
  end
  if strip(buf) \== "" then do
    item = .directory~new
    item["compound"] = strip(buf)
    item["combinator"] = combinator
    parts~append(item)
  end
  return parts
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
      j = pos("]", selector, i)
      if j = 0 then i = n + 1
      else i = j + 1
    end
    else if ch = ":" then do
      if substr(selector, i + 1, 1) = ":" then do
        c = c + 1
        i = .CSSSelector~skipName(selector, i + 2)
      end
      else do
        b = b + 1
        i = .CSSSelector~skipName(selector, i + 1)
        if i <= n, substr(selector, i, 1) = "(" then do
          j = pos(")", selector, i)
          if j = 0 then i = n + 1
          else i = j + 1
        end
      end
    end
    else if ch = "*" then i = i + 1
    else if .CSSSelector~isNameChar(ch) then do
      c = c + 1
      i = .CSSSelector~skipName(selector, i)
    end
    else i = i + 1
  end
  return a * 1000000 + b * 1000 + c
::method isNameChar class unguarded
  use strict arg ch
  return datatype(ch, "A") | datatype(ch, "N") | ch = "-" | ch = "_"
::method skipName class unguarded
  use strict arg text, i
  if i > text~length then return i
  stop = text~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_", "N", i)
  if stop = 0 then return text~length + 1
  return stop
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
    sel = strip(sel)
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
  use strict arg compound
  if compound~pos("::") > 0 then return ""
  stop = compound~verify("[:", "M")
  if stop = 0 then plain = compound
  else plain = compound~left(stop - 1)
  p = plain~pos("#")
  if p > 0 then return "#" || .CSSSelector~readName(plain, p + 1)
  p = plain~pos(".")
  if p > 0 then return "." || .CSSSelector~readName(plain, p + 1)
  name = plain~lower~strip("L", "*")
  if name == "" then return "*"
  return name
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
        tests~append(.array~of(ch, name, ""))
        i = i + 1 + length(name)
      end
      when ch == "[" then do
        j = pos("]", compound, i)
        if j = 0 then return .nil
        tests~append(.array~of("[", strip(substr(compound, i + 1, j - i - 1)), ""))
        i = j + 1
      end
      when ch == ":" then do
        if compound~substr(i + 1, 1) == ":" then return .nil
        name = lower(.CSSSelector~readName(compound, i + 1))
        i = i + 1 + length(name)
        arg = ""
        if i <= n then if compound~subchar(i) == "(" then do
          depth = 0
          do j = i to n until depth = 0         /* :host(:not([open])) */
            if compound~subchar(j) == "(" then depth = depth + 1
            else if compound~subchar(j) == ")" then depth = depth - 1
          end
          if depth > 0 then return .nil
          arg = strip(substr(compound, i + 1, j - i - 1))
          i = j + 1
        end
        if wordpos(name, .CSSSelector~KNOWNPSEUDO) = 0 then return .nil     /* :hover, :before: never here */
        tests~append(.array~of(":", name, arg))
      end
      otherwise do
        name = lower(.CSSSelector~readName(compound, i))
        if name == "" then i = i + 1
        else do
          tests~append(.array~of("T", name, ""))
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
      when t[1] == "[" then if \.CSSSelector~matchAttribute(element, t[2]) then return 0
      otherwise if \.CSSSelector~matchPseudo(element, t[2], t[3]) then return 0
    end
  end
  return 1
::method matchAttribute class unguarded
  use strict arg element, inner
  ops = .array~of("~=", "|=", "^=", "$=", "*=", "=")
  do op over ops
    p = pos(op, inner)
    if p > 0 then do
      name = lower(strip(left(inner, p - 1)))
      value = strip(substr(inner, p + length(op)))
      if left(value, 1) = '"' | left(value, 1) = "'" then ,
        value = substr(value, 2, length(value) - 2)
      if \element~hasAttributeValue(name) then return 0
      actual = element~getAttributeValue(name)
      select
        when op = "=" then return actual == value
        when op = "~=" then return .DOMUtil~indexOf(.DOMUtil~splitWords(actual), value) > 0
        when op = "|=" then return actual == value | left(actual, length(value) + 1) == value || "-"
        when op = "^=" then return left(actual, length(value)) == value
        when op = "$=" then return right(actual, length(value)) == value
        when op = "*=" then return pos(value, actual) > 0
        otherwise return 0
      end
    end
  end
  return element~hasAttributeValue(lower(inner))
::constant KNOWNPSEUDO "host host-context first-child last-child only-child nth-child nth-last-child first-of-type last-of-type empty root not checked disabled enabled link"
::method matchPseudo class unguarded
  use strict arg element, name, arg
  if wordpos(name, "first-child last-child only-child nth-child nth-last-child first-of-type last-of-type") > 0 then do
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
    when name = "first-of-type" then do
      do s over sibs
        if s~tagNameValue = element~tagNameValue then return s~identityHash == element~identityHash
      end
      return 0
    end
    when name = "last-of-type" then do
      do k = sibs~items to 1 by -1
        if sibs[k]~tagNameValue = element~tagNameValue then ,
          return sibs[k]~identityHash == element~identityHash
      end
      return 0
    end
    when name = "empty" then return element~childNodesList~items = 0
    when name = "root" then return element~tagNameValue = "html"
    when name = "not" then return \.CSSSelector~matchCompound(element, arg)
    when name = "checked" then return wordpos(element~tagNameValue, "input option") > 0 & element~isOn
    when name = "disabled" then return element~hasAttributeValue("disabled")
    when name = "link" then return element~tagNameValue == "a" & element~hasAttributeValue("href")
    when name = "enabled" then return \element~hasAttributeValue("disabled")
    otherwise return 0
  end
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
  if coeff = 0 then return idx = offset
  diff = idx - offset
  if coeff > 0, diff < 0 then return 0
  if coeff < 0, diff > 0 then return 0
  return diff // coeff = 0

::class CSSRuleIndex public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
      key = .CSSSelector~keyOf(parts[parts~items]["compound"])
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
  inline = .CSSParser~parseDeclarationsWithImportant(element~getAttributeValue("style"))
  do k over inline["props"]~allIndexes
    tier = 2
    if inline["important"]~hasIndex(k) then tier = 4
    score = tier * 1000000000000
    if \bestScore~hasIndex(k) | score >= bestScore[k] then do
      best[k] = inline["props"][k]
      bestScore[k] = score
    end
  end
  /* style property set from JS wins like inline */
  decl = element~ownStyle
  if decl~identityHash \== .nil~identityHash then do k over decl~allIndexes
    best[k] = decl[k]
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
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
      host~removeChild(el)
      hosts~append(host)
      hosts~appendAll(.HTMLParser~attachShadows(inside))
    end
  end
  return hosts
::method voidTags class unguarded
  return "area base br col embed hr img input link meta param source track wbr"
::method rawTags class unguarded
  return "script style textarea title"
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
          root~removeChild(c)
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
  use strict arg html, owner = .nil
  stack = .array~new
  roots = .array~new
  i = 1
  n = length(html)
  do while i <= n
    lt = pos("<", html, i)
    if lt = 0 then do
      .HTMLParser~addText(substr(html, i), stack, roots, owner)
      leave
    end
    if lt > i then .HTMLParser~addText(substr(html, i, lt - i), stack, roots, owner)
    if substr(html, lt, 4) = "<!--" then do
      j = pos("-->", html, lt + 4)
      if j = 0 then leave
      if stack~items > 0 then stack~lastItem~appendChildNode(.DOMComment~new(substr(html, lt + 4, j - lt - 4), owner))
      i = j + 3
      iterate
    end
    if substr(html, lt, 2) = "<!" | substr(html, lt, 2) = "<?" then do
      j = pos(">", html, lt)
      if j = 0 then leave
      i = j + 1
      iterate
    end
    c = substr(html, lt + 1, 1)
    if \datatype(c, "M"), c \== "/" then do             /* "1 < 2": no tag */
      .HTMLParser~addText("<", stack, roots, owner)
      i = lt + 1
      iterate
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
      /* pop to matching open element, if any */
      do k = stack~items to 1 by -1
        if stack[k]~tagNameValue = name then do
          do while stack~items >= k
            stack~delete(stack~items)
          end
          leave
        end
      end
      iterate
    end
    name = .HTMLParser~nameOf(inside)
    if name == "" then iterate
    attrs = .HTMLParser~parseAttributes(substr(inside, length(name) + 1))
    /* only in a drawing or a formula does a tag close itself: <div/> is an open div */
    selfClosing = 0
    if right(inside, 1) = "/" then do
      if name = "svg" | name = "math" then selfClosing = 1
      else do k = stack~items to 1 by -1 until selfClosing
        if wordpos(stack[k]~tagNameValue, "svg math") > 0 then selfClosing = 1
      end
    end
    /* auto-close rules */
    if stack~items > 0 then do
      top = stack[stack~items]~tagNameValue
      blockStarts = "p div ul ol table h1 h2 h3 h4 h5 h6 section article header footer nav blockquote pre form hr"
      if top = "p", wordpos(name, blockStarts) > 0 then stack~delete(stack~items)
      else if top = "li", name = "li" then stack~delete(stack~items)
      else if (top = "td" | top = "th"), wordpos(name, "td th tr") > 0 then stack~delete(stack~items)
      else if top = "tr", name = "tr" then stack~delete(stack~items)
      else if top = "option", name = "option" then stack~delete(stack~items)
      else if top = "head", name = "body" then stack~delete(stack~items)
    end
    el = .DOMElement~new(name, owner)
    do a over attrs~allIndexes
      el~setAttributeValue(a, attrs[a])
    end
    if stack~items > 0 then stack[stack~items]~appendChildNode(el)
    else roots~append(el)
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
      if name = "textarea" | name = "title" then raw = .HTMLParser~decodeEntities(raw)
      if raw \== "" then el~appendChildNode(.DOMText~new(raw, owner))
      iterate
    end
    if \selfClosing, wordpos(name, .HTMLParser~voidTags) = 0 then stack~append(el)
  end
  return roots
::method addText class unguarded
  use strict arg text, stack, roots, owner
  if text == "" then return .nil
  node = .DOMText~new(.HTMLParser~decodeEntities(text), owner)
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
  attrs = .directory~new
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
      if got == "c2a0"x then got = " "                   /* as before: the lines break at it */
    end
    if got == "" then out~append("&")
    else out~append(got)
    amp = text~pos("&", i)
  end
  out~append(text~substr(i))
  return out~string

::class HTMLSerializer public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2027-01-01"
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
  out = "<" || tag
  attrs = node~attributesMap
  do a over attrs~allIndexes
    out = out || " " || a || '="' || .HTMLSerializer~escapeAttr(attrs[a]) || '"'
  end
  out = out || ">"
  if wordpos(tag, .HTMLParser~voidTags) > 0 then return out
  if node~hasContent then node = node~contentNode
  do c over node~childNodesList
    if (tag = "script" | tag = "style"), c~nodeType = 3 then out = out || c~dataValue
    else out = out || .HTMLSerializer~serialize(c)
  end
  return out || "</" || tag || ">"
::method escape class unguarded
  use strict arg text
  text = changestr("&", text, "&amp;")
  text = changestr("<", text, "&lt;")
  text = changestr(">", text, "&gt;")
  return text
::method escapeAttr class unguarded
  use strict arg text
  text = .HTMLSerializer~escape(text)
  return changestr('"', text, "&quot;")


::requires "Rexxmas.cls"
::requires "HtmlEntities.cls"
