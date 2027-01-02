// keys of one's own in tables: hashes that clash, taken out from the middle, copies, counted, mixed with others
#import <Foundation/Foundation.h>
@interface K : NSObject <NSCopying> { @public int a; int mod; } @end
static int asked;
@implementation K
+ (K *) k: (int) a mod: (int) m { K *k = [self new]; k->a = a; k->mod = m; return k; }
- (BOOL) isEqual: (id) o { asked++; return [o isKindOfClass: [K class]] && ((K *)o)->a == a; }
- (NSUInteger) hash { return a % mod; }
- (id) copyWithZone: (NSZone *) z { return [K k: a mod: mod]; }
@end
@interface Plain : NSObject @end
@implementation Plain @end
@interface Lost : K @end
@implementation Lost - (NSUInteger) hash { return 1000 + a; } @end
static unsigned seed = 7; static int r(int n) { seed = seed * 1103515245u + 12345u; return (seed >> 16) % n; }
int main(void) { @autoreleasepool {
  for (int mod = 1; mod < 60; mod = mod * 7 + 1) {
    NSMutableDictionary *d = [NSMutableDictionary dictionary]; int have[40] = {0}, n = 0, bad = 0;
    for (int i = 0; i < 100; i++) { int a = r(40); K *k = [K k: a mod: mod];
      switch (r(3)) { case 0: d[k] = @(i); if (!have[a]) n++; have[a] = i + 1; break; case 1: [d removeObjectForKey: k]; if (have[a]) n--; have[a] = 0; break; default: if ([d[k] intValue] != (have[a] ? have[a] - 1 : 0)) bad++; }
      if ((int)d.count != n) bad++; }
    NSMutableDictionary *e = [d mutableCopy]; [e removeObjectForKey: [[d allKeys] firstObject]];
    printf("%d: %d wrong, %d left, copy %d, equal %d %d\n", mod, bad, n - (int)d.count, n - (int)e.count, [d isEqual: [d copy]], [d isEqual: e]);
  }
  asked = 0; NSMutableSet *s = [NSMutableSet set]; for (int i = 0; i < 50; i++) [s addObject: [K k: i mod: 1000]]; printf("%d in\n", (int)s.count);
  printf("%d %d\n", [s containsObject: [Lost k: 3 mod: 1000]], [s containsObject: [K k: 3 mod: 1000]]);
  Plain *p = [Plain new], *q = [Plain new]; NSDate *t = [NSDate dateWithTimeIntervalSince1970: 1.5]; NSMutableArray *m = [NSMutableArray arrayWithObject: @1];
  NSMutableSet *x = [NSMutableSet setWithObjects: p, q, p, t, [NSDate dateWithTimeIntervalSince1970: 1.5], @[@1], m, @"a", @1, @1.0, [NSURL URLWithString: @"http://a.b/c"], [NSURL URLWithString: @"http://a.b/c"], [Plain class], [NSNull null], [NSValue valueWithRange: NSMakeRange(1, 2)], [NSValue valueWithRange: NSMakeRange(1, 2)], [K k: 1 mod: 5], nil];
  printf("%d\n", (int)x.count); [x removeObject: q]; [x removeObject: @"a"]; [x removeObject: [K k: 1 mod: 5]]; printf("%d %d %d %d %d %d\n", (int)x.count, [x containsObject: p], [x containsObject: q], [x containsObject: @[@1]], [x containsObject: [NSValue valueWithRange: NSMakeRange(1, 2)]], [x containsObject: [Plain class]]);
  NSCountedSet *c = [NSCountedSet set]; for (int i = 0; i < 60; i++) [c addObject: [K k: i % 7 mod: 3]]; [c removeObject: [K k: 2 mod: 3]]; printf("%d %d %d\n", (int)c.count, (int)[c countForObject: [K k: 2 mod: 3]], (int)[c countForObject: [K k: 6 mod: 3]]);
} return 0; }
