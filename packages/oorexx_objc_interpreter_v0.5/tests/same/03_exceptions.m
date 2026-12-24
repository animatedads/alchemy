#import <Foundation/Foundation.h>
@interface G : NSObject
@end
@implementation G
- (void)dealloc { printf("G gone\n"); }
@end
int f(int n) {
  @try {
    printf("try %d\n", n);
    if (n == 1) @throw [NSException exceptionWithName:@"One" reason:@"first" userInfo:nil];
    if (n == 2) [NSException raise:@"Two" format:@"number %d", n];
    if (n == 3) return 33;
    if (n == 4) [@[] objectAtIndex:4];
    if (n == 5) @throw @"text";
  }
  @catch (NSException *e) {
    printf("caught %s\n", [[e name] UTF8String]);
    if (n == 2) @throw;
    return 10 + n;
  }
  @finally { printf("finally %d\n", n); }
  return 0;
}
int main() {
  @autoreleasepool {
    for (int i = 0; i < 6; i++) {
      @try { printf("= %d\n", f(i)); }
      @catch (NSString *s) { printf("a string: %s\n", [s UTF8String]); }
      @catch (id e) { printf("outer %s: %s\n", [[e name] UTF8String], [[e reason] UTF8String]); }
    }
    @try { NSMutableDictionary *d = [NSMutableDictionary dictionary]; id k = nil; [d setObject:@1 forKey:k]; }
    @catch (NSException *e) { printf("%s\n", [e.name UTF8String]); }
    @try { NSMutableArray *a = [NSMutableArray array]; id k = nil; [a addObject:k]; }
    @catch (NSException *e) { printf("%s\n", [e.name UTF8String]); }
    @try { NSString *t = @"abc"; [t substringFromIndex:9]; }
    @catch (NSException *e) { printf("%s\n", [e.name UTF8String]); }
    @try { [(id)@"abc" count]; }
    @catch (NSException *e) { printf("%s\n", [e.name UTF8String]); }
  }
  return 0;
}
