/* Fails on unexpected integer result, byte output, or refusal reason. */
n=0
call check 'int main() { char s[]="abc"; s[0]=65; return s[0]+sizeof(s); }',"",69,"",""
call check '#include <stdio.h>'||"0a"x||'int main() { puts("Hello" " C"); printf("%d %u %ld %x %s %% %c", -3, 4294967295U, 2147483648L, 255U, "ok", 65); return 0; }',"",0,"Hello C"||"0a"x||"-3 4294967295 2147483648 ff ok % A",""
call check '#include <stdio.h>'||"0a"x||'int main() { int n=0; int c; while((c=getchar())!=-1) { putchar(c); n++; } return n; }',"abc",3,"abc",""
call check '#include <string.h>'||"0a"x||'int main() { char s[4]="abc"; return strlen(s)+strcmp(s,"abc"); }',"",3,"",""
call check 'int main() { char *p="ABC"; p[0]=97; return 0; }',"",0,"","UB_READONLY"
call check '#include <stdio.h>'||"0a"x||'int main() { printf("%ld", 1); return 0; }',"",0,"","UB_FORMAT"
call check '#include <stdio.h>'||"0a"x||'int main() { char a[2]="ab"; puts(a); return 0; }',"",0,"","UB_BOUNDS"
say "7 I/O witnesses, 0 failures"
exit 0
::routine check
  use strict arg src,input,expected,out,refusal
  e=.CEngine~new
  e~input=input
  signal on syntax name refused
  result=e~run(src)
  signal off syntax
  if refusal\="" | result\=expected | e~output\==out then do
    say "FAIL return" result "output" c2x(e~output) "expected" expected c2x(out)
    exit 1
  end
  say "PASS RETURN" result "output hex" c2x(e~output)
  return
  refused:
  msg=condition("O")~message
  if refusal="" | pos(refusal||":",msg)=0 then do
    say "FAIL" msg
    exit 1
  end
  say "PASS REFUSE" refusal "line" e~lastLine
  return
::requires "src/CInterpreter.cls"
