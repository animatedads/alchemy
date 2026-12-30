// Native single-vCPU runtime: conservative atomic path for GCC's library.
// No process locale or message catalogue; C locale messages are unchanged.
extern "C" { char __libc_single_threaded = 0; }
extern "C" char *gettext(const char *s) noexcept { return const_cast<char*>(s); }
// GNU strerror_r ABI used by this GCC archive. Native errors are a subset
// of the Linux errno numbering; unknown errors are rendered numerically.
#include <stddef.h>
#include <errno.h>
extern "C" char *strerror_r(int e,char *buf,size_t n) noexcept {
    const char *s=nullptr;
    switch(e) {
      case 0:s="Success";break;
      case EPERM:s="Operation not permitted";break;
      case ENOENT:s="No such file or directory";break;
      case EIO:s="Input/output error";break;
      case EAGAIN:s="Resource temporarily unavailable";break;
      case ENOMEM:s="Cannot allocate memory";break;
      case EACCES:s="Permission denied";break;
      case EINVAL:s="Invalid argument";break;
      case ERANGE:s="Numerical result out of range";break;
      case EDEADLK:s="Resource deadlock avoided";break;
      default:break;
    }
    if(s) return const_cast<char*>(s);
    if(!buf||!n) return const_cast<char*>("Unknown error");
    const char prefix[]="Unknown error "; size_t i=0;
    for(size_t j=0;prefix[j] && i<n-1;++j) buf[i++]=prefix[j];
    unsigned v=static_cast<unsigned>(e); if(e<0) { if(i<n-1) buf[i++]='-'; v=0u-v; }
    char digits[16]; size_t d=0; do { digits[d++]=char('0'+v%10); v/=10; } while(v);
    while(d && i<n-1) { buf[i++]=digits[--d]; } buf[i]=0; return buf;
}
