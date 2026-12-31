// ARC: when each goes, and what a weak one says then
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <dispatch/dispatch.h>
#include <unistd.h>
@interface T : NSObject <NSCopying> @property (copy) NSString *n; @property (strong) id held; @property (weak) id back; @property (copy) void (^b)(void); + (instancetype)t:(NSString *)n; - (void)tick:(id)x; @end
@implementation T + (instancetype)t:(NSString *)n { T *x = [T new]; x.n = n; return x; } - (void)dealloc { printf("~%s ", _n.UTF8String); } - (id)copyWithZone:(NSZone *)z { return [T t:[_n stringByAppendingString:@"+"]]; } - (void)tick:(id)x { printf("tick "); } - (NSComparisonResult)compare:(T *)o { return [_n compare:o.n]; }
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)c context:(void *)x { printf("[%s] ", k.UTF8String); } @end
#define P(what, ...) do { printf("%-12s", what); @autoreleasepool { __VA_ARGS__; printf("} "); } printf("|\n"); } while (0)
#define N(x) T *x = [[T alloc] init]; x.n = @#x
static char key;
static T *make(void) { N(m); return m; } static void take(T *__strong *p) { *p = [T t:@"out"]; } static T *g;
int main(void) { @autoreleasepool {
P("scope", { N(a); N(b); printf(". "); } printf(". "));
P("nil", N(a); N(b); a = nil; printf(". "); b = [T t:@"c"]; printf(". "));
P("weak", __weak T *w; { N(a); w = a; printf("%d ", w != nil); } printf("%d ", w != nil));
P("array", NSMutableArray *m = [NSMutableArray array]; { N(a); N(b); [m addObject:a]; [m addObject:b]; } [m removeObjectAtIndex:0]; printf(". "); [m removeAllObjects]; printf(". "));
P("dict", NSMutableDictionary *d = [NSMutableDictionary new]; { d[@"k"] = [T new]; } d[@"k"] = nil; printf(". "));
P("prop", N(a); a.held = [T t:@"x"]; a.held = [T t:@"y"]; printf(". "); a.held = nil; printf(". "));
P("chain", N(a); a.held = [T t:@"b"]; [a.held setHeld:[T t:@"c"]]; [[a.held held] setBack:a]; a = nil; printf(". "));
P("cyclecut", N(a); N(b); a.held = b; b.held = a; __weak T *w = b; a.held = nil; b = nil; printf("%d ", w != nil); a = nil; printf("%d ", w != nil));
P("block", __weak T *w; void (^k)(void); { N(a); w = a; k = ^{ (void)a.n; }; } printf("%d ", w != nil); k = nil; printf("%d ", w != nil));
P("weakself", N(a); __weak T *w = a; a.b = ^{ T *s = w; printf("%s ", s ? "alive" : "gone"); }; void (^k)(void) = a.b; k(); a = nil; k());
P("blockvar", void (^k)(void); { __block T *v = [T t:@"v"]; k = ^{ v = nil; }; } printf(". "); k(); printf(". "));
P("returned", { T *m = make(); printf("%s ", m.n.UTF8String); } printf(". "));
P("temp", (void)[make() n]; printf(". "); [make() tick:nil]; printf(". "));
P("arg", [make() tick:make()]; printf(". "));
P("out", T *o; take(&o); printf(". "); take(&o); printf(". "));
P("swap", N(a); N(b); T *t = a; a = b; b = t; a = nil; printf(". "));
P("ternary", N(a); T *x = a ?: make(); a = nil; printf(". "); x = nil; printf(". "));
P("loop", for (int i = 0; i < 2; i++) { N(a); if (i) continue; printf("%d ", i); } printf(". "));
P("break", for (;;) { N(a); { N(b); break; } } printf(". "));
P("exception", @try { @throw [NSException exceptionWithName:@"e" reason:nil userInfo:@{ @"a": [T t:@"u"] }]; } @catch (NSException *e) { printf("%s ", [e.userInfo[@"a"] n].UTF8String); } printf(". "));
P("static", g = [T t:@"g"]; g = [T t:@"h"]; printf(". "); g = nil; printf(". "));
P("arrayvar", T *l[2] = { [T t:@"p"], [T t:@"q"] }; l[0] = nil; printf(". "); (void)l[1]);
P("struct", struct { T *t; int i; } s = { [T t:@"s"], 1 }; s.t = nil; printf(". "));
P("tied", NSObject *o = [NSObject new]; objc_setAssociatedObject(o, &key, [T t:@"a"], OBJC_ASSOCIATION_RETAIN_NONATOMIC); objc_setAssociatedObject(o, &key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); printf(". "); o = nil);
P("copyitems", N(a); NSArray *l = [[NSArray alloc] initWithArray:@[ a ] copyItems:YES]; a = nil; l = nil; printf(". "));
P("cancel", N(a); [a performSelector:@selector(tick:) withObject:nil afterDelay:9]; [NSObject cancelPreviousPerformRequestsWithTarget:a]; a = nil; printf(". "));
P("timer", NSTimer *t; { N(a); t = [NSTimer timerWithTimeInterval:9 target:a selector:@selector(tick:) userInfo:nil repeats:YES]; } printf(". "); [t invalidate]; printf(". "));
P("kvo", N(a); N(w); [a addObserver:w forKeyPath:@"held" options:0 context:NULL]; a.held = [T t:@"x"]; [a removeObserver:w forKeyPath:@"held"]; w = nil; printf(". "); a = nil);
P("async", dispatch_queue_t q = dispatch_queue_create("q", NULL); { N(a); dispatch_async(q, ^{ [a tick:nil]; }); } dispatch_sync(q, ^{}); usleep(3000); printf(". "));
P("maptable", NSMapTable *m = [NSMapTable strongToWeakObjectsMapTable]; { N(a); [m setObject:a forKey:@"k"]; } printf("%d ", [m objectForKey:@"k"] != nil));
P("weakhash", NSHashTable *h = [NSHashTable weakObjectsHashTable]; { N(a); [h addObject:a]; printf("%lu ", (unsigned long)h.allObjects.count); } printf("%lu ", (unsigned long)h.allObjects.count));
P("sync", { N(a); @synchronized (a) { a = nil; printf("in "); } printf("after "); });
P("literal", { N(a); NSArray *l = @[ a, @{ @"k": a } ]; a = nil; l = nil; } printf(". "));
P("precise", __attribute__((objc_precise_lifetime)) T *a = [T t:@"a"]; __autoreleasing T *r = [T t:@"r"]; printf(". "));
P("unsafe", N(a); __unsafe_unretained T *u = a; printf("%s ", u.n.UTF8String); a = nil; printf(". "));
P("bridge", void *c = (__bridge_retained void *)[T t:@"c"]; printf(". "); T *b = (__bridge_transfer T *)c; b = nil; printf(". "));
P("nested", @autoreleasepool { N(a); @autoreleasepool { N(b); (void)a; } printf(". "); } printf(". "));
P("enum", NSArray *l; { l = @[ [T t:@"1"], [T t:@"2"] ]; } for (T *x in l) printf("%s ", x.n.UTF8String); l = nil; printf(". "));
P("super", N(a); a.back = a; a = nil; printf(". "));
} return 0; }
