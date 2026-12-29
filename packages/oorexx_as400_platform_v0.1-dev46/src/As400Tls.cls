/* As400Tls.cls - a certificate of our own for a server of the host.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
/* folder/cert.pem and folder/key.pem, made by openssl when they are not there or end within a day.  -> .Array(certificate, key).  Nobody
   outside vouches for it: a client is given cert.pem as its CA */
::routine as400Certificate public
  use strict arg folder
  if folder~verify(" '""$`\&;|<>()", "M") > 0 then call as400Escape "ALC0092", "A certificate needs a folder without blanks and signs in its name."
  c = folder"/cert.pem"; k = folder"/key.pem"
  address system "mkdir -p -m 700 '"folder"'; umask 077; openssl x509 -checkend 86400 -noout -in '"c"' >/dev/null 2>&1 || openssl req -x509 -newkey rsa:2048 -sha256 -days 365 -nodes -subj /CN=localhost -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' -keyout '"k"' -out '"c"' 2>/dev/null"
  if \SysIsFile(c) then call as400Escape "ALC0092", "No certificate: openssl is not here."; return .array~of(c, k)
