#import <Foundation/Foundation.h>
@interface D : NSObject
@property (weak) D *me; @property (copy) void (^onGone)(void);
@end
static __weak D *watch;
@implementation D
- (void)dealloc { printf("watch is %s\n", watch == nil ? "nil" : "there"); if (_onGone) _onGone(); }
@end
static void tryit(NSString *what, void (^b)(void)) { @try { b(); printf("%s fine\n", [what UTF8String]); } @catch (NSException *e) { printf("%s %s\n", [what UTF8String], [e.name UTF8String]); } }
int main() { @autoreleasepool {
  D *d = [D new]; watch = d; d.onGone = ^{ printf("gone\n"); }; d = nil;
  tryit(@"remove in last round", ^{ NSMutableArray *a = [@[@1, @2, @3] mutableCopy]; for (NSNumber *n in a) if (n.intValue == 3) [a removeObject:n]; });
  tryit(@"remove in first round", ^{ NSMutableArray *a = [@[@1, @2, @3] mutableCopy]; for (NSNumber *n in a) if (n.intValue == 1) [a removeObject:n]; });
  tryit(@"add in last round", ^{ NSMutableArray *a = [@[@1, @2, @3] mutableCopy]; for (NSNumber *n in a) if (n.intValue == 3) [a addObject:@4]; });
  tryit(@"remove, then break", ^{ NSMutableArray *a = [@[@1, @2, @3] mutableCopy]; for (NSNumber *n in a) if (n.intValue == 1) { [a removeObject:n]; break; } });
  tryit(@"replace", ^{ NSMutableArray *a = [@[@1, @2, @3] mutableCopy]; for (NSNumber *n in a) if (n.intValue == 1) a[0] = @5; });
  tryit(@"set a known key", ^{ NSMutableDictionary *m = [@{@"a": @1, @"b": @2} mutableCopy]; for (NSString *k in m) m[k] = @0; });
  tryit(@"block enumeration", ^{ NSMutableArray *a = [@[@1, @2, @3] mutableCopy]; [a enumerateObjectsUsingBlock:^(id o, NSUInteger i, BOOL *s) { if (i == 0) [a addObject:@9]; if (i == 3) *s = YES; }]; });
  printf("%d %d %d %d\n", 7 / 2, 5 / 3, 11 / 4 * 4, -5 / 3);
  unsigned u = 1; int neg = -5; printf("%d %d\n", (1 ? neg : u) > 0, (0 ? 1.5 : neg) / 2 == -2.5);
  long big = 1 ? -1 : 0u; printf("%ld\n", big);
} return 0; }
