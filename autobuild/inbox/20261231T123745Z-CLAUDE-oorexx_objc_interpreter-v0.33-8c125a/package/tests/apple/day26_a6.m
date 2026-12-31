#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <dispatch/dispatch.h>
#include <limits.h>
@interface One : NSObject @property int n; + (instancetype)shared; @end
@implementation One
static One *one;
+ (instancetype)shared { static dispatch_once_t t; dispatch_once(&t, ^{ one = [[super allocWithZone:NULL] init]; }); return one; }
+ (instancetype)allocWithZone:(struct _NSZone *)zone { return [self shared]; }
- (id)copyWithZone:(NSZone *)z { return self; }
@end
int main(void) { @autoreleasepool { One *a = [One shared]; a.n = 4; One *b = [[One alloc] init], *c = [One new], *d = [a copy]; printf("%d %d %d %d\n", a == b, a == c, a == d, b.n); } return 0; }
