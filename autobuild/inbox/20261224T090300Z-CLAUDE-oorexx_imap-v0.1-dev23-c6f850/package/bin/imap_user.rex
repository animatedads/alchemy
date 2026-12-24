/* rexx bin/imap_user.rex ADDRESS [ro] USERSFILE -- makes a password for one mailbox user, for a person to run.
 * Prints the password once, on the screen, and adds the user's line (address, access, salted hash) to USERSFILE.
 * The password is not kept anywhere; to change it, remove the user's line and run this again.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026. */
parse arg address a b .
access="rw"; file=a; if a=="ro" then do; access="ro"; file=b; end
address=.SmtpMailAddress~mailbox(address)
if address==.nil | file=="" then do; say "usage: rexx bin/imap_user.rex ADDRESS [ro] USERSFILE"; exit 64; end
address=address~lower
if stream(file,"c","query exists")\=="" then do line over .stream~new(file)~~open("read shared")~makeArray
  if line~word(1)~lower==address then do; say address "has a line in" file "already: remove it first"; exit 1; end
end
s=.stream~new("/dev/urandom"); s~open("read binary"); bytes=s~charIn(,25); s~close
if bytes~length<>25 then do; say "no random bytes"; exit 1; end
letters="abcdefghijkmnpqrstuvwxyz23456789"; password=""
do i=1 to 25
  if i>1 & i//5=1 then password||="-"
  password||=letters~substr(bytes~substr(i,1)~c2d//32+1,1)
end
hash=.ImapPasswordHash~new(.File~new(.context~package~name)~absoluteFile~parentFile~parentFile~absolutePath"/bridge/openssl_kdf.bridge.json")~make(password)
if lineout(file,address access hash)<>0 | lineout(file)<>0 then do; say "cannot write" file; exit 1; end
say "user    " address "("access")"
say "password" password
say "It is shown this once.  The line with its hash is in" file
exit 0
::requires "ImapMailService.cls"
