/* hello.rex: a first script to open in the ooRexx Android app */
say 'Hello from a script opened on' .rexxinfo~platform
say 'What is your name?'
parse pull name
say 'Hello,' name'. It is' time() 'on' date()'.'
address android 'toast Hello,' name
exit 0
