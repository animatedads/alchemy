/* newuser.rex NAME - makes a token. The rules get only its hash; the token is shown once. */
parse arg name .
if name == "" then do
  say "usage: rexx bin/newuser.rex NAME"
  exit 2
end
token = .TlsNative~random(16)~c2x~lower
say "for the rules file:"
say "user" name .TlsNative~sha256(name || ":" || token)
say "for the browser (user, then token):"
say name token
::requires "TlsOpen.cls"
