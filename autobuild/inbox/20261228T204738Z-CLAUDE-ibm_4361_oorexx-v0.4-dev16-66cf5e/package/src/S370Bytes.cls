/* S370Bytes.cls - bytes and strings of digits as real whole numbers.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. */
::options digits 20
::class S370Bytes public
::constant module_version "0.4-dev16"
::constant module_lastChanged "2026-12-27"
::method activate class; expose all; all=xrange()
::method whole class                                       /* a string of digits, from x2d, c2d or a file, as a real whole number. Adding nothing to it does not do that: the result is a string again */
  use strict arg x
  m=x~left(1)=="-"; if m then x=x~substr(2); if x=="" | x~verify("0123456789")>0 then raise syntax 40.900 array("not a whole number:" arg(1))
  x=x~strip("L","0"); if x~length>18 then do; if m then return "-"||x; return x; end                   /* longer ones stay strings: the interpreter has no whole numbers of that size */
  n=0; do i=1 to x~length; n=n*10+"0123456789"~pos(x~subchar(i))-1; end; if m then return -n; return n
::method place class; expose all; use arg b; return all~pos(b)-1                                                 /* a whole number, which c2d does not give */
