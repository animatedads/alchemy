/* OcWeb.cls -- requests to the web: NSURLSession and its tasks, NSURLConnection, NSURLResponse, NSURLProtocol, NSHTTPCookie.
 *  The interpreter reaches no network. What an address answers the host gives before the run, e~web = an object with
 *  answer(request), as .OcHostWeb in OcHost.cls has it; without one every request fails as on a Mac that is offline.
 *  What was answered is in the recording, and a run can be fed that instead (e~webAnswers).
 *  A program's own NSURLProtocol is asked first, so its tests with a stand-in for the server need nothing from the host.
 *  A load is a directory: request, sink (task, conn, async or sync) and what came of it. Its events go one after the other.
 *  Architecture: Tom Dyer (the host decides before the run, as with the clock).  Code: Claude (Opus 5.6), 2026-12-30. */
::requires "OcChild.cls"
::requires "OcRecord.cls"
::options digits 60
::class OcWeb public subclass OcChild
::constant module_version "0.37"
::constant module_lastChanged "2026-12-30"
::constant JC_NSURLSession "sharedSession sessionWithConfiguration: sessionWithConfiguration:delegate:delegateQueue:"
::constant JI_NSURLSession "configuration delegate delegateQueue sessionDescription setSessionDescription: dataTaskWithURL: dataTaskWithURL:completionHandler: dataTaskWithRequest: dataTaskWithRequest:completionHandler: uploadTaskWithRequest:fromData: uploadTaskWithRequest:fromData:completionHandler: uploadTaskWithRequest:fromFile: uploadTaskWithRequest:fromFile:completionHandler: downloadTaskWithURL: downloadTaskWithURL:completionHandler: downloadTaskWithRequest: downloadTaskWithRequest:completionHandler: finishTasksAndInvalidate invalidateAndCancel getAllTasksWithCompletionHandler: getTasksWithCompletionHandler: flushWithCompletionHandler: resetWithCompletionHandler:"
::constant JC_NSURLSessionConfiguration "defaultSessionConfiguration ephemeralSessionConfiguration"
::constant JI_NSURLSessionConfiguration "copy copyWithZone: HTTPAdditionalHeaders setHTTPAdditionalHeaders: timeoutIntervalForRequest setTimeoutIntervalForRequest: timeoutIntervalForResource setTimeoutIntervalForResource: requestCachePolicy setRequestCachePolicy: allowsCellularAccess setAllowsCellularAccess: waitsForConnectivity setWaitsForConnectivity: HTTPShouldSetCookies setHTTPShouldSetCookies: HTTPShouldUsePipelining setHTTPShouldUsePipelining: HTTPCookieAcceptPolicy setHTTPCookieAcceptPolicy: HTTPCookieStorage setHTTPCookieStorage: HTTPMaximumConnectionsPerHost setHTTPMaximumConnectionsPerHost: protocolClasses setProtocolClasses: networkServiceType setNetworkServiceType: identifier"
::constant JI_NSURLSessionTask "resume suspend cancel state taskIdentifier originalRequest currentRequest response error taskDescription setTaskDescription: priority setPriority: countOfBytesReceived countOfBytesSent countOfBytesExpectedToReceive countOfBytesExpectedToSend"
::constant JI_NSURLResponse "init initWithURL:MIMEType:expectedContentLength:textEncodingName: URL MIMEType expectedContentLength textEncodingName suggestedFilename copy copyWithZone:"
::constant JC_NSHTTPURLResponse "localizedStringForStatusCode:"
::constant JI_NSHTTPURLResponse "initWithURL:statusCode:HTTPVersion:headerFields: statusCode allHeaderFields valueForHTTPHeaderField:"
::constant JC_NSURLConnection "sendSynchronousRequest:returningResponse:error: sendAsynchronousRequest:queue:completionHandler: connectionWithRequest:delegate: canHandleRequest:"
::constant JI_NSURLConnection "initWithRequest:delegate: initWithRequest:delegate:startImmediately: start cancel scheduleInRunLoop:forMode: unscheduleFromRunLoop:forMode: setDelegateQueue: originalRequest currentRequest"
::constant JC_NSURLProtocol "registerClass: unregisterClass: canInitWithRequest: canInitWithTask: canonicalRequestForRequest: requestIsCacheEquivalent:toRequest: propertyForKey:inRequest: setProperty:forKey:inRequest: removePropertyForKey:inRequest:"
::constant JI_NSURLProtocol "init initWithRequest:cachedResponse:client: request client cachedResponse startLoading stopLoading task"
::constant JI_NSURLProtocolClientBox "URLProtocol:didReceiveResponse:cacheStoragePolicy: URLProtocol:didLoadData: URLProtocolDidFinishLoading: URLProtocol:didFailWithError: URLProtocol:wasRedirectedToRequest:redirectResponse: URLProtocol:cachedResponseIsValid:"
::constant JC_NSHTTPCookie "cookieWithProperties: requestHeaderFieldsWithCookies: cookiesWithResponseHeaderFields:forURL:"
::constant JI_NSHTTPCookie "init initWithProperties: properties name value domain path expiresDate isSecure isHTTPOnly isSessionOnly version comment commentURL portList copy copyWithZone: isEqual: hash description"
::constant JC_NSHTTPCookieStorage "sharedHTTPCookieStorage"
::constant JI_NSHTTPCookieStorage "cookies cookiesForURL: setCookie: deleteCookie: setCookies:forURL:mainDocumentURL: removeCookiesSinceDate: cookieAcceptPolicy setCookieAcceptPolicy: sortedCookiesUsingDescriptors:"
::constant webTexts "NSURLErrorDomain=NSURLErrorDomain NSURLErrorFailingURLErrorKey=NSErrorFailingURLKey NSURLErrorFailingURLStringErrorKey=NSErrorFailingURLStringKey NSErrorFailingURLStringKey=NSErrorFailingURLStringKey NSHTTPCookieName=Name NSHTTPCookieValue=Value NSHTTPCookieOriginURL=OriginURL NSHTTPCookieVersion=Version NSHTTPCookieDomain=Domain NSHTTPCookiePath=Path NSHTTPCookieSecure=Secure NSHTTPCookieExpires=Expires NSHTTPCookieComment=Comment NSHTTPCookieCommentURL=CommentURL NSHTTPCookieDiscard=Discard NSHTTPCookieMaximumAge=Max-Age NSHTTPCookiePort=Port NSHTTPCookieSameSitePolicy=SameSite NSHTTPCookieManagerCookiesChangedNotification=NSHTTPCookieManagerCookiesChangedNotification NSHTTPCookieManagerAcceptPolicyChangedNotification=NSHTTPCookieManagerAcceptPolicyChangedNotification"
::constant webNumbers "NSURLErrorUnknown=-1 NSURLErrorCancelled=-999 NSURLErrorBadURL=-1000 NSURLErrorTimedOut=-1001 NSURLErrorUnsupportedURL=-1002 NSURLErrorCannotFindHost=-1003 NSURLErrorCannotConnectToHost=-1004 NSURLErrorNetworkConnectionLost=-1005 NSURLErrorDNSLookupFailed=-1006 NSURLErrorHTTPTooManyRedirects=-1007 NSURLErrorResourceUnavailable=-1008 NSURLErrorNotConnectedToInternet=-1009 NSURLErrorRedirectToNonExistentLocation=-1010 NSURLErrorBadServerResponse=-1011 NSURLErrorUserCancelledAuthentication=-1012 NSURLErrorUserAuthenticationRequired=-1013 NSURLErrorZeroByteResource=-1014 NSURLErrorCannotDecodeRawData=-1015 NSURLErrorCannotDecodeContentData=-1016 NSURLErrorCannotParseResponse=-1017 NSURLErrorAppTransportSecurityRequiresSecureConnection=-1022 NSURLErrorFileDoesNotExist=-1100 NSURLErrorFileIsDirectory=-1101 NSURLErrorNoPermissionsToReadFile=-1102 NSURLErrorDataLengthExceedsMaximum=-1103 NSURLErrorSecureConnectionFailed=-1200 NSURLErrorServerCertificateHasBadDate=-1201 NSURLErrorServerCertificateUntrusted=-1202 NSURLErrorServerCertificateHasUnknownRoot=-1203 NSURLErrorServerCertificateNotYetValid=-1204 NSURLSessionTaskStateRunning=0 NSURLSessionTaskStateSuspended=1 NSURLSessionTaskStateCanceling=2 NSURLSessionTaskStateCompleted=3 NSURLSessionResponseCancel=0 NSURLSessionResponseAllow=1 NSURLSessionResponseBecomeDownload=2 NSURLSessionTransferSizeUnknown=-1 NSURLResponseUnknownLength=-1 NSHTTPCookieAcceptPolicyAlways=0 NSHTTPCookieAcceptPolicyNever=1 NSHTTPCookieAcceptPolicyOnlyFromMainDocumentDomain=2 NSURLCacheStorageAllowed=0 NSURLCacheStorageAllowedInMemoryOnly=1 NSURLCacheStorageNotAllowed=2"
::constant webWorks "webgoes webstart webget webend webask"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "JI_"; if ofClass then k = "JC_"; if \ofClass & wordpos(cls, "NSURLSessionDataTask NSURLSessionUploadTask NSURLSessionDownloadTask") > 0 then return l
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" ")); return l
::method moreConstant unguarded
  expose texts numbers
  use strict arg w
  if \var("texts") then do; texts = .stringTable~new; do x over self~webTexts~makeArray(" "); parse var x n "=" v; texts[n] = v; end; numbers = .stringTable~new; do x over self~webNumbers~makeArray(" "); parse var x n "=" v; numbers[n] = v; end; end
  if texts~hasIndex(w) then do; o = self~newString(texts[w]); self~forGood(o); return .OcV~new("@NSString", o); end
  if numbers~hasIndex(w) then return .OcV~new("long", numbers[w])
  if w == "NSURLSessionTaskPriorityDefault" then return .OcV~new("float", 0.5); if w == "NSURLSessionTaskPriorityLow" then return .OcV~new("float", 0.25); if w == "NSURLSessionTaskPriorityHigh" then return .OcV~new("float", 0.75); return self~moreConstant:super(w)

/* ---- what the host gives ---- */
::attribute web unguarded                                  /* .nil, or an object with answer(request) */
::attribute webAnswers unguarded                           /* .nil, or what a recording says the addresses of its run answered */
::method webBegin unguarded
  expose told next
  told = .array~new; next = 0; if self~web \== .nil & self~webAnswers \== .nil then raise syntax 88.900 array("a run has a web of the host or the answers of an earlier run, not both")
::method webTold unguarded
  expose told
  if \var("told") then return .array~new; return told
::method webGiven private unguarded                           /* a directory: status headers chunks seconds error */
  use strict arg status, headers, body, seconds = 0, error = 0
  a = .directory~new; a["status"] = status; a["headers"] = headers; a["body"] = body; a["seconds"] = seconds; a["error"] = error; return a
::method webAsk private unguarded                          /* the host, the recording, a file or the address itself */
  expose told next
  use strict arg method, url, headers, body
  u = self~urlParts(url); scheme = ""; if u~hasIndex("scheme") then scheme = u["scheme"]~lower
  if scheme == "file" then do; p = self~unpercent(u["path"]); if \self~files~hasIndex(p) then return self~webGiven(0, .array~new, .array~new, 0, -1100); return self~webGiven(0, .array~new, .array~of(self~files[p]~string)); end
  if scheme == "data" then do; parse value url~substr(6) with m "," s; m = self~unpercent(m); if m~right(7) == ";base64" then do; m = m~left(m~length - 7); s = self~unpercent(s)~decodeBase64; end; else s = self~unpercent(s); if m == "" then m = "text/plain;charset=US-ASCII"; return self~webGiven(0, .array~of(.array~of("Content-Type", m)), .array~of(s)); end
  if scheme \== "http" & scheme \== "https" then return self~webGiven(0, .array~new, .array~new, 0, -1002); if \u~hasIndex("host") then return self~webGiven(0, .array~new, .array~new, 0, -1000)
  asked = method url; do h over headers; asked = asked || "0a"x || h[1] || ":" h[2]; end
  if self~webAnswers \== .nil then do
    l = self~webAnswers; f = .nil; if next < l~items then f = .OcRecording~split(l[next + 1])
    if f \== .nil then if f[1] \== asked | f[2] \== body then f = .nil
    if f == .nil then do; self~note("WEB_ANSWERS", "the program asks the web for something else than in the run that was recorded: from here on nothing answers"); next = l~items; return self~webGiven(0, .array~new, .array~new, 0, -1009); end; next = next + 1
  end
  else do
    if self~web == .nil then do; self~note("WEB", "there is no network here unless the host gives answers (e~web, or web= of bin/objc.rex): the request fails as on a Mac that is offline"); return self~webGiven(0, .array~new, .array~new, 0, -1009); end
    r = .directory~new; r["method"] = method; r["url"] = url; r["scheme"] = scheme; r["host"] = u["host"]; r["path"] = u["path"]; r["query"] = ""; if u~hasIndex("query") then r["query"] = u["query"]; r["port"] = ""; if u~hasIndex("port") then r["port"] = u["port"]; r["body"] = body; r["headers"] = .stringTable~new; do h over headers; r["headers"][h[1]~lower] = h[2]; end
    a = self~web~answer(r); if a == .nil then do; a = .directory~new; a["error"] = -1003; end; f = .array~of(asked, body)
    do k over .array~of("status", "seconds", "error"); v = a[k]; if v == .nil then v = word("200 0.05 0", wordpos(k, "status seconds error")); if \v~datatype("N") then raise syntax 88.900 array("the web of the host answers with a" k "that is no number:" v); f~append(v); end
    h = a["headers"]; if h == .nil then h = .array~new; f~append(h~items); do x over h; f~append(x[1]); f~append(x[2]); end; b = a["body"]; if b == .nil then b = ""; if b~isA(.string) then b = .array~of(b); do x over b; f~append(x~string); end
  end
  told~append(.OcRecording~fields(f)); h = .array~new; i = 7; do f[6]; h~append(.array~of(f[i], f[i + 1])); i = i + 2; end; return self~webGiven(f[3], h, f~section(i), f[4], f[5])

/* ---- errors ---- */
::method webWords private unguarded
  use strict arg n
  select case n
    when -999 then return "cancelled"
    when -1000 then return "bad URL"
    when -1001 then return "The request timed out."
    when -1002 then return "unsupported URL"
    when -1003 then return "A server with the specified hostname could not be found."
    when -1004 then return "Could not connect to the server."
    when -1005 then return "The network connection was lost."
    when -1007 then return "too many HTTP redirects"
    when -1009 then return "The Internet connection appears to be offline."
    when -1011 then return "There was a bad response from the server."
    when -1100 then return "The requested URL was not found on this server."
    when -1200 then return "An SSL error has occurred and a secure connection to the server cannot be made."
    when -1202 then return "The certificate for this server is invalid."
    otherwise return "The operation couldn" || "e28099"x || "t be completed. (NSURLErrorDomain error" n || ".)"
  end
::method webError private unguarded
  use strict arg n, url
  d = self~freshTable(.nil); self~tablePut(d, self~strObj("NSLocalizedDescription"), self~strObj(self~webWords(n)))
  if url \== .nil then do; self~tablePut(d, self~strObj("NSErrorFailingURLStringKey"), self~strObj(self~absolute(url))); self~tablePut(d, self~strObj("NSErrorFailingURLKey"), url); end
  return self~xc_nserror_errorWithDomain_code_userInfo_(self~classNamed("NSError"), .array~of(self~ns("NSURLErrorDomain"), .OcV~new("long", n), .OcV~new("@", d)))

/* ---- a load ---- */
::method loads private unguarded
  expose loads
  if \var("loads") then loads = .array~new; return loads
::method loadNew private unguarded
  use strict arg request, sink, who, queue, group = .nil
  l = .directory~new; l["sink"] = sink; l["who"] = who; l["queue"] = queue; l["group"] = group; l["hops"] = 0; l["over"] = .false; l["held"] = .false; l["late"] = .array~new; l["body"] = ""; l["response"] = .nil; l["error"] = .nil; l["proto"] = .nil; l["keep"] = .array~new; l["try"] = 0; l["first"] = request
  self~loadKeeps(l, request); if who~isA(.OcObject) then self~loadKeeps(l, who); l["request"] = request; self~loads~append(l); return l
::method loadKeeps private unguarded
  use strict arg l, o
  if o~isA(.OcObject) then do; self~keep(o); l["keep"]~append(o); end
::method roots unguarded
  expose sessions
  r = self~roots:super; do l over self~loads; do o over l["keep"]; r~append(o); end; end; if var("sessions") then r~appendAll(sessions); return r
::method loadEnds private unguarded
  use strict arg l
  if l["over"] then return; l["over"] = .true; ls = self~loads; i = ls~index(l); if i \== .nil then ls~delete(i)
  p = l["proto"]; l["proto"] = .nil; if p \== .nil then do; self~send(.OcV~new("@", p), "stopLoading", .array~new); p~data~remove("load"); end; do o over l["keep"]; self~drop(o); end; l["keep"] = .array~new
::method loadGo private unguarded                          /* the request goes out: a class of the program takes it, or the host answers */
  use strict arg l
  l["try"] = l["try"] + 1; q = l["request"]; c = self~protocolFor(l, q)
  if c \== .nil then do
    n = self~send(.OcV~new("#", c), "canonicalRequestForRequest:", .array~of(.OcV~new("@NSURLRequest", q)))~v; if n == .nil then n = q; box = self~boxFor("NSURLProtocolClientBox"); box~data["load"] = l
    p = self~send(self~send(.OcV~new("#", c), "alloc", .array~new), "initWithRequest:cachedResponse:client:", .array~of(.OcV~new("@NSURLRequest", n), .OcV~new("@", .nil), .OcV~new("@", box)))~v
    if p == .nil then do; self~loadEvent(l, "fail", self~webError(-1, self~reqURL(q))~v); return; end; if \p~data~isA(.directory) then p~data = .directory~new; self~loadKeeps(l, p); if \self~arc then self~drop(p); l["proto"] = p; self~send(.OcV~new("@", p), "startLoading", .array~new); return
  end
  d = q~data; url = self~reqURL(q); if url == .nil then do; self~loadEvent(l, "fail", self~webError(-1002, .nil)~v); return; end
  s = self~absolute(url); if s~pos("#") > 0 then s = s~left(s~pos("#") - 1)
  if s~left(5)~lower == "file:" then do; self~loadFile(l, url, s); return; end       /* no host is asked: the file is one of the run's own */
  f = l["config"]; h = .array~new; do x over d["fields"]; h~append(x); end
  if f \== .nil then do; if f~data~hasIndex("extra") then do; t = f~data["extra"]~data; do i = 1 to t~keys~items; n = self~text(t~keys[i]); has = .false; do x over h; if x[1]~caselessEquals(n) then has = .true; end; if \has then h~append(.array~of(n, self~plain(t~values[i]))); end; end; end
  jar = self~jarFor(l); if jar \== .nil & d["cookies"] then do; has = .false; do x over h; if x[1]~caselessEquals("Cookie") then has = .true; end; if \has then do; c = self~cookieLine(self~cookiesAt(jar, s)); if c \== "" then h~append(.array~of("Cookie", c)); end; end
  b = ""; if d~hasIndex("body") then b = d["body"]~data~string; if l~hasIndex("upload") then b = l["upload"]
  if b \== "" then do; has = .false; do x over h; if x[1]~caselessEquals("Content-Type") then has = .true; end; if \has then h~append(.array~of("Content-Type", "application/x-www-form-urlencoded")); end
  if l["who"]~isA(.OcObject) & l["sink"] == "task" then l["who"]~data["sent"] = b~length
  a = self~webAsk(d["method"], s, h, b); wait = d["wait"]; if f \== .nil then if d["wait"] = 60 then wait = f~data["wait"]; at = self~moment(a["seconds"])
  if a["seconds"] > wait then do; self~loadEvent(l, "fail", self~webError(-1001, url)~v, self~moment(wait)); return; end
  if a["error"] \= 0 then do; self~loadEvent(l, "fail", self~webError(a["error"], url)~v, at); return; end
  if a["status"] = 0 then do; m = .nil; e = .nil; do x over a["headers"]; if x[1] == "Content-Type" then parse value self~typeParts(x[2]) with m "0a"x e; end; if m == .nil then m = self~mimeOf(s); r = self~responseNew("NSURLResponse", url); r~data["mime"] = m; r~data["length"] = a["body"]~toString("L", "")~length; if e \== .nil then if e \== "" then r~data["encoding"] = e; end
  else do; r = self~responseHTTP(self~boxFor("NSHTTPURLResponse"), url, a["status"], "HTTP/1.1", a["headers"]); if jar \== .nil then self~cookiesTaken(jar, a["headers"], s); end
  if wordpos(a["status"], "301 302 303 307 308") > 0 then do; to = ""; do x over a["headers"]; if x[1]~caselessEquals("Location") then to = x[2]; end
    if to \== "" then do
      l["hops"] = l["hops"] + 1; if l["hops"] > 20 then do; self~loadEvent(l, "fail", self~webError(-1007, url)~v, at); return; end
      n = self~requestAs(q, "NSMutableURLRequest")~v; u = self~send(.OcV~new("#", self~classNamed("NSURL")), "URLWithString:relativeToURL:", .array~of(self~ns(to), .OcV~new("@NSURL", url))); u = self~send(u, "absoluteURL", .array~new); self~put2(n, "url", u~v)
      if a["status"] = 303 & n~data["method"] \== "HEAD" | (a["status"] < 303 & n~data["method"] == "POST") then do; n~data["method"] = "GET"; self~put2(n, "body", .nil); self~headerSet(n, "Content-Type", .nil, .false); end
      x = self~work("webgoes", n, r); x~data["body"] = a["body"]; self~loadPosts(l, x, "redirect", at); return
    end; end
  self~loadEvent(l, "response", r, at); do x over a["body"]; if x \== "" then self~loadEvent(l, "data", self~dataOf(x)~v, at); end; self~loadEvent(l, "finish", .nil, at)
::method loadFile private unguarded
  use strict arg l, url, s
  p = self~wayOf(.OcV~new("@NSURL", url)); body = self~readFile(p~v, .OcV~new("@", .nil))
  if body == .nil then do; self~loadEvent(l, "fail", self~webError(-1100, url)~v); return; end
  r = self~responseNew("NSURLResponse", url); r~data["mime"] = self~mimeOf(s); r~data["length"] = body~length
  self~loadEvent(l, "response", r); if body \== "" then self~loadEvent(l, "data", self~dataOf(body)~v); self~loadEvent(l, "finish", .nil)
::method reqURL private unguarded
  use strict arg q
  if q~data~hasIndex("url") then return q~data["url"]; return .nil
::method loadEvent private unguarded                       /* something happened: told on the queue of the load, one after the other */
  use strict arg l, kind, x, at = 0
  self~loadPosts(l, self~work("webgoes", x), kind, at)
::method loadPosts private unguarded
  use strict arg l, w, kind, at
  d = w~data; d["load"] = l; d["kind"] = kind; d["try"] = l["try"]; if l["held"] then do; self~keep(w); self~takenOver(w); d["at"] = at; l["late"]~append(w); l["keep"]~append(w); return; end; self~loadSubmit(l, w, at)
::method loadSubmit private unguarded
  use strict arg l, w, at
  if l["group"] == .nil then self~submit(l["queue"], w, .nil, at); else self~submit(l["queue"], w, l["group"], at)
::method loadHolds private unguarded                       /* what follows waits until the program has answered */
  use strict arg l
  l["held"] = .true
::method loadLoose private unguarded
  use strict arg l
  if \l["held"] then return; l["held"] = .false; a = l["late"]; l["late"] = .array~new; do w over a; i = l["keep"]~index(w); if i \== .nil then l["keep"]~delete(i); self~loadSubmit(l, w, 0); self~drop(w); end
::method runnable unguarded                                /* what was sent before a hold waits with it */
  use strict arg t
  if \self~runnable:super(t) then return .false; b = t~block; if \b~isA(.OcObject) then return .true; d = b~data; if \d~isA(.directory) then return .true; if d["work"] \== "webgoes" then return .true; return \d["load"]["held"] | d["load"]["over"]
::method carryCalled unguarded                             /* work that is called as a block: the one a delegate is given to answer with */
  use strict arg b, args
  if b~data["work"] == "webask" then do; self~webAnswered(b~data, args); return self~void; end; return self~carryWork(b)
::method carryWork unguarded
  use strict arg w
  d = w~data; if wordpos(d["work"], self~webWorks) = 0 then return self~carryWork:super(w); o = .nil; if d~hasIndex("a") then o = d["a"]
  select case d["work"]
    when "webgoes" then do; l = d["load"]; if \l["over"] & d["try"] = l["try"] then do; r = .nil; if d~hasIndex("b") then r = d["b"]; self~loadTold(l, d["kind"], o, r, d["body"]); end; end
    when "webstart" then if \d["load"]["over"] & d["try"] = d["load"]["try"] then self~loadGo(d["load"])
    when "webget" then self~callBlock(o, d["args"])
    when "webend" then self~sessionOver(o)
    otherwise nop
  end
  return self~void
::method loadTold private unguarded
  use strict arg l, kind, x, r, body
  select case l["sink"]
    when "task" then self~taskTold(l, kind, x, r, body)
    when "conn" then self~connTold(l, kind, x, r, body)
    otherwise do
      select case kind
        when "response" then do; l["response"] = x; self~loadKeeps(l, x); end
        when "data" then l["body"] = l["body"] || x~data~string
        when "redirect" then do; l["request"] = x; self~loadKeeps(l, x); self~loadGo(l); end
        when "fail" then do; l["error"] = x; self~keep(x); self~loadOut(l); end
        when "finish" then self~loadOut(l)
        otherwise nop
      end
    end
  end
::method loadOut private unguarded                         /* sync and async: all is there */
  use strict arg l
  if l["sink"] == "async" then do
    a = .array~of(.OcV~new("@NSURLResponse", l["response"]), .OcV~new("@NSData", .nil), .OcV~new("@NSError", l["error"])); if l["error"] == .nil then a[2] = self~dataOf(l["body"]); self~callBlock(l["block"], a)
  end
  else if l["response"] \== .nil then self~keep(l["response"])
  self~loadEnds(l); if l["sink"] == "async" & l["error"] \== .nil then self~drop(l["error"])
::method fetched private unguarded                         /* the whole of it, waited for; the caller has the response and the error to let go */
  use strict arg request, config = .nil
  l = self~loadNew(request, "sync", .nil, .OcQueue~new("a request", .false)); l["config"] = config; self~loadGo(l); do while \l["over"]; if \self~runOne then self~stuck("the answer to" self~plain(self~reqURL(request)) "is waited for. That is a wait"); end
  do o over .array~of(l["response"], l["error"]); if o \== .nil then do; if self~arc then self~takenOver(o); self~later(o); end; end; return l

/* ---- NSURLSessionConfiguration ---- */
::method configNew private unguarded
  use strict arg jar
  o = self~boxFor("NSURLSessionConfiguration"); d = o~data; d["wait"] = 60; d["total"] = 604800; d["policy"] = 0; d["cell"] = .true; d["patient"] = .false; d["setcookies"] = .true; d["pipe"] = .false; d["accept"] = 2; d["most"] = 6; d["kind"] = 0; self~put2(o, "jar", jar); return .OcV~new("@NSURLSessionConfiguration", o)
::method xc_nsurlsessionconfiguration_defaultSessionConfiguration unguarded
  use strict arg c, args
  return self~configNew(self~sharedJar)
::method xc_nsurlsessionconfiguration_ephemeralSessionConfiguration unguarded
  use strict arg c, args
  return self~configNew(self~jarNew)
::method configCopy private unguarded
  use strict arg o
  n = self~create("NSURLSessionConfiguration"); n~data = .directory~new; do k over o~data~allIndexes; if o~data[k]~isA(.OcObject) then self~put2(n, k, o~data[k]); else n~data[k] = o~data[k]; end; return n
::method xi_nsurlsessionconfiguration_copy unguarded
  use strict arg o, args
  return self~owned(self~configCopy(o), "@NSURLSessionConfiguration")
::method xi_nsurlsessionconfiguration_copyWithZone_ unguarded
  use strict arg o, args
  return self~owned(self~configCopy(o), "@NSURLSessionConfiguration")
::method xi_nsurlsessionconfiguration_identifier unguarded
  use strict arg o, args
  return .OcV~new("@NSString", .nil)
::method xi_nsurlsessionconfiguration_HTTPAdditionalHeaders unguarded
  use strict arg o, args
  return self~held2(o, "extra")
::method xi_nsurlsessionconfiguration_setHTTPAdditionalHeaders_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "extra", .nil); else self~putCopy(o, "extra", args[1]~v); return self~void
::method xi_nsurlsessionconfiguration_protocolClasses unguarded
  use strict arg o, args
  if \o~data~hasIndex("classes") then return self~arrayOf(.array~new); return self~held2(o, "classes")
::method xi_nsurlsessionconfiguration_setProtocolClasses_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "classes", .nil); else self~putCopy(o, "classes", args[1]~v); return self~void
::method xi_nsurlsessionconfiguration_HTTPCookieStorage unguarded
  use strict arg o, args
  return self~held2(o, "jar")
::method xi_nsurlsessionconfiguration_setHTTPCookieStorage_ unguarded
  use strict arg o, args
  self~put2(o, "jar", args[1]~v); return self~void
::method xi_nsurlsessionconfiguration_timeoutIntervalForRequest unguarded
  use strict arg o, args
  return .OcV~new("double", o~data["wait"])
::method xi_nsurlsessionconfiguration_setTimeoutIntervalForRequest_ unguarded
  use strict arg o, args
  o~data["wait"] = self~convert(args[1], "double"); return self~void
::method xi_nsurlsessionconfiguration_timeoutIntervalForResource unguarded
  use strict arg o, args
  return .OcV~new("double", o~data["total"])
::method xi_nsurlsessionconfiguration_setTimeoutIntervalForResource_ unguarded
  use strict arg o, args
  o~data["total"] = self~convert(args[1], "double"); return self~void
::method xi_nsurlsessionconfiguration_requestCachePolicy unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["policy"])
::method xi_nsurlsessionconfiguration_setRequestCachePolicy_ unguarded
  use strict arg o, args
  o~data["policy"] = self~convert(args[1], "ulong"); return self~void
::method xi_nsurlsessionconfiguration_allowsCellularAccess unguarded
  use strict arg o, args
  return self~bool(o~data["cell"])
::method xi_nsurlsessionconfiguration_setAllowsCellularAccess_ unguarded
  use strict arg o, args
  o~data["cell"] = self~truth(args[1]); return self~void
::method xi_nsurlsessionconfiguration_waitsForConnectivity unguarded
  use strict arg o, args
  return self~bool(o~data["patient"])
::method xi_nsurlsessionconfiguration_setWaitsForConnectivity_ unguarded
  use strict arg o, args
  o~data["patient"] = self~truth(args[1]); return self~void
::method xi_nsurlsessionconfiguration_HTTPShouldSetCookies unguarded
  use strict arg o, args
  return self~bool(o~data["setcookies"])
::method xi_nsurlsessionconfiguration_setHTTPShouldSetCookies_ unguarded
  use strict arg o, args
  o~data["setcookies"] = self~truth(args[1]); return self~void
::method xi_nsurlsessionconfiguration_HTTPShouldUsePipelining unguarded
  use strict arg o, args
  return self~bool(o~data["pipe"])
::method xi_nsurlsessionconfiguration_setHTTPShouldUsePipelining_ unguarded
  use strict arg o, args
  o~data["pipe"] = self~truth(args[1]); return self~void
::method xi_nsurlsessionconfiguration_HTTPCookieAcceptPolicy unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["accept"])
::method xi_nsurlsessionconfiguration_setHTTPCookieAcceptPolicy_ unguarded
  use strict arg o, args
  o~data["accept"] = self~convert(args[1], "ulong"); return self~void
::method xi_nsurlsessionconfiguration_HTTPMaximumConnectionsPerHost unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["most"])
::method xi_nsurlsessionconfiguration_setHTTPMaximumConnectionsPerHost_ unguarded
  use strict arg o, args
  o~data["most"] = self~convert(args[1], "long"); return self~void
::method xi_nsurlsessionconfiguration_networkServiceType unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["kind"])
::method xi_nsurlsessionconfiguration_setNetworkServiceType_ unguarded
  use strict arg o, args
  o~data["kind"] = self~convert(args[1], "ulong"); return self~void

/* ---- NSURLSession ---- */
::method sessionNew private unguarded
  expose sessions
  use strict arg config, delegate, queue
  if \var("sessions") then sessions = .array~new; o = self~boxFor("NSURLSession"); d = o~data; c = self~configCopy(config); self~put2(o, "config", c); self~drop(c); d["shut"] = .false; d["count"] = 0; d["tasks"] = .array~new
  if delegate \== .nil then do; self~put2(o, "delegate", delegate); self~keep(o); self~takenOver(o); sessions~append(o); end                     /* until it is invalidated a session keeps its delegate, says Apple */
  if queue == .nil then do; n = self~boxFor("NSOperationQueue"); self~xi_nsoperationqueue_init(n, .array~new); self~send(.OcV~new("@", n), "setMaxConcurrentOperationCount:", .array~of(.OcV~new("long", 1))); queue = n; end; self~put2(o, "queue", queue); return .OcV~new("@NSURLSession", o)
::method xc_nsurlsession_sharedSession unguarded
  use strict arg c, args
  s = self~singles; if s~hasIndex("NSURLSession") then return .OcV~new("@NSURLSession", s["NSURLSession"]); v = self~sessionNew(self~configNew(self~sharedJar)~v, .nil, .nil); self~keep(v~v); v~v~data["shared"] = .true; s["NSURLSession"] = v~v; return v
::method xc_nsurlsession_sessionWithConfiguration_ unguarded
  use strict arg c, args
  return self~xc_nsurlsession_sessionWithConfiguration_delegate_delegateQueue_(c, .array~of(args[1], .OcV~new("@", .nil), .OcV~new("@", .nil)))
::method xc_nsurlsession_sessionWithConfiguration_delegate_delegateQueue_ unguarded
  use strict arg c, args
  f = args[1]~v; if f == .nil then f = self~configNew(self~sharedJar)~v; return self~sessionNew(f, args[2]~v, args[3]~v)
::method xi_nsurlsession_configuration unguarded
  use strict arg o, args
  n = self~configCopy(o~data["config"]); self~fresh(n); return .OcV~new("@NSURLSessionConfiguration", n)
::method xi_nsurlsession_delegate unguarded
  use strict arg o, args
  return self~held2(o, "delegate")
::method xi_nsurlsession_delegateQueue unguarded
  use strict arg o, args
  return self~held2(o, "queue")
::method xi_nsurlsession_sessionDescription unguarded
  use strict arg o, args
  return self~held2(o, "words")
::method xi_nsurlsession_setSessionDescription_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "words", .nil); else self~putCopy(o, "words", args[1]~v); return self~void
::method taskNew private unguarded
  use strict arg s, kind, request, handler, upload = .nil
  if s~data["shut"] then self~throwNew("NSGenericException", "Task created in a session that has been invalidated"); if request == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSURLSessionLocal taskForClassInfo:]: request is nil")
  t = self~boxFor("NSURLSession" || kind || "Task"); d = t~data; s~data["count"] = s~data["count"] + 1; d["no"] = s~data["count"]; d["state"] = 1; d["got"] = 0; d["sent"] = 0; d["expected"] = -1; d["priority"] = 0.5; d["kind"] = kind; r = self~requestAs(request, "NSURLRequest")~v; self~put2(t, "original", r); self~put2(t, "current", r); if \self~arc then self~drop(r); self~put2(t, "session", s)
  if handler \== .nil then self~putCopy(t, "handler", handler); if upload \== .nil then d["upload"] = upload; s~data["tasks"]~append(.WeakReference~new(t)); return .OcV~new("@NSURLSession" || kind || "Task", t)
::method urlRequest private unguarded
  use strict arg u
  if u~v == .nil then return .nil; return self~requestFor(self~boxFor("NSURLRequest"), u~v)~v
::method xi_nsurlsession_dataTaskWithURL_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Data", self~urlRequest(args[1]), .nil)
::method xi_nsurlsession_dataTaskWithURL_completionHandler_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Data", self~urlRequest(args[1]), args[2]~v)
::method xi_nsurlsession_dataTaskWithRequest_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Data", args[1]~v, .nil)
::method xi_nsurlsession_dataTaskWithRequest_completionHandler_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Data", args[1]~v, args[2]~v)
::method xi_nsurlsession_downloadTaskWithURL_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Download", self~urlRequest(args[1]), .nil)
::method xi_nsurlsession_downloadTaskWithURL_completionHandler_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Download", self~urlRequest(args[1]), args[2]~v)
::method xi_nsurlsession_downloadTaskWithRequest_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Download", args[1]~v, .nil)
::method xi_nsurlsession_downloadTaskWithRequest_completionHandler_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Download", args[1]~v, args[2]~v)
::method xi_nsurlsession_uploadTaskWithRequest_fromData_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Upload", args[1]~v, .nil, self~uploadBody(args[2], .false))
::method xi_nsurlsession_uploadTaskWithRequest_fromData_completionHandler_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Upload", args[1]~v, args[3]~v, self~uploadBody(args[2], .false))
::method xi_nsurlsession_uploadTaskWithRequest_fromFile_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Upload", args[1]~v, .nil, self~uploadBody(args[2], .true))
::method xi_nsurlsession_uploadTaskWithRequest_fromFile_completionHandler_ unguarded
  use strict arg o, args
  return self~taskNew(o, "Upload", args[1]~v, args[3]~v, self~uploadBody(args[2], .true))
::method uploadBody private unguarded
  use strict arg x, file
  if x~v == .nil then return ""; if \file then return x~v~data~string; p = self~urlPath(x~v); if self~files~hasIndex(p) then return self~files[p]~string; self~note("NO_FILE", "there is no file" p "to send"); return ""
::method sessionTasks private unguarded                    /* those that are not over */
  use strict arg s
  l = .array~new; do w over s~data["tasks"]~copy; t = w~value; if t == .nil then iterate; if t~dead then iterate; if t~data["state"] < 3 then l~append(t); end; return l
::method sessionQueue private unguarded
  use strict arg s, w
  q = s~data["queue"]~data; self~submit(q["q"], w, q["g"])
::method sessionBlock private unguarded
  use strict arg s, b, args
  if b == .nil then return; c = self~copyOf(b); w = self~work("webget", c); if \self~arc then self~drop(c); w~data["args"] = args; self~sessionQueue(s, w)
::method xi_nsurlsession_finishTasksAndInvalidate unguarded
  use strict arg o, args
  if o~data~hasIndex("shared") then return self~void; o~data["shut"] = .true; self~sessionMayEnd(o); return self~void
::method xi_nsurlsession_invalidateAndCancel unguarded
  use strict arg o, args
  if o~data~hasIndex("shared") then return self~void; o~data["shut"] = .true; do t over self~sessionTasks(o); self~xi_nsurlsessiontask_cancel(t, .array~new); end; self~sessionMayEnd(o); return self~void
::method sessionMayEnd private unguarded
  use strict arg s
  if \s~data["shut"] | s~data~hasIndex("ended") then return; do l over self~loads; if l["sink"] == "task" then if l["who"]~data["session"] == s then return; end; s~data["ended"] = .true; if s~data~hasIndex("delegate") then self~sessionQueue(s, self~work("webend", s))
::method sessionOver private unguarded
  expose sessions
  use strict arg s
  d = s~data["delegate"]; if self~responds(d, "URLSession:didBecomeInvalidWithError:") then self~send(.OcV~new("@", d), "URLSession:didBecomeInvalidWithError:", .array~of(.OcV~new("@NSURLSession", s), .OcV~new("@NSError", .nil)))
  self~put2(s, "delegate", .nil); i = sessions~index(s); if i \== .nil then do; sessions~delete(i); self~drop(s); end
::method xi_nsurlsession_getAllTasksWithCompletionHandler_ unguarded
  use strict arg o, args
  self~sessionBlock(o, args[1]~v, .array~of(self~arrayOf(self~sessionTasks(o)))); return self~void
::method xi_nsurlsession_getTasksWithCompletionHandler_ unguarded
  use strict arg o, args
  a = .array~of(.array~new, .array~new, .array~new); do t over self~sessionTasks(o); a[wordpos(t~data["kind"], "Data Upload Download")]~append(t); end; self~sessionBlock(o, args[1]~v, .array~of(self~arrayOf(a[1]), self~arrayOf(a[2]), self~arrayOf(a[3]))); return self~void
::method xi_nsurlsession_flushWithCompletionHandler_ unguarded
  use strict arg o, args
  self~sessionBlock(o, args[1]~v, .array~new); return self~void
::method xi_nsurlsession_resetWithCompletionHandler_ unguarded
  use strict arg o, args
  f = o~data["config"]; if f~data~hasIndex("jar") then self~jarEmpty(f~data["jar"]); self~sessionBlock(o, args[1]~v, .array~new); return self~void

/* ---- a task ---- */
::method taskLoad private unguarded
  use strict arg t
  do l over self~loads; if l["who"] == t then return l; end; return .nil
::method xi_nsurlsessiontask_resume unguarded
  use strict arg o, args
  d = o~data; if d["state"] \= 1 then return self~void; d["state"] = 0; l = self~taskLoad(o); if l \== .nil then do; self~loadLoose(l); return self~void; end; if d~hasIndex("begun") then return self~void; d["begun"] = .true
  q = d["session"]~data["queue"]~data; l = self~loadNew(d["current"], "task", o, q["q"], q["g"]); l["config"] = d["session"]~data["config"]; if d~hasIndex("upload") then l["upload"] = d["upload"]; w = self~work("webstart"); w~data["load"] = l; w~data["try"] = l["try"]; self~submit(.OcQueue~new("a request", .false), w); return self~void
::method xi_nsurlsessiontask_suspend unguarded
  use strict arg o, args
  if o~data["state"] = 0 then do; o~data["state"] = 1; l = self~taskLoad(o); if l \== .nil then self~loadHolds(l); end; return self~void
::method xi_nsurlsessiontask_cancel unguarded
  use strict arg o, args
  d = o~data; if d["state"] >= 2 then return self~void; d["state"] = 2; l = self~taskLoad(o)
  if l == .nil then do; q = d["session"]~data["queue"]~data; l = self~loadNew(d["current"], "task", o, q["q"], q["g"]); l["config"] = d["session"]~data["config"]; d["begun"] = .true; end
  l["held"] = .false; do w over l["late"]; i = l["keep"]~index(w); if i \== .nil then l["keep"]~delete(i); self~drop(w); end; l["late"] = .array~new; l["try"] = l["try"] + 1; w = self~work("webgoes", self~webError(-999, self~reqURL(d["current"]))~v); w~data["load"] = l; w~data["kind"] = "fail"; w~data["try"] = l["try"]; self~loadSubmit(l, w, 0); return self~void
::method taskTold private unguarded
  use strict arg l, kind, x, r, body
  t = l["who"]; d = t~data; s = d["session"]; g = .nil; if s~data~hasIndex("delegate") then g = s~data["delegate"]; vs = .OcV~new("@NSURLSession", s); vt = .OcV~new("@" || t~cls~name, t); vg = .OcV~new("@", g); own = d~hasIndex("handler")
  select case kind
    when "redirect" then do
      p = "URLSession:task:willPerformHTTPRedirection:newRequest:completionHandler:"
      if self~heeds(g, p) then do; b = self~answerBlock(l, "redirect"); self~put2(b, "b", r); b~data["body"] = body; self~loadHolds(l); self~send(vg, p, .array~of(vs, vt, .OcV~new("@NSHTTPURLResponse", r), .OcV~new("@NSURLRequest", x), .OcV~new("@", b))); end
      else self~redirected(l, x)
    end
    when "response" then do
      self~put2(t, "response", x); d["expected"] = self~lengthOf(x); if own | d["kind"] == "Download" then return; p = "URLSession:dataTask:didReceiveResponse:completionHandler:"
      if self~heeds(g, p) then do; b = self~answerBlock(l, "response"); self~loadHolds(l); self~send(vg, p, .array~of(vs, vt, .OcV~new("@NSURLResponse", x), .OcV~new("@", b))); end
    end
    when "data" then do
      n = x~data~length; d["got"] = d["got"] + n; if own | d["kind"] == "Download" then l["body"] = l["body"] || x~data~string; if own then return
      if d["kind"] == "Download" then do; p = "URLSession:downloadTask:didWriteData:totalBytesWritten:totalBytesExpectedToWrite:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vs, vt, .OcV~new("long", n), .OcV~new("long", d["got"]), .OcV~new("long", d["expected"]))); end
      else do; p = "URLSession:dataTask:didReceiveData:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vs, vt, .OcV~new("@NSData", x))); end
    end
    otherwise do
      d["state"] = 3; e = .OcV~new("@NSError", .nil); if kind == "fail" then do; self~put2(t, "error", x); e = .OcV~new("@NSError", x); end; path = ""; v = .OcV~new("@", .nil); a = .OcV~new("@NSURLResponse", .nil); if d~hasIndex("response") then a = .OcV~new("@NSURLResponse", d["response"])
      if d["kind"] == "Download" then do; if kind == "finish" then do; path = "/tmp/CFNetworkDownload_" || d["no"] || ".tmp"; self~files[path] = l["body"]; v = self~send(.OcV~new("#", self~classNamed("NSURL")), "fileURLWithPath:", .array~of(self~ns(path))); end; end; else if kind == "finish" then v = self~dataOf(l["body"])
      if own then do; b = d["handler"]; self~keep(b); self~put2(t, "handler", .nil); self~callBlock(b, .array~of(v, a, e)); self~drop(b); end
      else do
        if path \== "" then do; p = "URLSession:downloadTask:didFinishDownloadingToURL:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vs, vt, v)); end
        p = "URLSession:task:didCompleteWithError:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vs, vt, e))
      end
      if path \== "" then self~files~remove(path); self~keep(s); self~loadEnds(l); self~sessionMayEnd(s); self~drop(s)
    end
  end
::method heeds private unguarded
  use strict arg o, sel
  if o == .nil then return .false; return self~responds(o, sel)
::method answerBlock private unguarded
  use strict arg l, what
  b = self~work("webask"); b~data["load"] = l; b~data["what"] = what; b~data["try"] = l["try"]; return b
::method webAnswered private unguarded
  use strict arg d, args
  l = d["load"]; if d~hasIndex("given") then self~refuse("ARGUMENTS", "the completionHandler of a delegate method is called twice"); d["given"] = .true; if l["over"] | d["try"] \= l["try"] then return
  if d["what"] == "redirect" then do
    n = args[1]~v; if n \== .nil then do; self~redirected(l, n); return; end; url = self~reqURL(l["request"])      /* nil: the answer that sends elsewhere is the answer */
    self~loadLoose(l); self~loadEvent(l, "response", d["b"]); do x over d["body"]; if x \== "" then self~loadEvent(l, "data", self~dataOf(x)~v); end; self~loadEvent(l, "finish", .nil); return
  end
  n = self~convert(args[1], "long"); if n = 1 then do; self~loadLoose(l); return; end; if n = 2 then self~refuse("NOT_HERE", "a data task that becomes a download"); l["who"]~data["state"] = 0; self~xi_nsurlsessiontask_cancel(l["who"], .array~new)
::method redirected private unguarded
  use strict arg l, n
  l["held"] = .false; l["request"] = n; self~loadKeeps(l, n); if l["sink"] == "task" then self~put2(l["who"], "current", n); w = self~work("webstart"); w~data["load"] = l; w~data["try"] = l["try"]; self~submit(.OcQueue~new("a request", .false), w)
::method xi_nsurlsessiontask_state unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["state"])
::method xi_nsurlsessiontask_taskIdentifier unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["no"])
::method xi_nsurlsessiontask_originalRequest unguarded
  use strict arg o, args
  return self~held2(o, "original")
::method xi_nsurlsessiontask_currentRequest unguarded
  use strict arg o, args
  return self~held2(o, "current")
::method xi_nsurlsessiontask_response unguarded
  use strict arg o, args
  return self~held2(o, "response")
::method xi_nsurlsessiontask_error unguarded
  use strict arg o, args
  return self~held2(o, "error")
::method xi_nsurlsessiontask_taskDescription unguarded
  use strict arg o, args
  return self~held2(o, "words")
::method xi_nsurlsessiontask_priority unguarded
  use strict arg o, args
  return .OcV~new("float", o~data["priority"])
::method xi_nsurlsessiontask_countOfBytesReceived unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["got"])
::method xi_nsurlsessiontask_countOfBytesSent unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["sent"])
::method xi_nsurlsessiontask_countOfBytesExpectedToReceive unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["expected"])
::method xi_nsurlsessiontask_setTaskDescription_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "words", .nil); else self~putCopy(o, "words", args[1]~v); return self~void
::method xi_nsurlsessiontask_setPriority_ unguarded
  use strict arg o, args
  o~data["priority"] = self~convert(args[1], "float"); return self~void
::method xi_nsurlsessiontask_countOfBytesExpectedToSend unguarded
  use strict arg o, args
  n = 0; if o~data~hasIndex("upload") then n = o~data["upload"]~length; else if o~data["original"]~data~hasIndex("body") then n = o~data["original"]~data["body"]~data~length; return .OcV~new("long", n)

/* ---- NSURLResponse ---- */
::method responseNew private unguarded
  use strict arg cls, url, o = .nil
  if o == .nil then o = self~boxFor(cls); else self~boxFor(cls, o); d = o~data; self~put2(o, "url", url); d["length"] = -1; d["status"] = 0; d["fields"] = .array~new; return o
::method typeParts private unguarded                       /* text/html; charset=utf-8: the two */
  use strict arg s
  parse var s m ";" rest; e = ""; do x over rest~makeArray(";"); parse var x k "=" v; if k~strip~caselessEquals("charset") then e = v~strip~strip("B", '"'); end; return m~strip~lower || "0a"x || e
::method mimeOf private unguarded
  use strict arg p
  x = p~substr(p~lastPos(".") + 1)~lower; do w over .array~of("txt text/plain", "html text/html", "htm text/html", "json application/json", "xml text/xml", "css text/css", "js text/javascript", "png image/png", "jpg image/jpeg", "gif image/gif", "pdf application/pdf"); if w~word(1) == x then return w~word(2); end; return "application/octet-stream"
::method responseHTTP private unguarded
  use strict arg o, url, status, version, headers
  r = self~responseNew("NSHTTPURLResponse", url, o)~data; r["status"] = status; do h over headers; self~headerSet(o, h[1], h[2], .true); end
  do h over r["fields"]; if h[1]~caselessEquals("Content-Type") then do; parse value self~typeParts(h[2]) with m "0a"x e; r["mime"] = m; if e \== "" then r["encoding"] = e; end; if h[1]~caselessEquals("Content-Length") then if h[2]~datatype("W") then r["length"] = h[2] + 0; end; return o
::method lengthOf private unguarded
  use strict arg o
  if \o~data~isA(.directory) then return -1; return o~data["length"]
::method xi_nsurlresponse_init unguarded
  use strict arg o, args
  self~responseNew(o~cls~name, .nil, o); return .OcV~new("@NSURLResponse", o)
::method xi_nsurlresponse_initWithURL_MIMEType_expectedContentLength_textEncodingName_ unguarded
  use strict arg o, args
  r = self~responseNew(o~cls~name, args[1]~v, o)~data; if args[2]~v \== .nil then r["mime"] = self~text(args[2]~v); r["length"] = self~convert(args[3], "long"); if args[4]~v \== .nil then r["encoding"] = self~text(args[4]~v); return .OcV~new("@NSURLResponse", o)
::method xi_nshttpurlresponse_initWithURL_statusCode_HTTPVersion_headerFields_ unguarded
  use strict arg o, args
  h = .array~new; if args[4]~v \== .nil then do; t = args[4]~v~data; do i = 1 to t~keys~items; h~append(.array~of(self~text(t~keys[i]), self~plain(t~values[i]))); end; end; return .OcV~new("@NSHTTPURLResponse", self~responseHTTP(o, args[1]~v, self~convert(args[2], "long"), "", h))
::method respText private unguarded
  use strict arg o, k
  if o~data~hasIndex(k) then return self~ns(o~data[k]); return .OcV~new("@NSString", .nil)
::method xi_nsurlresponse_URL unguarded
  use strict arg o, args
  return self~held2(o, "url")
::method xi_nsurlresponse_MIMEType unguarded
  use strict arg o, args
  return self~respText(o, "mime")
::method xi_nsurlresponse_textEncodingName unguarded
  use strict arg o, args
  return self~respText(o, "encoding")
::method xi_nsurlresponse_expectedContentLength unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["length"])
::method xi_nsurlresponse_suggestedFilename unguarded
  use strict arg o, args
  do h over o~data["fields"]; if h[1]~caselessEquals("Content-Disposition") then do; p = h[2]~caselessPos("filename="); if p > 0 then do; parse value h[2]~substr(p + 9) with f ";"; return self~ns(f~strip~strip("B", '"')); end; end; end
  n = ""; if o~data~hasIndex("url") then do; p = self~urlPath(o~data["url"]); n = p~substr(p~lastPos("/") + 1); end; if n == "" then n = "Unknown"; return self~ns(n)
::method xi_nsurlresponse_copy unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@" || o~cls~name)
::method xi_nsurlresponse_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@" || o~cls~name)
::method xi_nshttpurlresponse_statusCode unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["status"])
::method xi_nshttpurlresponse_allHeaderFields unguarded
  use strict arg o, args
  return self~xi_nsurlrequest_allHTTPHeaderFields(o, args)
::method xi_nshttpurlresponse_valueForHTTPHeaderField_ unguarded
  use strict arg o, args
  return self~xi_nsurlrequest_valueForHTTPHeaderField_(o, args)
::method xc_nshttpurlresponse_localizedStringForStatusCode_ unguarded
  use strict arg c, args
  n = self~convert(args[1], "long"); do x over .array~of("100 continue", "101 switching protocols", "200 no error", "201 created", "202 accepted", "203 non authoritative information", "204 no content", "205 reset content", "206 partial content", "300 multiple choices", "301 moved permanently", "302 found", "303 see other", "304 not modified", "305 needs proxy", "307 temporarily redirected", "400 bad request", "401 unauthorized", "402 payment required", "403 forbidden", "404 not found", "405 method not allowed", "406 unacceptable", "407 proxy authentication required", "408 request timed out", "409 conflict", "410 no longer exists", "411 length required", "412 precondition failed", "413 request too large", "414 requested URL too long", "415 unsupported media type", "416 requested range not satisfiable", "417 expectation failed", "500 internal server error", "501 unimplemented", "502 bad gateway", "503 service unavailable", "504 gateway timed out", "505 unsupported version"); if x~word(1) = n then return self~ns(x~subWord(2)); end
  k = n % 100; if k < 1 | k > 5 then return self~ns("server error"); a = .array~of("informational", "success", "redirected", "client error", "server error"); return self~ns(a[k])

/* ---- NSURLConnection ---- */
::method xc_nsurlconnection_canHandleRequest_ unguarded
  use strict arg c, args
  u = self~reqURL(args[1]~v); if u == .nil then return self~bool(.false); u = self~urlParts(self~absolute(u)); if \u~hasIndex("scheme") then return self~bool(.false); return self~bool(wordpos(u["scheme"]~lower, "http https file data ftp") > 0)
::method xc_nsurlconnection_sendSynchronousRequest_returningResponse_error_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** +[NSURLConnection sendSynchronousRequest:returningResponse:error:]: request is nil"); l = self~fetched(args[1]~v); if args[2]~v \== .nil then self~store(self~pointed(args[2]), .OcV~new("@NSURLResponse", l["response"]))
  if l["error"] \== .nil then do; if args[3]~v \== .nil then self~store(self~pointed(args[3]), .OcV~new("@NSError", l["error"])); return .OcV~new("@NSData", .nil); end; return self~dataOf(l["body"])
::method xc_nsurlconnection_sendAsynchronousRequest_queue_completionHandler_ unguarded
  use strict arg c, args
  q = args[2]~v; if q == .nil then self~throwNew("NSInvalidArgumentException", "*** +[NSURLConnection sendAsynchronousRequest:queue:completionHandler:]: queue is nil"); l = self~loadNew(args[1]~v, "async", q, q~data["q"], q~data["g"]); b = self~copyOf(args[3]~v); self~loadKeeps(l, b); if \self~arc then self~drop(b); l["block"] = b; l["config"] = .nil; self~loadLater(l); return self~void
::method loadLater private unguarded
  use strict arg l
  w = self~work("webstart"); w~data["load"] = l; w~data["try"] = l["try"]; self~submit(.OcQueue~new("a request", .false), w)
::method xc_nsurlconnection_connectionWithRequest_delegate_ unguarded
  use strict arg c, args
  o = self~boxFor("NSURLConnection"); return self~connBegin(o, args[1]~v, args[2]~v, .true)
::method xi_nsurlconnection_initWithRequest_delegate_ unguarded
  use strict arg o, args
  return self~connBegin(self~boxFor("NSURLConnection", o), args[1]~v, args[2]~v, .true)
::method xi_nsurlconnection_initWithRequest_delegate_startImmediately_ unguarded
  use strict arg o, args
  return self~connBegin(self~boxFor("NSURLConnection", o), args[1]~v, args[2]~v, self~truth(args[3]))
::method connBegin private unguarded
  use strict arg o, request, delegate, go
  if request == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSURLConnection initWithRequest:delegate:]: request is nil"); r = self~requestAs(request, "NSURLRequest")~v; self~put2(o, "original", r); self~put2(o, "current", r); if \self~arc then self~drop(r); self~put2(o, "delegate", delegate); if go then self~xi_nsurlconnection_start(o, .array~new); return .OcV~new("@NSURLConnection", o)
::method xi_nsurlconnection_start unguarded
  use strict arg o, args
  if o~data~hasIndex("begun") then return self~void; o~data["begun"] = .true; q = self~mainQueue; g = .nil; if o~data~hasIndex("queue") then do; q = o~data["queue"]~data["q"]; g = o~data["queue"]~data["g"]; end; l = self~loadNew(o~data["current"], "conn", o, q, g); l["config"] = .nil; self~loadLater(l); return self~void
::method xi_nsurlconnection_cancel unguarded
  use strict arg o, args
  l = self~taskLoad(o); if l \== .nil then self~loadEnds(l); o~data["begun"] = .true; self~put2(o, "delegate", .nil); return self~void
::method xi_nsurlconnection_scheduleInRunLoop_forMode_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsurlconnection_unscheduleFromRunLoop_forMode_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsurlconnection_setDelegateQueue_ unguarded
  use strict arg o, args
  self~put2(o, "queue", args[1]~v); return self~void
::method xi_nsurlconnection_originalRequest unguarded
  use strict arg o, args
  return self~held2(o, "original")
::method xi_nsurlconnection_currentRequest unguarded
  use strict arg o, args
  return self~held2(o, "current")
::method connTold private unguarded
  use strict arg l, kind, x, r, body
  o = l["who"]; g = .nil; if o~data~hasIndex("delegate") then g = o~data["delegate"]; vo = .OcV~new("@NSURLConnection", o); vg = .OcV~new("@", g)
  select case kind
    when "redirect" then do; p = "connection:willSendRequest:redirectResponse:"; n = x; if self~heeds(g, p) then n = self~send(vg, p, .array~of(vo, .OcV~new("@NSURLRequest", x), .OcV~new("@NSURLResponse", r)))~v
      if n == .nil then do; self~loadEvent(l, "response", r); do y over body; if y \== "" then self~loadEvent(l, "data", self~dataOf(y)~v); end; self~loadEvent(l, "finish", .nil); return; end; self~put2(o, "current", n); l["request"] = n; self~loadKeeps(l, n); self~loadLater(l); end
    when "response" then do; p = "connection:didReceiveResponse:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vo, .OcV~new("@NSURLResponse", x))); end
    when "data" then do; p = "connection:didReceiveData:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vo, .OcV~new("@NSData", x))); end
    when "finish" then do; p = "connectionDidFinishLoading:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vo)); self~put2(o, "delegate", .nil); self~loadEnds(l); end
    otherwise do; p = "connection:didFailWithError:"; if self~heeds(g, p) then self~send(vg, p, .array~of(vo, .OcV~new("@NSError", x))); self~put2(o, "delegate", .nil); self~loadEnds(l); end
  end
/* a web address where the text or the bytes of one are asked for */
::method wayOf private unguarded
  use strict arg x
  if x~v == .nil then return self~wayOf:super(x); u = self~urlParts(self~absolute(x~v)); if \u~hasIndex("scheme") then return self~wayOf:super(x); if wordpos(u["scheme"]~lower, "http https data") = 0 then return self~wayOf:super(x)
  l = self~fetched(self~urlRequest(x)); p = "/dev/web"; if l["error"] \== .nil then do; self~files~remove(p); return self~ns(p); end; if l["response"]~data["status"] >= 400 then self~note("HTTP_STATUS", self~absolute(x~v) "answers with status" l["response"]~data["status"] "and a page about it: that page is what the program gets as the contents")
  self~files[p] = l["body"]; return self~ns(p)

/* ---- NSURLProtocol ---- */
::method webClasses private unguarded
  expose webClasses
  if \var("webClasses") then webClasses = .array~new; return webClasses
::method protocolFor private unguarded
  use strict arg l, q
  c = .array~new; f = l["config"]; if f \== .nil then if f~data~hasIndex("classes") then c~appendAll(f~data["classes"]~data)
  if f == .nil | (l["sink"] == "task" & l["who"]~isA(.OcObject)) then do; mine = f == .nil; if \mine then mine = l["who"]~data["session"]~data~hasIndex("shared"); if mine then do i = self~webClasses~items to 1 by -1; c~append(self~webClasses[i]); end; end
  do k over c; if self~truth(self~send(.OcV~new("#", k), "canInitWithRequest:", .array~of(.OcV~new("@NSURLRequest", q)))) then return k; end; return .nil
::method xc_nsurlprotocol_registerClass_ unguarded
  use strict arg c, args
  k = args[1]~v; if k == .nil then return self~bool(.false); self~webClasses~append(k); return self~bool(.true)
::method xc_nsurlprotocol_unregisterClass_ unguarded
  use strict arg c, args
  i = self~webClasses~index(args[1]~v); if i \== .nil then self~webClasses~delete(i); return self~void
::method xc_nsurlprotocol_canInitWithRequest_ unguarded
  use strict arg c, args
  self~throwNew("NSInvalidArgumentException", "*** -canInitWithRequest: cannot be sent to an abstract object of class" c~name || ": Create a concrete instance!")
::method xc_nsurlprotocol_canInitWithTask_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "canInitWithRequest:", .array~of(self~xi_nsurlsessiontask_currentRequest(args[1]~v, .array~new)))
::method xc_nsurlprotocol_canonicalRequestForRequest_ unguarded
  use strict arg c, args
  return args[1]
::method xc_nsurlprotocol_requestIsCacheEquivalent_toRequest_ unguarded
  use strict arg c, args
  return self~xi_nsurlrequest_isEqual_(args[1]~v, .array~of(args[2]))
::method xc_nsurlprotocol_propertyForKey_inRequest_ unguarded
  use strict arg c, args
  d = args[2]~v~data; if \d~hasIndex("props") then return self~nilObject; t = d["props"]~data; i = t~at(args[1]~v); if i = 0 then return self~nilObject; return self~lent(t~values[i])
::method reqProps private unguarded
  use strict arg q
  t = .nil; if q~data~hasIndex("props") then t = q~data["props"]; n = self~freshTable(t); self~put2(q, "props", n); return n
::method xc_nsurlprotocol_setProperty_forKey_inRequest_ unguarded
  use strict arg c, args
  self~tablePut(self~reqProps(args[3]~v), args[2]~v, args[1]~v); return self~void
::method xc_nsurlprotocol_removePropertyForKey_inRequest_ unguarded
  use strict arg c, args
  if \args[2]~v~data~hasIndex("props") then return self~void; o = args[2]~v~data["props"]; n = self~freshTable(.nil); do i = 1 to o~data~keys~items; if self~plain(o~data~keys[i]) \== self~plain(args[1]~v) then self~tablePut(n, o~data~keys[i], o~data~values[i]); end; self~put2(args[2]~v, "props", n); return self~void
::method xi_nsurlprotocol_init unguarded
  use strict arg o, args
  if \o~data~isA(.directory) then o~data = .directory~new; return .OcV~new("@NSURLProtocol", o)
::method xi_nsurlprotocol_initWithRequest_cachedResponse_client_ unguarded
  use strict arg o, args
  self~xi_nsurlprotocol_init(o, .array~new); self~put2(o, "request", args[1]~v); self~put2(o, "client", args[3]~v); return .OcV~new("@" || o~cls~name, o)
::method xi_nsurlprotocol_request unguarded
  use strict arg o, args
  return self~held2(o, "request")
::method xi_nsurlprotocol_client unguarded
  use strict arg o, args
  return self~held2(o, "client")
::method xi_nsurlprotocol_cachedResponse unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nsurlprotocol_task unguarded
  use strict arg o, args
  if o~data~hasIndex("client") then do; l = o~data["client"]~data["load"]; if l["sink"] == "task" then return .OcV~new("@NSURLSessionTask", l["who"]); end; return self~nilObject
::method xi_nsurlprotocol_startLoading unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "*** -startLoading cannot be sent to an abstract object of class" o~cls~name || ": Create a concrete instance!")
::method xi_nsurlprotocol_stopLoading unguarded
  use strict arg o, args
  if o~cls~builtin then return self~void; self~throwNew("NSInvalidArgumentException", "*** -stopLoading cannot be sent to an abstract object of class" o~cls~name || ": Create a concrete instance!")
::method clientEvent private unguarded
  use strict arg o, kind, x
  l = o~data["load"]; if \l["over"] then self~loadEvent(l, kind, x); return self~void
::method xi_nsurlprotocolclientbox_URLProtocol_didReceiveResponse_cacheStoragePolicy_ unguarded
  use strict arg o, args
  return self~clientEvent(o, "response", args[2]~v)
::method xi_nsurlprotocolclientbox_URLProtocol_didLoadData_ unguarded
  use strict arg o, args
  if args[2]~v == .nil then return self~void; return self~clientEvent(o, "data", self~dataOf(args[2]~v~data~string)~v)
::method xi_nsurlprotocolclientbox_URLProtocolDidFinishLoading_ unguarded
  use strict arg o, args
  return self~clientEvent(o, "finish", .nil)
::method xi_nsurlprotocolclientbox_URLProtocol_didFailWithError_ unguarded
  use strict arg o, args
  return self~clientEvent(o, "fail", args[2]~v)
::method xi_nsurlprotocolclientbox_URLProtocol_cachedResponseIsValid_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsurlprotocolclientbox_URLProtocol_wasRedirectedToRequest_redirectResponse_ unguarded
  use strict arg o, args
  l = o~data["load"]; if l["over"] then return self~void; w = self~work("webgoes", args[2]~v, args[3]~v); w~data["body"] = .array~new; self~loadPosts(l, w, "redirect", 0); return self~void

/* ---- cookies ---- */
::method cookieNew private unguarded
  use strict arg d, o = .nil
  if o == .nil then o = self~boxFor("NSHTTPCookie"); else self~boxFor("NSHTTPCookie", o); do k over d~allIndexes; o~data[k] = d[k]; end; return o
::method cookieBare private unguarded
  d = .directory~new; d["name"] = ""; d["value"] = ""; d["domain"] = ""; d["path"] = "/"; d["until"] = ""; d["secure"] = .false; d["only"] = .false; d["version"] = 0; d["comment"] = ""; d["same"] = ""; return d
::method cookieFrom private unguarded                      /* the properties of a program; .nil: they are no cookie */
  use strict arg t
  if t == .nil then return .nil; d = self~cookieBare; p = .stringTable~new; do i = 1 to t~data~keys~items; k = self~text(t~data~keys[i]); v = t~data~values[i]; if k == "Expires" & v~cls~name~right(4) == "Date" then d["until"] = self~nsSeconds(v); else p[k] = self~plain(v); end
  if \p~hasIndex("Name") | \p~hasIndex("Value") | \p~hasIndex("Path") then return .nil; if \p~hasIndex("Domain") & \p~hasIndex("OriginURL") then return .nil; d["name"] = p["Name"]; d["value"] = p["Value"]; d["path"] = p["Path"]
  if p~hasIndex("Domain") then d["domain"] = p["Domain"]; else do; u = self~urlParts(p["OriginURL"]); if u~hasIndex("host") then d["domain"] = u["host"]; end; if p~hasIndex("Expires") then d["until"] = self~webDate(p["Expires"]); if p~hasIndex("Max-Age") then if p["Max-Age"]~datatype("N") then d["until"] = self~nowSeconds + p["Max-Age"]
  if p~hasIndex("Secure") then d["secure"] = wordpos(p["Secure"]~upper, "TRUE YES 1") > 0; if p~hasIndex("Discard") then if p["Discard"]~upper == "TRUE" then d["until"] = ""; if p~hasIndex("Version") then if p["Version"]~datatype("W") then d["version"] = p["Version"] + 0; if p~hasIndex("Comment") then d["comment"] = p["Comment"]; if p~hasIndex("SameSite") then d["same"] = p["SameSite"]; return d
::method nsSeconds private unguarded                       /* a date, in seconds since 1970 */
  use strict arg o
  return self~send(.OcV~new("@", o), "timeIntervalSince1970", .array~new)~v
::method nowSeconds private unguarded
  return self~nsSeconds(self~send(.OcV~new("#", self~classNamed("NSDate")), "date", .array~new)~v)
::method webDate private unguarded                         /* Wed, 09-Mar-2039 23:00:35 GMT: seconds since 1970, "" when it is none */
  use strict arg s
  d = 0; m = 0; y = ""; t = ""; do w over s~translate("   ", ",-" || "09"x)~space~makeArray(" "); if w~pos(":") > 0 then t = w; else if w~datatype("W") then do; if d = 0 then d = w; else y = w; end; else do; k = wordpos(w~left(3)~lower, "jan feb mar apr may jun jul aug sep oct nov dec"); if k > 0 then m = k; end; end
  if d = 0 | m = 0 | y == "" | t == "" then return ""; if y < 70 then y = y + 2000; else if y < 100 then y = y + 1900; parse var t h ":" n ":" z; if z == "" then z = 0; return self~daysTo(y, m, d) * 86400 + h * 3600 + n * 60 + z
::method cookiesIn private unguarded                       /* a header, split at the commas between two cookies */
  use strict arg s, url
  l = .array~new; b = 1; i = 1
  do forever; k = s~pos(",", i); if k = 0 then leave; i = k + 1; rest = s~substr(i); e = rest~pos("="); c = rest~verify(";,", "M"); if e > 0 & (c = 0 | e < c) then if rest~left(e - 1)~strip~pos(" ") = 0 then do; l~append(s~substr(b, k - b)); b = i; end; end; l~append(s~substr(b)); r = .array~new
  u = self~urlParts(url); do x over l; parse var x first ";" more; if first~pos("=") = 0 then iterate; parse var first n "=" v; d = self~cookieBare; d["name"] = n~strip; d["value"] = v~strip; if d["name"] == "" then iterate; if u~hasIndex("host") then d["domain"] = u["host"]; p = u["path"]; if p~lastPos("/") > 1 then d["path"] = p~left(p~lastPos("/") - 1); age = ""
    do y over more~makeArray(";"); parse var y k "=" v; k = k~strip~lower; v = v~strip
      select case k
        when "path" then if v~left(1) == "/" then d["path"] = v
        when "domain" then if v \== "" then do; if v~left(1) \== "." then v = "." || v; d["domain"] = v; end
        when "expires" then d["until"] = self~webDate(v)
        when "max-age" then if v~datatype("W") then age = v
        when "secure" then d["secure"] = .true
        when "httponly" then d["only"] = .true
        when "version" then if v~datatype("W") then d["version"] = v + 0
        when "samesite" then d["same"] = v~lower
        when "comment" then d["comment"] = v
        otherwise nop
      end
    end
    if age \== "" then d["until"] = self~nowSeconds + age; r~append(d)
  end
  return r
::method xi_nshttpcookie_init unguarded
  use strict arg o, args
  return .OcV~new("@NSHTTPCookie", self~cookieNew(self~cookieBare, o))
::method xi_nshttpcookie_initWithProperties_ unguarded
  use strict arg o, args
  d = self~cookieFrom(args[1]~v); if d == .nil then return .OcV~new("@NSHTTPCookie", .nil); return .OcV~new("@NSHTTPCookie", self~cookieNew(d, o))
::method xc_nshttpcookie_cookieWithProperties_ unguarded
  use strict arg c, args
  d = self~cookieFrom(args[1]~v); if d == .nil then return .OcV~new("@NSHTTPCookie", .nil); return .OcV~new("@NSHTTPCookie", self~cookieNew(d))
::method xc_nshttpcookie_cookiesWithResponseHeaderFields_forURL_ unguarded
  use strict arg c, args
  r = .array~new; t = args[1]~v~data; do i = 1 to t~keys~items; if self~text(t~keys[i])~caselessEquals("Set-Cookie") then do d over self~cookiesIn(self~plain(t~values[i]), self~absolute(args[2]~v)); r~append(self~cookieNew(d)); end; end; return self~arrayOf(r)
::method cookieLine private unguarded
  use strict arg l
  s = ""; do o over l; if s \== "" then s = s || "; "; s = s || o~data["name"] || "=" || o~data["value"]; end; return s
::method xc_nshttpcookie_requestHeaderFieldsWithCookies_ unguarded
  use strict arg c, args
  d = self~freshTable(.nil); s = ""; if args[1]~v \== .nil then s = self~cookieLine(args[1]~v~data); if s \== "" then self~tablePut(d, self~strObj("Cookie"), self~strObj(s)); return .OcV~new("@NSDictionary", d)
::method dateFor private unguarded
  use strict arg s
  if s == "" then return .OcV~new("@NSDate", .nil); return self~send(.OcV~new("#", self~classNamed("NSDate")), "dateWithTimeIntervalSince1970:", .array~of(.OcV~new("double", s)))
::method xi_nshttpcookie_properties unguarded
  use strict arg o, args
  x = o~data; d = self~freshTable(.nil); do k over .array~of("Name name", "Value value", "Domain domain", "Path path"); parse var k n f; self~tablePut(d, self~strObj(n), self~strObj(x[f])); end; self~tablePut(d, self~strObj("Version"), self~strObj(x["version"])); if x["secure"] then self~tablePut(d, self~strObj("Secure"), self~strObj("TRUE")); if x["until"] == "" then self~tablePut(d, self~strObj("Discard"), self~strObj("TRUE")); else self~tablePut(d, self~strObj("Expires"), self~dateFor(x["until"])~v); return .OcV~new("@NSDictionary", d)
::method xi_nshttpcookie_name unguarded
  use strict arg o, args
  return self~ns(o~data["name"])
::method xi_nshttpcookie_value unguarded
  use strict arg o, args
  return self~ns(o~data["value"])
::method xi_nshttpcookie_domain unguarded
  use strict arg o, args
  return self~ns(o~data["domain"])
::method xi_nshttpcookie_path unguarded
  use strict arg o, args
  return self~ns(o~data["path"])
::method xi_nshttpcookie_expiresDate unguarded
  use strict arg o, args
  return self~dateFor(o~data["until"])
::method xi_nshttpcookie_isSecure unguarded
  use strict arg o, args
  return self~bool(o~data["secure"])
::method xi_nshttpcookie_isHTTPOnly unguarded
  use strict arg o, args
  return self~bool(o~data["only"])
::method xi_nshttpcookie_isSessionOnly unguarded
  use strict arg o, args
  return self~bool(o~data["until"] == "")
::method xi_nshttpcookie_version unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["version"])
::method xi_nshttpcookie_comment unguarded
  use strict arg o, args
  if o~data["comment"] == "" then return .OcV~new("@NSString", .nil); return self~ns(o~data["comment"])
::method xi_nshttpcookie_commentURL unguarded
  use strict arg o, args
  return .OcV~new("@NSURL", .nil)
::method xi_nshttpcookie_portList unguarded
  use strict arg o, args
  return .OcV~new("@NSArray", .nil)
::method xi_nshttpcookie_copy unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSHTTPCookie")
::method xi_nshttpcookie_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSHTTPCookie")
::method cookieText private unguarded
  use strict arg o
  d = o~data; return d["name"] || "0a"x || d["value"] || "0a"x || d["domain"] || "0a"x || d["path"] || "0a"x || d["until"] d["secure"] d["only"]
::method xi_nshttpcookie_isEqual_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~bool(.false); if \self~kindOf(args[1]~v, "NSHTTPCookie") then return self~bool(.false); return self~bool(self~cookieText(o) == self~cookieText(args[1]~v))
::method xi_nshttpcookie_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~cookieText(o)~length)
::method xi_nshttpcookie_description unguarded
  use strict arg o, args
  d = o~data; return self~ns('<NSHTTPCookie version:' || d["version"] 'name:"' || d["name"] || '" value:"' || d["value"] || '" expiresDate:"' || word("(null) set", 1 + (d["until"] \== "")) || '" sessionOnly:' || word("FALSE TRUE", 1 + (d["until"] == "")) 'domain:"' || d["domain"] || '" path:"' || d["path"] || '" isSecure:' || word("FALSE TRUE", 1 + d["secure"]) || '>')
/* where they are kept */
::method jarNew private unguarded
  o = self~boxFor("NSHTTPCookieStorage"); o~data["accept"] = 2; o~data["jar"] = .array~new; a = self~create("NSMutableArray"); a~data = .array~new; self~put2(o, "list", a); self~drop(a); return o
::method sharedJar private unguarded
  s = self~singles; if \s~hasIndex("NSHTTPCookieStorage") then do; o = self~jarNew; self~keep(o); s["NSHTTPCookieStorage"] = o; end; return s["NSHTTPCookieStorage"]
::method jarFor private unguarded                          /* the store that a load reads and writes, or .nil */
  use strict arg l
  f = l["config"]; if f == .nil then return self~sharedJar; if \f~data["setcookies"] then return .nil; if \f~data~hasIndex("jar") then return .nil; return f~data["jar"]
::method jarList private unguarded
  use strict arg o
  return o~data["list"]~data
::method jarOut private unguarded
  use strict arg o, i
  l = self~jarList(o); c = l[i]; l~delete(i); self~markTouched(o~data["list"]); self~drop(c)
::method jarEmpty private unguarded
  use strict arg o
  do while self~jarList(o)~items > 0; self~jarOut(o, 1); end
::method jarPut private unguarded
  use strict arg o, c
  if o~data["accept"] = 1 then return; l = self~jarList(o); d = c~data; do i = l~items to 1 by -1; e = l[i]~data; if e["name"] == d["name"] & e["domain"]~caselessEquals(d["domain"]) & e["path"] == d["path"] then self~jarOut(o, i); end
  if d["until"] \== "" then if d["until"] <= self~nowSeconds then return; self~keep(c); l~append(c); self~markTouched(o~data["list"])
::method cookiesTaken private unguarded
  use strict arg o, headers, url
  do h over headers; if h[1]~caselessEquals("Set-Cookie") then do d over self~cookiesIn(h[2], url); self~jarPut(o, self~cookieNew(d)); end; end
::method cookiesAt private unguarded                       /* those for an address, the longest path first */
  use strict arg o, url
  u = self~urlParts(url); if \u~hasIndex("host") then return .array~new; host = u["host"]~lower; path = u["path"]; if path == "" then path = "/"; now = self~nowSeconds; r = .array~new
  do c over self~jarList(o); d = c~data; w = d["domain"]~lower; if w~left(1) == "." then do; if host \== w~substr(2) & host~right(w~length) \== w then iterate; end; else if host \== w then iterate
    if d["secure"] & u["scheme"]~lower \== "https" then iterate; if d["until"] \== "" then if d["until"] <= now then iterate; p = d["path"]; if p \== "/" & path \== p then do; if path~left(p~length) \== p then iterate; if p~right(1) \== "/" & path~subchar(p~length + 1) \== "/" then iterate; end; r~append(c); end
  return r~stableSortWith(.OcByPath~new)
::method xc_nshttpcookiestorage_sharedHTTPCookieStorage unguarded
  use strict arg c, args
  return .OcV~new("@NSHTTPCookieStorage", self~sharedJar)
::method xi_nshttpcookiestorage_cookies unguarded
  use strict arg o, args
  return self~arrayOf(self~jarList(o)~copy)
::method xi_nshttpcookiestorage_cookiesForURL_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~arrayOf(.array~new); return self~arrayOf(self~cookiesAt(o, self~absolute(args[1]~v)))
::method xi_nshttpcookiestorage_setCookie_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then self~jarPut(o, args[1]~v); return self~void
::method xi_nshttpcookiestorage_setCookies_forURL_mainDocumentURL_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then do c over args[1]~v~data; self~jarPut(o, c); end; return self~void
::method xi_nshttpcookiestorage_deleteCookie_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~void; d = args[1]~v~data; l = self~jarList(o); do i = l~items to 1 by -1; e = l[i]~data; if e["name"] == d["name"] & e["domain"]~caselessEquals(d["domain"]) & e["path"] == d["path"] then self~jarOut(o, i); end; return self~void
::method xi_nshttpcookiestorage_removeCookiesSinceDate_ unguarded
  use strict arg o, args
  self~jarEmpty(o); return self~void
::method xi_nshttpcookiestorage_cookieAcceptPolicy unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["accept"])
::method xi_nshttpcookiestorage_setCookieAcceptPolicy_ unguarded
  use strict arg o, args
  o~data["accept"] = self~convert(args[1], "ulong"); return self~void
::method xi_nshttpcookiestorage_sortedCookiesUsingDescriptors_ unguarded
  use strict arg o, args
  return self~send(self~xi_nshttpcookiestorage_cookies(o, .array~new), "sortedArrayUsingDescriptors:", args)
::class OcByPath mixinclass Comparator
::method compare unguarded
  use strict arg a, b
  return (b~data["path"]~length - a~data["path"]~length)~sign
