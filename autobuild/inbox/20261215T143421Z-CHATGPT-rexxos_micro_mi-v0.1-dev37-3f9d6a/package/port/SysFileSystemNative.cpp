// Exact-name metadata and lexical operations for provisioned resources and working slots.
// No host directory access, permissions changes, symlinks, or host filesystem writes.
#include <stdint.h>
#include <unistd.h> // upstream AutoClose declaration only
#include "SysFileSystem.hpp"
#include "ResourceFiles.hpp"
const char SysFileSystem::EOF_Marker=0x1a;
const char *SysFileSystem::EOL_Marker="\n";
const char SysFileSystem::PathDelimiter='/';
const char SysFileSystem::NewLine='\n';
const char SysFileSystem::CarriageReturn='\r';
const char *SysFileSystem::getSeparator(){return "/";}
const char *SysFileSystem::getPathSeparator(){return ":";}
const char *SysFileSystem::getLineEnd(){return EOL_Marker;}
const char *SysFileSystem::getPathStart(const char *n){return n;}
const char *SysFileSystem::getPathEnd(const char *n){const char *last=nullptr;if(n)for(;*n;++n)if(*n=='/')last=n;return last;}
bool SysFileSystem::hasExtension(const char *n){if(!n||!*n)return false;const char *end=n;while(*end)++end;while(--end>n){if(*end=='/')return false;if(*end=='.')return true;}return false;}
bool SysFileSystem::hasDirectory(const char *n){return n&&(*n=='/'||*n=='~');}
bool SysFileSystem::fileExists(const char *n){size_t size;return umi::resource_length(n,size);}
bool SysFileSystem::isFile(const char *n){return fileExists(n);}
bool SysFileSystem::exists(const char *n){return fileExists(n);}
bool SysFileSystem::canRead(const char *n){return fileExists(n);}
bool SysFileSystem::isReadOnly(const char *n){return fileExists(n)&&!umi::resource_writable(n);}
bool SysFileSystem::isWriteOnly(const char *){return false;}
bool SysFileSystem::canWrite(const char *n){return umi::resource_writable(n);}
bool SysFileSystem::isDirectory(const char *){return false;}
bool SysFileSystem::isLink(const char *){return false;}
bool SysFileSystem::isCaseSensitive(){return true;}
bool SysFileSystem::isCaseSensitive(const char *){return true;}
uint64_t SysFileSystem::getFileLength(const char *n){size_t size=0;umi::resource_length(n,size);return size;}
bool SysFileSystem::isHidden(const char *n){if(!fileExists(n))return false;for(;*n;++n)if(*n=='/'&&n[1]=='.')return true;return false;}
int SysFileSystem::deleteFile(const char *){return EROFS;}
int SysFileSystem::deleteDirectory(const char *){return EROFS;}
int SysFileSystem::copyFile(const char *,const char *){return EROFS;}
int SysFileSystem::moveFile(const char *,const char *){return EROFS;}
bool SysFileSystem::makeDirectory(const char *){return false;}
bool SysFileSystem::setFileReadOnly(const char *){return false;}
bool SysFileSystem::setFileWritable(const char *){return false;}
int64_t SysFileSystem::getLastModifiedDate(const char *){return -999999999999999999LL;}
int64_t SysFileSystem::getLastAccessDate(const char *){return -999999999999999999LL;}
bool SysFileSystem::setLastModifiedDate(const char *,int64_t){return false;}
bool SysFileSystem::setLastAccessDate(const char *,int64_t){return false;}
