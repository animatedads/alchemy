#include "RomLibraries.hpp"
namespace {
constexpr size_t MaxLibraries=32, MaxSymbols=32, MaxFile=64*1024*1024, Page=4096;
struct View {
 const unsigned char *p; size_t n;
 bool range(uint64_t a,uint64_t b) const {return a<=n&&b<=n-a;}
 uint64_t get(size_t a,unsigned k) const {uint64_t r=0;for(unsigned i=0;i<k;++i)r|=uint64_t(p[a+i])<<(8*i);return r;}
};
struct Seg {uint64_t off=0,len=0;};
struct Section {uint64_t off=0,len=0,addr=0,ent=0;uint32_t type=0,link=0;};
bool contains(Seg s,uint64_t p,uint64_t n){return p>=s.off&&p-s.off<=s.len&&n<=s.len-(p-s.off);}
bool text(const char *s){if(!s)return false;for(size_t i=0;i<250;i++){char c=s[i];if(!c)return i!=0;if(!((c>='A'&&c<='Z')||(c>='a'&&c<='z')||(c>='0'&&c<='9')||c=='_'||c=='-'||c=='.'))return false;}return false;}
bool same(const char *a,const char *b){if(!a||!b)return false;while(*a&&*a==*b){++a;++b;}return *a==*b;}
bool match(View v,Section s,uint64_t o,const char *name){if(o>=s.len)return false;for(uint64_t i=o;i<s.len;i++){auto c=v.p[s.off+i];if(c!=static_cast<unsigned char>(*name))return false;if(!c)return true;++name;}return false;}
// Only a closed, non-relocatable subset; no ELF interpreter executes metadata.
bool inspect(const umi::RomLibrary &r,umi::RomLayout &out,umi::StaticSymbol *symbols){
 if(!text(r.name)||!r.base||r.bytes<64||r.bytes>MaxFile||!r.exports||!r.count||r.count>MaxSymbols)return false;
 if(reinterpret_cast<uintptr_t>(r.base)>UINTPTR_MAX-r.bytes)return false;
 for(size_t i=0;i<r.count;i++){if(!text(r.exports[i]))return false;for(size_t j=0;j<i;j++)if(same(r.exports[i],r.exports[j]))return false;}
 View v{r.base,r.bytes};
 if(v.get(0,4)!=0x464c457f||v.get(4,1)!=2||v.get(5,1)!=1||v.get(6,1)!=1||v.get(7,1)!=0||v.get(16,2)!=3||v.get(18,2)!=62||v.get(20,4)!=1||v.get(24,8)||v.get(48,4)||v.get(52,2)!=64||v.get(54,2)!=56||v.get(58,2)!=64)return false;
 auto ph=v.get(32,8),sh=v.get(40,8),pn=v.get(56,2),sn=v.get(60,2);
 if(pn!=3||!sn||sn>128||!v.range(ph,pn*56)||!v.range(sh,sn*64))return false;
 Seg ro{},rx{},dy{};
 for(size_t i=0;i<pn;i++){
  size_t p=ph+i*56;auto t=v.get(p,4),f=v.get(p+4,4),o=v.get(p+8,8),a=v.get(p+16,8),l=v.get(p+32,8),m=v.get(p+40,8),al=v.get(p+48,8);
  if(o!=a||!l||m!=l||!v.range(o,l))return false;
  if(t==1){if(al!=Page||o%Page)return false;if(f==4&&!ro.len)ro={o,l};else if(f==5&&!rx.len)rx={o,l};else return false;}
  else if(t==2&&f==4&&!dy.len&&l%16==0)dy={o,l};else return false;
 }
 if(!ro.len||!rx.len||!dy.len||ro.off||!contains(ro,0,64)||!contains(ro,ph,pn*56)||rx.off<(ro.len+Page-1)/Page*Page||!contains(ro,dy.off,dy.len))return false;
 Section sym{},str{},hash{},dyn{};size_t sym_i=0,str_i=0,hash_i=0,dyn_i=0;
 for(size_t i=0;i<sn;i++){
  size_t p=sh+i*64;uint32_t t=v.get(p+4,4);auto f=v.get(p+8,8),a=v.get(p+16,8),o=v.get(p+24,8),l=v.get(p+32,8),e=v.get(p+56,8);uint32_t link=v.get(p+40,4);
  if(i==0){if(t||f||a||o||l)return false;continue;}
  if(!v.range(o,l)||(f&0x401)||t==4||t==9||t==8||t==14||t==15||t==16||t==19)return false; // no writes, TLS, relocs or init arrays
  if((f&2)&&(a!=o||!(contains((f&4)?rx:ro,o,l))))return false;
  if((f&4)&&!(f&2))return false;
  Section s{o,l,a,e,t,link};
  if(t==11){if(sym_i||!(f&2)||e!=24||!l||l%24||l/24>4096)return false;sym=s;sym_i=i;str_i=link;}
  if(t==5){if(hash_i||!(f&2))return false;hash=s;hash_i=i;}
  if(t==6){if(dyn_i||!(f&2)||o!=dy.off||l!=dy.len||e!=16)return false;dyn=s;dyn_i=i;}
 }
 if(!sym_i||!hash_i||!dyn_i||!str_i||str_i>=sn||hash.link!=sym_i||dyn.link!=str_i)return false;
 {size_t p=sh+str_i*64;str={v.get(p+24,8),v.get(p+32,8),v.get(p+16,8),v.get(p+56,8),static_cast<uint32_t>(v.get(p+4,4)),0};if(str.type!=3||!str.len||!contains(ro,str.off,str.len)||str.addr!=str.off||!(v.get(p+8,8)&2)||v.p[str.off])return false;}
 // Accept only metadata tags, exactly once; forbid dependency, relocations,
 // init/fini, interpreter-specific flags and all other dynamic services.
 unsigned seen=0;bool ended=false;
 for(size_t p=dy.off;p<dy.off+dy.len;p+=16){auto t=v.get(p,8),val=v.get(p+8,8);if(!t){if(val)return false;ended=true;continue;}if(ended)return false;
  unsigned bit;uint64_t expected;
  switch(t){case 4:bit=1;expected=hash.addr;break;case 5:bit=2;expected=str.addr;break;case 6:bit=4;expected=sym.addr;break;case 10:bit=8;expected=str.len;break;case 11:bit=16;expected=24;break;default:return false;}
  if((seen&bit)||val!=expected)return false;
  seen|=bit;
 }
 if(!ended||seen!=31)return false;
 bool found[MaxSymbols]={};
 for(size_t i=0;i<sym.len/24;i++){
  size_t p=sym.off+i*24;auto no=v.get(p,4),info=v.get(p+4,1),other=v.get(p+5,1),idx=v.get(p+6,2),a=v.get(p+8,8),l=v.get(p+16,8);
  if(!i){if(no||info||other||idx||a||l)return false;continue;}
  // Only global, default-visible, defined function exports. No undefined
  // symbols (even weak), IFUNC, absolute addresses or object exports.
  if(info!=0x12||other||!idx||idx>=sn||!l||!contains(rx,a,l)||no>=str.len)return false;
  size_t sp=sh+idx*64;if(v.get(sp+4,4)!=1||(v.get(sp+8,8)&6)!=6||!contains({v.get(sp+16,8),v.get(sp+32,8)},a,l))return false;
  bool term=false;for(uint64_t n=no;n<str.len;n++)if(!v.p[str.off+n]){term=true;break;}if(!term)return false;
  for(size_t k=0;k<r.count;k++)if(match(v,str,no,r.exports[k])){if(found[k])return false;found[k]=true;if(symbols)symbols[k]={r.exports[k],const_cast<unsigned char*>(r.base+a)};}
 }
 for(size_t k=0;k<r.count;k++)if(!found[k])return false;
 out={static_cast<size_t>(rx.off),static_cast<size_t>(rx.len)};return true;
}
umi::StaticLibrary combined[128];umi::StaticSymbol exports[MaxLibraries][MaxSymbols];bool installed=false;
}
namespace umi {
bool inspect_rom(const RomLibrary &r,RomLayout &out){RomLayout temp{};if(!inspect(r,temp,nullptr))return false;out=temp;return true;}
bool bind_rom_libraries(const StaticLibrary *s,size_t n,const RomLibrary *r,size_t m){
 if(installed||n>128||m>MaxLibraries||m>128-n||(n&&!s)||(m&&!r))return false;
 for(size_t i=0;i<n;i++)combined[i]=s[i];
 for(size_t i=0;i<m;i++){
  RomLayout l{};if(reinterpret_cast<uintptr_t>(r[i].base)%Page||!inspect(r[i],l,exports[i]))return false;
  auto a=reinterpret_cast<uintptr_t>(r[i].base);for(size_t j=0;j<i;j++){auto b=reinterpret_cast<uintptr_t>(r[j].base);if(a<b+r[j].bytes&&b<a+r[i].bytes)return false;}
  combined[n+i]={r[i].name,exports[i],r[i].count};
 }
 if(!bind_libraries(combined,n+m))return false;
 installed=true;return true;
}
}
