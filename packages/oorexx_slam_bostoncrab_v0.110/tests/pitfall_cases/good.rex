/* none of these is a trap */
phrase = '"' || ('the' x) || '"'
call out '  UNREAD  ' || x
hi = 'D0'x; bits = '0101'b
say 'a (b)' /* '"'( in a comment */
::resource dialogText
Edit the name '"'(here) and 'text'x
EDIT
::END
::resource other end "@@"
Edit again; EDIT
@@
call mycall(.true)
say result
