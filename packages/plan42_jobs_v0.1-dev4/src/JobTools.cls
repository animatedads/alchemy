/* JobTools.cls -- what every job needs: the order of versions, files, one word for the shell.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
::class JobTools public mixinclass Object

/* -1, 0, 1: dev9 before dev10; 1.0-rc1 before 1.0 */
::method compare
  use arg a, b
  a = self~pieces(a)
  b = self~pieces(b)
  do i = 1 to max(a~items, b~items)
    x = ""
    y = ""
    if i <= a~items then x = a[i]
    if i <= b~items then y = b[i]
    if x == y then iterate
    if x == "" then do
      if y~datatype("W") then return -1
      return 1
    end
    if y == "" then do
      if x~datatype("W") then return 1
      return -1
    end
    if x~datatype("W") & y~datatype("W") then do
      if x = y then iterate
      return (x > y) - (x < y)
    end
    if x~datatype("W") then return 1
    if y~datatype("W") then return -1
    return (x >> y) - (x << y)
  end
  return 0

::method pieces
  use arg v
  out = .array~new
  word = ""
  do i = 1 to v~length
    ch = v~substr(i, 1)
    if ".-_ "~pos(ch) > 0 then do
      if word \== "" then out~append(word)
      word = ""
      iterate
    end
    if word \== "" then if word~right(1)~datatype("W") \== ch~datatype("W") then do
      out~append(word)
      word = ""
    end
    word = word || ch~lower
  end
  if word \== "" then out~append(word)
  return out

/* ---- small things */

/* "name": "value" in a piece of json text */
::method member
  use arg text, name
  parse var text before '"' (name) '"' after
  at = text~pos('"'name'"')
  if at == 0 then return ""
  rest = text~substr(at + name~length + 2)~strip
  if rest~left(1) \== ":" then return ""
  rest = rest~substr(2)~strip
  if rest~left(1) \== '"' then return ""
  parse var rest '"' value '"'
  return value

::method files
  use arg where
  call SysFileTree where"/*", "t.", "FSO"
  out = .array~new
  do i = 1 to t.0
    out~append(t.i)
  end
  return out~sort

::method slurp
  use arg path
  f = .stream~new(path)
  text = f~charIn(1, f~chars)
  f~close
  return text

/* one word for the shell, whatever is in the name */
::method q
  use arg text
  return "'"text~changeStr("'", "'\''")"'"

::method lines
  use arg command
  address system command with output stem o. error stem e.
  out = .array~new
  if rc \== 0 then return out
  do i = 1 to o.0
    out~append(o.i)
  end
  return out

::method first
  use arg command
  all = self~lines(command)
  if all~items == 0 then return ""
  return all[1]

::method folders
  use arg path
  at = 2
  do forever
    at = path~pos("/", at)
    if at == 0 then leave
    call SysMkDir path~left(at - 1)
    at = at + 1
  end

::method say
  use arg text
  .error~lineOut(time() text)

