#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
typedef NS_ENUM(NSUInteger, ColorName) {
#define X(n, v) ColorName##n,
#include "colors.inc"
#undef X
  ColorNameCount
};
@interface Color : NSObject
#define X(n, v) + (Color *)n;
#include "colors.inc"
#undef X
@property (readonly) unsigned rgb; - (NSString *)kind; - (id)twice; @end
@interface Shade : NSObject - (NSString *)kind; - (id)twice; @end
NSString *ColorTitle(ColorName n); int weigh(void);
