// -fno-objc-arc: containers, categories, forwarding, NSCopying, exceptions with old macros
#import <Foundation/Foundation.h>
#include <stdarg.h>
@interface LRUCache : NSObject { NSUInteger _limit; NSMutableDictionary *_map; NSMutableArray *_order; id _target; SEL _evict; }
- (id)initWithLimit:(NSUInteger)n; - (void)setEvictionTarget:(id)t action:(SEL)a; - (void)setObject:(id)o forKey:(id)k; - (id)objectForKey:(id)k; @property (readonly) NSArray *keys; @end
@implementation LRUCache
@dynamic keys;
- (id)initWithLimit:(NSUInteger)n { if ((self = [super init])) { _limit = n; _map = [[NSMutableDictionary alloc] init]; _order = [[NSMutableArray alloc] init]; } return self; }
- (void)dealloc { [_map release], _map = nil; [_order release], _order = nil; [super dealloc]; }
- (void)setEvictionTarget:(id)t action:(SEL)a { _target = t; _evict = a; }
- (void)touch:(id)k { [k retain]; [_order removeObject:k]; [_order insertObject:k atIndex:0]; [k release]; }
- (void)setObject:(id)o forKey:(id)k { [_map setObject:o forKey:k]; [self touch:k]; while ([_order count] > _limit) { id last = [[_order lastObject] retain]; id v = [[_map objectForKey:last] retain]; [_order removeLastObject]; [_map removeObjectForKey:last]; if (_target && [_target respondsToSelector:_evict]) [_target performSelector:_evict withObject:last withObject:v]; [last release]; [v release]; } }
- (id)objectForKey:(id)k { id v = [_map objectForKey:k]; if (v) [self touch:k]; return [[v retain] autorelease]; }
- (NSArray *)keys { return [[_order copy] autorelease]; }
@end
@interface Logger : NSProxy { id _real; NSMutableArray *_calls; } + (id)wrap:(id)o; - (NSArray *)calls; @end
@implementation Logger
+ (id)wrap:(id)o { Logger *l = [Logger alloc]; l->_real = [o retain]; l->_calls = [[NSMutableArray alloc] init]; return [l autorelease]; }
- (NSMethodSignature *)methodSignatureForSelector:(SEL)s { return [_real methodSignatureForSelector:s]; }
- (void)forwardInvocation:(NSInvocation *)i { [_calls addObject:[NSString stringWithFormat:@"%@/%lu", NSStringFromSelector([i selector]), (unsigned long)[[i methodSignature] numberOfArguments] - 2]]; [i invokeWithTarget:_real]; }
- (NSArray *)calls { return _calls; }
- (void)dealloc { [_real release]; [_calls release]; [super dealloc]; }
@end
@interface Sum : NSObject + (int)of:(int)first, ...; + (NSString *)join:(NSString *)first, ... NS_REQUIRES_NIL_TERMINATION; - (void)lost:(id)k value:(id)v; @end
@implementation Sum
+ (int)of:(int)first, ... { int s = 0; va_list ap; va_start(ap, first); for (int x = first; x >= 0; x = va_arg(ap, int)) s += x; va_end(ap); return s; }
+ (NSString *)join:(NSString *)first, ... { NSMutableString *r = [NSMutableString string]; va_list ap; va_start(ap, first); for (NSString *x = first; x != nil; x = va_arg(ap, NSString *)) { if ([r length]) [r appendString:@"-"]; [r appendString:x]; } va_end(ap); return r; }
- (void)lost:(id)k value:(id)v { printf("lost %s=%s\n", [[k description] UTF8String], [[v description] UTF8String]); }
@end
static int parse(NSString *s) { volatile int r = -1; NS_DURING r = [[s substringFromIndex:2] intValue]; NS_HANDLER if ([[localException name] isEqual:NSRangeException]) r = -2; else [localException raise]; NS_ENDHANDLER return r; }
int main(void) {
  NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init]; Sum *s = [[Sum alloc] init]; LRUCache *c = [[LRUCache alloc] initWithLimit:2]; [c setEvictionTarget:s action:@selector(lost:value:)];
  LRUCache *p = [Logger wrap:c]; [p setObject:@"1" forKey:@"a"]; [p setObject:@"2" forKey:@"b"]; [p objectForKey:@"a"]; [p setObject:@"3" forKey:@"c"]; printf("%s %d\n", [[[p keys] componentsJoinedByString:@","] UTF8String], [p objectForKey:@"b"] == nil); printf("%s\n", [[[(Logger *)p calls] componentsJoinedByString:@" "] UTF8String]); [c release];
  printf("%d %s\n", [Sum of:1, 2, 3, -1], [[Sum join:@"x", @"y", @"z", nil] UTF8String]); printf("%d %d\n", parse(@"ab42"), parse(@"a")); [s release];
  NSMutableSet *live = [NSMutableSet set]; NSString *k = [[NSString alloc] initWithFormat:@"%d", 5]; [live addObject:k]; [k release]; NSString *h = [[live anyObject] retain]; [live removeAllObjects]; printf("%s\n", [h UTF8String]); [h release];
  [pool release]; return 0; }
