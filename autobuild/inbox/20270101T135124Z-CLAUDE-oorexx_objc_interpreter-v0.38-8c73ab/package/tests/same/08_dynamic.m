#import <Foundation/Foundation.h>
@interface Real : NSObject
- (int)twice:(int)n;
@end
@implementation Real
+ (void)load { printf("load\n"); }
+ (void)initialize { if (self == [Real class]) printf("initialize\n"); }
- (int)twice:(int)n { return n * 2; }
- (BOOL)isEqual:(id)o { return [o isKindOfClass:[Real class]]; }
- (NSUInteger)hash { return 1; }
- (id)copyWithZone:(NSZone *)z { return [[Real alloc] init]; }
@end
@interface Front : NSObject
@end
@implementation Front
- (id)forwardingTargetForSelector:(SEL)s { static Real *r = nil; if (!r) r = [Real new]; return r; }
@end
int main() {
  @autoreleasepool {
    printf("start\n");
    id f = [Front new]; printf("%d\n", [f twice:21]);
    NSMutableSet *s = [NSMutableSet set]; [s addObject:[Real new]]; [s addObject:[Real new]]; printf("%lu\n", (unsigned long)s.count);
    NSMutableDictionary *d = [NSMutableDictionary dictionary]; d[[Real new]] = @"v"; printf("%s\n", [d[[Real new]] UTF8String]);
    Class c = NSClassFromString(@"Real"); printf("%s %d\n", [NSStringFromClass(c) UTF8String], c == [Real class]);
    @try { [f performSelector:@selector(nothingSuch)]; } @catch (NSException *e) { printf("%s\n", [e.name UTF8String]); }
  }
  return 0;
}
