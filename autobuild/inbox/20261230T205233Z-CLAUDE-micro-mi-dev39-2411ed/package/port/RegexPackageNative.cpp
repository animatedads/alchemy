// Adapt the genuine statically linked rxregexp package to the native catalogue.
#include "oorexxapi.h"
#include "StaticLibraries.hpp"
extern RexxPackageEntry rxregexp_package_entry;
namespace { RexxPackageEntry *getRegexPackage(){return &rxregexp_package_entry;}
const umi::StaticSymbol symbols[]={{"RexxGetPackage",reinterpret_cast<void*>(getRegexPackage)}};
}
namespace umi { const StaticLibrary &regex_library(){static const StaticLibrary lib={"rxregexp",symbols,1};return lib;} }
