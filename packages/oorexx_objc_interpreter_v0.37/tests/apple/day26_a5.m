// -fno-objc-arc
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <dispatch/dispatch.h>
#include <limits.h>
@interface A : NSObject { @public int v[3]; NSRange r; char *s; id o; } @end @implementation A + (id)allocWithZone:(NSZone *)z { printf("awz %s\n", class_getName(self)); return [super allocWithZone:z]; } - (void)dealloc { printf("bye %d\n", v[1]); NSDeallocateObject(self); } @end
@interface B : A @end @implementation B @end
@interface One : NSObject { int n; } + (One *)one; - (int)next; @end
@implementation One
static One *one = nil;
+ (One *)one { @synchronized (self) { if (one == nil) [[self alloc] init]; } return one; }
+ (id)allocWithZone:(NSZone *)zone { @synchronized (self) { if (one == nil) { one = [super allocWithZone:zone]; return one; } } return nil; }
- (id)copyWithZone:(NSZone *)zone { return self; } - (id)retain { return self; } - (NSUInteger)retainCount { return UINT_MAX; } - (oneway void)release { } - (id)autorelease { return self; } - (int)next { return ++n; }
@end
int main(void) { [[A alloc] release]; [[B alloc] release]; [[B new] release]; A *x = NSAllocateObject([B class], 0, NULL); x->v[1] = 7; x->r = NSMakeRange(2, 3); x->s = "hi"; A *y = NSCopyObject(x, 0, NULL); y->v[1]++; printf("%d %d %lu %s %d\n", x->v[1], y->v[1], (unsigned long)y->r.length, y->s, y->o == nil); [x release]; [y release];
 One *a = [One one], *b = [[One alloc] init], *c = [[One one] copy]; printf("%d %d %d %d\n", a == [One one], b == nil, c == a, [a next] + [[One one] next]); return 0; }
