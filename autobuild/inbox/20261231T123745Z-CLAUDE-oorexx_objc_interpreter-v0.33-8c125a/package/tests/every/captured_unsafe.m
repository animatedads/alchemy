#import <Foundation/Foundation.h>
@interface A : NSObject @property (copy) void (^b)(void); @property int n; @end
@implementation A - (void)dealloc { printf("gone %d\n", self.n); } @end
static A *make(int n) { A *a = [A new]; a.n = n; return a; }
int main(void) { @autoreleasepool {
  @autoreleasepool { A *a = make(1); __unsafe_unretained A *u = a; void (^f)(void) = ^{ void (^g)(void) = ^{ u.n += 10; }; g(); }; f(); a = nil; printf("1\n"); }
  @autoreleasepool { A *a = make(2); __weak A *w = a; a.b = ^{ w.n++; }; a.b(); a = nil; printf("2 %d\n", w == nil); }
  @autoreleasepool { A *a = make(3); __strong A *s = a; void (^f)(void) = ^{ s.n++; }; a = nil; s = nil; f(); printf("3\n"); f = nil; printf("3b\n"); }
  @autoreleasepool { NSArray *l = @[make(4), make(5)]; NSMutableArray *bs = [NSMutableArray array]; for (A *x in l) [bs addObject:^{ x.n += 100; }]; l = nil; for (void (^f)(void) in bs) f(); [bs removeAllObjects]; printf("4\n"); }
  @autoreleasepool { __block A *k = make(6); void (^f)(void) = ^{ k = nil; }; f(); printf("5\n"); __block __unsafe_unretained A *z; A *y = make(7); z = y; void (^h)(void) = ^{ z.n++; }; h(); y = nil; printf("6\n"); }
} return 0; }
