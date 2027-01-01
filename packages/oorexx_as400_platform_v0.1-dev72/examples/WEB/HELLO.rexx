/* HELLO - a page made by REXX: /rexx/HELLO.MBR?name=Ann */
say 'Content-Type: text/plain; charset=utf-8'
say ''
say 'Hello from REXX, method' getenv('REQUEST_METHOD')
say 'The query is' getenv('QUERY_STRING')
if getenv('CONTENT_LENGTH') \= '' then do
  parse linein line
  say 'The form is' line
end
ADDRESS '*COMMAND' 'RTVSYSVAL SYSVAL(QDATE) RTNVAR(&D)'
say 'QDATE has' length(d) 'digits'
