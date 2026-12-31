#import <Foundation/Foundation.h>
static void f(NSArray<NSString *> * _Nonnull a, NSError * _Nullable __autoreleasing * _Nullable e) { if (e) *e = nil; } __attribute__((noinline)) static int k(void) { return 1; }
int main(void) { NS_VALID_UNTIL_END_OF_SCOPE NSString *s = @"s"; f(@[s], NULL); NSString *u __unused = nil; __unused int z = 1; NSCParameterAssert(s != nil); NSCAssert(k() == 1, @"no %d", 1); NSCAssert(1, @"n");
return 0; }
