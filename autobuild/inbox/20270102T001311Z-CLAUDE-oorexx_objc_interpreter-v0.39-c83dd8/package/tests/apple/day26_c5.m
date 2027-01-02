// -fno-objc-arc  who lets go of the blocks and copies that the library was given
#import <Foundation/Foundation.h>
#include <objc/runtime.h>
#include <dispatch/dispatch.h>
@interface T : NSObject <NSCopying> @end @implementation T static int n; - (id)init { if (self = [super init]) n++; return self; } - (void)dealloc { n--; [super dealloc]; } - (id)copyWithZone:(NSZone *)z { return [[T alloc] init]; } @end
@interface H : NSObject @property (copy) void (^b)(void); @property (copy) T *t; @end @implementation H @synthesize b, t; - (void)dealloc { [b release]; [t release]; [super dealloc]; } @end
#define SAY(what, ...) do { NSAutoreleasePool *p = [NSAutoreleasePool new]; __VA_ARGS__; [p drain]; printf("%s %d\n", what, n); n = 0; } while (0)
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new];
 SAY("operation", T *t = [T new]; NSBlockOperation *o = [NSBlockOperation blockOperationWithBlock:^{ [t hash]; }]; [o addExecutionBlock:^{ [t hash]; }]; [o setCompletionBlock:^{ [t hash]; }]; [o start]; [NSThread sleepForTimeInterval:0.02]; [o setCompletionBlock:nil]; [t release]);
 SAY("queue", T *t = [T new]; NSOperationQueue *q = [NSOperationQueue new]; [q addOperationWithBlock:^{ [t hash]; }]; [q waitUntilAllOperationsAreFinished]; [NSThread sleepForTimeInterval:0.02]; [q release]; [t release]);
 SAY("property", H *h = [H new]; T *t = [T new]; h.t = t; h.b = ^{ [t hash]; }; h.b = ^{ [t self]; }; h.b(); [h release]; [t release]);
 SAY("items", T *t = [T new]; NSArray *a = [NSArray arrayWithObject:t]; NSArray *b = [[NSArray alloc] initWithArray:a copyItems:YES]; [b release]; NSDictionary *d = [[NSDictionary alloc] initWithDictionary:[NSDictionary dictionaryWithObject:t forKey:@"a"] copyItems:YES]; [d release]; [t release]);
 SAY("keys", T *t = [T new]; NSMutableDictionary *d = [NSMutableDictionary new]; [d setObject:@"x" forKey:t]; [d release]; [t release]);
 SAY("tied", T *t = [T new]; H *h = [H new]; static char k; objc_setAssociatedObject(h, &k, t, OBJC_ASSOCIATION_COPY); objc_setAssociatedObject(h, &n, ^{ [t hash]; }, OBJC_ASSOCIATION_COPY_NONATOMIC); [h release]; [t release]);
 SAY("observer", T *t = [T new]; NSNotificationCenter *c = [NSNotificationCenter defaultCenter]; id o = [c addObserverForName:@"x" object:nil queue:nil usingBlock:^(NSNotification *x) { [t hash]; }]; [c postNotificationName:@"x" object:nil]; [c removeObserver:o]; [t release]);
 SAY("predicate", T *t = [T new]; NSPredicate *q = [NSPredicate predicateWithBlock:^BOOL(id x, NSDictionary *d) { return [t hash] != 0; }]; [q evaluateWithObject:@"a"]; [t release]);
 SAY("sort", T *t = [T new]; NSSortDescriptor *s = [NSSortDescriptor sortDescriptorWithKey:@"self" ascending:YES comparator:^NSComparisonResult(id a, id b) { [t hash]; return NSOrderedSame; }]; [s ascending]; [t release]);
 SAY("dispatch", T *t = [T new]; dispatch_queue_t q = dispatch_queue_create("q", NULL); dispatch_async(q, ^{ [t hash]; }); dispatch_group_t g = dispatch_group_create(); dispatch_group_async(g, q, ^{ [t self]; }); dispatch_group_notify(g, q, ^{ [t hash]; }); dispatch_group_wait(g, DISPATCH_TIME_FOREVER); dispatch_sync(q, ^{ [t hash]; }); dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1000), q, ^{ [t hash]; }); [NSThread sleepForTimeInterval:0.05]; dispatch_sync(q, ^{ }); dispatch_release(g); dispatch_release(q); [NSThread sleepForTimeInterval:0.02]; [t release]);
 SAY("exception", @try { T *t = [[T new] autorelease]; [NSException raise:@"x" format:@"%@", [t class]]; } @catch (id e) { });
 [pool drain]; return 0; }
