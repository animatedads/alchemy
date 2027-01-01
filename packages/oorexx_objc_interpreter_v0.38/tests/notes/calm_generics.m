// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface Node<K, V> : NSObject @property (strong) K key; @property (strong) V value; @property (strong) Node<K, V> *next; @end @implementation Node @end
@interface Map<K : id<NSCopying>, V> : NSObject <NSFastEnumeration> - (void)set:(V)v for:(K)k; - (V)get:(K)k; @property (readonly) NSUInteger count; @end
@implementation Map { Node *_b[8]; NSUInteger _n; } @synthesize count = _n;
- (void)set:(id)v for:(id)k { NSUInteger h = [k hash] % 8; for (Node *n = _b[h]; n; n = n.next) if ([n.key isEqual:k]) { n.value = v; return; } Node *n = [Node new]; n.key = k; n.value = v; n.next = _b[h]; _b[h] = n; _n++; }
- (id)get:(id)k { for (Node *n = _b[[k hash] % 8]; n; n = n.next) if ([n.key isEqual:k]) return n.value; return nil; }
- (NSArray *)keys { NSMutableArray *r = [NSMutableArray new]; for (int i = 0; i < 8; i++) for (Node *n = _b[i]; n; n = n.next) [r addObject:n.key]; return [r sortedArrayUsingSelector:@selector(compare:)]; }
- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)s objects:(id __unsafe_unretained [])b count:(NSUInteger)l { return [[self keys] countByEnumeratingWithState:s objects:b count:l]; }
@end
typedef struct { CGFloat x, y; } Vec; static inline Vec add(Vec a, Vec b) { return (Vec){a.x + b.x, a.y + b.y}; }
typedef NS_OPTIONS(NSUInteger, Opt) { OptA = 1 << 0, OptB = 1 << 1, OptAll = OptA | OptB }; static NSString *names(Opt o) { NSMutableArray *a = [NSMutableArray array]; if (o & OptA) [a addObject:@"A"]; if (o & OptB) [a addObject:@"B"]; return [a componentsJoinedByString:@"|"]; }
@interface Obs : NSObject @end @implementation Obs - (void)hit:(id)x { printf("hit %s\n", [x description].UTF8String); } @end
@interface Px : NSProxy { id _t; } - (id)initWith:(id)t; @end @implementation Px - (id)initWith:(id)t { _t = t; return self; } - (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [_t methodSignatureForSelector:s]; } - (void)forwardInvocation:(NSInvocation *)i { printf("-> %s\n", sel_getName(i.selector)); [i invokeWithTarget:_t]; } @end
@interface Money : NSObject <NSCopying> { long _c; } + (instancetype)cents:(long)c; - (Money *)plus:(Money *)o; @end
@implementation Money + (instancetype)cents:(long)c { Money *m = [[self alloc] init]; m->_c = c; return m; } - (Money *)plus:(Money *)o { return [Money cents:_c + o->_c]; } - (id)copyWithZone:(NSZone *)z { return self; } - (NSUInteger)hash { return (NSUInteger)_c; } - (BOOL)isEqual:(id)o { return [o isMemberOfClass:[Money class]] && ((Money *)o)->_c == _c; } - (NSString *)debugDescription { return [NSString stringWithFormat:@"$%ld.%02ld", _c / 100, _c % 100]; } @end
int main(void) { @autoreleasepool {
 Map<NSString *, NSNumber *> *m = [Map new]; [m set:@1 for:@"one"]; [m set:@2 for:@"two"]; [m set:@3 for:@"one"]; printf("%lu %d %d\n", (unsigned long)m.count, [[m get:@"one"] intValue], [m get:@"x"] == nil);
 Vec v = add((Vec){1, 2}, (Vec){.y = 3}); printf("%g %g %s %s\n", v.x, v.y, names(OptAll).UTF8String, names(0).UTF8String);
 id p = [[Px alloc] initWith:[NSMutableArray new]]; [p addObject:@5]; printf("%lu\n", (unsigned long)[p count]); NSMutableDictionary *d = [NSMutableDictionary new]; d[[Money cents:150]] = @"x"; printf("%s %s\n", [d[[Money cents:150]] UTF8String], [[Money cents:150] plus:[Money cents:75]].debugDescription.UTF8String);
 Obs *o = [Obs new]; [o performSelector:@selector(hit:) withObject:@"later" afterDelay:0.01]; [o performSelector:@selector(hit:) withObject:@"never" afterDelay:0.02]; [NSObject cancelPreviousPerformRequestsWithTarget:o selector:@selector(hit:) object:@"never"]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
 SEL s = NSSelectorFromString(@"hit:"); IMP im = [o methodForSelector:s]; ((void (*)(id, SEL, id))im)(o, s, @3); NSArray *a = @[@"b", @"a", @"C"]; printf("%s\n", [[a sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"self" ascending:YES selector:@selector(caseInsensitiveCompare:)]]] componentsJoinedByString:@""].UTF8String);
 printf("%s %s %s\n", [[a valueForKeyPath:@"@max.length"] description].UTF8String, [[@[@{@"v": @2}, @{@"v": @4}] valueForKeyPath:@"@avg.v"] description].UTF8String, [[@"a,b;c" componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@",;"]] componentsJoinedByString:@"+"].UTF8String);
 NSMutableArray *r = [@[@5, @3, @9, @1] mutableCopy]; [r sortUsingComparator:^NSComparisonResult(id x, id y) { return [y compare:x]; }]; [r removeObjectsInRange:NSMakeRange(1, 2)]; [r exchangeObjectAtIndex:0 withObjectAtIndex:1]; [r insertObjects:@[@7, @8] atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(1, 2)]]; printf("%s\n", [r componentsJoinedByString:@" "].UTF8String); NSUInteger i = [r indexOfObject:@7 inSortedRange:NSMakeRange(0, r.count) options:NSBinarySearchingInsertionIndex usingComparator:^(id x, id y) { return [x compare:y]; }]; printf("%lu\n", (unsigned long)i);
 __auto_type f = ^int(int n) { return n <= 1 ? 1 : n * 2; }; printf("%d\n", f(4)); __block int (^fib)(int); __weak __block int (^wf)(int); wf = fib = ^int(int n) { return n < 2 ? n : wf(n - 1) + wf(n - 2); }; printf("%d\n", fib(10));
 if (@available(macOS 10.15, *)) printf("new\n");
 } return 0; }
