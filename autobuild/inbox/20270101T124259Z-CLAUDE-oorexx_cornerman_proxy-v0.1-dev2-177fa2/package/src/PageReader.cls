/* PageReader.cls - what a proxy needs to know of an HTML page: its words, its links, and the
   elements that point somewhere. It makes no document and runs nothing.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.
     .PageReader~tags(html, names)      array of tags: name, from, to, text, end (after </script>)
     .PageReader~attribute(tag, name)   its value, character names resolved; .nil when absent
     .PageReader~words(html)            directory: title, text
     .PageReader~links(html, base)      addresses of <a href>, in order, each once            */
::class PageReader public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant BLOCKS "address article aside blockquote br dd div dl dt fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6 header hr li main nav ol option p pre section table td th title tr ul"

/* the tag that starts at that place: directory, or .nil when it is not one */
::method tagAt class unguarded
  use strict arg html, at
  c = html~substr(at + 1, 1)
  closing = c == "/"
  p = at + 1 + closing
  if \html~substr(p, 1)~datatype("M") then return .nil
  e = html~verify("20090a0d0c"x || "/>", "M", p)
  if e = 0 then return .nil
  d = .directory~new
  d["name"] = html~substr(p, e - p)~lower
  d["closing"] = closing
  d["from"] = at
  /* the end is the first > that is not inside quotes */
  q = e
  do forever
    n = html~verify(">""'", "M", q)
    if n = 0 then return .nil
    c = html~substr(n, 1)
    if c == ">" then leave
    /* a quote counts only after = */
    if html~substr(max(at, n - 20), n - max(at, n - 20))~strip("T")~right(1) == "=" then do
      m = html~pos(c, n + 1)
      if m = 0 then return .nil
      q = m + 1
    end
    else q = n + 1
  end
  d["to"] = n
  d["text"] = html~substr(at, n - at + 1)
  d["end"] = n
  return d

/* where the text of this element ends when nothing in it is markup */
::method rawEnd class unguarded
  use strict arg html, name, from
  p = html~caselessPos("</" || name, from)
  if p = 0 then return html~length
  e = html~pos(">", p)
  if e = 0 then return html~length
  return e

::method tags class unguarded
  use strict arg html, names
  out = .array~new
  at = 1
  do forever
    p = html~pos("<", at)
    if p = 0 then leave
    if html~substr(p, 4) == "<!--" then do
      e = html~pos("-->", p + 4)
      if e = 0 then leave
      at = e + 3
      iterate
    end
    t = self~tagAt(html, p)
    if t == .nil then do
      at = p + 1
      iterate
    end
    at = t["to"] + 1
    if \t["closing"] then if wordpos(t["name"], "script style textarea title") > 0 then do
      t["end"] = self~rawEnd(html, t["name"], at)
      at = t["end"] + 1
    end
    if \t["closing"] then if wordpos(t["name"], names) > 0 then out~append(t)
  end
  return out

::method attribute class unguarded
  use strict arg tag, name
  text = tag["text"]
  at = tag["name"]~length + 2
  do forever
    at = text~verify("20090a0d0c"x || "/", "N", at)
    if at = 0 | at >= text~length then return .nil
    e = text~verify("20090a0d0c"x || "/>=", "M", at + 1)
    if e = 0 then return .nil
    n = text~substr(at, e - at)~lower
    v = ""
    q = text~verify("20090a0d0c"x, "N", e)
    if q > 0 then if text~substr(q, 1) == "=" then do
      q = text~verify("20090a0d0c"x, "N", q + 1)
      if q = 0 then return .nil
      c = text~substr(q, 1)
      if c == '"' | c == "'" then do
        z = text~pos(c, q + 1)
        if z = 0 then return .nil
        v = text~substr(q + 1, z - q - 1)
        e = z + 1
      end
      else do
        z = text~verify("20090a0d0c"x || ">", "M", q)
        if z = 0 then z = text~length + 1
        v = text~substr(q, z - q)
        e = z
      end
    end
    if n == name then return self~plain(v)
    at = e
  end

/* character names and numbers become characters */
::method plain class unguarded
  use strict arg text
  if text~pos("&") = 0 then return text
  out = .MutableBuffer~new
  at = 1
  do forever
    p = text~pos("&", at)
    if p = 0 then leave
    out~append(text~substr(at, p - at))
    at = p + 1
    s = text~pos(";", p)
    c = ""
    if s > 0 & s - p <= 33 then do
      n = text~substr(p + 1, s - p - 1)
      select
        when n~left(2)~lower == "#x" & n~length <= 8 then if n~substr(3)~datatype("X") & n~length > 2 then c = .HtmlEntities~byNumber(n~substr(3)~x2d)
        when n~left(1) == "#" & n~length <= 9 then if n~substr(2)~datatype("W") & n~substr(2)~verify("0123456789") = 0 then c = .HtmlEntities~byNumber(n~substr(2))
        otherwise c = .HtmlEntities~of(n)
      end
      if c \== "" then at = s + 1
    end
    if c == "" then c = "&"
    out~append(c)
  end
  out~append(text~substr(at))
  return out~string

::method words class unguarded
  use strict arg html
  out = .MutableBuffer~new
  title = ""
  at = 1
  do forever
    p = html~pos("<", at)
    if p = 0 then do
      out~append(html~substr(at))
      leave
    end
    if p > at then out~append(html~substr(at, p - at))
    if html~substr(p, 4) == "<!--" then do
      e = html~pos("-->", p + 4)
      if e = 0 then leave
      at = e + 3
      iterate
    end
    if html~substr(p, 2) == "<!" | html~substr(p, 2) == "<?" then do
      e = html~pos(">", p)
      if e = 0 then leave
      at = e + 1
      iterate
    end
    t = self~tagAt(html, p)
    if t == .nil then do
      out~append("<")
      at = p + 1
      iterate
    end
    at = t["to"] + 1
    if \t["closing"] then if wordpos(t["name"], "script style title textarea noscript template svg") > 0 then do
      e = self~rawEnd(html, t["name"], at)
      if t["name"] == "title" & title == "" then do
        c = html~caselessPos("</title", at)
        if c = 0 then c = html~length + 1
        title = self~plain(html~substr(at, c - at))~translate(" ", "0a0d09"x)~space
      end
      at = e + 1
      iterate
    end
    if wordpos(t["name"], self~BLOCKS) > 0 then out~append("0a"x)
    else if wordpos(t["name"], "a b i em strong span code sub sup small u q abbr mark") = 0 then out~append(" ")
  end
  text = self~plain(out~string~changeStr("0d"x, "0a"x)~changeStr("09"x, " "))
  lines = .MutableBuffer~new
  blank = .true
  do l over text~makeArray("0a"x)
    l = l~changeStr("c2a0"x, " ")~space
    if l == "" then do
      if \blank then lines~append("0a"x)
      blank = .true
      iterate
    end
    lines~append(l, "0a"x)
    blank = .false
  end
  d = .directory~new
  d["title"] = title
  d["text"] = lines~string~strip("B", "0a"x)
  return d

::method links class unguarded
  use strict arg html, base
  out = .array~new
  seen = .set~new
  do t over self~tags(html, "a base")
    href = self~attribute(t, "href")
    if href == .nil then iterate
    if t["name"] == "base" then do
      base = .WebUrl~resolve(base, href)
      iterate
    end
    if self~attribute(t, "download") \== .nil then iterate
    rel = self~attribute(t, "rel")
    if rel \== .nil then if wordpos("nofollow", rel~lower) > 0 then iterate
    parse var href href "#" .
    if href~strip == "" then iterate
    u = .WebUrl~parseURL(.WebUrl~resolve(base, href~strip))
    if wordpos(u["scheme"], "http https") = 0 then iterate
    if seen~hasIndex(u["text"]) then iterate
    seen~put(u["text"])
    out~append(u["text"])
  end
  return out
::requires "HtmlEntities.cls"
::requires "WebUrl.cls"
