/* Rexxmas Browser - DOM, written in ooRexx.
   Architecture/invitation Tom Dyer; code Muse (Meta Muse), 22 Dec 2026.
   A small, honest DOM: nodes are ooRexx objects, JS reaches them through
   Rexxmas's host seam (JSHostObject wrappers, cached per node so identity
   holds: document.getElementById('x') === document.querySelector('#x')). */

::class DOMNode public
::method jsHostNumbers unguarded      /* all else here is text */
  return "nodeType"
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
  return "appendChild insertBefore removeChild remove contains addEventListener removeEventListener dispatchEvent click"
::method init unguarded
  expose nodeType nodeName parentNode childNodes ownerDocument listeners jsWrapper
  use strict arg nodeType, nodeName, ownerDocument = .nil
  parentNode = .nil
  childNodes = .array~new
  listeners = .directory~new
  jsWrapper = .nil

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
  if jsWrapper~identityHash == .nil~identityHash then jsWrapper = .JSHostObject~new(self)
  return jsWrapper

::method appendChild unguarded
  expose childNodes
  use strict arg child, ...
  .DOMNode~changed
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~removeChild(child)
  child~setParent(self)
  childNodes~append(child)
  return child~jsWrapper
::method appendChildNode unguarded
  expose childNodes
  use strict arg child
  .DOMNode~changed
  if child~parentNode~identityHash \== .nil~identityHash then child~parentNode~removeChild(child)
  child~setParent(self)
  childNodes~append(child)
  return child
::method insertBefore unguarded
  expose childNodes
  use strict arg child, ref = .nil, ...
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
  else childNodes~insert(child, idx - 1)
  return child~jsWrapper
::method removeChild unguarded
  expose childNodes
  use strict arg child, ...
  .DOMNode~changed
  idx = .DOMUtil~indexOf(childNodes, child)
  if idx > 0 then do
    childNodes~remove(idx)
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
    out = out || c~textContentValue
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

::method addEventListener unguarded
  expose listeners
  use strict arg type, fn, ...
  if \listeners~hasIndex(type) then listeners[type] = .array~new
  listeners[type]~append(fn)
  return .nil
::method removeEventListener unguarded
  expose listeners
  use strict arg type, fn, ...
  if listeners~hasIndex(type) then do
    idx = .DOMUtil~indexOf(listeners[type], fn)
    if idx > 0 then listeners[type]~remove(idx)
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
      if fn~isA(.JSValue) then dummy = self~callHandlerSafe(fn, node~jsWrapper, event)
      else fn~call(event)
      if event~isImmediateStopped then leave
    end
    /* onclick-style property assigned from JS, and inline handler */
    if \event~isStopped then do
      w = node~jsWrapper
      handler = w~jsGetOwn("on" || event~eventType)
      if handler~identityHash \== .nil~identityHash, handler~isObject then ,
        dummy = self~callHandlerSafe(handler, w, event)
    end
    if event~isStopped | \event~bubbles then leave
    node = node~parentNode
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
  if interp~identityHash \== .nil~identityHash then ,
    interp~callFunction(handler, thisVal, .array~of(event~jsWrapper))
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
  if listeners~hasIndex(type) then return listeners[type]~copy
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
      return .DOMUtil~jsList(out)
    end
    when key = "children" then do
      out = .array~new
      do c over childNodes
        if c~nodeType = 1 then out~append(c~jsWrapper)
      end
      return .DOMUtil~jsList(out)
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
    when key = "textContent" then return self~textContentValue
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
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init unguarded
  expose data
  use strict arg data, owner = .nil
  self~init:super(3, "#text", owner)
::method dataValue unguarded
  expose data
  return data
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
  if key = "data" | key = "nodeValue" then do
    data = value~string
    return 1
  end
  return self~jsHostSet:super(key, value)

::class DOMEvent public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "preventDefault stopPropagation stopImmediatePropagation"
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
  if jsWrapper~identityHash == .nil~identityHash then jsWrapper = .JSHostObject~new(self)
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
    when key = "currentTarget" then do
      if currentTarget~identityHash == .nil~identityHash then return .JSNull~instance
      return currentTarget~jsWrapper
    end
    otherwise return .nil
  end

::class CSSStyleDeclaration public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "add remove toggle contains"
::method init unguarded
  expose element
  use strict arg element
::method tokens unguarded
  expose element
  return .DOMUtil~splitWords(element~classText)
::method save unguarded
  expose element
  use strict arg toks
  element~setAttributeValue("class", toks~toString("L", " "))
  return self
::method add unguarded
  use strict arg name, ...
  toks = self~tokens
  if .DOMUtil~indexOf(toks, name) = 0 then toks~append(name)
  return self~save(toks)
::method remove unguarded
  use strict arg name, ...
  toks = self~tokens
  idx = .DOMUtil~indexOf(toks, name)
  if idx > 0 then toks~remove(idx)
  return self~save(toks)
::method toggle unguarded
  use strict arg name, ...
  if self~contains(name) then do
    self~remove(name)
    return .false
  end
  self~add(name)
  return .true
::method contains unguarded
  expose element
  use strict arg name, ...
  return wordpos(name, element~classText) > 0
::method jsHostGet unguarded
  use strict arg key
  if key = "length" then return self~tokens~items
  if key = "value" then return self~tokens~toString("L", " ")
  return .nil

::class DOMElement public subclass DOMNode
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute markNumber unguarded      /* set while a screen is made */
::attribute masked unguarded          /* the host program does not want its value drawn */
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return self~jsHostMethods:super "getAttribute setAttribute hasAttribute removeAttribute querySelector querySelectorAll matches closest getElementsByTagName getElementsByClassName"
::method init unguarded
  expose tagName attributes styleDecl computedStyle classListObj styleWrapper classListWrapper classText
  use strict arg tag, owner = .nil
  tagName = lower(tag)
  self~masked = 0
  self~markNumber = 0
  classText = ""
  self~init:super(1, upper(tagName), owner)
  attributes = .directory~new
  styleDecl = .CSSStyleDeclaration~new(self)
  computedStyle = .directory~new
  classListObj = .DOMClassList~new(self)
  styleWrapper = .nil
  classListWrapper = .nil
::method tagNameValue unguarded
  expose tagName
  return tagName
::method attributesMap unguarded
  expose attributes
  return attributes
::method styleDeclaration unguarded
  expose styleDecl
  return styleDecl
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
  if lower(name) = "style" then styleDecl~setCssText(value~string)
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
::method classListObject unguarded
  expose classListObj
  return classListObj

::method descendants unguarded
  out = .array~new
  do c over self~childNodesList
    if c~nodeType = 1 then do
      out~append(c)
      do d over c~descendants
        out~append(d)
      end
    end
  end
  return out
::method querySelectorAllNodes unguarded
  use strict arg selector
  out = .array~new
  do el over self~descendants
    if .CSSSelector~matches(el, selector) then out~append(el)
  end
  return out
::method querySelector unguarded
  use strict arg selector, ...
  nodes = self~querySelectorAllNodes(selector)
  if nodes~items = 0 then return .JSNull~instance
  return nodes[1]~jsWrapper
::method querySelectorAll unguarded
  use strict arg selector, ...
  out = .array~new
  do el over self~querySelectorAllNodes(selector)
    out~append(el~jsWrapper)
  end
  return .DOMUtil~jsList(out)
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
  return .DOMUtil~jsList(out)
::method getElementsByClassName unguarded
  use strict arg name, ...
  out = .array~new
  do el over self~descendants
    if el~classListObject~contains(name) then out~append(el~jsWrapper)
  end
  return .DOMUtil~jsList(out)

::method innerHTMLValue unguarded
  out = ""
  do c over self~childNodesList
    out = out || .HTMLSerializer~serialize(c)
  end
  return out
::method setInnerHTMLValue unguarded
  use strict arg html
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
  select
    when key = "tagName" then return upper(tagName)
    when key = "localName" then return tagName
    when key = "id" then return self~getAttributeValue("id")
    when key = "className" then return self~getAttributeValue("class")
    when key = "classList" then do
      if classListWrapper~identityHash == .nil~identityHash then ,
        classListWrapper = .JSHostObject~new(classListObj)
      return classListWrapper
    end
    when key = "style" then do
      if styleWrapper~identityHash == .nil~identityHash then ,
        styleWrapper = .JSHostObject~new(styleDecl)
      return styleWrapper
    end
    when key = "innerHTML" then return self~innerHTMLValue
    when key = "outerHTML" then return self~outerHTMLValue
    when key = "value" then return self~getAttributeValue("value")
    when key = "checked" then return self~hasAttributeValue("checked") = 1
    when key = "href" then return self~getAttributeValue("href")
    when key = "src" then return self~getAttributeValue("src")
    when key = "title" then return self~getAttributeValue("title")
    otherwise return self~jsHostGet:super(key)
  end
::method jsHostSet unguarded
  use strict arg key, value
  select
    when key = "id" then do
      self~setAttributeValue("id", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "className" then do
      self~setAttributeValue("class", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "innerHTML" then do
      self~setInnerHTMLValue(.DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "value" then do
      self~setAttributeValue("value", .DOMUtil~text(value, "undefined"))
      return 1
    end
    when key = "checked" then do
      if value = .true | value = 1 then self~setAttributeValue("checked", "")
      else self~removeAttribute("checked")
      return 1
    end
    otherwise return self~jsHostSet:super(key, value)
  end

::class DOMDocument public subclass DOMElement
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute noBorders unguarded
::attribute scripting unguarded  /* the page's scripts run */
::attribute window unguarded  /* the DOMWindow, once there is one */
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return self~jsHostMethods:super "createElement createTextNode getElementById"
::method init unguarded
  expose titleText
  self~init:super("#document", .nil)
  titleText = ""
  self~window = .nil
  self~noBorders = 0
  self~scripting = 1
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
::method createElementNode unguarded
  use strict arg tag
  return .DOMElement~new(tag, self)
::method createTextNode unguarded
  use strict arg text, ...
  return .DOMText~new(.DOMUtil~text(text, "undefined", "null"), self)~jsWrapper
::method getElementById unguarded
  use strict arg id, ...
  do el over self~descendants
    if el~getAttributeValue("id") == id then return el~jsWrapper
  end
  return .JSNull~instance
::method getElementsNamed unguarded
  use strict arg tag
  out = .array~new
  do el over self~descendants
    if el~tagNameValue == tag then out~append(el)
  end
  return out
::method getElementByIdNode unguarded
  use strict arg id
  do el over self~descendants
    if el~getAttributeValue("id") == id then return el
  end
  return .nil
::method jsHostGet unguarded
  use strict arg key
  select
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
    when key = "referrer" then return ""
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

::class DOMUtil public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
::method jsList class unguarded
  use strict arg items
  arr = .JSArray~new
  do item over items
    arr~jsPushRaw(.JSConvert~ensureValue(item))
  end
  return arr
::method indexOf class unguarded
  use strict arg array, item
  idx = array~index(item)
  if idx~identityHash == .nil~identityHash then return 0
  return idx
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
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
  return out + 0

::class CSSSelector public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
    parent = element~parentNode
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
  parent = element~parentNode
  do while parent~identityHash \== .nil~identityHash
    if parent~nodeType = 1, .CSSSelector~matchPart(parent, parts, idx - 1) then return 1
    parent = parent~parentNode
  end
  return 0
::method previousElementSibling class unguarded
  use strict arg element
  sib = element~previousSiblingNode
  do while sib~identityHash \== .nil~identityHash, sib~nodeType \= 1
    sib = sib~previousSiblingNode
  end
  return sib
::method elementSiblings class unguarded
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
          j = pos(")", compound, i)
          if j = 0 then return .nil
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
  use strict arg element, compound
  return .CSSSelector~fits(element, .CSSSelector~compile(compound))
::method fits class unguarded
  use strict arg element, tests
  if tests == .nil then return 0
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
::constant KNOWNPSEUDO "first-child last-child only-child nth-child nth-last-child first-of-type last-of-type empty root not checked disabled enabled link"
::method matchPseudo class unguarded
  use strict arg element, name, arg
  if wordpos(name, "first-child last-child only-child nth-child nth-last-child first-of-type last-of-type") > 0 then do
    sibs = .CSSSelector~elementSiblings(element)
    idx = .DOMUtil~indexOf(sibs, element)
  end
  select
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
    when name = "checked" then return element~hasAttributeValue("checked")
    when name = "disabled" then return element~hasAttributeValue("disabled")
    when name = "link" then return element~tagNameValue == "a" & element~hasAttributeValue("href")
    when name = "enabled" then return \element~hasAttributeValue("disabled")
    otherwise return 0
  end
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
  else coeff = coeff + 0
  offset = 0
  if rest \== "" then offset = rest + 0
  if coeff = 0 then return idx = offset
  diff = idx - offset
  if coeff > 0, diff < 0 then return 0
  if coeff < 0, diff > 0 then return 0
  return diff // coeff = 0

::class CSSRuleIndex public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
/* The rules of a page, found by what the last part of a selector asks for:
   an element is compared with the rules it could meet, not with all. */
::method init unguarded
  expose buckets
  use strict arg rules
  buckets = .stringTable~new
  do rule over rules
    do parts over .CSSSelector~parsed(rule["selector"])
      key = .CSSSelector~keyOf(parts[parts~items]["compound"])
      if key == "" then iterate
      if parts[1]["needs"] == .nil then iterate              /* can never fit */
      if \buckets~hasIndex(key) then buckets[key] = .array~new
      buckets[key]~append(.array~of(parts, rule))
    end
  end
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

::class CSSCascade public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
::method inheritedProperties class unguarded
  return .array~of("color", "font-family", "font-size", "font-style", ,
    "font-weight", "line-height", "text-align", "visibility", ,
    "list-style-type", "white-space")
::method compute class unguarded
  use strict arg element, rules, parentComputed = .nil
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
  do candidate over rules~candidates(element)
    rule = candidate[2]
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
  decl = element~styleDeclaration~properties
  do k over decl~allIndexes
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
  return .CSSCascade~styleTree(element, rules~forPage(element), parentComputed)
::method styleTree class unguarded
  use strict arg element, rules, parentComputed
  computed = .CSSCascade~compute(element, rules, parentComputed)
  do c over element~childNodesList
    if c~nodeType = 1 then .CSSCascade~styleTree(c, rules, computed)
  end
  return computed


/* Rexxmas Browser - HTML parser and serializer, in ooRexx.
   Architecture/invitation Tom Dyer; code Muse (Meta Muse), 22 Dec 2026.
   A forgiving little parser: void elements, raw-text style/script,
   implied html/head/body, auto-closing p/li/td/tr/option, entities.
   It is not the HTML5 tree-construction algorithm and does not claim
   to be: no foster parenting, no adoption agency, no active
   formatting reconstruction. Well-formed-ish pages parse correctly. */

::class HTMLParser public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method voidTags class unguarded
  return "area base br col embed hr img input link meta param source track wbr"
::method rawTags class unguarded
  return "script style textarea title"
::method parse class unguarded
  use strict arg html
  doc = .DOMDocument~new
  nodes = .HTMLParser~parseFragment(html, doc)
  root = .nil
  do n over nodes
    if n~nodeType = 1, n~tagNameValue = "html" then root = n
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
    do c over root~childNodesList
      if c~nodeType = 1, c~tagNameValue = "head" then head = c
      if c~nodeType = 1, c~tagNameValue = "body" then body = c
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
      i = j + 3
      iterate
    end
    if substr(html, lt, 2) = "<!" | substr(html, lt, 2) = "<?" then do
      j = pos(">", html, lt)
      if j = 0 then leave
      i = j + 1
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
      name = lower(word(substr(inside, 2), 1))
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
    selfClosing = 0
    if right(inside, 1) = "/" then do
      selfClosing = 1
      inside = strip(left(inside, length(inside) - 1))
    end
    name = lower(word(inside, 1))
    if name == "" then iterate
    attrs = .HTMLParser~parseAttributes(strip(substr(inside, length(name) + 1)))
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
::method parseAttributes class unguarded
  use strict arg text
  attrs = .directory~new
  i = 1
  n = length(text)
  do while i <= n
    do while i <= n, substr(text, i, 1) <= " "
      i = i + 1
    end
    if i > n then leave
    start = i
    do while i <= n, pos(substr(text, i, 1), " =/>") = 0
      i = i + 1
    end
    name = lower(substr(text, start, i - start))
    do while i <= n, substr(text, i, 1) = " "
      i = i + 1
    end
    value = ""
    if i <= n, substr(text, i, 1) = "=" then do
      i = i + 1
      do while i <= n, substr(text, i, 1) = " "
        i = i + 1
      end
      if i <= n, (substr(text, i, 1) = '"' | substr(text, i, 1) = "'") then do
        quote = substr(text, i, 1)
        j = pos(quote, text, i + 1)
        if j = 0 then j = n + 1
        value = substr(text, i + 1, j - i - 1)
        i = j + 1
      end
      else do
        start = i
        do while i <= n, substr(text, i, 1) > " "
          i = i + 1
        end
        value = substr(text, start, i - start)
      end
    end
    if name \== "" then attrs[name] = .HTMLParser~decodeEntities(value)
  end
  return attrs
::method decodeEntities class unguarded
  use strict arg text
  if pos("&", text) = 0 then return text
  out = ""
  i = 1
  n = length(text)
  do while i <= n
    amp = pos("&", text, i)
    if amp = 0 then do
      out = out || substr(text, i)
      leave
    end
    out = out || substr(text, i, amp - i)
    semi = pos(";", text, amp)
    if semi = 0 | semi - amp > 12 then do
      out = out || "&"
      i = amp + 1
      iterate
    end
    entity = substr(text, amp + 1, semi - amp - 1)
    select
      when entity = "amp" then out = out || "&"
      when entity = "lt" then out = out || "<"
      when entity = "gt" then out = out || ">"
      when entity = "quot" then out = out || '"'
      when entity = "apos" then out = out || "'"
      when entity = "nbsp" then out = out || " "
      when entity = "copy" then out = out || "(c)"
      when entity = "mdash" then out = out || "--"
      when entity = "ndash" then out = out || "-"
      when entity = "hellip" then out = out || "..."
      when left(entity, 2) = "#x" | left(entity, 2) = "#X" then do
        code = x2d(substr(entity, 3))
        out = out || .HTMLParser~codepointToUtf8(code)
      end
      when left(entity, 1) = "#" then do
        code = substr(entity, 2)
        if datatype(code, "W") then out = out || .HTMLParser~codepointToUtf8(code)
        else out = out || "&" || entity || ";"
      end
      otherwise out = out || "&" || entity || ";"
    end
    i = semi + 1
  end
  return out
::method codepointToUtf8 class unguarded
  use strict arg code
  if code < 128 then return d2c(code)
  if code < 2048 then return d2c(192 + code % 64) || d2c(128 + code // 64)
  if code < 65536 then return d2c(224 + code % 4096) || d2c(128 + (code % 64) // 64) || d2c(128 + code // 64)
  return "?"

::class HTMLSerializer public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method serialize class unguarded
  use strict arg node
  if node~nodeType = 3 then return .HTMLSerializer~escape(node~dataValue)
  if node~nodeType = 9 then do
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
