/* CornermanRoutes.cls -- the transfer routes for oorexx_https_server
 *
 *  Architecture: Tom Dyer (7 Dec 2026 17:08 and 17:12)
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          oorexx_https_server_v0.4.4 (HttpRequest, HttpResponse,
 *                interceptor contract)
 *  Expectations: tests/files/expected.txt FS03-FS08, FS15 (REQ-00008337)
 *
 *    POST /fronted/upload/<ticket>    raw body: the sheet
 *    GET  /fronted/download/<ticket>  the delivery
 *
 *  The server's routes are exact, so these are served by an interceptor
 *  whose before-method answers the two prefixes and passes everything else
 *  on (server~interceptor(routes, "beforeRequest", "afterResponse")). The
 *  web session comes from the cm_session cookie; the ticket must belong to
 *  that session's account. Every refusal of a ticket is 404, whatever the
 *  reason (FS08).
 *
 *  Deployment notes:
 *   - set the server's maxBodyBytes to at least UPLOAD_MAX_BYTES (16 MiB);
 *     the server refuses a larger body with 413 before this code runs;
 *   - the server's access log prints the request target, ticket included.
 *     A ticket is one use and bound to its account's session, so a logged
 *     ticket cannot be replayed by someone else; turn the access log off,
 *     or keep it where the service log is kept, all the same.
 *  These objects are tested in process (FS15); no live listener is claimed.
 */

::requires "https_server.cls"

::class CmTransferRoutes public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-08"
::constant UP "/fronted/upload/"
::constant DOWN "/fronted/download/"
::constant UPSVC "/service/upload/"   /* dev10: a service job's input (SV04) */

::method init
  expose service
  use strict arg service

::method beforeRequest
  use strict arg request, context = .nil
  path = request~path
  if path~left(self~UP~length) == self~UP then do
    if request~method \== "POST" then return .HttpUtil~response(405)~header("Allow", "POST")
    return self~upload(path~substr(self~UP~length + 1), request)
  end
  if path~left(self~UPSVC~length) == self~UPSVC then do
    if request~method \== "POST" then return .HttpUtil~response(405)~header("Allow", "POST")
    return self~upload(path~substr(self~UPSVC~length + 1), request)
  end
  if path~left(self~DOWN~length) == self~DOWN then do
    if request~method \== "GET" & request~method \== "HEAD" then return .HttpUtil~response(405)~header("Allow", "GET")
    return self~download(path~substr(self~DOWN~length + 1), request)
  end
  return .nil

::method afterResponse
  use strict arg request, response, context = .nil
  return response

::method upload private
  expose service
  use strict arg ticket, request
  r = service~transferIn(ticket, .CmTransferRoutes~sessionOf(request), request~body)
  if r~ok then return .CmTransferRoutes~json(201, r~code, r~value)
  return .CmTransferRoutes~json(.CmTransferRoutes~statusOf(r~code), r~code, .nil, r~detail)

::method download private
  expose service
  use strict arg ticket, request
  r = service~transferOut(ticket, .CmTransferRoutes~sessionOf(request))
  if \r~ok then return .CmTransferRoutes~json(.CmTransferRoutes~statusOf(r~code), r~code, .nil, r~detail)
  v = r~value
  resp = .HttpResponse~new(200, v["content"], .CmTransferRoutes~mediaType(v["format"]))
  resp~header("Content-Disposition", 'attachment; filename="' || v["name"] || '"')
  resp~header("Cache-Control", "no-store")
  resp~header("X-Content-Type-Options", "nosniff")
  return resp

::method sessionOf class
  /* the cm_session cookie's value, or "" */
  use strict arg request
  c = request~header("cookie", "")
  do part over c~makeArray(";")
    parse var part k "=" v
    if k~strip == "cm_session" then return v~strip
  end
  return ""

::method statusOf class
  use strict arg code
  select
    when code = "NOT_FOUND" | code = "UNKNOWN_JOB" then return 404
    when code = "TOO_LARGE" then return 413
    when code = "UNSUPPORTED_FORMAT" then return 415
    when code = "QUOTA" then return 507
    when code = "WRONG_STATE" | code = "MAPPING_EXPIRED" then return 409
    when wordpos(code, "STANDBY FENCED DRAINING BUSY_SNAPSHOT SCHEMA_NEWER BUSY") > 0 then return 503
    otherwise return 400
  end

::method jsonText class
  use strict arg t
  t = t~changeStr("\", "\\")~changeStr('"', '\"')
  return t~translate(" ", xrange("00"x, "1F"x))

::method mediaType class
  use strict arg fmt
  select
    when fmt = "xlsx" then return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    when fmt = "ods" then return "application/vnd.oasis.opendocument.spreadsheet"
    otherwise return "text/csv; charset=utf-8"
  end

::method json class
  /* a small answer: the code, the service's own explanation, and for an
     upload its format and size; a refused ticket says only "not found"  */
  use strict arg status, code, value, detail = ""
  t = '{"code":"' || code || '"'
  if value \== .nil then do k over .array~of("format", "bytes")
    if value~hasIndex(k) then t = t || ',"' || k || '":"' || value[k] || '"'
  end
  if detail \== .nil then if detail <> "" then t = t || ',"detail":"' || .CmTransferRoutes~jsonText(detail~string) || '"'
  t = t || '}'
  resp = .HttpResponse~json(t, status)
  resp~header("Cache-Control", "no-store")
  return resp
