#import <Foundation/Foundation.h>
/* things in order: generic functions with blocks, sorting many ways, sets, enumerators, text statistics */
typedef id (^Map)(id); typedef BOOL (^Test)(id); typedef id (^Fold)(id, id);
@interface NSArray (Fun) - (NSArray *)map:(Map)f; - (NSArray *)filter:(Test)t; - (id)fold:(id)z with:(Fold)f; - (NSArray *)zip:(NSArray *)o; @end
@implementation NSArray (Fun)
- (NSArray *)map:(Map)f { NSMutableArray *a = [NSMutableArray arrayWithCapacity:self.count]; for (id x in self) [a addObject:f(x) ?: [NSNull null]]; return a; }
- (NSArray *)filter:(Test)t { return [self objectsAtIndexes:[self indexesOfObjectsPassingTest:^BOOL(id o, NSUInteger i, BOOL *s) { return t(o); }]]; }
- (id)fold:(id)z with:(Fold)f { __block id r = z; [self enumerateObjectsUsingBlock:^(id o, NSUInteger i, BOOL *s) { r = f(r, o); }]; return r; }
- (NSArray *)zip:(NSArray *)o { NSMutableArray *a = [NSMutableArray new]; NSEnumerator *e = [o objectEnumerator]; for (id x in self) { id y = [e nextObject]; if (!y) break; [a addObject:@[x, y]]; } return a; }
@end
@interface Primes : NSEnumerator { int _n; } @end
@implementation Primes - (id)nextObject { for (;;) { _n++; if (_n > 40) return nil; if (_n < 2) continue; int d = 2; while (d * d <= _n && _n % d) d++; if (d * d > _n) return @(_n); } } @end
static NSInteger byLength(id a, id b, void *c) { (*(int *)c)++; NSUInteger x = [a length], y = [b length]; return x < y ? NSOrderedAscending : x > y ? NSOrderedDescending : [a compare:b options:NSCaseInsensitiveSearch]; }
int main(void) {
  @autoreleasepool {
    NSArray *w = [@"The quick brown Fox jumps over the lazy dog while the fox sleeps" componentsSeparatedByString:@" "];
    printf("%s\n", [[[w map:^id(NSString *s) { return s.length > 3 ? s.capitalizedString : nil; }] filter:^BOOL(id x) { return x != NSNull.null; }] componentsJoinedByString:@" "].UTF8String);
    printf("%s\n", [[w fold:@0 with:^id(NSNumber *a, NSString *s) { return @(a.integerValue + (NSInteger)s.length); }] stringValue].UTF8String);
    int calls = 0; NSArray *s = [w sortedArrayUsingFunction:byLength context:&calls]; printf("%s %d\n", [s componentsJoinedByString:@","].UTF8String, calls > 10);
    NSCountedSet *c = [NSCountedSet setWithArray:[w valueForKey:@"lowercaseString"]]; NSArray *k = [c.allObjects sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) { NSUInteger x = [c countForObject:a], y = [c countForObject:b]; return x != y ? (x > y ? NSOrderedAscending : NSOrderedDescending) : [a compare:b]; }];
    for (NSString *x in [k subarrayWithRange:NSMakeRange(0, 3)]) printf("%s %lu\n", x.UTF8String, (unsigned long)[c countForObject:x]);
    NSMutableSet *a = [NSMutableSet setWithArray:@[@1, @2, @3, @4]]; NSSet *b = [NSSet setWithObjects:@3, @4, @5, nil]; NSMutableSet *u = [a mutableCopy]; [u unionSet:b]; NSMutableSet *i = [a mutableCopy]; [i intersectSet:b]; [a minusSet:b];
    NSArray *asc = @[[NSSortDescriptor sortDescriptorWithKey:@"self" ascending:YES]]; for (NSSet *x in @[u, i, a]) printf("{%s} ", [[x sortedArrayUsingDescriptors:asc] componentsJoinedByString:@" "].UTF8String); printf("%d %d\n", [i isSubsetOfSet:b], [a intersectsSet:b]);
    printf("%s\n", [[[Primes new] allObjects] componentsJoinedByString:@" "].UTF8String); int n = 0; for (NSNumber *p in [Primes new]) if ((n += p.intValue) > 50) break; printf("%d\n", n);
    for (NSArray *z in [w zip:@[@1, @2.5, @'c', @YES]]) printf("%s=%s ", [z[0] UTF8String], [z[1] description].UTF8String); printf("\n");
    NSMutableDictionary *d = [NSMutableDictionary new]; for (NSString *x in w) { NSString *key = [[x substringToIndex:1] lowercaseString]; [(d[key] ?: (d[key] = [NSMutableArray new])) addObject:x]; }
    for (NSString *x in [d keysSortedByValueUsingComparator:^NSComparisonResult(NSArray *p, NSArray *q) { return p.count == q.count ? [p[0] compare:q[0]] : p.count > q.count ? -1 : 1; }]) printf("%s%lu ", x.UTF8String, (unsigned long)[d[x] count]); printf("\n");
    NSMutableArray *m = [@[@5, @3, @9, @1] mutableCopy]; [m exchangeObjectAtIndex:0 withObjectAtIndex:3]; [m insertObjects:@[@7, @8] atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(1, 2)]]; [m removeObjectsInRange:NSMakeRange(4, 1)]; [m replaceObjectsInRange:NSMakeRange(0, 1) withObjectsFromArray:@[@0, @0]]; printf("%s %s\n", [m componentsJoinedByString:@""].UTF8String, [[[m reverseObjectEnumerator] allObjects] componentsJoinedByString:@""].UTF8String);
    @try { for (id x in m) [m addObject:x]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); } @try { (void)m[99]; } @catch (NSException *e) { printf("%s\n", e.name.UTF8String); }
    __block NSUInteger words = 0; NSString *t = @"One. Two two, three!\nFour - five."; [t enumerateSubstringsInRange:NSMakeRange(0, t.length) options:NSStringEnumerationByWords usingBlock:^(NSString *sub, NSRange r, NSRange e, BOOL *stop) { words++; }]; printf("%lu\n", (unsigned long)words);
  }
  return 0;
}
