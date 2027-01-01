#include <stdio.h>
#include <string.h>
#include <stdint.h>
int cw_sha256(const void*,uint32_t,unsigned char*); int cw_sha512(const void*,uint32_t,unsigned char*); int cw_chacha20(const void*,const void*,const void*,uint32_t,unsigned char*);
int cw_ed25519_keypair(const void*,unsigned char*); int cw_ed25519_sign(const void*,const void*,uint32_t,unsigned char*); int cw_ed25519_verify(const void*,const void*,const void*,uint32_t); const char*cw_version(void);
int cw_rsa_generate(const char*,char*); int cw_siphash128(const void*,const void*,uint32_t,unsigned char*); int32_t compat_x25519_public(const void*,uint32_t,void*);
static void hex(const char*n,unsigned char*b,int l){printf("%s ",n);for(int i=0;i<l;i++)printf("%02x",b[i]);puts("");}
int main(){unsigned char r[256],d[1000],o[1000];char t[9000];for(int i=0;i<1000;i++)d[i]=i*7;puts(cw_version());cw_sha256(d,1000,r);hex("sha256",r,32);cw_sha512(d,1000,r);hex("sha512",r,64);
cw_chacha20(d,d+32,d,1000,o);cw_sha256(o,1000,r);hex("chacha20>sha256",r,32);cw_siphash128(d,d,999,r);hex("siphash",r,16);cw_ed25519_keypair(d,r);hex("ed25519",r,96);unsigned char s[64];cw_ed25519_sign(d,d,500,s);hex("sign",s,64);
printf("verify %d %d\n",cw_ed25519_verify(r,s,d,500),cw_ed25519_verify(r,s,d,499));compat_x25519_public("123456789012345678901234567890",30,t);printf("x25519 %s\n",t);printf("rsa %d %zu\n",cw_rsa_generate("65537",t),strlen(t)>2000?(size_t)1:(size_t)0);}
