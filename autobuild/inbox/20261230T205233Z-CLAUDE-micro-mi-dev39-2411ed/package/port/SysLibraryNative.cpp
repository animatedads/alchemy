#include "SysLibrary.hpp"
#include "StaticLibraries.hpp"
namespace {
const umi::StaticLibrary *catalog=nullptr;
size_t count=0;
bool bound=false;
bool same(const char *a,const char *b){if(!a||!b)return false;while(*a&&*a==*b){++a;++b;}return *a==*b;}
bool name_ok(const char *s){if(!s||!*s)return false;for(size_t i=0;i<250;++i){char c=s[i];if(!c)return true;if(!((c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9')||c=='_'||c=='-'||c=='.'))return false;}return false;}
const umi::StaticLibrary *find(const char *n){for(size_t i=0;i<count;++i)if(same(n,catalog[i].name))return catalog+i;return nullptr;}
const umi::StaticLibrary *owned(void *h){for(size_t i=0;i<count;++i)if(h==catalog+i)return catalog+i;return nullptr;}
void *symbol(const umi::StaticLibrary *l,const char *n){if(!l)return nullptr;for(size_t i=0;i<l->count;++i)if(same(n,l->symbols[i].name))return l->symbols[i].address;return nullptr;}
}
namespace umi {
bool bind_libraries(const StaticLibrary *p,size_t n){
    if(bound||n>128||(n&&!p))return false;
    for(size_t i=0;i<n;++i){const auto &l=p[i];if(!name_ok(l.name)||!l.count||l.count>256||!l.symbols)return false;
        for(size_t j=0;j<i;++j)if(same(l.name,p[j].name))return false;
        for(size_t k=0;k<l.count;++k){const auto &s=l.symbols[k];if(!name_ok(s.name)||!s.address)return false;
            for(size_t j=0;j<k;++j)if(same(s.name,l.symbols[j].name))return false;
            // Reverse lookup must never guess which package owns an address.
            for(size_t j=0;j<i;++j)for(size_t q=0;q<p[j].count;++q)if(s.address==p[j].symbols[q].address)return false;
        }
    }
    catalog=p;count=n;bound=true;return true;
}
}
SysLibrary::SysLibrary():libraryHandle(nullptr){}
bool SysLibrary::load(const char *name){libraryHandle=const_cast<umi::StaticLibrary*>(find(name));return libraryHandle!=nullptr;}
void *SysLibrary::getProcedure(const char *name){return symbol(owned(libraryHandle),name);}
bool SysLibrary::unload(){bool ok=owned(libraryHandle)!=nullptr;libraryHandle=nullptr;return ok;}
void *SysLibrary::getPackageLoader(void *address){if(!address)return nullptr;for(size_t i=0;i<count;++i)for(size_t j=0;j<catalog[i].count;++j)if(catalog[i].symbols[j].address==address)return symbol(catalog+i,"RexxGetPackage");return nullptr;}
