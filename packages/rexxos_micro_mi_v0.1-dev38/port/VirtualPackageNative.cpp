// Only lexical ooRexx package path operations. No environment or host FS.
#include "RexxCore.h"
#include "SysInterpreterInstance.hpp"
#include "StringClass.hpp"
SysSearchPath::SysSearchPath(const char *parent,const char *extension){
    addPath(parent);addPath(".");addPath(extension);addPath("classes");
}
RexxString *SysFileSystem::extractDirectory(RexxString *file){
    const char *s=file->getStringData();size_t n=file->getLength();
    while(n){if(s[--n]=='/')return new_string(s,n+1);}
    return OREF_NULL;
}
RexxString *SysFileSystem::extractExtension(RexxString *file){
    const char *s=file->getStringData();size_t n=file->getLength();
    while(n>1){--n;if(s[n]=='/')return OREF_NULL;if(s[n]=='.')return new_string(s+n,file->getLength()-n);}
    return OREF_NULL;
}
RexxString *SysFileSystem::extractFile(RexxString *file){
    const char *s=file->getStringData();size_t n=file->getLength();
    while(n){if(s[--n]=='/')return new_string(s+n+1,file->getLength()-n-1);}
    return file;
}
