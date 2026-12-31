#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>

typedef NS_ENUM(NSUInteger, TaskState) { TaskStatePending, TaskStateRunning, TaskStateDone, TaskStateFailed };
NSNotificationName const TaskDidFinishNotification = @"TaskDidFinish";

@interface Task : NSObject
@property (nonatomic, copy, readonly) NSString *name;
@property (atomic, assign) TaskState state;
@property (nonatomic, copy) id _Nullable (^work)(NSError **error);
@property (nonatomic, strong, nullable) id result;
@property (nonatomic, strong, nullable) NSError *error;
@property (nonatomic, readonly) NSSet<Task *> *dependencies;
- (instancetype)initWithName:(NSString *)name work:(id (^)(NSError **error))work;
- (void)dependsOn:(Task *)t;
@end

@implementation Task { NSMutableSet<Task *> *_deps; }
@synthesize dependencies = _deps;
- (instancetype)initWithName:(NSString *)name work:(id (^)(NSError **))work {
    if ((self = [super init])) { _name = [name copy]; _work = [work copy]; _deps = [NSMutableSet set]; }
    return self;
}
- (void)dependsOn:(Task *)t { [_deps addObject:t]; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@ %@>", self.name, @[ @"pending", @"running", @"done", @"failed" ][self.state]]; }
+ (NSSet<NSString *> *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *s = [super keyPathsForValuesAffectingValueForKey:key];
    return [key isEqualToString:@"finished"] ? [s setByAddingObject:@"state"] : s;
}
- (BOOL)isFinished { return self.state >= TaskStateDone; }
@end

@interface Scheduler : NSObject
@property (nonatomic, copy) void (^progress)(NSUInteger done, NSUInteger total);
- (void)add:(Task *)task;
- (void)runWithCompletion:(void (^)(NSArray<Task *> *failed))completion;
@end

@implementation Scheduler {
    NSMutableArray<Task *> *_tasks;
    dispatch_queue_t _sync;
    dispatch_group_t _group;
    NSUInteger _done;
}
- (instancetype)init {
    if (!(self = [super init])) return nil;
    _tasks = [NSMutableArray new];
    _sync = dispatch_queue_create("scheduler.sync", DISPATCH_QUEUE_SERIAL);
    _group = dispatch_group_create();
    return self;
}
- (void)add:(Task *)task { dispatch_sync(_sync, ^{ [self->_tasks addObject:task]; }); }
- (void)startReady {
    dispatch_assert_queue(_sync);
    for (Task *t in _tasks) {
        if (t.state != TaskStatePending) continue;
        BOOL ready = YES;
        for (Task *d in t.dependencies) {
            if (d.state == TaskStateFailed) { t.state = TaskStateFailed; t.error = [NSError errorWithDomain:@"Scheduler" code:1 userInfo:@{ NSUnderlyingErrorKey : d.error }]; _done++; dispatch_group_leave(_group); ready = NO; break; }
            if (d.state != TaskStateDone) { ready = NO; break; }
        }
        if (!ready) continue;
        t.state = TaskStateRunning;
        dispatch_async(dispatch_get_global_queue(0, 0), ^{
            NSError *e = nil;
            id r = t.work(&e);
            dispatch_async(self->_sync, ^{
                t.result = r; t.error = e;
                t.state = r ? TaskStateDone : TaskStateFailed;
                self->_done++;
                if (self.progress) self.progress(self->_done, self->_tasks.count);
                [[NSNotificationCenter defaultCenter] postNotificationName:TaskDidFinishNotification object:t];
                [self startReady];
                dispatch_group_leave(self->_group);
            });
        });
    }
}
- (void)runWithCompletion:(void (^)(NSArray<Task *> *))completion {
    dispatch_async(_sync, ^{
        for (NSUInteger i = 0; i < self->_tasks.count; i++) dispatch_group_enter(self->_group);
        [self startReady]; [self startReady];
        dispatch_group_notify(self->_group, dispatch_get_main_queue(), ^{
            completion([self->_tasks filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"state == %d", TaskStateFailed]]);
        });
    });
}
@end

@interface Watcher : NSObject @property (nonatomic, strong) NSMutableArray *seen; @end
@implementation Watcher
static void *WatchContext = &WatchContext;
- (instancetype)init { if (self = [super init]) _seen = [NSMutableArray new]; return self; }
- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey, id> *)change context:(void *)context {
    if (context != WatchContext) { [super observeValueForKeyPath:keyPath ofObject:object change:change context:context]; return; }
    @synchronized (self) { [_seen addObject:[NSString stringWithFormat:@"%@:%@", [object name], change[NSKeyValueChangeNewKey]]]; }
}
@end

int main(void) {
    @autoreleasepool {
        Scheduler *s = [Scheduler new];
        Task *load = [[Task alloc] initWithName:@"load" work:^id(NSError **e) { return @[ @3, @1, @2 ]; }];
        Task *sort = [[Task alloc] initWithName:@"sort" work:^id(NSError **e) { return [load.result sortedArrayUsingSelector:@selector(compare:)]; }];
        Task *sum = [[Task alloc] initWithName:@"sum" work:^id(NSError **e) { return [load.result valueForKeyPath:@"@sum.self"]; }];
        Task *fail = [[Task alloc] initWithName:@"fail" work:^id(NSError **e) { if (e) *e = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileNoSuchFileError userInfo:nil]; return nil; }];
        Task *after = [[Task alloc] initWithName:@"after" work:^id(NSError **e) { return @"never"; }];
        Task *join = [[Task alloc] initWithName:@"join" work:^id(NSError **e) { return [NSString stringWithFormat:@"%@=%@", [sort.result componentsJoinedByString:@"+"], sum.result]; }];
        [sort dependsOn:load]; [sum dependsOn:load]; [after dependsOn:fail]; [join dependsOn:sort]; [join dependsOn:sum];
        for (Task *t in @[ join, after, sum, sort, fail, load ]) [s add:t];
        Watcher *w = [Watcher new];
        [join addObserver:w forKeyPath:@"finished" options:NSKeyValueObservingOptionNew context:WatchContext];
        __block NSUInteger notes = 0, calls = 0;
        id token = [[NSNotificationCenter defaultCenter] addObserverForName:TaskDidFinishNotification object:nil queue:nil usingBlock:^(NSNotification *n) { notes++; }];
        s.progress = ^(NSUInteger d, NSUInteger total) { calls++; };
        __block BOOL finished = NO;
        [s runWithCompletion:^(NSArray<Task *> *failed) {
            NSArray *names = [[failed valueForKey:@"name"] sortedArrayUsingSelector:@selector(compare:)];
            printf("failed: %s\n", [names componentsJoinedByString:@","].UTF8String);
            finished = YES;
        }];
        NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:5];
        while (!finished && [limit timeIntervalSinceNow] > 0) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
        [join removeObserver:w forKeyPath:@"finished" context:WatchContext];
        [[NSNotificationCenter defaultCenter] removeObserver:token];
        printf("%s\n%s %lu %lu\n", [join.result UTF8String], [w.seen componentsJoinedByString:@" "].UTF8String, (unsigned long)notes, (unsigned long)calls);
        printf("%s %s\n", after.description.UTF8String, [[after.error.userInfo[NSUnderlyingErrorKey] domain] UTF8String]);
    }
    return 0;
}
