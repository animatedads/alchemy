/* JobWords.cls -- what the readers of every kind of job share: the reading of an
 * essay sentence by sentence, lists of words, and which word may go into a script.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
::class JobWords public mixinclass Object

::method usual
  use arg key, question, took
  if \self~said~hasIndex(key) then self~decided~append(question "**"took"**")

::method listed
  use arg things
  out = ""
  do i = 1 to things~items
    if i == things~items & i > 1 then out = out "and" things[i]
    else if i > 1 then out = out"," things[i]
    else out = things[i]
  end
  return out

/* "x, y and z" or "x or y" */
::method items
  use arg text
  out = .array~new
  text = text~changeStr(",", " and ")~changeStr(" or ", " and ")~space
  do while text \== ""
    parse var text one " and " text
    one = one~strip
    if one~word(1) == "and" then one = one~subword(2)
    if one \== "" then out~append(one)
  end
  return out

/* letters, digits, blanks and - _ . only: it goes into the code and to the shell */
::method plain
  use arg word, more = ""
  return word \== "" & word~verify(xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || " -_." || more) == 0 & word~pos("..") == 0 & \word~abbrev(".") & \word~abbrev("-")

::method set
  use arg key, words
  if words~items == 0 then return .false
  do w over words
    if \self~plain(w) then return .false
  end
  self~rules[key] = words
  self~said~put(key)
  return .true

