#include "NativeCText.hpp"
#include <locale.h>
#include <limits.h>
#include <errno.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

namespace {
char decimal[]=".";
char empty[]="";
lconv fixed_locale={decimal,empty,empty,empty,empty,empty,empty,empty,empty,empty,
    CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,
    CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX,CHAR_MAX};
// Standard strtok is not reentrant; core callers use consecutive calls without
// activity yields. Do not retain this cursor across a job boundary.
char *cursor=nullptr;
bool delimiter(char c,const char *set) { for(;*set;++set)if(c==*set)return true;return false; }
}
void umi_reset_ctext() noexcept {cursor=nullptr;}
extern "C" lconv *localeconv() noexcept {return &fixed_locale;}
extern "C" int abs(int value) noexcept {
    // INT_MIN has no representable positive result (undefined in ISO C).
    // Native policy: retain the unrepresentable input rather than overflow.
    return value==INT_MIN?INT_MIN:value<0?-value:value;
}
extern "C" char *strtok(char *str,const char *delim) noexcept {
    if(str)cursor=str;
    if(!cursor)return nullptr;
    while(*cursor&&delimiter(*cursor,delim))++cursor;
    if(!*cursor){cursor=nullptr;return nullptr;}
    char *start=cursor;
    while(*cursor&&!delimiter(*cursor,delim))++cursor;
    if(*cursor)*cursor++=0;else cursor=nullptr;
    return start;
}
// IEEE-754 binary64. No conversion to integer, so large values, signed zero,
// infinities and NaNs are preserved without integer overflow.
extern "C" double floor(double value) noexcept {
    static_assert(sizeof(double)==sizeof(uint64_t),"binary64 required");
    uint64_t bits; __builtin_memcpy(&bits,&value,sizeof bits);
    unsigned exponent=unsigned((bits>>52)&2047);
    if(exponent>=1023+52 || (bits<<1)==0)return value;
    if(exponent<1023)return bits>>63?-1.0:0.0;
    unsigned fractional=52-(exponent-1023);
    uint64_t mask=(uint64_t(1)<<fractional)-1;
    if(!(bits&mask))return value;
    bits &= ~mask;
    if(bits>>63)bits+=uint64_t(1)<<fractional;
    double result;__builtin_memcpy(&result,&bits,sizeof result);return result;
}
const char *umi_error_text(int e) noexcept {
    switch(e){
#define E(code,msg) case code:return msg
    E(0,"Success"); E(EPERM,"Operation not permitted"); E(ENOENT,"No such file or directory");
    E(EIO,"Input/output error"); E(ENXIO,"No such device or address"); E(EBADF,"Bad file descriptor");
    E(EAGAIN,"Resource temporarily unavailable"); E(ENOMEM,"Cannot allocate memory"); E(EACCES,"Permission denied");
    E(EFAULT,"Bad address"); E(EBUSY,"Device or resource busy"); E(EEXIST,"File exists");
    E(ENODEV,"No such device"); E(ENOTDIR,"Not a directory"); E(EISDIR,"Is a directory");
    E(EINVAL,"Invalid argument"); E(EMFILE,"Too many open files"); E(EFBIG,"File too large");
    E(ENOSPC,"No space left on device"); E(ESPIPE,"Illegal seek"); E(EROFS,"Read-only file system");
    E(EPIPE,"Broken pipe"); E(EDOM,"Numerical argument out of domain"); E(ERANGE,"Numerical result out of range");
    E(EDEADLK,"Resource deadlock avoided"); E(ENAMETOOLONG,"File name too long"); E(ENOSYS,"Function not implemented");
    E(ENOTEMPTY,"Directory not empty"); E(ELOOP,"Too many levels of symbolic links"); E(EOVERFLOW,"Value too large for defined data type");
    E(ENOTSUP,"Operation not supported"); E(ETIMEDOUT,"Connection timed out"); E(ECANCELED,"Operation canceled");
#undef E
    default:return nullptr;
    }
}
extern "C" char *strerror(int e) noexcept {const char *s=umi_error_text(e);return const_cast<char*>(s?s:"Unknown error");}
