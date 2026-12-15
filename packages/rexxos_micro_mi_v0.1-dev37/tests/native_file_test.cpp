#include "SysFile.hpp"
#include "ResourceFiles.hpp"
#include <stdio.h>
#include <stdint.h>
#include <errno.h>
extern "C" const unsigned char native_image_begin[],native_image_end[];
namespace {
const unsigned char a[]={ 'a','b','\r','\n','c','\r','d','\n',0xff,0,'z'};
const unsigned char b[]={42,0,17};

struct Output {int channel=0;size_t length=0;char bytes[64]{};bool fail=false;};
bool output(void *p,int channel,const char *d,size_t n){auto &o=*static_cast<Output*>(p);if(o.fail||n>sizeof(o.bytes)-o.length)return false;o.channel=channel;for(size_t i=0;i<n;++i)o.bytes[o.length++]=d[i];return true;}
int check(){Output o;
 const size_t imageSize=reinterpret_cast<uintptr_t>(native_image_end)-reinterpret_cast<uintptr_t>(native_image_begin);
 const umi::ResourceFile files[]={{"package.rex",a,sizeof(a)},{"data",b,sizeof(b)},{"empty",nullptr,0},{"rexx.img",native_image_begin,imageSize}};
 umi::ResourceFile dup[]={files[0],files[0]};if(umi::bind_resources(dup,2)||!umi::bind_resources(files,4,output,&o)||umi::bind_resources(files,4))return 1;
 for(unsigned i=0;i<10000;++i){SysFile x,y,z;size_t n=999;int64_t pos=-1,count=-1,last=-1;char buf[32];
  if(!x.open("package.rex",RX_O_RDONLY,0,0)||!y.open("package.rex",RX_O_RDONLY,0,0)||!z.open("empty",RX_O_RDONLY,0,0))return 2;
  if(!x.isReadable()||x.isWriteable()||x.isTransient()||!x.getSize(pos)||pos!=int64_t(sizeof(a)))return 3;
  if(!x.read(buf,3,n)||n!=3||buf[2]!='\r'||!x.getPosition(pos)||pos!=3||!y.getPosition(pos)||pos!=0)return 4;
  if(!x.seek(0,SEEK_SET,pos)||!x.gets(buf,sizeof buf,n)||n!=3||buf[0]!='a'||buf[1]!='b'||buf[2]!='\n')return 5;
  if(!x.gets(buf,sizeof buf,n)||n!=4||buf[0]!='c'||buf[1]!='\r'||buf[2]!='d'||buf[3]!='\n')return 6;
  if(!x.read(buf,sizeof buf,n)||n!=3||(unsigned char)buf[0]!=255||buf[1]!=0||buf[2]!='z'||x.hasData())return 7;
  if(x.read(buf,1,n)||n||x.error()||!x.ungetc('Q')||!x.read(buf,1,n)||buf[0]!='Q'||x.hasData())return 8;
  if(!x.seek(0,SEEK_SET,pos)||!x.countLines(count)||count!=3||!x.countLines(0,4,last,count)||count!=2||last!=4)return 9;
  count=2;if(!x.seekForwardLines(0,count,pos)||count||pos!=8)return 10;
  if(!x.seek(1,SEEK_END,pos)||pos!=10||!x.read(buf,1,n)||buf[0]!='z')return 11;
  x.setBuffering(false,0);if(!x.seek(-1,SEEK_END,pos)||pos!=10)return 21;
  if(!x.seek(INT64_MAX,SEEK_SET,pos)||x.seek(1,SEEK_CUR,pos)||x.errorInfo()!=EOVERFLOW)return 12;
  x.clearErrors();if(x.seek(-1,SEEK_SET,pos)||x.errorInfo()!=EINVAL)return 13;
  if(z.read(buf,1,n)||z.hasData()||z.error()||!z.read(buf,0,n))return 14;
  if(x.write("x",1,n)||n||x.errorInfo()!=EROFS||x.open("package.rex",RX_O_RDWR,0,0)||x.errorInfo()!=EROFS)return 15;
  if(x.open("missing",RX_O_RDONLY,0,0)||x.errorInfo()!=ENOENT||x.open(3))return 16;
  if(!y.close()||y.isOpen()||y.read(buf,1,n))return 17;
  x.setStdOut();o.length=0;o.fail=false;if(!x.putLine("hi",2,n)||n!=3||o.channel!=1||o.length!=3||o.bytes[2]!='\n')return 18;
  x.setStdErr();o.fail=true;if(x.write("no",2,n)||n||x.errorInfo()!=EIO)return 19;
  x.setStdIn();if(x.read(buf,1,n)||n||x.error()||x.hasData())return 20;
 }
 SysFile image;size_t got=0;int64_t pos=0;char block[4096];
 if(imageSize!=2370312||!image.open("rexx.img",RX_O_RDONLY,0,0)||!image.getSize(pos)||size_t(pos)!=imageSize)return 22;
 for(size_t offset=0;offset<imageSize;offset+=got){
    if(!image.read(block,sizeof block,got)||!got)return 23;
    for(size_t i=0;i<got;++i)if(static_cast<unsigned char>(block[i])!=native_image_begin[offset+i])return 24;
 }
 if(image.read(block,1,got)||got||image.hasData())return 25;
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return check();}
#else
int main(){int rc=check();if(rc)printf("FAIL %d\n",rc);else puts("PASS 10000 native SysFile resource suites and exact 2370312-byte upstream image read");return rc;}
#endif
