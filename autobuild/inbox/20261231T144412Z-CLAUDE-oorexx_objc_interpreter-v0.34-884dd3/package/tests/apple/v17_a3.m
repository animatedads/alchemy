#import <Foundation/Foundation.h>
#import <objc/runtime.h>
/* a cache with a limit, notifications, operations, weak owners */
@interface Entry : NSObject { @package __strong id key, value; __weak Entry *before; __strong Entry *after; } @end
@implementation Entry - (void)dealloc { NSLog(@"gone %@", key); } @end
@class Cache;
@protocol CacheDelegate <NSObject> - (void)cache:(Cache *)c dropped:(id)key; @end
@interface Cache<K : id<NSCopying>, V> : NSObject
@property (readonly) NSUInteger limit, count;
@property (weak) id<CacheDelegate> delegate;
- (instancetype)initWithLimit:(NSUInteger)n;
- (V)objectForKeyedSubscript:(K)k;
- (void)setObject:(V)v forKeyedSubscript:(K)k;
@end
@implementation Cache { NSMutableDictionary<id, Entry *> *_map; Entry *_first; __weak Entry *_last; }
- (instancetype)initWithLimit:(NSUInteger)n { if (self = [super init]) { _limit = n; _map = [[NSMutableDictionary alloc] initWithCapacity:n]; } return self; }
- (NSUInteger)count { return _map.count; }
- (void)unlink:(Entry *)e {
  Entry *b = e->before, *a = e->after;
  if (b) b->after = a; else _first = a;
  if (a) a->before = b; else _last = b;
  e->before = nil; e->after = nil;
}
- (void)front:(Entry *)e { e->after = _first; if (_first) _first->before = e; else _last = e; _first = e; }
- (id)objectForKeyedSubscript:(id)k { Entry *e = _map[k]; if (e) { [self unlink:e]; [self front:e]; } return e ? e->value : nil; }
- (void)setObject:(id)v forKeyedSubscript:(id)k {
  Entry *e = _map[k]; if (e) { e->value = v; [self unlink:e]; [self front:e]; return; }
  if (_map.count == _limit) { Entry *l = _last; id dead = l->key; [self unlink:l]; [_map removeObjectForKey:dead]; [self.delegate cache:self dropped:dead]; [NSNotificationCenter.defaultCenter postNotificationName:@"CacheDropped" object:self userInfo:@{@"key": dead}]; }
  e = [Entry new]; e->key = [k copy]; e->value = v; _map[k] = e; [self front:e];
}
- (NSString *)description { NSMutableString *s = [@"[" mutableCopy]; for (Entry *e = _first; e; e = e->after) [s appendFormat:@"%@:%@%s", e->key, e->value, e->after ? " " : ""]; [s appendString:@"]"]; return s; }
@end
@interface Owner : NSObject <CacheDelegate> @property int drops; @end
@implementation Owner
- (void)cache:(Cache *)c dropped:(id)key { self.drops++; }
- (void)noted:(NSNotification *)n { printf("noted %s\n", [n.userInfo[@"key"] description].UTF8String); }
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; printf("owner gone\n"); }
@end
@interface Slow : NSOperation { int _n; } @property (readonly) long answer; @end
@implementation Slow
- (instancetype)initWith:(int)n { self = [super init]; _n = n; return self; }
- (void)main { if (self.isCancelled) return; long a = 1; for (int i = 2; i <= _n; i++) a *= i; _answer = a; }
@end
int main(void) {
  @autoreleasepool {
    Cache<NSString *, NSNumber *> *c = [[Cache alloc] initWithLimit:3];
    @autoreleasepool {
      Owner *o = [Owner new]; c.delegate = o;
      [NSNotificationCenter.defaultCenter addObserver:o selector:@selector(noted:) name:@"CacheDropped" object:c];
      c[@"a"] = @1; c[@"b"] = @2; c[@"c"] = @3; (void)c[@"a"]; c[@"d"] = @4; c[@"c"] = @33; c[@"e"] = @5;
      printf("%s %d\n", c.description.UTF8String, o.drops);
    }
    printf("delegate %s\n", c.delegate ? "there" : "nil"); c[@"f"] = @6;
    printf("%s %lu/%lu\n", c.description.UTF8String, (unsigned long)c.count, (unsigned long)c.limit);
    NSOperationQueue *q = [NSOperationQueue new]; q.maxConcurrentOperationCount = 1; q.name = @"work";
    Slow *s5 = [[Slow alloc] initWith:5], *s10 = [[Slow alloc] initWith:10], *s0 = [[Slow alloc] initWith:3];
    __weak Slow *w = s10; __block NSString *line = @"";
    NSBlockOperation *sum = [NSBlockOperation blockOperationWithBlock:^{ line = [NSString stringWithFormat:@"%ld + %ld = %ld", s5.answer, w.answer, s5.answer + w.answer]; }];
    [sum addDependency:s5]; [sum addDependency:s10]; [s0 cancel]; sum.completionBlock = ^{ };
    [q addOperations:@[sum, s10, s5, s0] waitUntilFinished:YES];
    printf("%s %ld %d %d\n", line.UTF8String, s0.answer, sum.isFinished, s0.isCancelled);
    dispatch_queue_t dq = dispatch_queue_create("x.y", DISPATCH_QUEUE_CONCURRENT); dispatch_group_t g = dispatch_group_create();
    __block int total = 0; NSLock *lock = [NSLock new];
    for (int i = 1; i <= 10; i++) dispatch_group_async(g, dq, ^{ [lock lock]; total += i * i; [lock unlock]; });
    dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", total);
    unsigned n = 0; Ivar *iv = class_copyIvarList([Entry class], &n); for (unsigned i = 0; i < n; i++) printf("%s%s", ivar_getName(iv[i]), i + 1 < n ? "," : "\n"); free(iv);
  }
  return 0;
}
