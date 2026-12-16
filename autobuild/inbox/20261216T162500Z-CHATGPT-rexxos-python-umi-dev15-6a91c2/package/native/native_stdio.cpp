/* Architecture Tom Dyer. Extend, do not alter the pinned estate formatter.
 * Standard FILE objects are guest tokens; no glibc FILE internals used
 * except zeroed layout to permit CPython's compiled getc slow path. */
#include "../estate/dev37/NativeStdio.cpp"
#include <errno.h>
#include <unistd.h>
#include <string.h>
#include <stdlib.h>
namespace {
alignas(FILE) unsigned char in_token[sizeof(FILE)];
bool eof_flag[3],error_flag[3];unsigned locks[3];int pushed=-1;
int index(FILE*f){if(f==reinterpret_cast<FILE*>(in_token))return 0;int fd=fd_for(f);return fd?fd:-1;}
bool log_sink(void*,int fd,const char*p,size_t n){return write(fd,p,n)==(ssize_t)n;}
}
extern "C" {
FILE *stdin=reinterpret_cast<FILE*>(in_token);
int pyumi_stdio_init(void){return umi::bind_native_stdio(log_sink,nullptr)?1:0;}
int vsnprintf(char*p,size_t n,const char*fmt,va_list ap) noexcept{return format(p,n,fmt,ap);}
int sprintf(char*p,const char*fmt,...) noexcept{va_list ap;va_start(ap,fmt);int r=format(p,SIZE_MAX,fmt,ap);va_end(ap);return r;}
int fileno(FILE*f) noexcept{int i=index(f);if(i<0){errno=EBADF;return -1;}return i;}
FILE *fopen64(const char*p,const char*m){(void)p;(void)m;errno=ENOENT;return nullptr;}
FILE *fdopen(int fd,const char*m) noexcept{(void)fd;(void)m;errno=ENOTSUP;return nullptr;}
int fclose(FILE*f){int i=index(f);if(i<0){errno=EBADF;return EOF;}return close(i)?EOF:0;}
void clearerr(FILE*f) noexcept{int i=index(f);if(i>=0)eof_flag[i]=error_flag[i]=false;}
int ferror(FILE*f) noexcept{int i=index(f);return i<0||error_flag[i];}
int feof(FILE*f) noexcept{int i=index(f);return i>=0&&eof_flag[i];}
void flockfile(FILE*f) noexcept{int i=index(f);if(i>=0&&locks[i]!=UINT_MAX)locks[i]++;}
void funlockfile(FILE*f) noexcept{int i=index(f);if(i>=0&&locks[i])locks[i]--;}
int getc(FILE*f){int i=index(f);if(i!=0){errno=EBADF;if(i>=0)error_flag[i]=true;return EOF;}if(pushed>=0){int c=pushed;pushed=-1;return c;}unsigned char c;ssize_t r=read(i,&c,1);if(r==1)return c;if(!r)eof_flag[i]=true;else error_flag[i]=true;return EOF;}
int __uflow(FILE*f){return getc(f);}
int ungetc(int c,FILE*f){if(index(f)!=0||c==EOF||pushed>=0)return EOF;pushed=(unsigned char)c;eof_flag[0]=false;return pushed;}
char *fgets(char*p,int n,FILE*f){if(n<1){errno=EINVAL;return nullptr;}int i=0;while(i<n-1){int c=getc(f);if(c==EOF)break;p[i++]=(char)c;if(c=='\n')break;}p[i]=0;return i||n==1?p:nullptr;}
size_t fread(void*p,size_t z,size_t n,FILE*f){if(!z||!n)return 0;if(n>SIZE_MAX/z){errno=EOVERFLOW;return 0;}size_t done=0;auto*b=(unsigned char*)p;for(;done<z*n;done++){int c=getc(f);if(c==EOF)break;b[done]=(unsigned char)c;}return done/z;}
int fputc(int c,FILE*f){int i=index(f);if(i<=0){errno=EBADF;if(i==0)error_flag[i]=true;return EOF;}unsigned char x=(unsigned char)c;if(write(i,&x,1)==1)return x;error_flag[i]=true;return EOF;}
int putc(int c,FILE*f){return fputc(c,f);}
int fputs(const char*s,FILE*f){int i=index(f);if(i<=0){errno=EBADF;if(i==0)error_flag[i]=true;return EOF;}size_t n=strlen(s);if(write(i,s,n)==(ssize_t)n)return 0;error_flag[i]=true;return EOF;}
int puts(const char*s){if(fputs(s,stdout)==EOF||fputc('\n',stdout)==EOF)return EOF;return 0;}
long ftell(FILE*f){errno=index(f)<0?EBADF:ESPIPE;return -1;}
void rewind(FILE*f){(void)ftell(f);clearerr(f);}
int setvbuf(FILE*f,char*p,int mode,size_t n) noexcept{(void)p;(void)n;if(index(f)<0){errno=EBADF;return -1;}if(mode!=_IONBF){errno=ENOTSUP;return -1;}return 0;}
void perror(const char*s){int e=errno;if(s&&*s){fputs(s,stderr);fputs(": ",stderr);}fputs(strerror(e),stderr);fputc('\n',stderr);}
}
