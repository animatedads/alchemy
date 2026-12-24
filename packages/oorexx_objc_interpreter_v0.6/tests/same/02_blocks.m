#import <Foundation/Foundation.h>
typedef int (^Op)(int);
Op adder(int n) { return ^(int x) { return x + n; }; }
@interface Counter : NSObject
@property (nonatomic, copy) void (^tick)(void);
@property (nonatomic) int n;
- (void)arm;
@end
@implementation Counter
- (void)arm { __weak Counter *w = self; self.tick = ^{ Counter *s = w; if (s) s.n += 1; }; }
- (void)dealloc { printf("counter gone at %d\n", _n); }
@end
int main() {
  @autoreleasepool {
    Op a = adder(5), b = adder(10);
    printf("%d %d\n", a(1), b(1));
    int plain = 1; __block int shared = 1;
    void (^f)(void) = ^{ shared += plain; };
    plain = 100; f(); f();
    printf("%d %d\n", plain, shared);
    __block int (^fact)(int) = ^int(int n) { return n < 2 ? 1 : n * 2; };
    printf("%d\n", fact(7));
    Counter *c = [Counter new]; [c arm]; c.tick(); c.tick();
    void (^late)(void) = c.tick;
    c = nil; late();
    NSArray *s = [@[@5, @3, @9, @1] sortedArrayUsingComparator:^NSComparisonResult(id p, id q) { return [q compare:p]; }];
    printf("%s\n", [[s componentsJoinedByString:@","] UTF8String]);
    __block int sum = 0;
    [s enumerateObjectsUsingBlock:^(id o, NSUInteger i, BOOL *stop) { sum += [o intValue] * (int)i; if (i == 2) *stop = YES; }];
    printf("%d\n", sum);
    NSMutableArray *fs = [NSMutableArray array];
    for (int i = 0; i < 3; i++) [fs addObject:^{ return i * i; }];
    for (int (^g)(void) in fs) printf("%d ", g());
    printf("\n");
  }
  return 0;
}
