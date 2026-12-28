numeric digits 40
checks=0
e=.CEngine~new
do t over .array~of("+","-","*","&","!","~","(",")","{","}","[","]",";","=",",","++","--","sizeof","int","return","void","?","<eof>","")
  call result 'int main(){printf("%s",1?"'||t||'":"other");return 0;}',0,t,"literal grammar " t
end
call result 'int main(){printf("-");printf(")");return strcmp("a","+")>0?0:1;}',0,"-)","reported parser failures"
call result 'extern int printf(const char *, ...); int main(){printf("%d",42);return 0;}',0,"42","explicit printf prototype"
call result '#include <stdio.h>'||"0a"x||'int sprintf(char *,const char *,...);int main(){char s[8];sprintf(s,"%d",42);return strcmp(s,"42");}',0,"","explicit sprintf prototype"
call bad '"int" main(){return 0;}',"expected type"
call bad 'int printf(char *,...);int main(){return printf("a");}',"TYPE: incompatible variadic parameter qualifier"
call bad 'int printf(int,...);int main(){return printf(2);}',"TYPE: incompatible variadic"
call result 'int x(int a,...){return a;}int main(){return x(1,2);}',1,"","unused variadic arguments"
call result '#include <ctype.h>'||"0a"x||'int main(){return !(isalnum(65)&&isalpha(90)&&isblank(9)&&iscntrl(127)&&isdigit(48)&&isgraph(33)&&islower(122)&&isprint(32)&&ispunct(33)&&isspace(13)&&isupper(90)&&isxdigit(102)&&tolower(65)==97&&toupper(122)==90&&!isalpha(-1)&&!isalpha(255)&&tolower(-1)==-1);}',0,"","C locale ctype functions"
call bad 'int main(){return isalpha(-2);}',"UB_CTYPE"
call bad 'int main(){return toupper(256);}',"UB_CTYPE"
call result '#include <string.h>'||"0a"x||'int main(){char s[]="abca";size_t n=strlen(s);return !(n==4&&strchr(s,97)==s&&strrchr(s,97)==s+3&&strchr(s,0)==s+4&&strrchr(s,120)==0&&strstr(s,"bc")==s+1&&strstr(s,"")==s&&strstr(s,"xx")==0);}',0,"","string search and header size_t"
call bad 'int main(){char s[1]={97};return strchr(s,97)!=s;}',"UB_BOUNDS"
call result 'int main(){char s[2]={97,98};char d[3]={0,0,42};strncpy(d,s,2);return !(d[0]==97&&d[1]==98&&d[2]==42);}',0,"","strncpy no terminator within count"
call result 'int main(){char d[4]={1,1,1,1};strncpy(d,"a",3);return !(d[0]==97&&d[1]==0&&d[2]==0&&d[3]==1);}',0,"","strncpy zero padding"
call bad 'int main(){char d[4]="abc";strncpy(d+1,d,2);return 0;}',"UB_OVERLAP"
call bad 'int main(){char d[1];strncpy(d,"ab",2);return 0;}',"UB_BOUNDS"
call bad 'int main(){strncpy("abc","x",2);return 0;}',"UB_READONLY"
call result 'int main(){char *s=strdup("abc");int ok=strcmp(s,"abc")==0;s[0]=120;ok=ok&&strcmp(s,"xbc")==0;free(s);return !ok;}',0,"","strdup independent heap storage"
call bad 'int main(){char *p=strdup("abc");free(p);return p[0];}',"UB_DANGLING"
call result 'int main(){void *f=fopen("x","w");fwrite("a\nb",1,3,f);fclose(f);f=fopen("x","r");char b[4];int ok=fgetc(f)==97&&getc(f)==10&&fgets(b,4,f)==b&&strcmp(b,"b")==0&&feof(f)&&fgets(b,4,f)==0&&fclose(f)==0;return !ok;}',0,"","virtual file character and line I/O"
call bad 'int main(){void *f=fopen("x","w+");fwrite("abc",1,3,f);rewind(f);char b[1];fgets(b,4,f);return 0;}',"UB_BOUNDS"
call bad 'int main(){void *f=fopen("x","w+");fclose(f);return fgetc(f);}',"UB_STREAM_CLOSED"
call result 'int main(){void *f=fopen("x","w");return !(fgetc(f)==-1&&ferror(f));}',0,"","write-only stream rejects read"
r=.CWorkerRecipe~create('int main(){void *f=fopen("x","r");char s[4];return fgets(s,4,f)==0 && ferror(f);}')
r["files"]=.array~of(.array~of("x","abc"))
base=.CWorkerRecipe~run(r); a=base["faultCoordinates"][2]
if base["result"]\=0 | a[2]\=="fgets" then do; say "FAIL baseline fgets coordinate"; exit 1; end
r["faultPlan"]=.array~of(.array~of(a[1],a[2],a[3],a[5],a[6],"error",0,.array~new,a[7]))
c=.CWorkerRecipe~run(r)
if c["result"]\=1 | c["pendingFaults"]\=0 | c["files"]["handles"][1][4]\=0 then do; say "FAIL injected fgets error"; exit 1; end
checks+=1; say "PASS injected fgets error with unchanged file cursor"
say checks "library coverage assertions"
exit 0
result: procedure expose checks e
use arg source,want,out,label
got=e~run(source)
if got\=want | e~output\==out then do; say "FAIL" label got want e~output; exit 1; end
checks+=1; say "PASS" label
return
bad: procedure expose checks e
use arg source,want
signal on syntax name caught
v=e~run(source)
say "FAIL expected refusal" want; exit 1
caught:
if pos(want,condition("O")~message)=0 then do; say "FAIL wrong refusal" want condition("O")~message; exit 1; end
checks+=1; say "PASS refusal" want
return
::requires "src/CInterpreter.cls"
