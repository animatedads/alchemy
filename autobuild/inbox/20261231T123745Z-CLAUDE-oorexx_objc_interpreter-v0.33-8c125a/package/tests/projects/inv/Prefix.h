#ifndef PREFIX_H
#define PREFIX_H
#ifdef __OBJC__
#import <Foundation/Foundation.h>
#endif
#include "money.h"
#define RELEASE_SAFELY(__P) { [__P release]; __P = nil; }
#ifdef DEBUG
# define DLog(fmt, ...) NSLog((@"%s [Line %d] " fmt), __PRETTY_FUNCTION__, __LINE__, ##__VA_ARGS__);
#else
# define DLog(...)
#endif
#define ALog(fmt, ...) printf("%s\n", [[NSString stringWithFormat:(@"%s: " fmt), __PRETTY_FUNCTION__, ##__VA_ARGS__] UTF8String])
#endif
