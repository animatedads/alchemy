/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
   Local static HTTP transport using upstream python.cls, no Python script.
   Run only from the performer directory; bind to loopback. */
port=value("PORT",,"ENVIRONMENT")
if port="" then port=8765
if \port~datatype("W") | port<1024 | port>65535 then raise syntax 88.900 array("Invalid localhost port")
http=.py~import("http.server")
server=http~ThreadingHTTPServer~new(.py~tuple(.array~of("127.0.0.1",port)),http~SimpleHTTPRequestHandler)
say "READY — http://127.0.0.1:"||port||"/"
server~serve_forever
::requires "python.cls"
