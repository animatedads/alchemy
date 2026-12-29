/* Language flavour tests. No external compiler. */
nl="0a"x
do pair over .array~of(.array~of("c95",199409),.array~of("c99",199901),.array~of("c11",201112),.array~of("c17",201710),.array~of("c23",202311))
 f=.CDialect~new(pair[1])
 call run f,'int main(){return __STDC_VERSION__== '||pair[2]||'L && __STDC__==1;}',1,"standard macro "||pair[1]
end
f=.CDialect~new("c90")
call run f,'#ifdef __STDC_VERSION__'||nl||'int main(){return 0;}'||nl||'#else'||nl||'int main(){return __STDC__;}'||nl||'#endif',1,"C90 omits version macro"
call reject f,'int main(){ // comment'||nl||'return 0;}',"DIALECT","C90 line comment refusal"
call reject f,'int main(){long long x=1; return x;}',"DIALECT","C90 long long refusal"
call reject f,'int main(){return 1LL;}',"DIALECT","C90 long long suffix refusal"
call reject f,'int main(){_Bool x=1;return x;}',"DIALECT","C90 Boolean refusal"
call reject f,'#include <stdint.h>'||nl||'int main(){return 1;}',"DIALECT","C90 later header refusal"
call reject f,'int main(){int i=0; i++; int j=2; return j;}',"DIALECT","C90 mixed declaration refusal"
call reject f,'int main(){for(int i=0;i<2;i++){} return 0;}',"DIALECT","C90 for declaration refusal"
call run f,'int main(){int i=1; int j=2; return i+j;}',3,"C90 ordinary C"
f=.CDialect~new("c99")
call run f,'#include <stdbool.h>'||nl||'int main(){int i=0; i++; bool b=1; for(int j=0;j<2;j++) i++; return b+i;}',4,"C99 newer constructs"
call reject f,'int main(){return 0b101;}',"DIALECT","C99 rejects binary literal"
f=.CDialect~new("c23")
call run f,'int main(){bool b=true;return b && !false && sizeof(true)==1 && 0b101U==5;}',1,"C23 selected language features"
call run f,'#include <stdbool.h>'||nl||'int main(){return sizeof(true)==1 && sizeof(bool)==1;}',1,"C23 stdbool preserves keyword type"
call run f,'#if true && 0b11 == 3'||nl||'int main(){return 7;}'||nl||'#endif',7,"C23 preprocessor binary and true"
f=.CDialect~new("c17")
call run f,'#if defined (__STDC_VERSION__) && __STDC_VERSION__ >= 201710L && !defined(NOPE)'||nl||'int main(){return 17;}'||nl||'#else'||nl||'int main(){return 0;}'||nl||'#endif',17,"compound defined and version check"
call run f,'#if 0'||nl||'int main(){return 0;}'||nl||'#elif __STDC_VERSION__ >= 201710L'||nl||'int main(){return 17;}'||nl||'#elif 1/0'||nl||'int main(){return 3;}'||nl||'#else'||nl||'int main(){return 9;}'||nl||'#endif',17,"elif first matching branch"
call run f,'#if UNDEFINED || (0 && 1/0)'||nl||'int main(){return 0;}'||nl||'#elif 1 || (1/0)'||nl||'int main(){return 1;}'||nl||'#endif',1,"preprocessor short-circuit and undefined identifier"
call run f,'#define N 3'||nl||'#if (N<<2)==12 && (N&1)'||nl||'int main(){return 1;}'||nl||'#endif',1,"preprocessor bit and macro arithmetic"
call run f,'#if (1 ? -1 : 1U) > 0 && 0xffffffff < -1LL == 0'||nl||'int main(){return 1;}'||nl||'#endif',1,"conditional common type in preprocessor"
call reject f,'#undef __STDC_VERSION__'||nl||'int main(){return 0;}',"PP","predefined macro undef refused"
ile=.CDialectIle~new
call run ile,'#if defined(__ILEC400__) && __IBMC__ == 750 && __OS400_TGTVRM__ == 750 && __EXTENDED__ && __CHAR_UNSIGNED__ && __IFS64_IO__ && !defined(__STDC__) && !defined(__cplusplus)'||nl||'int main(){return 1;}'||nl||'#else'||nl||'int main(){return 0;}'||nl||'#endif',1,"ILE extended macro profile"
o=.directory~new; o["LANGLVL"]="*ANSI"; o["DFTCHAR"]="*SIGNED"; o["TGTVRM"]="540"; o["SYSIFCOPT"]="*NOIFSIO"
ansi=.CDialectIle~new(o)
call run ansi,'#if __ANSI__ && __STDC_VERSION__ == 199409L && __ILEC400_TGTVRM__ == 540 && __CHAR_SIGNED__ && !defined(__EXTENDED__) && !defined(__IFS_IO__)'||nl||'int main(){return 1;}'||nl||'#else'||nl||'int main(){return 0;}'||nl||'#endif',1,"ILE ANSI option-specific macros"
call reject ansi,'int main(){//comment'||nl||'return 0;}',"DIALECT","ILE ANSI grammar refusal"
call run .CDialect~new,'#ifdef __ILEC400__'||nl||'int main(){return 0;}'||nl||'#else'||nl||'int main(){return 1;}'||nl||'#endif',1,"default ISO isolated from ILE macros"
r=.CWorkerRecipe~create('int main(){return __IBMC__;}',ile)
c=.CWorkerRecipe~run(r,ile)
call ck c["status"]=="RETURN" & c["result"]=750 & c["recipe"]["dialect"]=="ile" & c["recipe"]["abi"]=="linux-lp64","ILE trusted module replay recipe"
frozen=.CRecordingEnvelope~freeze(c)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(frozen)["recipe"],.CDialectIle~new))==frozen,"ILE frozen replay byte identical"
call ck fails(r),"ILE recipe without trusted module refused"
call ck fails(r,ansi),"mismatched dialect refused"
r["abi"]="ibmi-p128"; call ck fails(r,ile),"unimplemented IBM ABI refused"
r=.CWorkerRecipe~create('int main(){return __STDC_VERSION__;}',.CDialect~new("c99"))
s=.CWorkerRecipe~run(r)
call ck s["result"]=199901 & s["recipe"]["standard"]=="c99","ISO worker selects recorded standard"
say "DIALECT_FINGERPRINT" right(strip(frozen),64)
exit 0
::routine run
 use strict arg f,source,expected,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg f,source,reason,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="REFUSE" | pos(reason||":",c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason||":",c["result"])>0,msg
::routine fails
 use strict arg r,f=.nil
 signal on syntax name refused
 c=.CWorkerRecipe~run(r,f)
 return 0
 refused: return 1
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectIle.cls"
