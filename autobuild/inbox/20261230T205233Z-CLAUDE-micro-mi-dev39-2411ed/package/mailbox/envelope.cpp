#include "envelope.hpp"
namespace umi_mail {
static bool eq(Text a,const char* b){uint32_t i=0;while(i<a.n&&b[i]&&a.p[i]==b[i])++i;return i==a.n&&b[i]==0;}
static bool num(Text s,uint64_t& v){if(!s.n||(s.n>1&&s.p[0]=='0'))return false;v=0;for(uint32_t i=0;i<s.n;i++){unsigned d=unsigned(s.p[i]-'0');if(d>9||v>(UINT64_MAX-d)/10)return false;v=v*10+d;}return true;}
static bool sha(Text s){if(s.n!=64)return false;for(uint32_t i=0;i<s.n;i++){char c=s.p[i];if(!((c>='0'&&c<='9')||(c>='a'&&c<='f')))return false;}return true;}
static bool token(Text s,uint32_t max){if(!s.n||s.n>max)return false;for(uint32_t i=0;i<s.n;i++){char c=s.p[i];if(c<33||c>126||c=='='||c==',')return false;}return true;}
static bool handles(Text s){if(s.n>1024)return false;if(!s.n)return true;uint32_t start=0;for(uint32_t i=0;i<=s.n;i++)if(i==s.n||s.p[i]==','){if(!token({s.p+start,i-start},128))return false;start=i+1;}return true;}
bool parse(const char* p,uint32_t n,uint64_t gen,uint64_t inv,uint64_t cap,Invocation& out){
 if(!p||!n||n>4096||p[n-1]!='\n'||!gen||!inv)return false;
 static const char* const names[]={"v","gen","inv","op","pkg_sha256","pkg_off","pkg_len","entry","job","step","attempt","args_off","args_len","args_sha256","deadline_ms","keys"};
 Text fields[16]{};uint32_t mask=0,start=0;
 while(start<n){uint32_t end=start,sep=n;while(end<n&&p[end]!='\n'){unsigned c=(unsigned char)p[end];if(c<32||c>126)return false;if(c=='='&&sep==n)sep=end;++end;}if(end==n||sep==n||sep==start)return false;Text key{p+start,sep-start};unsigned k=0;while(k<16&&!eq(key,names[k]))++k;if(k==16||(mask&(1u<<k)))return false;mask|=1u<<k;fields[k]={p+sep+1,end-sep-1};start=end+1;}
 Invocation x{};uint64_t version=0;
 if(!num(fields[0],version)||version!=1||!num(fields[1],x.gen)||x.gen!=gen||!num(fields[2],x.inv)||x.inv!=inv||!sha(fields[4]))return false;
 x.package_sha=fields[4];
 if(eq(fields[3],"LOAD")){if(mask!=0x7fu)return false;x.op=Op::Load;if(!num(fields[5],x.bulk.off)||!num(fields[6],x.bulk.len)||!x.bulk.len)return false;x.bulk.sha=x.package_sha;}
 else if(eq(fields[3],"RUN")){if(mask!=(0xffffu&~((1u<<5)|(1u<<6))))return false;x.op=Op::Run;x.entry=fields[7];x.job=fields[8];x.keys=fields[15];if(!token(x.entry,256)||!token(x.job,256)||!handles(x.keys)||!num(fields[9],x.step)||!num(fields[10],x.attempt)||!x.attempt||!num(fields[11],x.bulk.off)||!num(fields[12],x.bulk.len)||!sha(fields[13])||!num(fields[14],x.deadline_ms)||!x.deadline_ms)return false;x.bulk.sha=fields[13];}
 else return false;
 if(x.bulk.off>cap||x.bulk.len>cap-x.bulk.off)return false;
 out=x;return true;
}
}
