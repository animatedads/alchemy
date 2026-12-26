/* test_examples.rex - run every EXAMPLE line in examples.tsv against
   the proxy classes. This proves the proxy agrees with its own
   examples; Claude's interpreter is the outside judge.
   Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3).
   Run from package root: rexx tests/test_examples.rex */
fails = 0
passes = 0
stream = .stream~new("examples.tsv")
stream~open("READ")
do while stream~lines > 0
  line = stream~linein
  if line~left(1) == "#" | line == "" then iterate
  fields = line~makeArray("09"x)
  if fields[1] \== "EXAMPLE" then iterate
  expr = fields[3]
  expected = fields[4]
  call checkExample expr, expected
end
stream~close
say "examples:" passes "passed," fails "failed"
if fails > 0 then exit 1
exit 0

checkExample:
procedure expose passes fails
use arg expr, expected
signal on syntax name exampleFailed
outcome = evalExpr(expr)
rendered = render(outcome, expected)
if rendered == expected then passes = passes + 1
else do
  fails = fails + 1
  say "FAIL:" expr "->" rendered "(expected" expected || ")"
end
return
exampleFailed:
fails = fails + 1
say "FAIL (raised):" expr "-" condition("O")["ADDITIONAL"][1]
return

render:
procedure
use arg value, expected
if value == .nil then return "nil"
if value~isA(.String) then do
  if expected == "YES" | expected == "NO" then do
    if value == "1" then return "YES"
    if value == "0" then return "NO"
  end
  return value
end
name = .AppleProxy~nameForInstance(value)
if name == "NSString" | name == "NSMutableString" then -
  return value~stringValue
if name == "NSNumber" then return value~stringValue~stringValue
if value~isA(.Class) then return .AppleProxy~nameForClassObject(value)
if name == "NSRange" | name == "NSPoint" | name == "NSSize" | -
   name == "NSRect" then return value~description~stringValue
desc = value~msg("description")
if desc == .nil then return "nil"
return desc~stringValue

evalExpr:
procedure
use arg expr
expr = expr~strip
if expr~left(1) \== "[" then -
  raise syntax 93.964 array("example is not a message:" expr)
inner = expr~substr(2, expr~length - 2)~strip
parse var inner receiverToken rest
/* receiverToken by first word is wrong for literals with spaces;
   re-split properly: */
split = splitReceiver(inner)
receiverToken = split[1]
rest = split[2]~strip
receiver = evalReceiver(receiverToken)
parsed = parseMessage(rest)
selector = parsed[1]
args = parsed[2]
if selector == "arrayWithObjects:" then do
  list = .array~new
  do a over args
    if a \== .nil then list~append(a)
  end
  args = .array~of(list)
end
return .AppleProxy~send(receiver, selector, args)

splitReceiver:
procedure
use arg inner
first = inner~left(1)
if first == "@" then do
  second = inner~substr(2, 1)
  if second == '"' then do
    endQuote = inner~pos('"', 3)
    return .array~of(inner~left(endQuote), inner~substr(endQuote + 1))
  end
  if second == "[" | second == "{" then do
    close = matchingClose(inner, 2)
    return .array~of(inner~left(close), inner~substr(close + 1))
  end
  /* @42, @YES */
  parse var inner token rest
  return .array~of(token, rest)
end
if first == "[" then do
  close = matchingClose(inner, 1)
  return .array~of(inner~left(close), inner~substr(close + 1))
end
parse var inner token rest
return .array~of(token, rest)

matchingClose:
procedure
use arg text, start
open = text~substr(start, 1)
closeCh = "]"
if open == "{" then closeCh = "}"
depth = 0
inQuote = 0
do i = start to text~length
  ch = text~substr(i, 1)
  if ch == '"' then inQuote = \inQuote
  else if \inQuote then do
    if ch == open then depth = depth + 1
    else if ch == closeCh then do
      depth = depth - 1
      if depth == 0 then return i
    end
  end
end
raise syntax 93.964 array("unbalanced brackets:" text)

evalReceiver:
procedure
use arg token
token = token~strip
if token~left(1) == '"' then -
  return token~substr(2, token~length - 2)
if token~left(2) == '@"' then -
  return .NSString~msg("stringWithString:", -
    token~substr(3, token~length - 3))
if token~left(2) == "@[" then do
  inner = token~substr(3, token~length - 3)~strip
  items = .array~new
  if inner \== "" then do
    do part over splitTopLevel(inner)
      items~append(evalReceiver(part~strip))
    end
  end
  return .NSArray~msg("arrayWithObjects:", items)
end
if token~left(2) == "@{" then do
  inner = token~substr(3, token~length - 3)~strip
  dict = .NSMutableDictionary~new
  if inner \== "" then do
    do part over splitTopLevel(inner)
      colon = part~pos(":")
      key = evalReceiver(part~left(colon - 1)~strip)
      value = evalReceiver(part~substr(colon + 1)~strip)
      dict~msg("setObject:forKey:", value, key)
    end
  end
  return dict
end
if token~left(1) == "@" then do
  literal = token~substr(2)
  if literal == "YES" then return .NSNumber~msg("numberWithBool:", 1)
  if literal == "NO" then return .NSNumber~msg("numberWithBool:", 0)
  return .NSNumber~msg("numberWithDouble:", literal)
end
if token~left(1) == "[" then return evalExpr(token)
if token == "nil" then return .nil
cls = .AppleProxy~classNamed(token)
if cls == .nil then -
  raise syntax 93.964 array("unknown receiver:" token)
return cls

splitTopLevel:
procedure
use arg text
parts = .array~new
depth = 0
inQuote = 0
start = 1
do i = 1 to text~length
  ch = text~substr(i, 1)
  if ch == '"' then inQuote = \inQuote
  else if \inQuote then do
    if ch == "[" | ch == "{" | ch == "(" then depth = depth + 1
    else if ch == "]" | ch == "}" | ch == ")" then depth = depth - 1
    else if ch == ",", depth == 0 then do
      parts~append(text~substr(start, i - start))
      start = i + 1
    end
  end
end
parts~append(text~substr(start))
return parts

parseMessage:
procedure
use arg rest
selector = ""
args = .array~new
i = 1
do while i <= rest~length
  do while i <= rest~length, rest~substr(i, 1) == " "
    i = i + 1
  end
  if i > rest~length then leave
  start = i
  do while i <= rest~length, -
      verify(rest~substr(i, 1), -
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") == 0
    i = i + 1
  end
  word = rest~substr(start, i - start)
  if i <= rest~length, rest~substr(i, 1) == ":" then do
    selector = selector || word || ":"
    i = i + 1
    do while i <= rest~length, rest~substr(i, 1) == " "
      i = i + 1
    end
    argToken = readArgToken(rest, i)
    args~append(evalArg(argToken[1]))
    i = argToken[2]
    do while i <= rest~length, rest~substr(i, 1) == " "
      i = i + 1
    end
    if i <= rest~length, rest~substr(i, 1) == "," then do
      /* variadic continuation: further arguments follow */
      i = i + 1
      do while i <= rest~length, rest~substr(i, 1) == " "
        i = i + 1
      end
      do while i <= rest~length
        argToken = readArgToken(rest, i)
        args~append(evalArg(argToken[1]))
        i = argToken[2]
        do while i <= rest~length, rest~substr(i, 1) == " "
          i = i + 1
        end
        if i <= rest~length, rest~substr(i, 1) == "," then i = i + 1
        else leave
        do while i <= rest~length, rest~substr(i, 1) == " "
          i = i + 1
        end
      end
      leave
    end
  end
  else do
    selector = selector || word
    leave
  end
end
return .array~of(selector, args)

readArgToken:
procedure
use arg text, start
ch = text~substr(start, 1)
if ch == "@" then do
  second = text~substr(start + 1, 1)
  if second == '"' then do
    endQuote = text~pos('"', start + 2)
    return .array~of(text~substr(start, endQuote - start + 1), endQuote + 1)
  end
  if second == "[" | second == "{" then do
    close = matchingClose(text, start + 1)
    return .array~of(text~substr(start, close - start + 1), close + 1)
  end
  if text~substr(start, 10) == "@selector(" then do
    close = text~pos(")", start)
    return .array~of(text~substr(start, close - start + 1), close + 1)
  end
end
if text~substr(start, 12) == "NSMakeRange(" then do
  close = text~pos(")", start)
  return .array~of(text~substr(start, close - start + 1), close + 1)
end
if ch == "[" then do
  close = matchingClose(text, start)
  return .array~of(text~substr(start, close - start + 1), close + 1)
end
i = start
do while i <= text~length, text~substr(i, 1) \== " "
  i = i + 1
end
return .array~of(text~substr(start, i - start), i)

evalArg:
procedure
use arg token
token = token~strip
if token~left(10) == "@selector(" then -
  return token~substr(11, token~length - 11)
if token~left(12) == "NSMakeRange(" then do
  inner = token~substr(13, token~length - 13)
  parse var inner loc "," len
  return .NSRange~make(loc~strip, len~strip)
end
if token == "YES" then return 1
if token == "NO" then return 0
if token == "nil" then return .nil
if datatype(token, "N") then return token
return evalReceiver(token)

::requires "../src/appleproxy.cls"
