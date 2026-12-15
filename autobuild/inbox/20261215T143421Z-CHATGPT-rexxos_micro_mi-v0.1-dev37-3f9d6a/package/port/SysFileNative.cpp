// Native adapter for the exact r13938 common/platform/unix/SysFile.hpp API.
#include "SysFile.hpp"
#include "ResourceFiles.hpp"
#include <stdio.h>
#include <errno.h>
#include <stdint.h>
#include <limits.h>
namespace {
const umi::ResourceFile *catalog=nullptr;
size_t entries=0;
bool bound=false;
constexpr int firstSlot=259;
int slotBase=firstSlot;
constexpr size_t maxSlots=64;
umi::WorkSlot slots[maxSlots];
bool initialPresence[maxSlots];
size_t slotCount=0;
bool slotsBound=false;
umi::ConsoleSink sink=nullptr;
void *sinkContext=nullptr;
bool same(const char *a,const char *b) { if(!a||!b) return false; while(*a && *a==*b) {++a;++b;} return *a==*b; }
int lookup(const char *name) { for(size_t i=0;i<entries;++i) if(same(name,catalog[i].name)) return int(i)+3; return -1; }
const umi::ResourceFile *resource(int h) { return h>=3 && size_t(h-3)<entries ? catalog+(h-3):nullptr; }
int lookupSlot(const char *name){for(size_t i=0;i<slotCount;++i)if(same(name,slots[i].name))return slotBase+int(i);return -1;}
umi::WorkSlot *work(int h){return h>=slotBase && size_t(h-slotBase)<slotCount ? slots+(h-slotBase):nullptr;}
bool fileLength(int h,int64_t &n){if(auto r=resource(h)){n=int64_t(r->length);return true;}if(auto w=work(h);w&&w->present){n=int64_t(w->length);return true;}return false;}
bool add(int64_t a,int64_t b,int64_t &r) { if((b>0 && a>INT64_MAX-b)||(b<0 && a<INT64_MIN-b)) return false; r=a+b;return true; }
}
namespace umi {
unsigned resource_epoch(){return unsigned(slotBase);}
bool resource_at(size_t i,const char *&name,size_t &length,bool &writable){
    name=nullptr;length=0;writable=false;
    if(i<256){if(i>=entries)return false;name=catalog[i].name;length=catalog[i].length;return true;}
    i-=256;if(i>=slotCount||!slots[i].present)return false;
    name=slots[i].name;length=slots[i].length;writable=true;return true;
}
bool resource_length(const char *name,size_t &n){int64_t length;int h=lookup(name);if(h<0)h=lookupSlot(name);if(!fileLength(h,length))return false;n=size_t(length);return true;}
bool resource_writable(const char *name){auto w=work(lookupSlot(name));return w&&w->present;}
bool bind_work_slots(const WorkSlot *w,size_t n){
    if(slotsBound||n>maxSlots||(n&&!w))return false;
    for(size_t i=0;i<n;++i){
        if(!w[i].name||!*w[i].name||!w[i].bytes||!w[i].capacity||w[i].capacity>size_t(INT64_MAX)||w[i].length>w[i].capacity||(!w[i].present&&w[i].length)||lookup(w[i].name)>=0)return false;
        uintptr_t a=reinterpret_cast<uintptr_t>(w[i].bytes);if(w[i].capacity>UINTPTR_MAX-a)return false;
        for(size_t j=0;j<i;++j){uintptr_t b=reinterpret_cast<uintptr_t>(w[j].bytes);if(same(w[i].name,w[j].name)||(a<b+w[j].capacity&&b<a+w[i].capacity))return false;}
        for(size_t j=0;j<entries;++j){uintptr_t b=reinterpret_cast<uintptr_t>(catalog[j].bytes);if(catalog[j].length&&a<b+catalog[j].length&&b<a+w[i].capacity)return false;}
    }
    for(size_t i=0;i<n;++i){slots[i]=w[i];initialPresence[i]=w[i].present;for(size_t j=w[i].length;j<w[i].capacity;++j)w[i].bytes[j]=0;}
    slotCount=n;slotsBound=true;return true;
}
bool reset_work_slots(){
    if(!slotsBound||slotBase>INT_MAX-2*int(maxSlots))return false;
    for(size_t i=0;i<slotCount;++i){
        for(size_t j=0;j<slots[i].capacity;++j)slots[i].bytes[j]=0;
        slots[i].length=0;slots[i].present=initialPresence[i];
    }
    slotBase+=int(maxSlots);return true;
}
bool bind_resources(const ResourceFile *r,size_t n,ConsoleSink s,void *ctx) {
    if(bound || n>256 || (n && !r)) return false;
    for(size_t i=0;i<n;++i) {
        if(!r[i].name || !*r[i].name || (r[i].length&&!r[i].bytes) || r[i].length>size_t(INT64_MAX) || lookupSlot(r[i].name)>=0) return false;
        uintptr_t a=reinterpret_cast<uintptr_t>(r[i].bytes);if(r[i].length>UINTPTR_MAX-a)return false;
        for(size_t j=0;j<slotCount;++j){uintptr_t b=reinterpret_cast<uintptr_t>(slots[j].bytes);if(r[i].length&&a<b+slots[j].capacity&&b<a+r[i].length)return false;}
        for(size_t j=0;j<i;++j) if(same(r[i].name,r[j].name)) return false;
    }
    catalog=r;entries=n;sink=s;sinkContext=ctx;bound=true;return true;
}
}
SysFile::SysFile():fileHandle(-1),errInfo(0),openedHandle(false),flags(0),mode(0),share(0),filename(nullptr),buffered(true),transient(false),device(false),writeable(false),readable(false),isTTY(false),buffer(nullptr),bufferSize(0),bufferPosition(0),bufferedInput(0),writeBuffered(false),append(false),filePointer(0),ungetchar(-1),fileeof(false),fileSize(-1) {}
void SysFile::reset() { *this=SysFile(); }
bool SysFile::open(const char *name,int f,int m,int s) {
    reset(); flags=f;mode=m;share=s;
    // Exact catalog keys only. Creation never allocates a new name or backing buffer.
    int h=lookup(name);
    if(h>=0){if(f!=RX_O_RDONLY){errInfo=EROFS;return false;}auto r=resource(h);fileHandle=h;filename=r->name;openedHandle=true;readable=true;fileSize=int64_t(r->length);return true;}
    h=lookupSlot(name);auto w=work(h);if(!w){errInfo=ENOENT;return false;}
    constexpr int allowed=RX_O_WRONLY|RX_O_RDWR|RX_O_CREAT|RX_O_EXCL|RX_O_TRUNC|RX_O_APPEND;
    int access=f&(RX_O_WRONLY|RX_O_RDWR);bool writing=access==RX_O_WRONLY||access==RX_O_RDWR;
    if((f&~allowed)||access==(RX_O_WRONLY|RX_O_RDWR)||(!writing&&(f&(RX_O_CREAT|RX_O_TRUNC|RX_O_APPEND)))||((f&RX_O_EXCL)&&!(f&RX_O_CREAT))){errInfo=EINVAL;return false;}
    if(!w->present&&!(f&RX_O_CREAT)){errInfo=ENOENT;return false;}
    if(w->present&&(f&RX_O_CREAT)&&(f&RX_O_EXCL)){errInfo=EEXIST;return false;}
    if(f&RX_O_TRUNC){for(size_t i=0;i<w->length;++i)w->bytes[i]=0;w->length=0;}
    w->present=true;fileHandle=h;filename=w->name;openedHandle=true;readable=access!=RX_O_WRONLY;writeable=writing;append=(f&RX_O_APPEND)!=0;fileSize=int64_t(w->length);filePointer=append?fileSize:0;return true;
}
bool SysFile::open(int h) {
    reset();if(h<0||h>2) {errInfo=EBADF;return false;}
    fileHandle=h;readable=h==0;writeable=h!=0;buffered=false;transient=true;device=true;fileSize=0;return true;
}
void SysFile::setStdIn() {open(0);} void SysFile::setStdOut(){open(1);} void SysFile::setStdErr(){open(2);}
// Direct memory reads need no buffering. Keep observable cursor semantics stable.
void SysFile::setBuffering(bool enabled,size_t) {buffered=enabled;}
bool SysFile::close(){reset();return true;}
bool SysFile::flush(){if(!isOpen()||(fileHandle>=firstSlot&&!work(fileHandle))){errInfo=EBADF;return false;}return true;}
bool SysFile::read(char *dst,size_t n,size_t &got){
    got=0;if(!readable||(fileHandle>=firstSlot&&!work(fileHandle))){errInfo=EBADF;return false;}if(!n)return true;
    if(!dst){errInfo=EINVAL;return false;}
    if(ungetchar!=-1){dst[got++]=char(ungetchar);ungetchar=-1;}
    auto r=resource(fileHandle);auto w=work(fileHandle);const unsigned char *bytes=r?r->bytes:(w?w->bytes:nullptr);
    fileLength(fileHandle,fileSize);
    if(bytes && filePointer<fileSize){size_t avail=size_t(fileSize-filePointer);size_t k=n-got;if(k>avail)k=avail;
        for(size_t i=0;i<k;++i)dst[got+i]=char(bytes[size_t(filePointer)+i]);
        filePointer+=int64_t(k);got+=k;}
    fileeof=got<n;return got!=0;
}
bool SysFile::write(const char *src,size_t n,size_t &written){
    written=0;if(fileHandle>=firstSlot&&!work(fileHandle)){errInfo=EBADF;return false;}if(!writeable){errInfo=isOpen()?EROFS:EBADF;return false;}if(!n)return true;
    if(!src){errInfo=EINVAL;return false;}
    if(auto w=work(fileHandle)){
        size_t start=append?w->length:size_t(filePointer);
        if(start>w->capacity||n>w->capacity-start){errInfo=ENOSPC;return false;}
        // Caller buffer is private, like the ooRexx stream input buffer.
        for(size_t i=w->length;i<start;++i)w->bytes[i]=0;
        for(size_t i=0;i<n;++i)w->bytes[start+i]=static_cast<unsigned char>(src[i]);
        size_t end=start+n;if(end>w->length)w->length=end;
        filePointer=int64_t(end);fileSize=int64_t(w->length);ungetchar=-1;fileeof=false;written=n;return true;
    }
    if(fileHandle!=1&&fileHandle!=2){errInfo=EBADF;return false;}if(!sink){errInfo=ENOTSUP;return false;}if(!sink(sinkContext,fileHandle,src,n)){errInfo=EIO;return false;}
    written=n;return true;
}
bool SysFile::putChar(char c){size_t n;return write(&c,1,n);}
bool SysFile::ungetc(char c){if(!readable||ungetchar!=-1||(fileHandle>=firstSlot&&!work(fileHandle))){errInfo=EINVAL;return false;}ungetchar=static_cast<unsigned char>(c);fileeof=false;return true;}
bool SysFile::puts(const char *s,size_t &n){n=0;if(!s){errInfo=EINVAL;return false;}size_t k=0;while(s[k])++k;return write(s,k,n);}
bool SysFile::gets(char *dst,size_t cap,size_t &n){
    n=0;if(!dst||cap<2){errInfo=EINVAL;return false;}
    while(n<cap-1){char c=0;if(!getChar(c))break;if(c=='\r'){char next=0;if(getChar(next)){if(next=='\n')c='\n';else if(!ungetc(next))return false;}}
        dst[n++]=c;if(c=='\n')break;}return n!=0&&!error();
}
bool SysFile::putLine(const char *src,size_t n,size_t &written){if(auto w=work(fileHandle);w&&writeable){size_t start=append?w->length:size_t(filePointer);if(start>=w->capacity||n>=w->capacity-start){written=0;errInfo=ENOSPC;return false;}}if(!write(src,n,written))return false;size_t tail=0;if(!write("\n",1,tail))return false;written+=tail;return true;}
bool SysFile::setPosition(int64_t pos,int64_t &out){
    if(!resource(fileHandle)&&!work(fileHandle)){errInfo=ESPIPE;return false;}if(pos<0){errInfo=EINVAL;return false;}
    filePointer=pos;ungetchar=-1;fileeof=false;out=pos;return true;
}
bool SysFile::seek(int64_t off,int dir,int64_t &pos){
    int64_t base=0,target=0;if(dir==SEEK_CUR)base=filePointer;else if(dir==SEEK_END){fileLength(fileHandle,fileSize);base=fileSize; if(buffered){if(off==INT64_MIN){errInfo=EOVERFLOW;return false;}off=-off;}}else if(dir!=SEEK_SET){errInfo=EINVAL;return false;}
    if(!add(base,off,target)){errInfo=EOVERFLOW;return false;}return setPosition(target,pos);
}
bool SysFile::getPosition(int64_t &pos){if(!resource(fileHandle)&&!work(fileHandle)){errInfo=ESPIPE;return false;}pos=filePointer;return true;}
bool SysFile::getSize(int64_t &n){if(!isOpen()||(fileHandle>=firstSlot&&!work(fileHandle))){errInfo=EBADF;return false;}fileLength(fileHandle,fileSize);n=fileSize;return true;}
bool SysFile::getSize(const char *name,int64_t &n){size_t len;if(!umi::resource_length(name,len)){errInfo=ENOENT;return false;}n=int64_t(len);return true;}
bool SysFile::getTimeStamp(const char *&){errInfo=ENOTSUP;return false;}
bool SysFile::getTimeStamp(const char *,const char *&){errInfo=ENOTSUP;return false;}
bool SysFile::hasData(){if(fileHandle>=firstSlot&&!work(fileHandle))return false;fileLength(fileHandle,fileSize);return readable&&(ungetchar!=-1||((resource(fileHandle)||work(fileHandle))&&filePointer<fileSize));}
bool SysFile::nextLine(size_t &n){n=0;char c=0;while(getChar(c)){++n;if(c=='\n')break;}return !error();}
bool SysFile::countLines(int64_t &n){n=0;size_t k;while(nextLine(k)){if(!k)return true;++n;}return false;}
bool SysFile::countLines(int64_t start,int64_t end,int64_t &last,int64_t &n){
    n=0;if(end<start){errInfo=EINVAL;return false;}if(!setPosition(start,start))return false;size_t k;
    while(nextLine(k)){last=start;if(!k)return true;++n;start+=int64_t(k);if(start>end)return true;}return false;
}
bool SysFile::seekForwardLines(int64_t start,int64_t &remaining,int64_t &end){
    if(remaining<0){errInfo=EINVAL;return false;}if(!setPosition(start,end))return false;
    char c=0;while(remaining&&getChar(c)){if(c=='\n')--remaining;}end=filePointer;return !error();
}
