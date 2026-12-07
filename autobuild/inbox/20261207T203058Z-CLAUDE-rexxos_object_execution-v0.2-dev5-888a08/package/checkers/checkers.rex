/* Checkers console -- English draughts movement, White human / Black engine. */
parse arg depth .
if depth == "" then depth = 5
if \datatype(depth, "W") then exit 2
if depth < 1 then exit 2
.Checkers~new(depth)~playLoop
::requires 'Checkers.cls'
