// -fno-objc-arc  the library as a keeper: who holds what, and until when
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <dispatch/dispatch.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
@interface T : NSObject <NSCopying> { @public NSString *n; id held; } + (T *)t:(NSString *)n; - (NSString *)n; - (id)other; - (void)setOther:(id)o; @end
@implementation T + (T *)t:(NSString *)n { T *x = [[T alloc] init]; x->n = [n copy]; return [x autorelease]; } - (void)dealloc { printf("~%s ", [n UTF8String]); [n release]; [held release]; [super dealloc]; } - (NSString *)n { return n; } - (id)other { return held; } - (void)setOther:(id)o { [o retain]; [held release]; held = o; } - (id)copyWithZone:(NSZone *)z { T *x = [[T alloc] init]; x->n = [[n stringByAppendingString:@"+"] copy]; return x; } - (BOOL)isEqual:(id)o { return [o isKindOfClass:[T class]] && [n isEqual:[o n]]; } - (NSUInteger)hash { return [n length]; } - (NSComparisonResult)compare:(T *)o { return [n compare:[o n]]; } @end
#define P(what, ...) do { printf("%-12s", what); NSAutoreleasePool *p_ = [NSAutoreleasePool new]; __VA_ARGS__; printf("| "); [p_ drain]; printf("\n"); } while (0)
#define N(x) T *x = [[T alloc] init]; x->n = @#x
@interface K : T { T *r; T *c; T *as; NSMutableArray *list; } @property (retain) T *r; @property (copy) T *c; @property (nonatomic, assign) T *as; @property (nonatomic, retain) NSMutableArray *list; - (void)tick:(id)x; - (id)make:(id)x; @end
@implementation K @synthesize r, c, as, list; - (void)dealloc { self.r = nil; self.c = nil; self.list = nil; [super dealloc]; } - (void)tick:(id)x { printf("tick "); } - (id)make:(id)x { return [T t:@"made"]; }
- (void)observeValueForKeyPath:(NSString *)k ofObject:(id)o change:(NSDictionary *)ch context:(void *)x { printf("[%s] ", [k UTF8String]); } @end
static K *k(void) { K *x = [[K alloc] init]; x->n = @"K"; return x; }
static char key;
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new];
P("property", K *x = k(); N(a); N(b); x.r = a; [a release]; x.r = b; [b release]; printf(". "); x.r = nil; printf(". "); [x release]);
P("copyprop", K *x = k(); N(a); x.c = a; [a release]; printf(". "); x.c = nil; printf(". "); [x release]);
P("atomicget", K *x = k(); N(a); x.r = a; [a release]; T *g = x.r; x.r = nil; printf("%s . ", [[g n] UTF8String]); [x release]);
P("kvc", K *x = k(); N(a); [x setValue:a forKey:@"r"]; [a release]; [x setValue:nil forKey:@"r"]; printf(". "); [x release]);
P("kvcarray", K *x = k(); x.list = [NSMutableArray array]; N(a); [[x mutableArrayValueForKey:@"list"] addObject:a]; [a release]; [[x mutableArrayValueForKey:@"list"] removeAllObjects]; printf(". "); [x release]);
P("invocation", K *x = k(); N(a); NSInvocation *i = [[NSInvocation invocationWithMethodSignature:[x methodSignatureForSelector:@selector(tick:)]] retain]; [i setTarget:x]; [i setSelector:@selector(tick:)]; [i setArgument:&a atIndex:2]; [i retainArguments]; [a release]; [x release]; [i invoke]; printf(". "); [i release]);
P("undo", K *x = k(); N(a); NSUndoManager *u = [NSUndoManager new]; [u registerUndoWithTarget:x selector:@selector(tick:) object:a]; [a release]; printf(". "); [u undo]; printf(". "); [u removeAllActions]; printf(". "); [u release]; [x release]);
P("notify", K *x = k(); N(a); NSNotificationCenter *c = [NSNotificationCenter defaultCenter]; [c addObserver:x selector:@selector(tick:) name:@"n" object:nil]; [c postNotificationName:@"n" object:a userInfo:nil]; [c removeObserver:x]; [a release]; printf(". "); [x release]);
P("timer", K *x = k(); N(a); NSTimer *t = [NSTimer timerWithTimeInterval:0.01 target:x selector:@selector(tick:) userInfo:a repeats:NO]; [x release]; [a release]; printf(". "); [[NSRunLoop currentRunLoop] addTimer:t forMode:NSDefaultRunLoopMode]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.03]]; printf(". "));
P("invalidate", K *x = k(); NSTimer *t = [[NSTimer alloc] initWithFireDate:[NSDate distantFuture] interval:1 target:x selector:@selector(tick:) userInfo:nil repeats:YES]; [x release]; printf(". "); [t invalidate]; printf(". "); [t release]);
P("delayed", K *x = k(); N(a); [x performSelector:@selector(tick:) withObject:a afterDelay:0]; [x release]; [a release]; printf(". "); [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]]; printf(". "));
P("cancelled", K *x = k(); N(a); [x performSelector:@selector(tick:) withObject:a afterDelay:5]; [a release]; [NSObject cancelPreviousPerformRequestsWithTarget:x]; printf(". "); [x release]);
P("thread", K *x = k(); N(a); NSThread *t = [[NSThread alloc] initWithTarget:x selector:@selector(tick:) object:a]; [x release]; [a release]; [t start]; while (![t isFinished]) usleep(1000); usleep(5000); printf(". "); [t release]);
P("tied", N(a); N(b); NSObject *o = [NSObject new]; objc_setAssociatedObject(o, &key, a, OBJC_ASSOCIATION_RETAIN); [a release]; objc_setAssociatedObject(o, &key, b, OBJC_ASSOCIATION_RETAIN_NONATOMIC); [b release]; printf(". "); objc_setAssociatedObject(o, &key, nil, OBJC_ASSOCIATION_RETAIN); printf(". "); [o release]);
P("exception", N(a); @try { @throw [[[NSException alloc] initWithName:@"x" reason:nil userInfo:[NSDictionary dictionaryWithObject:a forKey:@"a"]] autorelease]; } @catch (NSException *e) { [a release]; printf("caught "); } printf(". "));
P("rethrow", @try { @try { [T t:@"in"]; [NSException raise:@"y" format:@"z"]; } @finally { printf("fin "); } } @catch (NSException *e) { printf("%s ", [[e name] UTF8String]); });
P("innerpool", NSAutoreleasePool *q = [NSAutoreleasePool new]; [T t:@"q"]; T *z = [[T t:@"z"] retain]; [q drain]; printf(". "); [z autorelease]);
P("looppool", for (int i = 0; i < 3; i++) @autoreleasepool { [T t:[NSString stringWithFormat:@"i%d", i]]; if (i == 1) continue; printf("%d ", i); });
P("returned", for (int i = 0; i < 2; i++) { @autoreleasepool { T *q = [T t:@"early"]; if (i) break; [q n]; } });
P("kvo", K *x = k(); K *w = k(); w->n = @"W"; [x addObserver:w forKeyPath:@"r" options:NSKeyValueObservingOptionNew context:NULL]; N(a); x.r = a; [a release]; x.r = nil; [x removeObserver:w forKeyPath:@"r"]; printf(". "); [w release]; [x release]);
P("sel", K *x = k(); T *m = [x performSelector:@selector(make:) withObject:nil]; [x release]; printf("%s . ", [[m n] UTF8String]));
P("operation", K *x = k(); N(a); NSInvocationOperation *o = [[NSInvocationOperation alloc] initWithTarget:x selector:@selector(make:) object:a]; [x release]; [a release]; [o start]; printf("%s . ", [[[o result] n] UTF8String]); [o release]);
[pool drain]; return 0; }
