// expect NOTHING 0
#import <Foundation/Foundation.h>
@protocol LoaderDelegate <NSObject> @optional - (void)loader:(id)l did:(NSString *)s; @required - (BOOL)ok; @end
@interface Loader : NSObject @property (nonatomic, weak) id<LoaderDelegate> delegate; @property (nonatomic, copy) void (^done)(NSString *); @property (nonatomic, copy, readonly) NSArray *items; - (void)go; @end
@interface Loader () @property (nonatomic, strong) NSMutableArray *store; @property (nonatomic, strong) dispatch_queue_t q; @end
@implementation Loader
- (instancetype)init { self = [super init]; if (!self) return nil; _store = [NSMutableArray array]; _q = dispatch_queue_create("com.x.loader", DISPATCH_QUEUE_CONCURRENT); return self; }
- (NSArray *)items { __block NSArray *r; dispatch_sync(_q, ^{ r = [self->_store copy]; }); return r; }
- (void)add:(id)x { dispatch_barrier_async(_q, ^{ [self->_store addObject:x]; }); }
- (void)go { __weak typeof(self) w = self; dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{ __strong typeof(w) s = w; if (!s) return; [s add:@"one"]; [s add:@"two"];
  dispatch_async(dispatch_get_main_queue(), ^{ if ([s.delegate respondsToSelector:@selector(loader:did:)]) [s.delegate loader:s did:@"x"]; if (s.done) s.done(@"finished"); CFRunLoopStop(CFRunLoopGetCurrent()); }); }); }
@end
@interface Host : NSObject <LoaderDelegate> @end
@implementation Host - (BOOL)ok { return YES; } - (void)loader:(id)l did:(NSString *)s { printf("did %s\n", s.UTF8String); } @end
@interface Single : NSObject + (instancetype)shared; @property (atomic) NSInteger n; @end
@implementation Single + (instancetype)shared { static Single *s; static dispatch_once_t t; dispatch_once(&t, ^{ s = [self new]; }); return s; } @end
int main(int argc, const char *argv[]) { @autoreleasepool {
 Host *h = [Host new]; Loader *l = [Loader new]; l.delegate = h; l.done = ^(NSString *s) { printf("%s\n", s.UTF8String); }; [l go]; CFRunLoopRun(); printf("%lu\n", (unsigned long)l.items.count);
 [Single shared].n++; printf("%ld\n", (long)Single.shared.n);
 dispatch_group_t g = dispatch_group_create(); NSMutableArray *res = [NSMutableArray array]; NSLock *k = [NSLock new];
 for (int i = 0; i < 4; i++) { dispatch_group_enter(g); dispatch_async(dispatch_get_global_queue(0, 0), ^{ [k lock]; [res addObject:@(i * i)]; [k unlock]; dispatch_group_leave(g); }); }
 dispatch_group_wait(g, DISPATCH_TIME_FOREVER); [res sortUsingSelector:@selector(compare:)]; printf("%s\n", [res componentsJoinedByString:@","].UTF8String);
 dispatch_semaphore_t sem = dispatch_semaphore_create(0); __block int v = 0; dispatch_async(dispatch_get_global_queue(0, 0), ^{ v = 7; dispatch_semaphore_signal(sem); }); dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER); printf("%d\n", v);
 size_t n = 5; int *sq = calloc(n, sizeof *sq); dispatch_apply(n, dispatch_get_global_queue(0, 0), ^(size_t i) { sq[i] = (int)(i * i); }); int s = 0; for (size_t i = 0; i < n; i++) s += sq[i]; free(sq); printf("%d\n", s);
 } return 0; }
