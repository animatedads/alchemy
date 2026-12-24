#import <Foundation/Foundation.h>
#define SQUARE(x) ((x) * (x))
#define LOG(fmt, ...) printf(fmt, ##__VA_ARGS__)
#define SHOW(e) LOG("%s\n", [[(e) description] UTF8String])
#define TWICE SQUARE(2) + 1
#define DEBUG 1
#ifdef DEBUG
#define SAY(x) LOG("debug %d\n", x)
#else
#define SAY(x)
#endif
#if 0
this is not read [ " '
#endif
#if __has_feature(objc_arc)
static int arc = 1;
#else
static int arc = 0;
#endif
@interface P : NSObject
@property (copy) NSString *n; @property int k;
@end
@implementation P
@end
P *p(NSString *n, int k) { P *x = [P new]; x.n = n; x.k = k; return x; }
int main() { @autoreleasepool {
  SHOW(@"a"); LOG("plain\n"); LOG("%d %d %d\n", SQUARE(3 + 1), TWICE, arc); SAY(4);
  NSArray *a = @[p(@"x", 3), p(@"y", 1)]; SHOW([[a valueForKey:@"n"] componentsJoinedByString:@","]); SHOW([[a valueForKey:@"k"] lastObject]);
  NSMutableSet *s = [NSMutableSet setWithObjects:@1, @2, @3, nil]; [s minusSet:[NSSet setWithObject:@2]]; LOG("%d %d\n", (int)s.count, [s containsObject:@2]);
  [s unionSet:[NSSet setWithArray:@[@7, @8]]]; [s intersectSet:[NSSet setWithArray:@[@7, @1]]]; LOG("%d %d %d\n", (int)s.count, [s intersectsSet:[NSSet setWithObject:@7]], [s isSubsetOfSet:[NSSet setWithObject:@7]]);
  NSDictionary *d = @{@"a": @3, @"b": @1, @"c": @2}; SHOW([[d keysSortedByValueUsingSelector:@selector(compare:)] componentsJoinedByString:@" "]);
  NSMutableArray *m = [@[@1, @2, @1, @3] mutableCopy]; [m removeObjectsInArray:@[@1]]; SHOW([[m arrayByAddingObjectsFromArray:@[@9]] componentsJoinedByString:@" "]);
  printf("%c\x41 %.1f\n", 'z', 0.0);
} return 0; }
