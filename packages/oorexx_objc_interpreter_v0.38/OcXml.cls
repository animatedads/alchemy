/* OcXml.cls -- the XML tree of Foundation: NSXMLNode, NSXMLElement, NSXMLDocument, and XPath 1.0 over it.
 *  A node is an object whose data has: kind, name, text, uri, held (its children), attrs, spaces (its namespaces), up (an array of its one parent, not kept).
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2027-01-01. */
::requires "OcSundry.cls"
::options digits 60
::class OcXml public subclass OcSundry
::constant module_version "0.38"
::constant module_lastChanged "2027-01-01"
::constant XMC_NSXMLNode "attributeWithName:stringValue: attributeWithName:URI:stringValue: commentWithStringValue: document documentWithRootElement: elementWithName: elementWithName:children:attributes: elementWithName:URI: elementWithName:stringValue: localNameForName: namespaceWithName:stringValue: predefinedNamespaceForPrefix: prefixForName: processingInstructionWithName:stringValue: textWithStringValue:"
::constant XMI_NSXMLNode "init initWithKind: initWithKind:options: childAtIndex: childCount children detach index level localName kind name nextNode nextSibling nodesForXPath:error: objectValue parent prefix previousNode previousSibling rootDocument setName: setObjectValue: setStringValue: setStringValue:resolvingEntities: setURI: stringValue URI XPath XMLString XMLStringWithOptions: description copy copyWithZone: isEqual: hash"
::constant XMI_NSXMLElement "init initWithName: initWithName:URI: initWithName:stringValue: initWithXMLString:error: elementsForName: elementsForLocalName:URI: addAttribute: removeAttributeForName: setAttributes: setAttributesWithDictionary: setAttributesAsDictionary: attributes attributeForName: attributeForLocalName:URI: addNamespace: removeNamespaceForPrefix: setNamespaces: namespaces namespaceForPrefix: resolveNamespaceForName: resolvePrefixForNamespaceURI: insertChild:atIndex: insertChildren:atIndex: removeChildAtIndex: setChildren: addChild: replaceChildAtIndex:withNode: normalizeAdjacentTextNodesPreservingCDATA:"
::constant XMI_NSXMLDocument "init initWithContentsOfURL:options:error: initWithData:options:error: initWithRootElement: initWithXMLString:options:error: characterEncoding setCharacterEncoding: documentContentKind setDocumentContentKind: isStandalone setStandalone: version setVersion: MIMEType setMIMEType: rootElement setRootElement: XMLData XMLDataWithOptions: insertChild:atIndex: insertChildren:atIndex: removeChildAtIndex: setChildren: addChild: replaceChildAtIndex:withNode:"
::constant xmlKinds "NSXMLInvalidKind NSXMLDocumentKind NSXMLElementKind NSXMLAttributeKind NSXMLNamespaceKind NSXMLProcessingInstructionKind NSXMLCommentKind NSXMLTextKind NSXMLDTDKind NSXMLEntityDeclarationKind NSXMLAttributeDeclarationKind NSXMLElementDeclarationKind NSXMLNotationDeclarationKind"
::constant xmlBits "NSXMLNodeIsCDATA=0 NSXMLNodeExpandEmptyElement=1 NSXMLNodeCompactEmptyElement=2 NSXMLNodeUseSingleQuotes=3 NSXMLNodeUseDoubleQuotes=4 NSXMLNodeNeverEscapeContents=5 NSXMLDocumentTidyHTML=9 NSXMLDocumentTidyXML=10 NSXMLDocumentValidate=13 NSXMLNodeLoadExternalEntitiesAlways=14 NSXMLNodeLoadExternalEntitiesSameOriginOnly=15 NSXMLDocumentXInclude=16 NSXMLNodePrettyPrint=17 NSXMLDocumentIncludeContentTypeDeclaration=18 NSXMLNodeLoadExternalEntitiesNever=19 NSXMLNodePreserveNamespaceOrder=20 NSXMLNodePreserveAttributeOrder=21 NSXMLNodePreserveEntities=22 NSXMLNodePreservePrefixes=23 NSXMLNodePreserveCDATA=24 NSXMLNodePreserveWhitespace=25 NSXMLNodePreserveDTD=26 NSXMLNodePreserveCharacterReferences=27 NSXMLNodePromoteSignificantWhitespace=28"
::constant xmlSums "NSXMLNodeOptionsNone=0 NSXMLNodePreserveEmptyElements=6 NSXMLNodePreserveQuotes=24 NSXMLNodePreserveAll=4293918750 NSXMLDocumentXMLKind=0 NSXMLDocumentXHTMLKind=1 NSXMLDocumentHTMLKind=2 NSXMLDocumentTextKind=3"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "XMI_"; if ofClass then k = "XMC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" ")); return l
::method moreConstant unguarded
  use strict arg w
  if w~left(5) == "NSXML" then do
    i = wordpos(w, self~xmlKinds); if i > 0 then return .OcV~new("ulong", i - 1)
    p = (" " || self~xmlBits)~pos(" " || w || "="); if p > 0 then return .OcV~new("ulong", 2 ** self~xmlBits~substr(p + w~length + 1)~word(1))
    p = (" " || self~xmlSums)~pos(" " || w || "="); if p > 0 then return .OcV~new("ulong", self~xmlSums~substr(p + w~length + 1)~word(1) + 0)
  end
  return self~moreConstant:super(w)
/* what a node keeps; whoever outlives it has no parent any more */
::method partsMore unguarded
  use strict arg o
  r = self~partsMore:super(o); d = o~data
  if o~cls~name~left(5) == "NSXML" & d~isA(.directory) then if d~hasIndex("kind") then do
    r~appendAll(d["attrs"]); r~appendAll(d["spaces"])
    if o~dying then do l over .array~of(d["held"], d["attrs"], d["spaces"]); do x over l; if \x~dead & x~rc \= 1 then do; self~xmlSettle(x); x~data["up"] = .array~new; self~markTouched(x); end; end; end
  end
  return r
::method moreEdges unguarded
  use strict arg o, r
  self~moreEdges:super(o, r); d = o~data
  if o~cls~name~left(5) == "NSXML" & d~isA(.directory) then if d~hasIndex("kind") then do k over .array~of("held", "attrs", "spaces"); do x over d[k]; r~append(.array~of(x, "inside" k)); end; end

/* ---- making ---- */
::method xmlFill private unguarded
  use strict arg o, kind, name = .nil, text = ""
  d = .directory~new; o~data = d; d["kind"] = kind; d["name"] = name; d["text"] = text; d["uri"] = .nil; d["cdata"] = .false
  d["held"] = .array~new; d["attrs"] = .array~new; d["spaces"] = .array~new; d["up"] = .array~new
  if kind = 1 then do; d["version"] = .nil; d["encoding"] = .nil; d["alone"] = .nil; d["content"] = 0; d["mime"] = .nil; d["doctype"] = .nil; end
  self~markTouched(o); return o
::method xmlNew private unguarded
  use strict arg kind, name = .nil, text = ""
  cls = "NSXMLNode"; if kind = 1 then cls = "NSXMLDocument"; if kind = 2 then cls = "NSXMLElement"
  return self~xmlFill(self~fresh(self~create(cls)), kind, name, text)
::method treeText private unguarded                     /* the text of an NSString given, or .nil */
  use strict arg v
  if v~v == .nil then return .nil; return self~text(v~v)
::method xmlOr private unguarded
  use strict arg v
  s = self~treeText(v); if s == .nil then return ""; return s
::method xmlGiven private unguarded                    /* a node given as an argument */
  use strict arg v, who
  if v~v == .nil then self~throwNew("NSInternalInconsistencyException", who || ": the node is nil")
  if \self~xmlIs(v~v) then self~throwNew("NSInternalInconsistencyException", who || ": not an NSXMLNode")
  return v~v
::method xmlIs unguarded
  use strict arg x
  if \x~isA(.OcObject) then return .false; if x~cls~name~left(5) \== "NSXML" | \x~data~isA(.directory) then return .false; return x~data~hasIndex("kind")
::method xmlData unguarded                             /* the data of a node that has been set up */
  use strict arg o
  if \o~data~isA(.directory) then self~refuse("NOT_HERE", self~article(o~cls~name) "that was never sent init"); return o~data
::method xc_nsxmlnode_attributeWithName_stringValue_ unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(3, self~xmlOr(args[1]), self~xmlOr(args[2])))
::method xc_nsxmlnode_attributeWithName_URI_stringValue_ unguarded
  use strict arg c, args
  o = self~xmlNew(3, self~xmlOr(args[1]), self~xmlOr(args[3])); o~data["uri"] = self~treeText(args[2]); return self~selfAs(o)
::method xc_nsxmlnode_commentWithStringValue_ unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(6, .nil, self~xmlOr(args[1])))
::method xc_nsxmlnode_textWithStringValue_ unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(7, .nil, self~xmlOr(args[1])))
::method xc_nsxmlnode_processingInstructionWithName_stringValue_ unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(5, self~xmlOr(args[1]), self~xmlOr(args[2])))
::method xc_nsxmlnode_namespaceWithName_stringValue_ unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(4, self~xmlOr(args[1]), self~xmlOr(args[2])))
::method xc_nsxmlnode_document unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(1))
::method xc_nsxmlnode_documentWithRootElement_ unguarded
  use strict arg c, args
  o = self~xmlNew(1); o~data["version"] = "1.0"; if args[1]~v \== .nil then self~xmlPut(o, self~xmlGiven(args[1], "documentWithRootElement:"), 1); return self~selfAs(o)
::method xc_nsxmlnode_elementWithName_ unguarded
  use strict arg c, args
  return self~selfAs(self~xmlNew(2, self~xmlOr(args[1])))
::method xc_nsxmlnode_elementWithName_URI_ unguarded
  use strict arg c, args
  o = self~xmlNew(2, self~xmlOr(args[1])); o~data["uri"] = self~treeText(args[2]); return self~selfAs(o)
::method xc_nsxmlnode_elementWithName_stringValue_ unguarded
  use strict arg c, args
  o = self~xmlNew(2, self~xmlOr(args[1])); self~xmlSay(o, self~treeText(args[2])); return self~selfAs(o)
::method xc_nsxmlnode_elementWithName_children_attributes_ unguarded
  use strict arg c, args
  o = self~xmlNew(2, self~xmlOr(args[1])); self~xmlAll(o, args[2], 1); self~xi_nsxmlelement_setAttributes_(o, .array~of(args[3])); return self~selfAs(o)
::method xc_nsxmlnode_localNameForName_ unguarded
  use strict arg c, args
  s = self~xmlOr(args[1]); return self~ns(s~substr(s~pos(":") + 1))
::method xc_nsxmlnode_prefixForName_ unguarded
  use strict arg c, args
  s = self~xmlOr(args[1]); return self~ns(s~left(max(0, s~pos(":") - 1)))
::method xc_nsxmlnode_predefinedNamespaceForPrefix_ unguarded
  use strict arg c, args
  u = self~xmlKnown(self~xmlOr(args[1])); if u == .nil then return self~nilObject; return self~selfAs(self~xmlNew(4, self~xmlOr(args[1]), u))
::method xmlKnown unguarded
  use strict arg p
  select case p
    when "xml" then return "http://www.w3.org/XML/1998/namespace"
    when "xs" then return "http://www.w3.org/2001/XMLSchema"
    when "xsi" then return "http://www.w3.org/2001/XMLSchema-instance"
    otherwise return .nil
  end
::method xi_nsxmlnode_init unguarded
  use strict arg o, args
  return self~selfAs(self~xmlFill(o, 0))
::method xi_nsxmlnode_initWithKind_ unguarded
  use strict arg o, args
  return self~xi_nsxmlnode_initWithKind_options_(o, .array~of(args[1], .OcV~new("ulong", 0)))
::method xi_nsxmlnode_initWithKind_options_ unguarded
  use strict arg o, args
  k = args[1]~v; if k >= 8 & k <= 12 then self~refuse("NOT_HERE", "a node of a document type definition (NSXMLDTD, NSXMLDTDNode)"); if k > 12 | k < 0 then k = 0
  if k = 1 then o~cls = self~classNamed("NSXMLDocument"); if k = 2 then o~cls = self~classNamed("NSXMLElement")
  n = .nil; if wordpos(k, "2 3 4 5") > 0 then n = ""; self~xmlFill(o, k, n); if k = 7 then o~data["cdata"] = args[2]~v // 2 = 1; return self~selfAs(o)
::method xi_nsxmlelement_init unguarded
  use strict arg o, args
  return self~selfAs(self~xmlFill(o, 2, ""))
::method xi_nsxmlelement_initWithName_ unguarded
  use strict arg o, args
  return self~selfAs(self~xmlFill(o, 2, self~xmlOr(args[1])))
::method xi_nsxmlelement_initWithName_URI_ unguarded
  use strict arg o, args
  self~xmlFill(o, 2, self~xmlOr(args[1])); o~data["uri"] = self~treeText(args[2]); return self~selfAs(o)
::method xi_nsxmlelement_initWithName_stringValue_ unguarded
  use strict arg o, args
  self~xmlFill(o, 2, self~xmlOr(args[1])); self~xmlSay(o, self~treeText(args[2])); return self~selfAs(o)
::method xi_nsxmlelement_initWithXMLString_error_ unguarded
  use strict arg o, args
  t = self~treeText(args[1]); if t == .nil then self~throwNew("NSInvalidArgumentException", "-[NSXMLElement initWithXMLString:error:]: nil string")
  w = self~xmlNew(1); bad = self~xmlRead(w, t, 0); if bad \= 0 then return self~xmlBad(bad, args[2], "NSXMLElement")
  do x over w~data["held"]; if x~data["kind"] = 2 then r = x; end
  self~xmlSettle(r); self~xmlFill(o, 2, r~data["name"]); o~data["uri"] = r~data["uri"]
  do k over .array~of("held", "attrs", "spaces"); o~data[k] = r~data[k]; r~data[k] = .array~new; do x over o~data[k]; x~data["up"] = .array~of(o); end; end
  self~markTouched(r); return self~selfAs(o)
::method xi_nsxmldocument_init unguarded
  use strict arg o, args
  return self~selfAs(self~xmlFill(o, 1))
::method xi_nsxmldocument_initWithRootElement_ unguarded
  use strict arg o, args
  self~xmlFill(o, 1); o~data["version"] = "1.0"
  if args[1]~v \== .nil then do; r = self~xmlGiven(args[1], "initWithRootElement:"); if r~data["kind"] \= 2 then self~throwNew("NSInternalInconsistencyException", "initWithRootElement: the root must be an element"); self~xmlPut(o, r, 1); end
  return self~selfAs(o)
::method xi_nsxmldocument_initWithXMLString_options_error_ unguarded
  use strict arg o, args
  t = self~treeText(args[1]); if t == .nil then self~throwNew("NSInvalidArgumentException", "-[NSXMLDocument initWithXMLString:options:error:]: nil string")
  return self~xmlDoc(o, t, args[2]~v, args[3])
::method xi_nsxmldocument_initWithData_options_error_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "-[NSXMLDocument initWithData:options:error:]: nil data")
  if \self~kindOf(args[1]~v, "NSData") then self~throwNew("NSInvalidArgumentException", "-[NSXMLDocument initWithData:options:error:]: not an NSData")
  return self~xmlDoc(o, args[1]~v~data~string, args[2]~v, args[3])
::method xi_nsxmldocument_initWithContentsOfURL_options_error_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "-[NSXMLDocument initWithContentsOfURL:options:error:]: nil URL")
  f = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithContentsOfURL:options:error:", .array~of(args[1], .OcV~new("ulong", 0), args[3])); if f~v == .nil then return .OcV~new("@NSXMLDocument", .nil)
  r = self~xmlDoc(o, f~v~data~string, args[2]~v, args[3]); if r~v \== .nil then o~data["uri"] = self~text(self~send(args[1], "absoluteString", .array~new)~v); return r
::method xmlDoc private unguarded
  use strict arg o, t, how, place
  if how % 512 // 4 > 0 then self~refuse("NOT_HERE", "NSXMLDocumentTidyHTML and NSXMLDocumentTidyXML: nothing here puts broken markup right"); if how % 8192 // 2 = 1 then self~refuse("NOT_HERE", "NSXMLDocumentValidate: no document type definition is read here"); if how % 65536 // 2 = 1 then self~refuse("NOT_HERE", "NSXMLDocumentXInclude")
  self~xmlFill(o, 1); bad = self~xmlRead(o, t, how); if bad = 0 then return self~selfAs(o)
  l = o~data["held"]; o~data["held"] = .array~new; do x over l; x~data["up"] = .array~new; self~drop(x); end; return self~xmlBad(bad, place, "NSXMLDocument")
::method xmlBad private unguarded
  use strict arg bad, place, cls
  self~note("XML_ERROR", "the document has an error, and the init answers nil; the number of the error is the parser's, its words here are not those of a Mac")
  if place~v \== .nil then self~store(self~pointed(self~typedAgain(place)), .OcV~new("@NSError", self~errorNow("NSXMLParserErrorDomain", bad, "The operation couldn" || "e28099"x || "t be completed. (NSXMLParserErrorDomain error" bad || ".)")))
  return .OcV~new("@" || cls, .nil)

/* ---- reading: 0, or the number of the error ---- */
::method xmlRead private unguarded
  use strict arg o, s, how
  s = s~changeStr("0d0a"x, "0a"x)~changeStr("0d"x, "0a"x); white = "20090a"x; i = 1; keepWhite = how % 33554432 // 2 = 1; keepData = how % 16777216 // 2 = 1
  if s~left(3) == "efbbbf"x then i = 4; if s~left(2) == "feff"x | s~left(2) == "fffe"x then self~refuse("NOT_HERE", "XML in UTF-16: UTF-8 is here"); if s~strip("B", white) == "" then return 4
  d = o~data; d["version"] = "1.0"
  if s~substr(i, 5) == "<?xml" & white~pos(s~substr(i + 5, 1)) > 0 then do
    e = s~pos("?>", i); if e = 0 then return 57; h = s~substr(i + 5, e - i - 5)
    v = self~xmlTold(h, "version"); if v == .nil then return 96; d["version"] = v; v = self~xmlTold(h, "encoding"); d["encoding"] = v; if v \== .nil then if wordpos(v~upper, "UTF-8 US-ASCII ASCII") = 0 then self~refuse("NOT_HERE", "XML in" v || ": UTF-8 is here")
    v = self~xmlTold(h, "standalone"); if v \== .nil then d["alone"] = v == "yes"; i = e + 2
  end
  at = o; open = .array~new; seen = .false; spaces = .array~new; saves = .false
  do while i <= s~length
    p = s~pos("<", i); if p = 0 then p = s~length + 1
    if p > i then do
      t = s~substr(i, p - i); i = p; blank = t~strip("B", white) == ""
      if at == o then do; if blank then iterate; if seen then return 5; return 4; end
      if t~pos("]]>") > 0 then return 62
      if \blank then do; t = self~treePlain(t); if t~isA(.array) then return t[1]; end
      else if \keepWhite & \self~xmlSaves(at) then do
        k = at~data["held"]; last = .nil; if k~items > 0 then last = k~lastItem            /* blanks between elements are left out, those of a mixed text stay */
        select
          when last == .nil then if s~substr(i, 2) \== "</" then iterate
          when last~data["kind"] = 7 | k[1]~data["kind"] = 7 then nop
          otherwise iterate
        end
      end
      self~xmlGrow(at, t); iterate
    end
    select
      when s~substr(i, 4) == "<!--" then do; e = s~pos("-->", i + 4); if e = 0 then return 45; t = s~substr(i + 4, e - i - 4); if t~pos("--") > 0 then return 80; self~xmlHang(at, self~xmlNew(6, .nil, t)); i = e + 3; end
      when s~substr(i, 9) == "<![CDATA[" then do; e = s~pos("]]>", i); if e = 0 then return 63; if at == o then return 4; t = s~substr(i + 9, e - i - 9); i = e + 3
        if keepData then do; n = self~xmlNew(7, .nil, t); n~data["cdata"] = .true; self~xmlHang(at, n); end; else if t \== "" then self~xmlGrow(at, t); end
      when s~substr(i, 2) == "<?" then do; e = s~pos("?>", i); if e = 0 then return 47; parse value s~substr(i + 2, e - i - 2)~translate(" ", "0a09"x) with n .; t = s~substr(i + 2 + n~length, e - i - 2 - n~length)~strip("L", white)
        if n~lower == "xml" then return 64; if self~xmlName(n || " ", 1) \== n | n == "" then return 46; self~xmlHang(at, self~xmlNew(5, n, t)); i = e + 2; end
      when s~substr(i, 9) == "<!DOCTYPE" then do; e = s~pos(">", i); if e = 0 then return 61; if at \== o | seen then return 4; t = s~substr(i, e - i + 1)
        if t~pos("[") > 0 then self~refuse("NOT_HERE", "a DOCTYPE with declarations in it"); d["doctype"] = t; i = e + 1; end
      when s~substr(i, 2) == "</" then do
        n = self~xmlName(s, i + 2); j = s~verify(white, , i + 2 + n~length); if j = 0 then return 73; if s~subchar(j) \== ">" then return 73
        if at == o then return 5; if at~data["name"] \== n then return 76; i = j + 1; at = open~delete(open~items)
      end
      otherwise do
        n = self~xmlName(s, i + 1); if n == "" then return 68; if at == o then if seen then return 5
        x = self~xmlNew(2, n); j = i + 1 + n~length; names = .set~new; empty = .false
        do forever
          k = j; j = s~verify(white, , k); if j = 0 then return 73
          if s~subchar(j) == ">" then do; j = j + 1; leave; end; if s~substr(j, 2) == "/>" then do; empty = .true; j = j + 2; leave; end
          if j = k then return 65; a = self~xmlName(s, j); if a == "" then return 68; j = s~verify(white, , j + a~length); if j = 0 then return 41
          if s~subchar(j) \== "=" then return 41; j = s~verify(white, , j + 1); if j = 0 then return 39; q = s~subchar(j); if q \== '"' & q \== "'" then return 39
          e = s~pos(q, j + 1); if e = 0 then return 40; v = s~substr(j + 1, e - j - 1); if v~pos("<") > 0 then return 38; v = self~treePlain(v~translate("  ", "0a09"x)); if v~isA(.array) then return v[1]
          if names~hasIndex(a) then return 42; names~put(a); j = e + 1
          if a == "xmlns" | a~left(6) == "xmlns:" then do; y = self~xmlNew(4, a~substr(7), v); self~keep(y); y~data["up"] = .array~of(x); x~data["spaces"]~append(y); end
          else do; y = self~xmlNew(3, a, v); self~keep(y); y~data["up"] = .array~of(x); x~data["attrs"]~append(y); end
        end
        self~xmlHang(at, x); if at == o then seen = .true; if \empty then do; open~append(at); at = x; end; i = j
      end
    end
  end
  if at \== o then return 77; if \seen then return 4; self~xmlPrefixes(o); return 0
::method xmlPrefixes private unguarded                 /* a prefix without a namespace is told, and read all the same */
  use strict arg o
  do x over o~data["held"]; if x~data["kind"] = 2 then do
    do y over x~data["attrs"]~copy~~append(x); n = y~data["name"]; if n~pos(":") > 0 then if self~xmlUri(y) == .nil then self~note("XML_PREFIX", "the prefix" n~left(n~pos(":") - 1) "has no namespace"); end
    self~xmlPrefixes(x)
  end; end
::method xmlSaves private unguarded                    /* xml:space="preserve" here or above */
  use strict arg x
  do while x \== .nil
    do a over x~data["attrs"]; if a~data["name"] == "xml:space" then return a~data["text"] == "preserve"; end
    x = self~xmlUp(x)
  end
  return .false
::method xmlTold private unguarded                     /* NAME="value" of an XML declaration, or .nil */
  use strict arg h, n
  p = h~pos(n); if p = 0 then return .nil; v = h~substr(p + n~length)~strip("L", "20090a"x); if v~left(1) \== "=" then return .nil; v = v~substr(2)~strip("L", "20090a"x); q = v~left(1); if q \== '"' & q \== "'" then return .nil
  e = v~pos(q, 2); if e = 0 then return .nil; return v~substr(2, e - 2)
::method treePlain private unguarded                    /* the references of a text put in, or an array of the error's number */
  use strict arg t
  r = ""
  do while t~pos("&") > 0
    parse var t x "&" t; if t~pos(";") = 0 then return .array~of(23); parse var t y ";" t; if y == "" then return .array~of(68); z = self~xmlSign(y); if z == .nil then do; if y~left(1) == "#" then return .array~of(8); return .array~of(26); end; r = r || x || z
  end
  return r || t
::method xmlGrow private unguarded                     /* text goes on where there is text already */
  use strict arg at, t
  k = at~data["held"]; if k~items > 0 then if k~lastItem~data["kind"] = 7 & \k~lastItem~data["cdata"] then do; k~lastItem~data["text"] = k~lastItem~data["text"] || t; return; end
  self~xmlHang(at, self~xmlNew(7, .nil, t))
::method xmlHang private unguarded
  use strict arg at, x
  self~keep(x); x~data["up"] = .array~of(at); at~data["held"]~append(x)

/* ---- where a node stands ---- */
::method xmlUp unguarded
  use strict arg o
  u = o~data["up"]; if u~items = 0 then return .nil; return u[1]
::method xmlTop unguarded
  use strict arg o
  do forever; u = self~xmlUp(o); if u == .nil then return o; o = u; end
::method xmlAmong unguarded                            /* its place among its siblings, from 1; 0 for attributes, namespaces and those alone */
  use strict arg o
  u = self~xmlUp(o); if u == .nil then return 0; if wordpos(o~data["kind"], "3 4") > 0 then return 0; l = u~data["held"]; do i = 1 to l~items; if l[i] == o then return i; end; return 0
::method xmlNear private unguarded
  use strict arg o, step
  i = self~xmlAmong(o); if i = 0 then return .nil; l = self~xmlUp(o)~data["held"]; i = i + step; if i < 1 | i > l~items then return .nil; return l[i]
::method xmlUri unguarded                              /* the namespace of an element or an attribute, or .nil */
  use strict arg o
  d = o~data; if d["uri"] \== .nil then return d["uri"]; if wordpos(d["kind"], "2 3") = 0 then return .nil
  n = d["name"]; p = n~left(max(0, n~pos(":") - 1)); if d["kind"] = 3 & p == "" then return .nil
  x = o; if d["kind"] = 3 then x = self~xmlUp(o)
  do while x \== .nil
    do y over x~data["spaces"]; if y~data["name"] == p then do; if y~data["text"] == "" then return .nil; return y~data["text"]; end; end
    x = self~xmlUp(x)
  end
  return self~xmlKnown(p)
::method xmlSettle private unguarded                   /* before it is taken out: what it has from above it takes along */
  use strict arg o
  d = o~data; if wordpos(d["kind"], "2 3") = 0 then return
  if d["uri"] == .nil then d["uri"] = self~xmlUri(o); do x over d["attrs"]; self~xmlSettle(x); end; do x over d["held"]; self~xmlSettle(x); end
::method xmlString unguarded                           /* the string value; an element's has the comments in it, as on a Mac */
  use strict arg o
  d = o~data; if d["kind"] \= 1 & d["kind"] \= 2 then return d["text"]; r = .mutableBuffer~new; do x over d["held"]; if x~data["kind"] \= 5 then r~append(self~xmlString(x)); end; return r~string

/* ---- putting in and taking out ---- */
::method xmlPut private unguarded
  use strict arg o, x, i
  k = x~data["kind"]; if wordpos(k, "0 1 3 4") > 0 then self~throwNew("NSInternalInconsistencyException", "a node of this kind cannot be a child: an attribute, a namespace, a document or a node without a kind")
  if self~xmlUp(x) \== .nil then self~throwNew("NSInternalInconsistencyException", "Cannot add a child that has a parent; detach or copy first")
  if o~data["kind"] = 1 & k = 7 then self~throwNew("NSInternalInconsistencyException", "a document has no text of its own")
  l = o~data["held"]; if i < 1 | i > l~items + 1 then self~throwNew("NSInternalInconsistencyException", "index" (i - 1) "is beyond the" l~items "child(ren)")
  y = o; do while y \== .nil; if y == x then self~throwNew("NSInternalInconsistencyException", "a node cannot be put inside itself"); y = self~xmlUp(y); end
  self~keep(x); if i = 1 then l~insert(x, .nil); else l~insert(x, i - 1); x~data["up"] = .array~of(o); self~markTouched(o); self~markTouched(x)
::method xmlTake private unguarded                     /* out of one of the three lists */
  use strict arg o, x, k
  if k == "spaces" then self~xmlSettle(o)               /* whoever is in the namespace stays in it */
  l = o~data[k]; do i = 1 to l~items; if l[i] == x then do; self~xmlSettle(x); l~delete(i); x~data["up"] = .array~new; self~markTouched(o); self~markTouched(x); if self~arc then self~later(self~xmlKept(x)); self~drop(x); return; end; end
::method xmlKept private unguarded
  use strict arg x
  self~keep(x); return x
::method xmlAll private unguarded
  use strict arg o, v, i
  if v~v == .nil then return; do x over self~xmlItems(v~v); self~xmlPut(o, self~xmlGiven(.OcV~new("@", x), "insertChildren:"), i); i = i + 1; end
::method xmlItems private unguarded
  use strict arg a
  if \self~kindOf(a, "NSArray") then self~throwNew("NSInvalidArgumentException", "an NSArray of nodes is asked for"); return a~data~makeArray
::method xmlClear private unguarded
  use strict arg o, k = "held"
  do x over o~data[k]~copy; self~xmlTake(o, x, k); end
::method xmlSay private unguarded                      /* setStringValue: */
  use strict arg o, t
  d = o~data; self~put2(o, "obj", .nil)
  if d["kind"] = 1 then return
  if d["kind"] = 2 then do; self~xmlClear(o); if t \== .nil then if t \== "" then self~xmlPut(o, self~xmlNew(7, .nil, t), 1); return; end
  if t == .nil then t = ""; d["text"] = t; self~markTouched(o)
::method xi_nsxmlelement_addChild_ unguarded
  use strict arg o, args
  self~xmlPut(o, self~xmlGiven(args[1], "addChild:"), self~xmlData(o)["held"]~items + 1); return self~void
::method xi_nsxmlelement_insertChild_atIndex_ unguarded
  use strict arg o, args
  self~xmlPut(o, self~xmlGiven(args[1], "insertChild:atIndex:"), args[2]~v + 1); return self~void
::method xi_nsxmlelement_insertChildren_atIndex_ unguarded
  use strict arg o, args
  self~xmlAll(o, args[1], args[2]~v + 1); return self~void
::method xi_nsxmlelement_removeChildAtIndex_ unguarded
  use strict arg o, args
  l = o~data["held"]; i = args[1]~v; if i >= l~items | i < 0 then self~throwNew("NSRangeException", "index" i "is beyond the" l~items "child(ren)"); self~xmlTake(o, l[i + 1], "held"); return self~void
::method xi_nsxmlelement_setChildren_ unguarded
  use strict arg o, args
  self~xmlClear(o); self~xmlAll(o, args[1], 1); return self~void
::method xi_nsxmlelement_replaceChildAtIndex_withNode_ unguarded
  use strict arg o, args
  x = self~xmlGiven(args[2], "replaceChildAtIndex:withNode:"); self~xi_nsxmlelement_removeChildAtIndex_(o, .array~of(args[1])); self~xmlPut(o, x, args[1]~v + 1); return self~void
::method xi_nsxmlelement_normalizeAdjacentTextNodesPreservingCDATA_ unguarded
  use strict arg o, args
  l = o~data["held"]; whole = \self~truth(args[1]); i = 1
  do while i <= l~items
    x = l[i]; d = x~data
    if d["kind"] = 2 then self~xi_nsxmlelement_normalizeAdjacentTextNodesPreservingCDATA_(x, args)
    if d["kind"] = 7 & (whole | \d["cdata"]) then do
      do while i < l~items; y = l[i + 1]; if y~data["kind"] \= 7 | (\whole & y~data["cdata"]) then leave; d["text"] = d["text"] || y~data["text"]; self~markTouched(x); self~xmlTake(o, y, "held"); end
      d["cdata"] = .false; if d["text"] == "" then do; self~xmlTake(o, x, "held"); iterate; end
    end
    i = i + 1
  end
  return self~void
::method xi_nsxmldocument_addChild_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_addChild_(o, args)
::method xi_nsxmldocument_insertChild_atIndex_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_insertChild_atIndex_(o, args)
::method xi_nsxmldocument_insertChildren_atIndex_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_insertChildren_atIndex_(o, args)
::method xi_nsxmldocument_removeChildAtIndex_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_removeChildAtIndex_(o, args)
::method xi_nsxmldocument_setChildren_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_setChildren_(o, args)
::method xi_nsxmldocument_replaceChildAtIndex_withNode_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_replaceChildAtIndex_withNode_(o, args)
::method xi_nsxmldocument_setRootElement_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~void; x = self~xmlGiven(args[1], "setRootElement:"); if x~data["kind"] \= 2 then self~throwNew("NSInternalInconsistencyException", "setRootElement: the root must be an element")
  self~xmlClear(o); self~xmlPut(o, x, 1); return self~void
::method xi_nsxmldocument_rootElement unguarded
  use strict arg o, args
  do x over self~xmlData(o)["held"]; if x~data["kind"] = 2 then return .OcV~new("@NSXMLElement", self~lent(x)~v); end; return .OcV~new("@NSXMLElement", .nil)
::method xi_nsxmlnode_detach unguarded
  use strict arg o, args
  u = self~xmlUp(o); if u \== .nil then do k over .array~of("held", "attrs", "spaces"); self~xmlTake(u, o, k); end; return self~void

/* ---- attributes and namespaces ---- */
::method xmlNamed private unguarded                    /* of a list, the one of that name */
  use strict arg l, n
  do x over l; if x~data["name"] == n then return x; end; return .nil
::method xmlLend private unguarded
  use strict arg x, cls = "NSXMLNode"
  if x == .nil then return .OcV~new("@" || cls, .nil); return .OcV~new("@" || cls, self~lent(x)~v)
::method xmlJoin private unguarded
  use strict arg o, x, k, want
  if x~data["kind"] \= want then self~throwNew("NSInternalInconsistencyException", "a node of another kind is given as" word("x x an an", want) word("x x attribute namespace", want)); if self~xmlUp(x) \== .nil then self~throwNew("NSInternalInconsistencyException", "Cannot add a node that has a parent; detach or copy first")
  was = self~xmlNamed(o~data[k], x~data["name"]); if was \== .nil then do; if want = 4 then return; end
  l = o~data[k]; self~keep(x); x~data["up"] = .array~of(o); i = 0; if was \== .nil then do i = 1 to l~items; if l[i] == was then leave; end
  if i > 0 then do; self~xmlTake(o, was, k); if i = 1 then l~insert(x, .nil); else l~insert(x, i - 1); end; else l~append(x); self~markTouched(o); self~markTouched(x)
::method xi_nsxmlelement_addAttribute_ unguarded
  use strict arg o, args
  self~xmlJoin(o, self~xmlGiven(args[1], "addAttribute:"), "attrs", 3); return self~void
::method xi_nsxmlelement_removeAttributeForName_ unguarded
  use strict arg o, args
  x = self~xmlNamed(o~data["attrs"], self~xmlOr(args[1])); if x \== .nil then self~xmlTake(o, x, "attrs"); return self~void
::method xi_nsxmlelement_setAttributes_ unguarded
  use strict arg o, args
  self~xmlClear(o, "attrs"); if args[1]~v \== .nil then do x over self~xmlItems(args[1]~v); g = self~xmlGiven(.OcV~new("@", x), "setAttributes:"); if self~xmlNamed(o~data["attrs"], g~data["name"]) == .nil then self~xmlJoin(o, g, "attrs", 3); end; return self~void
::method xi_nsxmlelement_setAttributesWithDictionary_ unguarded
  use strict arg o, args
  self~xmlClear(o, "attrs"); if args[1]~v \== .nil then do; t = args[1]~v~data; if t~keys~items > 1 then self~note("NO_ORDER", "a dictionary has no order: the attributes come in the order of its keys here, elsewhere they may not"); do i = 1 to t~keys~items; self~xmlJoin(o, self~xmlNew(3, self~text(t~keys[i]), self~treeValue(t~values[i])), "attrs", 3); end; end; return self~void
::method treeValue private unguarded
  use strict arg x
  if \self~isText(x) then self~refuse("NOT_HERE", "a value of class" x~cls~name "for an attribute: NSString is what the method asks for"); return self~text(x)
::method xi_nsxmlelement_setAttributesAsDictionary_ unguarded
  use strict arg o, args
  return self~xi_nsxmlelement_setAttributesWithDictionary_(o, args)
::method xi_nsxmlelement_attributes unguarded
  use strict arg o, args
  if self~xmlData(o)["attrs"]~items = 0 then return .OcV~new("@NSArray", .nil); return self~arrayOf(o~data["attrs"]~copy)
::method xi_nsxmlelement_attributeForName_ unguarded
  use strict arg o, args
  n = self~xmlOr(args[1]); x = self~xmlNamed(self~xmlData(o)["attrs"], n)
  if x == .nil & n~pos(":") > 0 then do; u = self~xmlMeant(o, n); if u \== .nil then do y over o~data["attrs"]; if y~data["name"]~pos(":") = 0 & y~data["uri"] == u & self~xmlLocal(y) == n~substr(n~pos(":") + 1) then return self~xmlLend(y); end; end
  return self~xmlLend(x)
::method xmlMeant private unguarded                    /* the namespace that a name's prefix has at this element, or .nil */
  use strict arg o, n
  p = n~left(max(0, n~pos(":") - 1)); x = o; do while x \== .nil; y = self~xmlNamed(x~data["spaces"], p); if y \== .nil then return y~data["text"]; x = self~xmlUp(x); end; return self~xmlKnown(p)
::method xmlLocal unguarded
  use strict arg x
  n = x~data["name"]; if n == .nil then return ""; return n~substr(n~pos(":") + 1)
::method xi_nsxmlelement_attributeForLocalName_URI_ unguarded
  use strict arg o, args
  n = self~xmlOr(args[1]); u = self~treeText(args[2]); do x over o~data["attrs"]; if self~xmlLocal(x) == n & self~xmlUri(x) == u then return self~xmlLend(x); end; return self~xmlLend(.nil)
::method xi_nsxmlelement_elementsForName_ unguarded
  use strict arg o, args
  n = self~xmlOr(args[1]); l = .array~new; do x over self~xmlData(o)["held"]; if x~data["kind"] = 2 then do
    w = x~data["name"]; u = x~data["uri"]; if u == .nil then do; if w == n then l~append(x); iterate; end      /* one made with a URI is found by the prefix that the URI has here */
    if self~xmlLocal(x) == n~substr(n~pos(":") + 1) then do; m = self~xmlMeant(x, n); if m == u | (m == .nil & w == n) then l~append(x); end
  end; end; return self~arrayOf(l)
::method xi_nsxmlelement_elementsForLocalName_URI_ unguarded
  use strict arg o, args
  n = self~xmlOr(args[1]); u = self~treeText(args[2]); l = .array~new; do x over self~xmlData(o)["held"]; if x~data["kind"] = 2 then if self~xmlLocal(x) == n & self~xmlUri(x) == u then l~append(x); end; return self~arrayOf(l)
::method xi_nsxmlelement_addNamespace_ unguarded
  use strict arg o, args
  self~xmlJoin(o, self~xmlGiven(args[1], "addNamespace:"), "spaces", 4); return self~void
::method xi_nsxmlelement_removeNamespaceForPrefix_ unguarded
  use strict arg o, args
  x = self~xmlNamed(o~data["spaces"], self~xmlOr(args[1])); if x \== .nil then self~xmlTake(o, x, "spaces"); return self~void
::method xi_nsxmlelement_setNamespaces_ unguarded
  use strict arg o, args
  self~xmlClear(o, "spaces"); if args[1]~v \== .nil then do x over self~xmlItems(args[1]~v); self~xmlJoin(o, self~xmlGiven(.OcV~new("@", x), "setNamespaces:"), "spaces", 4); end; return self~void
::method xi_nsxmlelement_namespaces unguarded
  use strict arg o, args
  if self~xmlData(o)["spaces"]~items = 0 then return .OcV~new("@NSArray", .nil); return self~arrayOf(o~data["spaces"]~copy)
::method xi_nsxmlelement_namespaceForPrefix_ unguarded
  use strict arg o, args
  return self~xmlLend(self~xmlNamed(o~data["spaces"], self~xmlOr(args[1])))
::method xi_nsxmlelement_resolveNamespaceForName_ unguarded
  use strict arg o, args
  n = self~xmlOr(args[1]); p = n~left(max(0, n~pos(":") - 1)); x = o
  do while x \== .nil; y = self~xmlNamed(x~data["spaces"], p); if y \== .nil then return self~xmlLend(y); x = self~xmlUp(x); end
  return self~xc_nsxmlnode_predefinedNamespaceForPrefix_(.nil, .array~of(self~ns(p)))
::method xi_nsxmlelement_resolvePrefixForNamespaceURI_ unguarded
  use strict arg o, args
  u = self~xmlOr(args[1]); x = o; do while x \== .nil; do y over x~data["spaces"]; if y~data["text"] == u then return self~ns(y~data["name"]); end; x = self~xmlUp(x); end
  do p over .array~of("xml", "xs", "xsi"); if self~xmlKnown(p) == u then return self~ns(p); end; return .OcV~new("@NSString", .nil)

/* ---- asking a node ---- */
::method xi_nsxmlnode_kind unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~xmlData(o)["kind"])
::method xi_nsxmlnode_name unguarded
  use strict arg o, args
  return self~nilOr(self~xmlData(o)["name"])
::method xi_nsxmlnode_setName_ unguarded
  use strict arg o, args
  if wordpos(self~xmlData(o)["kind"], "2 3 4 5") > 0 then o~data["name"] = self~xmlOr(args[1]); self~markTouched(o); return self~void
::method xi_nsxmlnode_localName unguarded
  use strict arg o, args
  if self~xmlData(o)["name"] == .nil then return .OcV~new("@NSString", .nil); return self~ns(self~xmlLocal(o))
::method xi_nsxmlnode_prefix unguarded
  use strict arg o, args
  n = self~xmlData(o)["name"]; if n == .nil then return .OcV~new("@NSString", .nil); return self~ns(n~left(max(0, n~pos(":") - 1)))
::method xi_nsxmlnode_URI unguarded
  use strict arg o, args
  self~xmlData(o); return self~nilOr(self~xmlUri(o))
::method xi_nsxmlnode_setURI_ unguarded
  use strict arg o, args
  if wordpos(self~xmlData(o)["kind"], "1 2 3") > 0 then o~data["uri"] = self~treeText(args[1]); self~markTouched(o); return self~void
::method xi_nsxmlnode_stringValue unguarded
  use strict arg o, args
  self~xmlData(o); return self~ns(self~xmlString(o))
::method xi_nsxmlnode_setStringValue_ unguarded
  use strict arg o, args
  self~xmlData(o); self~xmlSay(o, self~treeText(args[1])); return self~void
::method xi_nsxmlnode_setStringValue_resolvingEntities_ unguarded
  use strict arg o, args
  t = self~treeText(args[1])
  if self~truth(args[2]) & t \== .nil then do
    r = ""; do while t~pos("&") > 0; parse var t x "&" t; r = r || x; p = t~pos(";"); if p = 0 then do; r = r || "&"; iterate; end; parse var t y ";" t; z = self~xmlSign(y); if z \== .nil then r = r || z; end      /* one that is not known goes, as on a Mac */
    t = r || t
  end
  self~xmlSay(o, t); return self~void
::method xmlWords private unguarded                    /* what an object value says */
  use strict arg x
  if self~isText(x) then return self~text(x)
  if self~boxed(x) then if self~cText(self~convert(self~send(.OcV~new("@", x), "objCType", .array~new), "cstr")) \== "c" then do
    n = self~xmlNumber(x); if n~datatype("N") then do
      self~note("XML_NUMBER", "a number given as an object value is written as XML Schema has a double: 12 is 1.2E1, as on a Mac; give a string to have 12")
      if n = 0 then return "0.0E0"; sign = ""; if n < 0 then sign = "-"; n = n~abs; e = 0; do while n >= 10; n = n / 10; e = e + 1; end; do while n < 1; n = n * 10; e = e - 1; end
      if n~pos(".") > 0 then n = n~strip("T", "0"); if n~right(1) == "." then n = n || "0"; if n~pos(".") = 0 then n = n || ".0"; return sign || n || "E" || e
    end
  end
  self~refuse("NOT_HERE", "an object value of class" x~cls~name || ": here NSString and NSNumber can be one")
::method xmlNumber private unguarded
  use strict arg x
  n = self~plain(x); if n~datatype("N") then n = n + 0; return n
::method xi_nsxmlnode_objectValue unguarded
  use strict arg o, args
  if self~xmlData(o)~hasIndex("obj") then return self~lent(o~data["obj"]); if o~data["kind"] = 0 & o~data["text"] == "" then return self~nilObject; return self~xi_nsxmlnode_stringValue(o, args)
::method xi_nsxmlnode_setObjectValue_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then do; self~xmlData(o); self~xmlSay(o, .nil); return self~void; end
  self~xmlData(o); self~xmlSay(o, self~xmlWords(args[1]~v)); self~put2(o, "obj", args[1]~v); return self~void
::method xi_nsxmlnode_childCount unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~xmlData(o)["held"]~items)
::method xi_nsxmlnode_children unguarded
  use strict arg o, args
  if wordpos(self~xmlData(o)["kind"], "1 2") = 0 then return .OcV~new("@NSArray", .nil); return self~arrayOf(o~data["held"]~copy)
::method xi_nsxmlnode_childAtIndex_ unguarded
  use strict arg o, args
  l = self~xmlData(o)["held"]; i = args[1]~v; if i < 0 | i >= l~items then self~throwNew("NSRangeException", "index" i "is beyond the" l~items "child(ren)"); return self~xmlLend(l[i + 1])
::method xi_nsxmlnode_parent unguarded
  use strict arg o, args
  self~xmlData(o); return self~xmlLend(self~xmlUp(o))
::method xi_nsxmlnode_rootDocument unguarded
  use strict arg o, args
  self~xmlData(o); x = self~xmlTop(o); if x~data["kind"] \= 1 then x = .nil; return self~xmlLend(x, "NSXMLDocument")
::method xi_nsxmlnode_index unguarded
  use strict arg o, args
  self~xmlData(o); return .OcV~new("ulong", max(0, self~xmlAmong(o) - 1))
::method xi_nsxmlnode_level unguarded
  use strict arg o, args
  self~xmlData(o); n = 0; x = self~xmlUp(o); do while x \== .nil; n = n + 1; x = self~xmlUp(x); end; x = self~xmlTop(o); if x~data["kind"] = 1 & n > 0 then nop; return .OcV~new("ulong", n)
::method xi_nsxmlnode_nextSibling unguarded
  use strict arg o, args
  self~xmlData(o); return self~xmlLend(self~xmlNear(o, 1))
::method xi_nsxmlnode_previousSibling unguarded
  use strict arg o, args
  self~xmlData(o); return self~xmlLend(self~xmlNear(o, -1))
::method xi_nsxmlnode_nextNode unguarded               /* the next one of the whole document */
  use strict arg o, args
  if self~xmlData(o)["held"]~items > 0 then return self~xmlLend(o~data["held"][1]); x = o
  do while x \== .nil; n = self~xmlNear(x, 1); if n \== .nil then return self~xmlLend(n); x = self~xmlUp(x); end; return self~xmlLend(.nil)
::method xi_nsxmlnode_previousNode unguarded
  use strict arg o, args
  self~xmlData(o); n = self~xmlNear(o, -1); if n == .nil then do; if self~xmlAmong(o) = 0 then return self~xmlLend(.nil); return self~xmlLend(self~xmlUp(o)); end
  do while n~data["held"]~items > 0; n = n~data["held"]~lastItem; end; return self~xmlLend(n)
::method xi_nsxmlnode_XPath unguarded
  use strict arg o, args
  self~xmlData(o); r = ""; x = o; if x~data["kind"] = 1 then return self~ns("/")
  do while x \== .nil
    d = x~data; u = self~xmlUp(x); if d["kind"] = 1 then leave
    select case d["kind"]
      when 2 then do; w = d["name"]; if w~pos(":") = 0 then if self~xmlUri(x) \== .nil then w = "*"; end
      when 3 then w = "@" || d["name"]
      when 5 then w = 'processing-instruction("' || d["name"] || '")'
      when 6 then w = "comment()"
      when 7 then w = "text()"
      otherwise return .OcV~new("@NSString", .nil)
    end
    if u \== .nil & d["kind"] \= 3 then do; n = 0; at = 0; do y over u~data["held"]; if self~xmlAlike(x, y, w) then do; n = n + 1; if y == x then at = n; end; end; if n > 1 then w = w || "[" || at || "]"; end
    r = "/" || w || r; x = u
  end
  return self~ns(r)
::method xmlAlike private unguarded
  use strict arg x, y, w
  if x~data["kind"] \= y~data["kind"] then return .false; if w == "*" then return .true; return x~data["name"] == y~data["name"]
::method xi_nsxmlnode_nodesForXPath_error_ unguarded
  use strict arg o, args
  self~xmlData(o); t = self~treeText(args[1]); if t == .nil then self~throwNew("NSInvalidArgumentException", "-[NSXMLNode nodesForXPath:error:]: nil XPath")
  names = .directory~new; x = o; if x~data["kind"] = 1 then do y over x~data["held"]; if y~data["kind"] = 2 then x = y; end
  do while x \== .nil; do y over x~data["spaces"]; if \names~hasIndex(y~data["name"]) then names[y~data["name"]] = y~data["text"]; end; x = self~xmlUp(x); end
  q = .OcXPath~new(self, t, names); r = .nil; if q~bad == "" then r = q~answer(o)
  if q~bad \== "" then do
    if args[2]~v \== .nil then self~store(self~pointed(self~typedAgain(args[2])), .OcV~new("@NSError", self~errorNow("NSXMLParserErrorDomain", 1, "XPath error:" q~bad)))
    self~note("XPATH_ERROR", "the XPath" t "has an error, and the answer is nil:" q~bad); return .OcV~new("@NSArray", .nil)
  end
  if r[1] \== "set" then self~refuse("NOT_HERE", "nodesForXPath: with an XPath that gives a" word("number text truth-value", "nsb"~pos(r[1])) "and not nodes:" t)
  if r[2]~items = 0 & q~plainName & names~hasIndex("") then self~note("XPATH_DEFAULT", "a name without a prefix in an XPath means no namespace, and this document has a default one: nothing is found. *[local-name()='...'] finds it")
  return self~arrayOf(r[2])
::method xi_nsxmlnode_isEqual_ unguarded
  use strict arg o, args
  self~xmlData(o); return self~bool(self~xmlSame(o, args[1]~v))
::method xmlSame private unguarded
  use strict arg a, b
  if a == b then return .true; if \self~xmlIs(b) then return .false; d = a~data; e = b~data
  if d["kind"] \= e["kind"] | d["name"] \== e["name"] | self~xmlUri(a) \== self~xmlUri(b) then return .false; if wordpos(d["kind"], "1 2") = 0 then return d["text"] == e["text"]
  if d["attrs"]~items \= e["attrs"]~items | d["held"]~items \= e["held"]~items | d["spaces"]~items \= e["spaces"]~items then return .false
  do k over .array~of("attrs", "spaces"); do x over d[k]; y = self~xmlNamed(e[k], x~data["name"]); if y == .nil then return .false; if x~data["text"] \== y~data["text"] then return .false; end; end
  do i = 1 to d["held"]~items; if \self~xmlSame(d["held"][i], e["held"][i]) then return .false; end; return .true
::method xi_nsxmlnode_hash unguarded
  use strict arg o, args
  n = self~xmlData(o)["name"]; if n == .nil then n = ""; h = o~data["kind"] + 1; do c over n~makeArray(""); h = (h * 31 + c2d(c)) // 2 ** 32; end; return .OcV~new("ulong", h)
::method xi_nsxmlnode_copy unguarded
  use strict arg o, args
  self~xmlData(o); return self~owned(self~xmlTwin(o), "@" || o~cls~name)
::method xi_nsxmlnode_copyWithZone_ unguarded
  use strict arg o, args
  return self~xi_nsxmlnode_copy(o, args)
::method xmlTwin private unguarded                     /* one more, with a count of its own */
  use strict arg o
  n = self~create(o~cls); d = o~data; self~xmlFill(n, d["kind"], d["name"], d["text"]); do k over d~allIndexes; if wordpos(k, "held attrs spaces up obj") = 0 then n~data[k] = d[k]; end
  if d["uri"] == .nil then n~data["uri"] = self~xmlUri(o); if d~hasIndex("obj") then self~put2(n, "obj", d["obj"])
  do k over .array~of("spaces", "attrs", "held"); do x over d[k]; y = self~xmlTwin(x); y~data["up"] = .array~of(n); n~data[k]~append(y); end; end
  return n

/* ---- the document's own ---- */
::method xmlWord private unguarded
  use strict arg o, k
  return self~nilOr(self~xmlData(o)[k])
::method xi_nsxmldocument_characterEncoding unguarded
  use strict arg o, args
  return self~xmlWord(o, "encoding")
::method xi_nsxmldocument_setCharacterEncoding_ unguarded
  use strict arg o, args
  self~xmlData(o)["encoding"] = self~treeText(args[1]); self~markTouched(o); return self~void
::method xi_nsxmldocument_version unguarded
  use strict arg o, args
  return self~xmlWord(o, "version")
::method xi_nsxmldocument_setVersion_ unguarded
  use strict arg o, args
  v = self~treeText(args[1]); if v \== .nil then if v \== "1.0" & v \== "1.1" then self~throwNew("NSInvalidArgumentException", "the version of XML is 1.0 or 1.1, not" v); self~xmlData(o)["version"] = v; self~markTouched(o); return self~void
::method xi_nsxmldocument_MIMEType unguarded
  use strict arg o, args
  return self~xmlWord(o, "mime")
::method xi_nsxmldocument_setMIMEType_ unguarded
  use strict arg o, args
  self~xmlData(o)["mime"] = self~treeText(args[1]); self~markTouched(o); return self~void
::method xi_nsxmldocument_isStandalone unguarded
  use strict arg o, args
  return self~bool(self~xmlData(o)["alone"] == .true)
::method xi_nsxmldocument_setStandalone_ unguarded
  use strict arg o, args
  self~xmlData(o)["alone"] = self~truth(args[1]); self~markTouched(o); return self~void
::method xi_nsxmldocument_documentContentKind unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~xmlData(o)["content"])
::method xi_nsxmldocument_setDocumentContentKind_ unguarded
  use strict arg o, args
  self~xmlData(o)["content"] = args[1]~v; self~markTouched(o); return self~void
::method xi_nsxmldocument_XMLData unguarded
  use strict arg o, args
  return self~xi_nsxmldocument_XMLDataWithOptions_(o, .array~of(.OcV~new("ulong", 0)))
::method xi_nsxmldocument_XMLDataWithOptions_ unguarded
  use strict arg o, args
  c = self~xmlData(o)["encoding"]; if c \== .nil then if wordpos(c~upper, "UTF-8 US-ASCII ASCII") = 0 then self~refuse("NOT_HERE", "XMLData in" c || ": UTF-8 is here"); return self~dataOf(self~xmlWrite(o, args[1]~v))

/* ---- writing ---- */
::method xi_nsxmlnode_XMLString unguarded
  use strict arg o, args
  self~xmlData(o); return self~ns(self~xmlWrite(o, 0))
::method xi_nsxmlnode_description unguarded
  use strict arg o, args
  return self~xi_nsxmlnode_XMLString(o, args)
::method xi_nsxmlnode_XMLStringWithOptions_ unguarded
  use strict arg o, args
  self~xmlData(o); return self~ns(self~xmlWrite(o, args[1]~v))
::method xmlWrite private unguarded
  use strict arg o, how
  b = .mutableBuffer~new; pretty = how % 131072 // 2 = 1; d = o~data; if pretty then self~note("XML_LAYOUT", "NSXMLNodePrettyPrint puts two blanks for each level here; a Mac may put more")
  if d["kind"] = 1 then do
    if d["content"] \= 0 then self~refuse("NOT_HERE", "a document written as XHTML, HTML or text")
    if d["encoding"] == .nil then self~note("XML_DECLARATION", "the document has no characterEncoding set: the line <?xml ...?> in front of it may read differently on a Mac")
    v = d["version"]; if v == .nil then v = "1.0"; c = d["encoding"]; if c == .nil then c = "utf-8"; b~append('<?xml version="' || v || '" encoding="' || c || '"'); if d["alone"] \== .nil then b~append(' standalone="' || word("no yes", 1 + d["alone"]) || '"'); b~append("?>")
    if d["doctype"] \== .nil then b~append("0a"x || d["doctype"]); do x over d["held"]; b~append("0a"x); self~xmlOut(x, b, how, pretty, 0); end
  end
  else self~xmlOut(o, b, how, pretty, 0)
  return b~string
::method xmlOut private unguarded
  use strict arg o, b, how, pretty, deep
  d = o~data
  select case d["kind"]
    when 2 then do
      b~append("<" || d["name"]); do x over d["spaces"]; b~append(" "); self~xmlOut(x, b, how, .false, 0); end; do x over d["attrs"]; b~append(" "); self~xmlOut(x, b, how, .false, 0); end
      if d["held"]~items = 0 then do; if how % 4 // 2 = 1 then b~append("/>"); else b~append("></" || d["name"] || ">"); return; end
      if pretty then do x over d["held"]; if x~data["kind"] = 7 then pretty = .false; end
      b~append(">"); do x over d["held"]; if pretty then b~append("0a"x || " "~copies(2 * deep + 2)); self~xmlOut(x, b, how, pretty, deep + 1); end
      if pretty then b~append("0a"x || " "~copies(2 * deep)); b~append("</" || d["name"] || ">")
    end
    when 3 then b~append(d["name"] || '="' || self~xmlHidden(d["text"])~changeStr('"', "&quot;")~changeStr("0a"x, "&#10;")~changeStr("09"x, "&#9;") || '"')
    when 4 then do; n = "xmlns"; if d["name"] \== "" then n = n || ":" || d["name"]; b~append(n || '="' || self~xmlHidden(d["text"])~changeStr('"', "&quot;") || '"'); end
    when 5 then do; b~append("<?" || d["name"]); if d["text"] \== "" then b~append(" " || d["text"]); b~append("?>"); end
    when 6 then b~append("<!--" || d["text"] || "-->")
    when 7 then if d["cdata"] then b~append("<![CDATA[" || d["text"]~changeStr("]]>", "]]]]><![CDATA[>") || "]]>"); else if how % 32 // 2 = 1 then b~append(d["text"]); else b~append(self~xmlHidden(d["text"]))
    otherwise nop
  end
::method xmlHidden private unguarded
  use strict arg s
  return s~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr("0d"x, "&#13;")

/* ---- XPath 1.0 ---- a value is an array of its kind (set n s b) and itself ---- */
::class OcXPath public
::attribute bad get unguarded
::attribute plainName get unguarded                    /* a name without a prefix was asked for */
::constant axes "ancestor ancestor-or-self attribute child descendant descendant-or-self following following-sibling namespace parent preceding preceding-sibling self"
::constant known "last position count id local-name namespace-uri name string concat starts-with contains substring-before substring-after substring string-length normalize-space translate boolean not true false lang number sum floor ceiling round"
::method init unguarded
  expose oc text names bad plainName toks p tree
  use strict arg oc, text, names
  bad = ""; plainName = .false; toks = .array~new; p = 1; self~cut; if bad == "" then tree = self~level(1); if bad == "" & p <= toks~items then bad = "'" || toks[p][2] || "' is not expected"
::method cut private unguarded
  expose text toks bad
  s = text; i = 1; digits = "0123456789"
  do while i <= s~length
    c = s~subchar(i); two = s~substr(i, 2); before = ""; if toks~items > 0 then before = toks~lastItem[1] || toks~lastItem[2]
    after = toks~items > 0 & before~left(1) \== "o"; if before == "o)" | before == "o]" | before == "o." | before == "o.." then after = .true      /* an operand stands before this */
    select
      when c == " " | c == "0a"x | c == "09"x | c == "0d"x then i = i + 1
      when wordpos(two, "// :: .. != <= >=") > 0 then do; toks~append(.array~of("o", two)); i = i + 2; end
      when digits~pos(c) > 0 | (c == "." & digits~pos(s~substr(i + 1, 1)) > 0) then do; j = s~verify(digits || ".", , i); if j = 0 then j = s~length + 1; n = s~substr(i, j - i); if \n~datatype("N") then do; bad = "the number" n; return; end; toks~append(.array~of("n", n)); i = j; end
      when c == '"' | c == "'" then do; j = s~pos(c, i + 1); if j = 0 then do; bad = "a text without an end"; return; end; toks~append(.array~of("s", s~substr(i + 1, j - i - 1))); i = j + 1; end
      when "()[].@,/|+-=<>$"~pos(c) > 0 then do; if c == "$" then do; bad = "a variable, and none is known"; return; end; toks~append(.array~of("o", c)); i = i + 1; end
      when c == "*" then do; if after then toks~append(.array~of("o", "*")); else toks~append(.array~of("w", "*")); i = i + 1; end
      otherwise do
        j = i; do while j <= s~length; x = s~subchar(j); if \(x~datatype("A") | "_-."~pos(x) > 0 | x >> "7f"x) then do; if x == ":" & s~substr(j, 2) \== "::" & s~substr(i, j - i)~pos(":") = 0 then do; if s~substr(j + 1, 1) == "*" then do; j = j + 2; leave; end; end; else leave; end; j = j + 1; end
        if j = i then do; bad = "the character" c; return; end; n = s~substr(i, j - i); if "-."~pos(n~left(1)) > 0 | n~right(1) == ":" then do; bad = "the name" n; return; end
        if after & wordpos(n, "and or div mod") > 0 then toks~append(.array~of("o", n)); else toks~append(.array~of("w", n)); i = j
      end
    end
  end
::method peek private unguarded                        /* the operator that comes, or "" */
  expose toks p
  use strict arg n = 0
  if p + n > toks~items then return ""; if toks[p + n][1] \== "o" then return ""; return toks[p + n][2]
::method want private unguarded
  expose p bad
  use strict arg w
  if self~peek == w then p = p + 1; else if bad == "" then bad = "'" || w || "' is missing"
::constant levels "or|and|= !=|< <= > >=|+ -|* div mod"
::method level private unguarded
  expose p bad
  use strict arg n
  if n = 7 then do
    if self~peek == "-" then do; p = p + 1; a = self~level(7); return .array~of("neg", a); end
    a = self~road; do while self~peek == "|" & bad == ""; p = p + 1; a = .array~of("bin", "|", a, self~road); end; return a
  end
  ops = self~levels~makeArray("|")[n]; a = self~level(n + 1)
  do while bad == ""; w = self~peek; if w == "" | wordpos(w, ops) = 0 then leave; p = p + 1; a = .array~of("bin", w, a, self~level(n + 1)); end
  return a
::method road private unguarded                        /* a path, or a value with a path after it */
  expose toks p bad
  first = .nil; root = .false; steps = .array~new; k = ""; w = ""; if p <= toks~items then do; k = toks[p][1]; w = toks[p][2]; end
  call_ = k == "w" & self~peek(1) == "(" & wordpos(w, "node text comment processing-instruction") = 0
  select
    when k == "" then do; if bad == "" then bad = "it ends too early"; return .nil; end
    when k == "n" | k == "s" then do; p = p + 1; first = .array~of("lit", k, w); end
    when w == "(" & k == "o" then do; p = p + 1; first = self~level(1); self~want(")"); end
    when call_ then do
      if wordpos(w, self~known) = 0 | wordpos(w, "id lang") > 0 then do; bad = "the function" w || "()"; return .nil; end; p = p + 2; a = .array~new
      if self~peek \== ")" then do forever; a~append(self~level(1)); if bad \== "" then return .nil; if self~peek \== "," then leave; p = p + 1; end; self~want(")")
      m = word("0 0 1 1 0 0 0 0 2 2 2 2 2 2 0 0 3 1 1 0 0 1 0 1 1 1 1", wordpos(w, self~known)); x = word("0 0 1 1 1 1 1 1 99 2 2 2 2 3 1 1 3 1 1 0 0 1 1 1 1 1 1", wordpos(w, self~known))
      if a~items < m | a~items > x then do; bad = w || "() is given" a~items "argument(s)"; return .nil; end; first = .array~of("call", w, a)
    end
    otherwise nop
  end
  if first \== .nil then do
    l = self~conditions; if bad \== "" then return .nil; if l~items > 0 then first = .array~of("some", first, l); if self~peek \== "/" & self~peek \== "//" then return first
  end
  else if self~peek == "/" | self~peek == "//" then root = .true
  if root & self~peek == "/" then do; p = p + 1; if \self~stepComes then return .array~of("path", .nil, .true, steps); end
  else if self~peek == "/" then p = p + 1
  if self~peek == "//" then do; p = p + 1; steps~append(.array~of("descendant-or-self", "node()", .array~new)); end
  do forever
    s = self~step; if bad \== "" then return .nil; steps~append(s)
    if self~peek == "/" then p = p + 1; else if self~peek == "//" then do; p = p + 1; steps~append(.array~of("descendant-or-self", "node()", .array~new)); end; else leave
  end
  return .array~of("path", first, root, steps)
::method stepComes private unguarded
  expose toks p
  if p > toks~items then return .false; if toks[p][1] == "w" then return .true; return toks[p][1] == "o" & wordpos(toks[p][2], ". .. @") > 0
::method conditions private unguarded
  expose p bad
  l = .array~new; do while self~peek == "[" & bad == ""; p = p + 1; l~append(self~level(1)); self~want("]"); end; return l
::method step private unguarded
  expose toks p bad plainName
  w = self~peek; if w == "." then do; p = p + 1; return .array~of("self", "node()", .array~new); end; if w == ".." then do; p = p + 1; return .array~of("parent", "node()", .array~new); end
  axis = "child"; if w == "@" then do; axis = "attribute"; p = p + 1; end
  if p > toks~items then do; bad = "a step is missing"; return .nil; end; if toks[p][1] \== "w" then do; bad = "'" || toks[p][2] || "' is not expected"; return .nil; end
  if self~peek(1) == "::" then do; axis = toks[p][2]; if wordpos(axis, self~axes) = 0 then do; bad = "the axis" axis; return .nil; end; p = p + 2; if p > toks~items then do; bad = "a step is missing"; return .nil; end; if toks[p][1] \== "w" then do; bad = "a name is missing"; return .nil; end; end
  n = toks[p][2]; p = p + 1
  if self~peek == "(" then do; p = p + 1; n = n || "("; if p <= toks~items then if toks[p][1] == "s" then do; n = n || toks[p][2]; p = p + 1; end; self~want(")"); n = n || ")"; end
  else if n~pos(":") = 0 & n \== "*" & axis \== "attribute" then plainName = .true
  return .array~of(axis, n, self~conditions)

/* ---- the answer ---- */
::method answer unguarded
  expose tree
  use strict arg o
  return self~of(tree, o, 1, 1)
::method of private unguarded
  expose oc bad
  use strict arg e, o, at, size
  if bad \== "" then return .array~of("set", .array~new)
  select case e[1]
    when "lit" then return .array~of(e[2], e[3])
    when "neg" then do; n = self~num(self~of(e[2], o, at, size)); if n~datatype("N") then n = -n; else if n == "Infinity" then n = "-Infinity"; else if n == "-Infinity" then n = "Infinity"; return .array~of("n", n); end
    when "some" then do; v = self~of(e[2], o, at, size); if v[1] \== "set" then do; bad = "a condition on what is not nodes"; return v; end; return .array~of("set", self~filtered(v[2], e[3])); end
    when "call" then return self~calls(e[2], e[3], o, at, size)
    when "bin" then return self~both(e[2], e[3], e[4], o, at, size)
    otherwise nop
  end
  if e[2] \== .nil then do; v = self~of(e[2], o, at, size); if v[1] \== "set" then do; bad = "a path after what is not nodes"; return v; end; l = v[2]; end
  else if e[3] then l = .array~of(oc~xmlTop(o)); else l = .array~of(o)
  do s over e[4]
    r = .array~new; do x over l; r~appendAll(self~filtered(self~along(s[1], s[2], x), s[3])); end
    l = self~sorted(r)
  end
  return .array~of("set", l)
::method filtered private unguarded
  use strict arg l, conditions
  do c over conditions
    r = .array~new; n = l~items; do i = 1 to n; v = self~of(c, l[i], i, n); if v[1] == "n" then ok = v[2] = i; else ok = self~truth(v); if ok then r~append(l[i]); end; l = r
  end
  return l
::method along private unguarded                       /* the nodes of an axis that a test lets through, the near ones first */
  expose oc bad
  use strict arg axis, test, o
  l = .array~new; kind = o~data["kind"]; up = oc~xmlUp(o)
  select case axis
    when "self" then l~append(o)
    when "child" then l = o~data["held"]
    when "attribute" then l = o~data["attrs"]
    when "parent" then if up \== .nil then l~append(up)
    when "namespace" then do; bad = "the axis namespace, which is not here"; return l; end
    when "descendant" then self~below(o, l)
    when "descendant-or-self" then do; l~append(o); self~below(o, l); end
    when "ancestor", "ancestor-or-self" then do; if axis \== "ancestor" then l~append(o); do while up \== .nil; l~append(up); up = oc~xmlUp(up); end; end
    when "following-sibling" then if up \== .nil & kind \= 3 then do; h = up~data["held"]; do i = oc~xmlAmong(o) + 1 to h~items; l~append(h[i]); end; end
    when "preceding-sibling" then if up \== .nil & kind \= 3 then do; h = up~data["held"]; do i = oc~xmlAmong(o) - 1 to 1 by -1; l~append(h[i]); end; end
    when "following" then do; x = o; if kind = 3 then do; self~below(up, l); x = up; end; do while x \== .nil; do y over self~along("following-sibling", "node()", x); l~append(y); self~below(y, l); end; x = oc~xmlUp(x); end; end
    otherwise do; x = o; if kind = 3 then x = up; do while x \== .nil; do y over self~along("preceding-sibling", "node()", x); m = .array~of(y); self~below(y, m); do i = m~items to 1 by -1; l~append(m[i]); end; end; x = oc~xmlUp(x); end; end
  end
  r = .array~new; main = 2; if axis == "attribute" then main = 3
  do x over l; if self~fits(x, test, main) then r~append(x); end; return r
::method below private unguarded
  use strict arg o, l
  do x over o~data["held"]; l~append(x); self~below(x, l); end
::method fits private unguarded
  expose oc names bad
  use strict arg x, test, main
  k = x~data["kind"]
  select
    when test == "node()" then return .true
    when test == "text()" then return k = 7
    when test == "comment()" then return k = 6
    when test~left(23) == "processing-instruction(" then do; if k \= 5 then return .false; n = test~substr(24, test~length - 24); return n == "" | n == x~data["name"]; end
    when test~right(1) == ")" then do; bad = "the test" test; return .false; end
    when test == "*" then return k = main
    otherwise nop
  end
  u = .nil; n = test; if test~pos(":") > 0 then do; parse var test q ":" n; if names~hasIndex(q) then u = names[q]; else u = oc~xmlKnown(q); if u == .nil then do; bad = "the prefix" q "has no namespace"; return .false; end; end
  if k \= main then return .false; if n \== "*" then if oc~xmlLocal(x) \== n then return .false; return oc~xmlUri(x) == u
::method sorted private unguarded                      /* each once, in the order of the document */
  expose oc
  use strict arg l
  if l~items < 2 then return l; where = .directory~new; do x over l; where[self~place(x)] = x; end; r = .array~new; do k over where~allIndexes~sort; r~append(where[k]); end; return r
::method place private unguarded
  expose oc
  use strict arg x
  u = oc~xmlUp(x); if u == .nil then return "."; if x~data["kind"] = 3 then do; h = u~data["attrs"]; do i = 1 to h~items; if h[i] == x then leave; end; return self~place(u) || "!" || right(i, 7, "0"); end; return self~place(u) || "/" || right(oc~xmlAmong(x), 7, "0")
::method words private unguarded                       /* the string of a node: comments are not in it */
  use strict arg x
  if x~data["kind"] \= 1 & x~data["kind"] \= 2 then return x~data["text"]; r = ""; do y over x~data["held"]; if wordpos(y~data["kind"], "2 7") > 0 then r = r || self~words(y); end; return r
::method str private unguarded
  use strict arg v
  select case v[1]
    when "s" then return v[2]
    when "b" then return word("false true", 1 + v[2])
    when "set" then do; if v[2]~items = 0 then return ""; return self~words(v[2][1]); end
    otherwise nop
  end
  n = v[2]; if \n~datatype("N") then return n; numeric digits 15; n = n + 0; if n~pos("E") > 0 then do; numeric digits 60; n = n + 0; end; if n~pos(".") > 0 then n = n~strip("T", "0")~strip("T", "."); return n
::method num private unguarded
  use strict arg v
  if v[1] == "n" then return v[2]; if v[1] == "b" then return v[2] + 0; s = self~str(v)~strip("B", "20090a0d"x); if s~verify("0123456789.-") > 0 | \s~datatype("N") | s~pos(" ") > 0 then return "NaN"; return s + 0
::method truth private unguarded
  use strict arg v
  select case v[1]
    when "b" then return v[2]
    when "s" then return v[2] \== ""
    when "set" then return v[2]~items > 0
    otherwise do; if v[2] == "NaN" then return .false; if \v[2]~datatype("N") then return .true; return v[2] \= 0; end
  end
::method both private unguarded
  expose bad
  use strict arg w, left, right, o, at, size
  a = self~of(left, o, at, size)
  if w == "or" then do; if self~truth(a) then return .array~of("b", .true); return .array~of("b", self~truth(self~of(right, o, at, size))); end
  if w == "and" then do; if \self~truth(a) then return .array~of("b", .false); return .array~of("b", self~truth(self~of(right, o, at, size))); end
  c = self~of(right, o, at, size)
  if w == "|" then do; if a[1] \== "set" | c[1] \== "set" then do; bad = "| joins nodes only"; return a; end; l = .array~new; l~appendAll(a[2]); l~appendAll(c[2]); return .array~of("set", self~sorted(l)); end
  if wordpos(w, "= != < <= > >=") > 0 then return .array~of("b", self~compared(w, a, c))
  x = self~num(a); y = self~num(c); if \x~datatype("N") | \y~datatype("N") then do; if x == "NaN" | y == "NaN" then return .array~of("n", "NaN"); bad = "a sum with Infinity, which is not here"; return a; end
  select case w
    when "+" then return .array~of("n", x + y)
    when "-" then return .array~of("n", x - y)
    when "*" then return .array~of("n", x * y)
    when "div" then do; if y = 0 then do; if x = 0 then return .array~of("n", "NaN"); return .array~of("n", word("Infinity -Infinity", 1 + (x < 0))); end; numeric digits 17; return .array~of("n", x / y); end
    otherwise do; if y = 0 then return .array~of("n", "NaN"); return .array~of("n", x // y); end
  end
::method compared private unguarded
  use strict arg w, a, c
  if a[1] == "set" & c[1] \== "b" then do; do x over a[2]; if self~compared(w, .array~of("s", self~words(x)), c) then return .true; end; return .false; end
  if c[1] == "set" & a[1] \== "b" then do; do x over c[2]; if self~compared(w, a, .array~of("s", self~words(x))) then return .true; end; return .false; end
  if w == "=" | w == "!=" then do
    select
      when a[1] == "b" | c[1] == "b" then same = self~truth(a) = self~truth(c)
      when a[1] == "n" | c[1] == "n" then do; x = self~num(a); y = self~num(c); same = x = y & x \== "NaN"; end
      otherwise same = self~str(a) == self~str(c)
    end
    if w == "=" then return same; return \same
  end
  x = self~num(a); y = self~num(c); if x == "NaN" | y == "NaN" then return .false; if x == "Infinity" then x = 1E400; if x == "-Infinity" then x = -1E400; if y == "Infinity" then y = 1E400; if y == "-Infinity" then y = -1E400
  select case w; when "<" then return x < y; when "<=" then return x <= y; when ">" then return x > y; otherwise return x >= y; end
::method calls private unguarded
  expose oc bad
  use strict arg w, given, o, at, size
  v = .array~new; do e over given; v~append(self~of(e, o, at, size)); end; if bad \== "" then return .array~of("set", .array~new)
  if wordpos(w, "count sum local-name name namespace-uri") > 0 & v~items > 0 then if v[1][1] \== "set" then do; bad = w || "() is for nodes"; return v[1]; end
  if v~items = 0 then v~append(.array~of("set", .array~of(o))); a = v[1]; if wordpos(w, "last position true false") = 0 then s = self~str(a); if v~items > 1 then t = self~str(v[2])
  select case w
    when "last" then return .array~of("n", size)
    when "position" then return .array~of("n", at)
    when "count" then return .array~of("n", a[2]~items)
    when "sum" then do; n = 0; do x over a[2]; k = self~num(.array~of("s", self~words(x))); if k == "NaN" then return .array~of("n", k); n = n + k; end; return .array~of("n", n); end
    when "name", "local-name", "namespace-uri" then do; if a[2]~items = 0 then return .array~of("s", ""); x = a[2][1]; if w == "namespace-uri" then r = oc~xmlUri(x); else if w == "name" then r = x~data["name"]; else r = oc~xmlLocal(x); if r == .nil then r = ""; return .array~of("s", r); end
    when "string" then return .array~of("s", s)
    when "concat" then do; r = ""; do x over v; r = r || self~str(x); end; return .array~of("s", r); end
    when "starts-with" then return .array~of("b", s~left(t~length) == t)
    when "contains" then return .array~of("b", t == "" | s~pos(t) > 0)
    when "substring-before" then return .array~of("s", s~left(max(0, s~pos(t) - 1)))
    when "substring-after" then do; if t == "" then return .array~of("s", s); i = s~pos(t); if i = 0 then return .array~of("s", ""); return .array~of("s", s~substr(i + t~length)); end
    when "substring" then do
      b = self~num(v[2]); if \b~datatype("N") then return .array~of("s", ""); b = self~rounded(b); last = 1E400; if v~items = 3 then do; n = self~num(v[3]); if n == "NaN" | n == "-Infinity" then return .array~of("s", ""); if n~datatype("N") then last = b + self~rounded(n); end
      r = ""; l = self~characters(s); do i = 1 to l~items; if i >= b & i < last then r = r || l[i]; end; return .array~of("s", r)
    end
    when "string-length" then return .array~of("n", self~characters(s)~items)
    when "normalize-space" then return .array~of("s", s~translate("   ", "090a0d"x)~space)
    when "translate" then do; f = self~characters(t); g = self~characters(self~str(v[3])); r = ""; do c over self~characters(s); i = 0; do j = 1 to f~items until f[j] == c; end; if j <= f~items then i = j; if i = 0 then r = r || c; else if i <= g~items then r = r || g[i]; end; return .array~of("s", r); end
    when "boolean" then return .array~of("b", self~truth(a))
    when "not" then return .array~of("b", \self~truth(a))
    when "true" then return .array~of("b", .true)
    when "false" then return .array~of("b", .false)
    when "number" then return .array~of("n", self~num(a))
    otherwise do
      n = self~num(a); if \n~datatype("N") then return .array~of("n", n); if w == "floor" then return .array~of("n", n~floor); if w == "ceiling" then return .array~of("n", n~ceiling); return .array~of("n", self~rounded(n))
    end
  end
::method rounded private unguarded
  use strict arg n
  return (n + 0.5)~floor
::method characters private unguarded                  /* of UTF-8 */
  use strict arg s
  l = .array~new; i = 1; do while i <= s~length; c = s~subchar(i); n = 1; if c >>= "c0"x then n = 2; if c >>= "e0"x then n = 3; if c >>= "f0"x then n = 4; l~append(s~substr(i, n)); i = i + n; end; return l
