// Native platform half of the upstream SysFileTree routine.
// Only logical slot names and synthetic attributes; no host FS or wall clock.
#include "RexxCore.h"
#include "RexxUtilCommon.hpp"
#include "SysFile.hpp"
namespace {
constexpr size_t limit=1023;
bool valid(const char *s){
    size_t total=0; const char *part=s;
    for(;;){
        unsigned char c=static_cast<unsigned char>(*s);
        if(c==0||c=='/'){
            if(s-part==2&&part[0]=='.'&&part[1]=='.')return false;
            if(!c)return total!=0;
            part=s+1;
        }else if(c<32||c==127||c==':'||c=='\\'||c=='~')return false;
        if(++total>limit)return false;
        ++s;
    }
}
void appendSize(FileNameBuffer &b,uint64_t value,unsigned width){
    char digits[20];unsigned n=0;
    do{digits[n++]=char('0'+value%10);value/=10;}while(value);
    for(unsigned i=n;i<width;++i)b+=' ';
    while(n)b+=digits[--n];
    b+="  ";
}
}
void TreeFinder::adjustDirectory(){
    if(fileSpec=="*")fileSpec="/*";
    else if(fileSpec.endsWith('/'))fileSpec+='*';
    else if(fileSpec.endsWith("/."))fileSpec+="/*";
}
void TreeFinder::adjustFileSpec(){} // no DOS/Unix-specific pattern rewriting
void TreeFinder::validateFileSpecName(){
    if(!valid(fileSpec))throw InvalidFileName;
}
bool TreeFinder::checkNonPathDrive(){return false;} // no drives
int TreeFinder::findDirectoryEnd(){
    for(int i=static_cast<int>(fileSpec.length())-1;i>=0;--i)if(fileSpec.at(i)=='/')return i;
    return -1;
}
void TreeFinder::fixupFilePath(){
    // Preserve virtual root even when the lexical normalizer returns empty for it.
    FileNameBuffer key;
    if(!valid(filePath))throw InvalidFileName;
    if(SysFileSystem::normalizePathName(filePath,key)){
        filePath="/";filePath+=key;filePath.addFinalPathDelimiter();
    }else{
        // Only root and dot components can normalize to empty after validation.
        filePath="/";
    }
}
void TreeFinder::checkFile(SysFileIterator::FileAttributes &a){
    const auto mode=a.findFileData.st_mode;
    const bool dir=a.isDirectory(),readOnly=(mode&0222)==0;
    const char *base=foundFile;for(const char *p=base;*p;++p)if(*p=='/')base=p+1;
    if((dir&&!includeDirs())||(!dir&&!includeFiles()))return;
    if(!acceptAll()&&(!archiveSelected(false)||!directorySelected(dir)||!hiddenSelected(*base=='.')||!readOnlySelected(readOnly)||!systemSelected(false)))return;
    // Attribute mutation is intentionally ignored, as in the upstream Unix implementation.
    if(nameOnly()){addResult(foundFile);return;}
    // No creation/modification timestamps are provisioned. Never pretend epoch or now is file time.
    if(longTime())foundFileLine="0000-00-00 00:00:00  ";
    else if(editableTime())foundFileLine="00/00/00/00/00  ";
    else foundFileLine=" 0/00/00   0:00?  ";
    uint64_t size=a.findFileData.st_size<0?0:static_cast<uint64_t>(a.findFileData.st_size);
    if(!longSize()&&size>9999999999ULL)size=9999999999ULL;
    appendSize(foundFileLine,size,longSize()?20:10);
    foundFileLine+=dir?'d':'-';
    const char *letters="rwxrwxrwx";
    for(unsigned i=0;i<9;++i)foundFileLine+=(mode&(1u<<(8-i)))?letters[i]:'-';
    foundFileLine+="  ";foundFileLine+=foundFile;
    addResult(foundFileLine);
}
